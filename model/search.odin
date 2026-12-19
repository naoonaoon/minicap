package model

import "core:strings"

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
