package main

import "core:fmt"
import c "../cocoa"
import ui "../panel"

show_next :: proc() {
    item: View
    left := next_view(&item)
    if left == 0 { cancel_queue(); return }
    if hud == nil {
        hud = c.obj(c.obj(c.cls("NSPanel"), "alloc"), "initWithContentRect:styleMask:backing:defer:",
                  c.Rect{0,0,440,46}, int(NONACTIVATING_PANEL), int(2), false)
        c.send(hud, "setLevel:", int(3))
        c.send(hud, "setHidesOnDeactivate:", false)
        c.send(hud, "setIgnoresMouseEvents:", true)
        c.send(hud, "setCollectionBehavior:", int(1 | FULL_SCREEN_AUXILIARY))
        content, uses_glass := ui.panel_content(hud, 23)
        label_frame := uses_glass ? c.Rect{16,13,408,20} : c.Rect{10,12,420,20}
        hint = ui.add_label(content, "", label_frame)
        c.send(hint, "setLineBreakMode:", int(4))
    }
    screen := c.msg(c.Rect, c.obj(c.cls("NSScreen"), "mainScreen"), "visibleFrame")
    c.send(hud, "setFrameOrigin:", c.Point{screen.x + screen.w - 460, screen.y + 24})
    buffer: [32]u8
    prefix := c.ns(fmt.bprintf(buffer[:], "%d left    ", left))
    value := c.ns(item.kind == .Image ? "Image" : item.value)
    c.send(hint, "setStringValue:", c.obj(prefix, "stringByAppendingString:", value))
    c.send(hud, "orderFrontRegardless")
}
