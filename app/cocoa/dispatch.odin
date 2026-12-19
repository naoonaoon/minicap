package cocoa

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
