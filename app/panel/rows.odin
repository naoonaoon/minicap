package panel

import "base:runtime"
import c "../cocoa"

ROW_GAP :: 4

draw_row :: proc "c" (self, cmd: c.Obj, dirty: c.Rect) {
    context = runtime.default_context()
    color := c.obj(self, "backgroundColor")
    if cmd == c.sel("drawSelectionInRect:") {
        emphasized := c.msg(bool, self, "isEmphasized")
        color = c.obj(c.cls("NSColor"), emphasized ? "selectedContentBackgroundColor" : "unemphasizedSelectedContentBackgroundColor")
    } else if color == c.obj(c.cls("NSColor"), "clearColor") {
        return
    }
    bounds := c.msg(c.Rect, self, "bounds")
    bounds.y += ROW_GAP / 2
    bounds.h -= ROW_GAP
    c.send(color, "setFill")
    c.send(c.obj(c.cls("NSBezierPath"), "bezierPathWithRoundedRect:xRadius:yRadius:", bounds, f64(8), f64(8)), "fill")
}
