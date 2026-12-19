package panel

import c "../cocoa"

Separator :: struct {
    value, symbol, name, ja: string,
    font_size, baseline_offset: f64,
}

SEPARATORS :: [?]Separator{
    {"\n", "↵", "Newline",      "改行",       16, 0},
    {",",  ",", "Comma",        "カンマ",     21, 7},
    {" ",  "␣", "Space",        "空白",       21, 6},
    {"\t", "⇥", "Tab",          "タブ",       16, 0},
    {"",   "∅", "No separator", "区切りなし", 16, 0},
}

separator_image :: proc(item: Separator, description: c.Obj) -> c.Obj {
    image := c.auto_release(c.obj(c.obj(c.cls("NSImage"), "alloc"), "initWithSize:", c.Size{40,24}))
    c.send(image, "lockFocus")
    text := c.ns(item.symbol)
    font := c.obj(c.cls("NSFont"), "systemFontOfSize:weight:", item.font_size, f64(0.23))
    attributes := c.dict(c.ns("NSFont"), font)
    bounds := c.msg(c.Size, text, "sizeWithAttributes:", attributes)
    origin := c.Point{(40-bounds.w)/2, (24-bounds.h)/2 + item.baseline_offset}
    c.send(text, "drawAtPoint:withAttributes:", origin, attributes)
    c.send(image, "unlockFocus")
    c.send(image, "setTemplate:", true)
    c.send(image, "setAccessibilityDescription:", description)
    return image
}
