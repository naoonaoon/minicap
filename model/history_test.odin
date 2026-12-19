package model

import "core:testing"
import "core:os"
import "core:strings"

@(test)
search_and_eviction :: proc(t: ^testing.T) {
    h := History{limit=2}
    defer destroy(&h)
    rows: [dynamic]int
    defer delete(rows)
    record(&h,"日本語AbC","",.Text)
    record(&h,"https://example.org","",.URL)
    record(&h,"日本語AbC","updated",.Text)
    search(&h,"語aB",.All,&rows)
    testing.expect(t,len(rows)==1 && rows[0]==0 && h.items[0].source=="updated")
    search(&h,"",.URL,&rows)
    testing.expect(t,len(rows)==1 && rows[0]==1)
    h.items[1].pinned=true
    record(&h,"x","",.Text)
    record(&h,"y","",.Text)
    testing.expect(t,len(h.items)==3 && h.items[2].pinned)
    remove(&h,2)
    testing.expect(t,len(h.items)==2)
}

@(test)
paste_order :: proc(t: ^testing.T) {
    h := History{limit=3}
    defer destroy(&h)
    q: Queue
    defer cancel(&q)
    record(&h,"a","",.Text)
    record(&h,"b","",.URL)
    record(&h,"c","",.Text)
    toggle(&h,0)
    toggle(&h,2)
    for sep in ([]string{"\n",","," ","\t",""}) {
        result,ok := merge(&h,sep)
        testing.expect(t,ok && len(result)==2+len(sep) && result[0]=='c' && result[1:len(result)-1]==sep && result[len(result)-1]=='a')
        delete(result)
    }
    start(&q,&h)
    testing.expect(t,q.clips[0].value=="c" && q.clips[1].value=="a")
    record(&h,"image","",.Image)
    toggle(&h,0)
    _,ok := merge(&h," ")
    testing.expect(t,!ok && len(h.selected)==2)
    testing.expect(t,q.clips[0].value=="c")
    advance(&q)
    testing.expect(t,remaining(&q)==1 && q.clips[q.cursor].value=="a")
    advance(&q)
    testing.expect(t,remaining(&q)==0)
    start(&q,&h)
    cancel(&q)
    testing.expect(t,remaining(&q)==0)
}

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
selection_order_across_filters :: proc(t: ^testing.T) {
    h := History{limit=3}
    defer destroy(&h)
    rows: [dynamic]int
    defer delete(rows)
    record(&h,"a","",.Text)
    record(&h,"b","",.URL)
    record(&h,"c","",.Text)
    toggle(&h,0)
    toggle(&h,2)
    toggle(&h,1)
    search(&h,"",.Text,&rows)
    if !testing.expect(t,len(rows)==2) { return }
    toggle(&h,rows[0])
    pair,ok := merge(&h,",")
    defer delete(pair)
    testing.expect(t,ok && pair=="a,b")
    toggle(&h,rows[0])
    all,merged := merge(&h,",")
    defer delete(all)
    testing.expect(t,merged && all=="a,b,c")
    search(&h,"",.URL,&rows)
    if !testing.expect(t,len(rows)==1) { return }
    remove(&h,rows[0])
    rest,valid := merge(&h,",")
    defer delete(rest)
    testing.expect(t,valid && rest=="a,c")
}

@(test)
active_queue_survives_eviction :: proc(t: ^testing.T) {
    h := History{limit=3}
    defer destroy(&h)
    q: Queue
    defer cancel(&q)
    record(&h,"https://example.org","",.URL)
    record(&h,"last","",.Text)
    record(&h,"first","",.Text)
    toggle(&h,0)
    toggle(&h,2)
    toggle(&h,1)
    start(&q,&h)
    advance(&q)
    record(&h,"replacement","",.Text)
    testing.expect(t,len(h.items)==3 && h.items[2].value=="last")
    testing.expect(t,remaining(&q)==2 && q.clips[q.cursor].kind==.URL && q.clips[q.cursor].value=="https://example.org")
    advance(&q)
    testing.expect(t,remaining(&q)==1 && q.clips[q.cursor].value=="last")
    advance(&q)
    testing.expect(t,remaining(&q)==0)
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
queue_releases_images_on_finish_or_cancel :: proc(t: ^testing.T) {
    h := History{limit=2}
    defer destroy(&h)
    q: Queue
    defer cancel(&q)
    record(&h,"image.png","",.Image)
    record(&h,"last","",.Text)
    toggle(&h,1)
    toggle(&h,0)
    start(&q,&h)
    testing.expect(t,!advance(&q))
    testing.expect(t,advance(&q))
    testing.expect(t,!cancel(&q))
    start(&q,&h)
    testing.expect(t,cancel(&q))
    toggle(&h,1)
    start(&q,&h)
    testing.expect(t,!advance(&q))
}

@(test)
delayed_paste_destination :: proc(t: ^testing.T) {
    p := Pending_Paste{pid=42,change=7,generation=3,queued=true}
    testing.expect(t,can_deliver(p,42,7,3))
    testing.expect(t,!can_deliver(p,43,7,3))
    testing.expect(t,!can_deliver(p,42,8,3))
    testing.expect(t,!can_deliver(p,42,7,4))
    p.queued = false
    testing.expect(t,can_deliver(p,42,7,4))
    testing.expect(t,!can_deliver(p,43,7,4))
    testing.expect(t,!can_deliver(p,42,8,4))
    p.pid = 0
    testing.expect(t,!can_deliver(p,0,7,4))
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
