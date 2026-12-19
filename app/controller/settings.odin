package main

import c "../cocoa"
import ui "../panel"

settings :: proc() {
    c.send(panel, "orderOut:", c.Obj(nil))
    alert := c.obj(c.cls("NSAlert"), "new")
    defer c.release(alert)
    c.send(alert, "setMessageText:", c.ns("MiniCap settings"))
    c.send(alert, "setInformativeText:", c.ns("Lowering the limit removes older items. Pinned items are kept."))
    box := ui.make_view("NSView", {0,0,320,152})
    ui.add_label(box, "History limit (1 to 5,000)", {0,132,320,18})
    limit := ui.make_view("NSTextField", {0,104,320,24})
    c.send(limit, "setIntegerValue:", c.msg(int, prefs, "integerForKey:", c.ns("limit")))
    ui.add_label(box, "Excluded apps (comma-separated bundle IDs)", {0,68,320,18})
    apps := ui.make_view("NSTextField", {0,40,320,24})
    c.send(apps, "setPlaceholderString:", c.ns("com.apple.Safari, com.apple.Terminal"))
    c.send(apps, "setStringValue:", c.obj(prefs, "stringForKey:", c.ns("exclude")))
    keys := ui.make_view("NSPopUpButton", {0,4,320,28})
    c.send(keys, "addItemsWithTitles:", c.array(c.ns("Open history with Cmd+Shift+V"), c.ns("Open history with Cmd+Shift+B")))
    c.send(keys, "selectItemAtIndex:", binding)
    for view in ([]c.Obj{limit, apps, keys}) { c.send(box, "addSubview:", view) }
    c.send(alert, "setAccessoryView:", box)
    c.obj(alert, "addButtonWithTitle:", c.ns("Save"))
    c.obj(alert, "addButtonWithTitle:", c.ns("Cancel"))
    if c.msg(int, alert, "runModal") != 1000 { return }
    n := c.msg(int, limit, "integerValue")
    if n < 1 || n > 5000 { NSBeep(); return }
    cancel_queue()
    binding = c.msg(int, keys, "indexOfSelectedItem")
    c.send(prefs, "setInteger:forKey:", binding, c.ns("binding"))
    c.send(prefs, "setInteger:forKey:", n, c.ns("limit"))
    c.send(prefs, "setObject:forKey:", c.obj(apps, "stringValue"), c.ns("exclude"))
    set_limit(n)
    register_open()
    save()
}
