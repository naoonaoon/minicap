package main

import "base:runtime"
import "core:fmt"
import m "../../model"
import c "../cocoa"

when SMOKE {
    check_revoked_queue :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        assert(!busy && sent_keys == 0 && board_text() == "B")
        assert(m.remaining(&queue) == 0 && !visible(hud))
        check_keys(true)
        fmt.println("Permission revoked before queued paste leaves a copy and releases hotkeys OK")
        simulate_access = true
        show()
        toggle(0)
        toggle(1)
        assert(press("\r"))
        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(busy)
        show()
        toggle(1)
        toggle(0)
        assert(press("\r"))
        simulate_access = false
        c.after(150, check_replacement_queue)
    }

    check_replacement_queue :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        first: View
        assert(!busy && sent_keys == 0 && next_view(&first) == 2 && first.value == "日本語ABC")
        check_keys(false)
        fmt.println("Stale permission check preserves the replacement queue OK")
        simulate_access = true
        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(busy && board_text() == "日本語ABC")
        simulate_focus_loss = true
        simulate_access = false
        c.after(150, check_revoked_without_focus)
    }

    check_history :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        first: View
        assert(!busy && sent_keys == 4 && next_view(&first) == 0 && !visible(hud))
        simulate_access = false
        show()
        toggle(0)
        toggle(1)
        assert(press("m") && press("2", smoke_cmd) && press("\r"))
        assert(board_text() == "B,日本語ABC")
        assert(!visible(panel) && !busy && sent_keys == 4)
        fmt.println("Cmd+V/Esc registration, permission denial, repeat, finish, cancel OK (simulated delivery)")
        show()
        select_row(1)
        simulate_access = true
        action, target := c.obj(table, "doubleAction"), c.obj(table, "target")
        assert(c.msg(bool, target, "respondsToSelector:", action))
        assert(c.msg(bool, table, "sendAction:to:", action, target))
        assert(!visible(panel) && busy && board_text() == "日本語ABC")
        simulate_access = false
        c.after(150, check_revoked_once)
    }

    check_revoked_once :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        assert(!busy && sent_keys == 4 && board_text() == "日本語ABC")
        fmt.println("Permission revoked before double-click paste leaves a copy OK")
        simulate_access = true
        show()
        select_row(1)
        assert(c.msg(bool, table, "sendAction:to:", c.obj(table, "doubleAction"), c.obj(table, "target")))
        assert(!visible(panel) && busy && board_text() == "日本語ABC")
        c.after(150, check_storage)
    }
}
