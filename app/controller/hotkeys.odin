package main

import "base:runtime"
import c "../cocoa"
import keys "../delivery"

open_key, next_key, cancel_key: c.Obj
held: bool

register_open :: proc() {
    if open_key != nil { keys.UnregisterEventHotKey(open_key) }
    open_key = nil
    registered := keys.register_key(binding != 0 ? 0x0b : keys.KEY_V, keys.CMD_KEY|keys.SHIFT_KEY, 1, false, &open_key)
    set_warning(.Shortcut, !registered)
}

install_hotkeys :: proc() {
    events := [?]keys.Event_Type{{keys.KEYBOARD,5},{keys.KEYBOARD,6}}
    if keys.InstallEventHandler(keys.GetApplicationEventTarget(), hotkey, len(events), &events[0], nil, nil) != 0 {
        set_warning(.Handler, true)
        return
    }
    register_open()
}

hotkey :: proc "c" (handler, event, data: c.Obj) -> i32 {
    context = runtime.default_context()
    key: keys.Hotkey
    // Carbon direct object ('----'), EventHotKeyID ('hkid').
    if keys.GetEventParameter(event, 0x2d2d2d2d, 0x686b6964, nil, size_of(key), nil, &key) != 0 ||
       key.signature != keys.HOTKEY_SIGNATURE { return -9874 }
    down := keys.GetEventKind(event) == 5
    switch key.id {
    case 1: if down { show() }
    case 2:
        // Repeated presses produce only one paste, on the matching release.
        ready := !busy && !c.msg(bool, options.window, "isKeyWindow")
        if down {
            held = ready
        } else if held {
            held = false
            first: View
            if ready && next_view(&first) > 0 { put(c.ns(first.value), first.kind, .Queued) }
        }
    case 3:
        if down {
            if guide != nil { close_guide() } else { cancel_queue() }
        }
    }
    return 0
}
