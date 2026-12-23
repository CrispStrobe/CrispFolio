import 'dart:convert';
import 'dart:typed_data';

import 'symbols.dart';

// Numbers of 64 bits are kept as two halves, because browsers have none.

/// A number of 64 bits.
class Hash64 {
  const Hash64(this.high, this.low);

  /// The halves, each from 0 to 2^32 - 1.
  final int high, low;

  @override
  bool operator ==(Object other) => other is Hash64 && other.low == low && other.high == high;

  @override
  int get hashCode => low;

  @override
  String toString() =>
      '0x${high.toRadixString(16).padLeft(8, '0')}${low.toRadixString(16).padLeft(8, '0')}';
}

const _all = 0xFFFFFFFF;

/// The upper half of the last product.
int _high = 0;

/// Multiplies two numbers of 64 bits. No step goes beyond 2^53. The result is
/// the lower half, the upper one is in [_high].
int _times(int ah, int al, int bh, int bl) {
  final p = al * (bl & 0xFFFF), q = al * (bl >>> 16);
  final low = p + (q & 0xFFFF) * 0x10000;
  final carry = low ~/ 0x100000000 + q ~/ 0x10000;
  _high = (carry + _lowTimes(al, bh) + _lowTimes(ah, bl)) & _all;
  return low & _all;
}

int _lowTimes(int a, int b) => ((a & 0xFFFF) * b + (((a >>> 16) * b) & 0xFFFF) * 0x10000) & _all;

int _word(Uint8List bytes, int at) =>
    bytes[at] + (bytes[at + 1] << 8) + (bytes[at + 2] << 16) + bytes[at + 3] * 0x1000000;

/// MurmurHash64A by Austin Appleby (public domain), with which spaCy numbers
/// its strings.
Hash64 murmur64(Uint8List bytes, [int from = 0, int? end, int seed = 1]) {
  const mh = 0xC6A4A793, ml = 0x5BD1E995;
  final length = (end ?? bytes.length) - from;
  var l = _times(0, length, mh, ml) ^ seed, h = _high;
  var at = from;
  for (final last = from + (length & ~7); at < last; at += 8) {
    var kl = _times(_word(bytes, at + 4), _word(bytes, at), mh, ml), kh = _high;
    kl = _times(kh, kl ^ (kh >>> 15), mh, ml);
    kh = _high;
    l = _times(h ^ kh, l ^ kl, mh, ml);
    h = _high;
  }
  final rest = length & 7;
  if (rest > 0) {
    var tl = 0, th = 0;
    for (var i = rest - 1; i >= 4; i--) {
      th = (th << 8) | bytes[at + i];
    }
    for (var i = rest > 4 ? 3 : rest - 1; i >= 0; i--) {
      tl = tl * 256 + bytes[at + i];
    }
    l = _times(h ^ th, l ^ tl, mh, ml);
    h = _high;
  }
  l = _times(h, l ^ (h >>> 15), mh, ml);
  h = _high;
  return Hash64(h, l ^ (h >>> 15));
}

/// The number that spaCy gives to [text]: its place in the list of symbols, or
/// a hash.
Hash64 idOf(String text) {
  if (text.isEmpty) return const Hash64(0, 0);
  final symbol = symbols[text];
  return symbol != null ? Hash64(0, symbol) : murmur64(utf8.encode(text));
}

/// The four rows of an embedding with [rows] rows that belong to [id], written
/// to [out] at [at]. thinc's form of MurmurHash3_x86_128 for one number.
void embeddingRows(Hash64 id, int seed, int rows, List<int> out, int at) {
  var l = _times(id.high, id.low, 0x87C37B91, 0x114253D5), h = _high;
  // Turns by 31 bits.
  final turned = ((h << 31) | (l >>> 1)) & _all;
  l = _times(turned, ((l << 31) | (h >>> 1)) & _all, 0x4CF5AD43, 0x2745937F);
  h = _high;
  final other = seed ^ 8;
  l = (l ^ other) + other;
  if (l > _all) h = (h + 1) & _all;
  l &= _all;
  var l2 = other + l, h2 = h;
  if (l2 > _all) h2 = (h2 + 1) & _all;
  l2 &= _all;
  l = _mixed(h, l);
  h = _high;
  l2 = _mixed(h2, l2);
  h2 = _high;
  l += l2;
  h = (h + h2 + (l > _all ? 1 : 0)) & _all;
  l &= _all;
  l2 += l;
  h2 = (h2 + h + (l2 > _all ? 1 : 0)) & _all;
  l2 &= _all;
  out[at] = l % rows;
  out[at + 1] = h % rows;
  out[at + 2] = l2 % rows;
  out[at + 3] = h2 % rows;
}

/// The last step of MurmurHash3 for 64 bits.
int _mixed(int h, int l) {
  l = _times(h, l ^ (h >>> 1), 0xFF51AFD7, 0xED558CCD);
  l = _times(_high, l ^ (_high >>> 1), 0xC4CEB9FE, 0x1A85EC53);
  return l ^ (_high >>> 1);
}

/// MurmurHash3_x64_128 by Austin Appleby (public domain), with which floret
/// finds the rows of pieces of words: four numbers of 32 bits.
List<int> murmur128(Uint8List bytes, int seed) {
  const c1h = 0x87C37B91, c1l = 0x114253D5, c2h = 0x4CF5AD43, c2l = 0x2745937F;
  var h1h = 0, h1l = seed, h2h = 0, h2l = seed;
  final length = bytes.length, whole = length & ~15;
  var kh = 0, kl = 0;

  void first() {
    kl = _times(kh, kl, c1h, c1l);
    final h = _high;
    kl = _times(((h << 31) | (kl >>> 1)) & _all, ((kl << 31) | (h >>> 1)) & _all, c2h, c2l);
    h1l ^= kl;
    h1h ^= _high;
  }

  void second() {
    kl = _times(kh, kl, c2h, c2l);
    final h = _high;
    // Turns by 33 bits.
    kl = _times(((kl << 1) | (h >>> 31)) & _all, ((h << 1) | (kl >>> 31)) & _all, c1h, c1l);
    h2l ^= kl;
    h2h ^= _high;
  }

  for (var at = 0; at < whole; at += 16) {
    kl = _word(bytes, at);
    kh = _word(bytes, at + 4);
    first();
    // Turns by 27 bits, adds the other half, times 5 plus a constant.
    var h = ((h1h << 27) | (h1l >>> 5)) & _all, l = ((h1l << 27) | (h1h >>> 5)) & _all;
    l += h2l;
    h = (h + h2h + (l > _all ? 1 : 0)) & _all;
    l = (l & _all) * 5 + 0x52DCE729;
    h1h = (h * 5 + l ~/ 0x100000000) & _all;
    h1l = l & _all;
    kl = _word(bytes, at + 8);
    kh = _word(bytes, at + 12);
    second();
    // Turns by 31 bits.
    h = ((h2h << 31) | (h2l >>> 1)) & _all;
    l = ((h2l << 31) | (h2h >>> 1)) & _all;
    l += h1l;
    h = (h + h1h + (l > _all ? 1 : 0)) & _all;
    l = (l & _all) * 5 + 0x38495AB5;
    h2h = (h * 5 + l ~/ 0x100000000) & _all;
    h2l = l & _all;
  }
  final rest = length - whole;
  if (rest > 0) {
    final tail = Uint8List(16)..setRange(0, rest, bytes, whole);
    if (rest > 8) {
      kl = _word(tail, 8);
      kh = _word(tail, 12);
      second();
    }
    kl = _word(tail, 0);
    kh = _word(tail, 4);
    first();
  }
  h1l ^= length;
  h2l ^= length;
  h1l += h2l;
  h1h = (h1h + h2h + (h1l > _all ? 1 : 0)) & _all;
  h1l &= _all;
  h2l += h1l;
  h2h = (h2h + h1h + (h2l > _all ? 1 : 0)) & _all;
  h2l &= _all;
  h1l = _mixed(h1h, h1l);
  h1h = _high;
  h2l = _mixed(h2h, h2l);
  h2h = _high;
  h1l += h2l;
  h1h = (h1h + h2h + (h1l > _all ? 1 : 0)) & _all;
  h1l &= _all;
  h2l += h1l;
  h2h = (h2h + h1h + (h2l > _all ? 1 : 0)) & _all;
  h2l &= _all;
  return [h1l, h1h, h2l, h2h];
}
