// The arithmetic of lib/src/kernel_web.dart. tool/generate_wasm.sh makes a WebAssembly
// module of it. All places are addresses in the memory of the module, which the
// Dart side divides up.
#include <wasm_simd128.h>

#define SHOWN(type, name) __attribute__((export_name(#name))) type name

enum { BLOCK = 32, ROWS = 8 };

// Weights of eight bits, eight rows side by side: the scales of the eight, then two
// numbers of each row, the next two of each, and so on.
typedef struct {
    float scales[ROWS];
    signed char values[BLOCK][ROWS];
} Block;

static float half(unsigned h) {
    const unsigned sign = (h & 0x8000) << 16, exponent = (h >> 10) & 31, rest = h & 1023;
    union { unsigned u; float f; } out;
    if (exponent == 0) {
        out.f = rest * 5.960464477539063e-8f;
        out.u |= sign;
    } else {
        out.u = sign | (exponent + 112) << 23 | rest << 13;
    }
    return out.f;
}

// Lays out eight rows as they are in a GGUF file: blocks of a scale in 16 bits and 32 numbers.
SHOWN(void, pack)(const unsigned char* rows, int blocks, Block* out) {
    const int width = blocks * (BLOCK + 2);
    for (int b = 0; b < blocks; b++, out++) {
        signed char* to = out->values[0];
        for (int r = 0; r < ROWS; r++) {
            const unsigned char* from = rows + r * width + b * (BLOCK + 2);
            out->scales[r] = half(from[0] | from[1] << 8);
            for (int i = 0; i < BLOCK; i++) to[(i / 2 * ROWS + r) * 2 + i % 2] = (signed char)from[2 + i];
        }
    }
}

// Eight rows with N vectors at once.
#define TILE(N)                                                                                    \
    static void tile##N(const Block* a, int blocks, const short* x, const float* scales, float* y, \
                        int rows) {                                                                \
        for (int b = 0; b < blocks; b++, a++, x += BLOCK) {                                        \
            v128_t part[2 * N];                                                                    \
            for (int n = 0; n < 2 * N; n++) part[n] = zero;                                        \
            for (int i = 0; i < BLOCK; i += 2) {                                                   \
                const v128_t low = wasm_i16x8_load8x8(a->values[i]);                               \
                const v128_t high = wasm_i16x8_load8x8(a->values[i + 1]);                          \
                for (int n = 0; n < N; n++) {                                                      \
                    const v128_t v = wasm_v128_load32_splat(x + n * blocks * BLOCK + i);           \
                    part[2 * n] = wasm_i32x4_add(part[2 * n], wasm_i32x4_dot_i16x8(low, v));       \
                    part[2 * n + 1] = wasm_i32x4_add(part[2 * n + 1], wasm_i32x4_dot_i16x8(high, v)); \
                }                                                                                  \
            }                                                                                      \
            for (int n = 0; n < 2 * N; n++) {                                                      \
                float* to = y + n / 2 * rows + n % 2 * 4;                                          \
                const v128_t by = wasm_f32x4_mul(wasm_v128_load(a->scales + n % 2 * 4),            \
                                                 wasm_v128_load32_splat(scales + n / 2 * blocks + b)); \
                wasm_v128_store(to, wasm_f32x4_add(wasm_v128_load(to),                             \
                                                   wasm_f32x4_mul(wasm_f32x4_convert_i32x4(part[n]), by))); \
            }                                                                                      \
        }                                                                                          \
    }
#define zero wasm_i32x4_const_splat(0)
TILE(1)
TILE(2)
TILE(3)

static float highest(v128_t v) {
    v = wasm_f32x4_pmax(v, wasm_i32x4_shuffle(v, v, 2, 3, 0, 1));
    v = wasm_f32x4_pmax(v, wasm_i32x4_shuffle(v, v, 1, 0, 3, 2));
    return wasm_f32x4_extract_lane(v, 0);
}

// Multiplies n vectors of blocks * 32 numbers and adds the bias. They are rounded to eight bits too, each
// block of 32 with a scale of its own. `room` has space for them: 68 bytes for a block.
SHOWN(void, multiply8)(const Block* a, const float* bias, int rows, int blocks, const float* x, int n, float* y, float* room) {
    float* scales = room;
    short* small = (short*)(room + n * blocks);
    for (int b = 0; b < n * blocks; b++, x += BLOCK) {
        v128_t top = wasm_f32x4_const_splat(0);
        for (int i = 0; i < BLOCK; i += 4) top = wasm_f32x4_pmax(top, wasm_f32x4_abs(wasm_v128_load(x + i)));
        const float most = highest(top);
        scales[b] = most / 127;
        const v128_t by = wasm_f32x4_splat(most > 0 ? 127 / most : 0);
        for (int i = 0; i < BLOCK; i += 8) {
            const v128_t low = wasm_f32x4_nearest(wasm_f32x4_mul(wasm_v128_load(x + i), by));
            const v128_t high = wasm_f32x4_nearest(wasm_f32x4_mul(wasm_v128_load(x + i + 4), by));
            wasm_v128_store(small + b * BLOCK + i, wasm_i16x8_narrow_i32x4(wasm_i32x4_trunc_sat_f32x4(low),
                                                                          wasm_i32x4_trunc_sat_f32x4(high)));
        }
    }
    for (int i = 0; i < n * rows; i += 4) wasm_v128_store(y + i, wasm_v128_load(bias + i % rows));
    for (int r = 0; r < rows; r += ROWS, a += blocks) {
        for (int i = 0, step; i < n; i += step) {
            const int left = n - i;
            step = left == 1 ? 1 : left == 2 || left == 4 ? 2 : 3;
            (step == 3 ? tile3 : step == 2 ? tile2 : tile1)(a, blocks, small + i * blocks * BLOCK,
                                                            scales + i * blocks, y + i * rows + r, rows);
        }
    }
}

// Multiplies n vectors with weights of 32 bits, in tiles of eight rows, column by column.
SHOWN(void, multiply)(const float* a, int rows, int columns, const float* x, int n, float* y) {
    for (int r = 0; r < rows; r += 8, a += 8 * columns) {
        int i = 0;
        for (; i + 3 <= n; i += 3) {
            const float* from = x + i * columns;
            v128_t s[6];
            for (int k = 0; k < 6; k++) s[k] = wasm_f32x4_const_splat(0);
            for (int c = 0; c < columns; c++) {
                const v128_t w0 = wasm_v128_load(a + 8 * c), w1 = wasm_v128_load(a + 8 * c + 4);
                for (int k = 0; k < 3; k++) {
                    const v128_t v = wasm_v128_load32_splat(from + k * columns + c);
                    s[2 * k] = wasm_f32x4_add(s[2 * k], wasm_f32x4_mul(w0, v));
                    s[2 * k + 1] = wasm_f32x4_add(s[2 * k + 1], wasm_f32x4_mul(w1, v));
                }
            }
            for (int k = 0; k < 3; k++) {
                wasm_v128_store(y + (i + k) * rows + r, s[2 * k]);
                wasm_v128_store(y + (i + k) * rows + r + 4, s[2 * k + 1]);
            }
        }
        for (; i < n; i++) {
            v128_t s0 = wasm_f32x4_const_splat(0), s1 = s0;
            for (int c = 0; c < columns; c++) {
                const v128_t v = wasm_v128_load32_splat(x + i * columns + c);
                s0 = wasm_f32x4_add(s0, wasm_f32x4_mul(wasm_v128_load(a + 8 * c), v));
                s1 = wasm_f32x4_add(s1, wasm_f32x4_mul(wasm_v128_load(a + 8 * c + 4), v));
            }
            wasm_v128_store(y + i * rows + r, s0);
            wasm_v128_store(y + i * rows + r + 4, s1);
        }
    }
}

// e to the power of four numbers, none above 0: 2 to the nearest whole power, times the
// rest from its series.
static v128_t power(v128_t x) {
    x = wasm_f32x4_max(x, wasm_f32x4_const_splat(-87));
    const v128_t whole = wasm_f32x4_nearest(wasm_f32x4_mul(x, wasm_f32x4_const_splat(1.44269504f)));
    v128_t r = wasm_f32x4_sub(x, wasm_f32x4_mul(whole, wasm_f32x4_const_splat(0.693359375f)));
    r = wasm_f32x4_add(r, wasm_f32x4_mul(whole, wasm_f32x4_const_splat(2.12194440e-4f)));
    v128_t p = wasm_f32x4_const_splat(1.f / 720);
    const float next[] = {1.f / 120, 1.f / 24, 1.f / 6, .5f, 1, 1};
    for (int i = 0; i < 6; i++) p = wasm_f32x4_add(wasm_f32x4_mul(p, r), wasm_f32x4_splat(next[i]));
    const v128_t two = wasm_i32x4_shl(wasm_i32x4_add(wasm_i32x4_trunc_sat_f32x4(whole), wasm_i32x4_const_splat(127)), 23);
    return wasm_f32x4_mul(p, two);
}

static float sumOf(v128_t v) {
    v = wasm_f32x4_add(v, wasm_i32x4_shuffle(v, v, 2, 3, 0, 1));
    return wasm_f32x4_extract_lane(v, 0) + wasm_f32x4_extract_lane(v, 1);
}

// Applies an activation to `count` numbers, a multiple of four: 0 is ReLU, 1 is SiLU, also
// called swish, and 2 is GELU.
SHOWN(void, activate)(float* x, int count, int kind) {
    const v128_t none = wasm_f32x4_const_splat(0), one = wasm_f32x4_const_splat(1);
    for (int i = 0; i < count; i += 4) {
        const v128_t v = wasm_v128_load(x + i), size = wasm_f32x4_abs(v);
        const v128_t positive = wasm_f32x4_gt(v, none);
        v128_t share;
        if (kind == 0) {
            share = wasm_v128_and(one, positive);
        } else if (kind == 1) {
            const v128_t e = power(wasm_f32x4_neg(size));
            share = wasm_f32x4_div(wasm_v128_bitselect(one, e, positive), wasm_f32x4_add(one, e));
        } else {
            // The part of the normal distribution above |v|: Abramowitz and Stegun, 7.1.26.
            const v128_t z = wasm_f32x4_mul(size, wasm_f32x4_const_splat(0.70710678f));
            const v128_t t = wasm_f32x4_div(one, wasm_f32x4_add(one, wasm_f32x4_mul(z, wasm_f32x4_const_splat(0.3275911f))));
            const float next[] = {-1.453152027f, 1.421413741f, -0.284496736f, 0.254829592f};
            v128_t p = wasm_f32x4_const_splat(1.061405429f);
            for (int k = 0; k < 4; k++) p = wasm_f32x4_add(wasm_f32x4_mul(p, t), wasm_f32x4_splat(next[k]));
            p = wasm_f32x4_mul(wasm_f32x4_mul(p, t), power(wasm_f32x4_neg(wasm_f32x4_mul(z, z))));
            p = wasm_f32x4_mul(p, wasm_f32x4_const_splat(0.5f));
            share = wasm_v128_bitselect(wasm_f32x4_sub(one, p), p, positive);
        }
        wasm_v128_store(x + i, wasm_f32x4_mul(v, share));
    }
}

// Subtracts the highest of `count` numbers, a multiple of four, from all of them, and
// gives the sum of e to their powers.
SHOWN(float, share)(float* x, int count) {
    v128_t top = wasm_f32x4_const_splat(-1e30f), sum = wasm_f32x4_const_splat(0);
    for (int i = 0; i < count; i += 4) top = wasm_f32x4_pmax(top, wasm_v128_load(x + i));
    top = wasm_f32x4_splat(highest(top));
    for (int i = 0; i < count; i += 4) {
        const v128_t v = wasm_f32x4_sub(wasm_v128_load(x + i), top);
        wasm_v128_store(x + i, v);
        // Smaller ones vanish in the sum.
        const v128_t counts = wasm_f32x4_gt(v, wasm_f32x4_const_splat(-20));
        if (wasm_v128_any_true(counts)) sum = wasm_f32x4_add(sum, wasm_v128_and(power(v), counts));
    }
    return sumOf(sum);
}

// Attention among n vectors with `heads` heads. The width of a head is a multiple of
// four. `room` has space for n numbers, and three more.
SHOWN(void, attend)(const float* q, const float* k, const float* v, int n, int heads, int width, float* out, float* room) {
    const int size = heads * width;
    const v128_t root = wasm_f32x4_div(wasm_f32x4_const_splat(1), wasm_f32x4_sqrt(wasm_f32x4_splat(width)));
    const float by = wasm_f32x4_extract_lane(root, 0);
    for (int h = 0; h < heads; h++)
        for (int i = 0; i < n; i++) {
            const float *from = q + i * size + h * width, *keys = k + h * width, *values = v + h * width;
            float* to = out + i * size + h * width;
            float top = -1e30f;
            for (int j = 0; j < n; j++) {
                v128_t s = wasm_f32x4_const_splat(0);
                for (int c = 0; c < width; c += 4)
                    s = wasm_f32x4_add(s, wasm_f32x4_mul(wasm_v128_load(from + c), wasm_v128_load(keys + j * size + c)));
                room[j] = sumOf(s) * by;
                if (room[j] > top) top = room[j];
            }
            for (int j = n; j < n + 3; j++) room[j] = -1e30f;
            v128_t all = wasm_f32x4_const_splat(0);
            for (int j = 0; j < n; j += 4) {
                const v128_t w = power(wasm_f32x4_sub(wasm_v128_load(room + j), wasm_f32x4_splat(top)));
                wasm_v128_store(room + j, w);
                all = wasm_f32x4_add(all, w);
            }
            const float share = 1 / sumOf(all);
            for (int c = 0; c < width; c += 4) wasm_v128_store(to + c, wasm_f32x4_const_splat(0));
            for (int j = 0; j < n; j++) {
                const v128_t w = wasm_f32x4_splat(room[j] * share);
                for (int c = 0; c < width; c += 4)
                    wasm_v128_store(to + c, wasm_f32x4_add(wasm_v128_load(to + c), wasm_f32x4_mul(w, wasm_v128_load(values + j * size + c))));
            }
        }
}
