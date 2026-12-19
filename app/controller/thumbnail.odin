package main

import "base:runtime"
import c "../cocoa"
import keys "../delivery"
import "../storage"

Thumbnail_Job :: struct {
    name, view, data, cg: c.Obj,
}

thumbnail :: proc(name, view: c.Obj) {
    job := new(Thumbnail_Job)
    job^ = {name=c.retain(name),view=c.retain(view),data=c.retain(storage.pending_data(name))}
    c.dispatch_async_f(storage.writer,job,decode_thumbnail)
}

decode_thumbnail :: proc "c" (data: c.Obj) {
    context = runtime.default_context()
    pool := c.pool_push()
    defer c.pool_pop(pool)
    job := cast(^Thumbnail_Job)data
    defer c.dispatch_async_f(c.main_queue(),job,finish_thumbnail)
    src: c.Obj
    if job.data != nil {
        src = storage.CGImageSourceCreateWithData(job.data,nil)
        c.release(job.data)
    } else {
        url := c.obj(c.cls("NSURL"),"fileURLWithPath:",storage.store_path(job.name))
        src = storage.CGImageSourceCreateWithURL(url,nil)
    }
    if src == nil { return }
    options := c.obj(c.cls("NSMutableDictionary"),"dictionary")
    c.send(options,"setObject:forKey:",c.obj(c.cls("NSNumber"),"numberWithBool:",true),storage.kCGImageSourceCreateThumbnailFromImageAlways)
    c.send(options,"setObject:forKey:",c.num(92),storage.kCGImageSourceThumbnailMaxPixelSize)
    job.cg = storage.CGImageSourceCreateThumbnailAtIndex(src,0,options)
    keys.CFRelease(src)
}

finish_thumbnail :: proc "c" (data: c.Obj) {
    context = runtime.default_context()
    job := cast(^Thumbnail_Job)data
    if job.cg != nil {
        image := c.obj(c.obj(c.cls("NSImage"),"alloc"),"initWithCGImage:size:",job.cg,c.Size{})
        storage.CGImageRelease(job.cg)
        if image != nil {
            c.send(thumbs,"setObject:forKey:",image,job.name)
            c.send(job.view,"setImage:",image)
            c.release(image)
        }
    }
    c.release(job.view)
    c.release(job.name)
    free(job)
}
