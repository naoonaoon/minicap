package main

import c "../cocoa"
import ui "../panel"

update_guide :: proc() {
    c.send(guide_body, "setSubviews:", c.obj(c.cls("NSArray"), "array"))
    page := Guide_Tab(c.msg(int, guide_tabs, "selectedSegment"))
    move := ui.Shortcut{tr("Down / Up", "下へ / 上へ"), "J / K"}
    filter := ui.Shortcut{tr("Filter", "フィルター"), "⌘ 1 – 5"}
    copy := ui.Shortcut{tr("Copy one item", "1件をコピー"), "Enter"}
    select := ui.Shortcut{tr("Select / Deselect", "選択・解除"), "S"}
    merge := ui.Shortcut{tr("Preview merge", "結合プレビュー"), "M"}
    queue_start := ui.Shortcut{tr("Start queue", "キュー開始"), "Enter"}
    actions := tr("Actions", "操作")
    note: string
    switch page {
    case .History:
        ui.guide_group(guide_body, 0, "clock.arrow.circlepath", tr("Navigation", "移動と検索"), {
            move, {tr("Search", "検索"), "/"}, filter, {tr("Close history", "履歴を閉じる"), "Esc"},
            {tr("Settings", "設定"), "⌘ ,"},
        })
        ui.guide_group(guide_body, 268, "checkmark.square", actions, {
            select, copy, merge, {tr("Pin / Unpin", "ピン留め・解除"), "P"}, {tr("Delete", "削除"), "D"},
        })
        note = tr("With items selected, press Enter to start the queue.", "選択があると Enter でキューを開始します。")
    case .Search:
        ui.guide_group(guide_body, 0, "magnifyingglass", tr("Search", "検索中"), {
            {tr("Move down", "下へ"), "Ctrl J"}, {tr("Move up", "上へ"), "Ctrl K"},
            filter, {tr("Leave search", "検索を終了"), "Esc"},
        })
        ui.guide_group(guide_body, 268, "checkmark.square", actions, {
            {select.label, "Ctrl S"}, {merge.label, "Ctrl M"}, copy, queue_start,
        })
        note = tr("Type to filter your history.", "文字を入力すると履歴を絞り込めます。")
    case .Merge:
        choices: [len(ui.SEPARATORS)]ui.Shortcut
        keys := [?]string{"⌘ 1", "⌘ 2", "⌘ 3", "⌘ 4", "⌘ 5"}
        for item, i in ui.SEPARATORS { choices[i] = {tr(item.name, item.ja), keys[i]} }
        ui.guide_group(guide_body, 0, "arrow.triangle.merge", tr("Separators", "区切り文字"), choices[:])
        ui.guide_group(guide_body, 268, "checkmark.square", actions, {
            select, merge, {tr("Paste", "貼り付け"), "Enter"}, {tr("Back", "戻る"), "Esc"},
        })
        note = tr("Select at least two text or URL items to merge.", "テキストと URL を2件以上選ぶと結合できます。")
    case .Queue:
        ui.guide_group(guide_body, 0, "checkmark.square", tr("In history", "履歴で準備"), {move, select, queue_start})
        ui.guide_group(guide_body, 268, "list.bullet", tr("In the destination app", "貼り付け先で操作"), {
            {tr("Paste next", "次を貼り付け"), "⌘ V"}, {tr("Cancel queue", "キューを中止"), "Esc"},
        })
        note = tr("Paste one item at a time in selection order.", "選んだ順に、1件ずつ貼り付けます。")
    }
    ui.guide_footer(guide_body, note, tr("Close", "閉じる"))
}
