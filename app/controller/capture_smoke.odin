package main

import "base:runtime"
import "core:fmt"
import m "../../model"
import c "../cocoa"
import "../storage"

when SMOKE {
    check_storage :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        assert(!busy && sent_keys == 6)
        fmt.println("Double-click pastes the selected row once OK")
        simulate_access = false
        show()
        assert(!press("\x7f", smoke_cmd) && !press("p", smoke_cmd))
        assert(press("d") && len(history.items) == 1)
        assert(press("\x1b") && !visible(panel))
        fmt.println("p pin, d delete, Esc search exit and close OK")
        flush()
        clear_history()
        assert(m.restore(&history, c.str(storage.path)) && len(history.items) == 1)
        when CYCLES > 0 {
            if cycle < CYCLES {
                clear_history()
                scroll_to_image()
                return
            }
        }
        check_privacy()
        check_images()
        check_clear_failure()
    }
}
