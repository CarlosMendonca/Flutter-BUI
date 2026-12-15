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

import 'dart:collection';
import 'dart:math' as math;

import 'package:collection/collection.dart';

/// Blender submenu separator glyph (`UI_MENU_ARROW_SEP` = `▸`, U+25B8).
const String kBuiMenuArrowSep = '▸';

/// Heuristic determining which group of words (`"Submenu ▸ Item"`) carries higher
/// match priority (`string_search.cc`).
enum BuiSearchWordsHeuristic { firstGroup, lastGroup, all }

/// 64-entry MRU selection cache (`RecentCacheStorage` in `interface_string_search.cc`)
/// boosting recently picked menu/dropdown items when queries are `<= 1` character.
class BuiRecentSearchCache {
  BuiRecentSearchCache({this.capacity = 64});

  final int capacity;
  int _clock = 0;
  final LinkedHashMap<String, int> _times = LinkedHashMap<String, int>();

  void recordSelection(String label) {
    _times.remove(label);
    _times[label] = ++_clock;
    while (_times.length > capacity) {
      _times.remove(_times.keys.first);
    }
  }

  int recentTimeOf(String label) => _times[label] ?? -1;

  void clear() {
    _times.clear();
    _clock = 0;
  }
}

class _SearchItem<T> {
  _SearchItem.create({
    required this.data,
    required this.wordStrings,
    required this.wordGroupIds,
    required this.mainGroupId,
    required this.mainGroupLength,
    required this.totalLength,
    required this.weight,
    required this.recentTime,
    required this.isDeprecated,
  }) : words = wordStrings
           .map((w) => w.runes.toList(growable: false))
           .toList(growable: false);

  final T data;
  final List<List<int>> words;
  final List<String> wordStrings;
  final List<int> wordGroupIds;
  final int mainGroupId;
  final int mainGroupLength;
  final int totalLength;
  final double weight;
  final int recentTime;
  final bool isDeprecated;
}

class _InitialsMatch {
  _InitialsMatch(this.matchedWordIndices);
  final List<int> matchedWordIndices;

  int countMainGroupMatches<T>(_SearchItem<T> item) {
    var count = 0;
    for (final idx in matchedWordIndices) {
      if (item.wordGroupIds[idx] == item.mainGroupId) {
        count++;
      }
    }
    return count;
  }

  bool betterThan<T>(_InitialsMatch other, _SearchItem<T> item) =>
      countMainGroupMatches(item) > other.countMainGroupMatches(item);
}

/// Exact pure-Dart port of Blender's `BLI_string_search` (`string_search.cc`):
/// - Word prefix matching
/// - Multi-word initials (`"ad cu"` / `"msfv"` -> `"Add Cube"` / `"Mark Sharp from Vertices"`)
/// - Bounded Damerau-Levenshtein typo tolerance (`"cylnder"` -> `"Add Cylinder"`)
/// - Group priority (`"Submenu ▸ Action"` prioritizes `"Action"` with `lastGroup`)
/// - 64-entry MRU boost via [BuiRecentSearchCache].
class BuiStringSearch<T> {
  BuiStringSearch({
    this.heuristic = BuiSearchWordsHeuristic.lastGroup,
    this.recentCache,
  });

  final BuiSearchWordsHeuristic heuristic;
  final BuiRecentSearchCache? recentCache;
  final List<_SearchItem<T>> _items = <_SearchItem<T>>[];

  int get length => _items.length;

  /// Adds a searchable item [text] associated with [data].
  void add(String text, T data, {double weight = 0.0}) {
    final extracted = _extractNormalizedWords(text);
    final words = extracted.$1;
    final groupIds = extracted.$2;

    var mainGroupId = 0;
    if (groupIds.isNotEmpty) {
      switch (heuristic) {
        case BuiSearchWordsHeuristic.firstGroup:
          mainGroupId = 0;
        case BuiSearchWordsHeuristic.lastGroup:
          mainGroupId = groupIds.last;
        case BuiSearchWordsHeuristic.all:
          mainGroupId = 0;
          for (var i = 0; i < groupIds.length; i++) {
            groupIds[i] = 0;
          }
      }
    }

    var mainGroupLen = 0;
    for (var i = 0; i < words.length; i++) {
      if (groupIds[i] == mainGroupId) {
        mainGroupLen += words[i].runes.length;
      }
    }

    final recentTime = recentCache?.recentTimeOf(text) ?? -1;
    final isDeprecated = text.contains('eprecated');

    _items.add(
      _SearchItem<T>.create(
        data: data,
        wordStrings: words,
        wordGroupIds: groupIds,
        mainGroupId: mainGroupId,
        mainGroupLength: mainGroupLen,
        totalLength: text.runes.length,
        weight: weight,
        recentTime: recentTime,
        isDeprecated: isDeprecated,
      ),
    );
  }

  /// Queries all matching items ordered from highest to lowest Blender relevance.
  List<T> query(String rawQuery) {
    final queryWords = _extractNormalizedWords(rawQuery).$1;
    final byScore = <double, List<int>>{};

    for (var i = 0; i < _items.length; i++) {
      final score = _scoreQueryAgainstWords(queryWords, _items[i]);
      if (score != null) {
        (byScore[score] ??= <int>[]).add(i);
      }
    }

    if (byScore.isEmpty) return const <Never>[];

    final sortedScores = byScore.keys.toList()..sort((a, b) => b.compareTo(a));
    final sortedIndices = <int>[];
    final queryRuneLen = rawQuery.runes.length;

    for (var sIdx = 0; sIdx < sortedScores.length; sIdx++) {
      final score = sortedScores[sIdx];
      final indices = byScore[score]!;
      if (sIdx == 0) {
        if (rawQuery.isNotEmpty) {
          mergeSort<int>(
            indices,
            compare: (a, b) {
              final ia = _items[a];
              final ib = _items[b];
              final c1 = ia.mainGroupLength.compareTo(ib.mainGroupLength);
              if (c1 != 0) return c1;
              return ia.totalLength.compareTo(ib.totalLength);
            },
          );
          mergeSort<int>(
            indices,
            compare: (a, b) => _items[b].weight.compareTo(_items[a].weight),
          );
        }
        if (queryRuneLen <= 1) {
          mergeSort<int>(
            indices,
            compare: (a, b) =>
                _items[b].recentTime.compareTo(_items[a].recentTime),
          );
        }
      }
      sortedIndices.addAll(indices);
    }

    return <T>[for (final idx in sortedIndices) _items[idx].data];
  }

  /// Computes optimal string alignment / Damerau-Levenshtein distance over Unicode code points.
  static int damerauLevenshteinDistance(List<int> a, List<int> b) {
    final sizeA = a.length;
    final sizeB = b.length;
    final rowLen = sizeB + 1;

    var v0 = List<int>.filled(rowLen, 0);
    var v1 = List<int>.generate(rowLen, (i) => i);
    var v2 = List<int>.filled(rowLen, 0);

    var prevA = 0;
    for (var i = 0; i < sizeA; i++) {
      v2[0] = i + 1;
      final curA = a[i];
      var prevB = 0;
      for (var j = 0; j < sizeB; j++) {
        final curB = b[j];
        var cost = math.min(
          v1[j + 1] + 1,
          math.min(v2[j] + 1, v1[j] + (curA != curB ? 1 : 0)),
        );
        if (i > 0 && j > 0 && curA == prevB && prevA == curB) {
          cost = math.min(cost, v0[j - 1] + 1);
        }
        v2[j + 1] = cost;
        prevB = curB;
      }
      final tmp = v0;
      v0 = v1;
      v1 = v2;
      v2 = tmp;
      prevA = curA;
    }
    return v1[sizeB];
  }

  static int getFuzzyMatchErrors(String query, String full) {
    if (full.contains(query)) return 0;
    final qRunes = query.runes.toList(growable: false);
    final fRunes = full.runes.toList(growable: false);
    final qSize = qRunes.length;
    final fSize = fRunes.length;

    if (qSize <= 1) return -1;
    final maxErrors = qSize ~/ 8 + 1;
    if (qSize - fSize > maxErrors) return -1;

    final qFirst = qRunes[0];
    final qSecond = qRunes[1];
    final winSize = math.min(qSize + maxErrors, fSize);
    final extraChars = math.max(winSize - qSize, 0);
    final maxAcceptable = maxErrors + extraChars;

    var winStart = 0;
    var winEnd = winSize;

    while (true) {
      final winFirst = fRunes[winStart];
      var distance = 0;
      if (winFirst == qFirst || winFirst == qSecond) {
        distance = damerauLevenshteinDistance(
          qRunes,
          fRunes.sublist(winStart, winEnd),
        );
        if (distance <= maxAcceptable) {
          return distance;
        }
      }
      if (winEnd >= fSize) return -1;
      final step = math.max(1, distance ~/ 2);
      final actualStep = math.min(step, fSize - winEnd);
      winStart += actualStep;
      winEnd += actualStep;
    }
  }

  static (List<String>, List<int>) _extractNormalizedWords(String str) {
    final words = <String>[];
    final groupIds = <int>[];
    var groupId = 0;
    final sb = StringBuffer();

    bool isSep(int rune) =>
        rune == 0x20 || // ' '
        rune == 0x2D || // '-'
        rune == 0x5F || // '_'
        rune == 0x2F || // '/'
        rune == 0x25B8; // '▸'

    int toAsciiLower(int rune) =>
        (rune >= 0x41 && rune <= 0x5A) ? (rune + 32) : rune;

    for (final rune in str.runes) {
      if (isSep(rune)) {
        if (sb.isNotEmpty) {
          words.add(sb.toString());
          groupIds.add(groupId);
          sb.clear();
        }
        if (rune == 0x25B8) {
          groupId++;
        }
      } else {
        sb.writeCharCode(toAsciiLower(rune));
      }
    }
    if (sb.isNotEmpty) {
      words.add(sb.toString());
      groupIds.add(groupId);
    }
    return (words, groupIds);
  }

  static _InitialsMatch? _matchWordInitials<T>(
    List<int> qRunes,
    _SearchItem<T> item,
    List<int> wordMatchMap, [
    int start = 0,
  ]) {
    final words = item.words;
    if (start >= words.length) return null;

    final matched = <int>[];
    var qIdx = 0;
    var wIdx = start;
    var cIdx = 0;
    var firstFoundWord = -1;

    while (qIdx < qRunes.length) {
      final qChar = qRunes[qIdx++];
      while (true) {
        if (wIdx >= words.length) {
          if (firstFoundWord >= 0) {
            return _matchWordInitials(
              qRunes,
              item,
              wordMatchMap,
              firstFoundWord + 1,
            );
          }
          return null;
        }
        if (wordMatchMap[wIdx] != -1) {
          wIdx++;
          continue;
        }
        final word = words[wIdx];
        if (cIdx < word.length) {
          final wChar = word[cIdx++];
          if (qChar == wChar) {
            matched.add(wIdx);
            if (firstFoundWord == -1) {
              firstFoundWord = wIdx;
            }
            break;
          }
        }
        wIdx++;
        cIdx = 0;
      }
    }

    final current = _InitialsMatch(matched);
    final sub = _matchWordInitials(
      qRunes,
      item,
      wordMatchMap,
      firstFoundWord + 1,
    );
    if (sub != null && sub.betterThan(current, item)) {
      return sub;
    }
    return current;
  }

  static int _bestPrefixWordIndex<T>(
    String qWord,
    _SearchItem<T> item,
    List<int> wordMatchMap,
    List<String> remainingQueryWords,
  ) {
    var useShortest = false;
    for (final other in remainingQueryWords) {
      if (other.startsWith(qWord)) {
        useShortest = true;
        break;
      }
    }

    var bestSize = 0x7FFFFFFF;
    var bestIdx = -1;
    var bestInMain = false;

    for (var i = 0; i < item.wordStrings.length; i++) {
      if (wordMatchMap[i] != -1) continue;
      final word = item.wordStrings[i];
      final inMain = item.wordGroupIds[i] == item.mainGroupId;
      if (word.startsWith(qWord)) {
        final isBetter = useShortest ? (word.length < bestSize) : !bestInMain;
        if (isBetter) {
          bestIdx = i;
          bestSize = word.length;
          bestInMain = inMain;
        }
      }
    }
    return bestIdx;
  }

  static double? _scoreQueryAgainstWords<T>(
    List<String> queryWords,
    _SearchItem<T> item,
  ) {
    final wordMatchMap = List<int>.filled(item.wordStrings.length, -1);
    var totalScore = item.isDeprecated ? 500.0 : 1000.0;

    for (var qwIdx = 0; qwIdx < queryWords.length; qwIdx++) {
      final qWord = queryWords[qwIdx];

      // 1. Word prefix
      final prefixIdx = _bestPrefixWordIndex(
        qWord,
        item,
        wordMatchMap,
        queryWords.sublist(qwIdx + 1),
      );
      if (prefixIdx >= 0) {
        final inMain = item.wordGroupIds[prefixIdx] == item.mainGroupId;
        totalScore += inMain ? 10.0 : 9.0;
        wordMatchMap[prefixIdx] = qwIdx;
        continue;
      }

      // 2. Multi-word initials
      final initials = _matchWordInitials(
        qWord.runes.toList(growable: false),
        item,
        wordMatchMap,
      );
      if (initials != null) {
        final allMain =
            initials.countMainGroupMatches(item) ==
            initials.matchedWordIndices.length;
        totalScore += allMain ? 4.0 : 3.0;
        for (final i in initials.matchedWordIndices) {
          wordMatchMap[i] = qwIdx;
        }
        continue;
      }

      // 3. Bounded Damerau-Levenshtein fuzzy word match
      var fuzzyWordIdx = -1;
      var fuzzyErrors = 0;
      for (var i = 0; i < item.wordStrings.length; i++) {
        if (wordMatchMap[i] != -1) continue;
        final err = getFuzzyMatchErrors(qWord, item.wordStrings[i]);
        if (err >= 0) {
          fuzzyWordIdx = i;
          fuzzyErrors = err;
          break;
        }
      }
      if (fuzzyWordIdx >= 0) {
        totalScore += 3.0 - fuzzyErrors;
        wordMatchMap[fuzzyWordIdx] = qwIdx;
        continue;
      }

      return null;
    }

    // Order penalty
    final matchedOrder = <int>[
      for (final idx in wordMatchMap)
        if (idx != -1) idx,
    ];
    for (var i = 0; i + 1 < matchedOrder.length; i++) {
      if (matchedOrder[i] > matchedOrder[i + 1]) {
        totalScore -= 1.0;
      }
    }

    return totalScore;
  }
}
