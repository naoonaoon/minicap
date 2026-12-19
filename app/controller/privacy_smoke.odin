package main

import c "../cocoa"

when SMOKE {
    check_privacy :: proc() {
        pause_recording()
        set_text("excluded during pause")
        poll()
        set_text("excluded before resume")
        pause_recording()
        poll()
        set_text("excluded by marker")
        assert(c.msg(bool, board, "setString:forType:", c.ns("true"), c.ns("org.nspasteboard.ConcealedType")))
        poll()
        assert(len(history.items) == 1)
        source := c.ns("org.nspasteboard.source")
        c.send(prefs, "setObject:forKey:", c.ns("test.other, Test.Private "), c.ns("exclude"))
        set_text("excluded by source")
        assert(c.msg(bool, board, "setString:forType:", c.ns("test.private"), source))
        poll()
        assert(len(history.items) == 1)
        set_text("allowed after resume")
        assert(c.msg(bool, board, "setString:forType:", c.ns("test.public"), source))
        poll()
        assert(search_rows("allowed after resume", .All) == 1)

        front := c.obj(front_app(), "bundleIdentifier")
        assert(len(c.str(front)) > 0 && c.msg(int, front, "caseInsensitiveCompare:", c.ns("test.public")) != 0)
        c.send(prefs, "setObject:forKey:", front, c.ns("exclude"))
        set_text("excluded without source")
        assert(c.obj(board, "stringForType:", source) == nil)
        poll()
        assert(search_rows("excluded without source", .All) == 0)
        set_text("excluded despite allowed source")
        assert(c.msg(bool, board, "setString:forType:", c.ns("test.public"), source))
        poll()
        assert(search_rows("excluded despite allowed source", .All) == 0)
        c.send(prefs, "removeObjectForKey:", c.ns("exclude"))

        flush()
        assert(search_rows("excluded", .All) == 0)
    }
}
