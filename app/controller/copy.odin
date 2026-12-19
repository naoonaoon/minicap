package main

import m "../../model"
import c "../cocoa"
import "../storage"
import "../clipboard"

write_clip :: proc(text: c.Obj, kind: m.Kind) -> bool {
    image: c.Obj
    if kind == .Image {
        image = storage.pending_data(text)
        if image == nil {
            image = c.obj(c.cls("NSData"),"dataWithContentsOfFile:options:error:",storage.store_path(text),int(1),c.Obj(nil))
        }
        if image == nil { return false }
    }
    _ = c.msg(int,board,"clearContents")
    ok: bool
    if image != nil {
        format := c.msg(bool,text,"hasSuffix:",c.ns(".png")) ? clipboard.NSPasteboardTypePNG : clipboard.NSPasteboardTypeTIFF
        ok = c.msg(bool,board,"setData:forType:",image,format)
    } else {
        ok = c.msg(bool,board,"setString:forType:",text,clipboard.NSPasteboardTypeString)
        if kind == .URL { _ = c.msg(bool,board,"setString:forType:",text,clipboard.NSPasteboardTypeURL) }
    }
    change = c.msg(int,board,"changeCount")
    return ok
}
