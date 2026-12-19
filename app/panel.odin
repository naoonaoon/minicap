package main

import "base:runtime"
import "core:fmt"
import m "../model"

foreign import appkit_ui "system:AppKit.framework"
foreign appkit_ui {
    NSBackgroundColorAttributeName: Obj
    NSParagraphStyleAttributeName: Obj
}

panel, search, table, footer, hud, hint, preview, preview_text, separators, scroll, filters: Obj
search_selection: Range

NONACTIVATING_PANEL :: 1 << 7
FULL_SCREEN_AUXILIARY :: 1 << 8
NOT_FOUND :: max(int)
ROW_GAP :: 4

// Containers own the controls after addSubview: or setDocumentView:.
make_view :: proc(name: cstring, frame: Rect) -> Obj {
    return auto_release(obj(obj(cls(name), "alloc"), "initWithFrame:", frame))
}

panel_content :: proc(window: Obj, radius: f64) -> (content: Obj, uses_glass: bool) {
    original := obj(window, "contentView")
    if cls("NSGlassEffectView") == nil { return original, false }

    bounds := msg(Rect, original, "bounds")
    glass := make_view("NSGlassEffectView", bounds)
    send(glass, "setCornerRadius:", radius)
    content = make_view("NSView", bounds)
    send(glass, "setContentView:", content)
    send(window, "setOpaque:", false)
    send(window, "setBackgroundColor:", obj(cls("NSColor"), "clearColor"))
    send(window, "setContentView:", glass)
    return content, true
}

add_label :: proc(parent: Obj, text: string, frame: Rect) -> Obj {
    label := obj(cls("NSTextField"), "labelWithString:", ns(text))
    send(label, "setFrame:", frame)
    send(parent, "addSubview:", label)
    return label
}

FILTER_ITEMS :: [m.Filter]struct { name, symbol: string }{
    .All    = {"All", "square.grid.2x2"},
    .Text   = {"Text", "text.alignleft"},
    .URL    = {"URL", "link"},
    .Image  = {"Images", "photo"},
    .Pinned = {"Pinned", "pin.fill"},
}

segments :: proc(parent: Obj, factory: cstring, items: Obj, action: cstring, frame: Rect) -> Obj {
    control := obj(cls("NSSegmentedControl"), factory, items, int(0), controller, sel(action))
    send(control, "setFrame:", frame)
    send(control, "setSelectedSegment:", int(0))
    send(parent, "addSubview:", control)
    return control
}

build_panel :: proc() {
    titled_full_size :: 1 | (1 << 15)
    panel = obj(obj(panel_class, "alloc"), "initWithContentRect:styleMask:backing:defer:",
                Rect{0,0,550,408}, int(NONACTIVATING_PANEL | titled_full_size), int(2), false)
    send(panel, "setTitleVisibility:", int(1))
    send(panel, "setTitlebarAppearsTransparent:", true)
    send(panel, "setFloatingPanel:", true)
    send(panel, "setHidesOnDeactivate:", false)
    send(panel, "setCollectionBehavior:", int(2 | FULL_SCREEN_AUXILIARY))
    send(panel, "setDelegate:", controller)
    content, uses_glass := panel_content(panel, 20)
    search = make_view("NSSearchField", {14,360,522,32})
    send(search, "setControlSize:", int(3))
    send(search, "setPlaceholderString:", ns("Search clipboard..."))
    send(search, "setDelegate:", controller)
    send(content, "addSubview:", search)
    images: [len(FILTER_ITEMS)]Obj
    for item, filter in FILTER_ITEMS {
        images[int(filter)] = obj(cls("NSImage"), "imageWithSystemSymbolName:accessibilityDescription:",
                                  ns(item.symbol), ns(item.name))
    }
    filters = segments(content, "segmentedControlWithImages:trackingMode:target:action:",
                       array(..images[:]), "refresh", {145,326,260,26})
    for item, filter in FILTER_ITEMS {
        send(filters, "setToolTip:forSegment:", ns(item.name), int(filter))
    }
    scroll = make_view("NSScrollView", {8,8,534,310})
    send(scroll, "setHasVerticalScroller:", true)
    send(scroll, "setDrawsBackground:", false)
    table = make_view("NSTableView", msg(Rect, scroll, "bounds"))
    column := obj(obj(cls("NSTableColumn"), "alloc"), "initWithIdentifier:", ns("clip"))
    send(column, "setWidth:", f64(510))
    send(table, "addTableColumn:", column)
    release(column)
    send(table, "setHeaderView:", Obj(nil))
    send(table, "setRowHeight:", f64(32))
    send(table, "setStyle:", int(1))
    send(table, "setIntercellSpacing:", Size{3,ROW_GAP})
    send(table, "setAllowsTypeSelect:", false)
    send(table, "setBackgroundColor:", obj(cls("NSColor"), "clearColor"))
    send(table, "setDataSource:", controller)
    send(table, "setDelegate:", controller)
    send(table, "setTarget:", controller)
    send(table, "setDoubleAction:", sel("paste"))
    send(scroll, "setDocumentView:", table)
    send(content, "addSubview:", scroll)
    footer = add_label(content, "", {16,10,520,18})
    send(footer, "setTextColor:", obj(cls("NSColor"), "secondaryLabelColor"))
    send(footer, "setFont:", obj(cls("NSFont"), "systemFontOfSize:", f64(12)))
    send(panel, "setInitialFirstResponder:", table)
    preview = make_view("NSScrollView", msg(Rect, scroll, "frame"))
    send(preview, "setHasVerticalScroller:", true)
    preview_text = make_view("NSTextView", msg(Rect, preview, "bounds"))
    if uses_glass {
        send(preview, "setDrawsBackground:", false)
        send(preview_text, "setDrawsBackground:", false)
        send(preview_text, "setTextColor:", obj(cls("NSColor"), "labelColor"))
    }
    send(preview_text, "setEditable:", false)
    send(preview_text, "setFont:", obj(cls("NSFont"), "systemFontOfSize:", f64(14)))
    send(preview_text, "setTextContainerInset:", Size{10,8})
    send(preview_text, "setAutoresizingMask:", int(2))
    send(preview_text, "setVerticallyResizable:", true)
    send(preview, "setDocumentView:", preview_text)
    send(content, "addSubview:", preview)
    separators = segments(content, "segmentedControlWithLabels:trackingMode:target:action:",
                          array(ns("1 Newline"), ns("2 Comma"), ns("3 Space"), ns("4 Tab"), ns("5 None")),
                          "updateMerge", msg(Rect, search, "frame"))
    preview_mode(false)
}

show :: proc() {
    if msg(bool, panel, "isVisible") { send(panel, "orderOut:", Obj(nil)); return }
    if panel == nil { build_panel() }
    poll()
    clear(&history.selected)
    preview_mode(false)
    send(search, "setStringValue:", ns(""))
    refresh()
    send(panel, "center")
    send(panel, "makeKeyAndOrderFront:", Obj(nil))
    msg(bool, panel, "makeFirstResponder:", table)
}

resigned :: proc "c" (self, cmd, note: Obj) {
    context = runtime.default_context()
    send(panel, "orderOut:", Obj(nil))
}

text_changed :: proc "c" (self, cmd, note: Obj) {
    context = runtime.default_context()
    refresh()
}

row_count :: proc "c" (self, cmd, sender: Obj) -> int {
    return len(rows)
}

select_row :: proc(index: int) {
    if len(rows) == 0 { return }
    row := clamp(index, 0, len(rows)-1)
    indices := obj(cls("NSIndexSet"), "indexSetWithIndex:", row)
    send(table, "selectRowIndexes:byExtendingSelection:", indices, false)
    send(table, "scrollRowToVisible:", row)
}

refresh :: proc(row := 0) {
    if panel == nil { return }
    count := search_rows(str(obj(search, "stringValue")), m.Filter(msg(int, filters, "selectedSegment")))
    send(table, "reloadData")
    select_row(row)
    if !msg(bool, preview, "isHidden") {
        if len(history.selected) >= 2 { update_merge(); return }
        preview_mode(false)
    }
    show_message(count > 0 ? "" : len(history.items) > 0 ? "No matching items" : "Copy something to start your history")
}

show_message :: proc(message: string) {
    send(footer, "setStringValue:", ns(message))
    send(footer, "setHidden:", len(message) == 0)
    area := msg(Rect, preview, "frame")
    if len(message) > 0 {
        area.y += 30
        area.h -= 30
    }
    send(scroll, "setFrame:", area)
}

table_row :: proc "c" (self, cmd, sender: Obj, row: int) -> Obj {
    context = runtime.default_context()
    return make_view("MiniCapRow", msg(Rect, sender, "rectOfRow:", row))
}

draw_row :: proc "c" (self, cmd: Obj, dirty: Rect) {
    context = runtime.default_context()
    color := obj(self, "backgroundColor")
    if cmd == sel("drawSelectionInRect:") {
        emphasized := msg(bool, self, "isEmphasized")
        color = obj(cls("NSColor"), emphasized ? "selectedContentBackgroundColor" : "unemphasizedSelectedContentBackgroundColor")
    } else if color == obj(cls("NSColor"), "clearColor") {
        return
    }
    bounds := msg(Rect, self, "bounds")
    bounds.y += ROW_GAP / 2
    bounds.h -= ROW_GAP
    send(color, "setFill")
    send(obj(cls("NSBezierPath"), "bezierPathWithRoundedRect:xRadius:yRadius:", bounds, f64(8), f64(8)), "fill")
}

style_row :: proc "c" (self, cmd, sender, view: Obj, row: int) {
    context = runtime.default_context()
    item: View
    color := obj(sender, "backgroundColor")
    if get_view(row, &item) && item.rank > 0 {
        color = obj(cls("NSColor"), "unemphasizedSelectedContentBackgroundColor")
    }
    send(view, "setBackgroundColor:", color)
}

FOCUS_TAG :: 1

focus_changed :: proc "c" (self, cmd, note: Obj) {
    context = runtime.default_context()
    selected := msg(int, table, "selectedRow")
    visible := msg(Range, table, "rowsInRect:", msg(Rect, table, "visibleRect"))
    for row in visible.location..<visible.location+visible.length {
        cell := obj(table, "viewAtColumn:row:makeIfNecessary:", int(0), row, false)
        send(obj(cell, "viewWithTag:", int(FOCUS_TAG)), "setHidden:", row != selected)
    }
}

table_cell :: proc "c" (self, cmd, sender, column: Obj, row: int) -> Obj {
    context = runtime.default_context()
    item: View
    if !get_view(row, &item) { return nil }
    cell := make_view("NSTableCellView", {0,0,510,32})
    focus := add_label(cell, "›", {0,6,12,20})
    send(focus, "setTag:", int(FOCUS_TAG))
    send(focus, "setHidden:", row != msg(int, sender, "selectedRow"))
    icon := make_view("NSImageView", {12,6,20,20})
    source := ns(item.source)
    cached := obj(icons, "objectForKey:", source)
    if cached == nil && len(item.source) > 0 {
        workspace := obj(cls("NSWorkspace"), "sharedWorkspace")
        url := obj(workspace, "URLForApplicationWithBundleIdentifier:", source)
        if url != nil {
            cached = obj(workspace, "iconForFile:", obj(url, "path"))
            if cached != nil { send(icons, "setObject:forKey:", cached, source) }
        }
    }
    send(icon, "setImage:", cached)
    send(icon, "setToolTip:", source)
    send(cell, "addSubview:", icon)
    value := ns(item.value)
    image := item.kind == .Image
    if image {
        thumb := make_view("NSImageView", {38,1,46,30})
        small := obj(thumbs, "objectForKey:", value)
        send(thumb, "setImage:", small)
        send(cell, "addSubview:", thumb)
        if small == nil { thumbnail(value, thumb) }
    }
    if item.pinned {
        pin := make_view("NSImageView", {451,8,16,16})
        send(pin, "setImage:", obj(filters, "imageForSegment:", int(m.Filter.Pinned)))
        send(cell, "addSubview:", pin)
    }
    if item.rank > 0 {
        buffer: [16]u8
        rank := add_label(cell, fmt.bprintf(buffer[:], "%d", item.rank), {468,6,40,20})
        send(rank, "setAlignment:", int(1))
    }
    line := image ? ns("Image") : obj(value, "stringByReplacingOccurrencesOfString:withString:", ns("\n"), ns("  "))
    title := obj(obj(cls("NSMutableAttributedString"), "alloc"), "initWithString:", line)
    defer release(title)
    paragraph := auto_release(obj(cls("NSMutableParagraphStyle"), "new"))
    send(paragraph, "setLineBreakMode:", int(4))
    send(title, "addAttribute:value:range:", NSParagraphStyleAttributeName, paragraph, Range{0, msg(int, title, "length")})
    query := obj(search, "stringValue")
    if msg(int, query, "length") > 0 {
        match := msg(Range, line, "rangeOfString:options:", query, int(1))
        if match.location != NOT_FOUND {
            color := obj(obj(cls("NSColor"), "systemYellowColor"), "colorWithAlphaComponent:", f64(0.45))
            send(title, "addAttribute:value:range:", NSBackgroundColorAttributeName, color, match)
        }
    }
    left: f64 = image ? 90 : 38
    label := add_label(cell, "", {left,6,446-left,20})
    send(label, "setAttributedStringValue:", title)
    send(label, "setMaximumNumberOfLines:", int(1))
    send(obj(label, "cell"), "setTruncatesLastVisibleLine:", true)
    send(label, "setLineBreakMode:", int(4))
    send(cell, "setTextField:", label)
    return cell
}

CONTROL_MASK :: 1 << 18
COMMAND_MASK :: 1 << 20
SHIFT_MASK :: 1 << 17
OPTION_MASK :: 1 << 19

Panel_Key :: enum u16 {
    S = 1, D = 2, K = 40, J = 38, M = 46, P = 35,
    Comma = 43, Slash = 44, Return = 36, Escape = 53, Up = 126, Down = 125,
}

handle :: proc(event: Obj) -> bool {
    if !msg(bool, panel, "isKeyWindow") || obj(event, "window") != panel { return false }
    editor := obj(search, "currentEditor")
    if msg(bool, editor, "hasMarkedText") { return false }
    mods := msg(int, event, "modifierFlags") & (COMMAND_MASK | CONTROL_MASK | OPTION_MASK | SHIFT_MASK)
    key := Panel_Key(msg(u16, event, "keyCode"))
    if key == .Return && mods & (COMMAND_MASK | CONTROL_MASK) != 0 { return true }
    merging := !msg(bool, preview, "isHidden")
    command := mods & COMMAND_MASK != 0
    if merging || command {
        text := str(obj(event, "charactersIgnoringModifiers"))
        if len(text) == 1 && text[0] >= '1' && text[0] <= '5' {
            send(merging ? separators : filters, "setSelectedSegment:", int(text[0] - '1'))
            if merging { update_merge() } else { refresh() }
            return true
        }
    }
    if merging {
        if key == .Escape {
            preview_mode(false)
            if search_selection.location != NOT_FOUND {
                msg(bool, panel, "makeFirstResponder:", search)
                send(obj(search, "currentEditor"), "setSelectedRange:", search_selection)
            }
        } else if key == .Return {
            put(auto_release(obj(obj(preview_text, "string"), "copy")), .Text, .Once)
        } else { return false }
        return true
    }
    searching := editor != nil
    row := msg(int, table, "selectedRow")
    if mods == 0 && searching && key == .Escape {
        msg(bool, panel, "makeFirstResponder:", table)
        return true
    }
    if mods == 0 && !searching && key == .Slash {
        msg(bool, panel, "makeFirstResponder:", search)
        return true
    }
    if mods == (searching ? CONTROL_MASK : 0) {
        #partial switch key {
        case .J: select_row(row+1); return true
        case .K: select_row(row-1); return true
        case .S:
            if !msg(bool, event, "isARepeat") && row >= 0 {
                toggle(row)
                send(table, "reloadData")
                select_row(row)
                show_message("")
            }
            return true
        case .M:
            if len(history.selected) < 2 {
                show_message("Select at least two items to merge.")
            } else {
                search_selection = searching ? msg(Range, editor, "selectedRange") : Range{NOT_FOUND,0}
                update_merge()
            }
            return true
        }
    }
    if command && key == .Comma { settings(); return true }
    #partial switch key {
    case .Escape: send(panel, "orderOut:", Obj(nil))
    case .Up: select_row(row-1)
    case .Down: select_row(row+1)
    case .P, .D:
        if mods != 0 || searching { return false }
        if row >= 0 && !msg(bool, event, "isARepeat") {
            edit(row, key == .P)
            save()
            refresh(row)
        }
    case .Return:
        if len(history.selected) > 0 { begin_queue() } else { put_selection(.Copy_Only) }
    case: return false
    }
    return true
}

preview_mode :: proc(on: bool) {
    send(preview, "setHidden:", !on)
    send(separators, "setHidden:", !on)
    for view in ([]Obj{scroll, search, filters}) { send(view, "setHidden:", on) }
    if !on { send(preview_text, "setString:", ns("")) }
    msg(bool, panel, "makeFirstResponder:", on ? preview_text : table)
}

update_merge :: proc() {
    choices := [?]string{"\n", ",", " ", "\t", ""}
    text, ok := m.merge(&history, choices[msg(int, separators, "selectedSegment")])
    if !ok {
        if !msg(bool, preview, "isHidden") { preview_mode(false) }
        show_message("Only text and URLs can be merged.")
        return
    }
    defer delete(text)
    send(preview_text, "setString:", ns(text))
    preview_mode(true)
    show_message("")
}

show_next :: proc() {
    item: View
    left := next_view(&item)
    if left == 0 { cancel_queue(); return }
    if hud == nil {
        hud = obj(obj(cls("NSPanel"), "alloc"), "initWithContentRect:styleMask:backing:defer:",
                  Rect{0,0,440,46}, int(NONACTIVATING_PANEL), int(2), false)
        send(hud, "setLevel:", int(3))
        send(hud, "setHidesOnDeactivate:", false)
        send(hud, "setIgnoresMouseEvents:", true)
        send(hud, "setCollectionBehavior:", int(1 | FULL_SCREEN_AUXILIARY))
        content, uses_glass := panel_content(hud, 23)
        label_frame := uses_glass ? Rect{16,13,408,20} : Rect{10,12,420,20}
        hint = add_label(content, "", label_frame)
        send(hint, "setLineBreakMode:", int(4))
    }
    screen := msg(Rect, obj(cls("NSScreen"), "mainScreen"), "visibleFrame")
    send(hud, "setFrameOrigin:", Point{screen.x + screen.w - 460, screen.y + 24})
    buffer: [32]u8
    prefix := ns(fmt.bprintf(buffer[:], "%d left    ", left))
    value := ns(item.kind == .Image ? "Image" : item.value)
    send(hint, "setStringValue:", obj(prefix, "stringByAppendingString:", value))
    send(hud, "orderFrontRegardless")
}
