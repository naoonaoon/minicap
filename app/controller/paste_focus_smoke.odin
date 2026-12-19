package main

import "base:runtime"
import "core:fmt"
import m "../../model"
import c "../cocoa"

when SMOKE {
    simulate_focus_loss: bool

    check_hud :: proc(count, preview_value: string, kind: m.Filter = .Text) {
        assert(visible(hud) && c.str(c.obj(hud_count, "stringValue")) == count)
        assert(c.str(c.obj(hint, "stringValue")) == preview_value)
        icon := c.obj(hud_icon, "image")
        assert(icon != nil && icon == c.obj(filters, "imageForSegment:", int(kind)))
    }

    check_hud_variants :: proc() {
        update_hud({kind=.URL, value="https://example.com"}, 5000)
        check_hud("5000 left", "https://example.com", .URL)
        assert(c.msg(c.Size, hud_count, "intrinsicContentSize").w <= c.msg(c.Rect, hud_count, "frame").w)
        update_hud({kind=.Image, value="sample.png"}, 1)
        check_hud("1 left", "Image", .Image)
        show_next()
        check_hud("2 left", "B")
    }

    check_intervening_copy :: proc() {
        // Keep the intervening copy out of the next history test.
        set_paused(true)
        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(busy && board_text() == "B")
        set_text("intervening copy")
        c.after(150, check_changed_board)
    }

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
        check_hud("2 left", "B")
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
