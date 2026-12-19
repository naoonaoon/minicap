package cocoa

ns :: proc(value: string) -> Obj {
    s := obj(obj(cls("NSString"), "alloc"), "initWithBytes:length:encoding:", raw_data(value), len(value), int(4))
    if s == nil { return obj(cls("NSString"), "string") }
    return auto_release(s)
}

str :: proc(value: Obj) -> string {
    if value == nil { return "" }
    bytes := msg([^]byte, value, "UTF8String")
    if bytes == nil { return "" }
    return string(bytes[:msg(int, value, "lengthOfBytesUsingEncoding:", int(4))])
}

array :: proc(items: ..Obj) -> Obj {
    return obj(cls("NSArray"), "arrayWithObjects:count:", raw_data(items), len(items))
}

dict :: proc(key, value: Obj) -> Obj {
    return obj(cls("NSDictionary"), "dictionaryWithObject:forKey:", value, key)
}

num :: proc(n: int) -> Obj {
    return obj(cls("NSNumber"), "numberWithInteger:", n)
}
