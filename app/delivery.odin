package main

import "base:runtime"
import m "../model"

Delivery_Mode :: enum { Copy_Only, Once, Queued }
Hotkey :: struct { signature, id: u32 }
Event_Type :: struct { class, kind: u32 }
Event_Handler :: #type proc "c" (handler, event, data: Obj) -> i32

foreign import services {
    "system:Carbon.framework",
    "system:ApplicationServices.framework",
}
foreign services {
    GetApplicationEventTarget :: proc() -> Obj ---
    RegisterEventHotKey :: proc(code, flags: u32, key: Hotkey, target: Obj, options: u32, out: ^Obj) -> i32 ---
    UnregisterEventHotKey :: proc(key: Obj) -> i32 ---
    InstallEventHandler :: proc(target: Obj, handler: Event_Handler, count: u32, types: [^]Event_Type, data, out: Obj) -> i32 ---
    GetEventParameter :: proc(event: Obj, name, kind: u32, actual: Obj, size: uint, used, data: Obj) -> i32 ---
    GetEventKind :: proc(event: Obj) -> u32 ---
    AXIsProcessTrusted :: proc() -> bool ---
    kAXTrustedCheckOptionPrompt: Obj
    AXIsProcessTrustedWithOptions :: proc(options: Obj) -> bool ---
    CGPreflightPostEventAccess :: proc() -> bool ---
    CGEventCreateKeyboardEvent :: proc(source: Obj, key: u16, down: bool) -> Obj ---
    CGEventSetFlags :: proc(event: Obj, flags: u64) ---
    CGEventGetFlags :: proc(event: Obj) -> u64 ---
    CGEventGetIntegerValueField :: proc(event: Obj, field: u32) -> i64 ---
    CGEventGetType :: proc(event: Obj) -> u32 ---
    CGEventPostToPid :: proc(pid: i32, event: Obj) ---
    CFRelease :: proc(value: Obj) ---
}

HOTKEY_SIGNATURE :: 0x6d696e69 // 'mini'
KEYBOARD :: 0x6b657962 // 'keyb'
KEY_V :: 0x09
CMD_KEY :: 1 << 8
SHIFT_KEY :: 1 << 9

open_key, next_key, cancel_key: Obj
held, prompted, busy: bool
generation: uint
when SMOKE {
    simulate_access: bool
    sent_keys: int
}

register_key :: proc(code, flags, id: u32, exclusive: bool, out: ^Obj) -> bool {
    return RegisterEventHotKey(code, flags, {HOTKEY_SIGNATURE,id}, GetApplicationEventTarget(), u32(exclusive), out) == 0
}

register_open :: proc() {
    if open_key != nil { UnregisterEventHotKey(open_key) }
    open_key = nil
    if !register_key(binding != 0 ? 0x0b : KEY_V, CMD_KEY|SHIFT_KEY, 1, false, &open_key) { failure() }
}

install_hotkeys :: proc() {
    events := [?]Event_Type{{KEYBOARD,5},{KEYBOARD,6}}
    if InstallEventHandler(GetApplicationEventTarget(), hotkey, len(events), &events[0], nil, nil) != 0 {
        failure()
        return
    }
    register_open()
}

hotkey :: proc "c" (handler, event, data: Obj) -> i32 {
    context = runtime.default_context()
    key: Hotkey
    // Carbon direct object ('----'), EventHotKeyID ('hkid').
    if GetEventParameter(event, 0x2d2d2d2d, 0x686b6964, nil, size_of(key), nil, &key) != 0 ||
       key.signature != HOTKEY_SIGNATURE { return -9874 }
    down := GetEventKind(event) == 5
    switch key.id {
    case 1: if down { show() }
    case 2:
        // Repeated presses produce only one paste, on the matching release.
        if down {
            held = !busy
        } else if held {
            held = false
            first: View
            if !busy && next_view(&first) > 0 { put(ns(first.value), first.kind, .Queued) }
        }
    case 3: if down { cancel_queue() }
    }
    return 0
}

can_paste :: proc() -> bool {
    when SMOKE { return simulate_access }
    else { return AXIsProcessTrusted() && CGPreflightPostEventAccess() }
}

request_access :: proc() {
    when !SMOKE {
        if prompted { return }
        prompted = true
        AXIsProcessTrustedWithOptions(dict(kAXTrustedCheckOptionPrompt, obj(cls("NSNumber"), "numberWithBool:", true)))
    }
}

paste_denied :: proc(queued: bool) {
    if queued { cancel_queue() }
    send(obj(status, "button"), "setToolTip:", ns("Copied. Allow MiniCap to control your Mac in Privacy & Security to paste directly."))
    request_access()
}

begin_queue :: proc() {
    cancel_queue()
    if !can_paste() {
        show_message("Allow MiniCap to control your Mac in System Settings > Privacy & Security.")
        request_access()
        return
    }
    if !register_key(KEY_V, CMD_KEY, 2, true, &next_key) || !register_key(0x35, 0, 3, true, &cancel_key) {
        cancel_queue()
        show_message("Cannot start the queue. Cmd+V or Esc is already in use.")
        return
    }
    m.start(&queue, &history)
    clear(&history.selected)
    send(panel, "orderOut:", Obj(nil))
    show_next()
}

cancel_queue :: proc() {
    if next_key != nil { UnregisterEventHotKey(next_key) }
    if cancel_key != nil { UnregisterEventHotKey(cancel_key) }
    next_key, cancel_key = nil, nil
    held = false
    generation += 1
    if m.cancel(&queue) { save() }
    send(hud, "orderOut:", Obj(nil))
    send(hint, "setStringValue:", ns(""))
}

paste :: proc "c" (self, cmd: Obj) {
    context = runtime.default_context()
    put_selection(.Once)
}

put_selection :: proc(mode: Delivery_Mode) {
    item: View
    if get_view(msg(int, table, "selectedRow"), &item) { put(ns(item.value), item.kind, mode) }
}

// Only one delayed Cmd+V can be in flight. All accesses run on the main queue.
delivery: m.Pending_Paste

put :: proc(text: Obj, kind: m.Kind, mode: Delivery_Mode) {
    if busy { NSBeep(); return }
    poll()
    if !write_clip(text, kind) { NSBeep(); return }
    send(panel, "orderOut:", Obj(nil))
    if mode == .Copy_Only { return }
    if !can_paste() {
        paste_denied(mode == .Queued)
        return
    }
    delivery = {msg(i32, front_app(), "processIdentifier"), change, generation, mode == .Queued}
    busy = true
    after(60, deliver)
}

deliver :: proc "c" (_: rawptr) {
    context = runtime.default_context()
    busy = false
    pid := msg(i32, front_app(), "processIdentifier")
    if !m.can_deliver(delivery, pid, msg(int, board, "changeCount"), generation) {
        if delivery.queued && delivery.generation == generation && !can_paste() { cancel_queue() }
        return
    }
    if !can_paste() {
        paste_denied(delivery.queued)
        return
    }
    for down in ([]bool{true, false}) {
        key := CGEventCreateKeyboardEvent(nil, KEY_V, down)
        if key == nil { return }
        defer CFRelease(key)
        CGEventSetFlags(key, COMMAND_MASK)
        when SMOKE {
            assert(CGEventGetIntegerValueField(key, 9) == KEY_V)
            assert(CGEventGetFlags(key) & COMMAND_MASK != 0)
            assert(CGEventGetType(key) == (down ? 10 : 11))
            sent_keys += 1
        } else {
            CGEventPostToPid(delivery.pid, key)
        }
    }
    if delivery.queued {
        if m.advance(&queue) { save() }
        show_next()
    }
}
