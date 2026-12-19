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
    titled_closable_miniaturizable :: 1 | 2 | 4
    w := c.obj(c.obj(panel_class, "alloc"), "initWithContentRect:styleMask:backing:defer:",
               c.Rect{0,0,488,310}, int(titled_closable_miniaturizable | NONACTIVATING_PANEL), int(2), false)
    options.window = w
    c.send(w, "setReleasedWhenClosed:", false)
    c.send(w, "setHidesOnDeactivate:", false)
    c.send(w, "setTitle:", c.ns("MiniCap Settings"))
    c.send(w, "center")
    content := c.obj(w, "contentView")
    keyboard := settings_group(content, "Keyboard", {20,211,448,54})
    ui.add_label(keyboard, "History shortcut", {14,17,240,18})
    keys := ui.make_view("NSPopUpButton", {326,11,106,30})
    c.send(keys, "addItemsWithTitles:", c.array(c.ns("⇧⌘V"), c.ns("⇧⌘B")))
    c.send(keys, "setAccessibilityLabel:", c.ns("History shortcut"))
    c.send(keyboard, "addSubview:", keys)
    options.shortcut = keys

    group := settings_group(content, "History", {20,64,448,104})
    ui.add_label(group, "Unpinned items", {14,72,270,18})
    options.message = ui.add_label(group, "", {14,52,322,17})
    limit := ui.make_view("NSTextField", {345,59,84,26})
    c.send(limit, "setAlignment:", int(1))
    c.send(limit, "setAccessibilityLabel:", c.ns("Unpinned items"))
    c.send(limit, "setDelegate:", controller)
    c.send(group, "addSubview:", limit)
    options.limit = limit
    line := ui.make_view("NSBox", {14,45,414,1})
    c.send(line, "setBoxType:", int(2))
    c.send(group, "addSubview:", line)
    info := ui.add_label(group, "Includes pins and the paste queue.", {14,14,288,18})
    for label in ([]c.Obj{info, options.message}) {
        c.send(label, "setFont:", c.obj(c.cls("NSFont"), "systemFontOfSize:", f64(12)))
        c.send(label, "setTextColor:", c.obj(c.cls("NSColor"), "secondaryLabelColor"))
    }
    erase_button := settings_button(group, "Clear history…", "erase", {303,7,129,32})
    c.send(erase_button, "setHasDestructiveAction:", true)
    c.send(erase_button, "setContentTintColor:", c.obj(c.cls("NSColor"), "systemRedColor"))
    cancel := settings_button(content, "Cancel", "cancelSettings", {298,15,85,32})
    c.send(cancel, "setKeyEquivalent:", c.ns("\x1b"))
    options.save_button = settings_button(content, "Save", "saveSettings", {386,15,84,32})
    c.send(options.save_button, "setKeyEquivalent:", c.ns("\r"))
}
