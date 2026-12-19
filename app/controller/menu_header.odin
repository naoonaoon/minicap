package main

import c "../cocoa"
import ui "../panel"

menu_header :: proc() -> c.Obj {
    view := ui.make_view("NSView", {0,0,242,52})
    icon := ui.make_view("NSImageView", {12,5,42,42})
    c.send(icon, "setImage:", c.obj(app, "applicationIconImage"))
    c.send(view, "addSubview:", icon)
    title := ui.add_label(view, "MiniCap", {62,26,164,18})
    c.send(title, "setFont:", c.obj(c.cls("NSFont"), "boldSystemFontOfSize:", f64(13)))
    bundle := c.obj(c.cls("NSBundle"), "mainBundle")
    version := c.obj(bundle, "objectForInfoDictionaryKey:", c.ns("CFBundleShortVersionString"))
    label := ui.add_label(view, "", {62,9,164,16})
    c.send(label, "setStringValue:", c.obj(c.ns(tr("Version ", "バージョン ")), "stringByAppendingString:", version))
    c.send(label, "setFont:", c.obj(c.cls("NSFont"), "systemFontOfSize:", f64(12)))
    c.send(label, "setTextColor:", c.obj(c.cls("NSColor"), "secondaryLabelColor"))
    return view
}
