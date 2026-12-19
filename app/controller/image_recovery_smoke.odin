package main

import "core:fmt"
import c "../cocoa"
import "../storage"
import "../clipboard"

when SMOKE {
    check_missing_image :: proc(image_path, saved_name, blocked, png, tiff: c.Obj) {
        fm := c.obj(c.cls("NSFileManager"), "defaultManager")
        clip: View
        assert(c.msg(bool, fm, "removeItemAtPath:error:", image_path, c.Obj(nil)))
        clear_history()
        load_history()
        assert(search_rows("retry", .All) == 1 && search_rows("", .Image) == 2)
        assert(get_view(1, &clip) && clip.value == c.str(saved_name))
        before := board_change()
        put(c.ns(clip.value), clip.kind, .Once)
        assert(board_change() == before && !busy)
        set_text("after missing image")
        poll()
        flush()
        clear_history()
        load_history()
        assert(search_rows("after missing image", .All) == 1 && search_rows("retry", .All) == 1)
        assert(c.msg(bool, file_data(blocked), "isEqual:", png))
        assert(search_rows("", .Image) == 2 && get_view(1, &clip) && clip.value == c.str(saved_name))

        button := c.obj(status, "button")
        c.send(button, "setTitle:", c.ns(""))
        set_image(tiff, clipboard.NSPasteboardTypeTIFF)
        assert(search_rows("", .Image) == 2)
        toggle(0)
        simulate_access = true
        begin_queue()
        first: View
        assert(next_view(&first) == 1 && first.value == c.str(saved_name))
        edit(0, false)
        save()
        flush()
        assert(search_rows("", .Image) == 1 && c.msg(bool, file_data(image_path), "isEqual:", tiff))
        send_hotkey(3, true)
        flush()
        assert(next_view(&first) == 0 && !c.msg(bool, fm, "fileExistsAtPath:", image_path))
        simulate_access = false
        fmt.println("queued image survives history deletion until cancellation OK")

        bytes := file_data(storage.path)
        length := c.msg(int, bytes, "length")
        assert(length > 1)
        truncated := c.obj(bytes, "subdataWithRange:", c.Range{0, length-1})
        assert(c.msg(bool, truncated, "writeToFile:atomically:", storage.path, bool(true)))
        clear_history()
        load_history()
        set_text("memory only")
        poll()
        flush()
        assert(search_rows("memory only", .All) == 1 && c.str(c.obj(button, "title")) == "!")
        assert(c.msg(bool, file_data(storage.path), "isEqual:", truncated))
        assert(c.msg(bool, file_data(blocked), "isEqual:", png))
        fmt.println("missing image and truncated history recovery OK")
    }
}
