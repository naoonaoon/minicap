package model

import "core:testing"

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
