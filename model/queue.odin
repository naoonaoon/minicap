package model

import "core:strings"

toggle :: proc(h: ^History, index: int) {
    id := h.items[index].id
    if r := rank(h,id); r > 0 {
        ordered_remove(&h.selected,r-1)
    } else {
        append(&h.selected,id)
    }
}

Clip :: struct {
    value: string,
    kind: Kind,
}
Queue :: struct {
    clips: [dynamic]Clip,
    cursor: int,
}

cancel :: proc(q: ^Queue) -> (released_images: bool) {
    for c in q.clips {
        if c.kind == .Image { released_images = true }
        delete(c.value)
    }
    delete(q.clips)
    q^ = {}
    return
}

remaining :: proc(q: ^Queue) -> int {
    return len(q.clips)-q.cursor
}

advance :: proc(q: ^Queue) -> bool {
    if remaining(q) > 0 { q.cursor += 1 }
    if remaining(q) == 0 { return cancel(q) }
    return false
}

start :: proc(q: ^Queue, h: ^History) {
    cancel(q)
    resize(&q.clips,len(h.selected))
    for e in h.items {
        r := rank(h,e.id)
        if r == 0 { continue }
        q.clips[r-1] = Clip{strings.clone(e.value),e.kind}
    }
}

merge :: proc(h: ^History, separator: string) -> (string, bool) {
    if len(h.selected) == 0 { return "",false }
    parts := make([]string,len(h.selected))
    defer delete(parts)
    for e in h.items {
        if r := rank(h,e.id); r > 0 {
            if e.kind == .Image { return "",false }
            parts[r-1] = e.value
        }
    }
    result := strings.join(parts,separator)
    return result,true
}

// Cmd+V is delayed so the panel can close. Discard a pending paste if
// the destination, clipboard or originating queue changed in the meantime.
Pending_Paste :: struct {
    pid: i32,
    change: int,
    generation: uint,
    queued: bool,
}

can_deliver :: proc(p: Pending_Paste, pid: i32, change: int, generation: uint) -> bool {
    return pid != 0 && p.pid == pid && p.change == change &&
           (!p.queued || p.generation == generation)
}
