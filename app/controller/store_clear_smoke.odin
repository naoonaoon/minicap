package main

import "base:runtime"
import "core:fmt"
import m "../../model"
import c "../cocoa"
import "../storage"

when SMOKE {
    check_clear_failure :: proc() {
        fm := c.obj(c.cls("NSFileManager"), "defaultManager")
        assert(c.msg(bool, fm, "createDirectoryAtPath:withIntermediateDirectories:attributes:error:",
                   storage.store_path(c.ns("history.json.tmp")), false, c.Obj(nil), c.Obj(nil)))
        erase_confirmed()
        flush()
        c.dispatch_async_f(c.main_queue(), nil, retry_clear)
    }

    retry_clear :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        button := c.obj(status, "button")
        assert(c.str(c.obj(button, "title")) == "!")
        assert(c.msg(bool, c.obj(button, "toolTip"), "containsString:", c.ns("Clear history")))
        fm := c.obj(c.cls("NSFileManager"), "defaultManager")
        assert(c.msg(bool, fm, "removeItemAtPath:error:", storage.store_path(c.ns("history.json.tmp")), c.Obj(nil)))
        erase_confirmed()
        flush()
        c.dispatch_async_f(c.main_queue(), nil, check_erased)
    }

    check_erased :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        button := c.obj(status, "button")
        assert(c.str(c.obj(button, "title")) == "" && c.obj(button, "toolTip") == nil)
        assert(storage_ok && len(history.items) == 0)
        assert(m.restore(&history, c.str(storage.path)) && len(history.items) == 0)
        files := c.obj(c.obj(c.cls("NSFileManager"), "defaultManager"), "contentsOfDirectoryAtPath:error:", storage.directory, c.Obj(nil))
        assert(c.msg(int, files, "count") == 1)
        set_text("after clear")
        poll()
        flush()
        clear_history()
        load_history()
        assert(storage_ok && len(history.items) == 1 && history.items[0].value == "after clear")
        fmt.println("Clear damaged history, remove images and resume saving OK")
        benchmark_panel()
    }
}
