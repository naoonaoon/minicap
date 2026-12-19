package main

import "core:fmt"
import m "../../model"
import c "../cocoa"

when SMOKE {
    check_merge :: proc() {
        m.record(&history, "B", "", .Text, false)
        show()
        assert(press("/"))
        c.send(search, "setStringValue:", c.ns("b"))
        refresh()
        assert(len(rows) == 2 && selected_row() == 0)
        assert(press("j", smoke_ctrl) && selected_row() == 1 && editing() && query() == "b")
        assert(press("k", smoke_ctrl) && selected_row() == 0 && editing() && query() == "b")
        assert(!press("s") && !press("m"))
        assert(press("s", smoke_ctrl) && len(history.selected) == 1 && editing())
        assert(press("j", smoke_ctrl) && press("s", smoke_ctrl) && press("m", smoke_ctrl))
        assert(!hidden(preview) && c.str(c.obj(preview_text, "string")) == "B\n日本語ABC")
        assert(press("\x1b"))
        assert(hidden(preview) && editing() && selected_row() == 1)
        assert(query() == "b" && len(history.selected) == 2)
        assert(press("s", smoke_ctrl) && press("k", smoke_ctrl) && press("s", smoke_ctrl))
        assert(len(history.selected) == 0)
        c.send(c.obj(search, "currentEditor"), "setSelectedRange:", c.Range{1, 0})
        c.send(c.obj(search, "currentEditor"), "insertText:", c.ns("c"))
        assert(query() == "bc" && len(rows) == 1)
        c.send(search, "setStringValue:", c.ns(""))
        refresh()
        assert(press("\x1b"))
        fmt.println("Ctrl+J/K in search and continued typing OK")

        selected: View
        assert(press("j") && selected_row() == 1)
        assert(press("k") && selected_row() == 0)
        assert(press("s"))
        assert(press("j") && selected_row() == 1)
        assert(press("s") && len(history.selected) == 2 && selected_row() == 1)
        assert(!c.msg(bool, row_color(0), "isEqual:", c.obj(table, "backgroundColor")))
        assert(hidden(footer) && c.msg(c.Rect, scroll, "frame").y == 8)
        assert(press("k") && selected_row() == 0)
        assert(press("s") && selected_row() == 0)
        assert(get_view(0, &selected) && selected.rank == 0)
        assert(get_view(1, &selected) && selected.rank == 1)
        assert(press("j") && selected_row() == 1)
        assert(c.msg(bool, row_color(0), "isEqual:", c.obj(table, "backgroundColor")))
        assert(press("s") && selected_row() == 1)
        assert(len(history.selected) == 0)
        assert(press("k") && press("s") && press("j") && press("s"))
        assert(!press("j", smoke_cmd))
        assert(press("\r", smoke_cmd | smoke_shift) && hidden(preview))
        assert(press("m") && hidden(search) && hidden(filters) && !hidden(separators))
        assert(hidden(footer) && c.msg(c.Rect, preview, "frame").y == 8)
        assert(c.str(c.obj(separators, "labelForSegment:", int(0))) == "1 Newline")
        assert(c.str(c.obj(preview_text, "string")) == "B\n日本語ABC")
        assert(press("2") && c.str(c.obj(preview_text, "string")) == "B,日本語ABC")
        assert(press("\x1b") && hidden(preview) && !editing() && selected_row() == 1)
        assert(!hidden(search) && !hidden(filters) && hidden(separators))
        fmt.println("j/k navigation, slash search, s/m and Ctrl+S/Ctrl+M OK")
    }
}
