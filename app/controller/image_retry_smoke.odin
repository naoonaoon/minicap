package main

import "core:fmt"
import m "../../model"
import c "../cocoa"
import "../storage"
import "../clipboard"

when SMOKE {
    check_images :: proc() {
        tiff := c.obj(c.obj(c.cls("NSImage"), "imageNamed:", c.ns("NSApplicationIcon")), "TIFFRepresentation")
        dispatch_suspend(storage.writer)
        set_image(tiff, clipboard.NSPasteboardTypeTIFF)
        set_text("replacement")
        poll()
        show()
        assert(press("s") && press("j") && press("s"))
        assert(footer_has("2 selected") && footer_has("Queue") && !footer_has("Merge"))
        assert(press("/") && press("2", smoke_cmd))
        assert(len(history.selected) == 2 && footer_has("Ctrl+S") && !footer_has("Merge"))
        assert(press("1", smoke_cmd) && press("\x1b"))
        select_row(1)
        assert(press("s") && press("k") && press("s") && len(history.selected) == 0)
        select_row(1)
        assert(press("\r") && c.msg(bool, c.obj(board, "dataForType:", clipboard.NSPasteboardTypeTIFF), "isEqual:", tiff))
        c.send(panel, "orderOut:", c.Obj(nil))
        dispatch_resume(storage.writer)
        flush()
        clip: View
        assert(search_rows("", .Image) == 1 && get_view(0, &clip))
        image_path := c.obj(storage.directory, "stringByAppendingPathComponent:", c.ns(clip.value))
        saved_name := c.obj(image_path, "lastPathComponent")
        assert(c.msg(bool, file_data(image_path), "isEqual:", tiff))

        // Block only the PNG write. History and the earlier TIFF must still be saved.
        rep := c.auto_release(c.obj(c.obj(c.cls("NSBitmapImageRep"), "alloc"), "initWithData:", tiff))
        png := c.obj(rep, "representationUsingType:properties:", int(4), c.obj(c.cls("NSDictionary"), "dictionary"))
        dispatch_suspend(storage.writer)
        set_image(png, clipboard.NSPasteboardTypePNG)
        assert(search_rows("", .Image) == 2 && get_view(0, &clip) && clip.kind == .Image)
        failed_name := c.ns(clip.value)
        blocked := c.obj(storage.directory, "stringByAppendingPathComponent:", failed_name)
        fm := c.obj(c.cls("NSFileManager"), "defaultManager")
        assert(c.msg(bool, fm, "createDirectoryAtPath:withIntermediateDirectories:attributes:error:",
                   blocked, bool(false), c.Obj(nil), c.Obj(nil)))
        set_text("after failure")
        poll()
        dispatch_resume(storage.writer)
        flush()
        saved := c.obj(c.cls("NSString"), "stringWithContentsOfFile:encoding:error:", storage.path, int(4), c.Obj(nil))
        assert(c.msg(bool, saved, "containsString:", c.ns("after failure")))
        assert(!c.msg(bool, saved, "containsString:", failed_name) && c.msg(bool, saved, "containsString:", saved_name))
        show()
        select_row(1)
        assert(press("\r") && c.msg(bool, c.obj(board, "dataForType:", clipboard.NSPasteboardTypePNG), "isEqual:", png))
        fmt.println("pending image, failed image excluded OK")
        if c.msg(bool, fm, "fileExistsAtPath:", blocked) {
            assert(c.msg(bool, fm, "removeItemAtPath:error:", blocked, c.Obj(nil)))
        }
        set_text("retry")
        poll()
        flush()
        assert(c.msg(bool, file_data(blocked), "isEqual:", png))
        clear_history()
        assert(m.restore(&history, c.str(storage.path)) && search_rows("", .Image) == 2)
        assert(search_rows("excluded", .All) == 0)
        for term in ([]string{"allowed after resume", "after failure"}) {
            assert(search_rows(term, .All) == 1)
        }
        fmt.println("disk restore, privacy, image retry OK")
        check_missing_image(image_path, saved_name, blocked, png, tiff)
    }
}
