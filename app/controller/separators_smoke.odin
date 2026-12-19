package main

import c "../cocoa"

when SMOKE {
    check_separators :: proc() {
        assert(!hidden(footer) && c.msg(c.Rect, preview, "frame").y == 38)
        assert(c.str(c.obj(footer, "stringValue")) == "⌘1–5  Change separator")
        assert(!press("2") && !press("2", smoke_cmd | smoke_shift))
        assert(c.str(c.obj(preview_text, "string")) == "B\n日本語ABC")
        children := segment_children(separators)
        names := [?]string{"Newline", "Comma", "Space", "Tab", "No separator"}
        keys := "12345"
        results := [?]string{"B\n日本語ABC", "B,日本語ABC", "B 日本語ABC", "B\t日本語ABC", "B日本語ABC"}
        for expected, i in results {
            assert(c.obj(separators, "imageForSegment:", i) != nil)
            assert(c.str(c.obj(separators, "labelForSegment:", i)) == "")
            child := c.obj(children, "objectAtIndex:", i)
            assert(c.str(c.obj(child, "accessibilityLabel")) == names[i])
            assert(press(keys[i:i+1], smoke_cmd))
            assert(c.msg(int, separators, "selectedSegment") == i)
            assert(c.str(c.obj(preview_text, "string")) == expected)
        }
        japanese = true
        translate_panel()
        assert(c.str(c.obj(separators, "toolTipForSegment:", int(4))) == "区切りなし  ⌘5")
        tab := c.obj(segment_children(separators), "objectAtIndex:", int(3))
        assert(c.str(c.obj(tab, "accessibilityLabel")) == "タブ")
        c.msg(bool, tab, "accessibilityPerformPress")
        assert(c.str(c.obj(preview_text, "string")) == "B\t日本語ABC")
        assert(c.str(c.obj(footer, "stringValue")) == "⌘1〜5  区切り変更")
        japanese = false
        translate_panel()
    }
}
