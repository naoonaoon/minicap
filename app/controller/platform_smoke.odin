package main

import c "../cocoa"

when SMOKE {
    foreign import smoke_lib "system:System"
    foreign smoke_lib {
        CreateEvent :: proc(allocator: c.Obj, class, kind: u32, time: f64, attributes: u32, event: ^c.Obj) -> i32 ---
        GetCurrentEventTime :: proc() -> f64 ---
        SetEventParameter :: proc(event: c.Obj, name, kind: u32, size: uint, data: rawptr) -> i32 ---
        SendEventToEventTarget :: proc(event, target: c.Obj) -> i32 ---
        ReleaseEvent :: proc(event: c.Obj) ---
        dispatch_suspend :: proc(queue: c.Obj) ---
        dispatch_resume :: proc(queue: c.Obj) ---
        mach_task_self_: u32
        task_info :: proc(task: u32, flavor: i32, info: rawptr, count: ^u32) -> i32 ---
        CFAbsoluteTimeGetCurrent :: proc() -> f64 ---
    }

    @(ignore_duplicates)
    foreign import weak_refs "system:objc"
    foreign weak_refs {
        objc_initWeak :: proc(slot: ^c.Obj, value: c.Obj) -> c.Obj ---
        objc_loadWeakRetained :: proc(slot: ^c.Obj) -> c.Obj ---
        objc_destroyWeak :: proc(slot: ^c.Obj) ---
    }
}
