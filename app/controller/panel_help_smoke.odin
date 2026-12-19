package main

import c "../cocoa"

when SMOKE {
    footer_has :: proc(text: string) -> bool {
        return !hidden(footer) && c.msg(bool, c.obj(footer, "stringValue"), "containsString:", c.ns(text))
    }

    check_guide :: proc() {
        assert(press("?", smoke_shift) && visible(guide))
        assert(c.obj(guide, "parentWindow") == panel && c.msg(bool, panel, "isKeyWindow"))
        if glass := c.cls("NSGlassEffectView"); glass != nil {
            assert(c.msg(bool, c.obj(guide, "contentView"), "isKindOfClass:", glass))
        }
        assert(press("d") && len(rows) == 1)
        assert(press("\r") && visible(panel) && visible(guide))
        assert(press("\x1b") && guide == nil && visible(panel))
        assert(press("/") && !press("?", smoke_shift) && footer_has("Ctrl+S"))
        c.send(help_button, "performClick:", c.Obj(nil))
        assert(visible(guide) && press("\x1b") && editing())
        assert(press("\x1b") && hidden(footer))
        cell := history_cell(0)
        areas := c.obj(cell, "trackingAreas")
        area := c.obj(areas, "lastObject")
        button := c.obj(c.obj(area, "userInfo"), "objectForKey:", c.ns("button"))
        info := c.obj(area, "userInfo")
        show_picker(info, true)
        assert(button != nil && !hidden(button) && c.str(c.obj(button, "toolTip")) == "Select / Deselect (S)")
        show_picker(info, false)
        assert(hidden(button))
        show_picker(info, true)
        c.send(button, "performClick:", c.Obj(nil))
        assert(footer_has("1 selected") && !footer_has("Merge"))
        assert(press("s") && hidden(footer))
    }
}
