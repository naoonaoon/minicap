package main

import m "../../model"

history := m.History{limit=500}
rows: [dynamic]int
queue: m.Queue

// AppKit borrows these slices until the next mutation on the main thread.
View :: struct {
    value, source: string,
    rank: int,
    kind: m.Kind,
    pinned: bool,
}

search_rows :: proc(query: string, filter: m.Filter) -> int {
    m.search(&history,query,filter,&rows)
    return len(rows)
}

get_view :: proc(row: int, out: ^View) -> bool {
    if row < 0 || row >= len(rows) { return false }
    i := rows[row]
    if i >= len(history.items) { return false }
    e := history.items[i]
    out^ = View{e.value,e.source,m.rank(&history,e.id),e.kind,e.pinned}
    return true
}

toggle :: proc(row: int) {
    if row >= 0 && row < len(rows) { m.toggle(&history,rows[row]) }
}

next_view :: proc(out: ^View) -> int {
    n := m.remaining(&queue)
    if n > 0 {
        c := queue.clips[queue.cursor]
        out^ = View{value=c.value,kind=c.kind}
    }
    return n
}

set_limit :: proc(limit: int) {
    history.limit = clamp(limit,1,5000)
    m.trim(&history)
}

clear_history :: proc() {
    m.destroy_history_items(&history)
    clear(&rows)
}

edit :: proc(row: int, pin: bool) {
    if row < 0 || row >= len(rows) { return }
    i := rows[row]
    if pin {
        history.items[i].pinned = !history.items[i].pinned
        m.trim(&history)
    } else {
        m.remove(&history,i)
    }
}
