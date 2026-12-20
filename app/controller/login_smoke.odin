package main

import c "../cocoa"

when SMOKE {
    check_login_menu :: proc() {
        for expected in ([]int{1,0}) {
            c.send(menu, "performActionForItemAtIndex:", int(4))
            assert(c.msg(int, login_item, "state") == expected)
        }

        simulated_login = .Requires_Approval
        update_login()
        assert(c.str(c.obj(login_item, "title")) == "Approve Launch at Login…")
        assert(c.msg(int, login_item, "state") == 0)

        simulated_login = .Not_Registered
        update_login()
        assert(c.str(c.obj(login_item, "title")) == "Launch at Login")
    }
}
