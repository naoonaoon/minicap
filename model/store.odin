package model

import "core:encoding/json"
import "core:mem"
import "core:os"
import "core:strings"

// The writer owns a deep copy. No UI or search state crosses threads.
Stored :: struct {
    value, source: string,
    kind: i32,
    pinned: bool,
}

snapshot :: proc(h: ^History) -> []Stored {
    entries := make([]Stored,len(h.items))
    for e,i in h.items {
        entries[i] = Stored{strings.clone(e.value),strings.clone(e.source),i32(e.kind),e.pinned}
    }
    return entries
}

free_snapshot :: proc(entries: []Stored) {
    for e in entries {
        delete(e.value)
        delete(e.source)
    }
    delete(entries)
}

save :: proc(entries: []Stored, path: string) -> bool {
    data, err := json.marshal(entries)
    if err != nil { return false }
    defer delete(data)
    tmp := strings.concatenate({path,".tmp"})
    defer delete(tmp)
    if os.write_entire_file(tmp,data,{.Read_User,.Write_User}) == nil &&
       os.rename(tmp,path) == nil { return true }
    if !os.is_dir(tmp) { os.remove(tmp) }
    return false
}

valid_image :: proc(name: string) -> bool {
    if len(name) != 68 || !(strings.has_suffix(name,".png") || strings.has_suffix(name,".tif")) { return false }
    for c in name[:64] {
        if !(c >= '0' && c <= '9' || c >= 'a' && c <= 'f') { return false }
    }
    return true
}

restore :: proc(h: ^History, path: string) -> bool {
    arena: mem.Dynamic_Arena
    mem.dynamic_arena_init(&arena, context.allocator, context.allocator, 4096, 1024)
    defer mem.dynamic_arena_destroy(&arena)
    allocator := mem.dynamic_arena_allocator(&arena)
    data, err := os.read_entire_file(path,allocator)
    if err != nil { return false }
    entries: []Stored
    if json.unmarshal(data,&entries,allocator=allocator) != nil { return false }
    for e in entries {
        if e.kind < 0 || e.kind > i32(Kind.Image) || e.value == "" { return false }
        if e.kind == i32(Kind.Image) && !valid_image(e.value) { return false }
    }
    destroy_history_items(h)
    #reverse for e in entries {
        record(h,e.value,e.source,Kind(e.kind),e.pinned)
    }
    return true
}

destroy_history_items :: proc(h: ^History) {
    for e in h.items { release(e) }
    clear(&h.items)
    clear(&h.selected)
}
