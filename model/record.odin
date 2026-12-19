package model

import "core:strings"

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
