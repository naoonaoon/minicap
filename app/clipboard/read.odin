package clipboard

import m "../../model"
import c "../cocoa"

read :: proc(board: c.Obj) -> (value, image: c.Obj, kind: m.Kind) {
    format := c.obj(board,"availableTypeFromArray:",c.array(NSPasteboardTypePNG,NSPasteboardTypeTIFF))
    if format != nil { image = c.obj(board,"dataForType:",format) }
    if n := c.msg(int,image,"length"); n > 0 && n <= int(max(u32)) {
        value = image_name(data_bytes(image),c.msg(bool,format,"isEqual:",NSPasteboardTypePNG))
        kind = .Image
    } else {
        value = c.obj(board,"stringForType:",NSPasteboardTypeURL)
        if value == nil { value = c.obj(board,"stringForType:",NSPasteboardTypeString) }
        if c.msg(int,value,"length") == 0 { return nil, nil, .Text }
        url := c.obj(c.cls("NSURL"),"URLWithString:encodingInvalidCharacters:",value,false)
        scheme := c.obj(url,"scheme")
        if c.msg(int,scheme,"length") > 0 && (c.msg(int,c.obj(url,"host"),"length") > 0 ||
            c.msg(bool,scheme,"isEqual:",c.ns("mailto")) || c.msg(bool,url,"isFileURL")) { kind = .URL }
    }
    return
}
