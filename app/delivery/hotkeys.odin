package delivery

import c "../cocoa"

Hotkey :: struct { signature, id: u32 }
Event_Type :: struct { class, kind: u32 }
Event_Handler :: #type proc "c" (handler, event, data: c.Obj) -> i32

foreign import services {
    "system:Carbon.framework",
    "system:ApplicationServices.framework",
}
foreign services {
    GetApplicationEventTarget :: proc() -> c.Obj ---
    RegisterEventHotKey :: proc(code, flags: u32, key: Hotkey, target: c.Obj, options: u32, out: ^c.Obj) -> i32 ---
    UnregisterEventHotKey :: proc(key: c.Obj) -> i32 ---
    InstallEventHandler :: proc(target: c.Obj, handler: Event_Handler, count: u32, types: [^]Event_Type, data, out: c.Obj) -> i32 ---
    GetEventParameter :: proc(event: c.Obj, name, kind: u32, actual: c.Obj, size: uint, used, data: c.Obj) -> i32 ---
    GetEventKind :: proc(event: c.Obj) -> u32 ---
    AXIsProcessTrusted :: proc() -> bool ---
    kAXTrustedCheckOptionPrompt: c.Obj
    AXIsProcessTrustedWithOptions :: proc(options: c.Obj) -> bool ---
    CGPreflightPostEventAccess :: proc() -> bool ---
    CGEventCreateKeyboardEvent :: proc(source: c.Obj, key: u16, down: bool) -> c.Obj ---
    CGEventSetFlags :: proc(event: c.Obj, flags: u64) ---
    CGEventGetFlags :: proc(event: c.Obj) -> u64 ---
    CGEventGetIntegerValueField :: proc(event: c.Obj, field: u32) -> i64 ---
    CGEventGetType :: proc(event: c.Obj) -> u32 ---
    CGEventPostToPid :: proc(pid: i32, event: c.Obj) ---
    CFRelease :: proc(value: c.Obj) ---
}

HOTKEY_SIGNATURE :: 0x6d696e69 // 'mini'
KEYBOARD :: 0x6b657962 // 'keyb'
KEY_V :: 0x09
CMD_KEY :: 1 << 8
SHIFT_KEY :: 1 << 9

register_key :: proc(code, flags, id: u32, exclusive: bool, out: ^c.Obj) -> bool {
    return RegisterEventHotKey(code, flags, {HOTKEY_SIGNATURE,id}, GetApplicationEventTarget(), u32(exclusive), out) == 0
}
