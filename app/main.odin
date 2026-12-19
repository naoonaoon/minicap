package main

import "base:intrinsics"
import "base:runtime"
import m "../model"

SMOKE :: #config(SMOKE, false)

foreign import cocoa "system:Cocoa.framework"
foreign cocoa {
    NSBeep :: proc "c" () ---
    NSTemporaryDirectory :: proc "c" () -> Obj ---
    NSSearchPathForDirectoriesInDomains :: proc "c" (directory, domain: int, expand: bool) -> Obj ---
}

app, controller, panel_class, status, prefs, key_monitor: Obj
binding: int

main :: proc() {
    pool := pool_push()
    defer pool_pop(pool)
    app = obj(cls("NSApplication"), "sharedApplication")
    msg(bool, app, "setActivationPolicy:", int(1)) // Accessory

    panel_class = objc_allocateClassPair(cls("NSPanel"), "MiniCapPanel", 0)
    method(panel_class, "canBecomeKeyWindow", can_become_key, "B@:")
    objc_registerClassPair(panel_class)

    class := objc_allocateClassPair(cls("NSObject"), "MiniCapController", 0)
    method(class, "applicationDidFinishLaunching:", launch, "v@:@")
    method(class, "applicationWillTerminate:", terminate, "v@:@")
    method(class, "poll:", timer_fired, "v@:@")
    method(class, "paste", paste, "v@:")
    ui_methods(class)
    objc_registerClassPair(class)
    controller = obj(class, "new")
    send(app, "setDelegate:", controller)
    send(app, "run")
    release(controller)
    m.cancel(&queue)
    delete(rows)
    m.destroy(&history)
}

can_become_key :: proc "c" (self, cmd: Obj) -> bool { return true }

front_app :: proc() -> Obj {
    when SMOKE {
        if simulate_focus_loss { return nil }
        when CYCLES > 0 {
            if cycle < CYCLES { return obj(cls("NSRunningApplication"), "currentApplication") }
        }
    }
    return obj(obj(cls("NSWorkspace"), "sharedWorkspace"), "frontmostApplication")
}

failure :: proc() {
    send(obj(status, "button"), "setTitle:", ns("!"))
}

launch :: proc "c" (self, cmd, note: Obj) {
    context = runtime.default_context()
    bar := obj(cls("NSStatusBar"), "systemStatusBar")
    status = retain(obj(bar, "statusItemWithLength:", f64(-2)))
    button := obj(status, "button")
    send(button, "setTarget:", controller)
    send(button, "setAction:", sel("statusClick:"))
    msg(int, button, "sendActionOn:", int(1<<2 | 1<<4))

    root: Obj
    when SMOKE {
        board = retain(obj(cls("NSPasteboard"), "pasteboardWithUniqueName"))
        uuid := obj(obj(cls("NSUUID"), "UUID"), "UUIDString")
        root = obj(NSTemporaryDirectory(), "stringByAppendingPathComponent:", uuid)
        prefs = obj(obj(cls("NSUserDefaults"), "alloc"), "initWithSuiteName:", uuid)
        send(prefs, "setInteger:forKey:", int(1), ns("binding"))
    } else {
        board = retain(obj(cls("NSPasteboard"), "generalPasteboard"))
        prefs = retain(obj(cls("NSUserDefaults"), "standardUserDefaults"))
        support := obj(NSSearchPathForDirectoriesInDomains(14, 1, true), "firstObject")
        root = obj(support, "stringByAppendingPathComponent:", ns("MiniCap"))
    }
    send(prefs, "registerDefaults:", dict(ns("limit"), num(500)))
    send(prefs, "registerDefaults:", dict(ns("exclude"), ns("")))
    binding = msg(int, prefs, "integerForKey:", ns("binding"))
    set_limit(msg(int, prefs, "integerForKey:", ns("limit")))
    init_store(root)
    set_paused(msg(bool, prefs, "boolForKey:", ns("paused")))
    build_menu()
    timer := obj(cls("NSTimer"), "scheduledTimerWithTimeInterval:target:selector:userInfo:repeats:",
                 f64(0.4), controller, sel("poll:"), Obj(nil), true)
    send(timer, "setTolerance:", f64(0.08))
    install_hotkeys()
    monitor := intrinsics.objc_block(filter_key)
    key_monitor = retain(obj(cls("NSEvent"), "addLocalMonitorForEventsMatchingMask:handler:", int(1<<10), monitor))
    when SMOKE { start_smoke() }
}

filter_key :: proc "c" (event: Obj) -> Obj {
    context = runtime.default_context()
    return handle(event) ? nil : event
}

terminate :: proc "c" (self, cmd, note: Obj) {
    context = runtime.default_context()
    when SMOKE { assert(smoke_finished, "Smoke tests terminated early") }
    if key_monitor != nil {
        send(cls("NSEvent"), "removeMonitor:", key_monitor)
        release(key_monitor)
        key_monitor = nil
    }
    flush()
}

timer_fired :: proc "c" (self, cmd, timer: Obj) {
    context = runtime.default_context()
    poll()
}

poll :: proc() {
    switch capture() {
    case .Skipped: update_status()
    case .Recorded: if msg(bool, panel, "isVisible") { refresh() }
    case .Ignored:
    }
}
