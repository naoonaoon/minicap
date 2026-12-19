package main

import c "../cocoa"

when SMOKE {
    separator_matches :: proc(index: int, symbol: string, size, rise: f64) -> bool {
        image := c.obj(separators, "imageForSegment:", index)
        assert(image != nil)
        canvas := c.msg(c.Size, image, "size")
        reference := c.auto_release(c.obj(c.obj(c.cls("NSImage"), "alloc"), "initWithSize:", canvas))
        c.send(reference, "lockFocus")
        font := c.obj(c.cls("NSFont"), "systemFontOfSize:weight:", size, f64(0.23))
        glyph := c.auto_release(c.obj(c.obj(c.cls("NSAttributedString"), "alloc"),
            "initWithString:attributes:", c.ns(symbol), c.dict(c.ns("NSFont"), font)))
        bounds := c.msg(c.Size, glyph, "size")
        c.send(glyph, "drawAtPoint:", c.Point{(canvas.w-bounds.w)/2, (canvas.h-bounds.h)/2 + rise})
        c.send(reference, "unlockFocus")
        actual := c.obj(image, "TIFFRepresentation")
        return c.msg(bool, actual, "isEqualToData:", c.obj(reference, "TIFFRepresentation"))
    }

    check_separators :: proc() {
        assert(!hidden(footer) && c.msg(c.Rect, preview, "frame").y == 38)
        assert(footer_has("⌘1–5  Change separator") && footer_has("Esc  Back") && footer_has("Paste"))
        assert(!press("2") && !press("2", smoke_cmd | smoke_shift))
        assert(c.str(c.obj(preview_text, "string")) == "B\n日本語ABC")
        children := segment_children(separators)
        names := [?]string{"Newline", "Comma", "Space", "Tab", "No separator"}
        assert(separator_matches(0, "↵", 16, 0))
        assert(separator_matches(1, ",", 21, 7))
        assert(separator_matches(2, "␣", 21, 6))
        assert(separator_matches(3, "⇥", 16, 0))
        assert(separator_matches(4, "∅", 16, 0))
        keys := "12345"
        results := [?]string{"B\n日本語ABC", "B,日本語ABC", "B 日本語ABC", "B\t日本語ABC", "B日本語ABC"}
        for expected, i in results {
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
        assert(footer_has("⌘1〜5  区切り変更") && footer_has("Esc  戻る") && footer_has("貼り付け"))
        japanese = false
        translate_panel()
    }
}
