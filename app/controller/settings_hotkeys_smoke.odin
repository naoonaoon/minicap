package main

import "base:runtime"
import "core:fmt"
import m "../../model"
import c "../cocoa"
import keys "../delivery"

when SMOKE {
    check_settings_hotkeys :: proc() {
        original := binding
        assert(open_key != nil && keys.UnregisterEventHotKey(open_key) == 0)
        open_key = nil
        settings()
        c.send(controller, "saveSettings")
        assert(binding == original && open_key != nil)

        send_hotkey(2, true)
        settings()
        assert(c.msg(bool, options.window, "isKeyWindow"))
        before := board_change()
        send_hotkey(2, false)
        assert(board_change() == before && !busy && m.remaining(&queue) == 2)
        c.send(controller, "cancelSettings")
        send_hotkey(2, false)
        assert(!busy && board_change() == before)

        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(busy)
        settings()
        c.after(150, check_settings_delivery)
    }

    check_settings_delivery :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        assert(c.msg(bool, options.window, "isKeyWindow"))
        assert(!busy && sent_keys == 0 && m.remaining(&queue) == 2)
        check_hud("2 left", "B")
        c.send(controller, "cancelSettings")
        fmt.println("Shortcut retry and settings focus at key release and delayed paste OK")
        check_intervening_copy()
    }
}
