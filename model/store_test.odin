package model

import "core:testing"
import "core:os"
import "core:strings"

@(test)
snapshot_roundtrip :: proc(t: ^testing.T) {
    h := History{limit=2}
    defer destroy(&h)
    record(&h,"日本語\n\"","app",.Text,true)
    record(&h,"https://example.com","browser",.URL)
    entries := snapshot(&h)
    defer free_snapshot(entries)
    remove(&h,0)
    folder,err := os.make_directory_temp("","minicap-*",context.allocator)
    testing.expect(t,err==nil)
    if err!=nil { return }
    defer delete(folder)
    defer os.remove(folder)
    path := strings.concatenate({folder,"/test-history.json"})
    defer delete(path)
    defer os.remove(path)
    testing.expect(t,save(entries,path))
    testing.expect(t,restore(&h,path))
    testing.expect(t,len(h.items)==2 && h.items[0].kind==.URL && h.items[1].pinned && h.items[1].value=="日本語\n\"")
    testing.expect(t,!valid_image("../bad.png"))
    testing.expect(t,save(nil,path))
    testing.expect(t,restore(&h,path) && len(h.items)==0)
}

@(test)
failed_restore_preserves_history :: proc(t: ^testing.T) {
    h := History{limit=2}
    defer destroy(&h)
    record(&h,"original","",.Text,true)
    toggle(&h,0)
    folder,err := os.make_directory_temp("","minicap-*",context.allocator)
    if !testing.expect(t,err==nil) { return }
    defer delete(folder)
    defer os.remove(folder)
    path := strings.concatenate({folder,"/history.json"})
    defer delete(path)
    defer os.remove(path)
    for data in ([]string{
        `[{"value":"partial","kind":0},{"value":`,
        `[{"value":"partial","kind":0},{"value":"invalid","kind":99}]`,
    }) {
        if !testing.expect(t,os.write_entire_file(path,data,{.Read_User,.Write_User})==nil) { return }
        testing.expect(t,!restore(&h,path))
        testing.expect(t,len(h.items)==1 && h.items[0].pinned && h.items[0].value=="original")
        result,ok := merge(&h,",")
        defer delete(result)
        testing.expect(t,ok && result=="original")
        bytes,read_err := os.read_entire_file(path,context.allocator)
        defer delete(bytes)
        testing.expect(t,read_err==nil && string(bytes)==data)
    }
}

@(test)
failed_save_removes_temporary_history :: proc(t: ^testing.T) {
    folder, err := os.make_directory_temp("", "minicap-*", context.allocator)
    if !testing.expect(t, err == nil) { return }
    defer delete(folder)
    defer os.remove(folder)
    path := strings.concatenate({folder, "/history.json"})
    defer delete(path)
    tmp := strings.concatenate({path, ".tmp"})
    defer delete(tmp)
    defer os.remove(tmp)
    if !testing.expect(t, os.make_directory(path) == nil) { return }
    defer os.remove(path)
    testing.expect(t, !save([]Stored{{value="synthetic"}}, path))
    testing.expect(t, !os.exists(tmp))
    testing.expect(t, os.exists(path))
}
