package main

import m "../../model"
import c "../cocoa"
import keys "../delivery"

prompted: bool
generation: uint
when SMOKE {
    simulate_access: bool
}

can_paste :: proc() -> bool {
    when SMOKE { return simulate_access }
    else { return keys.AXIsProcessTrusted() && keys.CGPreflightPostEventAccess() }
}

request_access :: proc() {
    when !SMOKE {
        if prompted { return }
        prompted = true
        keys.AXIsProcessTrustedWithOptions(c.dict(keys.kAXTrustedCheckOptionPrompt, c.obj(c.cls("NSNumber"), "numberWithBool:", true)))
    }
}

paste_denied :: proc(queued: bool) {
    if queued { cancel_queue() }
    c.send(c.obj(status, "button"), "setToolTip:", c.ns(paste_warning()))
    request_access()
}

begin_queue :: proc() {
    cancel_queue()
    if !can_paste() {
        show_message(tr("Allow MiniCap to control your Mac in System Settings > Privacy & Security.", "システム設定の「プライバシーとセキュリティ」でMiniCapに操作を許可してください。"))
        request_access()
        return
    }
    if !keys.register_key(keys.KEY_V, keys.CMD_KEY, 2, true, &next_key) || !keys.register_key(0x35, 0, 3, true, &cancel_key) {
        cancel_queue()
        show_message(tr("Cannot start the queue. Cmd+V or Esc is already in use.", "⌘V または Esc が使用中のためキューを開始できません。"))
        return
    }
    m.start(&queue, &history)
    clear(&history.selected)
    c.send(panel, "orderOut:", c.Obj(nil))
    show_next()
}

cancel_queue :: proc() {
    if next_key != nil { keys.UnregisterEventHotKey(next_key) }
    if cancel_key != nil { keys.UnregisterEventHotKey(cancel_key) }
    next_key, cancel_key = nil, nil
    held = false
    generation += 1
    if m.cancel(&queue) { save() }
    c.send(hud, "orderOut:", c.Obj(nil))
    c.send(hint, "setStringValue:", c.ns(""))
}
