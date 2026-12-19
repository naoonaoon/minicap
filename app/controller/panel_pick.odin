package main

import "base:runtime"
import c "../cocoa"

toggle_row :: proc(row: int) {
    if row < 0 || row >= len(rows) { return }
    toggle(row)
    c.send(table, "reloadData")
    select_row(row)
    show_message("")
}

pick_row :: proc "c" (self, cmd, button: c.Obj) {
    context = runtime.default_context()
    toggle_row(c.msg(int, table, "rowForView:", button))
}

add_picker :: proc(cell, icon: c.Obj, selected: bool) {
    button := c.obj(c.cls("NSButton"), "checkboxWithTitle:target:action:", c.ns(""), controller, c.sel("pickRow:"))
    c.send(button, "setFrame:", c.Rect{12,5,22,22})
    c.send(button, "setState:", int(selected ? 1 : 0))
    c.send(button, "setAccessibilityLabel:", c.ns(tr("Select or deselect", "選択・解除")))
    c.send(button, "setHidden:", true)
    c.send(cell, "addSubview:", button)
    info := c.obj(c.cls("NSMutableDictionary"), "dictionaryWithObject:forKey:", button, c.ns("button"))
    c.send(info, "setObject:forKey:", icon, c.ns("icon"))
    // Enter/exit while the panel is key, clipped to the visible portion of the cell.
    area := c.obj(c.obj(c.cls("NSTrackingArea"), "alloc"), "initWithRect:options:owner:userInfo:",
                  c.Rect{}, int(1 | 0x20 | 0x200), controller, info)
    c.send(cell, "addTrackingArea:", area)
    c.release(area)
}

hover_picker :: proc "c" (self, cmd, event: c.Obj) {
    context = runtime.default_context()
    info := c.obj(c.obj(event, "trackingArea"), "userInfo")
    show_picker(info, cmd == c.sel("mouseEntered:"))
}

show_picker :: proc(info: c.Obj, entered: bool) {
    button := c.obj(info, "objectForKey:", c.ns("button"))
    if entered {
        searching := c.obj(search, "currentEditor") != nil
        tip := searching ? tr("Select / Deselect (Ctrl+S)", "選択・解除 (Ctrl+S)") : tr("Select / Deselect (S)", "選択・解除 (S)")
        c.send(button, "setToolTip:", c.ns(tip))
    }
    c.send(c.obj(info, "objectForKey:", c.ns("icon")), "setHidden:", entered)
    c.send(button, "setHidden:", !entered)
}
