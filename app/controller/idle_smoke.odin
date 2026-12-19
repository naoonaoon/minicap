package main

import "base:runtime"
import "core:fmt"
import "core:c/libc"
import m "../../model"
import c "../cocoa"

when SMOKE {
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
        icon := c.obj(c.obj(status, "button"), "image")
        assert(icon != nil && c.msg(bool, icon, "isTemplate"))
        assert(c.msg(c.Size, icon, "size") == c.Size{18, 18})
        assert(c.msg(int, c.obj(icon, "representations"), "count") >= 2)
        c.after(200, idle_test)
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
        c.after(6000, finish_idle)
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
}
