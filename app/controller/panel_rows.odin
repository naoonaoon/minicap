package main

import "base:runtime"
import c "../cocoa"
import ui "../panel"

table_row :: proc "c" (self, cmd, sender: c.Obj, row: int) -> c.Obj {
    context = runtime.default_context()
    return ui.make_view("MiniCapRow", c.msg(c.Rect, sender, "rectOfRow:", row))
}

style_row :: proc "c" (self, cmd, sender, view: c.Obj, row: int) {
    context = runtime.default_context()
    item: View
    color := c.obj(sender, "backgroundColor")
    if get_view(row, &item) && item.rank > 0 {
        color = c.obj(c.cls("NSColor"), "unemphasizedSelectedContentBackgroundColor")
    }
    c.send(view, "setBackgroundColor:", color)
}

FOCUS_TAG :: 1

focus_changed :: proc "c" (self, cmd, note: c.Obj) {
    context = runtime.default_context()
    selected := c.msg(int, table, "selectedRow")
    visible := c.msg(c.Range, table, "rowsInRect:", c.msg(c.Rect, table, "visibleRect"))
    for row in visible.location..<visible.location+visible.length {
        cell := c.obj(table, "viewAtColumn:row:makeIfNecessary:", int(0), row, false)
        c.send(c.obj(cell, "viewWithTag:", int(FOCUS_TAG)), "setHidden:", row != selected)
    }
}
