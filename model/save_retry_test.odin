package model

import "core:os"
import "core:strings"
import "core:testing"

@(test)
failed_write_preserves_last_snapshot_until_retry :: proc(t: ^testing.T) {
    folder, err := os.make_directory_temp("", "minicap-*", context.allocator)
    if !testing.expect(t, err == nil) { return }
    defer delete(folder)
    defer os.remove(folder)
    path := strings.concatenate({folder, "/history.json"})
    defer delete(path)
    defer os.remove(path)
    tmp := strings.concatenate({path, ".tmp"})
    defer delete(tmp)

    h := History{limit=2}
    defer destroy(&h)
    if !testing.expect(t, save([]Stored{{value="first", pinned=true}}, path)) { return }
    if !testing.expect(t, os.make_directory(tmp) == nil) { return }
    defer os.remove(tmp)
    next := []Stored{{value="second"}}
    testing.expect(t, !save(next, path))
    testing.expect(t, restore(&h, path))
    testing.expect(t, len(h.items) == 1 && h.items[0].value == "first" && h.items[0].pinned)
    if !testing.expect(t, os.remove(tmp) == nil) { return }
    testing.expect(t, save(next, path))
    testing.expect(t, restore(&h, path))
    testing.expect(t, len(h.items) == 1 && h.items[0].value == "second" && !h.items[0].pinned)
}
