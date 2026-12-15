// Copyright 2026 Carlos Mendonça
//
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import 'dart:math' as math;
import 'dart:typed_data';

/// Two-level sparse `Float32List` + `Float64List` Fenwick tree (Binary Indexed
/// Tree) supporting **10,000,000+ variable-height rows** (`blenderui-vlist`
/// parity).
///
/// Memory & complexity characteristics:
/// - **Base memory for 10,000,000 rows**: ~78 KB (`9,767` `Float64` block nodes
///   + `9,766` nullable block pointers). `Float32List(1024)` leaf override pages
///   are allocated lazily *only* for blocks containing measured overrides.
/// - **`heightOf(i)`**: `O(1)`
/// - **`setHeight(i, h)`**: `O(log N)` (`<= 24` additions at `N = 10,000,000`)
/// - **`offsetOf(i)`**: `O(log N)` prefix sum
/// - **`locateOffset(y)`**: `O(log N)` binary lifting on the Fenwick tree
class BuiFenwickHeightIndex {
  BuiFenwickHeightIndex({required int itemCount, double defaultHeight = 28.0})
    : _itemCount = math.max(0, itemCount),
      _defaultHeight = math.max(1.0, defaultHeight) {
    _initBlocks(_itemCount);
  }

  static const int _blockShift = 10; // 1024 items per leaf block
  static const int _blockSize = 1 << _blockShift;
  static const int _blockMask = _blockSize - 1;

  int _itemCount;
  double _defaultHeight;
  int _numBlocks = 0;

  /// 1-based Fenwick tree over block height deltas (`actualSum - defaultSum`).
  late Float64List _blockBit;

  /// Lazy per-block `Float32List(1024)` item heights (null until overridden).
  late List<Float32List?> _overrideBlocks;

  /// Lazy per-block 1-based Fenwick tree `Float64List(1025)` over intra-block deltas.
  late List<Float64List?> _intraBits;

  int get itemCount => _itemCount;
  double get defaultHeight => _defaultHeight;

  /// Number of allocated sparse override blocks (useful for memory diagnostics).
  int get allocatedOverrideBlockCount {
    var count = 0;
    for (final b in _overrideBlocks) {
      if (b != null) count++;
    }
    return count;
  }

  /// Total pixel height across all `[0 .. itemCount - 1]` items in `O(log N)`.
  double get totalHeight => offsetOf(_itemCount);

  void _initBlocks(int count) {
    _numBlocks = (count + _blockMask) >> _blockShift;
    _blockBit = Float64List(_numBlocks + 1);
    _overrideBlocks = List<Float32List?>.filled(
      _numBlocks,
      null,
      growable: true,
    );
    _intraBits = List<Float64List?>.filled(_numBlocks, null, growable: true);
  }

  /// Resets all overrides and optionally updates [itemCount] / [defaultHeight].
  void reset({int? itemCount, double? defaultHeight}) {
    if (itemCount != null) {
      _itemCount = math.max(0, itemCount);
    }
    if (defaultHeight != null) {
      _defaultHeight = math.max(1.0, defaultHeight);
    }
    _initBlocks(_itemCount);
  }

  /// Resizes [itemCount] while preserving existing measured heights in
  /// `0 .. min(oldCount, nextCount) - 1`.
  void setItemCount(int nextCount) {
    final clamped = math.max(0, nextCount);
    if (clamped == _itemCount) return;

    final oldCount = _itemCount;
    final oldBlocks = _numBlocks;
    final nextBlocks = (clamped + _blockMask) >> _blockShift;

    // If shrinking within or across blocks, zero out any stale override slots
    // past `clamped` so future growth sees clean `_defaultHeight` slots.
    if (clamped < oldCount && nextBlocks > 0) {
      final tailBlock = clamped >> _blockShift;
      final tailSlot = clamped & _blockMask;
      if (tailSlot > 0 && tailBlock < oldBlocks) {
        final overrides = _overrideBlocks[tailBlock];
        final intra = _intraBits[tailBlock];
        if (overrides != null && intra != null) {
          for (var s = tailSlot; s < _blockSize; s++) {
            final prev = overrides[s];
            if (prev != _defaultHeight) {
              overrides[s] = _defaultHeight;
              _addBit(intra, s + 1, _defaultHeight - prev);
            }
          }
        }
      }
    }

    _itemCount = clamped;
    if (nextBlocks == oldBlocks) {
      // Same block count: only adjust `_blockBit` if we cleared tail slots.
      if (clamped < oldCount) {
        _rebuildBlockBit();
      }
      return;
    }

    if (nextBlocks > oldBlocks) {
      final extra = nextBlocks - oldBlocks;
      for (var i = 0; i < extra; i++) {
        _overrideBlocks.add(null);
        _intraBits.add(null);
      }
    } else {
      _overrideBlocks.length = nextBlocks;
      _intraBits.length = nextBlocks;
    }
    _numBlocks = nextBlocks;
    _rebuildBlockBit();
  }

  void _rebuildBlockBit() {
    _blockBit = Float64List(_numBlocks + 1);
    for (var b = 0; b < _numBlocks; b++) {
      final intra = _intraBits[b];
      if (intra == null) continue;
      final validSlots = math.min(_blockSize, _itemCount - (b << _blockShift));
      if (validSlots <= 0) continue;
      final blockDelta = _queryBit(intra, validSlots);
      if (blockDelta != 0.0) {
        _blockBit[b + 1] += blockDelta;
      }
    }
    // Linear O(numBlocks) Fenwick tree construction!
    for (var i = 1; i <= _numBlocks; i++) {
      final parent = i + (i & -i);
      if (parent <= _numBlocks) {
        _blockBit[parent] += _blockBit[i];
      }
    }
  }

  /// Returns the current height of [index] in `O(1)`.
  double heightOf(int index) {
    if (index < 0 || index >= _itemCount) return 0.0;
    final overrides = _overrideBlocks[index >> _blockShift];
    if (overrides == null) return _defaultHeight;
    return overrides[index & _blockMask];
  }

  /// Updates the height of [index] in `O(log N)`. Returns `true` if changed.
  bool setHeight(int index, double height) {
    if (index < 0 || index >= _itemCount || !height.isFinite) return false;
    final clamped = math.max(0.0, height);
    final b = index >> _blockShift;
    final slot = index & _blockMask;

    var overrides = _overrideBlocks[b];
    var intra = _intraBits[b];
    if (overrides == null) {
      if ((clamped - _defaultHeight).abs() < 0.01) {
        return false;
      }
      overrides = Float32List(_blockSize);
      final defF32 = _defaultHeight;
      for (var i = 0; i < _blockSize; i++) {
        overrides[i] = defF32;
      }
      intra = Float64List(_blockSize + 1);
      _overrideBlocks[b] = overrides;
      _intraBits[b] = intra;
    }

    final oldVal = overrides[slot];
    overrides[slot] = clamped;
    final newVal = overrides[slot];
    final delta = newVal - oldVal;
    if (delta.abs() < 1e-5) {
      return false;
    }

    _addBit(intra!, slot + 1, delta);
    _addBit(_blockBit, b + 1, delta);
    return true;
  }

  /// Prefix sum of item heights `[0 .. index - 1]` in `O(log N)`.
  double offsetOf(int index) {
    if (_itemCount <= 0 || index <= 0) return 0.0;
    final clamped = math.min(index, _itemCount);
    final fullBlocks = clamped >> _blockShift;
    final rem = clamped & _blockMask;

    var sum =
        (fullBlocks << _blockShift) * _defaultHeight +
        _queryBit(_blockBit, fullBlocks);

    if (rem > 0 && fullBlocks < _numBlocks) {
      final intra = _intraBits[fullBlocks];
      sum +=
          rem * _defaultHeight + (intra != null ? _queryBit(intra, rem) : 0.0);
    }
    return math.max(0.0, sum);
  }

  /// Binary-lifts the 2-level Fenwick tree in `O(log N)` to resolve a pixel Y
  /// coordinate into `(itemIndex, pixelOffsetWithinItem)`.
  (int index, double offsetWithinItem) locateOffset(double pixelOffset) {
    if (_itemCount <= 0 || pixelOffset <= 0.0 || !pixelOffset.isFinite) {
      return (0, 0.0);
    }
    final total = totalHeight;
    if (pixelOffset >= total) {
      final last = _itemCount - 1;
      final lastTop = offsetOf(last);
      return (last, math.max(0.0, total - lastTop));
    }

    // 1. Binary lift across `_blockBit` (`1 .. _numBlocks`)
    var blockPos = 0;
    var accum = 0.0;
    var step = _highestPowerOfTwo(_numBlocks);
    while (step > 0) {
      final nextPos = blockPos + step;
      if (nextPos < _numBlocks) {
        final itemsBeforeNext = nextPos << _blockShift;
        final itemsBeforeCur = blockPos << _blockShift;
        final spanItems = itemsBeforeNext - itemsBeforeCur;
        final spanHeight = spanItems * _defaultHeight + _blockBit[nextPos];
        if (accum + spanHeight <= pixelOffset) {
          blockPos = nextPos;
          accum += spanHeight;
        }
      }
      step >>= 1;
    }

    // 2. Binary lift (or O(1) division) inside `blockPos`
    final baseIndex = blockPos << _blockShift;
    final countInBlock = math.min(_blockSize, _itemCount - baseIndex);
    final remOffset = math.max(0.0, pixelOffset - accum);

    final intra = _intraBits[blockPos];
    if (intra == null) {
      final slot = (_defaultHeight > 0)
          ? (remOffset / _defaultHeight).floor().clamp(0, countInBlock - 1)
          : 0;
      return (
        baseIndex + slot,
        math.max(0.0, remOffset - slot * _defaultHeight),
      );
    }

    var slot = 0;
    var intraAccum = 0.0;
    var intraStep = _blockSize >> 1; // 512 .. 1
    while (intraStep > 0) {
      final nextSlot = slot + intraStep;
      if (nextSlot < countInBlock) {
        final spanH = intraStep * _defaultHeight + intra[nextSlot];
        if (intraAccum + spanH <= remOffset) {
          slot = nextSlot;
          intraAccum += spanH;
        }
      }
      intraStep >>= 1;
    }

    return (baseIndex + slot, math.max(0.0, remOffset - intraAccum));
  }

  static void _addBit(Float64List bit, int oneBasedIdx, double delta) {
    final len = bit.length;
    var i = oneBasedIdx;
    while (i < len) {
      bit[i] += delta;
      i += i & -i;
    }
  }

  static double _queryBit(Float64List bit, int count) {
    var sum = 0.0;
    var i = count;
    while (i > 0) {
      sum += bit[i];
      i -= i & -i;
    }
    return sum;
  }

  static int _highestPowerOfTwo(int n) {
    if (n <= 0) return 0;
    var p = 1;
    while ((p << 1) <= n) {
      p <<= 1;
    }
    return p;
  }
}
