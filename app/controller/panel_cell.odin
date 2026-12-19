package main

import "base:runtime"
import "core:fmt"
import m "../../model"
import c "../cocoa"
import ui "../panel"

foreign import appkit_ui "system:AppKit.framework"
foreign appkit_ui {
    NSBackgroundColorAttributeName: c.Obj
    NSParagraphStyleAttributeName: c.Obj
}

table_cell :: proc "c" (self, cmd, sender, column: c.Obj, row: int) -> c.Obj {
    context = runtime.default_context()
    item: View
    if !get_view(row, &item) { return nil }
    cell := ui.make_view("NSTableCellView", {0,0,510,32})
    focus := ui.add_label(cell, "›", {0,6,12,20})
    c.send(focus, "setTag:", int(FOCUS_TAG))
    c.send(focus, "setHidden:", row != c.msg(int, sender, "selectedRow"))
    icon := ui.make_view("NSImageView", {12,6,20,20})
    source := c.ns(item.source)
    cached := c.obj(icons, "objectForKey:", source)
    if cached == nil && len(item.source) > 0 {
        workspace := c.obj(c.cls("NSWorkspace"), "sharedWorkspace")
        url := c.obj(workspace, "URLForApplicationWithBundleIdentifier:", source)
        if url != nil {
            cached = c.obj(workspace, "iconForFile:", c.obj(url, "path"))
            if cached != nil { c.send(icons, "setObject:forKey:", cached, source) }
        }
    }
    c.send(icon, "setImage:", cached)
    c.send(icon, "setToolTip:", source)
    c.send(cell, "addSubview:", icon)
    add_picker(cell, icon, item.rank > 0)
    value := c.ns(item.value)
    image := item.kind == .Image
    if image {
        thumb := ui.make_view("NSImageView", {38,1,46,30})
        small := c.obj(thumbs, "objectForKey:", value)
        c.send(thumb, "setImage:", small)
        c.send(cell, "addSubview:", thumb)
        if small == nil { thumbnail(value, thumb) }
    }
    if item.pinned {
        pin := ui.make_view("NSImageView", {451,8,16,16})
        c.send(pin, "setImage:", c.obj(filters, "imageForSegment:", int(m.Filter.Pinned)))
        c.send(cell, "addSubview:", pin)
    }
    if item.rank > 0 {
        buffer: [16]u8
        rank := ui.add_label(cell, fmt.bprintf(buffer[:], "%d", item.rank), {468,6,40,20})
        c.send(rank, "setAlignment:", int(1))
    }
    line := image ? c.ns(tr("Image", "画像")) : c.obj(value, "stringByReplacingOccurrencesOfString:withString:", c.ns("\n"), c.ns("  "))
    title := c.obj(c.obj(c.cls("NSMutableAttributedString"), "alloc"), "initWithString:", line)
    defer c.release(title)
    paragraph := c.auto_release(c.obj(c.cls("NSMutableParagraphStyle"), "new"))
    c.send(paragraph, "setLineBreakMode:", int(4))
    c.send(title, "addAttribute:value:range:", NSParagraphStyleAttributeName, paragraph, c.Range{0, c.msg(int, title, "length")})
    query := c.obj(search, "stringValue")
    if c.msg(int, query, "length") > 0 {
        match := c.msg(c.Range, line, "rangeOfString:options:", query, int(1))
        if match.location != NOT_FOUND {
            color := c.obj(c.obj(c.cls("NSColor"), "systemYellowColor"), "colorWithAlphaComponent:", f64(0.45))
            c.send(title, "addAttribute:value:range:", NSBackgroundColorAttributeName, color, match)
        }
    }
    left: f64 = image ? 90 : 38
    label := ui.add_label(cell, "", {left,6,446-left,20})
    c.send(label, "setAttributedStringValue:", title)
    c.send(label, "setMaximumNumberOfLines:", int(1))
    c.send(c.obj(label, "cell"), "setTruncatesLastVisibleLine:", true)
    c.send(label, "setLineBreakMode:", int(4))
    c.send(cell, "setTextField:", label)
    return cell
}
