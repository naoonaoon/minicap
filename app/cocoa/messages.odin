package cocoa

msg :: proc{msg0, msg1, msg2, msg3, msg4, msg5}
msg0 :: #force_inline proc($T: typeid, receiver: Obj, name: cstring) -> T {
    call := cast(proc "c" (Obj, Obj) -> T)objc_msgSend
    return call(receiver, sel(name))
}
msg1 :: #force_inline proc($T: typeid, receiver: Obj, name: cstring, a: $A) -> T {
    call := cast(proc "c" (Obj, Obj, A) -> T)objc_msgSend
    return call(receiver, sel(name), a)
}
msg2 :: #force_inline proc($T: typeid, receiver: Obj, name: cstring, a: $A, b: $B) -> T {
    call := cast(proc "c" (Obj, Obj, A, B) -> T)objc_msgSend
    return call(receiver, sel(name), a, b)
}
msg3 :: #force_inline proc($T: typeid, receiver: Obj, name: cstring, a: $A, b: $B, c: $C) -> T {
    call := cast(proc "c" (Obj, Obj, A, B, C) -> T)objc_msgSend
    return call(receiver, sel(name), a, b, c)
}
msg4 :: #force_inline proc($T: typeid, receiver: Obj, name: cstring, a: $A, b: $B, c: $C, d: $D) -> T {
    call := cast(proc "c" (Obj, Obj, A, B, C, D) -> T)objc_msgSend
    return call(receiver, sel(name), a, b, c, d)
}
msg5 :: #force_inline proc($T: typeid, receiver: Obj, name: cstring, a: $A, b: $B, c: $C, d: $D, e: $E) -> T {
    call := cast(proc "c" (Obj, Obj, A, B, C, D, E) -> T)objc_msgSend
    return call(receiver, sel(name), a, b, c, d, e)
}

obj :: proc{obj0, obj1, obj2, obj3, obj4, obj5}
obj0 :: #force_inline proc(receiver: Obj, name: cstring) -> Obj {
    return msg(Obj, receiver, name)
}
obj1 :: #force_inline proc(receiver: Obj, name: cstring, a: $A) -> Obj {
    return msg(Obj, receiver, name, a)
}
obj2 :: #force_inline proc(receiver: Obj, name: cstring, a: $A, b: $B) -> Obj {
    return msg(Obj, receiver, name, a, b)
}
obj3 :: #force_inline proc(receiver: Obj, name: cstring, a: $A, b: $B, c: $C) -> Obj {
    return msg(Obj, receiver, name, a, b, c)
}
obj4 :: #force_inline proc(receiver: Obj, name: cstring, a: $A, b: $B, c: $C, d: $D) -> Obj {
    return msg(Obj, receiver, name, a, b, c, d)
}
obj5 :: #force_inline proc(receiver: Obj, name: cstring, a: $A, b: $B, c: $C, d: $D, e: $E) -> Obj {
    return msg(Obj, receiver, name, a, b, c, d, e)
}

send :: proc{send0, send1, send2, send3, send4}
send0 :: #force_inline proc(receiver: Obj, name: cstring) {
    call := cast(proc "c" (Obj, Obj))objc_msgSend
    call(receiver, sel(name))
}
send1 :: #force_inline proc(receiver: Obj, name: cstring, a: $A) {
    call := cast(proc "c" (Obj, Obj, A))objc_msgSend
    call(receiver, sel(name), a)
}
send2 :: #force_inline proc(receiver: Obj, name: cstring, a: $A, b: $B) {
    call := cast(proc "c" (Obj, Obj, A, B))objc_msgSend
    call(receiver, sel(name), a, b)
}
send3 :: #force_inline proc(receiver: Obj, name: cstring, a: $A, b: $B, c: $C) {
    call := cast(proc "c" (Obj, Obj, A, B, C))objc_msgSend
    call(receiver, sel(name), a, b, c)
}
send4 :: #force_inline proc(receiver: Obj, name: cstring, a: $A, b: $B, c: $C, d: $D) {
    call := cast(proc "c" (Obj, Obj, A, B, C, D))objc_msgSend
    call(receiver, sel(name), a, b, c, d)
}
