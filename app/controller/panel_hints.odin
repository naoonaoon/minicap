package main

import "base:runtime"
import "core:fmt"
import m "../../model"
import c "../cocoa"

help_button: c.Obj
footer_searching: bool
footer_message: bool

shortcut_hint :: proc(buffer: []u8, merging, searching: bool, h: ^m.History) -> string {
    if merging { return tr("Esc  Back        ↵  Paste", "Esc  戻る        ↵  貼り付け") }
    count := len(h.selected)
    if count == 0 {
        if !searching { return "" }
        return tr("Esc  Back        Ctrl+S  Select        ↵  Copy", "Esc  戻る        Ctrl+S  選択        ↵  コピー")
    }
    mod := searching ? "Ctrl+" : ""
    if count == 1 || !m.can_merge(h) {
        return fmt.bprintf(buffer, tr("%d selected        %sS  Select        ↵  Queue",
                                     "%d件選択        %sS  選択        ↵  キュー開始"), count, mod)
    }
    return fmt.bprintf(buffer, tr("%d selected        %sS  Select        %sM  Merge        ↵  Queue",
                                 "%d件選択        %sS  選択        %sM  結合        ↵  キュー開始"), count, mod, mod)
}

show_message :: proc(message: string) {
    footer_message = message != ""
    footer_searching = c.obj(search, "currentEditor") != nil
    merging := !c.msg(bool, preview, "isHidden")
    buffer: [256]u8
    text := message
    if !footer_message {
        text = shortcut_hint(buffer[:], merging, footer_searching, &history)
    }
    c.send(footer, "setStringValue:", c.ns(text))
    c.send(footer, "setHidden:", text == "")
    c.send(footer, "setAlignment:", int(footer_message ? 0 : 2))
    area := HISTORY_FRAME
    if text != "" {
        area.y += 30
        area.h -= 30
    }
    c.send(scroll, "setFrame:", area)
    c.send(preview, "setFrame:", area)
    row := c.msg(int, table, "selectedRow")
    if !merging && row >= 0 { c.send(table, "scrollRowToVisible:", row) }
}

sync_hints :: proc() {
    if !footer_message && footer_searching != (c.obj(search, "currentEditor") != nil) {
        show_message("")
    }
}

panel_updated :: proc "c" (self, cmd, note: c.Obj) {
    context = runtime.default_context()
    if footer != nil { sync_hints() }
}
