package storage

import c "../cocoa"

@(ignore_duplicates)
foreign import store_lib {
    "system:System",
    "system:Foundation.framework",
    "system:ImageIO.framework",
    "system:CoreGraphics.framework",
}
foreign store_lib {
    NSURLIsExcludedFromBackupKey: c.Obj
    NSFilePosixPermissions: c.Obj
    kCGImageSourceCreateThumbnailFromImageAlways: c.Obj
    kCGImageSourceThumbnailMaxPixelSize: c.Obj
    CGImageSourceCreateWithData :: proc(data, options: c.Obj) -> c.Obj ---
    CGImageSourceCreateWithURL :: proc(url, options: c.Obj) -> c.Obj ---
    CGImageSourceCreateThumbnailAtIndex :: proc(src: c.Obj, index: int, options: c.Obj) -> c.Obj ---
    CGImageRelease :: proc(image: c.Obj) ---
    dispatch_queue_create :: proc(label: cstring, attr: c.Obj) -> c.Obj ---
    dispatch_sync_f :: proc(queue, data: c.Obj, callback: proc "c" (c.Obj)) ---
}

directory, path, writer: c.Obj

store_path :: proc(name: c.Obj) -> c.Obj {
    return c.obj(directory,"stringByAppendingPathComponent:",name)
}
