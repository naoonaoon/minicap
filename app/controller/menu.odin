package main

import "base:runtime"
import c "../cocoa"
import ui "../panel"

menu, pause_item, icons, thumbs: c.Obj

status_click :: proc "c" (self, cmd, sender: c.Obj) {
    context = runtime.default_context()
    event := c.obj(app, "currentEvent")
    if c.msg(int, event, "type") == 4 || c.msg(int, event, "modifierFlags") & ui.CONTROL_MASK != 0 {
        c.msg(bool, menu, "popUpMenuPositioningItem:atLocation:inView:", c.Obj(nil), c.Point{}, sender)
    } else {
        show()
    }
}

update_status :: proc() {
    c.send(pause_item, "setTitle:", c.ns(paused ? "Resume" : "Pause"))
    image := c.obj(c.cls("NSImage"), "imageNamed:", c.ns("MiniCapTemplate"))
    if paused {
        image = c.obj(c.cls("NSImage"), "imageWithSystemSymbolName:accessibilityDescription:",
                      c.ns("pause.circle"), c.ns("MiniCap"))
    }
    c.send(c.obj(status, "button"), "setImage:", image)
}

menu_item :: proc(title: string, action: cstring, key := "") -> c.Obj {
    item := c.obj(menu, "addItemWithTitle:action:keyEquivalent:", c.ns(title), c.sel(action), c.ns(key))
    c.send(item, "setTarget:", controller)
    return item
}

build_menu :: proc() {
    icons = c.obj(c.cls("NSCache"), "new")
    c.send(icons, "setCountLimit:", int(40))
    thumbs = c.obj(c.cls("NSCache"), "new")
    c.send(thumbs, "setCountLimit:", int(32))
    menu = c.obj(c.cls("NSMenu"), "new")
    header := c.obj(menu, "addItemWithTitle:action:keyEquivalent:", c.ns(""), c.Obj(nil), c.ns(""))
    c.send(header, "setEnabled:", false)
    c.send(header, "setView:", menu_header())
    c.send(menu, "addItem:", c.obj(c.cls("NSMenuItem"), "separatorItem"))
    pause_item = menu_item("Pause", "pauseRecording")
    menu_item("Settings…", "settings", ",")
    c.send(menu, "addItem:", c.obj(c.cls("NSMenuItem"), "separatorItem"))
    menu_item("Quit", "quit", "q")
    update_status()
}

pause_recording :: proc() {
    set_paused(!paused)
    c.send(prefs, "setBool:forKey:", paused, c.ns("paused"))
    update_status()
}

erase :: proc() {
    alert := c.obj(c.cls("NSAlert"), "new")
    defer c.release(alert)
    c.send(alert, "setMessageText:", c.ns("Clear all history, including pinned items and the queue?"))
    c.obj(alert, "addButtonWithTitle:", c.ns("Cancel"))
    c.obj(alert, "addButtonWithTitle:", c.ns("Clear history"))
    if c.msg(int, alert, "runModal") == 1001 {
        erase_confirmed()
        validate_settings()
    }
}

erase_confirmed :: proc() {
    cancel_queue()
    clear_history()
    c.send(thumbs, "removeAllObjects")
    save(.Clear)
    refresh()
}
