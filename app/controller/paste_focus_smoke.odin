package main

import "base:runtime"
import "core:fmt"
import m "../../model"
import c "../cocoa"

when SMOKE {
    simulate_focus_loss: bool

    check_changed_board :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        assert(!busy && sent_keys == 0 && board_text() == "intervening copy")
        assert(m.remaining(&queue) == 2 && visible(hud))
        set_paused(false)
        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(busy && board_text() == "B")
        simulate_focus_loss = true
        c.after(150, check_lost_focus)
    }

    check_lost_focus :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        simulate_focus_loss = false
        assert(!busy && sent_keys == 0 && m.remaining(&queue) == 2)
        assert(visible(hud) && c.str(c.obj(hint, "stringValue")) == "2 left    B")
        fmt.println("Clipboard change and focus loss preserve the pending queue item OK")
        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(busy && board_text() == "B")
        simulate_access = false
        c.after(150, check_revoked_queue)
    }

    check_revoked_without_focus :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        simulate_focus_loss = false
        assert(!busy && sent_keys == 0 && board_text() == "日本語ABC")
        assert(m.remaining(&queue) == 0 && !visible(hud))
        check_keys(true)
        fmt.println("Revocation with focus loss releases both queue hotkeys OK")
        simulate_access = true
        show()
        toggle(0)
        toggle(1)
        assert(press("\r"))
        test_step(0)
    }
}
