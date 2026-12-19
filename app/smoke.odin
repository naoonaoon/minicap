package main

import "base:runtime"
import "core:c/libc"
import "core:fmt"
import m "../model"

when SMOKE {
    foreign import smoke_lib "system:System"
    foreign smoke_lib {
        CreateEvent :: proc(allocator: Obj, class, kind: u32, time: f64, attributes: u32, event: ^Obj) -> i32 ---
        GetCurrentEventTime :: proc() -> f64 ---
        SetEventParameter :: proc(event: Obj, name, kind: u32, size: uint, data: rawptr) -> i32 ---
        SendEventToEventTarget :: proc(event, target: Obj) -> i32 ---
        ReleaseEvent :: proc(event: Obj) ---
        dispatch_suspend :: proc(queue: Obj) ---
        dispatch_resume :: proc(queue: Obj) ---
        mach_task_self_: u32
        task_info :: proc(task: u32, flavor: i32, info: rawptr, count: ^u32) -> i32 ---
        CFAbsoluteTimeGetCurrent :: proc() -> f64 ---
    }

    // TASK_VM_INFO_REV1, ending at phys_footprint.
    VM_Info :: struct {
        virtual_size: u64,
        region_count, page_size: i32,
        resident_size, resident_size_peak: u64,
        device, internal, external, reusable: [2]u64,
        purgeable, compressed: [3]u64,
        phys_footprint: u64,
    }

    start_smoke :: proc() {
        after(200, idle_test)
        fmt.eprintln("ready")
    }

    smoke_finished: bool
    idle_cpu: libc.clock_t
    idle_start: f64

    idle_test :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        for i in 0..<500 {
            sample := fmt.aprintf("sample %d 日本語", i)
            m.record(&history, sample, "com.apple.Safari", .Text, false)
            delete(sample)
        }
        idle_cpu = libc.clock()
        idle_start = CFAbsoluteTimeGetCurrent()
        after(6000, finish_idle)
    }

    vm_info :: proc() -> VM_Info {
        info: VM_Info
        count := u32(size_of(info)/4)
        assert(task_info(mach_task_self_, 22, &info, &count) == 0 && count == size_of(info)/4)
        return info
    }

    finish_idle :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        duration := CFAbsoluteTimeGetCurrent() - idle_start
        usage := 100 * f64(libc.clock() - idle_cpu) / libc.CLOCKS_PER_SEC / duration
        info := vm_info()
        fmt.printf("idle %.2fs %.3f%% footprint %.2f MiB RSS %.2f MiB\n", duration, usage,
                   f64(info.phys_footprint)/1048576, f64(info.resident_size)/1048576)
        clear_history()
        check_upgrade()
    }

    history_cell :: proc(row: int) -> Obj {
        return obj(table, "viewAtColumn:row:makeIfNecessary:", int(0), row, true)
    }

    has_label :: proc(cell: Obj, text: string) -> bool {
        views := obj(cell, "subviews")
        for i in 0..<msg(int, views, "count") {
            view := obj(views, "objectAtIndex:", i)
            if msg(bool, view, "isKindOfClass:", cls("NSTextField")) &&
               !hidden(view) && str(obj(view, "stringValue")) == text { return true }
        }
        return false
    }

    check_history_rows :: proc() {
        clear_history()
        sample :: "[1] 日本語"
        m.record(&history, sample, "", .Text)
        for i in 0..<20 {
            m.record(&history, fmt.tprintf("draft %d", i), "", .Text)
        }
        show()
        select_row(20)
        send(panel, "displayIfNeeded")
        frame := msg(Rect, obj(history_cell(20), "textField"), "frame")
        for i in 0..<10 {
            select_row(11+i)
            assert(press("s"))
        }
        assert(has_label(history_cell(20), "10"))
        assert(has_label(history_cell(20), "›"))
        assert(msg(Rect, obj(history_cell(20), "textField"), "frame") == frame)
        select_row(11)
        top := msg(Rect, table, "visibleRect").y
        assert(top > 0 && press("s") && selected_row() == 11)
        assert(has_label(history_cell(11), "›") && !has_label(history_cell(20), "›"))
        assert(msg(Rect, table, "visibleRect").y == top && obj(panel, "firstResponder") == table)
        for i in 1..=9 {
            assert(has_label(history_cell(11+i), fmt.tprintf("%d", i)))
        }
        select_row(20)
        top = msg(Rect, table, "visibleRect").y
        assert(press("p") && selected_row() == 20 && msg(Rect, table, "visibleRect").y == top)
        cell := history_cell(20)
        assert(has_pin(cell) && has_label(cell, "9"))
        field := obj(cell, "textField")
        assert(str(obj(field, "stringValue")) == sample && msg(Rect, field, "frame") == frame)
        send(search, "setStringValue:", ns("日本"))
        refresh()
        title := obj(obj(history_cell(0), "textField"), "attributedStringValue")
        match: Range
        assert(obj(title, "attribute:atIndex:effectiveRange:", NSBackgroundColorAttributeName, int(4), &match) != nil)
        assert(match == Range{4,2})
        assert(press("\x1b") && !visible(panel))
        flush()
        fmt.println("History order, pin, text position, scroll, focus and search highlight OK")
    }

    benchmark_panel :: proc() {
        check_history_rows()
        clear_history()
        for i in 0..<500 {
            sample := fmt.aprintf("sample %d 日本語 %s", i, i%2 == 1 ? "Odin" : "macOS")
            m.record(&history, sample, "com.apple.Safari", .Text, false)
            delete(sample)
        }
        for _ in 0..<5 {
            start := CFAbsoluteTimeGetCurrent()
            for k in 0..<100 {
                assert(search_rows(k%2 == 1 ? "語 odIN" : "語 MacOS", .All) == 250)
            }
            end := CFAbsoluteTimeGetCurrent()
            show()
            send(panel, "displayIfNeeded")
            assert(visible(panel) && len(rows) == 500)
            fmt.printf("search=%.4f ms popup=%.3f ms\n", (end-start)*10, (CFAbsoluteTimeGetCurrent()-end)*1000)
            send(panel, "orderOut:", Obj(nil))
        }
        assert(msg(bool, obj(cls("NSFileManager"), "defaultManager"), "removeItemAtPath:error:", directory, Obj(nil)))
        send(board, "releaseGlobally")
        send(prefs, "removePersistentDomainForName:", obj(directory, "lastPathComponent"))
        smoke_finished = true
        send(app, "terminate:", Obj(nil))
    }

    smoke_cmd :: 1 << 20
    smoke_ctrl :: 1 << 18
    smoke_shift :: 1 << 17

    key_available :: proc(code, flags: u32) -> bool {
        probe: Obj
        ok := register_key(code, flags, 9, false, &probe)
        if probe != nil { UnregisterEventHotKey(probe) }
        return ok
    }

    check_keys :: proc(available: bool) {
        assert(key_available(0x09, 1 << 8) == available)
        assert(key_available(0x35, 0) == available)
    }

    send_hotkey :: proc(id: u32, pressed: bool) {
        event: Obj
        key := [2]u32{0x6d696e69, id} // 'mini'
        assert(CreateEvent(nil, 0x6b657962, pressed ? 5 : 6, GetCurrentEventTime(), 0, &event) == 0)
        defer ReleaseEvent(event)
        assert(SetEventParameter(event, 0x2d2d2d2d, 0x686b6964, size_of(key), &key) == 0)
        assert(SendEventToEventTarget(event, GetApplicationEventTarget()) == 0)
    }

    key_event :: proc(text: string, flags: int = 0) -> Obj {
        code: u16
        switch text {
        case "/": code = 0x2c
        case "j": code = 0x26
        case "k": code = 0x28
        case "p": code = 0x23
        case "d": code = 0x02
        case "s": code = 0x01
        case "m": code = 0x2e
        case "1": code = 0x12
        case "2": code = 0x13
        case "3": code = 0x14
        case "4": code = 0x15
        case "5": code = 0x17
        case "\r": code = 0x24
        case "\x1b": code = 0x35
        case "\x7f": code = 0x33
        case: panic("unknown test key")
        }
        Key_Event :: #type proc "c" (receiver, selector: Obj, kind: int, location: Point, flags: int,
            timestamp: f64, window: int, ctx, chars, unmodified: Obj, repeated: bool, code: u16) -> Obj
        create := cast(Key_Event)objc_msgSend
        chars := ns(text)
        uptime := msg(f64, obj(cls("NSProcessInfo"), "processInfo"), "systemUptime")
        event := create(cls("NSEvent"), sel("keyEventWithType:location:modifierFlags:timestamp:windowNumber:context:characters:charactersIgnoringModifiers:isARepeat:keyCode:"),
                        10, {}, flags, uptime, msg(int, panel, "windowNumber"), nil, chars, chars, false, code)
        return event
    }

    press :: proc(text: string, flags: int = 0) -> bool {
        return handle(key_event(text, flags))
    }

    check_composition :: proc() {
        editor := obj(search, "currentEditor")
        send(editor, "setMarkedText:selectedRange:replacementRange:", ns("にほんご"), Range{4,0}, Range{NOT_FOUND,0})
        assert(msg(bool, editor, "hasMarkedText"))
        assert(!press("\r") && !press("\x1b") && !press("s", smoke_ctrl))
        send(editor, "insertText:replacementRange:", ns("日本語"), Range{NOT_FOUND,0})
        assert(!msg(bool, editor, "hasMarkedText") && query() == "日本語")
        assert(visible(panel) && editing() && len(rows) == 1)
        fmt.println("AppKit marked text and Japanese composition OK")
    }

    visible :: proc(view: Obj) -> bool { return msg(bool, view, "isVisible") }
    hidden :: proc(view: Obj) -> bool { return msg(bool, view, "isHidden") }
    editing :: proc() -> bool { return obj(search, "currentEditor") != nil }
    query :: proc() -> string { return str(obj(search, "stringValue")) }
    selected_row :: proc() -> int { return msg(int, table, "selectedRow") }
    row_color :: proc(row: int) -> Obj {
        return obj(obj(table, "rowViewAtRow:makeIfNecessary:", row, true), "backgroundColor")
    }
    board_change :: proc() -> int { return msg(int, board, "changeCount") }
    board_text :: proc() -> string { return str(obj(board, "stringForType:", NSPasteboardTypeString)) }

    set_text :: proc(text: string) {
        msg(int, board, "clearContents")
        assert(msg(bool, board, "setString:forType:", ns(text), NSPasteboardTypeString))
    }

    check_filters :: proc() {
        children := obj(filters, "accessibilityChildren")
        if msg(int, children, "count") == 1 {
            children = obj(obj(children, "firstObject"), "accessibilityChildren")
        }
        assert(msg(int, children, "count") == 5)
        keys := "12345"
        for name, i in ([]string{"All", "Text", "URL", "Images", "Pinned"}) {
            assert(obj(filters, "imageForSegment:", i) != nil)
            assert(str(obj(filters, "labelForSegment:", i)) == "")
            assert(str(obj(filters, "toolTipForSegment:", i)) == name)
            child := obj(children, "objectAtIndex:", i)
            assert(str(obj(child, "accessibilityLabel")) == name)
            assert(press(keys[i:i+1], smoke_cmd))
            assert(msg(int, filters, "selectedSegment") == i)
            assert(len(rows) == (i < 2 ? 1 : 0))
        }
        for i in ([]int{1, 2, 3, 4, 0}) {
            child := obj(children, "objectAtIndex:", i)
            msg(bool, child, "accessibilityPerformPress")
            assert(msg(int, filters, "selectedSegment") == i)
            assert(msg(int, table, "numberOfRows") == (i < 2 ? 1 : 0))
            if i < 2 {
                cell := obj(table, "viewAtColumn:row:makeIfNecessary:", int(0), int(0), true)
                assert(str(obj(obj(cell, "textField"), "stringValue")) == "日本語ABC")
            } else {
                assert(!hidden(footer) && str(obj(footer, "stringValue")) == "No matching items")
            }
        }
    }

    has_pin :: proc(cell: Obj) -> bool {
        children := obj(cell, "accessibilityChildren")
        for i in 0..<msg(int, children, "count") {
            child := obj(children, "objectAtIndex:", i)
            if str(obj(child, "accessibilityLabel")) == "Pinned" { return true }
        }
        return false
    }

    smoke_panel :: proc() {
        assert(obj(obj(status, "button"), "window") != nil && open_key != nil)
        set_text("日本語ABC")
        poll()
        show()
        assert(!hidden(search) && !hidden(filters) && obj(search, "window") == panel && obj(filters, "window") == panel)
        if glass := cls("NSGlassEffectView"); glass != nil {
            surface := obj(panel, "contentView")
            assert(msg(bool, surface, "isKindOfClass:", glass) && !msg(bool, panel, "isOpaque"))
            assert(msg(bool, table, "isDescendantOf:", surface) && !msg(bool, scroll, "drawsBackground"))
            assert(msg(bool, preview_text, "isDescendantOf:", surface))
            assert(!msg(bool, preview, "drawsBackground") && !msg(bool, preview_text, "drawsBackground"))
        } else {
            assert(msg(bool, preview_text, "drawsBackground"))
        }
        assert(str(obj(search, "placeholderString")) == "Search clipboard...")
        check_filters()
        assert(str(obj(pause_item, "title")) == "Pause recording")
        assert(hidden(footer) && msg(Rect, scroll, "frame").y == 8)
        assert(!editing())
        send(app, "sendEvent:", key_event("/"))
        assert(editing() && query() == "" && hidden(footer))
        for key in ([]string{"j", "k", "/", "p", "d"}) { assert(!press(key)) }
        check_composition()
        send(search, "setStringValue:", ns("語ab"))
        refresh()
        send(panel, "displayIfNeeded")
        assert(visible(panel) && len(rows) == 1 && selected_row() == 0)
        assert(press("\x1b"))
        assert(visible(panel) && !editing() && len(rows) == 1 && query() == "語ab")
        selected: View
        assert(press("p") && get_view(0, &selected) && selected.pinned)
        assert(has_pin(history_cell(0)))
        assert(press("p") && get_view(0, &selected) && !selected.pinned)
        assert(!has_pin(history_cell(0)))
        simulate_access = true
        before := board_change()
        assert(press("\r", smoke_cmd))
        assert(visible(panel) && board_change() == before && !busy)
        assert(press("\r"))
        assert(!visible(panel) && board_change() != before && !busy && sent_keys == 0)
        simulate_access = false
        assert(board_text() == "日本語ABC")
        poll()
        assert(len(history.items) == 1)
        fmt.println("status, hotkey, panel, JP search, Cmd+Enter inactive, Enter copies OK, AX=", AXIsProcessTrusted())

        m.record(&history, "B", "", .Text, false)
        show()
        assert(press("/"))
        send(search, "setStringValue:", ns("b"))
        refresh()
        assert(len(rows) == 2 && selected_row() == 0)
        assert(press("j", smoke_ctrl) && selected_row() == 1 && editing() && query() == "b")
        assert(press("k", smoke_ctrl) && selected_row() == 0 && editing() && query() == "b")
        assert(!press("s") && !press("m"))
        assert(press("s", smoke_ctrl) && len(history.selected) == 1 && editing())
        assert(press("j", smoke_ctrl) && press("s", smoke_ctrl) && press("m", smoke_ctrl))
        assert(!hidden(preview) && str(obj(preview_text, "string")) == "B\n日本語ABC")
        assert(press("\x1b"))
        assert(hidden(preview) && editing() && selected_row() == 1)
        assert(query() == "b" && len(history.selected) == 2)
        assert(press("s", smoke_ctrl) && press("k", smoke_ctrl) && press("s", smoke_ctrl))
        assert(len(history.selected) == 0)
        send(obj(search, "currentEditor"), "setSelectedRange:", Range{1, 0})
        send(obj(search, "currentEditor"), "insertText:", ns("c"))
        assert(query() == "bc" && len(rows) == 1)
        send(search, "setStringValue:", ns(""))
        refresh()
        assert(press("\x1b"))
        fmt.println("Ctrl+J/K in search and continued typing OK")

        assert(press("j") && selected_row() == 1)
        assert(press("k") && selected_row() == 0)
        assert(press("s"))
        assert(press("j") && selected_row() == 1)
        assert(press("s") && len(history.selected) == 2 && selected_row() == 1)
        assert(!msg(bool, row_color(0), "isEqual:", obj(table, "backgroundColor")))
        assert(hidden(footer) && msg(Rect, scroll, "frame").y == 8)
        assert(press("k") && selected_row() == 0)
        assert(press("s") && selected_row() == 0)
        assert(get_view(0, &selected) && selected.rank == 0)
        assert(get_view(1, &selected) && selected.rank == 1)
        assert(press("j") && selected_row() == 1)
        assert(msg(bool, row_color(0), "isEqual:", obj(table, "backgroundColor")))
        assert(press("s") && selected_row() == 1)
        assert(len(history.selected) == 0)
        assert(press("k") && press("s") && press("j") && press("s"))
        assert(!press("j", smoke_cmd))
        assert(press("\r", smoke_cmd | smoke_shift) && hidden(preview))
        assert(press("m") && hidden(search) && hidden(filters) && !hidden(separators))
        assert(hidden(footer) && msg(Rect, preview, "frame").y == 8)
        assert(str(obj(separators, "labelForSegment:", int(0))) == "1 Newline")
        assert(str(obj(preview_text, "string")) == "B\n日本語ABC")
        assert(press("2") && str(obj(preview_text, "string")) == "B,日本語ABC")
        assert(press("\x1b") && hidden(preview) && !editing() && selected_row() == 1)
        assert(!hidden(search) && !hidden(filters) && hidden(separators))
        fmt.println("j/k navigation, slash search, s/m and Ctrl+S/Ctrl+M OK")

        check_keys(true)
        first: View
        assert(press("\r"))
        assert(!hidden(footer) && msg(bool, obj(footer, "stringValue"), "containsString:", ns("Privacy & Security")))
        assert(msg(Size, footer, "intrinsicContentSize").w <= msg(Rect, footer, "frame").w)
        assert(next_view(&first) == 0 && len(history.selected) == 2)
        check_keys(true)
        simulate_access = true
        assert(press("\r"))
        check_keys(false)
        assert(next_view(&first) == 2 && first.value == "B" && visible(hud) && !msg(bool, hud, "isKeyWindow"))
        assert(obj(hint, "window") == hud && msg(bool, hud, "ignoresMouseEvents"))
        if glass := cls("NSGlassEffectView"); glass != nil {
            assert(msg(bool, obj(hud, "contentView"), "isKindOfClass:", glass) && !msg(bool, hud, "isOpaque"))
        }
        assert(str(obj(hint, "stringValue")) == "2 left    B")
        fmt.println("No shortcut hints, expanded list and preview, permission message OK")
        // Keep the intervening copy out of the next history test.
        set_paused(true)
        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(busy && board_text() == "B")
        set_text("intervening copy")
        after(150, check_changed_board)
    }

    simulate_focus_loss: bool

    check_changed_board :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        assert(!busy && sent_keys == 0 && board_text() == "intervening copy")
        assert(m.remaining(&queue) == 2 && visible(hud))
        set_paused(false)
        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(busy && board_text() == "B")
        simulate_focus_loss = true
        after(150, check_lost_focus)
    }

    check_lost_focus :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        simulate_focus_loss = false
        assert(!busy && sent_keys == 0 && m.remaining(&queue) == 2)
        assert(visible(hud) && str(obj(hint, "stringValue")) == "2 left    B")
        fmt.println("Clipboard change and focus loss preserve the pending queue item OK")
        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(busy && board_text() == "B")
        simulate_access = false
        after(150, check_revoked_queue)
    }

    check_revoked_queue :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        assert(!busy && sent_keys == 0 && board_text() == "B")
        assert(m.remaining(&queue) == 0 && !visible(hud))
        check_keys(true)
        fmt.println("Permission revoked before queued paste leaves a copy and releases hotkeys OK")
        simulate_access = true
        show()
        toggle(0)
        toggle(1)
        assert(press("\r"))
        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(busy)
        show()
        toggle(1)
        toggle(0)
        assert(press("\r"))
        simulate_access = false
        after(150, check_replacement_queue)
    }

    check_replacement_queue :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        first: View
        assert(!busy && sent_keys == 0 && next_view(&first) == 2 && first.value == "日本語ABC")
        check_keys(false)
        fmt.println("Stale permission check preserves the replacement queue OK")
        simulate_access = true
        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(busy && board_text() == "日本語ABC")
        simulate_focus_loss = true
        simulate_access = false
        after(150, check_revoked_without_focus)
    }

    check_revoked_without_focus :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        simulate_focus_loss = false
        assert(!busy && sent_keys == 0 && board_text() == "日本語ABC")
        assert(m.remaining(&queue) == 0 && !visible(hud))
        check_keys(true)
        fmt.println("Revocation with focus loss releases both queue hotkeys OK")
        simulate_access = true
        show()
        toggle(0)
        toggle(1)
        assert(press("\r"))
        test_step(0)
    }

    queue_target: i32

    test_step :: proc(i: int) {
        if i == 0 { queue_target = msg(i32, front_app(), "processIdentifier") }
        first: View
        send_hotkey(2, true)
        send_hotkey(2, true)
        assert(next_view(&first) == 2-i && visible(hud))
        send_hotkey(2, false)
        assert(busy)
        after(150, check_step, rawptr(uintptr(i)))
    }

    check_step :: proc "c" (data: rawptr) {
        context = runtime.default_context()
        i := int(uintptr(data))
        first: View
        assert(!busy && sent_keys == 2*(i+1))
        assert(queue_target != 0 && msg(i32, front_app(), "processIdentifier") == queue_target)
        assert(next_view(&first) == 1-i && visible(hud) == (i == 0))
        assert(board_text() == (i == 1 ? "日本語ABC" : "B"))
        if i == 0 { test_step(1); return }
        check_keys(true)
        show()
        toggle(0)
        toggle(1)
        assert(press("\r") && next_view(&first) == 2 && visible(hud))
        send_hotkey(2, true)
        send_hotkey(3, true)
        send_hotkey(2, false)
        assert(!visible(hud) && next_view(&first) == 0 && !busy && sent_keys == 4)
        check_keys(true)
        show()
        toggle(0)
        toggle(1)
        assert(press("\r"))
        send_hotkey(2, true)
        send_hotkey(2, false)
        assert(busy)
        send_hotkey(3, true)
        after(150, check_history)
    }

    check_history :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        first: View
        assert(!busy && sent_keys == 4 && next_view(&first) == 0 && !visible(hud))
        simulate_access = false
        show()
        toggle(0)
        toggle(1)
        assert(press("m") && press("2") && press("\r"))
        assert(board_text() == "B,日本語ABC")
        assert(!visible(panel) && !busy && sent_keys == 4)
        fmt.println("Cmd+V/Esc registration, permission denial, repeat, finish, cancel OK (simulated delivery)")
        show()
        select_row(1)
        simulate_access = true
        action, target := obj(table, "doubleAction"), obj(table, "target")
        assert(msg(bool, target, "respondsToSelector:", action))
        assert(msg(bool, table, "sendAction:to:", action, target))
        assert(!visible(panel) && busy && board_text() == "日本語ABC")
        simulate_access = false
        after(150, check_revoked_once)
    }

    check_revoked_once :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        assert(!busy && sent_keys == 4 && board_text() == "日本語ABC")
        fmt.println("Permission revoked before double-click paste leaves a copy OK")
        simulate_access = true
        show()
        select_row(1)
        assert(msg(bool, table, "sendAction:to:", obj(table, "doubleAction"), obj(table, "target")))
        assert(!visible(panel) && busy && board_text() == "日本語ABC")
        after(150, check_storage)
    }

    CYCLES :: #config(SMOKE_CYCLES, 0)
    #assert(CYCLES >= 0)
    cycle: int

    scroll_to_image :: proc() {
        send(thumbs, "removeAllObjects")
        set_image(fixture_data(LEGACY_PNG), NSPasteboardTypePNG)
        for i in 0..<24 {
            buffer: [32]byte
            m.record(&history, fmt.bprintf(buffer[:], "row %d", i), "", .Text)
        }
        show()
        assert(len(rows) == 25)
        select_row(24)
        send(panel, "displayIfNeeded")
        select_row(21)
        top := msg(Rect, table, "visibleRect").y
        assert(top > 0 && press("s") && selected_row() == 21)
        assert(msg(Rect, table, "visibleRect").y == top)
        assert(press("s") && selected_row() == 21 && len(history.selected) == 0)
        assert(msg(Rect, table, "visibleRect").y == top)
        select_row(24)
        assert(selected_row() == 24 && press("\x1b") && !visible(panel))
        clear_history()
        save()
        flush()
        // All writer completions precede this sample on the main queue.
        after(300, sample_cycle)
    }

    sample_cycle :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        assert(len(pending) == 0 && file_data(store_path(ns(LEGACY_IMAGE))) == nil)
        assert(obj(thumbs, "objectForKey:", ns(LEGACY_IMAGE)) != nil)
        check_keys(true)
        cycle += 1
        fmt.printf("cycle %d footprint %.2f MiB\n", cycle, f64(vm_info().phys_footprint)/1048576)
        after(cycle == CYCLES || cycle == 5 ? 5000 : 0, repeat_panel)
    }

    repeat_panel :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        send(separators, "setSelectedSegment:", int(0))
        sent_keys = 0
        smoke_panel()
    }

    check_storage :: proc "c" (_: rawptr) {
        context = runtime.default_context()
        assert(!busy && sent_keys == 6)
        fmt.println("Double-click pastes the selected row once OK")
        simulate_access = false
        show()
        assert(!press("\x7f", smoke_cmd) && !press("p", smoke_cmd))
        assert(press("d") && len(history.items) == 1)
        assert(press("\x1b") && !visible(panel))
        fmt.println("p pin, d delete, Esc search exit and close OK")
        flush()
        clear_history()
        assert(m.restore(&history, str(path)) && len(history.items) == 1)
        when CYCLES > 0 {
            if cycle < CYCLES {
                clear_history()
                scroll_to_image()
                return
            }
        }
        skip_next()
        set_text("excluded by skip")
        poll()
        pause_recording()
        set_text("excluded during pause")
        poll()
        set_text("excluded before resume")
        pause_recording()
        poll()
        set_text("excluded by marker")
        assert(msg(bool, board, "setString:forType:", ns("true"), ns("org.nspasteboard.ConcealedType")))
        poll()
        assert(len(history.items) == 1)
        source := ns("org.nspasteboard.source")
        send(prefs, "setObject:forKey:", ns("test.other, Test.Private "), ns("exclude"))
        set_text("excluded by source")
        assert(msg(bool, board, "setString:forType:", ns("test.private"), source))
        poll()
        assert(len(history.items) == 1)
        set_text("allowed after resume")
        assert(msg(bool, board, "setString:forType:", ns("test.public"), source))
        poll()
        assert(search_rows("allowed after resume", .All) == 1)

        front := obj(front_app(), "bundleIdentifier")
        assert(len(str(front)) > 0 && msg(int, front, "caseInsensitiveCompare:", ns("test.public")) != 0)
        send(prefs, "setObject:forKey:", front, ns("exclude"))
        set_text("excluded without source")
        assert(obj(board, "stringForType:", source) == nil)
        poll()
        assert(search_rows("excluded without source", .All) == 0)
        set_text("excluded despite allowed source")
        assert(msg(bool, board, "setString:forType:", ns("test.public"), source))
        poll()
        assert(search_rows("excluded despite allowed source", .All) == 0)
        send(prefs, "removeObjectForKey:", ns("exclude"))

        set_text("earlier")
        skip_next()
        poll()
        set_text("excluded first change")
        set_text("excluded last change")
        poll()
        set_text("later")
        poll()
        skip_next()
        set_text("excluded while disabling")
        skip_next()
        set_text("after disabling")
        poll()
        assert(search_rows("after disabling", .All) == 1)
        flush()
        assert(search_rows("earlier", .All) == 1 && search_rows("excluded", .All) == 0 && search_rows("later", .All) == 1)
        check_images()
        check_clear_failure()
    }

    set_image :: proc(bytes, kind: Obj) {
        msg(int, board, "clearContents")
        assert(msg(bool, board, "setData:forType:", bytes, kind))
        poll()
    }

    file_data :: proc(file: Obj) -> Obj {
        return obj(cls("NSData"), "dataWithContentsOfFile:", file)
    }

    check_images :: proc() {
        tiff := obj(obj(cls("NSImage"), "imageNamed:", ns("NSApplicationIcon")), "TIFFRepresentation")
        dispatch_suspend(writer)
        set_image(tiff, NSPasteboardTypeTIFF)
        set_text("replacement")
        poll()
        show()
        select_row(1)
        assert(press("\r") && msg(bool, obj(board, "dataForType:", NSPasteboardTypeTIFF), "isEqual:", tiff))
        send(panel, "orderOut:", Obj(nil))
        dispatch_resume(writer)
        flush()
        clip: View
        assert(search_rows("", .Image) == 1 && get_view(0, &clip))
        image_path := obj(directory, "stringByAppendingPathComponent:", ns(clip.value))
        image_name := obj(image_path, "lastPathComponent")
        assert(msg(bool, file_data(image_path), "isEqual:", tiff))

        // Block only the PNG write. History and the earlier TIFF must still be saved.
        rep := auto_release(obj(obj(cls("NSBitmapImageRep"), "alloc"), "initWithData:", tiff))
        png := obj(rep, "representationUsingType:properties:", int(4), obj(cls("NSDictionary"), "dictionary"))
        dispatch_suspend(writer)
        set_image(png, NSPasteboardTypePNG)
        assert(search_rows("", .Image) == 2 && get_view(0, &clip) && clip.kind == .Image)
        failed_name := ns(clip.value)
        blocked := obj(directory, "stringByAppendingPathComponent:", failed_name)
        fm := obj(cls("NSFileManager"), "defaultManager")
        assert(msg(bool, fm, "createDirectoryAtPath:withIntermediateDirectories:attributes:error:",
                   blocked, bool(false), Obj(nil), Obj(nil)))
        set_text("after failure")
        poll()
        dispatch_resume(writer)
        flush()
        saved := obj(cls("NSString"), "stringWithContentsOfFile:encoding:error:", path, int(4), Obj(nil))
        assert(msg(bool, saved, "containsString:", ns("after failure")))
        assert(!msg(bool, saved, "containsString:", failed_name) && msg(bool, saved, "containsString:", image_name))
        show()
        select_row(1)
        assert(press("\r") && msg(bool, obj(board, "dataForType:", NSPasteboardTypePNG), "isEqual:", png))
        fmt.println("skip boundary, pending image, failed image excluded OK")
        if msg(bool, fm, "fileExistsAtPath:", blocked) {
            assert(msg(bool, fm, "removeItemAtPath:error:", blocked, Obj(nil)))
        }
        set_text("retry")
        poll()
        flush()
        assert(msg(bool, file_data(blocked), "isEqual:", png))
        clear_history()
        assert(m.restore(&history, str(path)) && search_rows("", .Image) == 2)
        assert(search_rows("excluded", .All) == 0)
        for term in ([]string{"allowed after resume", "earlier", "later", "after disabling", "after failure"}) {
            assert(search_rows(term, .All) == 1)
        }
        fmt.println("disk restore, privacy, image retry OK")

        assert(msg(bool, fm, "removeItemAtPath:error:", image_path, Obj(nil)))
        clear_history()
        load_history()
        assert(search_rows("retry", .All) == 1 && search_rows("", .Image) == 2)
        assert(get_view(1, &clip) && clip.value == str(image_name))
        before := board_change()
        put(ns(clip.value), clip.kind, .Once)
        assert(board_change() == before && !busy)
        set_text("after missing image")
        poll()
        flush()
        clear_history()
        load_history()
        assert(search_rows("after missing image", .All) == 1 && search_rows("retry", .All) == 1)
        assert(msg(bool, file_data(blocked), "isEqual:", png))
        assert(search_rows("", .Image) == 2 && get_view(1, &clip) && clip.value == str(image_name))

        button := obj(status, "button")
        send(button, "setTitle:", ns(""))
        set_image(tiff, NSPasteboardTypeTIFF)
        assert(search_rows("", .Image) == 2)
        toggle(0)
        simulate_access = true
        begin_queue()
        first: View
        assert(next_view(&first) == 1 && first.value == str(image_name))
        edit(0, false)
        save()
        flush()
        assert(search_rows("", .Image) == 1 && msg(bool, file_data(image_path), "isEqual:", tiff))
        send_hotkey(3, true)
        flush()
        assert(next_view(&first) == 0 && !msg(bool, fm, "fileExistsAtPath:", image_path))
        simulate_access = false
        fmt.println("queued image survives history deletion until cancellation OK")

        bytes := file_data(path)
        length := msg(int, bytes, "length")
        assert(length > 1)
        truncated := obj(bytes, "subdataWithRange:", Range{0, length-1})
        assert(msg(bool, truncated, "writeToFile:atomically:", path, bool(true)))
        clear_history()
        load_history()
        set_text("memory only")
        poll()
        flush()
        assert(search_rows("memory only", .All) == 1 && str(obj(button, "title")) == "!")
        assert(msg(bool, file_data(path), "isEqual:", truncated))
        assert(msg(bool, file_data(blocked), "isEqual:", png))
        fmt.println("missing image and truncated history recovery OK")
    }
}
