package storage

import "core:sync"
import m "../../model"
import c "../cocoa"

Save_Intent :: enum { Snapshot, Clear }

Write_Job :: struct {
    intent: Save_Intent,
    entries: []m.Stored,
    keep: c.Obj,
    images: []^Pending_Image,
    failed: bool,
}

prepare :: proc(history: ^m.History, queue: ^m.Queue, intent: Save_Intent, storage_ok: bool) -> ^Write_Job {
    keep := c.obj(c.cls("NSMutableSet"),"set")
    for e in history.items {
        if e.kind == .Image { c.send(keep,"addObject:",c.ns(e.value)) }
    }
    for clip in queue.clips {
        if clip.kind == .Image { c.send(keep,"addObject:",c.ns(clip.value)) }
    }
    #reverse for image,i in pending {
        if !c.msg(bool,keep,"containsObject:",image.name) {
            drop_image(image)
            unordered_remove(&pending,i)
        }
    }
    if !storage_ok && intent != .Clear { return nil }

    job := new(Write_Job)
    job.intent = intent
    job.entries = m.snapshot(history)
    job.keep = c.retain(keep)
    job.images = make([]^Pending_Image,len(pending))
    for image,i in pending {
        image.refs += 1
        job.images[i] = image
    }
    return job
}

finish :: proc(job: ^Write_Job) {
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
