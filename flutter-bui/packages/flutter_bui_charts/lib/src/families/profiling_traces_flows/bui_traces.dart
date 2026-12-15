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

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import '../../core/core.dart';

// ============================================================================
// Distributed Trace Data Models (`addons/bui-charts/src/traces/`)
// ============================================================================

/// OpenTelemetry span kind (`SpanKind` in `traces/data.rs`).
enum BuiSpanKind {
  internal('internal'),
  server('server'),
  client('client'),
  producer('producer'),
  consumer('consumer');

  const BuiSpanKind(this.label);

  final String label;
}

/// OpenTelemetry span status (`SpanStatus` in `traces/data.rs`).
enum BuiSpanStatus {
  unset('unset'),
  ok('ok'),
  error('error');

  const BuiSpanStatus(this.label);

  final String label;
}

/// Typed attribute value on a span or span log (`TagValue` in `traces/data.rs`).
@immutable
class BuiSpanTagValue {
  const BuiSpanTagValue._({this.stringValue, this.numberValue, this.boolValue});

  const BuiSpanTagValue.string(String value) : this._(stringValue: value);

  const BuiSpanTagValue.number(double value) : this._(numberValue: value);

  const BuiSpanTagValue.boolean(bool value) : this._(boolValue: value);

  factory BuiSpanTagValue.fromObject(Object? raw) {
    if (raw is BuiSpanTagValue) return raw;
    if (raw is bool) return BuiSpanTagValue.boolean(raw);
    if (raw is num) return BuiSpanTagValue.number(raw.toDouble());
    return BuiSpanTagValue.string(raw?.toString() ?? '');
  }

  final String? stringValue;
  final double? numberValue;
  final bool? boolValue;

  String get displayText {
    if (stringValue != null) return stringValue!;
    if (numberValue != null) return BuiChartFormat.trimmed(numberValue!);
    if (boolValue != null) return boolValue! ? 'true' : 'false';
    return '';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiSpanTagValue &&
          other.stringValue == stringValue &&
          other.numberValue == numberValue &&
          other.boolValue == boolValue);

  @override
  int get hashCode => Object.hash(stringValue, numberValue, boolValue);
}

/// Key-value attribute attached to a span, resource, or log event.
@immutable
class BuiSpanTag {
  const BuiSpanTag(this.key, this.value);

  final String key;
  final BuiSpanTagValue value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiSpanTag && other.key == key && other.value == value);

  @override
  int get hashCode => Object.hash(key, value);
}

/// Timestamped event/log attached to a span (`SpanLog` in `traces/data.rs`).
@immutable
class BuiSpanLog {
  const BuiSpanLog(
    this.timestampUs, {
    this.name,
    this.fields = const <BuiSpanTag>[],
  });

  final int timestampUs;
  final String? name;
  final List<BuiSpanTag> fields;

  BuiSpanLog withName(String nextName) =>
      BuiSpanLog(timestampUs, name: nextName, fields: fields);

  BuiSpanLog withField(String key, Object value) => BuiSpanLog(
    timestampUs,
    name: name,
    fields: <BuiSpanTag>[
      ...fields,
      BuiSpanTag(key, BuiSpanTagValue.fromObject(value)),
    ],
  );
}

/// Causal reference/link to another span (`SpanReference` in `traces/data.rs`).
@immutable
class BuiSpanReference {
  const BuiSpanReference(
    this.traceId,
    this.spanId, {
    this.refType = 'FOLLOWS_FROM',
    this.tags = const <BuiSpanTag>[],
  });

  final String traceId;
  final String spanId;
  final String refType;
  final List<BuiSpanTag> tags;
}

/// Input span builder row (`SpanRow` in `addons/bui-charts/src/traces/data.rs`).
///
/// Timestamps (`startUs`) and durations (`durationUs`) are in microseconds.
/// Spans with `startUs <= 0` are ignored during [BuiTrace.fromSpans].
@immutable
class BuiSpanRow {
  const BuiSpanRow(
    this.spanId,
    this.service,
    this.operation, {
    this.parentId,
    this.traceId = '',
    this.serviceNamespace,
    this.serviceTags = const <BuiSpanTag>[],
    this.startUs = 0,
    this.durationUs = 0,
    this.tags = const <BuiSpanTag>[],
    this.logs = const <BuiSpanLog>[],
    this.references = const <BuiSpanReference>[],
    this.kind,
    this.status = BuiSpanStatus.unset,
    this.statusMessage,
    this.libraryName,
    this.libraryVersion,
    this.traceState,
    this.warnings = const <String>[],
    this.stackTrace,
    this.errorColor,
  });

  final String spanId;
  final String service;
  final String operation;
  final String? parentId;
  final String traceId;
  final String? serviceNamespace;
  final List<BuiSpanTag> serviceTags;
  final int startUs;
  final int durationUs;
  final List<BuiSpanTag> tags;
  final List<BuiSpanLog> logs;
  final List<BuiSpanReference> references;
  final BuiSpanKind? kind;
  final BuiSpanStatus status;
  final String? statusMessage;
  final String? libraryName;
  final String? libraryVersion;
  final String? traceState;
  final List<String> warnings;
  final String? stackTrace;
  final Color? errorColor;

  BuiSpanRow _copy({
    String? spanId,
    String? parentId,
    String? traceId,
    String? serviceNamespace,
    List<BuiSpanTag>? serviceTags,
    int? startUs,
    int? durationUs,
    List<BuiSpanTag>? tags,
    List<BuiSpanLog>? logs,
    List<BuiSpanReference>? references,
    BuiSpanKind? kind,
    BuiSpanStatus? status,
    String? statusMessage,
    String? libraryName,
    String? libraryVersion,
    String? traceState,
    List<String>? warnings,
    String? stackTrace,
    Color? errorColor,
  }) {
    return BuiSpanRow(
      spanId ?? this.spanId,
      service,
      operation,
      parentId: parentId ?? this.parentId,
      traceId: traceId ?? this.traceId,
      serviceNamespace: serviceNamespace ?? this.serviceNamespace,
      serviceTags: serviceTags ?? this.serviceTags,
      startUs: startUs ?? this.startUs,
      durationUs: durationUs ?? this.durationUs,
      tags: tags ?? this.tags,
      logs: logs ?? this.logs,
      references: references ?? this.references,
      kind: kind ?? this.kind,
      status: status ?? this.status,
      statusMessage: statusMessage ?? this.statusMessage,
      libraryName: libraryName ?? this.libraryName,
      libraryVersion: libraryVersion ?? this.libraryVersion,
      traceState: traceState ?? this.traceState,
      warnings: warnings ?? this.warnings,
      stackTrace: stackTrace ?? this.stackTrace,
      errorColor: errorColor ?? this.errorColor,
    );
  }

  BuiSpanRow withParent(String nextParent) => _copy(parentId: nextParent);

  BuiSpanRow withTraceId(String nextTraceId) => _copy(traceId: nextTraceId);

  BuiSpanRow withServiceNamespace(String namespace) =>
      _copy(serviceNamespace: namespace);

  BuiSpanRow withServiceTag(String key, Object value) => _copy(
    serviceTags: <BuiSpanTag>[
      ...serviceTags,
      BuiSpanTag(key, BuiSpanTagValue.fromObject(value)),
    ],
  );

  BuiSpanRow withStart(int micros) => _copy(startUs: micros);

  BuiSpanRow withDuration(int micros) => _copy(durationUs: micros);

  BuiSpanRow withTag(String key, Object value) => _copy(
    tags: <BuiSpanTag>[
      ...tags,
      BuiSpanTag(key, BuiSpanTagValue.fromObject(value)),
    ],
  );

  BuiSpanRow withLog(BuiSpanLog log) => _copy(logs: <BuiSpanLog>[...logs, log]);

  BuiSpanRow withReference(BuiSpanReference reference) =>
      _copy(references: <BuiSpanReference>[...references, reference]);

  BuiSpanRow withKind(BuiSpanKind nextKind) => _copy(kind: nextKind);

  BuiSpanRow withStatus(BuiSpanStatus nextStatus) => _copy(status: nextStatus);

  BuiSpanRow withStatusMessage(String message) => _copy(statusMessage: message);

  BuiSpanRow withLibrary(String name, [String? version]) =>
      _copy(libraryName: name, libraryVersion: version);

  BuiSpanRow withTraceState(String state) => _copy(traceState: state);

  BuiSpanRow withWarning(String warning) =>
      _copy(warnings: <String>[...warnings, warning]);

  BuiSpanRow withStackTrace(String trace) => _copy(stackTrace: trace);

  BuiSpanRow withErrorColor(Color color) => _copy(errorColor: color);
}

/// Adaptive summary span stats (`aggregation.*` attributes in Grafana Tempo).
@immutable
class BuiSpanAggregation {
  const BuiSpanAggregation({
    required this.spanCount,
    this.minNs,
    this.medianNs,
    this.maxNs,
  });

  final int spanCount;
  final double? minNs;
  final double? medianNs;
  final double? maxNs;
}

/// Critical-path interval belonging to a single span (`Section` in `critical_path.rs`).
@immutable
class BuiCriticalSection {
  const BuiCriticalSection({
    required this.spanIndex,
    required this.startUs,
    required this.endUs,
  });

  final int spanIndex;
  final int startUs;
  final int endUs;
}

/// Extracted HTTP/RPC root header summary.
@immutable
class BuiTraceHeaderMeta {
  const BuiTraceHeaderMeta({this.method, this.statusCode, this.route});

  final String? method;
  final int? statusCode;
  final String? route;
}

/// Processed span positioned in depth-first tree order inside a [BuiTrace].
@immutable
class BuiProcessedSpan {
  const BuiProcessedSpan({
    required this.index,
    required this.spanId,
    required this.traceId,
    required this.service,
    required this.serviceIndex,
    required this.operation,
    required this.parentIndex,
    required this.linkedViaReference,
    required this.children,
    required this.depth,
    required this.startUs,
    required this.durationUs,
    required this.tags,
    required this.serviceTags,
    required this.logs,
    required this.references,
    required this.warnings,
    this.kind,
    this.status = BuiSpanStatus.unset,
    this.statusMessage,
    this.libraryName,
    this.libraryVersion,
    this.traceState,
    this.stackTrace,
    this.errorColor,
    this.aggregation,
  });

  final int index;
  final String spanId;
  final String traceId;
  final String service;
  final int serviceIndex;
  final String operation;
  final int? parentIndex;
  final bool linkedViaReference;
  final List<int> children;
  final int depth;
  final int startUs;
  final int durationUs;
  final List<BuiSpanTag> tags;
  final List<BuiSpanTag> serviceTags;
  final List<BuiSpanLog> logs;
  final List<BuiSpanReference> references;
  final List<String> warnings;
  final BuiSpanKind? kind;
  final BuiSpanStatus status;
  final String? statusMessage;
  final String? libraryName;
  final String? libraryVersion;
  final String? traceState;
  final String? stackTrace;
  final Color? errorColor;
  final BuiSpanAggregation? aggregation;

  int get endUs => startUs + durationUs;

  bool get isError =>
      status == BuiSpanStatus.error ||
      (tagNumber('http.response.status_code') ??
              tagNumber('http.status_code') ??
              0) >=
          500;

  String? tagText(String key) {
    for (final t in tags) {
      if (t.key == key) return t.value.displayText;
    }
    for (final t in serviceTags) {
      if (t.key == key) return t.value.displayText;
    }
    return null;
  }

  double? tagNumber(String key) {
    for (final t in tags) {
      if (t.key == key) {
        if (t.value.numberValue != null) return t.value.numberValue;
        final parsed = double.tryParse(t.value.displayText);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }
}

/// Immutable processed distributed trace (`Trace` in `traces/transform.rs`).
@immutable
class BuiTrace {
  const BuiTrace._({
    required this.traceId,
    required this.spans,
    required this.services,
    required this.startUs,
    required this.endUs,
    required this.header,
    required this.criticalSections,
    required this.criticalSpanIndices,
  });

  const BuiTrace.empty()
    : traceId = '',
      spans = const <BuiProcessedSpan>[],
      services = const <String>[],
      startUs = 0,
      endUs = 0,
      header = const BuiTraceHeaderMeta(),
      criticalSections = const <BuiCriticalSection>[],
      criticalSpanIndices = const <int>{};

  /// Builds a [BuiTrace] from raw [BuiSpanRow] items (`Trace::from_spans`).
  factory BuiTrace.fromSpans(Iterable<BuiSpanRow> inputRows) {
    final validRows = <BuiSpanRow>[];
    final usedIds = <String, int>{};

    for (final raw in inputRows) {
      if (raw.startUs <= 0) continue;
      final baseId = raw.spanId.isEmpty ? 'span' : raw.spanId;
      final seenCount = usedIds[baseId] ?? 0;
      usedIds[baseId] = seenCount + 1;
      final uniqueId = seenCount == 0 ? baseId : '${baseId}_$seenCount';
      validRows.add(uniqueId == raw.spanId ? raw : raw._copy(spanId: uniqueId));
    }

    if (validRows.isEmpty) {
      return const BuiTrace.empty();
    }

    final idToRawIdx = <String, int>{
      for (var i = 0; i < validRows.length; i++) validRows[i].spanId: i,
    };

    final rawParent = List<int?>.filled(validRows.length, null);
    final viaRef = List<bool>.filled(validRows.length, false);
    final rawChildren = List<List<int>>.generate(
      validRows.length,
      (_) => <int>[],
    );

    for (var i = 0; i < validRows.length; i++) {
      final row = validRows[i];
      int? pIdx;
      var isRef = false;
      if (row.parentId != null && row.parentId != row.spanId) {
        pIdx = idToRawIdx[row.parentId!];
      }
      if (pIdx == null && row.references.isNotEmpty) {
        final ref = row.references.first;
        if (ref.spanId != row.spanId) {
          pIdx = idToRawIdx[ref.spanId];
          if (pIdx != null) {
            isRef = ref.refType.toUpperCase() != 'CHILD_OF';
          }
        }
      }
      // Guard against self/two-node parent cycles.
      if (pIdx != null) {
        int? cursor = pIdx;
        var cycle = false;
        var guard = 0;
        while (cursor != null && guard <= validRows.length) {
          if (cursor == i) {
            cycle = true;
            break;
          }
          cursor = rawParent[cursor];
          guard++;
        }
        if (!cycle) {
          rawParent[i] = pIdx;
          viaRef[i] = isRef;
          rawChildren[pIdx].add(i);
        }
      }
    }

    int compareRaw(int a, int b) {
      final c = validRows[a].startUs.compareTo(validRows[b].startUs);
      if (c != 0) return c;
      return b.compareTo(a);
    }

    final roots = <int>[
      for (var i = 0; i < validRows.length; i++)
        if (rawParent[i] == null) i,
    ]..sort(compareRaw);
    if (roots.isEmpty) {
      roots.add(0);
    }
    for (final ch in rawChildren) {
      ch.sort(compareRaw);
    }

    final dfsOrder = <int>[];
    final depths = List<int>.filled(validRows.length, 0);
    final visited = List<bool>.filled(validRows.length, false);

    void visit(int rawIdx, int depth) {
      if (visited[rawIdx]) return;
      visited[rawIdx] = true;
      depths[rawIdx] = depth;
      dfsOrder.add(rawIdx);
      for (final child in rawChildren[rawIdx]) {
        visit(child, depth + 1);
      }
    }

    for (final r in roots) {
      visit(r, 0);
    }
    for (var i = 0; i < validRows.length; i++) {
      if (!visited[i]) visit(i, 0);
    }

    final rawToDfs = List<int>.filled(validRows.length, 0);
    for (var pos = 0; pos < dfsOrder.length; pos++) {
      rawToDfs[dfsOrder[pos]] = pos;
    }

    final services = <String>[];
    final serviceMap = <String, int>{};
    var minStart = validRows[dfsOrder.first].startUs;
    var maxEnd = minStart;
    var resolvedTraceId = '';

    final processed = <BuiProcessedSpan>[];
    for (var pos = 0; pos < dfsOrder.length; pos++) {
      final rawIdx = dfsOrder[pos];
      final row = validRows[rawIdx];
      final fullSvc =
          (row.serviceNamespace != null && row.serviceNamespace!.isNotEmpty)
          ? '${row.serviceNamespace}/${row.service}'
          : row.service;
      final svcIdx = serviceMap.putIfAbsent(fullSvc, () {
        services.add(fullSvc);
        return services.length - 1;
      });
      if (resolvedTraceId.isEmpty && row.traceId.isNotEmpty) {
        resolvedTraceId = row.traceId;
      }

      final dedupTags = <BuiSpanTag>[];
      final seenTags = <BuiSpanTag>{};
      final warnings = <String>[...row.warnings];
      var isSummary = false;
      var summaryCount = 0;
      double? minNs;
      double? medianNs;
      double? maxNs;
      String? extractedStack = row.stackTrace;

      for (final tag in row.tags) {
        if (!seenTags.add(tag)) {
          warnings.add('Duplicate tag "${tag.key}:${tag.value.displayText}"');
          continue;
        }
        dedupTags.add(tag);
        if (tag.key == 'aggregation.is_summary' &&
            (tag.value.boolValue == true || tag.value.displayText == 'true')) {
          isSummary = true;
        } else if (tag.key == 'aggregation.span_count') {
          summaryCount =
              (tag.value.numberValue ??
                      double.tryParse(tag.value.displayText) ??
                      0)
                  .round();
        } else if (tag.key == 'aggregation.duration_min_ns') {
          minNs = tag.value.numberValue;
        } else if (tag.key == 'aggregation.duration_median_ns') {
          medianNs = tag.value.numberValue;
        } else if (tag.key == 'aggregation.duration_max_ns') {
          maxNs = tag.value.numberValue;
        } else if (tag.key == 'exception.stacktrace' &&
            extractedStack == null) {
          extractedStack = tag.value.displayText;
        }
      }

      final dur = math.max(0, row.durationUs);
      if (row.startUs < minStart) minStart = row.startUs;
      if (row.startUs + dur > maxEnd) maxEnd = row.startUs + dur;

      final pRaw = rawParent[rawIdx];
      processed.add(
        BuiProcessedSpan(
          index: pos,
          spanId: row.spanId,
          traceId: row.traceId,
          service: fullSvc,
          serviceIndex: svcIdx,
          operation: row.operation,
          parentIndex: pRaw != null ? rawToDfs[pRaw] : null,
          linkedViaReference: viaRef[rawIdx],
          children: <int>[
            for (final chRaw in rawChildren[rawIdx]) rawToDfs[chRaw],
          ],
          depth: depths[rawIdx],
          startUs: row.startUs,
          durationUs: dur,
          tags: List<BuiSpanTag>.unmodifiable(dedupTags),
          serviceTags: List<BuiSpanTag>.unmodifiable(row.serviceTags),
          logs: List<BuiSpanLog>.unmodifiable(row.logs),
          references: List<BuiSpanReference>.unmodifiable(row.references),
          warnings: List<String>.unmodifiable(warnings),
          kind: row.kind,
          status: row.status,
          statusMessage: row.statusMessage,
          libraryName: row.libraryName,
          libraryVersion: row.libraryVersion,
          traceState: row.traceState,
          stackTrace: extractedStack,
          errorColor: row.errorColor,
          aggregation: isSummary
              ? BuiSpanAggregation(
                  spanCount: math.max(1, summaryCount),
                  minNs: minNs,
                  medianNs: medianNs,
                  maxNs: maxNs,
                )
              : null,
        ),
      );
    }

    final rootSpan = processed.first;
    final method =
        rootSpan.tagText('http.request.method') ??
        rootSpan.tagText('http.method');
    final statusNum =
        rootSpan.tagNumber('http.response.status_code') ??
        rootSpan.tagNumber('http.status_code');
    final route =
        rootSpan.tagText('http.route') ?? rootSpan.tagText('url.path');

    final crit = _computeCriticalPath(processed);
    final critSet = <int>{for (final s in crit) s.spanIndex};

    return BuiTrace._(
      traceId: resolvedTraceId,
      spans: List<BuiProcessedSpan>.unmodifiable(processed),
      services: List<String>.unmodifiable(services),
      startUs: minStart,
      endUs: math.max(minStart + 1, maxEnd),
      header: BuiTraceHeaderMeta(
        method: method,
        statusCode: statusNum?.round(),
        route: route,
      ),
      criticalSections: List<BuiCriticalSection>.unmodifiable(crit),
      criticalSpanIndices: Set<int>.unmodifiable(critSet),
    );
  }

  /// Parses a Jaeger HTTP API JSON payload (`Trace::from_jaeger_json`).
  factory BuiTrace.fromJaegerJson(String jsonSource) {
    final dynamic root = jsonDecode(jsonSource);
    if (root is! Map<String, dynamic>) return const BuiTrace.empty();
    final dynamic dataList = root['data'];
    if (dataList is! List<dynamic> || dataList.isEmpty) {
      return const BuiTrace.empty();
    }
    final dynamic traceObj = dataList.first;
    if (traceObj is! Map<String, dynamic>) return const BuiTrace.empty();

    final traceId = traceObj['traceID']?.toString() ?? '';
    final processes = <String, (String, List<BuiSpanTag>)>{};
    final dynamic rawProcs = traceObj['processes'];
    if (rawProcs is Map<String, dynamic>) {
      for (final entry in rawProcs.entries) {
        final dynamic p = entry.value;
        if (p is Map<String, dynamic>) {
          final svc = p['serviceName']?.toString() ?? entry.key;
          processes[entry.key] = (svc, _parseJaegerTags(p['tags']));
        }
      }
    }

    final rows = <BuiSpanRow>[];
    final dynamic rawSpans = traceObj['spans'];
    if (rawSpans is List<dynamic>) {
      for (final item in rawSpans) {
        if (item is! Map<String, dynamic>) continue;
        final spanId = item['spanID']?.toString() ?? '';
        final opName = item['operationName']?.toString() ?? '';
        final procId = item['processID']?.toString() ?? '';
        final proc = processes[procId];
        final startUs = _asInt(item['startTime']);
        final durUs = _asInt(item['duration']);
        final spanTags = _parseJaegerTags(item['tags']);

        BuiSpanKind? kind;
        var status = BuiSpanStatus.unset;
        for (final t in spanTags) {
          if (t.key == 'span.kind') {
            kind = _kindFromName(t.value.displayText);
          } else if (t.key == 'error' &&
              (t.value.boolValue == true || t.value.displayText == 'true')) {
            status = BuiSpanStatus.error;
          }
        }

        String? parentId;
        final refs = <BuiSpanReference>[];
        final dynamic rawRefs = item['references'];
        if (rawRefs is List<dynamic>) {
          for (final r in rawRefs) {
            if (r is! Map<String, dynamic>) continue;
            final refType = r['refType']?.toString() ?? 'CHILD_OF';
            final refTrace = r['traceID']?.toString() ?? traceId;
            final refSpan = r['spanID']?.toString() ?? '';
            if (refSpan.isEmpty) continue;
            if (refType == 'CHILD_OF' && parentId == null) {
              parentId = refSpan;
            } else {
              refs.add(BuiSpanReference(refTrace, refSpan, refType: refType));
            }
          }
        }

        final logs = <BuiSpanLog>[];
        final dynamic rawLogs = item['logs'];
        if (rawLogs is List<dynamic>) {
          for (final l in rawLogs) {
            if (l is! Map<String, dynamic>) continue;
            final ts = _asInt(l['timestamp']);
            final fields = _parseJaegerTags(l['fields']);
            String? eventName;
            for (final f in fields) {
              if (f.key == 'event') {
                eventName = f.value.displayText;
                break;
              }
            }
            logs.add(BuiSpanLog(ts, name: eventName, fields: fields));
          }
        }

        rows.add(
          BuiSpanRow(
            spanId,
            proc?.$1 ?? 'unknown',
            opName,
            parentId: parentId,
            traceId: item['traceID']?.toString() ?? traceId,
            serviceTags: proc?.$2 ?? const <BuiSpanTag>[],
            startUs: startUs,
            durationUs: durUs,
            tags: spanTags,
            logs: logs,
            references: refs,
            kind: kind,
            status: status,
          ),
        );
      }
    }
    return BuiTrace.fromSpans(rows);
  }

  /// Parses an OpenTelemetry OTLP JSON trace export (`Trace::from_otlp_json`).
  factory BuiTrace.fromOtlpJson(String jsonSource) {
    final dynamic root = jsonDecode(jsonSource);
    if (root is! Map<String, dynamic>) return const BuiTrace.empty();
    final dynamic resourceSpans = root['resourceSpans'];
    if (resourceSpans is! List<dynamic>) return const BuiTrace.empty();

    final rows = <BuiSpanRow>[];
    for (final rs in resourceSpans) {
      if (rs is! Map<String, dynamic>) continue;
      var serviceName = 'unknown';
      String? serviceNs;
      final resourceTags = <BuiSpanTag>[];
      final dynamic resObj = rs['resource'];
      if (resObj is Map<String, dynamic>) {
        for (final tag in _parseOtlpAttributes(resObj['attributes'])) {
          if (tag.key == 'service.name') {
            serviceName = tag.value.displayText;
          } else if (tag.key == 'service.namespace') {
            serviceNs = tag.value.displayText;
          } else {
            resourceTags.add(tag);
          }
        }
      }

      final dynamic scopeSpans = rs['scopeSpans'];
      if (scopeSpans is! List<dynamic>) continue;
      for (final ss in scopeSpans) {
        if (ss is! Map<String, dynamic>) continue;
        String? libName;
        String? libVersion;
        final dynamic scopeObj = ss['scope'];
        if (scopeObj is Map<String, dynamic>) {
          libName = scopeObj['name']?.toString();
          libVersion = scopeObj['version']?.toString();
        }
        final dynamic spans = ss['spans'];
        if (spans is! List<dynamic>) continue;
        for (final sp in spans) {
          if (sp is! Map<String, dynamic>) continue;
          final traceId = sp['traceId']?.toString() ?? '';
          final spanId = sp['spanId']?.toString() ?? '';
          final parentSpanId = sp['parentSpanId']?.toString();
          final name = sp['name']?.toString() ?? '';
          final startNs = _asInt(sp['startTimeUnixNano']);
          final endNs = _asInt(sp['endTimeUnixNano']);
          final startUs = startNs ~/ 1000;
          final durUs = math.max(0, (endNs - startNs) ~/ 1000);
          final kindCode = _asInt(sp['kind']);
          final kind = switch (kindCode) {
            1 => BuiSpanKind.internal,
            2 => BuiSpanKind.server,
            3 => BuiSpanKind.client,
            4 => BuiSpanKind.producer,
            5 => BuiSpanKind.consumer,
            _ => null,
          };

          var status = BuiSpanStatus.unset;
          String? statusMsg;
          final dynamic statusObj = sp['status'];
          if (statusObj is Map<String, dynamic>) {
            final code = _asInt(statusObj['code']);
            status = switch (code) {
              1 => BuiSpanStatus.ok,
              2 => BuiSpanStatus.error,
              _ => BuiSpanStatus.unset,
            };
            statusMsg = statusObj['message']?.toString();
          }

          final logs = <BuiSpanLog>[];
          final dynamic events = sp['events'];
          if (events is List<dynamic>) {
            for (final ev in events) {
              if (ev is! Map<String, dynamic>) continue;
              final evUs = _asInt(ev['timeUnixNano']) ~/ 1000;
              logs.add(
                BuiSpanLog(
                  evUs,
                  name: ev['name']?.toString(),
                  fields: _parseOtlpAttributes(ev['attributes']),
                ),
              );
            }
          }

          final refs = <BuiSpanReference>[];
          final dynamic links = sp['links'];
          if (links is List<dynamic>) {
            for (final lk in links) {
              if (lk is! Map<String, dynamic>) continue;
              final lTrace = lk['traceId']?.toString() ?? traceId;
              final lSpan = lk['spanId']?.toString() ?? '';
              if (lSpan.isNotEmpty) {
                refs.add(
                  BuiSpanReference(
                    lTrace,
                    lSpan,
                    tags: _parseOtlpAttributes(lk['attributes']),
                  ),
                );
              }
            }
          }

          rows.add(
            BuiSpanRow(
              spanId,
              serviceName,
              name,
              parentId: (parentSpanId != null && parentSpanId.isNotEmpty)
                  ? parentSpanId
                  : null,
              traceId: traceId,
              serviceNamespace: serviceNs,
              serviceTags: resourceTags,
              startUs: startUs,
              durationUs: durUs,
              tags: _parseOtlpAttributes(sp['attributes']),
              logs: logs,
              references: refs,
              kind: kind,
              status: status,
              statusMessage: statusMsg,
              libraryName: libName,
              libraryVersion: libVersion,
              traceState: sp['traceState']?.toString(),
            ),
          );
        }
      }
    }
    return BuiTrace.fromSpans(rows);
  }

  final String traceId;
  final List<BuiProcessedSpan> spans;
  final List<String> services;
  final int startUs;
  final int endUs;
  final BuiTraceHeaderMeta header;
  final List<BuiCriticalSection> criticalSections;
  final Set<int> criticalSpanIndices;

  bool get isEmpty => spans.isEmpty;
  int get durationUs => math.max(0, endUs - startUs);

  static int _asInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    if (raw is String) return int.tryParse(raw) ?? 0;
    return 0;
  }

  static BuiSpanKind? _kindFromName(String raw) {
    return switch (raw.toLowerCase()) {
      'internal' => BuiSpanKind.internal,
      'server' => BuiSpanKind.server,
      'client' => BuiSpanKind.client,
      'producer' => BuiSpanKind.producer,
      'consumer' => BuiSpanKind.consumer,
      _ => null,
    };
  }

  static List<BuiSpanTag> _parseJaegerTags(dynamic rawTags) {
    if (rawTags is! List<dynamic>) return const <BuiSpanTag>[];
    final out = <BuiSpanTag>[];
    for (final item in rawTags) {
      if (item is! Map<String, dynamic>) continue;
      final key = item['key']?.toString() ?? '';
      if (key.isEmpty) continue;
      out.add(BuiSpanTag(key, BuiSpanTagValue.fromObject(item['value'])));
    }
    return out;
  }

  static List<BuiSpanTag> _parseOtlpAttributes(dynamic rawAttrs) {
    if (rawAttrs is! List<dynamic>) return const <BuiSpanTag>[];
    final out = <BuiSpanTag>[];
    for (final item in rawAttrs) {
      if (item is! Map<String, dynamic>) continue;
      final key = item['key']?.toString() ?? '';
      final dynamic valObj = item['value'];
      if (key.isEmpty || valObj is! Map<String, dynamic>) continue;
      BuiSpanTagValue tagVal;
      if (valObj.containsKey('stringValue')) {
        tagVal = BuiSpanTagValue.string(
          valObj['stringValue']?.toString() ?? '',
        );
      } else if (valObj.containsKey('intValue')) {
        tagVal = BuiSpanTagValue.number(_asInt(valObj['intValue']).toDouble());
      } else if (valObj.containsKey('doubleValue')) {
        final dynamic dv = valObj['doubleValue'];
        tagVal = BuiSpanTagValue.number(
          dv is num
              ? dv.toDouble()
              : (double.tryParse(dv?.toString() ?? '') ?? 0.0),
        );
      } else if (valObj.containsKey('boolValue')) {
        tagVal = BuiSpanTagValue.boolean(valObj['boolValue'] == true);
      } else {
        tagVal = BuiSpanTagValue.string(valObj.toString());
      }
      out.add(BuiSpanTag(key, tagVal));
    }
    return out;
  }

  /// Backward critical-path walk (`critical_path.rs`).
  static List<BuiCriticalSection> _computeCriticalPath(
    List<BuiProcessedSpan> spans,
  ) {
    if (spans.isEmpty) return const <BuiCriticalSection>[];
    final sections = <BuiCriticalSection>[];

    void walk(int spanIdx, int clipStart, int clipEnd) {
      var cursor = clipEnd;
      final parent = spans[spanIdx];
      while (cursor > clipStart) {
        int? bestChild;
        var bestEnd = clipStart;
        var bestStart = clipStart;
        for (final chIdx in parent.children) {
          final child = spans[chIdx];
          if (child.linkedViaReference) continue;
          final cStart = math.max(clipStart, child.startUs);
          final cEnd = math.min(cursor, child.endUs);
          if (cEnd > cStart && cEnd > bestEnd) {
            bestChild = chIdx;
            bestEnd = cEnd;
            bestStart = cStart;
          }
        }
        if (bestChild == null) {
          sections.add(
            BuiCriticalSection(
              spanIndex: spanIdx,
              startUs: clipStart,
              endUs: cursor,
            ),
          );
          break;
        }
        if (bestEnd < cursor) {
          sections.add(
            BuiCriticalSection(
              spanIndex: spanIdx,
              startUs: bestEnd,
              endUs: cursor,
            ),
          );
        }
        walk(bestChild, bestStart, bestEnd);
        cursor = bestStart;
      }
    }

    final root = spans.first;
    walk(0, root.startUs, root.endUs);
    return sections;
  }
}

// ============================================================================
// Filters, Bar Labels & Actions (`traces/filter.rs` & `traces/mod.rs`)
// ============================================================================

/// Filter comparison operator (`FilterOp` in `traces/filter.rs`).
enum BuiSpanFilterOp {
  eq('='),
  notEq('!='),
  contains('~'),
  notContains('!~'),
  gt('>'),
  ge('>='),
  lt('<'),
  le('<=');

  const BuiSpanFilterOp(this.symbol);

  final String symbol;
}

/// Filter target field (`FilterKey` in `traces/filter.rs`).
@immutable
class BuiSpanFilterKey {
  const BuiSpanFilterKey.service()
    : _kind = _FilterKeyKind.service,
      tagName = null;

  const BuiSpanFilterKey.spanName()
    : _kind = _FilterKeyKind.spanName,
      tagName = null;

  const BuiSpanFilterKey.duration()
    : _kind = _FilterKeyKind.duration,
      tagName = null;

  const BuiSpanFilterKey.text() : _kind = _FilterKeyKind.text, tagName = null;

  const BuiSpanFilterKey.tag(String this.tagName) : _kind = _FilterKeyKind.tag;

  final _FilterKeyKind _kind;
  final String? tagName;

  String get label => switch (_kind) {
    _FilterKeyKind.service => 'service',
    _FilterKeyKind.spanName => 'operation',
    _FilterKeyKind.duration => 'duration',
    _FilterKeyKind.text => 'text',
    _FilterKeyKind.tag => tagName ?? 'tag',
  };
}

enum _FilterKeyKind { service, spanName, duration, text, tag }

/// Single filter clause inside [BuiSpanFilters].
@immutable
class BuiSpanFilter {
  const BuiSpanFilter(this.key, this.op, this.value);

  final BuiSpanFilterKey key;
  final BuiSpanFilterOp op;
  final String value;

  String get summary => key._kind == _FilterKeyKind.text
      ? '"$value"'
      : '${key.label} ${op.symbol} $value';
}

/// Composable trace filter configuration (`SpanFilters` in `traces/filter.rs`).
@immutable
class BuiSpanFilters {
  const BuiSpanFilters({
    this.clauses = const <BuiSpanFilter>[],
    this.matchesOnly = false,
    this.criticalPathOnly = false,
  });

  final List<BuiSpanFilter> clauses;
  final bool matchesOnly;
  final bool criticalPathOnly;

  bool get isActive => clauses.isNotEmpty || criticalPathOnly;

  BuiSpanFilters withService(BuiSpanFilterOp op, String value) =>
      BuiSpanFilters(
        clauses: <BuiSpanFilter>[
          ...clauses,
          BuiSpanFilter(const BuiSpanFilterKey.service(), op, value),
        ],
        matchesOnly: matchesOnly,
        criticalPathOnly: criticalPathOnly,
      );

  BuiSpanFilters withSpanName(BuiSpanFilterOp op, String value) =>
      BuiSpanFilters(
        clauses: <BuiSpanFilter>[
          ...clauses,
          BuiSpanFilter(const BuiSpanFilterKey.spanName(), op, value),
        ],
        matchesOnly: matchesOnly,
        criticalPathOnly: criticalPathOnly,
      );

  BuiSpanFilters withDuration(BuiSpanFilterOp op, String durationText) =>
      BuiSpanFilters(
        clauses: <BuiSpanFilter>[
          ...clauses,
          BuiSpanFilter(const BuiSpanFilterKey.duration(), op, durationText),
        ],
        matchesOnly: matchesOnly,
        criticalPathOnly: criticalPathOnly,
      );

  BuiSpanFilters withTag(String key, BuiSpanFilterOp op, String value) =>
      BuiSpanFilters(
        clauses: <BuiSpanFilter>[
          ...clauses,
          BuiSpanFilter(BuiSpanFilterKey.tag(key), op, value),
        ],
        matchesOnly: matchesOnly,
        criticalPathOnly: criticalPathOnly,
      );

  BuiSpanFilters withText(String query) => BuiSpanFilters(
    clauses: <BuiSpanFilter>[
      ...clauses,
      BuiSpanFilter(
        const BuiSpanFilterKey.text(),
        BuiSpanFilterOp.contains,
        query,
      ),
    ],
    matchesOnly: matchesOnly,
    criticalPathOnly: criticalPathOnly,
  );

  BuiSpanFilters withMatchesOnly(bool enabled) => BuiSpanFilters(
    clauses: clauses,
    matchesOnly: enabled,
    criticalPathOnly: criticalPathOnly,
  );

  BuiSpanFilters withCriticalPathOnly(bool enabled) => BuiSpanFilters(
    clauses: clauses,
    matchesOnly: matchesOnly,
    criticalPathOnly: enabled,
  );

  bool matchesSpan(BuiProcessedSpan span, BuiTrace trace) {
    if (criticalPathOnly && !trace.criticalSpanIndices.contains(span.index)) {
      return false;
    }
    for (final clause in clauses) {
      if (!_evalClause(clause, span)) return false;
    }
    return true;
  }

  static bool _evalClause(BuiSpanFilter clause, BuiProcessedSpan span) {
    switch (clause.key._kind) {
      case _FilterKeyKind.service:
        return _cmpString(span.service, clause.op, clause.value);
      case _FilterKeyKind.spanName:
        return _cmpString(span.operation, clause.op, clause.value);
      case _FilterKeyKind.duration:
        final targetUs = _parseDurationUs(clause.value);
        if (targetUs == null) return true;
        return _cmpNumber(span.durationUs.toDouble(), clause.op, targetUs);
      case _FilterKeyKind.tag:
        final key = clause.key.tagName ?? '';
        final actual = key == 'status'
            ? span.status.label
            : (span.tagText(key) ?? '');
        return _cmpString(actual, clause.op, clause.value);
      case _FilterKeyKind.text:
        final tokens = clause.value
            .toLowerCase()
            .split(RegExp(r'\s+'))
            .where((String s) => s.isNotEmpty)
            .toList(growable: false);
        if (tokens.isEmpty) return true;
        final haystack = StringBuffer()
          ..write(span.service.toLowerCase())
          ..write(' ')
          ..write(span.operation.toLowerCase())
          ..write(' ')
          ..write(span.status.label)
          ..write(' ')
          ..write((span.statusMessage ?? '').toLowerCase());
        for (final t in span.tags) {
          haystack
            ..write(' ')
            ..write(t.key.toLowerCase())
            ..write(' ')
            ..write(t.value.displayText.toLowerCase());
        }
        final full = haystack.toString();
        // Match any search word when space-separated (`"redis postgres"` in gallery).
        return tokens.any(full.contains);
    }
  }

  static bool _cmpString(String actual, BuiSpanFilterOp op, String expected) {
    final a = actual.toLowerCase();
    final b = expected.toLowerCase();
    return switch (op) {
      BuiSpanFilterOp.eq => a == b,
      BuiSpanFilterOp.notEq => a != b,
      BuiSpanFilterOp.contains => a.contains(b),
      BuiSpanFilterOp.notContains => !a.contains(b),
      _ => a.compareTo(b) >= 0,
    };
  }

  static bool _cmpNumber(double actual, BuiSpanFilterOp op, double expected) {
    return switch (op) {
      BuiSpanFilterOp.eq => (actual - expected).abs() < 1e-6,
      BuiSpanFilterOp.notEq => (actual - expected).abs() >= 1e-6,
      BuiSpanFilterOp.gt => actual > expected,
      BuiSpanFilterOp.ge => actual >= expected,
      BuiSpanFilterOp.lt => actual < expected,
      BuiSpanFilterOp.le => actual <= expected,
      _ => actual >= expected,
    };
  }

  static double? _parseDurationUs(String raw) {
    final s = raw.trim().toLowerCase();
    if (s.isEmpty) return null;
    final match = RegExp(
      r'^([0-9]+(?:\.[0-9]+)?)\s*(ns|us|µs|ms|s|m)?$',
    ).firstMatch(s);
    if (match == null) return null;
    final numVal = double.tryParse(match.group(1) ?? '');
    if (numVal == null) return null;
    final unit = match.group(2) ?? 'ms';
    return switch (unit) {
      'ns' => numVal / 1000.0,
      'us' || 'µs' => numVal,
      'ms' => numVal * 1000.0,
      's' => numVal * 1e6,
      'm' => numVal * 6e7,
      _ => numVal * 1000.0,
    };
  }
}

/// Label format displayed beside each span's bar (`SpanBarLabel` in `traces/mod.rs`).
@immutable
class BuiSpanBarLabel {
  const BuiSpanBarLabel.duration()
    : _mode = _BarLabelMode.duration,
      tagKey = null;

  const BuiSpanBarLabel.percent()
    : _mode = _BarLabelMode.percent,
      tagKey = null;

  const BuiSpanBarLabel.none() : _mode = _BarLabelMode.none, tagKey = null;

  const BuiSpanBarLabel.tag(String this.tagKey) : _mode = _BarLabelMode.tag;

  final _BarLabelMode _mode;
  final String? tagKey;

  String resolve(BuiProcessedSpan span, int traceDurationUs) {
    return switch (_mode) {
      _BarLabelMode.duration => BuiChartFormat.microseconds(
        span.durationUs.toDouble(),
      ),
      _BarLabelMode.percent =>
        traceDurationUs > 0
            ? '${BuiChartFormat.fixed(span.durationUs / traceDurationUs * 100.0, 1)}%'
            : '',
      _BarLabelMode.none => '',
      _BarLabelMode.tag => span.tagText(tagKey ?? '') ?? '',
    };
  }
}

enum _BarLabelMode { duration, percent, none, tag }

/// Selected span metadata passed to [BuiSpanAction] and `onSelectSpan`.
@immutable
class BuiSelectedSpan {
  const BuiSelectedSpan({
    required this.traceId,
    required this.spanId,
    required this.service,
    required this.operation,
    required this.startUs,
    required this.durationUs,
    required this.tags,
  });

  final String traceId;
  final String spanId;
  final String service;
  final String operation;
  final int startUs;
  final int durationUs;
  final List<BuiSpanTag> tags;
}

/// Custom action button shown inside expanded span detail cards (`SpanAction`).
@immutable
class BuiSpanAction {
  const BuiSpanAction({required this.label, required this.onRun});

  final String label;
  final void Function(BuiSelectedSpan selected) onRun;
}

// ============================================================================
// BuiTraces Widget (`#14` `traces`)
// ============================================================================

/// Distributed request trace waterfall with minimap, critical path, tag/text
/// filtering, and expandable span inspection (`Traces` in `src/traces/`).
class BuiTraces extends StatefulWidget {
  const BuiTraces({
    super.key,
    this.data,
    this.listenableData,
    this.hideHeaderDetails = false,
    this.filters = const BuiSpanFilters(),
    this.focusedSpan,
    this.barLabel = const BuiSpanBarLabel.duration(),
    this.nameColumn = 0.4,
    this.shareLink,
    this.actions = const <BuiSpanAction>[],
    this.onSelectSpan,
    this.semanticLabel = 'Traces',
  });

  final BuiTrace? data;
  final ValueListenable<BuiTrace>? listenableData;
  final bool hideHeaderDetails;
  final BuiSpanFilters filters;
  final String? focusedSpan;
  final BuiSpanBarLabel barLabel;
  final double nameColumn;
  final String Function(String traceId, String spanId)? shareLink;
  final List<BuiSpanAction> actions;
  final ValueChanged<BuiSelectedSpan>? onSelectSpan;
  final String semanticLabel;

  @override
  State<BuiTraces> createState() => _BuiTracesState();
}

class _BuiTracesState extends State<BuiTraces> {
  late BuiSpanFilters _filters = widget.filters;
  late double _nameColFraction = widget.nameColumn.clamp(0.18, 0.65);

  final Set<String> _collapsedSpanIds = <String>{};
  final Set<String> _expandedDetailIds = <String>{};
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  bool _overviewOpen = true;
  (double, double) _windowFrac = (0.0, 1.0);
  double? _dragStartFrac;
  double? _dragCurrentFrac;
  int _activeMatchCursor = 0;
  int? _hoveredSpanIndex;
  Offset? _hoverLocalPos;
  Size _viewportSize = Size.zero;
  String? _copiedFeedbackSpanId;

  BuiTrace get _effectiveTrace =>
      widget.listenableData?.value ?? widget.data ?? const BuiTrace.empty();

  @override
  void initState() {
    super.initState();
    widget.listenableData?.addListener(_onDataChanged);
    _applyInitialFocus();
  }

  @override
  void didUpdateWidget(BuiTraces oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenableData != widget.listenableData) {
      oldWidget.listenableData?.removeListener(_onDataChanged);
      widget.listenableData?.addListener(_onDataChanged);
    }
    if (oldWidget.filters != widget.filters) {
      _filters = widget.filters;
    }
    if (oldWidget.nameColumn != widget.nameColumn) {
      _nameColFraction = widget.nameColumn.clamp(0.18, 0.65);
    }
    if (oldWidget.focusedSpan != widget.focusedSpan) {
      _applyInitialFocus();
    }
  }

  @override
  void dispose() {
    widget.listenableData?.removeListener(_onDataChanged);
    _scrollController.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  void _applyInitialFocus() {
    final target = widget.focusedSpan;
    if (target == null || target.isEmpty) return;
    _expandedDetailIds.add(target);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToSpanId(target);
    });
  }

  void _scrollToSpanId(String spanId) {
    final trace = _effectiveTrace;
    if (trace.isEmpty || !_scrollController.hasClients) return;
    final visible = _computeVisibleRows(trace).rows;
    final rowIdx = visible.indexWhere(
      (BuiProcessedSpan s) => s.spanId == spanId,
    );
    if (rowIdx < 0) return;
    final targetOffset = (rowIdx * 26.0).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    _scrollController.jumpTo(targetOffset);
  }

  List<Color> _serviceColors(BuiTrace trace, BuiChartColors chartColors) {
    final palette = chartColors.palette;
    if (palette.isEmpty) {
      return List<Color>.filled(trace.services.length, chartColors.fallback);
    }
    final out = <Color>[];
    Color? prev;
    for (final svc in trace.services) {
      var h = 0;
      for (var i = 0; i < svc.length; i++) {
        h = (31 * h + svc.codeUnitAt(i)) & 0x7FFFFFFF;
      }
      var idx = h % palette.length;
      var chosen = palette[idx];
      if (prev != null && palette.length > 1) {
        final l1 = BuiChartColorMath.luminance(prev) + 0.05;
        final l2 = BuiChartColorMath.luminance(chosen) + 0.05;
        final ratio = math.max(l1, l2) / math.min(l1, l2);
        if (ratio < 1.35) {
          idx = (idx + 1) % palette.length;
          chosen = palette[idx];
        }
      }
      out.add(chosen);
      prev = chosen;
    }
    return out;
  }

  ({List<BuiProcessedSpan> rows, List<bool> matches, List<int> matchedIndices})
  _computeVisibleRows(BuiTrace trace) {
    final matches = List<bool>.generate(
      trace.spans.length,
      (int i) => _filters.matchesSpan(trace.spans[i], trace),
      growable: false,
    );
    final matchedIndices = <int>[
      for (var i = 0; i < matches.length; i++)
        if (matches[i]) i,
    ];

    final hiddenSubtreeDepth = <int>[];
    final rows = <BuiProcessedSpan>[];
    int? collapsedAncestorDepth;

    for (final span in trace.spans) {
      if (collapsedAncestorDepth != null) {
        if (span.depth > collapsedAncestorDepth) {
          continue;
        }
        collapsedAncestorDepth = null;
      }
      if (_filters.matchesOnly && _filters.isActive && !matches[span.index]) {
        continue;
      }
      rows.add(span);
      if (_collapsedSpanIds.contains(span.spanId)) {
        collapsedAncestorDepth = span.depth;
        hiddenSubtreeDepth.add(span.index);
      }
    }
    return (rows: rows, matches: matches, matchedIndices: matchedIndices);
  }

  bool get _isZoomed =>
      _windowFrac.$1 > 1e-4 || (_windowFrac.$2 - 1.0).abs() > 1e-4;

  void _resetWindow() {
    setState(() {
      _windowFrac = (0.0, 1.0);
      _dragStartFrac = null;
      _dragCurrentFrac = null;
    });
  }

  void _commitDragZoom() {
    final a = _dragStartFrac;
    final b = _dragCurrentFrac;
    _dragStartFrac = null;
    _dragCurrentFrac = null;
    if (a == null || b == null) {
      setState(() {});
      return;
    }
    final lo = math.min(a, b).clamp(0.0, 1.0);
    final hi = math.max(a, b).clamp(0.0, 1.0);
    if (hi - lo >= 0.015) {
      final span = _windowFrac.$2 - _windowFrac.$1;
      setState(() {
        _windowFrac = (_windowFrac.$1 + lo * span, _windowFrac.$1 + hi * span);
      });
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final trace = _effectiveTrace;
    if (trace.isEmpty) {
      return BuiChartSemantics.wrapChart(
        context: context,
        chartLabel: widget.semanticLabel,
        summaryValue: 'Empty trace',
        child: const BuiChartEmptyState(message: 'No data found in response'),
      );
    }

    final chartTheme = BuiChartTheme.of(context);
    final scale = chartTheme.metrics.scale;
    final svcColors = _serviceColors(trace, chartTheme.colors);
    final computed = _computeVisibleRows(trace);
    final root = trace.spans.first;

    BuiProcessedSpan? alertSpan;
    for (final s in trace.spans) {
      if (s.status == BuiSpanStatus.error) {
        alertSpan = s;
        break;
      }
    }
    if (alertSpan == null) {
      for (final s in trace.spans) {
        if (s.isError) {
          alertSpan = s;
          break;
        }
      }
    }
    alertSpan ??= trace.spans.cast<BuiProcessedSpan?>().firstWhere(
      (BuiProcessedSpan? s) => s!.warnings.isNotEmpty,
      orElse: () => null,
    );

    return BuiChartSemantics.wrapChart(
      context: context,
      chartLabel: widget.semanticLabel,
      summaryValue:
          '${root.service} ${root.operation}, ${trace.spans.length} spans across ${trace.services.length} services, duration ${BuiChartFormat.microseconds(trace.durationUs.toDouble())}',
      onResetZoom: _isZoomed ? _resetWindow : null,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          _viewportSize = Size(
            constraints.maxWidth.isFinite ? constraints.maxWidth : 800.0,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 520.0,
          );
          final totalW = _viewportSize.width;
          final innerW = math.max(0.0, totalW - 2.0);
          final maxNameW = math.max(0.0, innerW - 6.0 * scale);
          final rawNameW = (totalW * _nameColFraction)
              .clamp(
                math.min(110.0 * scale, maxNameW),
                math.max(
                  math.min(120.0 * scale, maxNameW),
                  totalW - 120.0 * scale,
                ),
              )
              .toDouble();
          final nameW = rawNameW >= 48.0 * scale
              ? rawNameW.clamp(0.0, maxNameW).toDouble()
              : 0.0;
          final timelineW = math.max(1.0, innerW - nameW);

          return DecoratedBox(
            decoration: BoxDecoration(
              color: chartTheme.frame.background,
              border: Border.all(color: chartTheme.frame.border),
              borderRadius: BorderRadius.circular(4.0 * scale),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildTitleRow(trace, root, svcColors, chartTheme),
                    if (!widget.hideHeaderDetails) ...<Widget>[
                      if (alertSpan != null)
                        _buildAlertBanner(alertSpan, chartTheme),
                      _buildMetaRow(trace, chartTheme),
                      if (_overviewOpen)
                        _buildOverviewMinimap(trace, svcColors, chartTheme),
                      _buildFilterBar(
                        trace,
                        computed.matchedIndices,
                        chartTheme,
                      ),
                    ],
                    _buildRulerRow(trace, nameW, timelineW, chartTheme),
                    Expanded(
                      child: ListView.builder(
                        controller: _scrollController,
                        itemCount: computed.rows.length,
                        itemBuilder: (BuildContext context, int rowIdx) {
                          final span = computed.rows[rowIdx];
                          return _buildSpanRowAndDetails(
                            trace: trace,
                            span: span,
                            matched: computed.matches[span.index],
                            filterActive: _filters.isActive,
                            nameW: nameW,
                            timelineW: timelineW,
                            svcColors: svcColors,
                            chartTheme: chartTheme,
                          );
                        },
                      ),
                    ),
                  ],
                ),
                if (_hoveredSpanIndex != null && _hoverLocalPos != null)
                  _buildHoverTooltip(
                    trace,
                    trace.spans[_hoveredSpanIndex!],
                    svcColors,
                    chartTheme,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTitleRow(
    BuiTrace trace,
    BuiProcessedSpan root,
    List<Color> svcColors,
    BuiChartTheme chartTheme,
  ) {
    final scale = chartTheme.metrics.scale;
    final rootColor = svcColors[root.serviceIndex];
    final status = trace.header.statusCode;
    final statusColor = (status != null && status >= 500)
        ? chartTheme.frame.danger
        : (status != null && status >= 400)
        ? chartTheme.frame.warning
        : chartTheme.frame.success;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 8.0 * scale,
        vertical: 5.0 * scale,
      ),
      decoration: BoxDecoration(
        color: chartTheme.frame.secondary.withValues(alpha: 0.45),
        border: Border(bottom: BorderSide(color: chartTheme.frame.border)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 8.0 * scale,
            height: 8.0 * scale,
            decoration: BoxDecoration(color: rootColor, shape: BoxShape.circle),
          ),
          SizedBox(width: 6.0 * scale),
          Text(
            root.service,
            style: BuiTypography.style(
              metrics: chartTheme.metrics,
              color: chartTheme.frame.foreground,
              bold: true,
              fontSizeOverride: 11.5 * scale,
            ),
          ),
          SizedBox(width: 6.0 * scale),
          Expanded(
            child: Text(
              root.operation,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BuiTypography.style(
                metrics: chartTheme.metrics,
                color: chartTheme.frame.mutedForeground,
                fontSizeOverride: 11.5 * scale,
              ),
            ),
          ),
          if (trace.header.method != null) ...<Widget>[
            _TraceBadge(
              text: trace.header.method!,
              color: chartTheme.frame.info,
              chartTheme: chartTheme,
            ),
            SizedBox(width: 4.0 * scale),
          ],
          if (status != null) ...<Widget>[
            _TraceBadge(
              text: '$status',
              color: statusColor,
              chartTheme: chartTheme,
            ),
            SizedBox(width: 6.0 * scale),
          ],
          Text(
            BuiChartFormat.microseconds(trace.durationUs.toDouble()),
            style: BuiTypography.style(
              metrics: chartTheme.metrics,
              color: chartTheme.frame.foreground,
              bold: true,
              fontSizeOverride: 11.5 * scale,
            ),
          ),
          if (!widget.hideHeaderDetails) ...<Widget>[
            SizedBox(width: 6.0 * scale),
            _TracePillButton(
              label: _overviewOpen ? 'Hide map' : 'Overview',
              active: _overviewOpen,
              chartTheme: chartTheme,
              onTap: () => setState(() => _overviewOpen = !_overviewOpen),
            ),
          ],
          if (_isZoomed) ...<Widget>[
            SizedBox(width: 6.0 * scale),
            _TracePillButton(
              label: 'Reset selection',
              active: true,
              chartTheme: chartTheme,
              onTap: _resetWindow,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAlertBanner(
    BuiProcessedSpan alertSpan,
    BuiChartTheme chartTheme,
  ) {
    final scale = chartTheme.metrics.scale;
    final isErr = alertSpan.isError;
    final tint = isErr ? chartTheme.frame.danger : chartTheme.frame.warning;
    final msg = isErr
        ? (alertSpan.statusMessage ??
              alertSpan.tagText('exception.message') ??
              'Error in ${alertSpan.service} · ${alertSpan.operation}')
        : alertSpan.warnings.first;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 8.0 * scale,
        vertical: 4.0 * scale,
      ),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        border: Border(bottom: BorderSide(color: chartTheme.frame.border)),
      ),
      child: Row(
        children: <Widget>[
          BuiChartControlIcon(
            name: isErr
                ? BuiChartControlIconName.circleAlert
                : BuiChartControlIconName.triangleAlert,
            color: tint,
            size: 13.0 * scale,
          ),
          SizedBox(width: 6.0 * scale),
          Expanded(
            child: Text(
              '${alertSpan.service}: $msg',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BuiTypography.style(
                metrics: chartTheme.metrics,
                color: chartTheme.frame.foreground,
                fontSizeOverride: 10.5 * scale,
              ),
            ),
          ),
          _TracePillButton(
            label: 'Go to span',
            chartTheme: chartTheme,
            onTap: () {
              setState(() {
                _expandedDetailIds.add(alertSpan.spanId);
              });
              _scrollToSpanId(alertSpan.spanId);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMetaRow(BuiTrace trace, BuiChartTheme chartTheme) {
    final scale = chartTheme.metrics.scale;
    final startStr = BuiChartTime.full(trace.startUs / 1000.0);
    final items = <(String, String)>[
      if (trace.traceId.isNotEmpty) ('Trace ID', trace.traceId),
      ('Start', startStr),
      ('Duration', BuiChartFormat.microseconds(trace.durationUs.toDouble())),
      ('Services', '${trace.services.length}'),
      ('Spans', '${trace.spans.length}'),
    ];
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 8.0 * scale,
        vertical: 3.5 * scale,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: chartTheme.frame.border)),
      ),
      child: Wrap(
        spacing: 14.0 * scale,
        runSpacing: 2.0 * scale,
        children: <Widget>[
          for (final (k, v) in items)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '$k: ',
                  style: BuiTypography.style(
                    metrics: chartTheme.metrics,
                    color: chartTheme.frame.mutedForeground,
                    fontSizeOverride: 10.0 * scale,
                  ),
                ),
                Text(
                  v,
                  style: BuiTypography.style(
                    metrics: chartTheme.metrics,
                    color: chartTheme.frame.foreground,
                    fontSizeOverride: 10.0 * scale,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildOverviewMinimap(
    BuiTrace trace,
    List<Color> svcColors,
    BuiChartTheme chartTheme,
  ) {
    final scale = chartTheme.metrics.scale;
    return SizedBox(
      height: 36.0 * scale,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          final w = math.max(1.0, box.maxWidth);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (DragStartDetails d) {
              final f = (d.localPosition.dx / w).clamp(0.0, 1.0);
              setState(() {
                _dragStartFrac = f;
                _dragCurrentFrac = f;
              });
            },
            onHorizontalDragUpdate: (DragUpdateDetails d) {
              setState(() {
                _dragCurrentFrac = (d.localPosition.dx / w).clamp(0.0, 1.0);
              });
            },
            onHorizontalDragEnd: (_) {
              final a = _dragStartFrac;
              final b = _dragCurrentFrac;
              _dragStartFrac = null;
              _dragCurrentFrac = null;
              if (a != null && b != null && (b - a).abs() >= 0.015) {
                setState(() {
                  _windowFrac = (math.min(a, b), math.max(a, b));
                });
              } else {
                setState(() {});
              }
            },
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: chartTheme.frame.border),
                ),
              ),
              child: CustomPaint(
                size: Size(w, 36.0 * scale),
                painter: _TraceMinimapPainter(
                  trace: trace,
                  serviceColors: svcColors,
                  windowFrac: _windowFrac,
                  dragStart: _dragStartFrac,
                  dragCurrent: _dragCurrentFrac,
                  chartTheme: chartTheme,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterBar(
    BuiTrace trace,
    List<int> matchedIndices,
    BuiChartTheme chartTheme,
  ) {
    final scale = chartTheme.metrics.scale;
    final errorsActive = _filters.clauses.any(
      (BuiSpanFilter c) =>
          c.key._kind == _FilterKeyKind.tag &&
          c.key.tagName == 'status' &&
          c.value == 'error',
    );
    final style = BuiTypography.style(
      metrics: chartTheme.metrics,
      color: chartTheme.frame.foreground,
      fontSizeOverride: 10.5 * scale,
    );

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 8.0 * scale,
        vertical: 4.0 * scale,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: chartTheme.frame.border)),
      ),
      child: Wrap(
        spacing: 6.0 * scale,
        runSpacing: 4.0 * scale,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 150.0 * scale,
            height: 22.0 * scale,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: chartTheme.frame.secondary,
                borderRadius: BorderRadius.circular(4.0 * scale),
                border: Border.all(color: chartTheme.frame.border),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 6.0 * scale),
                child: Row(
                  children: <Widget>[
                    BuiChartControlIcon(
                      name: BuiChartControlIconName.search,
                      color: chartTheme.frame.mutedForeground,
                      size: 11.0 * scale,
                    ),
                    SizedBox(width: 4.0 * scale),
                    Expanded(
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: <Widget>[
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _searchCtrl,
                            builder:
                                (BuildContext context, TextEditingValue v, _) {
                                  if (v.text.isNotEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return IgnorePointer(
                                    child: Text(
                                      'Filter spans…',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: style.copyWith(
                                        color: chartTheme.frame.mutedForeground,
                                      ),
                                    ),
                                  );
                                },
                          ),
                          EditableText(
                            controller: _searchCtrl,
                            focusNode: _searchFocus,
                            style: style,
                            cursorColor: chartTheme.frame.primary,
                            backgroundCursorColor: chartTheme.frame.muted,
                            onSubmitted: (String val) {
                              final trimmed = val.trim();
                              if (trimmed.isEmpty) return;
                              setState(() {
                                _filters = _filters.withText(trimmed);
                                _searchCtrl.clear();
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _TracePillButton(
            label: 'Critical path',
            active: _filters.criticalPathOnly,
            chartTheme: chartTheme,
            onTap: () => setState(() {
              _filters = _filters.withCriticalPathOnly(
                !_filters.criticalPathOnly,
              );
            }),
          ),
          _TracePillButton(
            label: 'Errors',
            active: errorsActive,
            chartTheme: chartTheme,
            onTap: () => setState(() {
              if (errorsActive) {
                _filters = BuiSpanFilters(
                  clauses: <BuiSpanFilter>[
                    for (final c in _filters.clauses)
                      if (!(c.key._kind == _FilterKeyKind.tag &&
                          c.key.tagName == 'status' &&
                          c.value == 'error'))
                        c,
                  ],
                  matchesOnly: _filters.matchesOnly,
                  criticalPathOnly: _filters.criticalPathOnly,
                );
              } else {
                _filters = _filters.withTag(
                  'status',
                  BuiSpanFilterOp.eq,
                  'error',
                );
              }
            }),
          ),
          _TracePillButton(
            label: _filters.matchesOnly ? 'Show all spans' : 'Matches only',
            active: _filters.matchesOnly,
            chartTheme: chartTheme,
            onTap: () => setState(() {
              _filters = _filters.withMatchesOnly(!_filters.matchesOnly);
            }),
          ),
          for (var i = 0; i < _filters.clauses.length; i++)
            _TracePillButton(
              label: '${_filters.clauses[i].summary} ×',
              active: true,
              chartTheme: chartTheme,
              onTap: () => setState(() {
                final next = List<BuiSpanFilter>.of(_filters.clauses)
                  ..removeAt(i);
                _filters = BuiSpanFilters(
                  clauses: next,
                  matchesOnly: _filters.matchesOnly,
                  criticalPathOnly: _filters.criticalPathOnly,
                );
              }),
            ),
          if (_filters.isActive) ...<Widget>[
            Text(
              '${matchedIndices.length} matches',
              style: style.copyWith(color: chartTheme.frame.mutedForeground),
            ),
            if (matchedIndices.isNotEmpty) ...<Widget>[
              _TraceIconButton(
                label: 'Previous match',
                icon: BuiChartControlIconName.chevronUp,
                chartTheme: chartTheme,
                onTap: () {
                  setState(() {
                    _activeMatchCursor =
                        (_activeMatchCursor - 1) % matchedIndices.length;
                    if (_activeMatchCursor < 0) {
                      _activeMatchCursor += matchedIndices.length;
                    }
                  });
                  final target =
                      trace.spans[matchedIndices[_activeMatchCursor]];
                  _scrollToSpanId(target.spanId);
                },
              ),
              _TraceIconButton(
                label: 'Next match',
                icon: BuiChartControlIconName.chevronDown,
                chartTheme: chartTheme,
                onTap: () {
                  setState(() {
                    _activeMatchCursor =
                        (_activeMatchCursor + 1) % matchedIndices.length;
                  });
                  final target =
                      trace.spans[matchedIndices[_activeMatchCursor]];
                  _scrollToSpanId(target.spanId);
                },
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildRulerRow(
    BuiTrace trace,
    double nameW,
    double timelineW,
    BuiChartTheme chartTheme,
  ) {
    final scale = chartTheme.metrics.scale;
    final winSpanUs = trace.durationUs * (_windowFrac.$2 - _windowFrac.$1);
    final winStartOffsetUs = trace.durationUs * _windowFrac.$1;

    return Container(
      height: 22.0 * scale,
      decoration: BoxDecoration(
        color: chartTheme.frame.secondary.withValues(alpha: 0.28),
        border: Border(bottom: BorderSide(color: chartTheme.frame.border)),
      ),
      child: Row(
        children: <Widget>[
          if (nameW > 0.0) ...<Widget>[
            SizedBox(
              width: nameW,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 6.0 * scale),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Service & Operation',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BuiTypography.style(
                          metrics: chartTheme.metrics,
                          color: chartTheme.frame.mutedForeground,
                          bold: true,
                          fontSizeOverride: 10.0 * scale,
                        ),
                      ),
                    ),
                    _TraceIconButton(
                      label: 'Expand all spans',
                      icon: BuiChartControlIconName.plus,
                      chartTheme: chartTheme,
                      onTap: () => setState(_collapsedSpanIds.clear),
                    ),
                    SizedBox(width: 3.0 * scale),
                    _TraceIconButton(
                      label: 'Collapse all spans',
                      icon: BuiChartControlIconName.minus,
                      chartTheme: chartTheme,
                      onTap: () => setState(() {
                        for (final s in trace.spans) {
                          if (s.children.isNotEmpty) {
                            _collapsedSpanIds.add(s.spanId);
                          }
                        }
                      }),
                    ),
                  ],
                ),
              ),
            ),
            MouseRegion(
              cursor: SystemMouseCursors.resizeColumn,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (DragUpdateDetails d) {
                  if (_viewportSize.width <= 0) return;
                  setState(() {
                    _nameColFraction =
                        (_nameColFraction + d.delta.dx / _viewportSize.width)
                            .clamp(0.18, 0.65);
                  });
                },
                child: Container(
                  width: 5.0 * scale,
                  color: chartTheme.frame.border,
                ),
              ),
            ),
          ],
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (DragStartDetails d) {
                final f = (d.localPosition.dx / timelineW).clamp(0.0, 1.0);
                setState(() {
                  _dragStartFrac = f;
                  _dragCurrentFrac = f;
                });
              },
              onHorizontalDragUpdate: (DragUpdateDetails d) {
                setState(() {
                  _dragCurrentFrac = (d.localPosition.dx / timelineW).clamp(
                    0.0,
                    1.0,
                  );
                });
              },
              onHorizontalDragEnd: (_) => _commitDragZoom(),
              child: CustomPaint(
                size: Size(timelineW, 22.0 * scale),
                painter: _TraceRulerPainter(
                  startOffsetUs: winStartOffsetUs,
                  spanUs: winSpanUs,
                  dragStart: _dragStartFrac,
                  dragCurrent: _dragCurrentFrac,
                  chartTheme: chartTheme,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpanRowAndDetails({
    required BuiTrace trace,
    required BuiProcessedSpan span,
    required bool matched,
    required bool filterActive,
    required double nameW,
    required double timelineW,
    required List<Color> svcColors,
    required BuiChartTheme chartTheme,
  }) {
    final scale = chartTheme.metrics.scale;
    final svcColor = svcColors[span.serviceIndex];
    final isExpanded = _expandedDetailIds.contains(span.spanId);
    final isCollapsed = _collapsedSpanIds.contains(span.spanId);
    final dimmed = filterActive && !matched;
    final indent = math.min(span.depth * 11.0 * scale, nameW * 0.45);
    final barText = widget.barLabel.resolve(span, trace.durationUs);

    final rowWidget = Semantics(
      button: true,
      selected: isExpanded,
      label:
          'Span ${span.service} ${span.operation}, ${BuiChartFormat.microseconds(span.durationUs.toDouble())}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onHover: (PointerHoverEvent e) {
          setState(() {
            _hoveredSpanIndex = span.index;
            _hoverLocalPos = e.position;
          });
        },
        onExit: (_) {
          if (_hoveredSpanIndex == span.index) {
            setState(() {
              _hoveredSpanIndex = null;
              _hoverLocalPos = null;
            });
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            setState(() {
              if (!_expandedDetailIds.remove(span.spanId)) {
                _expandedDetailIds.add(span.spanId);
              }
            });
            widget.onSelectSpan?.call(_toSelected(span));
          },
          child: Opacity(
            opacity: dimmed ? 0.36 : 1.0,
            child: Container(
              height: 24.0 * scale,
              decoration: BoxDecoration(
                color: isExpanded
                    ? chartTheme.frame.accent.withValues(alpha: 0.5)
                    : (_hoveredSpanIndex == span.index
                          ? chartTheme.frame.accent.withValues(alpha: 0.25)
                          : null),
                border: Border(
                  bottom: BorderSide(
                    color: chartTheme.frame.border.withValues(alpha: 0.45),
                  ),
                ),
              ),
              child: Row(
                children: <Widget>[
                  if (nameW > 0.0)
                    SizedBox(
                      width: nameW,
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: 6.0 * scale + indent,
                          right: 4.0 * scale,
                        ),
                        child: Row(
                          children: <Widget>[
                            if (span.children.isNotEmpty)
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() {
                                  if (!_collapsedSpanIds.remove(span.spanId)) {
                                    _collapsedSpanIds.add(span.spanId);
                                  }
                                }),
                                child: Padding(
                                  padding: EdgeInsets.only(right: 3.0 * scale),
                                  child: BuiChartControlIcon(
                                    name: isCollapsed
                                        ? BuiChartControlIconName.chevronRight
                                        : BuiChartControlIconName.chevronDown,
                                    color: chartTheme.frame.mutedForeground,
                                    size: 11.0 * scale,
                                  ),
                                ),
                              )
                            else
                              SizedBox(width: 14.0 * scale),
                            Container(
                              width: 3.0 * scale,
                              height: 13.0 * scale,
                              decoration: BoxDecoration(
                                color: span.isError
                                    ? (span.errorColor ??
                                          chartTheme.frame.danger)
                                    : svcColor,
                                borderRadius: BorderRadius.circular(
                                  1.5 * scale,
                                ),
                              ),
                            ),
                            SizedBox(width: 5.0 * scale),
                            Expanded(
                              child: Text(
                                '${span.service} · ${span.operation}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: BuiTypography.style(
                                  metrics: chartTheme.metrics,
                                  color: span.isError
                                      ? chartTheme.frame.danger
                                      : chartTheme.frame.foreground,
                                  bold: matched && filterActive,
                                  fontSizeOverride: 10.5 * scale,
                                ),
                              ),
                            ),
                            if (span.aggregation != null)
                              _TraceBadge(
                                text: '×${span.aggregation!.spanCount}',
                                color: chartTheme.frame.info,
                                chartTheme: chartTheme,
                              ),
                            if (span.warnings.isNotEmpty)
                              Padding(
                                padding: EdgeInsets.only(left: 3.0 * scale),
                                child: BuiChartControlIcon(
                                  name: BuiChartControlIconName.triangleAlert,
                                  color: chartTheme.frame.warning,
                                  size: 11.0 * scale,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  Expanded(
                    child: CustomPaint(
                      size: Size(timelineW, 24.0 * scale),
                      painter: _TraceSpanBarPainter(
                        trace: trace,
                        span: span,
                        barColor: span.isError
                            ? (span.errorColor ?? chartTheme.frame.danger)
                            : svcColor,
                        barLabel: barText,
                        windowFrac: _windowFrac,
                        chartTheme: chartTheme,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (!isExpanded) return rowWidget;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        rowWidget,
        _buildDetailCard(trace, span, svcColor, chartTheme),
      ],
    );
  }

  Widget _buildDetailCard(
    BuiTrace trace,
    BuiProcessedSpan span,
    Color svcColor,
    BuiChartTheme chartTheme,
  ) {
    final scale = chartTheme.metrics.scale;
    final selected = _toSelected(span);
    final shareUrl = widget.shareLink?.call(
      span.traceId.isNotEmpty ? span.traceId : trace.traceId,
      span.spanId,
    );
    final labelStyle = BuiTypography.style(
      metrics: chartTheme.metrics,
      color: chartTheme.frame.mutedForeground,
      fontSizeOverride: 10.0 * scale,
    );
    final valStyle = BuiTypography.style(
      metrics: chartTheme.metrics,
      color: chartTheme.frame.foreground,
      fontSizeOverride: 10.0 * scale,
    );

    return Container(
      margin: EdgeInsets.fromLTRB(
        14.0 * scale,
        2.0 * scale,
        8.0 * scale,
        6.0 * scale,
      ),
      padding: EdgeInsets.all(8.0 * scale),
      decoration: BoxDecoration(
        color: chartTheme.frame.secondary.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(4.0 * scale),
        border: Border.all(color: chartTheme.frame.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 3.0 * scale,
                height: 14.0 * scale,
                margin: EdgeInsets.only(right: 6.0 * scale),
                decoration: BoxDecoration(
                  color: svcColor,
                  borderRadius: BorderRadius.circular(1.5 * scale),
                ),
              ),
              Expanded(
                child: Text(
                  '${span.service} — ${span.operation}',
                  style: valStyle.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 11.0 * scale,
                  ),
                ),
              ),
              for (final action in widget.actions) ...<Widget>[
                _TracePillButton(
                  label: action.label,
                  chartTheme: chartTheme,
                  onTap: () => action.onRun(selected),
                ),
                SizedBox(width: 4.0 * scale),
              ],
              if (shareUrl != null) ...<Widget>[
                _TracePillButton(
                  label: _copiedFeedbackSpanId == span.spanId
                      ? 'Copied'
                      : 'Share',
                  chartTheme: chartTheme,
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: shareUrl));
                    setState(() => _copiedFeedbackSpanId = span.spanId);
                  },
                ),
                SizedBox(width: 4.0 * scale),
              ],
              Text('Span ID: ${span.spanId}', style: labelStyle),
            ],
          ),
          SizedBox(height: 4.0 * scale),
          Wrap(
            spacing: 12.0 * scale,
            runSpacing: 2.0 * scale,
            children: <Widget>[
              Text(
                'Start: +${BuiChartFormat.microseconds((span.startUs - trace.startUs).toDouble())}',
                style: labelStyle,
              ),
              Text(
                'Duration: ${BuiChartFormat.microseconds(span.durationUs.toDouble())}',
                style: valStyle,
              ),
              if (span.kind != null)
                Text('Kind: ${span.kind!.label}', style: labelStyle),
              if (span.libraryName != null)
                Text(
                  'Library: ${span.libraryName}${span.libraryVersion != null ? ' ${span.libraryVersion}' : ''}',
                  style: labelStyle,
                ),
              if (span.aggregation != null)
                Text(
                  'Summary: ${span.aggregation!.spanCount} spans'
                  '${span.aggregation!.medianNs != null ? ' (median ${BuiChartFormat.nanoseconds(span.aggregation!.medianNs!)})' : ''}',
                  style: valStyle,
                ),
            ],
          ),
          if (span.statusMessage != null &&
              span.statusMessage!.isNotEmpty) ...<Widget>[
            SizedBox(height: 4.0 * scale),
            Text(
              'Status: ${span.status.label} — ${span.statusMessage}',
              style: valStyle.copyWith(color: chartTheme.frame.danger),
            ),
          ],
          if (span.tags.isNotEmpty) ...<Widget>[
            SizedBox(height: 5.0 * scale),
            Wrap(
              spacing: 10.0 * scale,
              runSpacing: 3.0 * scale,
              children: <Widget>[
                for (final t in span.tags)
                  Text('${t.key}=${t.value.displayText}', style: valStyle),
              ],
            ),
          ],
          if (span.serviceTags.isNotEmpty) ...<Widget>[
            SizedBox(height: 4.0 * scale),
            Wrap(
              spacing: 10.0 * scale,
              runSpacing: 3.0 * scale,
              children: <Widget>[
                for (final t in span.serviceTags)
                  Text('${t.key}=${t.value.displayText}', style: labelStyle),
              ],
            ),
          ],
          if (span.logs.isNotEmpty) ...<Widget>[
            SizedBox(height: 4.0 * scale),
            for (final log in span.logs)
              Text(
                'Event +${BuiChartFormat.microseconds((log.timestampUs - trace.startUs).toDouble())}'
                '${log.name != null ? ' [${log.name}]' : ''}'
                '${log.fields.isNotEmpty ? ' ${log.fields.map((BuiSpanTag f) => '${f.key}=${f.value.displayText}').join(', ')}' : ''}',
                style: labelStyle,
              ),
          ],
          if (span.warnings.isNotEmpty) ...<Widget>[
            SizedBox(height: 4.0 * scale),
            for (final w in span.warnings)
              Text(
                'Warning: $w',
                style: valStyle.copyWith(color: chartTheme.frame.warning),
              ),
          ],
          if (span.stackTrace != null &&
              span.stackTrace!.isNotEmpty) ...<Widget>[
            SizedBox(height: 4.0 * scale),
            Container(
              padding: EdgeInsets.all(5.0 * scale),
              decoration: BoxDecoration(
                color: chartTheme.frame.background,
                borderRadius: BorderRadius.circular(3.0 * scale),
                border: Border.all(color: chartTheme.frame.border),
              ),
              child: Text(
                span.stackTrace!,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: labelStyle,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHoverTooltip(
    BuiTrace trace,
    BuiProcessedSpan span,
    List<Color> svcColors,
    BuiChartTheme chartTheme,
  ) {
    final box = context.findRenderObject();
    Offset local = const Offset(40, 40);
    if (box is RenderBox && _hoverLocalPos != null) {
      local = box.globalToLocal(_hoverLocalPos!);
    }
    final scale = chartTheme.metrics.scale;
    final left = local.dx > _viewportSize.width * 0.55
        ? math.max(6.0, local.dx - 220.0 * scale)
        : local.dx + 12.0 * scale;
    final top = local.dy > _viewportSize.height * 0.65
        ? math.max(6.0, local.dy - 80.0 * scale)
        : local.dy + 12.0 * scale;
    final pct = trace.durationUs > 0
        ? BuiChartFormat.fixed(span.durationUs / trace.durationUs * 100.0, 1)
        : '0.0';

    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: Container(
          constraints: BoxConstraints(maxWidth: 250.0 * scale),
          padding: EdgeInsets.all(6.0 * scale),
          decoration: BoxDecoration(
            color: chartTheme.frame.popover,
            borderRadius: BorderRadius.circular(4.0 * scale),
            border: Border.all(color: chartTheme.frame.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 7.0 * scale,
                    height: 7.0 * scale,
                    decoration: BoxDecoration(
                      color: svcColors[span.serviceIndex],
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 5.0 * scale),
                  Flexible(
                    child: Text(
                      '${span.service} · ${span.operation}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BuiTypography.style(
                        metrics: chartTheme.metrics,
                        color: chartTheme.frame.popoverForeground,
                        bold: true,
                        fontSizeOverride: 10.5 * scale,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 2.0 * scale),
              Text(
                '${BuiChartFormat.microseconds(span.durationUs.toDouble())} ($pct% of trace)',
                style: BuiTypography.style(
                  metrics: chartTheme.metrics,
                  color: chartTheme.frame.popoverMuted,
                  fontSizeOverride: 10.0 * scale,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  BuiSelectedSpan _toSelected(BuiProcessedSpan span) => BuiSelectedSpan(
    traceId: span.traceId,
    spanId: span.spanId,
    service: span.service,
    operation: span.operation,
    startUs: span.startUs,
    durationUs: span.durationUs,
    tags: span.tags,
  );
}

// ============================================================================
// Custom Painters & Compact Trace UI Widgets
// ============================================================================

class _TraceMinimapPainter extends CustomPainter {
  const _TraceMinimapPainter({
    required this.trace,
    required this.serviceColors,
    required this.windowFrac,
    required this.dragStart,
    required this.dragCurrent,
    required this.chartTheme,
  });

  final BuiTrace trace;
  final List<Color> serviceColors;
  final (double, double) windowFrac;
  final double? dragStart;
  final double? dragCurrent;
  final BuiChartTheme chartTheme;

  @override
  void paint(Canvas canvas, Size size) {
    if (trace.isEmpty || size.width <= 0 || size.height <= 0) return;
    final totalDur = math.max(1, trace.durationUs).toDouble();
    final step = math.max(1, (trace.spans.length / 48).ceil());
    final laneCount = math.min(8, math.max(1, trace.spans.length));
    final laneH = (size.height - 4.0) / laneCount;

    var slot = 0;
    for (var i = 0; i < trace.spans.length; i += step) {
      final sp = trace.spans[i];
      final x0 = ((sp.startUs - trace.startUs) / totalDur) * size.width;
      final w = math.max(1.5, (sp.durationUs / totalDur) * size.width);
      final y = 2.0 + (slot % laneCount) * laneH;
      canvas.drawRect(
        Rect.fromLTWH(x0, y, w, math.max(1.5, laneH - 1.5)),
        Paint()..color = serviceColors[sp.serviceIndex].withValues(alpha: 0.78),
      );
      slot++;
    }

    if (windowFrac.$1 > 0.0 || windowFrac.$2 < 1.0) {
      final dimPaint = Paint()
        ..color = chartTheme.frame.background.withValues(alpha: 0.68);
      final lx = windowFrac.$1 * size.width;
      final rx = windowFrac.$2 * size.width;
      if (lx > 0) {
        canvas.drawRect(Rect.fromLTWH(0, 0, lx, size.height), dimPaint);
      }
      if (rx < size.width) {
        canvas.drawRect(
          Rect.fromLTWH(rx, 0, size.width - rx, size.height),
          dimPaint,
        );
      }
      canvas.drawRect(
        Rect.fromLTRB(lx, 0.5, rx, size.height - 0.5),
        Paint()
          ..color = chartTheme.frame.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    if (dragStart != null && dragCurrent != null) {
      final a = math.min(dragStart!, dragCurrent!) * size.width;
      final b = math.max(dragStart!, dragCurrent!) * size.width;
      canvas.drawRect(
        Rect.fromLTRB(a, 0, b, size.height),
        Paint()..color = chartTheme.frame.primary.withValues(alpha: 0.24),
      );
    }
  }

  @override
  bool shouldRepaint(_TraceMinimapPainter oldDelegate) =>
      oldDelegate.trace != trace ||
      oldDelegate.windowFrac != windowFrac ||
      oldDelegate.dragStart != dragStart ||
      oldDelegate.dragCurrent != dragCurrent ||
      oldDelegate.chartTheme != chartTheme;
}

class _TraceRulerPainter extends CustomPainter {
  const _TraceRulerPainter({
    required this.startOffsetUs,
    required this.spanUs,
    required this.dragStart,
    required this.dragCurrent,
    required this.chartTheme,
  });

  final double startOffsetUs;
  final double spanUs;
  final double? dragStart;
  final double? dragCurrent;
  final BuiChartTheme chartTheme;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = chartTheme.metrics.scale;
    const ticks = 5;
    final tickPaint = Paint()
      ..color = chartTheme.frame.border
      ..strokeWidth = chartTheme.metrics.px;

    for (var i = 0; i < ticks; i++) {
      final frac = i / (ticks - 1);
      final x = frac * size.width;
      canvas.drawLine(
        Offset(x, size.height - 5.0 * scale),
        Offset(x, size.height),
        tickPaint,
      );
      final valUs = startOffsetUs + spanUs * frac;
      final align = i == 0
          ? TextAlign.left
          : (i == ticks - 1 ? TextAlign.right : TextAlign.center);
      BuiAxesAndGridPainter.paintChartText(
        canvas,
        BuiChartFormat.microseconds(valUs),
        Offset(
          i == 0
              ? 4.0 * scale
              : (i == ticks - 1 ? size.width - 4.0 * scale : x),
          4.0 * scale,
        ),
        metrics: chartTheme.metrics,
        color: chartTheme.frame.mutedForeground,
        fontSize: 9.5 * scale,
        align: align,
      );
    }

    if (dragStart != null && dragCurrent != null) {
      final a = math.min(dragStart!, dragCurrent!) * size.width;
      final b = math.max(dragStart!, dragCurrent!) * size.width;
      canvas.drawRect(
        Rect.fromLTRB(a, 0, b, size.height),
        Paint()..color = chartTheme.frame.primary.withValues(alpha: 0.25),
      );
    }
  }

  @override
  bool shouldRepaint(_TraceRulerPainter oldDelegate) =>
      oldDelegate.startOffsetUs != startOffsetUs ||
      oldDelegate.spanUs != spanUs ||
      oldDelegate.dragStart != dragStart ||
      oldDelegate.dragCurrent != dragCurrent ||
      oldDelegate.chartTheme != chartTheme;
}

class _TraceSpanBarPainter extends CustomPainter {
  const _TraceSpanBarPainter({
    required this.trace,
    required this.span,
    required this.barColor,
    required this.barLabel,
    required this.windowFrac,
    required this.chartTheme,
  });

  final BuiTrace trace;
  final BuiProcessedSpan span;
  final Color barColor;
  final String barLabel;
  final (double, double) windowFrac;
  final BuiChartTheme chartTheme;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final scale = chartTheme.metrics.scale;
    final totalDur = math.max(1, trace.durationUs).toDouble();
    final winStartUs = trace.startUs + totalDur * windowFrac.$1;
    final winDurUs = math.max(1.0, totalDur * (windowFrac.$2 - windowFrac.$1));

    final gridPaint = Paint()
      ..color = chartTheme.frame.chartGrid
      ..strokeWidth = chartTheme.metrics.px;
    for (var i = 1; i < 4; i++) {
      final gx = size.width * (i / 4.0);
      canvas.drawLine(Offset(gx, 0), Offset(gx, size.height), gridPaint);
    }

    final rawX0 = ((span.startUs - winStartUs) / winDurUs) * size.width;
    final rawX1 = ((span.endUs - winStartUs) / winDurUs) * size.width;
    if (rawX1 < 0 || rawX0 > size.width) return;

    final x0 = rawX0.clamp(0.0, math.max(0.0, size.width - 1.5)).toDouble();
    final x1 = math.max(x0 + 2.0 * scale, rawX1.clamp(0.0, size.width));
    final barH = (span.aggregation != null ? 13.0 : 11.0) * scale;
    final barTop = (size.height - barH) * 0.5;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTRB(x0, barTop, x1, barTop + barH),
      Radius.circular(2.0 * scale),
    );

    canvas.drawRRect(rect, Paint()..color = barColor.withValues(alpha: 0.85));
    if (span.aggregation != null) {
      canvas.drawRRect(
        rect,
        Paint()
          ..color = chartTheme.frame.foreground.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0 * scale,
      );
    }

    // Highlight critical path sections along the top edge of this span bar.
    for (final sec in trace.criticalSections) {
      if (sec.spanIndex != span.index) continue;
      final sx0 = (((sec.startUs - winStartUs) / winDurUs) * size.width).clamp(
        x0,
        x1,
      );
      final sx1 = (((sec.endUs - winStartUs) / winDurUs) * size.width).clamp(
        x0,
        x1,
      );
      if (sx1 > sx0) {
        canvas.drawRect(
          Rect.fromLTRB(sx0, barTop, sx1, barTop + 2.2 * scale),
          Paint()..color = chartTheme.frame.foreground.withValues(alpha: 0.9),
        );
      }
    }

    // Event log markers inside the span bar.
    for (final log in span.logs) {
      final lx = ((log.timestampUs - winStartUs) / winDurUs) * size.width;
      if (lx >= x0 && lx <= x1) {
        canvas.drawLine(
          Offset(lx, barTop),
          Offset(lx, barTop + barH),
          Paint()
            ..color = chartTheme.frame.background
            ..strokeWidth = 1.5 * scale,
        );
      }
    }

    if (barLabel.isNotEmpty) {
      final rightRoom = size.width - x1;
      final placeRight = rightRoom >= 48.0 * scale;
      final tx = placeRight
          ? x1 + 4.0 * scale
          : math.max(2.0 * scale, x0 - 4.0 * scale);
      BuiAxesAndGridPainter.paintChartText(
        canvas,
        barLabel,
        Offset(tx, (size.height - 10.0 * scale) * 0.5),
        metrics: chartTheme.metrics,
        color: chartTheme.frame.mutedForeground,
        fontSize: 9.5 * scale,
        align: placeRight ? TextAlign.left : TextAlign.right,
      );
    }
  }

  @override
  bool shouldRepaint(_TraceSpanBarPainter oldDelegate) =>
      oldDelegate.trace != trace ||
      oldDelegate.span != span ||
      oldDelegate.barColor != barColor ||
      oldDelegate.barLabel != barLabel ||
      oldDelegate.windowFrac != windowFrac ||
      oldDelegate.chartTheme != chartTheme;
}

class _TraceBadge extends StatelessWidget {
  const _TraceBadge({
    required this.text,
    required this.color,
    required this.chartTheme,
  });

  final String text;
  final Color color;
  final BuiChartTheme chartTheme;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 5.0 * scale,
        vertical: 1.0 * scale,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(3.0 * scale),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Text(
        text,
        style: BuiTypography.style(
          metrics: chartTheme.metrics,
          color: color,
          bold: true,
          fontSizeOverride: 9.5 * scale,
        ),
      ),
    );
  }
}

class _TracePillButton extends StatelessWidget {
  const _TracePillButton({
    required this.label,
    required this.chartTheme,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final BuiChartTheme chartTheme;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 6.5 * scale,
              vertical: 2.5 * scale,
            ),
            decoration: BoxDecoration(
              color: active
                  ? chartTheme.frame.primary.withValues(alpha: 0.24)
                  : chartTheme.frame.secondary,
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(
                color: active
                    ? chartTheme.frame.primary
                    : chartTheme.frame.border,
              ),
            ),
            child: Text(
              label,
              style: BuiTypography.style(
                metrics: chartTheme.metrics,
                color: chartTheme.frame.foreground,
                fontSizeOverride: 10.0 * scale,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TraceIconButton extends StatelessWidget {
  const _TraceIconButton({
    required this.label,
    required this.icon,
    required this.chartTheme,
    required this.onTap,
  });

  final String label;
  final BuiChartControlIconName icon;
  final BuiChartTheme chartTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    return Semantics(
      button: true,
      label: label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: 18.0 * scale,
            height: 18.0 * scale,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: chartTheme.frame.secondary,
              borderRadius: BorderRadius.circular(3.0 * scale),
              border: Border.all(color: chartTheme.frame.border),
            ),
            child: BuiChartControlIcon(
              name: icon,
              color: chartTheme.frame.foreground,
              size: 10.5 * scale,
            ),
          ),
        ),
      ),
    );
  }
}
