package panel

import c "../cocoa"

SEPARATORS :: [?]struct { value, example, name, ja: string }{
    {"\n", "A\nB", "Newline", "改行"},
    {",",  "A,B",  "Comma", "カンマ"},
    {" ",  "A\u2002B",  "Space", "空白"},
    {"\t", "A⇥B",  "Tab", "タブ"},
    {"",   "AB",   "No separator", "区切りなし"},
}

separator_image :: proc(example: string, description: c.Obj) -> c.Obj {
    image := c.auto_release(c.obj(c.obj(c.cls("NSImage"), "alloc"), "initWithSize:", c.Size{40,24}))
    c.send(image, "lockFocus")
    text := c.ns(example)
    size: f64 = example == "A\nB" ? 9 : 13
    font := c.obj(c.cls("NSFont"), "systemFontOfSize:weight:", size, f64(0.23))
    attributes := c.dict(c.ns("NSFont"), font)
    bounds := c.msg(c.Size, text, "sizeWithAttributes:", attributes)
    c.send(text, "drawAtPoint:withAttributes:", c.Point{(40-bounds.w)/2,(24-bounds.h)/2}, attributes)
    c.send(image, "unlockFocus")
    c.send(image, "setTemplate:", true)
    c.send(image, "setAccessibilityDescription:", description)
    return image
}
