package main

import "base:runtime"
import "core:fmt"
import m "../model"

when SMOKE {
    @(ignore_duplicates)
    foreign import weak_refs "system:objc"
    foreign weak_refs {
        objc_initWeak :: proc(slot: ^Obj, value: Obj) -> Obj ---
        objc_loadWeakRetained :: proc(slot: ^Obj) -> Obj ---
        objc_destroyWeak :: proc(slot: ^Obj) ---
    }

    LEGACY_IMAGE :: "e6d66889131220f931fddfb05730d647a0992456c63ae0a8154b4ae32ff219ef.png"
    LEGACY_PNG :: #load("../model/testdata/legacy/" + LEGACY_IMAGE)
    LEGACY_HISTORY :: #load("../model/testdata/legacy/history.json")

    fixture_data :: proc(bytes: []byte) -> Obj {
        return obj(cls("NSData"), "dataWithBytes:length:", raw_data(bytes), len(bytes))
    }

    check_upgrade :: proc() {
        image := fixture_data(LEGACY_PNG)
        name := ns(LEGACY_IMAGE)
        assert(str(image_name(data_bytes(image), true)) == LEGACY_IMAGE)
        assert(msg(bool, image, "writeToFile:atomically:", store_path(name), true))
        assert(msg(bool, fixture_data(LEGACY_HISTORY), "writeToFile:atomically:", path, true))
        load_history()
        assert(search_rows("", .Image) == 1)
        clip: View
        assert(get_view(0, &clip) && clip.kind == .Image && clip.value == LEGACY_IMAGE)
        put(ns(clip.value), clip.kind, .Copy_Only)
        assert(msg(bool, obj(board, "dataForType:", NSPasteboardTypePNG), "isEqual:", image))
        assert(search_rows("旧版", .Pinned) == 1)
        clear_history()
        save()
        flush()
        assert(file_data(store_path(name)) == nil)
        fmt.println("Legacy history, PNG filename and pasteboard bytes OK")
        dispatch_async_f(main_queue(), nil, queue_image_saves)
    }

    weak_bytes: Obj

    queue_image_saves :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        pool := pool_push()
        defer pool_pop(pool)
        name := ns(LEGACY_IMAGE)
        m.record(&history, LEGACY_IMAGE, "", .Image)
        stage_image(name, fixture_data(LEGACY_PNG))
        assert(objc_initWeak(&weak_bytes, pending_data(name)) != nil)
        dispatch_suspend(writer)
        save()
        dispatch_async_f(writer, nil, pause_after_image)
        save()
        dispatch_resume(writer)
    }

    pause_after_image :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        dispatch_suspend(writer)
        dispatch_async_f(main_queue(), nil, check_saved_bytes)
    }

    check_saved_bytes :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        // The first completion ran, but the second snapshot still owns the record.
        assert(len(pending) == 0 && file_data(store_path(ns(LEGACY_IMAGE))) != nil)
        assert(objc_loadWeakRetained(&weak_bytes) == nil)
        objc_destroyWeak(&weak_bytes)
        dispatch_resume(writer)
        flush()
        assert(write_clip(ns(LEGACY_IMAGE), .Image))
        assert(msg(bool, obj(board, "dataForType:", NSPasteboardTypePNG), "isEqual:", fixture_data(LEGACY_PNG)))
        clear_history()
        save()
        flush()
        fmt.println("Saved image bytes released before the next snapshot OK")
        start_batch()
    }

    // A weak reference survives the writer barrier without keeping the view alive.
    // The queued thumbnail owns it until the main-thread completion runs.
    weak_view: Obj
    batch: int
    BATCHES :: #config(SMOKE_BATCHES, 3)
    #assert(BATCHES > 0)

    start_batch :: proc() {
        pool := pool_push()
        defer pool_pop(pool)
        send(thumbs, "removeAllObjects")
        dispatch_suspend(writer)
        set_image(fixture_data(LEGACY_PNG), NSPasteboardTypePNG)
        assert(len(history.items) == 1 && history.items[0].value == LEGACY_IMAGE)
        view := make_view("NSImageView", {0,0,46,30})
        objc_initWeak(&weak_view, view)
        thumbnail(ns(LEGACY_IMAGE), view)
        // Remove the source before either the save or the decode can start.
        clear_history()
        save()
        for i in 0..<16 {
            buffer: [64]byte
            set_text(fmt.bprintf(buffer[:], "burst %d/%d", batch, i))
            poll()
        }
        dispatch_resume(writer)
        flush()
        // flush waits for the serial writer. Join its main-queue completions too.
        dispatch_async_f(main_queue(), nil, check_batch)
    }

    check_batch :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        assert(objc_loadWeakRetained(&weak_view) == nil)
        objc_destroyWeak(&weak_view)
        assert(obj(thumbs, "objectForKey:", ns(LEGACY_IMAGE)) != nil)
        assert(len(pending) == 0 && file_data(store_path(ns(LEGACY_IMAGE))) == nil)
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

    check_clear_failure :: proc() {
        fm := obj(cls("NSFileManager"), "defaultManager")
        assert(msg(bool, fm, "createDirectoryAtPath:withIntermediateDirectories:attributes:error:",
                   store_path(ns("history.json.tmp")), false, Obj(nil), Obj(nil)))
        erase_confirmed()
        flush()
        dispatch_async_f(main_queue(), nil, retry_clear)
    }

    retry_clear :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        button := obj(status, "button")
        assert(str(obj(button, "title")) == "!")
        assert(msg(bool, obj(button, "toolTip"), "containsString:", ns("Clear history")))
        fm := obj(cls("NSFileManager"), "defaultManager")
        assert(msg(bool, fm, "removeItemAtPath:error:", store_path(ns("history.json.tmp")), Obj(nil)))
        erase_confirmed()
        flush()
        dispatch_async_f(main_queue(), nil, check_erased)
    }

    check_erased :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        button := obj(status, "button")
        assert(str(obj(button, "title")) == "" && obj(button, "toolTip") == nil)
        assert(storage_ok && len(history.items) == 0)
        assert(m.restore(&history, str(path)) && len(history.items) == 0)
        files := obj(obj(cls("NSFileManager"), "defaultManager"), "contentsOfDirectoryAtPath:error:", directory, Obj(nil))
        assert(msg(int, files, "count") == 1)
        set_text("after clear")
        poll()
        flush()
        clear_history()
        load_history()
        assert(storage_ok && len(history.items) == 1 && history.items[0].value == "after clear")
        fmt.println("Clear damaged history, remove images and resume saving OK")
        benchmark_panel()
    }
}
