MASK32 = (1 << 32) - 1

def signed(value: int, bits: int) -> int:
    value &= (1 << bits) - 1
    sign = 1 << (bits - 1)
    return value - (1 << bits) if value & sign else value

def mac(a: int, b: int, acc: int) -> int:
    # Match 32-bit two's-complement wraparound in RTL.
    raw = (signed(a, 8) * signed(b, 8) + signed(acc, 32)) & MASK32
    return signed(raw, 32)
