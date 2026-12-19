package main

import c "../cocoa"
import ui "../panel"

japanese: bool

tr :: proc(en, ja: string) -> string {
    return japanese ? ja : en
}

load_language :: proc() {
    japanese = c.str(c.obj(prefs, "stringForKey:", c.ns("language"))) == "ja"
}

save_language :: proc(use_japanese: bool) {
    if use_japanese == japanese { return }
    button := c.obj(status, "button")
    tooltip := c.str(c.obj(button, "toolTip"))
    clear_failed := tooltip == clear_warning()
    paste_failed := tooltip == paste_warning()
    japanese = use_japanese
    if clear_failed { c.send(button, "setToolTip:", c.ns(clear_warning())) }
    if paste_failed { c.send(button, "setToolTip:", c.ns(paste_warning())) }
    c.send(prefs, "setObject:forKey:", c.ns(tr("en", "ja")), c.ns("language"))
    c.auto_release(options.window)
    options = {}
    c.send(menu, "removeAllItems")
    populate_menu()
    if panel != nil {
        translate_panel()
        refresh()
    }
    if hud != nil {
        c.send(hud_stack, "setAccessibilityLabel:", c.ns(tr("Paste queue", "貼り付けキュー")))
        if c.msg(bool, hud, "isVisible") { show_next() }
    }
}

translate_panel :: proc() {
    title := c.ns(tr("Keyboard shortcuts (?)", "ショートカット (?)"))
    c.send(help_button, "setToolTip:", title)
    c.send(help_button, "setAccessibilityLabel:", title)
    c.send(search, "setPlaceholderString:", c.ns(tr("Search clipboard...    /", "クリップボードを検索…    /")))
    for item, filter in ui.FILTER_ITEMS {
        name := c.ns(tr(item.name, item.ja))
        icon := c.obj(c.cls("NSImage"), "imageWithSystemSymbolName:accessibilityDescription:",
                      c.ns(item.symbol), name)
        c.send(filters, "setImage:forSegment:", icon, int(filter))
        c.send(filters, "setToolTip:forSegment:", name, int(filter))
    }
    for label, i in separator_labels() {
        c.send(separators, "setLabel:forSegment:", label, i)
    }
}

separator_labels :: proc() -> [5]c.Obj {
    return {c.ns(tr("1 Newline", "1 改行")), c.ns(tr("2 Comma", "2 カンマ")),
            c.ns(tr("3 Space", "3 空白")), c.ns(tr("4 Tab", "4 タブ")), c.ns(tr("5 None", "5 なし"))}
}

clear_warning :: proc() -> string {
    return tr("Some history may remain on disk. Try Clear history again.",
              "履歴が残っている可能性があります。もう一度「履歴を消去」を実行してください。")
}

paste_warning :: proc() -> string {
    return tr("Copied. Allow MiniCap to control your Mac in Privacy & Security to paste directly.",
              "コピーしました。直接貼り付けるには「プライバシーとセキュリティ」でMiniCapに操作を許可してください。")
}
