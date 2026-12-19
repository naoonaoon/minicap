package main

import "core:fmt"
import c "../cocoa"
import "../storage"
import "../clipboard"

when SMOKE {
    LEGACY_IMAGE :: "e6d66889131220f931fddfb05730d647a0992456c63ae0a8154b4ae32ff219ef.png"
    LEGACY_PNG :: #load("../../model/testdata/legacy/" + LEGACY_IMAGE)
    LEGACY_HISTORY :: #load("../../model/testdata/legacy/history.json")

    fixture_data :: proc(bytes: []byte) -> c.Obj {
        return c.obj(c.cls("NSData"), "dataWithBytes:length:", raw_data(bytes), len(bytes))
    }

    check_upgrade :: proc() {
        image := fixture_data(LEGACY_PNG)
        name := c.ns(LEGACY_IMAGE)
        assert(c.str(clipboard.image_name(clipboard.data_bytes(image), true)) == LEGACY_IMAGE)
        assert(c.msg(bool, image, "writeToFile:atomically:", storage.store_path(name), true))
        assert(c.msg(bool, fixture_data(LEGACY_HISTORY), "writeToFile:atomically:", storage.path, true))
        load_history()
        assert(search_rows("", .Image) == 1)
        clip: View
        assert(get_view(0, &clip) && clip.kind == .Image && clip.value == LEGACY_IMAGE)
        put(c.ns(clip.value), clip.kind, .Copy_Only)
        assert(c.msg(bool, c.obj(board, "dataForType:", clipboard.NSPasteboardTypePNG), "isEqual:", image))
        assert(search_rows("旧版", .Pinned) == 1)
        clear_history()
        save()
        flush()
        assert(file_data(storage.store_path(name)) == nil)
        fmt.println("Legacy history, PNG filename and pasteboard bytes OK")
        c.dispatch_async_f(c.main_queue(), nil, queue_image_saves)
    }

    weak_bytes: c.Obj
}
