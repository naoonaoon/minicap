package main

import m "../../model"
import c "../cocoa"

SMOKE :: #config(SMOKE, false)

foreign import cocoa "system:Cocoa.framework"
foreign cocoa {
    NSWorkspaceDidWakeNotification: c.Obj
    NSWorkspaceScreensDidWakeNotification: c.Obj
    NSWorkspaceSessionDidBecomeActiveNotification: c.Obj
    NSBeep :: proc "c" () ---
    NSTemporaryDirectory :: proc "c" () -> c.Obj ---
    NSSearchPathForDirectoriesInDomains :: proc "c" (folder, domain: int, expand: bool) -> c.Obj ---
}

app, controller, panel_class, status, prefs, key_monitor: c.Obj
binding: int
Warning_Cause :: enum { Storage, Shortcut, Handler }
warnings: bit_set[Warning_Cause]

main :: proc() {
    pool := c.pool_push()
    defer c.pool_pop(pool)
    app = c.obj(c.cls("NSApplication"), "sharedApplication")
    c.msg(bool, app, "setActivationPolicy:", int(1)) // Accessory

    panel_class = c.objc_allocateClassPair(c.cls("NSPanel"), "MiniCapPanel", 0)
    c.method(panel_class, "canBecomeKeyWindow", can_become_key, "B@:")
    c.objc_registerClassPair(panel_class)

    class := c.objc_allocateClassPair(c.cls("NSObject"), "MiniCapController", 0)
    c.method(class, "applicationDidFinishLaunching:", launch, "v@:@")
    c.method(class, "applicationWillTerminate:", terminate, "v@:@")
    c.method(class, "poll:", timer_fired, "v@:@")
    c.method(class, "resumeSession:", resume_session, "v@:@")
    c.method(class, "paste", paste, "v@:")
    ui_methods(class)
    c.objc_registerClassPair(class)
    controller = c.obj(class, "new")
    c.send(app, "setDelegate:", controller)
    c.send(app, "run")
    c.release(controller)
    m.cancel(&queue)
    delete(rows)
    m.destroy(&history)
}

can_become_key :: proc "c" (self, cmd: c.Obj) -> bool { return true }

front_app :: proc() -> c.Obj {
    when SMOKE {
        if simulate_focus_loss { return nil }
        when CYCLES > 0 {
            if cycle < CYCLES { return c.obj(c.cls("NSRunningApplication"), "currentApplication") }
        }
    }
    return c.obj(c.obj(c.cls("NSWorkspace"), "sharedWorkspace"), "frontmostApplication")
}

set_warning :: proc(cause: Warning_Cause, active: bool) {
    if active {
        warnings += {cause}
    } else {
        warnings -= {cause}
    }
    c.send(c.obj(status, "button"), "setTitle:", c.ns(warnings == {} ? "" : "!"))
}
