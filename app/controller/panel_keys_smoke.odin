package main

import "core:fmt"
import c "../cocoa"

when SMOKE {
    smoke_cmd :: 1 << 20
    smoke_ctrl :: 1 << 18
    smoke_shift :: 1 << 17

    key_event :: proc(text: string, flags: int = 0) -> c.Obj {
        code: u16
        switch text {
        case "/", "?": code = 0x2c
        case "←": code = 0x7b
        case "→": code = 0x7c
        case "j": code = 0x26
        case "k": code = 0x28
        case "p": code = 0x23
        case "d": code = 0x02
        case "s": code = 0x01
        case "m": code = 0x2e
        case "1": code = 0x12
        case "2": code = 0x13
        case "3": code = 0x14
        case "4": code = 0x15
        case "5": code = 0x17
        case "\r": code = 0x24
        case "\x1b": code = 0x35
        case "\x7f": code = 0x33
        case: panic("unknown test key")
        }
        Key_Event :: #type proc "c" (receiver, selector: c.Obj, kind: int, location: c.Point, flags: int,
            timestamp: f64, window: int, ctx, chars, unmodified: c.Obj, repeated: bool, code: u16) -> c.Obj
        create := cast(Key_Event)c.objc_msgSend
        chars := c.ns(text)
        uptime := c.msg(f64, c.obj(c.cls("NSProcessInfo"), "processInfo"), "systemUptime")
        event := create(c.cls("NSEvent"), c.sel("keyEventWithType:location:modifierFlags:timestamp:windowNumber:context:characters:charactersIgnoringModifiers:isARepeat:keyCode:"),
                        10, {}, flags, uptime, c.msg(int, panel, "windowNumber"), nil, chars, chars, false, code)
        return event
    }

    press :: proc(text: string, flags: int = 0) -> bool {
        return handle(key_event(text, flags))
    }

    check_composition :: proc() {
        editor := c.obj(search, "currentEditor")
        c.send(editor, "setMarkedText:selectedRange:replacementRange:", c.ns("にほんご"), c.Range{4,0}, c.Range{NOT_FOUND,0})
        assert(c.msg(bool, editor, "hasMarkedText"))
        assert(!press("\r") && !press("\x1b") && !press("s", smoke_ctrl))
        c.send(editor, "insertText:replacementRange:", c.ns("日本語"), c.Range{NOT_FOUND,0})
        assert(!c.msg(bool, editor, "hasMarkedText") && query() == "日本語")
        assert(visible(panel) && editing() && len(rows) == 1)
        fmt.println("AppKit marked text and Japanese composition OK")
    }
}
