package main

import "base:runtime"

menu, pause_item, skip_item, icons, thumbs: Obj

ui_methods :: proc(class: Obj) {
    method(class, "statusClick:", status_click, "v@:@")
    method(class, "windowDidResignKey:", resigned, "v@:@")
    method(class, "controlTextDidChange:", text_changed, "v@:@")
    method(class, "numberOfRowsInTableView:", row_count, "q@:@")
    method(class, "tableView:viewForTableColumn:row:", table_cell, "@@:@@q")
    row_class := objc_allocateClassPair(cls("NSTableRowView"), "MiniCapRow", 0)
    for selector in ([]cstring{"drawBackgroundInRect:", "drawSelectionInRect:"}) {
        method(row_class, selector, draw_row, "v@:{CGRect={CGPoint=dd}{CGSize=dd}}")
    }
    objc_registerClassPair(row_class)
    method(class, "tableView:rowViewForRow:", table_row, "@@:@q")
    method(class, "tableView:didAddRowView:forRow:", style_row, "v@:@@q")
    method(class, "tableViewSelectionDidChange:", focus_changed, "v@:@")
    for action in ([]cstring{"show", "pauseRecording", "skipNext", "cancelQueue", "settings", "erase", "quit", "refresh", "updateMerge"}) {
        method(class, action, ui_action, "v@:")
    }
}

ui_action :: proc "c" (self, cmd: Obj) {
    context = runtime.default_context()
    switch cmd {
    case sel("show"): show()
    case sel("pauseRecording"): pause_recording()
    case sel("skipNext"): skip_next()
    case sel("cancelQueue"): cancel_queue()
    case sel("settings"): settings()
    case sel("erase"): erase()
    case sel("quit"): send(app, "terminate:", Obj(nil))
    case sel("refresh"): refresh()
    case sel("updateMerge"): update_merge()
    }
}

status_click :: proc "c" (self, cmd, sender: Obj) {
    context = runtime.default_context()
    event := obj(app, "currentEvent")
    if msg(int, event, "type") == 4 || msg(int, event, "modifierFlags") & CONTROL_MASK != 0 {
        msg(bool, menu, "popUpMenuPositioningItem:atLocation:inView:", Obj(nil), Point{}, sender)
    } else {
        show()
    }
}

update_status :: proc() {
    send(pause_item, "setState:", int(paused))
    send(skip_item, "setState:", int(skip))
    symbol := paused ? "pause.circle" : skip ? "forward.end" : "clipboard"
    image := obj(cls("NSImage"), "imageWithSystemSymbolName:accessibilityDescription:", ns(symbol), ns("MiniCap"))
    send(obj(status, "button"), "setImage:", image)
}

menu_item :: proc(title: string, action: cstring, key := "") -> Obj {
    item := obj(menu, "addItemWithTitle:action:keyEquivalent:", ns(title), sel(action), ns(key))
    send(item, "setTarget:", controller)
    return item
}

build_menu :: proc() {
    icons = obj(cls("NSCache"), "new")
    send(icons, "setCountLimit:", int(40))
    thumbs = obj(cls("NSCache"), "new")
    send(thumbs, "setCountLimit:", int(32))
    menu = obj(cls("NSMenu"), "new")
    menu_item("Open history", "show")
    pause_item = menu_item("Pause recording", "pauseRecording")
    skip_item = menu_item("Skip next copy", "skipNext")
    menu_item("Cancel queue", "cancelQueue")
    menu_item("Settings…", "settings", ",")
    menu_item("Clear history…", "erase")
    menu_item("Quit MiniCap", "quit", "q")
    update_status()
}

pause_recording :: proc() {
    set_paused(!paused)
    send(prefs, "setBool:forKey:", paused, ns("paused"))
    update_status()
}

skip_next :: proc() {
    enable := !skip
    poll()
    skip = enable
    update_status()
}

erase :: proc() {
    alert := obj(cls("NSAlert"), "new")
    defer release(alert)
    send(alert, "setMessageText:", ns("Clear all history, including pinned items and the queue?"))
    obj(alert, "addButtonWithTitle:", ns("Cancel"))
    obj(alert, "addButtonWithTitle:", ns("Clear history"))
    if msg(int, alert, "runModal") == 1001 { erase_confirmed() }
}

erase_confirmed :: proc() {
    cancel_queue()
    clear_history()
    send(thumbs, "removeAllObjects")
    save(.Clear)
    refresh()
}

settings :: proc() {
    send(panel, "orderOut:", Obj(nil))
    alert := obj(cls("NSAlert"), "new")
    defer release(alert)
    send(alert, "setMessageText:", ns("MiniCap settings"))
    send(alert, "setInformativeText:", ns("Lowering the limit removes older items. Pinned items are kept."))
    box := make_view("NSView", {0,0,320,152})
    add_label(box, "History limit (1 to 5,000)", {0,132,320,18})
    limit := make_view("NSTextField", {0,104,320,24})
    send(limit, "setIntegerValue:", msg(int, prefs, "integerForKey:", ns("limit")))
    add_label(box, "Excluded apps (comma-separated bundle IDs)", {0,68,320,18})
    apps := make_view("NSTextField", {0,40,320,24})
    send(apps, "setPlaceholderString:", ns("com.apple.Safari, com.apple.Terminal"))
    send(apps, "setStringValue:", obj(prefs, "stringForKey:", ns("exclude")))
    keys := make_view("NSPopUpButton", {0,4,320,28})
    send(keys, "addItemsWithTitles:", array(ns("Open history with Cmd+Shift+V"), ns("Open history with Cmd+Shift+B")))
    send(keys, "selectItemAtIndex:", binding)
    for view in ([]Obj{limit, apps, keys}) { send(box, "addSubview:", view) }
    send(alert, "setAccessoryView:", box)
    obj(alert, "addButtonWithTitle:", ns("Save"))
    obj(alert, "addButtonWithTitle:", ns("Cancel"))
    if msg(int, alert, "runModal") != 1000 { return }
    n := msg(int, limit, "integerValue")
    if n < 1 || n > 5000 { NSBeep(); return }
    cancel_queue()
    binding = msg(int, keys, "indexOfSelectedItem")
    send(prefs, "setInteger:forKey:", binding, ns("binding"))
    send(prefs, "setInteger:forKey:", n, ns("limit"))
    send(prefs, "setObject:forKey:", obj(apps, "stringValue"), ns("exclude"))
    set_limit(n)
    register_open()
    save()
}
