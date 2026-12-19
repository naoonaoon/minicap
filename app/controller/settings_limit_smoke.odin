package main

import c "../cocoa"

when SMOKE {
    check_limit_warning :: proc() {
        show()
        assert(len(rows) == 2 && press("p"))
        settings()
        c.send(options.limit, "setIntegerValue:", int(1))
        c.send(c.obj(c.cls("NSNotificationCenter"), "defaultCenter"),
               "postNotificationName:object:", c.ns("NSControlTextDidChangeNotification"), options.limit)
        assert(c.str(c.obj(options.message, "stringValue")) == "Keep 1 to 5,000. Pinned items stay.")

        show()
        assert(press("p") && visible(options.window))
        c.send(options.window, "makeKeyAndOrderFront:", c.Obj(nil))
        assert(c.msg(bool, options.window, "isKeyWindow"))
        assert(c.msg(int, options.limit, "integerValue") == 1)
        assert(c.str(c.obj(options.message, "stringValue")) == "Saving removes the oldest unpinned item.")

        show()
        assert(press("p"))
        assert(c.str(c.obj(options.message, "stringValue")) == "Keep 1 to 5,000. Pinned items stay.")
        assert(press("p"))
        settings()
        assert(c.msg(int, options.limit, "integerValue") == 1)
        assert(c.str(c.obj(options.message, "stringValue")) == "Saving removes the oldest unpinned item.")
        c.send(controller, "cancelSettings")
        assert(len(history.items) == 2)
    }

    enter_limit :: proc(value: string) {
        c.send(options.limit, "setStringValue:", c.ns(value))
        c.send(c.obj(c.cls("NSNotificationCenter"), "defaultCenter"),
               "postNotificationName:object:", c.ns("NSControlTextDidChangeNotification"), options.limit)
    }

    check_limit_input :: proc() {
        original := history.limit
        saved := c.msg(int, prefs, "integerForKey:", c.ns("limit"))
        c.send(options.limit, "setIntegerValue:", int(1))
        assert(validate_settings() == 1)
        assert(c.msg(bool, c.obj(options.message, "stringValue"), "hasPrefix:", c.ns("Saving removes")))
        assert(c.msg(int, options.shortcut, "indexOfSelectedItem") == binding)
        for invalid in ([]string{"", "0", "5001", "12.5", "10x"}) {
            enter_limit(invalid)
            assert(!c.msg(bool, options.save_button, "isEnabled"))
            c.send(controller, "saveSettings")
            assert(visible(options.window) && history.limit == original)
            assert(c.msg(int, prefs, "integerForKey:", c.ns("limit")) == saved)
            assert(len(history.items) == 2)
        }
        enter_limit("5000")
        assert(c.msg(bool, options.save_button, "isEnabled"))
    }
}
