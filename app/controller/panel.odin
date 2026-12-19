package main

import "base:runtime"
import m "../../model"
import c "../cocoa"

panel, search, table, footer, hud, hint, preview, preview_text, separators, scroll, filters: c.Obj
search_selection: c.Range

NONACTIVATING_PANEL :: 1 << 7
FULL_SCREEN_AUXILIARY :: 1 << 8
NOT_FOUND :: max(int)

segments :: proc(parent: c.Obj, factory: cstring, items: c.Obj, action: cstring, frame: c.Rect) -> c.Obj {
    control := c.obj(c.cls("NSSegmentedControl"), factory, items, int(0), controller, c.sel(action))
    c.send(control, "setFrame:", frame)
    c.send(control, "setSelectedSegment:", int(0))
    c.send(parent, "addSubview:", control)
    return control
}

show :: proc() {
    if c.msg(bool, panel, "isVisible") { c.send(panel, "orderOut:", c.Obj(nil)); return }
    if panel == nil { build_panel() }
    poll()
    clear(&history.selected)
    preview_mode(false)
    c.send(search, "setStringValue:", c.ns(""))
    refresh()
    c.send(panel, "center")
    c.send(panel, "makeKeyAndOrderFront:", c.Obj(nil))
    c.msg(bool, panel, "makeFirstResponder:", table)
}

resigned :: proc "c" (self, cmd, note: c.Obj) {
    context = runtime.default_context()
    c.send(panel, "orderOut:", c.Obj(nil))
}

text_changed :: proc "c" (self, cmd, note: c.Obj) {
    context = runtime.default_context()
    if c.obj(note, "object") == options.limit { validate_settings(); return }
    refresh()
}

row_count :: proc "c" (self, cmd, sender: c.Obj) -> int {
    return len(rows)
}

select_row :: proc(index: int) {
    if len(rows) == 0 { return }
    row := clamp(index, 0, len(rows)-1)
    indices := c.obj(c.cls("NSIndexSet"), "indexSetWithIndex:", row)
    c.send(table, "selectRowIndexes:byExtendingSelection:", indices, false)
    c.send(table, "scrollRowToVisible:", row)
}

refresh :: proc(row := 0) {
    if panel == nil { return }
    count := search_rows(c.str(c.obj(search, "stringValue")), m.Filter(c.msg(int, filters, "selectedSegment")))
    c.send(table, "reloadData")
    select_row(row)
    if !c.msg(bool, preview, "isHidden") {
        if len(history.selected) >= 2 { update_merge(); return }
        preview_mode(false)
    }
    show_message(count > 0 ? "" : len(history.items) > 0 ? "No matching items" : "Copy something to start your history")
}

show_message :: proc(message: string) {
    c.send(footer, "setStringValue:", c.ns(message))
    c.send(footer, "setHidden:", len(message) == 0)
    area := c.msg(c.Rect, preview, "frame")
    if len(message) > 0 {
        area.y += 30
        area.h -= 30
    }
    c.send(scroll, "setFrame:", area)
}
