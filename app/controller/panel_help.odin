package main

import c "../cocoa"
import ui "../panel"

guide, guide_tabs, guide_body: c.Obj
Guide_Tab :: enum { History, Search, Merge, Queue }

close_guide :: proc() {
    if guide == nil { return }
    c.send(panel, "removeChildWindow:", guide)
    c.send(guide, "orderOut:", c.Obj(nil))
    c.auto_release(guide)
    guide, guide_tabs, guide_body = nil, nil, nil
}

guide_key :: proc(key: ui.Panel_Key, mods: int, question, repeated: bool) {
    if key == .Escape || question && !repeated { close_guide(); return }
    if mods != 0 || (key != .Left && key != .Right) { return }
    index := c.msg(int, guide_tabs, "selectedSegment")
    count := c.msg(int, guide_tabs, "segmentCount")
    step := key == .Left ? count-1 : 1
    c.send(guide_tabs, "setSelectedSegment:", (index+step)%count)
    update_guide()
}

show_guide :: proc() {
    editor := c.obj(search, "currentEditor")
    if guide != nil || c.msg(bool, editor, "hasMarkedText") { return }
    frame := c.msg(c.Rect, panel, "frame")
    guide = c.obj(c.obj(c.cls("NSPanel"), "alloc"), "initWithContentRect:styleMask:backing:defer:",
                  frame, int(NONACTIVATING_PANEL), int(2), false)
    c.send(guide, "setHidesOnDeactivate:", false)
    c.send(guide, "setTitle:", c.ns(tr("Shortcuts", "ショートカット")))
    content, _ := ui.panel_content(guide, 20)
    ui.guide_icon(content, "keyboard", {24,359,26,26}, c.obj(c.cls("NSColor"), "labelColor"))
    heading := ui.add_label(content, tr("Keyboard shortcuts", "ショートカット"), {58,360,380,24})
    c.send(heading, "setFont:", c.obj(c.cls("NSFont"), "boldSystemFontOfSize:", f64(17)))
    close := settings_button(content, "", "closeGuide", {494,356,34,32})
    name := c.ns(tr("Close", "閉じる"))
    c.send(close, "setImage:", c.obj(c.cls("NSImage"), "imageWithSystemSymbolName:accessibilityDescription:", c.ns("xmark"), name))
    c.send(close, "setAccessibilityLabel:", name)
    c.send(close, "setBezelStyle:", int(7))

    tabs := [Guide_Tab]string{
        .History = tr("History", "履歴"), .Search = tr("Search", "検索中"),
        .Merge = tr("Merge", "結合"), .Queue = tr("Queue", "キュー"),
    }
    guide_tabs = segments(content, len(tabs), "updateGuide", {22,305,506,38})
    c.send(guide_tabs, "setControlSize:", int(3))
    c.send(guide_tabs, "setSegmentDistribution:", int(1))
    for title, i in tabs { c.send(guide_tabs, "setLabel:forSegment:", c.ns(title), int(i)) }
    if editor != nil { c.send(guide_tabs, "setSelectedSegment:", int(Guide_Tab.Search)) }
    guide_body = ui.make_view("NSView", {24,0,502,302})
    c.send(content, "addSubview:", guide_body)
    update_guide()
    c.send(panel, "addChildWindow:ordered:", guide, int(1))
    c.send(guide, "orderFront:", c.Obj(nil))
}
