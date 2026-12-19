package main

import c "../cocoa"
import ui "../panel"

handle :: proc(event: c.Obj) -> bool {
    if !c.msg(bool, panel, "isKeyWindow") || c.obj(event, "window") != panel { return false }
    editor := c.obj(search, "currentEditor")
    if c.msg(bool, editor, "hasMarkedText") { return false }
    mods := c.msg(int, event, "modifierFlags") & (ui.COMMAND_MASK | ui.CONTROL_MASK | ui.OPTION_MASK | ui.SHIFT_MASK)
    key := ui.Panel_Key(c.msg(u16, event, "keyCode"))
    question := (mods == ui.SHIFT_MASK || mods == 0) && c.str(c.obj(event, "charactersIgnoringModifiers")) == "?"
    if guide != nil {
        if key == .Escape || question && !c.msg(bool, event, "isARepeat") { close_guide() }
        return true
    }
    if editor == nil && question && c.msg(bool, preview, "isHidden") {
        if !c.msg(bool, event, "isARepeat") { show_guide() }
        return true
    }
    if key == .Return && mods & (ui.COMMAND_MASK | ui.CONTROL_MASK) != 0 { return true }
    merging := !c.msg(bool, preview, "isHidden")
    command := mods & ui.COMMAND_MASK != 0
    if command && (!merging || mods == ui.COMMAND_MASK) {
        text := c.str(c.obj(event, "charactersIgnoringModifiers"))
        if len(text) == 1 && text[0] >= '1' && text[0] <= '5' {
            c.send(merging ? separators : filters, "setSelectedSegment:", int(text[0] - '1'))
            if merging { update_merge() } else { refresh() }
            return true
        }
    }
    if merging { return handle_preview(key) }
    searching := editor != nil
    row := c.msg(int, table, "selectedRow")
    if mods == 0 && searching && key == .Escape {
        c.msg(bool, panel, "makeFirstResponder:", table)
        sync_hints()
        return true
    }
    if mods == 0 && !searching && key == .Slash {
        c.msg(bool, panel, "makeFirstResponder:", search)
        sync_hints()
        return true
    }
    if mods == (searching ? ui.CONTROL_MASK : 0) {
        #partial switch key {
        case .J: select_row(row+1); return true
        case .K: select_row(row-1); return true
        case .S:
            if !c.msg(bool, event, "isARepeat") { toggle_row(row) }
            return true
        case .M:
            if len(history.selected) < 2 {
                show_message(tr("Select at least two items to merge.", "結合する項目を2件以上選んでください。"))
            } else {
                search_selection = searching ? c.msg(c.Range, editor, "selectedRange") : c.Range{NOT_FOUND,0}
                update_merge()
            }
            return true
        }
    }
    if command && key == .Comma { settings(); return true }
    #partial switch key {
    case .Escape: c.send(panel, "orderOut:", c.Obj(nil))
    case .Up: select_row(row-1)
    case .Down: select_row(row+1)
    case .P, .D:
        if mods != 0 || searching { return false }
        if row >= 0 && !c.msg(bool, event, "isARepeat") {
            edit(row, key == .P)
            if c.msg(bool, options.window, "isVisible") { validate_settings() }
            save()
            refresh(row)
        }
    case .Return:
        if len(history.selected) > 0 { begin_queue() } else { put_selection(.Copy_Only) }
    case: return false
    }
    return true
}
