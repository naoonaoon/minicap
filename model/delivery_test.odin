package model

import "core:testing"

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
