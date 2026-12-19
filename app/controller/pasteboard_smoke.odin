package main

import c "../cocoa"
import "../clipboard"

when SMOKE {
    board_change :: proc() -> int { return c.msg(int, board, "changeCount") }
    board_text :: proc() -> string { return c.str(c.obj(board, "stringForType:", clipboard.NSPasteboardTypeString)) }

    set_text :: proc(text: string) {
        c.msg(int, board, "clearContents")
        assert(c.msg(bool, board, "setString:forType:", c.ns(text), clipboard.NSPasteboardTypeString))
    }

    set_image :: proc(bytes, kind: c.Obj) {
        c.msg(int, board, "clearContents")
        assert(c.msg(bool, board, "setData:forType:", bytes, kind))
        poll()
    }

    file_data :: proc(file: c.Obj) -> c.Obj {
        return c.obj(c.cls("NSData"), "dataWithContentsOfFile:", file)
    }
}
