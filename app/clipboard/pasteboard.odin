package clipboard

import "core:crypto/sha2"
import "core:encoding/hex"
import c "../cocoa"

@(ignore_duplicates)
foreign import pasteboard_lib "system:AppKit.framework"
foreign pasteboard_lib {
    NSPasteboardTypeString: c.Obj
    NSPasteboardTypeURL: c.Obj
    NSPasteboardTypePNG: c.Obj
    NSPasteboardTypeTIFF: c.Obj
}

data_bytes :: proc(data: c.Obj) -> []byte {
    return c.msg([^]byte,data,"bytes")[:c.msg(int,data,"length")]
}

image_name :: proc(data: []byte, png: bool) -> c.Obj {
    hash: sha2.Context_256
    digest: [32]byte
    sha2.init_256(&hash)
    sha2.update(&hash,data)
    sha2.final(&hash,digest[:])
    encoded := hex.encode(digest[:])
    defer delete(encoded)
    return c.obj(c.ns(string(encoded)),"stringByAppendingString:",c.ns(png ? ".png" : ".tif"))
}
