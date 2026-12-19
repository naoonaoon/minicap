package main

import "core:fmt"
import c "../cocoa"
import keys "../delivery"

when SMOKE {
    smoke_panel :: proc() {
        assert(c.obj(c.obj(status, "button"), "window") != nil && open_key != nil)
        set_text("日本語ABC")
        poll()
        show()
        assert(!hidden(search) && !hidden(filters) && c.obj(search, "window") == panel && c.obj(filters, "window") == panel)
        if glass := c.cls("NSGlassEffectView"); glass != nil {
            surface := c.obj(panel, "contentView")
            assert(c.msg(bool, surface, "isKindOfClass:", glass) && !c.msg(bool, panel, "isOpaque"))
            assert(c.msg(bool, table, "isDescendantOf:", surface) && !c.msg(bool, scroll, "drawsBackground"))
            assert(c.msg(bool, preview_text, "isDescendantOf:", surface))
            assert(!c.msg(bool, preview, "drawsBackground") && !c.msg(bool, preview_text, "drawsBackground"))
        } else {
            assert(c.msg(bool, preview_text, "drawsBackground"))
        }
        assert(c.str(c.obj(search, "placeholderString")) == "Search clipboard...    /")
        check_guide()
        check_filters()
        check_menu()
        assert(hidden(footer) && c.msg(c.Rect, scroll, "frame").y == 8)
        assert(!editing())
        c.send(app, "sendEvent:", key_event("/"))
        assert(editing() && query() == "" && !hidden(footer))
        for key in ([]string{"j", "k", "/", "p", "d"}) { assert(!press(key)) }
        check_composition()
        c.send(search, "setStringValue:", c.ns("xyz"))
        refresh()
        assert(len(rows) == 0 && editing() && footer_has("Ctrl+S"))
        c.send(search, "setStringValue:", c.ns("語ab"))
        refresh()
        c.send(panel, "displayIfNeeded")
        assert(visible(panel) && len(rows) == 1 && selected_row() == 0)
        assert(press("\x1b"))
        assert(visible(panel) && !editing() && len(rows) == 1 && query() == "語ab")
        selected: View
        assert(press("p") && get_view(0, &selected) && selected.pinned)
        assert(has_pin(history_cell(0)))
        assert(press("p") && get_view(0, &selected) && !selected.pinned)
        assert(!has_pin(history_cell(0)))
        simulate_access = true
        before := board_change()
        assert(press("\r", smoke_cmd))
        assert(visible(panel) && board_change() == before && !busy)
        assert(press("\r"))
        assert(!visible(panel) && board_change() != before && !busy && sent_keys == 0)
        simulate_access = false
        assert(board_text() == "日本語ABC")
        poll()
        assert(len(history.items) == 1)
        fmt.println("status, hotkey, panel, JP search, Cmd+Enter inactive, Enter copies OK, AX=", keys.AXIsProcessTrusted())
        check_merge()
        check_queue_start()
    }
}
