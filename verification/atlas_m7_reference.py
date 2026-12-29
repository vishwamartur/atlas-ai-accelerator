import math
import struct


def f32(value):
    return struct.unpack(">f", struct.pack(">f", value))[0]


def bits_f32(value):
    return struct.unpack(">I", struct.pack(">f", value))[0]


def bits_bf16(value):
    # Round FP32 to BF16, round-to-nearest-even.
    bits = bits_f32(value)
    upper = bits >> 16
    lower = bits & 0xFFFF
    if lower > 0x8000 or (lower == 0x8000 and (upper & 1)):
        upper = (upper + 1) & 0xFFFF
    return upper


def bf16_value(bits):
    return struct.unpack(">f", struct.pack(">I", bits << 16))[0]


def reference(a_bits, b_bits, acc_bits):
    a = bf16_value(a_bits)
    b = bf16_value(b_bits)
    acc = struct.unpack(">f", struct.pack(">I", acc_bits))[0]
    return bits_f32(f32(f32(a * b) + acc))


def is_supported_bf16(bits):
    exp = (bits >> 7) & 0xFF
    frac = bits & 0x7F
    return exp not in (0, 255) or (exp == 0 and frac == 0)


def is_supported_fp32(bits):
    exp = (bits >> 23) & 0xFF
    frac = bits & 0x7FFFFF
    return exp not in (0, 255) or (exp == 0 and frac == 0)
