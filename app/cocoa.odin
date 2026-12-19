package main

// macOS arm64 passes variadic arguments on the stack. Each message needs
// a fixed signature, including the exact result type for structure returns.
Obj :: rawptr
Point :: struct { x, y: f64 }
Size :: struct { w, h: f64 }
Rect :: struct { x, y, w, h: f64 }
Range :: struct { location, length: int }
Callback :: #type proc "c" (rawptr)

foreign import objc "system:objc"
foreign objc {
    objc_msgSend :: proc "c" (self, op: Obj, #c_vararg args: ..any) ---
    @(link_name="objc_getClass") cls :: proc "c" (name: cstring) -> Obj ---
    @(link_name="sel_registerName") sel :: proc "c" (name: cstring) -> Obj ---
    objc_allocateClassPair :: proc "c" (base: Obj, name: cstring, extra: uint) -> Obj ---
    objc_registerClassPair :: proc "c" (class: Obj) ---
    class_addMethod :: proc "c" (class, selector, imp: Obj, types: cstring) -> bool ---
    @(link_name="objc_autoreleasePoolPush") pool_push :: proc "c" () -> Obj ---
    @(link_name="objc_autoreleasePoolPop") pool_pop :: proc "c" (pool: Obj) ---
    @(link_name="objc_retain") retain :: proc "c" (value: Obj) -> Obj ---
    @(link_name="objc_release") release :: proc "c" (value: Obj) ---
    @(link_name="objc_autorelease") auto_release :: proc "c" (value: Obj) -> Obj ---
}

method :: proc(class: Obj, name: cstring, callback: $Fn, encoding: cstring) {
    if !class_addMethod(class, sel(name), rawptr(callback), encoding) {
        panic("Could not register AppKit callback")
    }
}

msg :: proc{msg0, msg1, msg2, msg3, msg4, msg5}
msg0 :: #force_inline proc($T: typeid, receiver: Obj, name: cstring) -> T {
    call := cast(proc "c" (Obj, Obj) -> T)objc_msgSend
    return call(receiver, sel(name))
}
msg1 :: #force_inline proc($T: typeid, receiver: Obj, name: cstring, a: $A) -> T {
    call := cast(proc "c" (Obj, Obj, A) -> T)objc_msgSend
    return call(receiver, sel(name), a)
}
msg2 :: #force_inline proc($T: typeid, receiver: Obj, name: cstring, a: $A, b: $B) -> T {
    call := cast(proc "c" (Obj, Obj, A, B) -> T)objc_msgSend
    return call(receiver, sel(name), a, b)
}
msg3 :: #force_inline proc($T: typeid, receiver: Obj, name: cstring, a: $A, b: $B, c: $C) -> T {
    call := cast(proc "c" (Obj, Obj, A, B, C) -> T)objc_msgSend
    return call(receiver, sel(name), a, b, c)
}
msg4 :: #force_inline proc($T: typeid, receiver: Obj, name: cstring, a: $A, b: $B, c: $C, d: $D) -> T {
    call := cast(proc "c" (Obj, Obj, A, B, C, D) -> T)objc_msgSend
    return call(receiver, sel(name), a, b, c, d)
}
msg5 :: #force_inline proc($T: typeid, receiver: Obj, name: cstring, a: $A, b: $B, c: $C, d: $D, e: $E) -> T {
    call := cast(proc "c" (Obj, Obj, A, B, C, D, E) -> T)objc_msgSend
    return call(receiver, sel(name), a, b, c, d, e)
}

obj :: proc{obj0, obj1, obj2, obj3, obj4, obj5}
obj0 :: #force_inline proc(receiver: Obj, name: cstring) -> Obj {
    return msg(Obj, receiver, name)
}
obj1 :: #force_inline proc(receiver: Obj, name: cstring, a: $A) -> Obj {
    return msg(Obj, receiver, name, a)
}
obj2 :: #force_inline proc(receiver: Obj, name: cstring, a: $A, b: $B) -> Obj {
    return msg(Obj, receiver, name, a, b)
}
obj3 :: #force_inline proc(receiver: Obj, name: cstring, a: $A, b: $B, c: $C) -> Obj {
    return msg(Obj, receiver, name, a, b, c)
}
obj4 :: #force_inline proc(receiver: Obj, name: cstring, a: $A, b: $B, c: $C, d: $D) -> Obj {
    return msg(Obj, receiver, name, a, b, c, d)
}
obj5 :: #force_inline proc(receiver: Obj, name: cstring, a: $A, b: $B, c: $C, d: $D, e: $E) -> Obj {
    return msg(Obj, receiver, name, a, b, c, d, e)
}

send :: proc{send0, send1, send2, send3}
send0 :: #force_inline proc(receiver: Obj, name: cstring) {
    call := cast(proc "c" (Obj, Obj))objc_msgSend
    call(receiver, sel(name))
}
send1 :: #force_inline proc(receiver: Obj, name: cstring, a: $A) {
    call := cast(proc "c" (Obj, Obj, A))objc_msgSend
    call(receiver, sel(name), a)
}
send2 :: #force_inline proc(receiver: Obj, name: cstring, a: $A, b: $B) {
    call := cast(proc "c" (Obj, Obj, A, B))objc_msgSend
    call(receiver, sel(name), a, b)
}
send3 :: #force_inline proc(receiver: Obj, name: cstring, a: $A, b: $B, c: $C) {
    call := cast(proc "c" (Obj, Obj, A, B, C))objc_msgSend
    call(receiver, sel(name), a, b, c)
}

ns :: proc(value: string) -> Obj {
    s := obj(obj(cls("NSString"), "alloc"), "initWithBytes:length:encoding:", raw_data(value), len(value), int(4))
    if s == nil { return obj(cls("NSString"), "string") }
    return auto_release(s)
}

str :: proc(value: Obj) -> string {
    if value == nil { return "" }
    bytes := msg([^]byte, value, "UTF8String")
    if bytes == nil { return "" }
    return string(bytes[:msg(int, value, "lengthOfBytesUsingEncoding:", int(4))])
}

array :: proc(items: ..Obj) -> Obj {
    return obj(cls("NSArray"), "arrayWithObjects:count:", raw_data(items), len(items))
}

dict :: proc(key, value: Obj) -> Obj {
    return obj(cls("NSDictionary"), "dictionaryWithObject:forKey:", value, key)
}

num :: proc(n: int) -> Obj {
    return obj(cls("NSNumber"), "numberWithInteger:", n)
}

foreign import system "system:System"
foreign system {
    _dispatch_main_q: u8
    dispatch_async_f :: proc "c" (queue, data: Obj, fn: Callback) ---
    dispatch_after_f :: proc "c" (when_: u64, queue, data: Obj, fn: Callback) ---
    dispatch_time :: proc "c" (base: u64, delta: i64) -> u64 ---
}

main_queue :: proc() -> Obj { return &_dispatch_main_q }

after :: proc(ms: int, callback: Callback, data: rawptr = nil) {
    dispatch_after_f(dispatch_time(0, i64(ms)*1_000_000), main_queue(), data, callback)
}
