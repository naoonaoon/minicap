package model

import "core:strings"

Kind :: enum i32 { Text, URL, Image }
Filter :: enum i32 { All, Text, URL, Image, Pinned }

Entry :: struct {
    id: int,
    kind: Kind,
    value, source, lower: string,
    pinned: bool,
}

History :: struct {
    items: [dynamic]Entry, // newest first
    selected: [dynamic]int,
    serial: int,
    limit: int,
}

release :: proc(e: Entry) {
    delete(e.value)
    delete(e.lower)
    delete(e.source)
}

destroy :: proc(h: ^History) {
    destroy_history_items(h)
    delete(h.items)
    delete(h.selected)
    h^ = {}
}

rank :: proc(h: ^History, id: int) -> int {
    for key, i in h.selected {
        if key == id { return i+1 }
    }
    return 0
}

remove :: proc(h: ^History, index: int) {
    e := h.items[index]
    if r := rank(h,e.id); r > 0 { ordered_remove(&h.selected,r-1) }
    release(e)
    ordered_remove(&h.items,index)
}

trim :: proc(h: ^History) {
    count := 0
    for i := 0; i < len(h.items); {
        if !h.items[i].pinned {
            count += 1
            if count > h.limit {
                remove(h,i)
                continue
            }
        }
        i += 1
    }
}

record :: proc(h: ^History, value, source: string, kind: Kind, pinned := false) {
    if value == "" { return }
    e := Entry{kind=kind,pinned=pinned}
    for old,i in h.items {
        if old.value == value && old.kind == kind {
            e = old
            ordered_remove(&h.items,i)
            delete(e.source)
            break
        }
    }
    if e.id == 0 {
        h.serial += 1
        e.id = h.serial
        e.value = strings.clone(value)
        if kind != .Image { e.lower = strings.to_lower(value) }
    }
    e.source = strings.clone(source)
    append(&h.items,Entry{})
    copy(h.items[1:],h.items[:len(h.items)-1])
    h.items[0] = e
    trim(h)
}

search :: proc(h: ^History, query: string, filter: Filter, rows: ^[dynamic]int) {
    clear(rows)
    needle := strings.to_lower(query)
    defer delete(needle)
    for e,i in h.items {
        switch filter {
        case .Pinned: if !e.pinned { continue }
        case .All:
        case .Text,.URL,.Image: if i32(e.kind)+1 != i32(filter) { continue }
        }
        if needle == "" || strings.contains(e.lower,needle) {
            append(rows,i)
        }
    }
}
