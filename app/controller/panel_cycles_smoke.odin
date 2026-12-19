package main

import "base:runtime"
import "core:fmt"
import m "../../model"
import c "../cocoa"
import "../storage"
import "../clipboard"

when SMOKE {
    CYCLES :: #config(SMOKE_CYCLES, 0)
    #assert(CYCLES >= 0)
    cycle: int

    scroll_to_image :: proc() {
        c.send(thumbs, "removeAllObjects")
        set_image(fixture_data(LEGACY_PNG), clipboard.NSPasteboardTypePNG)
        for i in 0..<24 {
            buffer: [32]byte
            m.record(&history, fmt.bprintf(buffer[:], "row %d", i), "", .Text)
        }
        show()
        assert(len(rows) == 25)
        select_row(24)
        c.send(panel, "displayIfNeeded")
        select_row(21)
        top := c.msg(c.Rect, table, "visibleRect").y
        assert(top > 0 && press("s") && selected_row() == 21)
        assert(c.msg(c.Rect, table, "visibleRect").y == top)
        assert(press("s") && selected_row() == 21 && len(history.selected) == 0)
        assert(c.msg(c.Rect, table, "visibleRect").y == top)
        select_row(24)
        assert(selected_row() == 24 && press("\x1b") && !visible(panel))
        clear_history()
        save()
        flush()
        // All writer completions precede this sample on the main queue.
        c.after(300, sample_cycle)
    }

    sample_cycle :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        assert(len(storage.pending) == 0 && file_data(storage.store_path(c.ns(LEGACY_IMAGE))) == nil)
        assert(c.obj(thumbs, "objectForKey:", c.ns(LEGACY_IMAGE)) != nil)
        check_keys(true)
        cycle += 1
        fmt.printf("cycle %d footprint %.2f MiB\n", cycle, f64(vm_info().phys_footprint)/1048576)
        c.after(cycle == CYCLES || cycle == 5 ? 5000 : 0, repeat_panel)
    }

    repeat_panel :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        c.send(separators, "setSelectedSegment:", int(0))
        sent_keys = 0
        smoke_panel()
    }
}
