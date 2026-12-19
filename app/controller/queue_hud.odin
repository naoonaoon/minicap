package main

import "core:fmt"
import m "../../model"
import c "../cocoa"
import ui "../panel"

hud_count, hud_icon, hud_stack: c.Obj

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
        content, _ := ui.panel_content(hud, 23)
        hud_stack = ui.make_view("NSImageView", {16,13,20,20})
        c.send(hud_stack, "setImage:", c.obj(c.cls("NSImage"), "imageWithSystemSymbolName:accessibilityDescription:",
                                        c.ns("square.stack.3d.up"), c.ns(tr("Paste queue", "貼り付けキュー"))))
        c.send(hud_stack, "setContentTintColor:", c.obj(c.cls("NSColor"), "controlAccentColor"))
        c.send(content, "addSubview:", hud_stack)
        hud_count = ui.add_label(content, "", {41,15,78,16})
        c.send(hud_count, "setFont:", c.obj(c.cls("NSFont"), "systemFontOfSize:weight:", f64(12), f64(0.23)))
        divider := ui.make_view("NSBox", {122,13,1,20})
        c.send(divider, "setBoxType:", int(2))
        c.send(content, "addSubview:", divider)
        hud_icon = ui.make_view("NSImageView", {134,13,20,20})
        c.send(hud_icon, "setContentTintColor:", c.obj(c.cls("NSColor"), "secondaryLabelColor"))
        c.send(content, "addSubview:", hud_icon)
        hint = ui.add_label(content, "", {160,14,264,18})
        c.send(hint, "setMaximumNumberOfLines:", int(1))
        c.send(hint, "setLineBreakMode:", int(4))
    }
    screen := c.msg(c.Rect, c.obj(c.cls("NSScreen"), "mainScreen"), "visibleFrame")
    c.send(hud, "setFrameOrigin:", c.Point{screen.x + screen.w - 460, screen.y + 24})
    update_hud(item, left)
    c.send(hud, "orderFrontRegardless")
}

update_hud :: proc(item: View, left: int) {
    filter := [m.Kind]m.Filter{.Text = .Text, .URL = .URL, .Image = .Image}
    c.send(hud_icon, "setImage:", c.obj(filters, "imageForSegment:", int(filter[item.kind])))
    buffer: [32]u8
    c.send(hud_count, "setStringValue:", c.ns(fmt.bprintf(buffer[:], tr("%d left", "残り%d件"), left)))
    value := c.ns(item.kind == .Image ? tr("Image", "画像") : item.value)
    c.send(hint, "setStringValue:", c.obj(value, "stringByReplacingOccurrencesOfString:withString:", c.ns("\n"), c.ns("  ")))
}
