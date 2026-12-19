package cocoa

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
