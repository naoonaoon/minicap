package main

import m "../../model"
import c "../cocoa"
import ui "../panel"

handle_preview :: proc(key: ui.Panel_Key) -> bool {
    if key == .Escape {
        preview_mode(false)
        if search_selection.location != NOT_FOUND {
            c.msg(bool, panel, "makeFirstResponder:", search)
            c.send(c.obj(search, "currentEditor"), "setSelectedRange:", search_selection)
        }
        show_message("")
    } else if key == .Return {
        put(c.auto_release(c.obj(c.obj(preview_text, "string"), "copy")), .Text, .Once)
    } else { return false }
    return true
}

preview_mode :: proc(on: bool) {
    c.send(preview, "setHidden:", !on)
    c.send(separators, "setHidden:", !on)
    for view in ([]c.Obj{scroll, search, filters, help_button}) { c.send(view, "setHidden:", on) }
    if !on { c.send(preview_text, "setString:", c.ns("")) }
    c.msg(bool, panel, "makeFirstResponder:", on ? preview_text : table)
}

update_merge :: proc() {
    choices := [?]string{"\n", ",", " ", "\t", ""}
    text, ok := m.merge(&history, choices[c.msg(int, separators, "selectedSegment")])
    if !ok {
        if !c.msg(bool, preview, "isHidden") { preview_mode(false) }
        show_message(tr("Only text and URLs can be merged.", "結合できるのはテキストとURLだけです。"))
        return
    }
    defer delete(text)
    c.send(preview_text, "setString:", c.ns(text))
    preview_mode(true)
    show_message("")
}
