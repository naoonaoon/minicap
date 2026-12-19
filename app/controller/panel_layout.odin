package main

import c "../cocoa"
import ui "../panel"

build_panel :: proc() {
    titled_full_size :: 1 | (1 << 15)
    panel = c.obj(c.obj(panel_class, "alloc"), "initWithContentRect:styleMask:backing:defer:",
                c.Rect{0,0,550,408}, int(NONACTIVATING_PANEL | titled_full_size), int(2), false)
    c.send(panel, "setTitleVisibility:", int(1))
    c.send(panel, "setTitlebarAppearsTransparent:", true)
    c.send(panel, "setFloatingPanel:", true)
    c.send(panel, "setHidesOnDeactivate:", false)
    c.send(panel, "setCollectionBehavior:", int(2 | FULL_SCREEN_AUXILIARY))
    c.send(panel, "setDelegate:", controller)
    content, uses_glass := ui.panel_content(panel, 20)
    search = ui.make_view("NSSearchField", {14,360,522,32})
    c.send(search, "setControlSize:", int(3))
    c.send(search, "setPlaceholderString:", c.ns("Search clipboard..."))
    c.send(search, "setDelegate:", controller)
    c.send(content, "addSubview:", search)
    images: [len(ui.FILTER_ITEMS)]c.Obj
    for item, filter in ui.FILTER_ITEMS {
        images[int(filter)] = c.obj(c.cls("NSImage"), "imageWithSystemSymbolName:accessibilityDescription:",
                                  c.ns(item.symbol), c.ns(item.name))
    }
    filters = segments(content, "segmentedControlWithImages:trackingMode:target:action:",
                       c.array(..images[:]), "refresh", {145,326,260,26})
    for item, filter in ui.FILTER_ITEMS {
        c.send(filters, "setToolTip:forSegment:", c.ns(item.name), int(filter))
    }
    scroll = ui.make_view("NSScrollView", {8,8,534,310})
    c.send(scroll, "setHasVerticalScroller:", true)
    c.send(scroll, "setDrawsBackground:", false)
    table = ui.make_view("NSTableView", c.msg(c.Rect, scroll, "bounds"))
    column := c.obj(c.obj(c.cls("NSTableColumn"), "alloc"), "initWithIdentifier:", c.ns("clip"))
    c.send(column, "setWidth:", f64(510))
    c.send(table, "addTableColumn:", column)
    c.release(column)
    c.send(table, "setHeaderView:", c.Obj(nil))
    c.send(table, "setRowHeight:", f64(32))
    c.send(table, "setStyle:", int(1))
    c.send(table, "setIntercellSpacing:", c.Size{3,ui.ROW_GAP})
    c.send(table, "setAllowsTypeSelect:", false)
    c.send(table, "setBackgroundColor:", c.obj(c.cls("NSColor"), "clearColor"))
    c.send(table, "setDataSource:", controller)
    c.send(table, "setDelegate:", controller)
    c.send(table, "setTarget:", controller)
    c.send(table, "setDoubleAction:", c.sel("paste"))
    c.send(scroll, "setDocumentView:", table)
    c.send(content, "addSubview:", scroll)
    footer = ui.add_label(content, "", {16,10,520,18})
    c.send(footer, "setTextColor:", c.obj(c.cls("NSColor"), "secondaryLabelColor"))
    c.send(footer, "setFont:", c.obj(c.cls("NSFont"), "systemFontOfSize:", f64(12)))
    c.send(panel, "setInitialFirstResponder:", table)
    preview = ui.make_view("NSScrollView", c.msg(c.Rect, scroll, "frame"))
    c.send(preview, "setHasVerticalScroller:", true)
    preview_text = ui.make_view("NSTextView", c.msg(c.Rect, preview, "bounds"))
    if uses_glass {
        c.send(preview, "setDrawsBackground:", false)
        c.send(preview_text, "setDrawsBackground:", false)
        c.send(preview_text, "setTextColor:", c.obj(c.cls("NSColor"), "labelColor"))
    }
    c.send(preview_text, "setEditable:", false)
    c.send(preview_text, "setFont:", c.obj(c.cls("NSFont"), "systemFontOfSize:", f64(14)))
    c.send(preview_text, "setTextContainerInset:", c.Size{10,8})
    c.send(preview_text, "setAutoresizingMask:", int(2))
    c.send(preview_text, "setVerticallyResizable:", true)
    c.send(preview, "setDocumentView:", preview_text)
    c.send(content, "addSubview:", preview)
    separators = segments(content, "segmentedControlWithLabels:trackingMode:target:action:",
                          c.array(c.ns("1 Newline"), c.ns("2 Comma"), c.ns("3 Space"), c.ns("4 Tab"), c.ns("5 None")),
                          "updateMerge", c.msg(c.Rect, search, "frame"))
    preview_mode(false)
}
