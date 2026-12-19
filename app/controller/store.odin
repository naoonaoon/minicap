package main

import "base:runtime"
import m "../../model"
import c "../cocoa"
import "../storage"

storage_ok: bool

init_store :: proc(root: c.Obj) {
    storage.directory = c.retain(root)
    storage.path = c.retain(storage.store_path(c.ns("history.json")))
    storage.writer = storage.dispatch_queue_create("local.naon.minicap.writer",nil)
    load_history()
    folder := c.obj(c.cls("NSURL"),"fileURLWithPath:",storage.directory)
    _ = c.msg(bool,folder,"setResourceValue:forKey:error:",c.obj(c.cls("NSNumber"),"numberWithBool:",true),storage.NSURLIsExcludedFromBackupKey,c.Obj(nil))
}

load_history :: proc() {
    fm := c.obj(c.cls("NSFileManager"),"defaultManager")
    attrs := c.dict(storage.NSFilePosixPermissions,c.num(0o700))
    storage_ok = c.msg(bool,fm,"createDirectoryAtPath:withIntermediateDirectories:attributes:error:",
                     storage.directory,true,attrs,c.Obj(nil)) &&
                 (!c.msg(bool,fm,"fileExistsAtPath:",storage.path) || m.restore(&history,string(c.msg(cstring,storage.path,"fileSystemRepresentation"))))
    if !storage_ok { failure() }
}

flush :: proc() {
    storage.dispatch_sync_f(storage.writer,nil,proc "c" (_: c.Obj) {})
}

save :: proc(intent: storage.Save_Intent = .Snapshot) {
    job := storage.prepare(&history, &queue, intent, storage_ok)
    if job == nil { failure(); return }
    c.dispatch_async_f(storage.writer,job,write_history)
}

write_history :: proc "c" (data: c.Obj) {
    context = runtime.default_context()
    // GCD threads do not run Odin's thread-local cleanup for core:os.
    defer runtime.run_thread_local_cleaners()
    pool := c.pool_push()
    defer c.pool_pop(pool)
    job := cast(^storage.Write_Job)data
    defer c.dispatch_async_f(c.main_queue(),job,finish_write)
    defer c.release(job.keep)
    defer m.free_snapshot(job.entries)
    storage.write(job)
}

finish_write :: proc "c" (data: c.Obj) {
    context = runtime.default_context()
    job := cast(^storage.Write_Job)data
    button := c.obj(status,"button")
    warning :: "Some history may remain on disk. Try Clear history again."
    if job.failed {
        failure()
        if job.intent == .Clear {
            c.send(button,"setToolTip:",c.ns(warning))
        }
    } else if job.intent == .Clear {
        if open_key != nil { c.send(button,"setTitle:",c.ns("")) }
        if c.msg(bool,c.obj(button,"toolTip"),"isEqual:",c.ns(warning)) { c.send(button,"setToolTip:",c.Obj(nil)) }
        if !storage_ok {
            storage_ok = true
            if len(history.items) > 0 { save() }
        }
    }
    storage.finish(job)
}
