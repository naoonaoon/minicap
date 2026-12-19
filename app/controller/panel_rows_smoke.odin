package main

import "core:fmt"
import m "../../model"
import c "../cocoa"

when SMOKE {
    history_cell :: proc(row: int) -> c.Obj {
        return c.obj(table, "viewAtColumn:row:makeIfNecessary:", int(0), row, true)
    }

    has_label :: proc(cell: c.Obj, text: string) -> bool {
        views := c.obj(cell, "subviews")
        for i in 0..<c.msg(int, views, "count") {
            view := c.obj(views, "objectAtIndex:", i)
            if c.msg(bool, view, "isKindOfClass:", c.cls("NSTextField")) &&
               !hidden(view) && c.str(c.obj(view, "stringValue")) == text { return true }
        }
        return false
    }

    check_history_rows :: proc() {
        clear_history()
        sample :: "[1] 日本語"
        m.record(&history, sample, "", .Text)
        for i in 0..<20 {
            m.record(&history, fmt.tprintf("draft %d", i), "", .Text)
        }
        show()
        select_row(20)
        c.send(panel, "displayIfNeeded")
        frame := c.msg(c.Rect, c.obj(history_cell(20), "textField"), "frame")
        for i in 0..<10 {
            select_row(11+i)
            assert(press("s"))
        }
        assert(has_label(history_cell(20), "10"))
        assert(has_label(history_cell(20), "›"))
        assert(c.msg(c.Rect, c.obj(history_cell(20), "textField"), "frame") == frame)
        select_row(11)
        top := c.msg(c.Rect, table, "visibleRect").y
        assert(top > 0 && press("s") && selected_row() == 11)
        assert(has_label(history_cell(11), "›") && !has_label(history_cell(20), "›"))
        assert(c.msg(c.Rect, table, "visibleRect").y == top && c.obj(panel, "firstResponder") == table)
        for i in 1..=9 {
            assert(has_label(history_cell(11+i), fmt.tprintf("%d", i)))
        }
        select_row(20)
        top = c.msg(c.Rect, table, "visibleRect").y
        assert(press("p") && selected_row() == 20 && c.msg(c.Rect, table, "visibleRect").y == top)
        cell := history_cell(20)
        assert(has_pin(cell) && has_label(cell, "9"))
        field := c.obj(cell, "textField")
        assert(c.str(c.obj(field, "stringValue")) == sample && c.msg(c.Rect, field, "frame") == frame)
        c.send(search, "setStringValue:", c.ns("日本"))
        refresh()
        title := c.obj(c.obj(history_cell(0), "textField"), "attributedStringValue")
        match: c.Range
        assert(c.obj(title, "attribute:atIndex:effectiveRange:", NSBackgroundColorAttributeName, int(4), &match) != nil)
        assert(match == c.Range{4,2})
        assert(press("\x1b") && !visible(panel))
        flush()
        fmt.println("History order, pin, text position, scroll, focus and search highlight OK")
    }
}
