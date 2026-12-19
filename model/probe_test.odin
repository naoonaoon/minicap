package model

import "core:testing"

@(test)
probe_result :: proc(t: ^testing.T) {
    testing.expect(t, probe())
}
