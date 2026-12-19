package panel

CONTROL_MASK :: 1 << 18
COMMAND_MASK :: 1 << 20
SHIFT_MASK :: 1 << 17
OPTION_MASK :: 1 << 19

Panel_Key :: enum u16 {
    S = 1, D = 2, K = 40, J = 38, M = 46, P = 35,
    Comma = 43, Slash = 44, Return = 36, Escape = 53, Left = 123, Right = 124, Up = 126, Down = 125,
}
