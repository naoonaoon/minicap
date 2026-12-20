package main

import "base:runtime"
import c "../cocoa"
import ui "../panel"

ui_methods :: proc(class: c.Obj) {
    c.method(class, "windowDidUpdate:", panel_updated, "v@:@")
    c.method(class, "pickRow:", pick_row, "v@:@")
    c.method(class, "mouseEntered:", hover_picker, "v@:@")
    c.method(class, "mouseExited:", hover_picker, "v@:@")
    c.method(class, "statusClick:", status_click, "v@:@")
    c.method(class, "windowDidResignKey:", resigned, "v@:@")
    c.method(class, "controlTextDidChange:", text_changed, "v@:@")
    c.method(class, "numberOfRowsInTableView:", row_count, "q@:@")
    c.method(class, "tableView:viewForTableColumn:row:", table_cell, "@@:@@q")
    row_class := c.objc_allocateClassPair(c.cls("NSTableRowView"), "MiniCapRow", 0)
    for selector in ([]cstring{"drawBackgroundInRect:", "drawSelectionInRect:"}) {
        c.method(row_class, selector, ui.draw_row, "v@:{CGRect={CGPoint=dd}{CGSize=dd}}")
    }
    c.objc_registerClassPair(row_class)
    c.method(class, "tableView:rowViewForRow:", table_row, "@@:@q")
    c.method(class, "tableView:didAddRowView:forRow:", style_row, "v@:@@q")
    c.method(class, "tableViewSelectionDidChange:", focus_changed, "v@:@")
    for action in ([]cstring{"toggleLogin", "pauseRecording", "settings", "saveSettings", "cancelSettings", "showGuide", "closeGuide", "updateGuide", "erase", "quit", "refresh", "updateMerge"}) {
        c.method(class, action, ui_action, "v@:")
    }
}

ui_action :: proc "c" (self, cmd: c.Obj) {
    context = runtime.default_context()
    switch cmd {
    case c.sel("toggleLogin"): toggle_login()
    case c.sel("pauseRecording"): pause_recording()
    case c.sel("saveSettings"): save_settings()
    case c.sel("cancelSettings"): c.send(options.window, "close")
    case c.sel("settings"): settings()
    case c.sel("showGuide"): show_guide()
    case c.sel("closeGuide"): close_guide()
    case c.sel("updateGuide"): update_guide()
    case c.sel("erase"): erase()
    case c.sel("quit"): c.send(app, "terminate:", c.Obj(nil))
    case c.sel("refresh"): refresh()
    case c.sel("updateMerge"): update_merge()
    }
}
