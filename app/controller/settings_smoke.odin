package main

import "core:fmt"
import c "../cocoa"
import keys "../delivery"

when SMOKE {
    check_menu :: proc() {
        assert(c.msg(int, menu, "numberOfItems") == 7)
        header := c.obj(c.obj(menu, "itemAtIndex:", int(0)), "view")
        bundle := c.obj(c.cls("NSBundle"), "mainBundle")
        version := c.obj(bundle, "objectForInfoDictionaryKey:", c.ns("CFBundleShortVersionString"))
        assert(has_label(header, "MiniCap") && has_label(header, fmt.tprintf("Version %s", c.str(version))))
        indices := [?]int{2,3,4,6}
        for title, i in ([]string{"Pause", "Settings…", "Launch at Login", "Quit"}) {
            item := c.obj(menu, "itemAtIndex:", indices[i])
            assert(c.str(c.obj(item, "title")) == title)
        }
        c.send(menu, "performActionForItemAtIndex:", int(2))
        assert(paused && c.str(c.obj(pause_item, "title")) == "Resume")
        for name in ([]c.Obj{NSWorkspaceDidWakeNotification, NSWorkspaceScreensDidWakeNotification,
                             NSWorkspaceSessionDidBecomeActiveNotification}) {
            assert(open_key != nil && keys.UnregisterEventHotKey(open_key) == 0)
            open_key = nil
            c.send(workspace_center(), "postNotificationName:object:", name, c.Obj(nil))
            assert(paused && open_key != nil)
        }
        for expected in ([]int{1,0}) {
            c.send(menu, "performActionForItemAtIndex:", int(4))
            assert(c.msg(int, login_item, "state") == expected)
        }
        c.send(menu, "performActionForItemAtIndex:", int(2))
        assert(!paused && c.str(c.obj(pause_item, "title")) == "Pause")
    }

    check_settings :: proc() {
        check_limit_warning()
        target := c.msg(i32, front_app(), "processIdentifier")
        c.send(menu, "performActionForItemAtIndex:", int(3))
        assert(visible(options.window) && !visible(panel))
        assert(c.msg(bool, options.window, "isKeyWindow"))
        if glass := c.cls("NSGlassEffectView"); glass != nil {
            assert(c.msg(bool, c.obj(options.window, "contentView"), "isKindOfClass:", glass))
            assert(!c.msg(bool, options.window, "isOpaque"))
        }
        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(!busy)
        original := history.limit
        check_limit_input()
        c.send(options.language, "selectItemAtIndex:", int(1))
        c.send(controller, "cancelSettings")
        settings()
        assert(c.msg(int, options.language, "indexOfSelectedItem") == 0)
        assert(c.msg(int, options.limit, "integerValue") == original)
        assert(c.msg(bool, options.save_button, "isEnabled"))
        c.send(options.limit, "setIntegerValue:", int(499))
        c.send(options.language, "selectItemAtIndex:", int(1))
        c.send(options.save_button, "performClick:", c.Obj(nil))
        assert(c.str(c.obj(prefs, "stringForKey:", c.ns("language"))) == "ja")
        assert(c.str(c.obj(pause_item, "title")) == "一時停止")
        assert(c.str(c.obj(login_item, "title")) == "ログイン時に起動")
        assert(c.str(c.obj(search, "placeholderString")) == "クリップボードを検索…    /")
        check_hud("残り2件", "B")
        assert(!visible(options.window) && history.limit == 499)
        assert(c.msg(int, prefs, "integerForKey:", c.ns("limit")) == 499)
        settings()
        assert(c.str(c.obj(options.window, "title")) == "MiniCap 設定")
        assert(c.msg(int, options.language, "indexOfSelectedItem") == 1)
        c.send(options.language, "selectItemAtIndex:", int(0))
        c.send(options.limit, "setIntegerValue:", original)
        c.send(controller, "saveSettings")
        assert(c.str(c.obj(pause_item, "title")) == "Pause")
        check_hud("2 left", "B")
        assert(history.limit == original && visible(hud))
        assert(c.msg(i32, front_app(), "processIdentifier") == target)
        check_keys(false)
        fmt.println("Menu header, pause/resume, settings validation, cancel and save during queue OK")
    }
}
