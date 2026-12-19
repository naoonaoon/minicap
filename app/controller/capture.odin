package main

import m "../../model"
import c "../cocoa"
import "../storage"
import "../clipboard"

Capture_Result :: enum { Ignored, Skipped, Recorded }

board: c.Obj
change: int
paused, skip: bool

set_paused :: proc(value: bool) {
    change = c.msg(int,board,"changeCount")
    paused = value
}

capture :: proc() -> Capture_Result {
    current := c.msg(int,board,"changeCount")
    if current == change { return .Ignored }
    change = current
    if skip { skip = false; return .Skipped }
    if paused { return .Ignored }
    if clipboard.marked_private(board) { return .Ignored }
    front := c.obj(front_app(),"bundleIdentifier")
    if front == nil { front = c.ns("") }
    source := c.obj(board,"stringForType:",c.ns("org.nspasteboard.source"))
    if c.msg(int,source,"length") == 0 { source = front }
    if clipboard.excluded(prefs,front,source) { return .Ignored }

    value, image, kind := clipboard.read(board)
    if value == nil { return .Ignored }
    if c.msg(int,board,"changeCount") != current { return .Ignored }
    m.record(&history,c.str(value),c.str(source),kind)
    if kind == .Image { storage.stage_image(value,image) }
    save()
    return .Recorded
}
