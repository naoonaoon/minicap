package main

import "base:runtime"
import m "../../model"
import c "../cocoa"
import keys "../delivery"
import ui "../panel"

Delivery_Mode :: enum { Copy_Only, Once, Queued }

busy: bool
when SMOKE {
    sent_keys: int
}

paste :: proc "c" (self, cmd: c.Obj) {
    context = runtime.default_context()
    put_selection(.Once)
}

put_selection :: proc(mode: Delivery_Mode) {
    item: View
    if get_view(c.msg(int, table, "selectedRow"), &item) { put(c.ns(item.value), item.kind, mode) }
}

// Only one delayed Cmd+V can be in flight. All accesses run on the main queue.
delivery: m.Pending_Paste

put :: proc(text: c.Obj, kind: m.Kind, mode: Delivery_Mode) {
    if busy { NSBeep(); return }
    poll()
    if !write_clip(text, kind) { NSBeep(); return }
    c.send(panel, "orderOut:", c.Obj(nil))
    if mode == .Copy_Only { return }
    if !can_paste() {
        paste_denied(mode == .Queued)
        return
    }
    delivery = {c.msg(i32, front_app(), "processIdentifier"), change, generation, mode == .Queued}
    busy = true
    c.after(60, deliver)
}

deliver :: proc "c" (_: rawptr) {
    context = runtime.default_context()
    busy = false
    pid := c.msg(i32, front_app(), "processIdentifier")
    if c.msg(bool, options.window, "isKeyWindow") ||
       !m.can_deliver(delivery, pid, c.msg(int, board, "changeCount"), generation) {
        if delivery.queued && delivery.generation == generation && !can_paste() { cancel_queue() }
        return
    }
    if !can_paste() {
        paste_denied(delivery.queued)
        return
    }
    for down in ([]bool{true, false}) {
        key := keys.CGEventCreateKeyboardEvent(nil, keys.KEY_V, down)
        if key == nil { return }
        defer keys.CFRelease(key)
        keys.CGEventSetFlags(key, ui.COMMAND_MASK)
        when SMOKE {
            assert(keys.CGEventGetIntegerValueField(key, 9) == keys.KEY_V)
            assert(keys.CGEventGetFlags(key) & ui.COMMAND_MASK != 0)
            assert(keys.CGEventGetType(key) == (down ? 10 : 11))
            sent_keys += 1
        } else {
            keys.CGEventPostToPid(delivery.pid, key)
        }
    }
    if delivery.queued {
        if m.advance(&queue) { save() }
        show_next()
    }
}
