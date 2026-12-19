package model

import "core:testing"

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
