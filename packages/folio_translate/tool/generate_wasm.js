// Writes the WebAssembly module of lib/src/kernel_web.dart, and prints it in
// Base64 to be pasted there. Needs the npm package `wabt`:
//
//     node tool/generate_wasm.js
//
// multiply(tiles, rows, columns, x, n, y) multiplies n vectors at x with a
// matrix in tiles of eight rows, column by column, and writes to y. All places
// are addresses in the memory of the module.
const names = ['a', 'b', 'c'];

const places = [
  '(local.get $p)',
  '(i32.add (local.get $p) (local.get $width))',
  '(i32.add (local.get $p) (i32.shl (local.get $width) (i32.const 1)))',
];

// Code for `count` vectors at once.
const inner = (count) => {
  const each = (f) => names.slice(0, count).map(f).join('\n');
  const clear = each((v) => `
    (local.set $${v}0 (v128.const f32x4 0 0 0 0))
    (local.set $${v}1 (v128.const f32x4 0 0 0 0))`);
  const add = each((v, i) => `
    (local.set $s (v128.load32_splat ${places[i]}))
    (local.set $${v}0 (f32x4.add (local.get $${v}0) (f32x4.mul (local.get $w0) (local.get $s))))
    (local.set $${v}1 (f32x4.add (local.get $${v}1) (f32x4.mul (local.get $w1) (local.get $s))))`);
  const store = each((v) => `
    (v128.store (local.get $to) (local.get $${v}0))
    (v128.store offset=16 (local.get $to) (local.get $${v}1))
    (local.set $to (i32.add (local.get $to) (local.get $height)))
    (local.set $from (i32.add (local.get $from) (local.get $width)))`);
  return `
    ${clear}
    (local.set $w (local.get $tile))
    (local.set $p (local.get $from))
    (loop $column
      (local.set $w0 (v128.load (local.get $w)))
      (local.set $w1 (v128.load offset=16 (local.get $w)))
      ${add}
      (local.set $w (i32.add (local.get $w) (i32.const 32)))
      (local.set $p (i32.add (local.get $p) (i32.const 4)))
      (br_if $column (i32.lt_u (local.get $w) (local.get $next))))
    ${store}
    (local.set $left (i32.sub (local.get $left) (i32.const ${count})))`;
};

const text = `(module
  (memory (export "memory") 1 65536)
  (func (export "multiply")
    (param $tile i32) (param $rows i32) (param $columns i32)
    (param $x i32) (param $n i32) (param $y i32)
    (local $width i32) (local $height i32) (local $end i32) (local $next i32)
    (local $w i32) (local $p i32) (local $from i32) (local $to i32) (local $left i32)
    (local $a0 v128) (local $a1 v128) (local $b0 v128) (local $b1 v128)
    (local $c0 v128) (local $c1 v128)
    (local $w0 v128) (local $w1 v128) (local $s v128)
    (local.set $width (i32.shl (local.get $columns) (i32.const 2)))
    (local.set $height (i32.shl (local.get $rows) (i32.const 2)))
    (local.set $end (i32.add (local.get $tile) (i32.mul (local.get $rows) (local.get $width))))
    (loop $tiles
      (local.set $next (i32.add (local.get $tile) (i32.shl (local.get $width) (i32.const 3))))
      (local.set $from (local.get $x))
      (local.set $to (local.get $y))
      (local.set $left (local.get $n))
      (block $few
        (loop $threes
          (br_if $few (i32.lt_u (local.get $left) (i32.const 3)))
          ${inner(3)}
          (br $threes)))
      (block $none
        (loop $ones
          (br_if $none (i32.eqz (local.get $left)))
          ${inner(1)}
          (br $ones)))
      (local.set $y (i32.add (local.get $y) (i32.const 32)))
      (local.set $tile (local.get $next))
      (br_if $tiles (i32.lt_u (local.get $tile) (local.get $end))))))`;

require('wabt')().then((wabt) => {
  const module = wabt.parseWat('kernel.wat', text, { simd: true });
  module.validate();
  const code = Buffer.from(module.toBinary({}).buffer).toString('base64');
  console.log(code.match(/.{1,88}/g).join('\n'));
});
