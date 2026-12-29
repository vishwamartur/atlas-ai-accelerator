MASK32 = (1 << 32) - 1

def signed(value: int, bits: int) -> int:
    value &= (1 << bits) - 1
    sign = 1 << (bits - 1)
    return value - (1 << bits) if value & sign else value

def mac(a: int, b: int, acc: int) -> int:
    # Match 32-bit two's-complement wraparound in RTL.
    raw = (signed(a, 8) * signed(b, 8) + signed(acc, 32)) & MASK32
    return signed(raw, 32)


def matmul4x4_int8(a_beats, b_beats):
    """Return row-major 4x4 INT32-wrap matrix from four outer-product beats."""
    if len(a_beats) != 4 or len(b_beats) != 4:
        raise ValueError("M1 requires exactly four K beats")
    mask = 0xFFFFFFFF
    out = [[0 for _ in range(4)] for _ in range(4)]
    for k in range(4):
        if len(a_beats[k]) != 4 or len(b_beats[k]) != 4:
            raise ValueError("each beat must contain four A and four B values")
        for i in range(4):
            for j in range(4):
                out[i][j] = (out[i][j] + a_beats[k][i] * b_beats[k][j]) & mask
    return [[v - (1 << 32) if v & (1 << 31) else v for v in row] for row in out]
