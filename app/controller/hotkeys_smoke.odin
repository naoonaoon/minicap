package main

import c "../cocoa"
import keys "../delivery"

when SMOKE {
    key_available :: proc(code, flags: u32) -> bool {
        probe: c.Obj
        ok := keys.register_key(code, flags, 9, false, &probe)
        if probe != nil { keys.UnregisterEventHotKey(probe) }
        return ok
    }

    check_keys :: proc(available: bool) {
        assert(key_available(0x09, 1 << 8) == available)
        assert(key_available(0x35, 0) == available)
    }

    send_hotkey :: proc(id: u32, pressed: bool) {
        event: c.Obj
        key := [2]u32{0x6d696e69, id} // 'mini'
        assert(CreateEvent(nil, 0x6b657962, pressed ? 5 : 6, GetCurrentEventTime(), 0, &event) == 0)
        defer ReleaseEvent(event)
        assert(SetEventParameter(event, 0x2d2d2d2d, 0x686b6964, size_of(key), &key) == 0)
        assert(SendEventToEventTarget(event, keys.GetApplicationEventTarget()) == 0)
    }
}
