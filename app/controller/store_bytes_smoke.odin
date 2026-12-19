package main

import "base:runtime"
import "core:fmt"
import m "../../model"
import c "../cocoa"
import "../storage"
import "../clipboard"

when SMOKE {
    queue_image_saves :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        pool := c.pool_push()
        defer c.pool_pop(pool)
        name := c.ns(LEGACY_IMAGE)
        m.record(&history, LEGACY_IMAGE, "", .Image)
        storage.stage_image(name, fixture_data(LEGACY_PNG))
        assert(objc_initWeak(&weak_bytes, storage.pending_data(name)) != nil)
        dispatch_suspend(storage.writer)
        save()
        c.dispatch_async_f(storage.writer, nil, pause_after_image)
        save()
        dispatch_resume(storage.writer)
    }

    pause_after_image :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        dispatch_suspend(storage.writer)
        c.dispatch_async_f(c.main_queue(), nil, check_saved_bytes)
    }

    check_saved_bytes :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        // The first completion ran, but the second snapshot still owns the record.
        assert(len(storage.pending) == 0 && file_data(storage.store_path(c.ns(LEGACY_IMAGE))) != nil)
        assert(objc_loadWeakRetained(&weak_bytes) == nil)
        objc_destroyWeak(&weak_bytes)
        dispatch_resume(storage.writer)
        flush()
        assert(write_clip(c.ns(LEGACY_IMAGE), .Image))
        assert(c.msg(bool, c.obj(board, "dataForType:", clipboard.NSPasteboardTypePNG), "isEqual:", fixture_data(LEGACY_PNG)))
        clear_history()
        save()
        flush()
        fmt.println("Saved image bytes released before the next snapshot OK")
        start_batch()
    }
}
