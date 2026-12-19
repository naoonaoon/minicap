package main

import c "../cocoa"
import ui "../panel"

guide: c.Obj

close_guide :: proc() {
    if guide == nil { return }
    c.send(panel, "removeChildWindow:", guide)
    c.send(guide, "orderOut:", c.Obj(nil))
    c.auto_release(guide)
    guide = nil
}

show_guide :: proc() {
    if guide != nil || c.msg(bool, c.obj(search, "currentEditor"), "hasMarkedText") { return }
    frame := c.msg(c.Rect, panel, "frame")
    guide = c.obj(c.obj(c.cls("NSPanel"), "alloc"), "initWithContentRect:styleMask:backing:defer:",
                  frame, int(NONACTIVATING_PANEL), int(2), false)
    c.send(guide, "setHidesOnDeactivate:", false)
    c.send(guide, "setTitle:", c.ns(tr("Shortcuts", "ショートカット")))
    content, _ := ui.panel_content(guide, 20)
    heading := ui.add_label(content, tr("Keyboard shortcuts", "ショートカット"), {24,362,350,24})
    c.send(heading, "setFont:", c.obj(c.cls("NSFont"), "boldSystemFontOfSize:", f64(17)))
    settings_button(content, tr("Close  Esc", "閉じる  Esc"), "closeGuide", {408,357,120,32})
    shortcuts := [?]struct { action, normal, searching: string }{
        {tr("Action", "操作"), tr("History", "履歴"), tr("Search", "検索中")},
        {tr("Down / Up", "下へ / 上へ"), "J / K", "Ctrl+J / Ctrl+K"},
        {tr("Select / Deselect", "選択・解除"), "S", "Ctrl+S"},
        {tr("Preview merge", "結合プレビュー"), "M", "Ctrl+M"},
        {tr("Search", "検索"), "/", tr("Type to filter", "そのまま入力")},
        {tr("Pin / Unpin", "ピン留め・解除"), "P", "—"},
        {tr("Delete", "削除"), "D", "—"},
        {tr("Filter", "フィルター"), "⌘1 – 5", "⌘1 – 5"},
        {tr("Copy / Queue selection", "コピー・選択時はキュー開始"), "Enter", "Enter"},
        {tr("Close / Leave search", "閉じる / 検索を終了"), "Esc", "Esc"},
        {tr("Settings", "設定"), "⌘,", "⌘,"},
        {tr("Shortcuts", "ショートカット"), "?", tr("Click ?", "「?」をクリック")},
    }
    columns := [3]f64{24,250,374}
    for row, i in shortcuts {
        for value, col in ([3]string{row.action, row.normal, row.searching}) {
            x := columns[col]
            label := ui.add_label(content, value, {x,330-f64(i)*23,col == 0 ? 220 : 146,20})
            if i == 0 {
                c.send(label, "setTextColor:", c.obj(c.cls("NSColor"), "secondaryLabelColor"))
            }
        }
    }
    ui.add_label(content, tr("Merge     ⌘1–5  Separator     Enter  Paste     Esc  Back",
                             "結合　　 ⌘1〜5  区切り変更　 Enter  貼り付け　 Esc  戻る"), {24,40,508,20})
    ui.add_label(content, tr("Queue     ⌘V  Paste next     Esc  Cancel",
                             "キュー　 ⌘V  次を貼り付け　 Esc  中止"), {24,16,508,20})
    c.send(panel, "addChildWindow:ordered:", guide, int(1))
    c.send(guide, "orderFront:", c.Obj(nil))
}
