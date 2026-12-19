package model

import "core:os"
import "core:strings"
import "core:testing"

@(test)
legacy_history_upgrade :: proc(t: ^testing.T) {
    // Generated with the snapshot writer from 19d7976, before the AppKit migration.
    legacy :: #load("testdata/legacy/history.json")
    folder, err := os.make_directory_temp("","minicap-*",context.allocator)
    if !testing.expect(t,err == nil) { return }
    defer delete(folder)
    defer os.remove(folder)
    path := strings.concatenate({folder,"/history.json"})
    defer delete(path)
    defer os.remove(path)
    if !testing.expect(t,os.write_entire_file(path,legacy,{.Read_User,.Write_User}) == nil) { return }

    expected := [?]Stored{
        {"e6d66889131220f931fddfb05730d647a0992456c63ae0a8154b4ae32ff219ef.png","com.example.viewer",i32(Kind.Image),false},
        {"https://example.org/legacy","com.example.browser",i32(Kind.URL),false},
        {"日本語\n旧版","com.example.editor",i32(Kind.Text),true},
    }
    for pass in 0..<2 {
        h := History{limit=500}
        defer destroy(&h)
        if !testing.expect(t,restore(&h,path)) { return }
        if !testing.expect(t,len(h.items) == len(expected)) { return }
        for e,i in h.items {
            testing.expect(t,e.value == expected[i].value)
            testing.expect(t,e.source == expected[i].source)
            testing.expect(t,e.kind == Kind(expected[i].kind))
            testing.expect(t,e.pinned == expected[i].pinned)
        }
        if pass == 0 {
            entries := snapshot(&h)
            defer free_snapshot(entries)
            if !testing.expect(t,save(entries,path)) { return }
        }
    }
}
