package main

import "base:runtime"
import m "../model"

foreign import native "../build/native.a"
foreign native {
    run_app :: proc "c" () ---
}

history := m.History{limit=500}
rows: [dynamic]int
queue: m.Queue

main :: proc() {
    run_app()
    m.cancel(&queue)
    delete(rows)
    m.destroy(&history)
}

// AppKit borrows these slices until the next mutation on the main thread.
View :: struct {
    value, source: string,
    rank: int,
    kind: m.Kind,
    pinned: bool,
}

@(export)
mc_record :: proc "c" (data: [^]byte, size: int, source: cstring, kind: m.Kind) {
    context = runtime.default_context()
    m.record(&history,string(data[:size]),string(source),kind,false)
}

@(export)
mc_search :: proc "c" (query: cstring, filter: m.Filter) -> int {
    context = runtime.default_context()
    m.search(&history,string(query),filter,&rows)
    return len(rows)
}

@(export)
mc_count :: proc "c" () -> int { return len(history.items) }

@(export)
mc_get :: proc "c" (row: int, out: ^View) -> bool {
    context = runtime.default_context()
    if row < 0 || row >= len(rows) { return false }
    i := rows[row]
    if i >= len(history.items) { return false }
    e := history.items[i]
    out^ = View{e.value,e.source,m.rank(&history,e.id),e.kind,e.pinned}
    return true
}

@(export)
mc_toggle :: proc "c" (row: int) {
    context = runtime.default_context()
    if row >= 0 && row < len(rows) { m.toggle(&history,rows[row]) }
}

@(export)
mc_selected :: proc "c" () -> int { return len(history.selected) }

@(export)
mc_reset :: proc "c" () {
    context = runtime.default_context()
    clear(&history.selected)
}

@(export)
mc_start :: proc "c" () {
    context = runtime.default_context()
    m.start(&queue,&history)
    mc_reset()
}

@(export)
mc_next :: proc "c" (out: ^View) -> int {
    context = runtime.default_context()
    n := m.remaining(&queue)
    if n > 0 {
        c := queue.clips[queue.cursor]
        out^ = View{value=c.value,kind=c.kind}
    }
    return n
}

@(export)
mc_advance :: proc "c" (cancel: bool) -> bool {
    context = runtime.default_context()
    if cancel { return m.cancel(&queue) }
    return m.advance(&queue)
}

SliceConsumer :: #type proc "c" (target: rawptr, value: ^string)

// Queue clips own their values even after their history entries are evicted.
@(export)
mc_images :: proc "c" (target: rawptr, add: SliceConsumer) {
    for &e in history.items {
        if e.kind == .Image { add(target,&e.value) }
    }
    for &clip in queue.clips {
        if clip.kind == .Image { add(target,&clip.value) }
    }
}

@(export)
mc_merge :: proc "c" (sep: cstring, target: rawptr, consume: SliceConsumer) -> bool {
    context = runtime.default_context()
    result, ok := m.merge(&history,string(sep))
    if !ok { return false }
    defer delete(result)
    consume(target,&result)
    return true
}

@(export)
mc_load :: proc "c" (path: cstring) -> bool {
    context = runtime.default_context()
    return m.restore(&history,string(path))
}

Snapshot :: struct { entries: []m.Stored, count: int }

@(export)
mc_snapshot :: proc "c" () -> ^Snapshot {
    context = runtime.default_context()
    s := new(Snapshot)
    s.entries = m.snapshot(&history)
    s.count = len(s.entries)
    return s
}

@(export)
mc_omit_image :: proc "c" (s: ^Snapshot, name: cstring) {
    context = runtime.default_context()
    for e,i in s.entries[:s.count] {
        if e.kind == i32(m.Kind.Image) && e.value == string(name) {
            // Keep omitted entries in the allocation for free_snapshot.
            copy(s.entries[i:s.count-1],s.entries[i+1:s.count])
            s.count -= 1
            s.entries[s.count] = e
            return
        }
    }
}

@(export)
mc_save :: proc "c" (s: ^Snapshot, path: cstring) -> bool {
    context = runtime.default_context()
    defer free(s)
    defer m.free_snapshot(s.entries)
    return m.save(s.entries[:s.count],string(path))
}

@(export)
mc_limit :: proc "c" (limit: int) {
    context = runtime.default_context()
    history.limit = clamp(limit,1,5000)
    m.trim(&history)
}

@(export)
mc_clear :: proc "c" () {
    context = runtime.default_context()
    m.destroy_history_items(&history)
    clear(&rows)
}

@(export)
mc_edit :: proc "c" (row: int, pin: bool) {
    context = runtime.default_context()
    if row < 0 || row >= len(rows) { return }
    i := rows[row]
    if pin {
        history.items[i].pinned = !history.items[i].pinned
        m.trim(&history)
    } else {
        m.remove(&history,i)
    }
}
