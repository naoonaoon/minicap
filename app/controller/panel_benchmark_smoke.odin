package main

import "core:fmt"
import m "../../model"
import c "../cocoa"
import "../storage"

when SMOKE {
    benchmark_panel :: proc() {
        check_history_rows()
        clear_history()
        for i in 0..<500 {
            sample := fmt.aprintf("sample %d 日本語 %s", i, i%2 == 1 ? "Odin" : "macOS")
            m.record(&history, sample, "com.apple.Safari", .Text, false)
            delete(sample)
        }
        for _ in 0..<5 {
            start := CFAbsoluteTimeGetCurrent()
            for k in 0..<100 {
                assert(search_rows(k%2 == 1 ? "語 odIN" : "語 MacOS", .All) == 250)
            }
            end := CFAbsoluteTimeGetCurrent()
            show()
            c.send(panel, "displayIfNeeded")
            assert(visible(panel) && len(rows) == 500)
            fmt.printf("search=%.4f ms popup=%.3f ms\n", (end-start)*10, (CFAbsoluteTimeGetCurrent()-end)*1000)
            c.send(panel, "orderOut:", c.Obj(nil))
        }
        assert(c.msg(bool, c.obj(c.cls("NSFileManager"), "defaultManager"), "removeItemAtPath:error:", storage.directory, c.Obj(nil)))
        c.send(board, "releaseGlobally")
        c.send(prefs, "removePersistentDomainForName:", c.obj(storage.directory, "lastPathComponent"))
        smoke_finished = true
        c.send(app, "terminate:", c.Obj(nil))
    }
}
