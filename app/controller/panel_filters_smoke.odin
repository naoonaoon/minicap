package main

import c "../cocoa"

when SMOKE {
    visible :: proc(view: c.Obj) -> bool { return c.msg(bool, view, "isVisible") }
    hidden :: proc(view: c.Obj) -> bool { return c.msg(bool, view, "isHidden") }
    editing :: proc() -> bool { return c.obj(search, "currentEditor") != nil }
    query :: proc() -> string { return c.str(c.obj(search, "stringValue")) }
    selected_row :: proc() -> int { return c.msg(int, table, "selectedRow") }
    row_color :: proc(row: int) -> c.Obj {
        return c.obj(c.obj(table, "rowViewAtRow:makeIfNecessary:", row, true), "backgroundColor")
    }
    segment_children :: proc(control: c.Obj, expected := 5) -> c.Obj {
        children := c.obj(control, "accessibilityChildren")
        if c.msg(int, children, "count") == 1 {
            children = c.obj(c.obj(children, "firstObject"), "accessibilityChildren")
        }
        assert(c.msg(int, children, "count") == expected)
        return children
    }

    check_filters :: proc() {
        children := segment_children(filters)
        keys := "12345"
        for name, i in ([]string{"All", "Text", "URL", "Images", "Pinned"}) {
            assert(c.obj(filters, "imageForSegment:", i) != nil)
            assert(c.str(c.obj(filters, "labelForSegment:", i)) == "")
            assert(c.str(c.obj(filters, "toolTipForSegment:", i)) == name)
            child := c.obj(children, "objectAtIndex:", i)
            assert(c.str(c.obj(child, "accessibilityLabel")) == name)
            assert(press(keys[i:i+1], smoke_cmd))
            assert(c.msg(int, filters, "selectedSegment") == i)
            assert(len(rows) == (i < 2 ? 1 : 0))
        }
        for i in ([]int{1, 2, 3, 4, 0}) {
            child := c.obj(children, "objectAtIndex:", i)
            c.msg(bool, child, "accessibilityPerformPress")
            assert(c.msg(int, filters, "selectedSegment") == i)
            assert(c.msg(int, table, "numberOfRows") == (i < 2 ? 1 : 0))
            if i < 2 {
                cell := c.obj(table, "viewAtColumn:row:makeIfNecessary:", int(0), int(0), true)
                assert(c.str(c.obj(c.obj(cell, "textField"), "stringValue")) == "日本語ABC")
            } else {
                assert(!hidden(footer) && c.str(c.obj(footer, "stringValue")) == "No matching items")
            }
        }
    }

    has_pin :: proc(cell: c.Obj) -> bool {
        children := c.obj(cell, "accessibilityChildren")
        for i in 0..<c.msg(int, children, "count") {
            child := c.obj(children, "objectAtIndex:", i)
            if c.str(c.obj(child, "accessibilityLabel")) == "Pinned" { return true }
        }
        return false
    }
}
