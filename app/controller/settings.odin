package main

import "core:fmt"
import c "../cocoa"

Settings_Window :: struct {
    window, limit, shortcut, message, save_button: c.Obj,
}

options: Settings_Window

settings :: proc() {
    c.send(panel, "orderOut:", c.Obj(nil))
    if options.window == nil { build_settings() }
    if !c.msg(bool, options.window, "isVisible") {
        c.send(options.limit, "setIntegerValue:", history.limit)
        c.send(options.shortcut, "selectItemAtIndex:", binding)
        validate_settings()
    }
    c.send(options.window, "makeKeyAndOrderFront:", c.Obj(nil))
}

validate_settings :: proc() -> int {
    value := c.str(c.obj(options.limit, "stringValue"))
    n := 0
    for ch in value {
        if ch < '0' || ch > '9' { n = 0; break }
        n = n*10 + int(ch-'0')
        if n > 5000 { n = 0; break }
    }
    text := "Keep 1 to 5,000. Pinned items stay."
    color: cstring = "secondaryLabelColor"
    buffer: [96]byte
    if n == 0 {
        text = "Enter a whole number from 1 to 5,000."
        color = "systemRedColor"
    } else if n < history.limit {
        removed := -n
        for item in history.items {
            if !item.pinned { removed += 1 }
        }
        if removed > 0 {
            text = removed == 1 ? "Saving removes the oldest unpinned item." :
                   fmt.bprintf(buffer[:], "Saving removes the %d oldest unpinned items.", removed)
            color = "systemOrangeColor"
        }
    }
    c.send(options.message, "setStringValue:", c.ns(text))
    c.send(options.message, "setTextColor:", c.obj(c.cls("NSColor"), color))
    c.send(options.save_button, "setEnabled:", n != 0)
    return n
}

save_settings :: proc() {
    n := validate_settings()
    if n == 0 { return }
    choice := c.msg(int, options.shortcut, "indexOfSelectedItem")
    if choice != binding {
        binding = choice
        c.send(prefs, "setInteger:forKey:", binding, c.ns("binding"))
        register_open()
    }
    if n != history.limit {
        c.send(prefs, "setInteger:forKey:", n, c.ns("limit"))
        set_limit(n)
        save()
        refresh()
    }
    c.send(options.window, "close")
}
