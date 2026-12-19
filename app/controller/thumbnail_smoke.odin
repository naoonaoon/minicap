package main

import "base:runtime"
import "core:fmt"
import c "../cocoa"
import ui "../panel"
import "../storage"
import "../clipboard"

when SMOKE {
    // A weak reference survives the writer barrier without keeping the view alive.
    // The queued thumbnail owns it until the main-thread completion runs.
    weak_view: c.Obj
    batch: int
    BATCHES :: #config(SMOKE_BATCHES, 3)
    #assert(BATCHES > 0)

    start_batch :: proc() {
        pool := c.pool_push()
        defer c.pool_pop(pool)
        c.send(thumbs, "removeAllObjects")
        dispatch_suspend(storage.writer)
        set_image(fixture_data(LEGACY_PNG), clipboard.NSPasteboardTypePNG)
        assert(len(history.items) == 1 && history.items[0].value == LEGACY_IMAGE)
        view := ui.make_view("NSImageView", {0,0,46,30})
        objc_initWeak(&weak_view, view)
        thumbnail(c.ns(LEGACY_IMAGE), view)
        // Remove the source before either the save or the decode can start.
        clear_history()
        save()
        for i in 0..<16 {
            buffer: [64]byte
            set_text(fmt.bprintf(buffer[:], "burst %d/%d", batch, i))
            poll()
        }
        dispatch_resume(storage.writer)
        flush()
        // flush waits for the serial writer. Join its main-queue completions too.
        c.dispatch_async_f(c.main_queue(), nil, check_batch)
    }

    check_batch :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        assert(objc_loadWeakRetained(&weak_view) == nil)
        objc_destroyWeak(&weak_view)
        assert(c.obj(thumbs, "objectForKey:", c.ns(LEGACY_IMAGE)) != nil)
        assert(len(storage.pending) == 0 && file_data(storage.store_path(c.ns(LEGACY_IMAGE))) == nil)
        clear_history()
        load_history()
        assert(storage_ok && len(history.items) == 16)
        for item,i in history.items {
            buffer: [64]byte
            assert(item.kind == .Text && item.value == fmt.bprintf(buffer[:], "burst %d/%d", batch, 15-i))
        }
        clear_history()
        batch += 1
        if batch < BATCHES { start_batch(); return }
        fmt.printf("%d bursts, deletion during save and thumbnail view release OK\n", batch)
        smoke_panel()
    }
}
