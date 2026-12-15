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

/// Sandboxed pure-Dart port of Blender & BUI's `expr_pylike_eval.cc`
/// (`BLI_expr_pylike_eval`), used when committing math expressions inside
/// `BuiNumberField`, `BuiNumberSlider`, `BuiVectorField`, or hover `Ctrl+V`.
///
/// Security guarantees:
/// - Zero reflection, `eval`, or code execution (`__import__('os')` -> `null`).
/// - Strict token cap ([maxTokens] = 512) and recursion cap ([maxDepth] = 64)
///   preventing ReDoS or stack-overflow DoS on untrusted clipboard pastes.
abstract final class BuiExprEvaluator {
  static const int maxInputLength = 2048;
  static const int maxTokens = 512;
  static const int maxDepth = 64;

  static const Map<String, double> _constants = <String, double>{
    'pi': math.pi,
    'e': math.e,
    'tau': 2.0 * math.pi,
    'True': 1.0,
    'False': 0.0,
  };

  /// Common Blender unit suffixes stripped from the end of user input when they
  /// follow a number or `)` (e.g. `"1.5 m"`, `"180° / 2"`, `"50%"`).
  static const List<String> _knownUnitSuffixes = <String>[
    'mm',
    'cm',
    'km',
    'px',
    'ms',
    'kg',
    'deg',
    'rad',
    'm',
    's',
    'g',
    '°',
    '%',
  ];

  /// Evaluates a numeric or Python-like math expression [input], returning
  /// `null` on syntax error, division by zero, `NaN`, `Infinity`, or unknown
  /// identifiers.
  ///
  /// Optional [parameters] supplies named variables (e.g. `{'x': currentVal}`).
  /// Optional [unitSuffix] strips the field's configured suffix if present.
  static double? tryEvaluate(
    String input, {
    Map<String, double> parameters = const <String, double>{},
    String unitSuffix = '',
  }) {
    if (input.isEmpty || input.length > maxInputLength) return null;
    var trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    // Strip configured suffix at tail if present.
    final cleanSuffix = unitSuffix.trim();
    if (cleanSuffix.isNotEmpty && trimmed.endsWith(cleanSuffix)) {
      final candidate = trimmed
          .substring(0, trimmed.length - cleanSuffix.length)
          .trim();
      if (candidate.isNotEmpty) {
        trimmed = candidate;
      }
    }

    // Fast path for plain numeric literals.
    final direct = double.tryParse(trimmed);
    if (direct != null) {
      return direct.isFinite ? direct : null;
    }

    // Normalize degree symbols attached to numbers (`90°` -> `90`) and strip
    // known trailing unit suffixes (`"2.5 m"` -> `"2.5"`).
    trimmed = _stripTrailingUnit(trimmed, parameters);

    final tokens = _tokenize(trimmed);
    if (tokens == null || tokens.isEmpty || tokens.length > maxTokens) {
      return null;
    }

    final parser = _ExprParser(tokens, parameters);
    try {
      final value = parser.parseExpression(0);
      if (!parser.isAtEnd) return null;
      if (parser.hadMathError || !value.isFinite) return null;
      return value;
    } on _ParseAbort {
      return null;
    }
  }

  static String _stripTrailingUnit(
    String expr,
    Map<String, double> parameters,
  ) {
    final cleaned = expr.replaceAllMapped(
      RegExp(r'(\d(?:\.\d+)?)°'),
      (m) => m.group(1)!,
    );
    for (final unit in _knownUnitSuffixes) {
      if (_constants.containsKey(unit) || parameters.containsKey(unit)) {
        continue;
      }
      if (cleaned.endsWith(unit) && cleaned.length > unit.length) {
        final prefix = cleaned
            .substring(0, cleaned.length - unit.length)
            .trimRight();
        if (prefix.isNotEmpty) {
          final lastCh = prefix.codeUnitAt(prefix.length - 1);
          final isDigitOrParen =
              (lastCh >= 0x30 && lastCh <= 0x39) ||
              lastCh == 0x29 ||
              lastCh == 0x2E;
          if (isDigitOrParen) {
            return prefix;
          }
        }
      }
    }
    return cleaned;
  }

  static List<_Token>? _tokenize(String src) {
    final out = <_Token>[];
    var i = 0;
    final n = src.length;

    bool isDigit(int c) => c >= 0x30 && c <= 0x39;
    bool isIdentStart(int c) =>
        (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A) || c == 0x5F;
    bool isIdentPart(int c) => isIdentStart(c) || isDigit(c);

    while (i < n) {
      if (out.length > maxTokens) return null;
      final c = src.codeUnitAt(i);
      if (c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D) {
        i++;
        continue;
      }

      // Number literal (`123`, `.5`, `1.5e-3`, `0x10`)
      if (isDigit(c) ||
          (c == 0x2E && i + 1 < n && isDigit(src.codeUnitAt(i + 1)))) {
        final start = i;
        if (c == 0x30 &&
            i + 1 < n &&
            (src.codeUnitAt(i + 1) == 0x78 || src.codeUnitAt(i + 1) == 0x58)) {
          i += 2;
          final hexStart = i;
          while (i < n) {
            final hc = src.codeUnitAt(i);
            final isHex =
                isDigit(hc) ||
                (hc >= 0x41 && hc <= 0x46) ||
                (hc >= 0x61 && hc <= 0x66);
            if (!isHex) break;
            i++;
          }
          if (i == hexStart) return null;
          final hexVal = int.tryParse(src.substring(hexStart, i), radix: 16);
          if (hexVal == null) return null;
          out.add(_Token(_TokKind.number, '', hexVal.toDouble()));
          continue;
        }
        while (i < n && isDigit(src.codeUnitAt(i))) {
          i++;
        }
        if (i < n && src.codeUnitAt(i) == 0x2E) {
          i++;
          while (i < n && isDigit(src.codeUnitAt(i))) {
            i++;
          }
        }
        if (i < n && (src.codeUnitAt(i) == 0x65 || src.codeUnitAt(i) == 0x45)) {
          i++;
          if (i < n &&
              (src.codeUnitAt(i) == 0x2B || src.codeUnitAt(i) == 0x2D)) {
            i++;
          }
          final expStart = i;
          while (i < n && isDigit(src.codeUnitAt(i))) {
            i++;
          }
          if (i == expStart) return null;
        }
        final numVal = double.tryParse(src.substring(start, i));
        if (numVal == null) return null;
        out.add(_Token(_TokKind.number, '', numVal));
        continue;
      }

      // Identifier or keyword
      if (isIdentStart(c)) {
        final start = i;
        while (i < n && isIdentPart(src.codeUnitAt(i))) {
          i++;
        }
        final ident = src.substring(start, i);
        switch (ident) {
          case 'and':
            out.add(const _Token(_TokKind.kwAnd, 'and'));
          case 'or':
            out.add(const _Token(_TokKind.kwOr, 'or'));
          case 'not':
            out.add(const _Token(_TokKind.kwNot, 'not'));
          case 'if':
            out.add(const _Token(_TokKind.kwIf, 'if'));
          case 'else':
            out.add(const _Token(_TokKind.kwElse, 'else'));
          default:
            out.add(_Token(_TokKind.ident, ident));
        }
        continue;
      }

      // Two-char operators
      if (i + 1 < n) {
        final two = src.substring(i, i + 2);
        switch (two) {
          case '**':
            out.add(const _Token(_TokKind.pow, '**'));
            i += 2;
            continue;
          case '//':
            out.add(const _Token(_TokKind.floorDiv, '//'));
            i += 2;
            continue;
          case '==':
            out.add(const _Token(_TokKind.eq, '=='));
            i += 2;
            continue;
          case '!=':
            out.add(const _Token(_TokKind.ne, '!='));
            i += 2;
            continue;
          case '<=':
            out.add(const _Token(_TokKind.le, '<='));
            i += 2;
            continue;
          case '>=':
            out.add(const _Token(_TokKind.ge, '>='));
            i += 2;
            continue;
        }
      }

      // Single-char operators
      final ch = src[i];
      i++;
      switch (ch) {
        case '+':
          out.add(const _Token(_TokKind.plus, '+'));
        case '-':
          out.add(const _Token(_TokKind.minus, '-'));
        case '*':
          out.add(const _Token(_TokKind.star, '*'));
        case '/':
          out.add(const _Token(_TokKind.slash, '/'));
        case '%':
          out.add(const _Token(_TokKind.percent, '%'));
        case '^':
          out.add(const _Token(_TokKind.pow, '^'));
        case '<':
          out.add(const _Token(_TokKind.lt, '<'));
        case '>':
          out.add(const _Token(_TokKind.gt, '>'));
        case '(':
          out.add(const _Token(_TokKind.lParen, '('));
        case ')':
          out.add(const _Token(_TokKind.rParen, ')'));
        case ',':
          out.add(const _Token(_TokKind.comma, ','));
        default:
          return null;
      }
    }
    return out;
  }
}

enum _TokKind {
  number,
  ident,
  plus,
  minus,
  star,
  slash,
  floorDiv,
  percent,
  pow,
  eq,
  ne,
  lt,
  le,
  gt,
  ge,
  kwAnd,
  kwOr,
  kwNot,
  kwIf,
  kwElse,
  lParen,
  rParen,
  comma,
}

class _Token {
  const _Token(this.kind, this.text, [this.numValue = 0.0]);
  final _TokKind kind;
  final String text;
  final double numValue;
}

class _ParseAbort implements Exception {
  const _ParseAbort();
}

class _ExprParser {
  _ExprParser(this.tokens, this.parameters);

  final List<_Token> tokens;
  final Map<String, double> parameters;
  int _pos = 0;
  bool hadMathError = false;

  bool get isAtEnd => _pos >= tokens.length;
  _Token? get _peek => _pos < tokens.length ? tokens[_pos] : null;

  _Token _advance() => tokens[_pos++];

  bool _match(_TokKind kind) {
    if (_peek?.kind == kind) {
      _pos++;
      return true;
    }
    return false;
  }

  void _checkDepth(int depth) {
    if (depth > BuiExprEvaluator.maxDepth) {
      throw const _ParseAbort();
    }
  }

  /// Python ternary: `or_expr ('if' or_expr 'else' expression)?`
  double parseExpression(int depth) {
    _checkDepth(depth);
    // Note: in Python `a if cond else b`, if `cond` is false, `a` WOULD still be
    // syntactically parsed, and in `expr_pylike_eval.cc` `cond` is evaluated first
    // or jumps! Wait: in `expr_pylike_eval.cc` (`parse_ternary`), `a` is only
    // evaluated if `cond != 0`, and `b` only if `cond == 0` (so `1 if True else 1/0`
    // succeeds without DIV_BY_ZERO!). Let's preserve lazy branch error semantics!
    final savedErrors = hadMathError;
    hadMathError = false;
    final trueVal = _parseOr(depth + 1);
    final trueBranchErr = hadMathError;
    hadMathError = savedErrors;

    if (_match(_TokKind.kwIf)) {
      final cond = _parseOr(depth + 1);
      if (!_match(_TokKind.kwElse)) throw const _ParseAbort();
      final preElseErr = hadMathError;
      hadMathError = false;
      final falseVal = parseExpression(depth + 1);
      final falseBranchErr = hadMathError;
      if (cond != 0.0) {
        hadMathError = preElseErr || trueBranchErr;
        return trueVal;
      } else {
        hadMathError = preElseErr || falseBranchErr;
        return falseVal;
      }
    }

    hadMathError = savedErrors || trueBranchErr;
    return trueVal;
  }

  double _parseOr(int depth) {
    _checkDepth(depth);
    var left = _parseAnd(depth + 1);
    while (_match(_TokKind.kwOr)) {
      final preErr = hadMathError;
      hadMathError = false;
      final right = _parseAnd(depth + 1);
      final rightErr = hadMathError;
      if (left != 0.0) {
        hadMathError = preErr;
      } else {
        hadMathError = preErr || rightErr;
        left = right;
      }
    }
    return left;
  }

  double _parseAnd(int depth) {
    _checkDepth(depth);
    var left = _parseNot(depth + 1);
    while (_match(_TokKind.kwAnd)) {
      final preErr = hadMathError;
      hadMathError = false;
      final right = _parseNot(depth + 1);
      final rightErr = hadMathError;
      if (left == 0.0) {
        hadMathError = preErr;
      } else {
        hadMathError = preErr || rightErr;
        left = right;
      }
    }
    return left;
  }

  double _parseNot(int depth) {
    _checkDepth(depth);
    if (_match(_TokKind.kwNot)) {
      final v = _parseNot(depth + 1);
      return v != 0.0 ? 0.0 : 1.0;
    }
    return _parseComparison(depth + 1);
  }

  /// Chained comparisons (`1 < 2 < 3` -> `1.0`, `1 < 3 < 2` -> `0.0`).
  double _parseComparison(int depth) {
    _checkDepth(depth);
    var prev = _parseAddSub(depth + 1);
    var isChain = false;
    var chainOk = true;

    while (true) {
      final k = _peek?.kind;
      if (k != _TokKind.eq &&
          k != _TokKind.ne &&
          k != _TokKind.lt &&
          k != _TokKind.le &&
          k != _TokKind.gt &&
          k != _TokKind.ge) {
        break;
      }
      isChain = true;
      _advance();
      final preErr = hadMathError;
      hadMathError = false;
      final next = _parseAddSub(depth + 1);
      final nextErr = hadMathError;
      if (!chainOk) {
        // Short-circuit evaluation errors once comparison chain already failed.
        hadMathError = preErr;
        continue;
      }
      hadMathError = preErr || nextErr;
      final stepOk = switch (k!) {
        _TokKind.eq => prev == next,
        _TokKind.ne => prev != next,
        _TokKind.lt => prev < next,
        _TokKind.le => prev <= next,
        _TokKind.gt => prev > next,
        _TokKind.ge => prev >= next,
        _ => false,
      };
      if (!stepOk) {
        chainOk = false;
      }
      prev = next;
    }

    if (!isChain) return prev;
    return chainOk ? 1.0 : 0.0;
  }

  double _parseAddSub(int depth) {
    _checkDepth(depth);
    var left = _parseMulDiv(depth + 1);
    while (true) {
      if (_match(_TokKind.plus)) {
        left += _parseMulDiv(depth + 1);
      } else if (_match(_TokKind.minus)) {
        left -= _parseMulDiv(depth + 1);
      } else {
        break;
      }
    }
    return left;
  }

  double _parseMulDiv(int depth) {
    _checkDepth(depth);
    var left = _parseUnary(depth + 1);
    while (true) {
      if (_match(_TokKind.star)) {
        left *= _parseUnary(depth + 1);
      } else if (_match(_TokKind.slash)) {
        final r = _parseUnary(depth + 1);
        if (r == 0.0) {
          hadMathError = true;
          left = double.nan;
        } else {
          left /= r;
        }
      } else if (_match(_TokKind.floorDiv)) {
        final r = _parseUnary(depth + 1);
        if (r == 0.0) {
          hadMathError = true;
          left = double.nan;
        } else {
          left = (left / r).floorToDouble();
        }
      } else if (_match(_TokKind.percent)) {
        final r = _parseUnary(depth + 1);
        if (r == 0.0) {
          hadMathError = true;
          left = double.nan;
        } else {
          // C `fmod` (`remainder` in Dart, matching `expr_pylike_eval.cc` line 325).
          left = left.remainder(r);
        }
      } else {
        break;
      }
    }
    return left;
  }

  double _parseUnary(int depth) {
    _checkDepth(depth);
    if (_match(_TokKind.plus)) {
      return _parseUnary(depth + 1);
    }
    if (_match(_TokKind.minus)) {
      return -_parseUnary(depth + 1);
    }
    return _parsePower(depth + 1);
  }

  /// Right-associative `**` and `^` (`2 ** 3 ** 2 == 512`, `-2 ** 2 == -4`).
  double _parsePower(int depth) {
    _checkDepth(depth);
    final base = _parsePrimary(depth + 1);
    if (_match(_TokKind.pow)) {
      final exp = _parseUnary(depth + 1);
      final res = math.pow(base, exp).toDouble();
      if (!res.isFinite) hadMathError = true;
      return res;
    }
    return base;
  }

  double _parsePrimary(int depth) {
    _checkDepth(depth);
    final tok = _peek;
    if (tok == null) throw const _ParseAbort();

    if (tok.kind == _TokKind.number) {
      _advance();
      return tok.numValue;
    }

    if (tok.kind == _TokKind.lParen) {
      _advance();
      final v = parseExpression(depth + 1);
      if (!_match(_TokKind.rParen)) throw const _ParseAbort();
      return v;
    }

    if (tok.kind == _TokKind.ident) {
      _advance();
      final name = tok.text;

      // Function call
      if (_match(_TokKind.lParen)) {
        final args = <double>[];
        if (!_match(_TokKind.rParen)) {
          do {
            args.add(parseExpression(depth + 1));
          } while (_match(_TokKind.comma));
          if (!_match(_TokKind.rParen)) throw const _ParseAbort();
        }
        return _evalBuiltinCall(name, args);
      }

      // Built-in constant or parameter
      final cVal = BuiExprEvaluator._constants[name];
      if (cVal != null) return cVal;
      final pVal = parameters[name];
      if (pVal != null) return pVal;
      throw const _ParseAbort();
    }

    throw const _ParseAbort();
  }

  double _evalBuiltinCall(String name, List<double> args) {
    void req(int n) {
      if (args.length != n) throw const _ParseAbort();
    }

    double check(double v) {
      if (!v.isFinite) hadMathError = true;
      return v;
    }

    switch (name) {
      case 'min':
        if (args.isEmpty) throw const _ParseAbort();
        return args.reduce(math.min);
      case 'max':
        if (args.isEmpty) throw const _ParseAbort();
        return args.reduce(math.max);
      case 'radians':
        req(1);
        return args[0] * math.pi / 180.0;
      case 'degrees':
        req(1);
        return args[0] * 180.0 / math.pi;
      case 'abs':
      case 'fabs':
        req(1);
        return args[0].abs();
      case 'floor':
        req(1);
        return args[0].floorToDouble();
      case 'ceil':
        req(1);
        return args[0].ceilToDouble();
      case 'trunc':
      case 'int':
        req(1);
        return args[0].truncateToDouble();
      case 'round':
        req(1);
        return args[0].roundToDouble();
      case 'sin':
        req(1);
        return check(math.sin(args[0]));
      case 'cos':
        req(1);
        return check(math.cos(args[0]));
      case 'tan':
        req(1);
        return check(math.tan(args[0]));
      case 'asin':
        req(1);
        return check(math.asin(args[0]));
      case 'acos':
        req(1);
        return check(math.acos(args[0]));
      case 'atan':
        req(1);
        return check(math.atan(args[0]));
      case 'atan2':
        req(2);
        return check(math.atan2(args[0], args[1]));
      case 'exp':
        req(1);
        return check(math.exp(args[0]));
      case 'log':
        if (args.length == 1) {
          if (args[0] <= 0.0) {
            hadMathError = true;
            return double.nan;
          }
          return check(math.log(args[0]));
        } else if (args.length == 2) {
          if (args[0] <= 0.0 || args[1] <= 0.0 || args[1] == 1.0) {
            hadMathError = true;
            return double.nan;
          }
          return check(math.log(args[0]) / math.log(args[1]));
        }
        throw const _ParseAbort();
      case 'sqrt':
        req(1);
        if (args[0] < 0.0) {
          hadMathError = true;
          return double.nan;
        }
        return check(math.sqrt(args[0]));
      case 'pow':
        req(2);
        return check(math.pow(args[0], args[1]).toDouble());
      case 'fmod':
        req(2);
        if (args[1] == 0.0) {
          hadMathError = true;
          return double.nan;
        }
        return check(args[0].remainder(args[1]));
      case 'lerp':
        req(3);
        return args[0] * (1.0 - args[2]) + args[1] * args[2];
      case 'clamp':
        if (args.length == 1) {
          return args[0].clamp(0.0, 1.0);
        } else if (args.length == 3) {
          final lo = math.min(args[1], args[2]);
          final hi = math.max(args[1], args[2]);
          return args[0].clamp(lo, hi);
        }
        throw const _ParseAbort();
      case 'smoothstep':
        req(3);
        if (args[1] == args[0]) {
          hadMathError = true;
          return double.nan;
        }
        final t = ((args[2] - args[0]) / (args[1] - args[0])).clamp(0.0, 1.0);
        return t * t * (3.0 - 2.0 * t);
      default:
        throw const _ParseAbort();
    }
  }
}
