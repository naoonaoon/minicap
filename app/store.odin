package main

import "base:runtime"
import "core:sync"
import m "../model"

@(ignore_duplicates)
foreign import store_lib {
    "system:System",
    "system:Foundation.framework",
    "system:ImageIO.framework",
    "system:CoreGraphics.framework",
}
foreign store_lib {
    NSURLIsExcludedFromBackupKey: Obj
    NSFilePosixPermissions: Obj
    kCGImageSourceCreateThumbnailFromImageAlways: Obj
    kCGImageSourceThumbnailMaxPixelSize: Obj
    CGImageSourceCreateWithData :: proc(data, options: Obj) -> Obj ---
    CGImageSourceCreateWithURL :: proc(url, options: Obj) -> Obj ---
    CGImageSourceCreateThumbnailAtIndex :: proc(src: Obj, index: int, options: Obj) -> Obj ---
    CGImageRelease :: proc(image: Obj) ---
    dispatch_queue_create :: proc(label: cstring, attr: Obj) -> Obj ---
    dispatch_sync_f :: proc(queue, data: Obj, callback: proc "c" (Obj)) ---
}

directory, path, writer: Obj
storage_ok: bool

init_store :: proc(root: Obj) {
    directory = retain(root)
    path = retain(store_path(ns("history.json")))
    writer = dispatch_queue_create("local.naon.minicap.writer",nil)
    load_history()
    folder := obj(cls("NSURL"),"fileURLWithPath:",directory)
    _ = msg(bool,folder,"setResourceValue:forKey:error:",obj(cls("NSNumber"),"numberWithBool:",true),NSURLIsExcludedFromBackupKey,Obj(nil))
}

load_history :: proc() {
    fm := obj(cls("NSFileManager"),"defaultManager")
    attrs := dict(NSFilePosixPermissions,num(0o700))
    storage_ok = msg(bool,fm,"createDirectoryAtPath:withIntermediateDirectories:attributes:error:",
                     directory,true,attrs,Obj(nil)) &&
                 (!msg(bool,fm,"fileExistsAtPath:",path) || m.restore(&history,string(msg(cstring,path,"fileSystemRepresentation"))))
    if !storage_ok { failure() }
}

flush :: proc() {
    dispatch_sync_f(writer,nil,proc "c" (_: Obj) {})
}

store_path :: proc(name: Obj) -> Obj {
    return obj(directory,"stringByAppendingPathComponent:",name)
}

// The main thread owns the pending list and reference counts. Each queued
// snapshot holds a reference until its completion runs on the main thread.
// Only the writer marks an image readable on disk, after the atomic rename.
Pending_Image :: struct {
    name, data: Obj,
    refs: int,
    written: bool,
}

pending: [dynamic]^Pending_Image

drop_image :: proc(image: ^Pending_Image) {
    image.refs -= 1
    // Later snapshots skip written images. Only failed writes still need bytes for retry.
    if image.data != nil && (image.refs == 0 || sync.atomic_load(&image.written)) {
        release(image.data)
        image.data = nil
    }
    if image.refs == 0 {
        release(image.name)
        free(image)
    }
}

stage_image :: proc(name, data: Obj) {
    for image,i in pending {
        if msg(bool,image.name,"isEqual:",name) {
            drop_image(image)
            unordered_remove(&pending,i)
            break
        }
    }
    image := new(Pending_Image)
    image^ = {name=retain(name),data=obj(data,"copy"),refs=1}
    append(&pending,image)
}

pending_data :: proc(name: Obj) -> Obj {
    for image in pending {
        if msg(bool,image.name,"isEqual:",name) && !sync.atomic_load(&image.written) {
            return image.data
        }
    }
    return nil
}

Save_Intent :: enum { Snapshot, Clear }

Write_Job :: struct {
    intent: Save_Intent,
    entries: []m.Stored,
    keep: Obj,
    images: []^Pending_Image,
    failed: bool,
}

save :: proc(intent: Save_Intent = .Snapshot) {
    keep := obj(cls("NSMutableSet"),"set")
    for e in history.items {
        if e.kind == .Image { send(keep,"addObject:",ns(e.value)) }
    }
    for clip in queue.clips {
        if clip.kind == .Image { send(keep,"addObject:",ns(clip.value)) }
    }
    #reverse for image,i in pending {
        if !msg(bool,keep,"containsObject:",image.name) {
            drop_image(image)
            unordered_remove(&pending,i)
        }
    }
    if !storage_ok && intent != .Clear { failure(); return }

    job := new(Write_Job)
    job.intent = intent
    job.entries = m.snapshot(&history)
    job.keep = retain(keep)
    job.images = make([]^Pending_Image,len(pending))
    for image,i in pending {
        image.refs += 1
        job.images[i] = image
    }
    dispatch_async_f(writer,job,write_history)
}

write_history :: proc "c" (data: Obj) {
    context = runtime.default_context()
    // GCD threads do not run Odin's thread-local cleanup for core:os.
    defer runtime.run_thread_local_cleaners()
    pool := pool_push()
    defer pool_pop(pool)
    job := cast(^Write_Job)data
    defer dispatch_async_f(main_queue(),job,finish_write)
    defer release(job.keep)
    defer m.free_snapshot(job.entries)

    entries := job.entries
    for image in job.images {
        if sync.atomic_load(&image.written) { continue }
        if msg(bool,image.data,"writeToFile:atomically:",store_path(image.name),true) {
            sync.atomic_store(&image.written,true)
            continue
        }
        // Omit only from this snapshot. Keep failed bytes for paste and retry.
        job.failed = true
        for e,i in entries {
            if e.kind == i32(m.Kind.Image) && e.value == str(image.name) {
                copy(entries[i:],entries[i+1:])
                entries[len(entries)-1] = e
                entries = entries[:len(entries)-1]
                break
            }
        }
    }
    if !m.save(entries,string(msg(cstring,path,"fileSystemRepresentation"))) { job.failed = true; return }
    fm := obj(cls("NSFileManager"),"defaultManager")
    files := obj(fm,"contentsOfDirectoryAtPath:error:",directory,Obj(nil))
    if files == nil { job.failed = true; return }
    for i in 0..<msg(int,files,"count") {
        file := obj(files,"objectAtIndex:",i)
        if m.valid_image(str(file)) && !msg(bool,job.keep,"containsObject:",file) {
            if !msg(bool,fm,"removeItemAtPath:error:",store_path(file),Obj(nil)) { job.failed = true }
        }
    }
}

finish_write :: proc "c" (data: Obj) {
    context = runtime.default_context()
    job := cast(^Write_Job)data
    button := obj(status,"button")
    warning :: "Some history may remain on disk. Try Clear history again."
    if job.failed {
        failure()
        if job.intent == .Clear {
            send(button,"setToolTip:",ns(warning))
        }
    } else if job.intent == .Clear {
        if open_key != nil { send(button,"setTitle:",ns("")) }
        if msg(bool,obj(button,"toolTip"),"isEqual:",ns(warning)) { send(button,"setToolTip:",Obj(nil)) }
        if !storage_ok {
            storage_ok = true
            if len(history.items) > 0 { save() }
        }
    }
    for image in job.images { drop_image(image) }
    delete(job.images)
    free(job)
    #reverse for image,i in pending {
        if sync.atomic_load(&image.written) {
            drop_image(image)
            unordered_remove(&pending,i)
        }
    }
}

Thumbnail_Job :: struct {
    name, view, data, cg: Obj,
}

thumbnail :: proc(name, view: Obj) {
    job := new(Thumbnail_Job)
    job^ = {name=retain(name),view=retain(view),data=retain(pending_data(name))}
    dispatch_async_f(writer,job,decode_thumbnail)
}

decode_thumbnail :: proc "c" (data: Obj) {
    context = runtime.default_context()
    pool := pool_push()
    defer pool_pop(pool)
    job := cast(^Thumbnail_Job)data
    defer dispatch_async_f(main_queue(),job,finish_thumbnail)
    src: Obj
    if job.data != nil {
        src = CGImageSourceCreateWithData(job.data,nil)
        release(job.data)
    } else {
        url := obj(cls("NSURL"),"fileURLWithPath:",store_path(job.name))
        src = CGImageSourceCreateWithURL(url,nil)
    }
    if src == nil { return }
    options := obj(cls("NSMutableDictionary"),"dictionary")
    send(options,"setObject:forKey:",obj(cls("NSNumber"),"numberWithBool:",true),kCGImageSourceCreateThumbnailFromImageAlways)
    send(options,"setObject:forKey:",num(92),kCGImageSourceThumbnailMaxPixelSize)
    job.cg = CGImageSourceCreateThumbnailAtIndex(src,0,options)
    CFRelease(src)
}

finish_thumbnail :: proc "c" (data: Obj) {
    context = runtime.default_context()
    job := cast(^Thumbnail_Job)data
    if job.cg != nil {
        image := obj(obj(cls("NSImage"),"alloc"),"initWithCGImage:size:",job.cg,Size{})
        CGImageRelease(job.cg)
        if image != nil {
            send(thumbs,"setObject:forKey:",image,job.name)
            send(job.view,"setImage:",image)
            release(image)
        }
    }
    release(job.view)
    release(job.name)
    free(job)
}
