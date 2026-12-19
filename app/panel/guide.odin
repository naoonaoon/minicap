package panel

import "core:strings"
import c "../cocoa"

Shortcut :: struct { label, keys: string }

guide_icon :: proc(parent: c.Obj, symbol: string, frame: c.Rect, tint: c.Obj) {
    icon := make_view("NSImageView", frame)
    image := c.obj(c.cls("NSImage"), "imageWithSystemSymbolName:accessibilityDescription:", c.ns(symbol), c.Obj(nil))
    c.send(icon, "setImage:", image)
    c.send(icon, "setImageScaling:", int(3))
    c.send(icon, "setContentTintColor:", tint)
    c.send(parent, "addSubview:", icon)
}

divider :: proc(parent: c.Obj, frame: c.Rect) {
    line := make_view("NSBox", frame)
    c.send(line, "setBoxType:", int(2))
    c.send(parent, "addSubview:", line)
}

guide_group :: proc(parent: c.Obj, x: f64, symbol, title: string, rows: []Shortcut) {
    appearance := c.obj(parent, "effectiveAppearance")
    dark := c.ns("NSAppearanceNameDarkAqua")
    match := c.obj(appearance, "bestMatchFromAppearancesWithNames:", c.array(dark, c.ns("NSAppearanceNameAqua")))
    rgb := [3]f64{0.04,0.38,0.31}
    if c.msg(bool, match, "isEqual:", dark) { rgb = {0.52,0.90,0.76} }
    tint := c.obj(c.cls("NSColor"), "colorWithSRGBRed:green:blue:alpha:", rgb[0], rgb[1], rgb[2], f64(1))
    guide_icon(parent, symbol, {x,271,17,18}, tint)
    heading := add_label(parent, title, {x+23,270,210,20})
    c.send(heading, "setFont:", c.obj(c.cls("NSFont"), "boldSystemFontOfSize:", f64(13)))
    c.send(heading, "setTextColor:", tint)
    for row, i in rows {
        y := 239 - 41*f64(i)
        if i > 0 { divider(parent, {x,y+20,234,1}) }
        left := keycaps(parent, row.keys, x+234, y)
        add_label(parent, row.label, {x,y-10,left-x-6,20})
    }
}

keycaps :: proc(parent: c.Obj, keys: string, right, y: f64) -> f64 {
    parts := strings.split(keys, " ")
    defer delete(parts)
    x := right
    #reverse for part in parts {
        plain := part == "–" || part == "/" && len(parts) > 1
        label := add_label(parent, part, {})
        c.send(label, "setAlignment:", int(1))
        c.send(label, "setFont:", c.obj(c.cls("NSFont"), "systemFontOfSize:weight:", f64(12), f64(0.23)))
        width := plain ? f64(10) : max(f64(25), c.msg(c.Size, label, "intrinsicContentSize").w+10)
        x -= width
        if !plain {
            box := make_view("NSBox", {x,y-12,width,24})
            c.send(box, "setBoxType:", int(4))
            c.send(box, "setCornerRadius:", f64(6))
            c.send(box, "setBorderWidth:", f64(1))
            c.send(box, "setBorderColor:", c.obj(c.cls("NSColor"), "separatorColor"))
            c.send(box, "setFillColor:", c.obj(c.cls("NSColor"), "controlBackgroundColor"))
            c.send(parent, "addSubview:positioned:relativeTo:", box, int(-1), label)
        }
        c.send(label, "setFrame:", c.Rect{x,y-9,width,18})
        x -= 4
    }
    return x
}

guide_footer :: proc(parent: c.Obj, note, close: string) {
    divider(parent, {0,51,502,1})
    keycaps(parent, "Esc", 457, 26)
    for field in ([]c.Obj{add_label(parent, note, {0,17,414,18}), add_label(parent, close, {464,17,40,18})}) {
        c.send(field, "setFont:", c.obj(c.cls("NSFont"), "systemFontOfSize:", f64(12)))
        c.send(field, "setTextColor:", c.obj(c.cls("NSColor"), "secondaryLabelColor"))
    }
}
