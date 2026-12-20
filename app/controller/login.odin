package main

import c "../cocoa"

@(require)
foreign import service_management "system:ServiceManagement.framework"

Login_Status :: enum int { Not_Registered, Enabled, Requires_Approval, Not_Found }
login_item: c.Obj
when SMOKE { simulated_login: Login_Status }

login_status :: proc() -> Login_Status {
    when SMOKE {
        return simulated_login
    } else {
        service := c.obj(c.cls("SMAppService"), "mainAppService")
        if service == nil { return .Not_Found }
        return c.msg(Login_Status, service, "status")
    }
}

update_login :: proc() {
    state := login_status()
    title := tr("Launch at Login", "ログイン時に起動")
    if state == .Requires_Approval {
        title = tr("Approve Launch at Login…", "ログイン時の起動を許可…")
    }
    c.send(login_item, "setTitle:", c.ns(title))
    c.send(login_item, "setState:", int(state == .Enabled))
}

toggle_login :: proc() {
    state := login_status()
    when SMOKE {
        simulated_login = state == .Enabled ? .Not_Registered : .Enabled
    } else {
        class := c.cls("SMAppService")
        if state == .Requires_Approval {
            c.send(class, "openSystemSettingsLoginItems")
            return
        }
        service := c.obj(class, "mainAppService")
        action: cstring = state == .Enabled ? "unregisterAndReturnError:" : "registerAndReturnError:"
        err: c.Obj
        if !c.msg(bool, service, action, &err) {
            alert := c.obj(c.cls("NSAlert"), "new")
            defer c.release(alert)
            c.send(alert, "setMessageText:", c.ns(tr("Couldn’t change Launch at Login", "ログイン時の起動設定を変更できませんでした")))
            if err != nil { c.send(alert, "setInformativeText:", c.obj(err, "localizedDescription")) }
            c.msg(int, alert, "runModal")
        } else if login_status() == .Requires_Approval {
            c.send(class, "openSystemSettingsLoginItems")
        }
    }
    update_login()
}
