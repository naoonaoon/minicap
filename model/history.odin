package model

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

can_merge :: proc(h: ^History) -> bool {
    if len(h.selected) == 0 { return false }
    for e in h.items {
        if e.kind == .Image && rank(h,e.id) > 0 { return false }
    }
    return true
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
