package panel

import m "../../model"
import c "../cocoa"

// Containers own the controls after addSubview: or setDocumentView:.
make_view :: proc(name: cstring, frame: c.Rect) -> c.Obj {
    return c.auto_release(c.obj(c.obj(c.cls(name), "alloc"), "initWithFrame:", frame))
}

panel_content :: proc(window: c.Obj, radius: f64) -> (content: c.Obj, uses_glass: bool) {
    original := c.obj(window, "contentView")
    if c.cls("NSGlassEffectView") == nil { return original, false }

    bounds := c.msg(c.Rect, original, "bounds")
    glass := make_view("NSGlassEffectView", bounds)
    c.send(glass, "setCornerRadius:", radius)
    content = make_view("NSView", bounds)
    c.send(glass, "setContentView:", content)
    c.send(window, "setOpaque:", false)
    c.send(window, "setBackgroundColor:", c.obj(c.cls("NSColor"), "clearColor"))
    c.send(window, "setContentView:", glass)
    return content, true
}

add_label :: proc(parent: c.Obj, text: string, frame: c.Rect) -> c.Obj {
    label := c.obj(c.cls("NSTextField"), "labelWithString:", c.ns(text))
    c.send(label, "setFrame:", frame)
    c.send(parent, "addSubview:", label)
    return label
}

FILTER_ITEMS :: [m.Filter]struct { name, ja, symbol: string }{
    .All    = {"All", "すべて", "square.grid.2x2"},
    .Text   = {"Text", "テキスト", "text.alignleft"},
    .URL    = {"URL", "URL", "link"},
    .Image  = {"Images", "画像", "photo"},
    .Pinned = {"Pinned", "ピン留め", "pin.fill"},
}
