package main

import c "../cocoa"
import ui "../panel"

settings_button :: proc(parent: c.Obj, title: string, action: cstring, frame: c.Rect) -> c.Obj {
    button := c.obj(c.cls("NSButton"), "buttonWithTitle:target:action:", c.ns(title), controller, c.sel(action))
    c.send(button, "setFrame:", frame)
    c.send(parent, "addSubview:", button)
    return button
}

settings_group :: proc(parent: c.Obj, title: string, frame: c.Rect) -> c.Obj {
    heading := ui.add_label(parent, title, {22,frame.y+frame.h+6,420,19})
    c.send(heading, "setFont:", c.obj(c.cls("NSFont"), "boldSystemFontOfSize:", f64(13)))
    box := ui.make_view("NSBox", frame)
    c.send(box, "setTitlePosition:", int(0))
    c.send(box, "setContentViewMargins:", c.Size{0,0})
    c.send(parent, "addSubview:", box)
    return c.obj(box, "contentView")
}

build_settings :: proc() {
    style :: 1 | 2 | 4 | (1 << 15) | NONACTIVATING_PANEL
    w := c.obj(c.obj(panel_class, "alloc"), "initWithContentRect:styleMask:backing:defer:",
               c.Rect{0,0,488,396}, int(style), int(2), false)
    options.window = w
    c.send(w, "setReleasedWhenClosed:", false)
    c.send(w, "setHidesOnDeactivate:", false)
    c.send(w, "setTitle:", c.ns(tr("MiniCap Settings", "MiniCap 設定")))
    c.send(w, "center")
    c.send(w, "setTitlebarAppearsTransparent:", true)
    content, _ := ui.panel_content(w, 20)
    keyboard := settings_group(content, tr("General", "一般"), {20,211,448,104})
    ui.add_label(keyboard, tr("Language", "言語"), {14,68,240,18})
    options.language = ui.make_view("NSPopUpButton", {305,62,127,30})
    c.send(options.language, "addItemsWithTitles:", c.array(c.ns("English"), c.ns("Japanese")))
    c.send(options.language, "setAccessibilityLabel:", c.ns(tr("Language", "言語")))
    c.send(keyboard, "addSubview:", options.language)
    divider := ui.make_view("NSBox", {14,51,414,1})
    c.send(divider, "setBoxType:", int(2))
    c.send(keyboard, "addSubview:", divider)
    ui.add_label(keyboard, tr("History shortcut", "履歴を開くショートカット"), {14,17,240,18})
    keys := ui.make_view("NSPopUpButton", {305,11,127,30})
    c.send(keys, "addItemsWithTitles:", c.array(c.ns("⇧⌘V"), c.ns("⇧⌘B")))
    c.send(keys, "setAccessibilityLabel:", c.ns(tr("History shortcut", "履歴を開くショートカット")))
    c.send(keyboard, "addSubview:", keys)
    options.shortcut = keys

    group := settings_group(content, tr("History", "履歴"), {20,64,448,104})
    ui.add_label(group, tr("Unpinned items", "ピン留めを除く保存件数"), {14,72,270,18})
    options.message = ui.add_label(group, "", {14,52,322,17})
    limit := ui.make_view("NSTextField", {345,59,84,26})
    c.send(limit, "setAlignment:", int(1))
    c.send(limit, "setAccessibilityLabel:", c.ns(tr("Unpinned items", "ピン留めを除く保存件数")))
    c.send(limit, "setDelegate:", controller)
    c.send(group, "addSubview:", limit)
    options.limit = limit
    line := ui.make_view("NSBox", {14,45,414,1})
    c.send(line, "setBoxType:", int(2))
    c.send(group, "addSubview:", line)
    info := ui.add_label(group, tr("Includes pins and the paste queue.", "ピン留めと貼り付けキューも消去します。"), {14,14,288,18})
    for label in ([]c.Obj{info, options.message}) {
        c.send(label, "setFont:", c.obj(c.cls("NSFont"), "systemFontOfSize:", f64(12)))
        c.send(label, "setTextColor:", c.obj(c.cls("NSColor"), "secondaryLabelColor"))
    }
    erase_button := settings_button(group, tr("Clear history…", "履歴を消去…"), "erase", {303,7,129,32})
    c.send(erase_button, "setHasDestructiveAction:", true)
    c.send(erase_button, "setContentTintColor:", c.obj(c.cls("NSColor"), "systemRedColor"))
    cancel := settings_button(content, tr("Cancel", "キャンセル"), "cancelSettings", {298,15,85,32})
    c.send(cancel, "setKeyEquivalent:", c.ns("\x1b"))
    options.save_button = settings_button(content, tr("Save", "保存"), "saveSettings", {386,15,84,32})
    c.send(options.save_button, "setKeyEquivalent:", c.ns("\r"))
}
