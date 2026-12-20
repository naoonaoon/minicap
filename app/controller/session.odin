package main

import "base:runtime"
import c "../cocoa"

workspace_center :: proc() -> c.Obj {
    return c.obj(c.obj(c.cls("NSWorkspace"), "sharedWorkspace"), "notificationCenter")
}

unlock_center :: proc() -> c.Obj {
    return c.obj(c.cls("NSDistributedNotificationCenter"), "defaultCenter")
}

observe_session :: proc() {
    // A short lock may end before the display sleeps.
    c.send(unlock_center(), "addObserver:selector:name:object:", controller,
           c.sel("resumeSession:"), c.ns("com.apple.screenIsUnlocked"), c.Obj(nil))
    for name in ([]c.Obj{NSWorkspaceDidWakeNotification, NSWorkspaceScreensDidWakeNotification,
                         NSWorkspaceSessionDidBecomeActiveNotification}) {
        c.send(workspace_center(), "addObserver:selector:name:object:", controller,
               c.sel("resumeSession:"), name, c.Obj(nil))
    }
}

resume_session :: proc "c" (self, cmd, note: c.Obj) {
    context = runtime.default_context()
    held = false
    register_open()
}
