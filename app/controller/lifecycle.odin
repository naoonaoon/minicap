package main

import "base:runtime"
import "base:intrinsics"
import c "../cocoa"

launch :: proc "c" (self, cmd, note: c.Obj) {
    context = runtime.default_context()
    bar := c.obj(c.cls("NSStatusBar"), "systemStatusBar")
    status = c.retain(c.obj(bar, "statusItemWithLength:", f64(-2)))
    button := c.obj(status, "button")
    c.send(button, "setAccessibilityLabel:", c.ns("MiniCap"))
    c.send(button, "setTarget:", controller)
    c.send(button, "setAction:", c.sel("statusClick:"))
    c.msg(int, button, "sendActionOn:", int(1<<2 | 1<<4))

    root: c.Obj
    when SMOKE {
        board = c.retain(c.obj(c.cls("NSPasteboard"), "pasteboardWithUniqueName"))
        uuid := c.obj(c.obj(c.cls("NSUUID"), "UUID"), "UUIDString")
        root = c.obj(NSTemporaryDirectory(), "stringByAppendingPathComponent:", uuid)
        prefs = c.obj(c.obj(c.cls("NSUserDefaults"), "alloc"), "initWithSuiteName:", uuid)
        c.send(prefs, "setInteger:forKey:", int(1), c.ns("binding"))
    } else {
        board = c.retain(c.obj(c.cls("NSPasteboard"), "generalPasteboard"))
        prefs = c.retain(c.obj(c.cls("NSUserDefaults"), "standardUserDefaults"))
        support := c.obj(NSSearchPathForDirectoriesInDomains(14, 1, true), "firstObject")
        root = c.obj(support, "stringByAppendingPathComponent:", c.ns("MiniCap"))
    }
    c.send(prefs, "registerDefaults:", c.dict(c.ns("limit"), c.num(500)))
    c.send(prefs, "registerDefaults:", c.dict(c.ns("exclude"), c.ns("")))
    binding = c.msg(int, prefs, "integerForKey:", c.ns("binding"))
    set_limit(c.msg(int, prefs, "integerForKey:", c.ns("limit")))
    init_store(root)
    set_paused(c.msg(bool, prefs, "boolForKey:", c.ns("paused")))
    load_language()
    build_menu()
    timer := c.obj(c.cls("NSTimer"), "scheduledTimerWithTimeInterval:target:selector:userInfo:repeats:",
                 f64(0.4), controller, c.sel("poll:"), c.Obj(nil), true)
    c.send(timer, "setTolerance:", f64(0.08))
    install_hotkeys()
    observe_session()
    monitor := intrinsics.objc_block(filter_key)
    key_monitor = c.retain(c.obj(c.cls("NSEvent"), "addLocalMonitorForEventsMatchingMask:handler:", int(1<<10), monitor))
    when SMOKE { start_smoke() }
}

filter_key :: proc "c" (event: c.Obj) -> c.Obj {
    context = runtime.default_context()
    return handle(event) ? nil : event
}

terminate :: proc "c" (self, cmd, note: c.Obj) {
    context = runtime.default_context()
    when SMOKE { assert(smoke_finished, "Smoke tests terminated early") }
    if key_monitor != nil {
        c.send(c.cls("NSEvent"), "removeMonitor:", key_monitor)
        c.release(key_monitor)
        key_monitor = nil
    }
    c.send(workspace_center(), "removeObserver:", controller)
    c.send(unlock_center(), "removeObserver:", controller)
    flush()
}

timer_fired :: proc "c" (self, cmd, timer: c.Obj) {
    context = runtime.default_context()
    poll()
}

poll :: proc() {
    switch capture() {
    case .Recorded:
        if c.msg(bool, panel, "isVisible") { refresh() }
        if c.msg(bool, options.window, "isVisible") { validate_settings() }
    case .Ignored:
    }
}
