package main

import "base:runtime"
import "core:fmt"
import c "../cocoa"

when SMOKE {
    check_queue_start :: proc() {
        check_keys(true)
        first: View
        assert(press("\r"))
        assert(!hidden(footer) && c.msg(bool, c.obj(footer, "stringValue"), "containsString:", c.ns("Privacy & Security")))
        assert(c.msg(c.Size, footer, "intrinsicContentSize").w <= c.msg(c.Rect, footer, "frame").w)
        assert(next_view(&first) == 0 && len(history.selected) == 2)
        check_keys(true)
        simulate_access = true
        assert(press("\r"))
        check_keys(false)
        assert(next_view(&first) == 2 && first.value == "B" && visible(hud) && !c.msg(bool, hud, "isKeyWindow"))
        assert(c.obj(hint, "window") == hud && c.msg(bool, hud, "ignoresMouseEvents"))
        if glass := c.cls("NSGlassEffectView"); glass != nil {
            assert(c.msg(bool, c.obj(hud, "contentView"), "isKindOfClass:", glass) && !c.msg(bool, hud, "isOpaque"))
        }
        check_hud("2 left", "B")
        show()
        assert(press("?", smoke_shift) && visible(guide))
        send_hotkey(3, true)
        send_hotkey(3, false)
        assert(next_view(&first) == 2 && guide == nil && visible(panel))
        c.send(panel, "orderOut:", c.Obj(nil))
        check_keys(false)
        check_hud_variants()
        check_settings()
        fmt.println("Permission message takes priority over selection hints OK")
        check_settings_hotkeys()
    }

    queue_target: i32

    test_step :: proc(i: int) {
        if i == 0 { queue_target = c.msg(i32, front_app(), "processIdentifier") }
        first: View
        send_hotkey(2, true)
        send_hotkey(2, true)
        assert(next_view(&first) == 2-i && visible(hud))
        send_hotkey(2, false)
        assert(busy)
        c.after(150, check_step, rawptr(uintptr(i)))
    }

    check_step :: proc "c" (data: rawptr) {
        context = runtime.default_context()
        i := int(uintptr(data))
        first: View
        assert(!busy && sent_keys == 2*(i+1))
        assert(queue_target != 0 && c.msg(i32, front_app(), "processIdentifier") == queue_target)
        assert(next_view(&first) == 1-i && visible(hud) == (i == 0))
        assert(board_text() == (i == 1 ? "日本語ABC" : "B"))
        if i == 0 { check_hud("1 left", "日本語ABC"); test_step(1); return }
        check_keys(true)
        show()
        toggle(0)
        toggle(1)
        assert(press("\r") && next_view(&first) == 2 && visible(hud))
        send_hotkey(2, true)
        send_hotkey(3, true)
        send_hotkey(2, false)
        assert(!visible(hud) && next_view(&first) == 0 && !busy && sent_keys == 4)
        check_keys(true)
        show()
        toggle(0)
        toggle(1)
        assert(press("\r"))
        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(busy)
        send_hotkey(3, true)
        c.after(150, check_history)
    }
}
