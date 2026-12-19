package main

import c "../cocoa"

erase :: proc() {
    alert := c.obj(c.cls("NSAlert"), "new")
    defer c.release(alert)
    c.send(alert, "setMessageText:", c.ns(tr("Clear all history, including pinned items and the queue?", "ピン留めとキューを含むすべての履歴を消去しますか？")))
    c.obj(alert, "addButtonWithTitle:", c.ns(tr("Cancel", "キャンセル")))
    c.obj(alert, "addButtonWithTitle:", c.ns(tr("Clear history", "履歴を消去")))
    if c.msg(int, alert, "runModal") == 1001 {
        erase_confirmed()
        validate_settings()
    }
}

erase_confirmed :: proc() {
    cancel_queue()
    clear_history()
    c.send(thumbs, "removeAllObjects")
    save(.Clear)
    refresh()
}
