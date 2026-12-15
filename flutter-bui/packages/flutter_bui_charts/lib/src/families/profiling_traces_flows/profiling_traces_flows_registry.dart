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

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import '../../core/core.dart';
import 'bui_flame_graph.dart';
import 'bui_hybrid_and_dendrogram.dart';
import 'bui_node_graph.dart';
import 'bui_sankey_flows.dart';
import 'bui_traces.dart';
import 'profiling_traces_flows_docs.dart';

// ============================================================================
// Deterministic Synthetic Data & Upstream Datasets (`examples/gallery/`)
// ============================================================================

double _noise(int seed) {
  final rng = BuiSeededRng(seed);
  return rng.nextDouble();
}

double _jitter(double base, int seed, int salt) {
  if (seed == 0) return base;
  final rng = BuiSeededRng(seed * 997 + salt * 31);
  return math.max(1.0, (base * rng.nextRange(0.75, 1.30)).roundToDouble());
}

// --- 1. FlameGraph & Icicle Folded Stacks ---

const List<(String, int)> _kCpuStacks = <(String, int)>[
  (
    'main;runtime.main;main.main;net/http.(*Server).Serve;net/http.(*conn).serve;net/http.serverHandler.ServeHTTP;main.handler;encoding/json.Marshal;encoding/json.(*encodeState).marshal;encoding/json.(*encodeState).reflectValue',
    180,
  ),
  (
    'main;runtime.main;main.main;net/http.(*Server).Serve;net/http.(*conn).serve;net/http.serverHandler.ServeHTTP;main.handler;database/sql.(*DB).Query;database/sql.(*DB).query;database/sql.(*driverConn).query',
    260,
  ),
  (
    'main;runtime.main;main.main;net/http.(*Server).Serve;net/http.(*conn).serve;net/http.serverHandler.ServeHTTP;main.handler;main.render;html/template.(*Template).Execute',
    140,
  ),
  (
    'main;runtime.main;main.main;net/http.(*Server).Serve;net/http.(*conn).serve;net/http.(*conn).readRequest;net/http.readRequest;net/textproto.(*Reader).ReadLine',
    90,
  ),
  (
    'main;runtime.main;main.main;net/http.(*Server).Serve;net/http.(*conn).serve;bufio.(*Writer).Flush;net.(*conn).Write;syscall.write',
    70,
  ),
  ('main;runtime.main;main.main;main.loadConfig;os.ReadFile;syscall.read', 15),
  (
    'main;runtime.mcall;runtime.park_m;runtime.schedule;runtime.findRunnable;runtime.netpoll',
    110,
  ),
  (
    'main;runtime.gcBgMarkWorker;runtime.gcDrain;runtime.scanobject;runtime.findObject',
    95,
  ),
  (
    'main;runtime.gcBgMarkWorker;runtime.gcDrain;runtime.markroot;runtime.scanstack',
    40,
  ),
  (
    'main;runtime.mallocgc;runtime.(*mcache).refill;runtime.(*mcentral).cacheSpan',
    55,
  ),
  ('main;main.fib;main.fib;main.fib;main.fib', 30),
];

const List<(String, int)> _kCpuAfterStacks = <(String, int)>[
  (
    'main;runtime.main;main.main;net/http.(*Server).Serve;net/http.(*conn).serve;net/http.serverHandler.ServeHTTP;main.handler;encoding/json.Marshal;encoding/json.(*encodeState).marshal;encoding/json.(*encodeState).reflectValue',
    90,
  ),
  (
    'main;runtime.main;main.main;net/http.(*Server).Serve;net/http.(*conn).serve;net/http.serverHandler.ServeHTTP;main.handler;database/sql.(*DB).Query;database/sql.(*DB).query;database/sql.(*driverConn).query',
    410,
  ),
  (
    'main;runtime.main;main.main;net/http.(*Server).Serve;net/http.(*conn).serve;net/http.serverHandler.ServeHTTP;main.handler;main.render;html/template.(*Template).Execute',
    150,
  ),
  (
    'main;runtime.main;main.main;net/http.(*Server).Serve;net/http.(*conn).serve;net/http.(*conn).readRequest;net/http.readRequest;net/textproto.(*Reader).ReadLine',
    85,
  ),
  (
    'main;runtime.main;main.main;net/http.(*Server).Serve;net/http.(*conn).serve;bufio.(*Writer).Flush;net.(*conn).Write;syscall.write',
    60,
  ),
  (
    'main;runtime.mcall;runtime.park_m;runtime.schedule;runtime.findRunnable;runtime.netpoll',
    105,
  ),
  (
    'main;runtime.gcBgMarkWorker;runtime.gcDrain;runtime.scanobject;runtime.findObject',
    160,
  ),
  (
    'main;runtime.mallocgc;runtime.(*mcache).refill;runtime.(*mcentral).cacheSpan',
    120,
  ),
  ('main;main.cache;sync.(*Map).Load', 45),
];

BuiProfile _foldedProfile(List<(String, int)> stacks, int seed) {
  final buf = StringBuffer();
  for (var i = 0; i < stacks.length; i++) {
    final count = _jitter(stacks[i].$2.toDouble(), seed, i).round();
    buf.writeln('${stacks[i].$1} $count');
  }
  return BuiProfile.fromFolded(buf.toString());
}

BuiProfile _cpuProfile([int seed = 0]) => _foldedProfile(_kCpuStacks, seed);

BuiProfile _cpuAfterProfile([int seed = 0]) =>
    _foldedProfile(_kCpuAfterStacks, seed == 0 ? 0 : seed + 17);

// --- 2. Traces Datasets ---

const int _kTraceT0 = 1729000000000000;
const int _kTraceMs = 1000;

BuiSpanRow _mkSpan(
  String id,
  String service,
  String operation,
  int startMs,
  int lengthMs, {
  int seed = 0,
  int salt = 0,
}) {
  final dur = _jitter(lengthMs.toDouble(), seed, salt).round();
  return BuiSpanRow(id, service, operation)
      .withTraceId('4bf92f3577b34da6a3ce929d0e0e4736')
      .withStart(_kTraceT0 + startMs * _kTraceMs)
      .withDuration(dur * _kTraceMs);
}

List<BuiSpanRow> _checkoutSpanRows([int seed = 0]) {
  return <BuiSpanRow>[
    _mkSpan('root', 'frontend', 'POST /checkout', 0, 812, seed: seed, salt: 0)
        .withKind(BuiSpanKind.server)
        .withTag('http.request.method', 'POST')
        .withTag('http.route', '/checkout')
        .withTag('http.response.status_code', 500)
        .withServiceTag('k8s.pod.name', 'frontend-7d9f')
        .withServiceTag('service.version', '2.4.1')
        .withLibrary('opentelemetry-js', '1.25.0'),
    _mkSpan('gw', 'api-gateway', 'checkout', 12, 790, seed: seed, salt: 1)
        .withParent('root')
        .withKind(BuiSpanKind.client)
        .withTag('peer.service', 'checkout'),
    _mkSpan('co', 'checkout', 'PlaceOrder', 18, 770, seed: seed, salt: 2)
        .withParent('gw')
        .withKind(BuiSpanKind.server)
        .withTag('rpc.system', 'grpc')
        .withTag('rpc.method', 'PlaceOrder')
        .withServiceTag('k8s.namespace.name', 'shop')
        .withServiceTag('host.name', 'node-3'),
    _mkSpan(
      'cart',
      'cart',
      'GetCart',
      30,
      96,
      seed: seed,
      salt: 3,
    ).withParent('co').withKind(BuiSpanKind.client),
    _mkSpan('redis', 'redis', 'HGETALL cart:42', 38, 70, seed: seed, salt: 4)
        .withParent('cart')
        .withKind(BuiSpanKind.server)
        .withTag('db.system', 'redis')
        .withTag('db.statement', 'HGETALL cart:42'),
    _mkSpan('inv', 'inventory', 'GET /stock', 130, 140, seed: seed, salt: 5)
        .withParent('co')
        .withKind(BuiSpanKind.client)
        .withTag('http.request.method', 'GET')
        .withTag('url.full', 'http://inventory/stock?sku=42')
        .withTag('http.response.status_code', 404),
    _mkSpan('pay', 'payment', 'Charge', 280, 460, seed: seed, salt: 6)
        .withParent('co')
        .withKind(BuiSpanKind.client)
        .withLog(
          const BuiSpanLog(
            _kTraceT0 + 300 * _kTraceMs,
          ).withName('retry').withField('attempt', 1),
        )
        .withLog(
          const BuiSpanLog(
            _kTraceT0 + 520 * _kTraceMs,
          ).withName('retry').withField('attempt', 2),
        ),
    _mkSpan(
      'pay-srv',
      'payment',
      'ChargeCard',
      290,
      440,
      seed: seed,
      salt: 7,
    ).withParent('pay').withKind(BuiSpanKind.server),
    _mkSpan(
      'fraud',
      'fraud',
      'Score',
      300,
      120,
      seed: seed,
      salt: 8,
    ).withParent('pay-srv').withTag('model', 'v7'),
    _mkSpan(
          'payment-db',
          'postgres',
          'INSERT payments',
          430,
          290,
          seed: seed,
          salt: 9,
        )
        .withParent('pay-srv')
        .withTag('db.system', 'postgresql')
        .withTag(
          'db.statement',
          r'INSERT INTO payments (order_id, amount) VALUES ($1, $2)',
        )
        .withStatus(BuiSpanStatus.error)
        .withStatusMessage('deadlock detected')
        .withTag('exception.type', 'PgError')
        .withTag('exception.message', 'deadlock detected')
        .withTag(
          'exception.stacktrace',
          'PgError: deadlock detected\n  at insert (payments.rs:88)\n  at charge (payments.rs:41)',
        ),
    _mkSpan('email', 'email', 'SendConfirmation', 760, 40, seed: seed, salt: 10)
        .withReference(
          const BuiSpanReference('4bf92f3577b34da6a3ce929d0e0e4736', 'co'),
        )
        .withKind(BuiSpanKind.consumer)
        .withTag('messaging.system', 'kafka'),
    _mkSpan(
      'audit',
      'audit',
      'Record',
      770,
      25,
      seed: seed,
      salt: 11,
    ).withParent('co').withWarning('clock skew adjusted'),
  ];
}

BuiTrace _checkoutTrace([int seed = 0]) =>
    BuiTrace.fromSpans(_checkoutSpanRows(seed));

BuiTrace _bigTrace([int seed = 0]) {
  const services = <String>[
    'web',
    'auth',
    'orders',
    'stock',
    'billing',
    'search',
    'cache',
    'db',
  ];
  final rows = <BuiSpanRow>[
    _mkSpan('big-0', 'web', 'GET /dashboard', 0, 3000, seed: seed),
  ];
  var next = 1;
  for (var batch = 0; batch < 60; batch++) {
    final parent = batch == 0 ? 'big-0' : 'big-${batch * 10}';
    for (var child = 0; child < 10; child++) {
      final id = next++;
      final start = batch * 48 + child * 3;
      final svc = services[(id + seed) % services.length];
      var row = BuiSpanRow('big-$id', svc, 'op-${id % 17}')
          .withTraceId('big')
          .withStart(_kTraceT0 + start * _kTraceMs + 1)
          .withDuration((20 + (id * 37) % 400) * _kTraceMs)
          .withParent(parent);
      if (id % 97 == 0) {
        row = row.withStatus(BuiSpanStatus.error);
      }
      rows.add(row);
    }
  }
  return BuiTrace.fromSpans(rows);
}

const String _kJaegerJson =
    '{"data":[{"traceID":"6a1f","spans":['
    '{"traceID":"6a1f","spanID":"a","operationName":"HTTP GET /api/users","references":[],"startTime":1729000000000000,"duration":180000,"tags":[{"key":"span.kind","value":"server"},{"key":"http.method","value":"GET"},{"key":"http.status_code","value":200}],"logs":[],"processID":"p1"},'
    '{"traceID":"6a1f","spanID":"b","operationName":"SELECT users","references":[{"refType":"CHILD_OF","traceID":"6a1f","spanID":"a"}],"startTime":1729000000020000,"duration":90000,"tags":[{"key":"db.system","value":"mysql"}],"logs":[{"timestamp":1729000000050000,"fields":[{"key":"event","value":"slow query"}]}],"processID":"p2"},'
    '{"traceID":"6a1f","spanID":"c","operationName":"render","references":[{"refType":"CHILD_OF","traceID":"6a1f","spanID":"a"}],"startTime":1729000000120000,"duration":50000,"tags":[],"logs":[],"processID":"p1"}'
    '],"processes":{"p1":{"serviceName":"users-api","tags":[{"key":"hostname","value":"api-1"}]},"p2":{"serviceName":"mysql","tags":[]}}}]}';

const String _kOtlpJson =
    '{"resourceSpans":[{"resource":{"attributes":[{"key":"service.name","value":{"stringValue":"orders"}},{"key":"service.namespace","value":{"stringValue":"shop"}},{"key":"k8s.pod.name","value":{"stringValue":"orders-5c8"}}]},'
    '"scopeSpans":[{"scope":{"name":"opentelemetry-go","version":"1.28.0"},"spans":['
    '{"traceId":"9c2e","spanId":"01","name":"POST /orders","kind":2,"startTimeUnixNano":"1729000000000000000","endTimeUnixNano":"1729000000420000000","attributes":[{"key":"http.request.method","value":{"stringValue":"POST"}},{"key":"http.response.status_code","value":{"intValue":"201"}}],"status":{"code":1}},'
    '{"traceId":"9c2e","spanId":"02","parentSpanId":"01","name":"publish order.created","kind":4,"startTimeUnixNano":"1729000000300000000","endTimeUnixNano":"1729000000340000000","attributes":[{"key":"messaging.system","value":{"stringValue":"kafka"}}],"events":[{"timeUnixNano":"1729000000310000000","name":"ack","attributes":[]}]}'
    ']}]}]}';

// --- 3. NodeGraph Datasets ---

const List<(String, String)> _kNodeServices = <(String, String)>[
  ('frontend', 'web'),
  ('gateway', 'edge'),
  ('auth', 'service'),
  ('orders', 'service'),
  ('payments', 'service'),
  ('inventory', 'service'),
  ('postgres', 'database'),
  ('redis', 'cache'),
];

const List<(int, int)> _kNodeCalls = <(int, int)>[
  (0, 1),
  (1, 2),
  (1, 3),
  (3, 4),
  (3, 5),
  (2, 7),
  (3, 6),
  (4, 6),
  (5, 6),
  (5, 7),
];

List<BuiNodeGraphNode> _serviceNodes(int baseSeed, int shuffleSeed) {
  final s = baseSeed + shuffleSeed * 13;
  return <BuiNodeGraphNode>[
    for (var i = 0; i < _kNodeServices.length; i++)
      () {
        final (name, kind) = _kNodeServices[i];
        final rawErr = _noise(s * 100 + i) * 0.3;
        final errors = rawErr * rawErr * 3.0;
        final rate = (40.0 + _noise(s * 200 + i) * 400.0).round();
        final lat = (5.0 + _noise(s * 300 + i) * 90.0).round();
        return BuiNodeGraphNode(name)
            .withSubTitle(kind)
            .withMainStat('$rate req/s')
            .withSecondaryStat('$lat ms')
            .withArcs(<double>[1.0 - errors, errors])
            .withDetail('Kind', kind)
            .withDetail('Pods', '${1 + i % 4}');
      }(),
  ];
}

List<BuiNodeGraphEdge> _serviceCalls(int baseSeed, int shuffleSeed) {
  final s = baseSeed + shuffleSeed * 13;
  return <BuiNodeGraphEdge>[
    for (var i = 0; i < _kNodeCalls.length; i++)
      BuiNodeGraphEdge(
            _kNodeServices[_kNodeCalls[i].$1].$1,
            _kNodeServices[_kNodeCalls[i].$2].$1,
          )
          .withMainStat('${(2.0 + _noise(s * 50 + i) * 40.0).round()} ms')
          .withSecondaryStat(
            '${(10.0 + _noise(s * 70 + i) * 200.0).round()} req/s',
          ),
  ];
}

const List<BuiNodeGraphArcSection> _kHealthArcs = <BuiNodeGraphArcSection>[
  BuiNodeGraphArcSection('success', Color(0xFF40A02B)),
  BuiNodeGraphArcSection('errors', Color(0xFFD20F39)),
];

(List<BuiNodeGraphNode>, List<BuiNodeGraphEdge>) _graphTree(
  int count,
  int seed,
) {
  final nodes = <BuiNodeGraphNode>[
    for (var i = 0; i < count; i++)
      BuiNodeGraphNode('n$i').withMainStat(i.toDouble()).withArcs(<double>[
        _noise(i + 7 + seed * 11),
      ]),
  ];
  final edges = <BuiNodeGraphEdge>[
    for (var i = 1; i < count; i++) BuiNodeGraphEdge('n${(i - 1) ~/ 3}', 'n$i'),
  ];
  return (nodes, edges);
}

(List<BuiNodeGraphNode>, List<BuiNodeGraphEdge>) _graphPipelines(
  int lanes,
  int length,
  int seed,
) {
  final nodes = <BuiNodeGraphNode>[
    const BuiNodeGraphNode('ingest').withMainStat('source'),
  ];
  final edges = <BuiNodeGraphEdge>[];
  for (var lane = 0; lane < lanes; lane++) {
    var prev = 'ingest';
    for (var step = 0; step < length; step++) {
      final id = 'stage $lane.$step';
      nodes.add(
        BuiNodeGraphNode(id).withMainStat('step $step').withArcs(<double>[
          _noise(lane * 100 + step + seed * 17),
        ]),
      );
      edges.add(BuiNodeGraphEdge(prev, id));
      prev = id;
    }
  }
  return (nodes, edges);
}

// --- 4. Sankey, Matrix, TreemapForce, Alluvial, Funnel, Dendrogram Data ---

@immutable
class _FlowRow {
  const _FlowRow(this.from, this.to, this.amount);
  final String from;
  final String to;
  final double amount;
}

BuiDataset<_FlowRow> _flowDataset(
  List<(String, String, double)> raw,
  int seed,
) {
  return BuiDataset<_FlowRow>.list(<_FlowRow>[
    for (var i = 0; i < raw.length; i++)
      _FlowRow(raw[i].$1, raw[i].$2, _jitter(raw[i].$3, seed, i)),
  ]);
}

const List<(String, String, double)> _kEnergyLinks = <(String, String, double)>[
  ('Solar', 'Electricity', 120),
  ('Wind', 'Electricity', 90),
  ('Gas', 'Electricity', 140),
  ('Gas', 'Heating', 160),
  ('Oil', 'Transport', 260),
  ('Electricity', 'Homes', 150),
  ('Electricity', 'Industry', 140),
  ('Electricity', 'Losses', 60),
  ('Heating', 'Homes', 110),
  ('Heating', 'Industry', 50),
  ('Transport', 'Cars', 170),
  ('Transport', 'Freight', 90),
];

const List<(String, String, double)> _kMigrationMatrix =
    <(String, String, double)>[
      ('Europe', 'Europe', 41),
      ('Europe', 'N. America', 18),
      ('Europe', 'Asia', 9),
      ('Asia', 'Europe', 14),
      ('Asia', 'N. America', 27),
      ('Asia', 'Asia', 66),
      ('Asia', 'Oceania', 8),
      ('Africa', 'Europe', 22),
      ('Africa', 'N. America', 7),
      ('Africa', 'Asia', 5),
      ('Africa', 'Africa', 31),
      ('S. America', 'N. America', 25),
      ('S. America', 'Europe', 11),
      ('S. America', 'S. America', 28),
    ];

const List<(String, String, double)> _kSpendMatrix = <(String, String, double)>[
  ('Engineering', 'Salaries', 520),
  ('Engineering', 'Cloud', 190),
  ('Engineering', 'Tools', 45),
  ('Sales', 'Salaries', 310),
  ('Sales', 'Travel', 120),
  ('Sales', 'Tools', 38),
  ('Support', 'Salaries', 240),
  ('Support', 'Tools', 52),
  ('Marketing', 'Salaries', 150),
  ('Marketing', 'Ads', 260),
  ('Marketing', 'Travel', 40),
  ('Operations', 'Salaries', 180),
  ('Operations', 'Cloud', 70),
  ('Operations', 'Travel', 25),
];

const List<(String, String, double)> _kTrafficMatrix =
    <(String, String, double)>[
      ('Search', 'Home', 1200),
      ('Search', 'Pricing', 640),
      ('Search', 'Blog', 2100),
      ('Social', 'Home', 480),
      ('Social', 'Blog', 1500),
      ('Direct', 'Home', 2400),
      ('Direct', 'Pricing', 380),
      ('Direct', 'Docs', 900),
      ('Email', 'Pricing', 520),
      ('Email', 'Docs', 260),
      ('Referral', 'Docs', 700),
      ('Referral', 'Blog', 330),
    ];

@immutable
class _TreemapNode {
  const _TreemapNode(this.name, this.group, this.value);
  final String name;
  final String group;
  final double value;
}

List<_TreemapNode> _mkTreemapNodes(
  List<(String, List<(String, double)>)> groups,
  int seed,
) {
  final out = <_TreemapNode>[];
  var salt = 0;
  for (final (grp, members) in groups) {
    for (final (nm, v) in members) {
      out.add(_TreemapNode(nm, grp, _jitter(v, seed, salt++)));
    }
  }
  return out;
}

List<_TreemapNode> _microservicesNodes(int seed) => _mkTreemapNodes(
  const <(String, List<(String, double)>)>[
    (
      'Platform',
      <(String, double)>[
        ('auth', 8),
        ('gateway', 12),
        ('queue', 6),
        ('config', 3),
      ],
    ),
    (
      'Payments',
      <(String, double)>[
        ('billing', 14),
        ('ledger', 9),
        ('fraud', 7),
        ('refunds', 4),
      ],
    ),
    (
      'Catalog',
      <(String, double)>[
        ('search', 11),
        ('items', 8),
        ('pricing', 5),
        ('images', 6),
      ],
    ),
    ('Data', <(String, double)>[('etl', 7), ('warehouse', 10), ('reports', 4)]),
  ],
  seed,
);

const List<BuiForceLink> _kMicroserviceLinks = <BuiForceLink>[
  BuiForceLink(source: 1, target: 0, weight: 3),
  BuiForceLink(source: 4, target: 5, weight: 3),
  BuiForceLink(source: 4, target: 6, weight: 3),
  BuiForceLink(source: 5, target: 6, weight: 3),
  BuiForceLink(source: 7, target: 5, weight: 3),
  BuiForceLink(source: 8, target: 9, weight: 3),
  BuiForceLink(source: 8, target: 10, weight: 3),
  BuiForceLink(source: 9, target: 11, weight: 3),
  BuiForceLink(source: 12, target: 13, weight: 3),
  BuiForceLink(source: 13, target: 14, weight: 3),
  BuiForceLink(source: 4, target: 1, weight: 3),
  BuiForceLink(source: 8, target: 4, weight: 3),
  BuiForceLink(source: 9, target: 13, weight: 3),
  BuiForceLink(source: 3, target: 2, weight: 3),
  BuiForceLink(source: 1, target: 8, weight: 3),
  BuiForceLink(source: 12, target: 5, weight: 3),
  BuiForceLink(source: 1, target: 4, weight: 3),
  BuiForceLink(source: 0, target: 4, weight: 3),
];

List<BuiForceLink> _wiredLinks(int count, int edges, int baseSeed, int seed) {
  final s = baseSeed + seed * 19;
  return <BuiForceLink>[
    for (var e = 0; e < edges; e++)
      BuiForceLink(
        source: (_noise(s * 977 + e * 2) * count).floor().clamp(0, count - 1),
        target: (_noise(s * 977 + e * 2 + 1) * count).floor().clamp(
          0,
          count - 1,
        ),
        weight: 1.0 + _noise(s * 31 + e) * 9.0,
      ),
  ];
}

@immutable
class _Passenger {
  const _Passenger(this.cls, this.sex, this.age, this.survived, this.count);
  final String cls;
  final String sex;
  final String age;
  final String survived;
  final double count;
}

BuiDataset<_Passenger> _titanicData(int seed) {
  const raw = <(String, String, String, String, double)>[
    ('1st', 'Male', 'Adult', 'No', 118),
    ('1st', 'Male', 'Adult', 'Yes', 57),
    ('1st', 'Female', 'Adult', 'No', 4),
    ('1st', 'Female', 'Adult', 'Yes', 140),
    ('1st', 'Male', 'Child', 'Yes', 5),
    ('1st', 'Female', 'Child', 'Yes', 1),
    ('2nd', 'Male', 'Adult', 'No', 154),
    ('2nd', 'Male', 'Adult', 'Yes', 14),
    ('2nd', 'Female', 'Adult', 'No', 13),
    ('2nd', 'Female', 'Adult', 'Yes', 80),
    ('2nd', 'Male', 'Child', 'Yes', 11),
    ('2nd', 'Female', 'Child', 'Yes', 13),
    ('3rd', 'Male', 'Adult', 'No', 387),
    ('3rd', 'Male', 'Adult', 'Yes', 75),
    ('3rd', 'Female', 'Adult', 'No', 89),
    ('3rd', 'Female', 'Adult', 'Yes', 76),
    ('3rd', 'Male', 'Child', 'No', 35),
    ('3rd', 'Male', 'Child', 'Yes', 13),
    ('3rd', 'Female', 'Child', 'No', 17),
    ('3rd', 'Female', 'Child', 'Yes', 14),
    ('Crew', 'Male', 'Adult', 'No', 670),
    ('Crew', 'Male', 'Adult', 'Yes', 192),
    ('Crew', 'Female', 'Adult', 'No', 3),
    ('Crew', 'Female', 'Adult', 'Yes', 20),
  ];
  return BuiDataset<_Passenger>.list(<_Passenger>[
    for (var i = 0; i < raw.length; i++)
      _Passenger(
        raw[i].$1,
        raw[i].$2,
        raw[i].$3,
        raw[i].$4,
        _jitter(raw[i].$5, seed, i),
      ),
  ]);
}

@immutable
class _Graduate {
  const _Graduate(this.school, this.field, this.job, this.count);
  final String school;
  final String field;
  final String job;
  final double count;
}

BuiDataset<_Graduate> _graduateData(int seed) {
  const raw = <(String, String, String, double)>[
    ('Engineering', 'Software', 'Tech', 210),
    ('Engineering', 'Software', 'Finance', 60),
    ('Engineering', 'Mechanical', 'Industry', 120),
    ('Engineering', 'Mechanical', 'Tech', 30),
    ('Business', 'Marketing', 'Retail', 80),
    ('Business', 'Marketing', 'Tech', 50),
    ('Business', 'Accounting', 'Finance', 140),
    ('Business', 'Accounting', 'Public', 40),
    ('Arts', 'Design', 'Tech', 45),
    ('Arts', 'Design', 'Retail', 35),
    ('Arts', 'History', 'Public', 55),
    ('Arts', 'History', 'Education', 70),
  ];
  return BuiDataset<_Graduate>.list(<_Graduate>[
    for (var i = 0; i < raw.length; i++)
      _Graduate(raw[i].$1, raw[i].$2, raw[i].$3, _jitter(raw[i].$4, seed, i)),
  ]);
}

@immutable
class _ChannelFunnel {
  const _ChannelFunnel(this.name, this.counts);
  final String name;
  final List<double> counts;
}

const List<String> _kSignupSteps = <String>[
  'Visit',
  'Sign-up',
  'Trial',
  'Paid',
];

BuiDataset<_ChannelFunnel> _funnelDataset(
  List<(String, List<double>)> raw,
  int seed,
) {
  return BuiDataset<_ChannelFunnel>.list(<_ChannelFunnel>[
    for (var i = 0; i < raw.length; i++)
      _ChannelFunnel(raw[i].$1, <double>[
        for (var j = 0; j < raw[i].$2.length; j++)
          _jitter(raw[i].$2[j], seed, i * 10 + j),
      ]),
  ]);
}

BuiDataset<_ChannelFunnel> _signupFunnel(int seed) =>
    _funnelDataset(const <(String, List<double>)>[
      ('Search', <double>[5000, 2100, 900, 420]),
      ('Ads', <double>[3200, 1100, 380, 150]),
      ('Social', <double>[2400, 700, 260, 90]),
      ('Referral', <double>[800, 520, 330, 210]),
    ], seed);

@immutable
class _FeatureItem {
  const _FeatureItem(this.name, this.values);
  final String name;
  final List<double> values;
}

BuiDataset<_FeatureItem> _animalData(int seed, {int? takeCount}) {
  const raw = <(String, List<double>)>[
    ('Lion', <double>[8, 7, 2, 9]),
    ('Tiger', <double>[8, 8, 2, 9]),
    ('Leopard', <double>[8, 6, 3, 8]),
    ('Wolf', <double>[7, 5, 6, 7]),
    ('Fox', <double>[6, 2, 4, 5]),
    ('Dog', <double>[6, 4, 8, 5]),
    ('Cow', <double>[2, 9, 7, 1]),
    ('Horse', <double>[8, 9, 7, 1]),
    ('Sheep', <double>[3, 5, 8, 1]),
    ('Goat', <double>[4, 5, 7, 1]),
    ('Eagle', <double>[9, 2, 1, 8]),
    ('Owl', <double>[5, 1, 1, 7]),
  ];
  final limit = takeCount ?? raw.length;
  return BuiDataset<_FeatureItem>.list(<_FeatureItem>[
    for (var i = 0; i < limit; i++)
      _FeatureItem(raw[i].$1, <double>[
        for (var j = 0; j < raw[i].$2.length; j++)
          seed == 0
              ? raw[i].$2[j]
              : raw[i].$2[j] + (_noise(seed * 41 + i * 7 + j) - 0.5) * 0.8,
      ]),
  ]);
}

BuiDataset<_FeatureItem> _featureItems(
  List<(String, List<double>)> raw,
  int seed,
) {
  return BuiDataset<_FeatureItem>.list(<_FeatureItem>[
    for (var i = 0; i < raw.length; i++)
      _FeatureItem(raw[i].$1, <double>[
        for (var j = 0; j < raw[i].$2.length; j++)
          _jitter(raw[i].$2[j], seed, i * 11 + j),
      ]),
  ]);
}

// ============================================================================
// Interactive Live / Callback Example Wrappers
// ============================================================================

class _LiveProfileDemo extends StatefulWidget {
  const _LiveProfileDemo({required this.seed});
  final int seed;

  @override
  State<_LiveProfileDemo> createState() => _LiveProfileDemoState();
}

class _LiveProfileDemoState extends State<_LiveProfileDemo> {
  late final ValueNotifier<BuiProfile> _notifier = ValueNotifier<BuiProfile>(
    _cpuProfile(widget.seed),
  );
  int _round = 1;

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        GestureDetector(
          onTap: () {
            _round++;
            _notifier.value = _round.isEven
                ? _cpuAfterProfile(widget.seed)
                : _cpuProfile(widget.seed);
          },
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6.0),
            child: Text(
              'Swap profile',
              style: BuiTypography.style(
                metrics: chartTheme.metrics,
                color: chartTheme.frame.primary,
                bold: true,
                fontSizeOverride: 11.5,
              ),
            ),
          ),
        ),
        Expanded(
          child: BuiFlameGraph(
            listenableData: _notifier,
            layout: const BuiFlamePaneLayout.single(BuiFlamePane.flameGraph),
            keepFocusOnDataChange: true,
          ),
        ),
      ],
    );
  }
}

class _LiveTraceDemo extends StatefulWidget {
  const _LiveTraceDemo({required this.seed});
  final int seed;

  @override
  State<_LiveTraceDemo> createState() => _LiveTraceDemoState();
}

class _LiveTraceDemoState extends State<_LiveTraceDemo> {
  late final ValueNotifier<BuiTrace> _notifier = ValueNotifier<BuiTrace>(
    _checkoutTrace(widget.seed),
  );
  int _extraCount = 0;

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        GestureDetector(
          onTap: () {
            _extraCount++;
            final rows = _checkoutSpanRows(widget.seed);
            for (var extra = 0; extra < _extraCount; extra++) {
              rows.add(
                _mkSpan(
                  'audit',
                  'audit',
                  'Retry',
                  780 + extra * 5,
                  4,
                ).withParent('co'),
              );
            }
            _notifier.value = BuiTrace.fromSpans(rows);
          },
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6.0),
            child: Text(
              'Add a retry span',
              style: BuiTypography.style(
                metrics: chartTheme.metrics,
                color: chartTheme.frame.primary,
                bold: true,
                fontSizeOverride: 11.5,
              ),
            ),
          ),
        ),
        Expanded(
          child: BuiTraces(listenableData: _notifier, hideHeaderDetails: true),
        ),
      ],
    );
  }
}

class _NodeGraphCallbacksDemo extends StatefulWidget {
  const _NodeGraphCallbacksDemo({required this.seed});
  final int seed;

  @override
  State<_NodeGraphCallbacksDemo> createState() =>
      _NodeGraphCallbacksDemoState();
}

class _NodeGraphCallbacksDemoState extends State<_NodeGraphCallbacksDemo> {
  String _picked = 'Click a node or an edge.';

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 4.0),
          child: Text(
            _picked,
            style: BuiTypography.style(
              metrics: chartTheme.metrics,
              color: chartTheme.frame.mutedForeground,
              fontSizeOverride: 11.0,
            ),
          ),
        ),
        Expanded(
          child: BuiNodeGraph(
            nodes: _serviceNodes(8, widget.seed),
            edges: _serviceCalls(8, widget.seed),
            arcs: _kHealthArcs,
            onNodeClick: (BuiNodeGraphNode node) {
              setState(() => _picked = 'Node ${node.id}');
            },
            onEdgeClick: (BuiNodeGraphEdge edge) {
              setState(() => _picked = 'Edge ${edge.source} → ${edge.target}');
            },
          ),
        ),
      ],
    );
  }
}

class _LiveNodeGraphDemo extends StatefulWidget {
  const _LiveNodeGraphDemo({required this.seed});
  final int seed;

  @override
  State<_LiveNodeGraphDemo> createState() => _LiveNodeGraphDemoState();
}

class _LiveNodeGraphDemoState extends State<_LiveNodeGraphDemo> {
  int _round = 1;
  late final ValueNotifier<List<BuiNodeGraphNode>> _nodes =
      ValueNotifier<List<BuiNodeGraphNode>>(_serviceNodes(1, widget.seed));
  late final ValueNotifier<List<BuiNodeGraphEdge>> _edges =
      ValueNotifier<List<BuiNodeGraphEdge>>(_serviceCalls(1, widget.seed));

  @override
  void dispose() {
    _nodes.dispose();
    _edges.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        GestureDetector(
          onTap: () {
            _round++;
            _nodes.value = _serviceNodes(_round, widget.seed);
            _edges.value = _serviceCalls(_round, widget.seed);
          },
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6.0),
            child: Text(
              'Refresh the stats',
              style: BuiTypography.style(
                metrics: chartTheme.metrics,
                color: chartTheme.frame.primary,
                bold: true,
                fontSizeOverride: 11.5,
              ),
            ),
          ),
        ),
        Expanded(
          child: BuiNodeGraph(
            listenableNodes: _nodes,
            listenableEdges: _edges,
            arcs: _kHealthArcs,
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// Slice 4 Registry Builder (`10` charts, `116` runnable examples)
// ============================================================================

/// Returns all 10 [BuiChartSpec] entries owned by Slice 4 (`profiling_traces_flows`).
List<BuiChartSpec> buildProfilingTracesFlowsCharts() {
  return <BuiChartSpec>[
    _buildFlameGraphSpec(),
    _buildTracesSpec(),
    _buildNodeGraphSpec(),
    _buildSankeySpec(),
    _buildSankeyMatrixSpec(),
    _buildTreemapForceSpec(),
    _buildAlluvialSpec(),
    _buildSankeyFunnelSpec(),
    _buildDendrogramSpec(),
    _buildIcicleSpec(),
  ];
}

// --- #6 Flame Graph (16 examples) ---

BuiChartSpec _buildFlameGraphSpec() {
  return BuiChartSpec(
    order: 6,
    slug: 'flame-graph',
    name: 'Flame Graph',
    tag: 'FlameGraph',
    dartClassName: 'BuiFlameGraph',
    group: BuiChartGroup.base,
    family: BuiChartFamily.core,
    blurb: 'CPU, memory and time profiles, and before/after comparisons',
    galleryLayout: BuiChartGalleryLayout.grid1,
    upstreamSource: 'addons/bui-charts/src/flame_graph/',
    doc: kFlameGraphDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'default_view',
        title: 'Flame graph and top table',
        description:
            'Folded stacks with the default split view. Click a frame for its menu, search above.',
        defaultHeight: 420,
        codeSnippet: 'BuiFlameGraph(data: BuiProfile.fromFolded(cpuStacks))',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiFlameGraph(data: _cpuProfile(seed)),
      ),
      BuiChartExample(
        index: 1,
        id: 'flame_only',
        title: 'Embedded',
        description: 'Just the flame graph: no header, one pane.',
        defaultHeight: 320,
        codeSnippet:
            'BuiFlameGraph(data: profile, header: false, layout: BuiFlamePaneLayout.single(BuiFlamePane.flameGraph))',
        builder: (BuildContext context, {int seed = 0}) => BuiFlameGraph(
          data: _cpuProfile(seed),
          header: false,
          layout: const BuiFlamePaneLayout.single(BuiFlamePane.flameGraph),
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'by_value',
        title: 'Colour by value',
        description: 'Hotter frames are redder, relative to the current view.',
        defaultHeight: 360,
        codeSnippet:
            'BuiFlameGraph(data: profile, colorScheme: BuiFlameColors.byValue)',
        builder: (BuildContext context, {int seed = 0}) => BuiFlameGraph(
          data: _cpuProfile(seed),
          colorScheme: BuiFlameColors.byValue,
          layout: const BuiFlamePaneLayout.single(BuiFlamePane.flameGraph),
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'right_aligned',
        title: 'Right-aligned labels',
        description: 'Function names stay readable on narrow frames.',
        defaultHeight: 360,
        codeSnippet:
            'BuiFlameGraph(data: profile, textAlign: BuiFlameLabelAlign.right)',
        builder: (BuildContext context, {int seed = 0}) => BuiFlameGraph(
          data: _cpuProfile(seed),
          textAlign: BuiFlameLabelAlign.right,
          layout: const BuiFlamePaneLayout.single(BuiFlamePane.flameGraph),
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'time_unit',
        title: 'Time',
        description:
            'Nanosecond samples, shown in the top table as ns / µs / ms.',
        defaultHeight: 340,
        codeSnippet:
            'BuiFlameGraph(data: profile, unit: BuiFlameSampleUnit.nanoseconds, layout: BuiFlamePaneLayout.single(BuiFlamePane.topTable))',
        builder: (BuildContext context, {int seed = 0}) => BuiFlameGraph(
          data: _cpuProfile(seed),
          unit: BuiFlameSampleUnit.nanoseconds,
          layout: const BuiFlamePaneLayout.single(BuiFlamePane.topTable),
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'custom_format',
        title: 'Custom value text',
        description: 'Your own text for every value.',
        defaultHeight: 360,
        codeSnippet:
            'BuiFlameGraph(data: profile, format: (v) => "\${v.round()} samples")',
        builder: (BuildContext context, {int seed = 0}) => BuiFlameGraph(
          data: _cpuProfile(seed),
          format: (double v) => '${v.round()} samples',
          layout: const BuiFlamePaneLayout.single(BuiFlamePane.flameGraph),
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'memory',
        title: 'Memory',
        description: 'Byte samples, shown as KiB / MiB.',
        defaultHeight: 380,
        codeSnippet:
            'BuiFlameGraph(data: profile, unit: BuiFlameSampleUnit.bytes)',
        builder: (BuildContext context, {int seed = 0}) => BuiFlameGraph(
          data: _cpuProfile(seed),
          unit: BuiFlameSampleUnit.bytes,
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'diff_profile',
        title: 'Diff',
        description: 'Two profiles compared: red grew, green shrank.',
        defaultHeight: 420,
        codeSnippet: 'BuiFlameGraph(data: BuiProfile.diff(before, after))',
        builder: (BuildContext context, {int seed = 0}) => BuiFlameGraph(
          data: BuiProfile.diff(_cpuProfile(seed), _cpuAfterProfile(seed)),
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'diff_color_blind',
        title: 'Diff, colour-blind',
        description: 'The same diff in blue and red.',
        defaultHeight: 360,
        codeSnippet:
            'BuiFlameGraph(data: BuiProfile.diff(before, after), colorScheme: BuiFlameColors.diffColorBlind)',
        builder: (BuildContext context, {int seed = 0}) => BuiFlameGraph(
          data: BuiProfile.diff(_cpuProfile(seed), _cpuAfterProfile(seed)),
          colorScheme: BuiFlameColors.diffColorBlind,
          layout: const BuiFlamePaneLayout.single(BuiFlamePane.flameGraph),
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'call_tree',
        title: 'Call tree',
        description:
            'Expandable tree with self and total, plus its own search.',
        defaultHeight: 380,
        codeSnippet:
            'BuiFlameGraph(data: profile, layout: BuiFlamePaneLayout.single(BuiFlamePane.callTree))',
        builder: (BuildContext context, {int seed = 0}) => BuiFlameGraph(
          data: _cpuProfile(seed),
          layout: const BuiFlamePaneLayout.single(BuiFlamePane.callTree),
        ),
      ),
      BuiChartExample(
        index: 10,
        id: 'table_and_tree',
        title: 'Top table and call tree',
        description: 'Any two panes side by side.',
        defaultHeight: 380,
        codeSnippet:
            'BuiFlameGraph(data: profile, layout: BuiFlamePaneLayout.split(BuiFlamePane.topTable, BuiFlamePane.callTree))',
        builder: (BuildContext context, {int seed = 0}) => BuiFlameGraph(
          data: _cpuProfile(seed),
          layout: const BuiFlamePaneLayout.split(
            BuiFlamePane.topTable,
            BuiFlamePane.callTree,
          ),
        ),
      ),
      BuiChartExample(
        index: 11,
        id: 'stacked_panes',
        title: 'Stacked panes',
        description: 'Panes stacked vertically for tall layouts.',
        defaultHeight: 500,
        codeSnippet: 'BuiFlameGraph(data: profile, vertical: true)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiFlameGraph(data: _cpuProfile(seed), vertical: true),
      ),
      BuiChartExample(
        index: 12,
        id: 'no_collapsing',
        title: 'No collapsing',
        description: 'Every frame on its own row, no grouped chains.',
        defaultHeight: 380,
        codeSnippet: 'BuiFlameGraph(data: profile, collapsing: false)',
        builder: (BuildContext context, {int seed = 0}) => BuiFlameGraph(
          data: _cpuProfile(seed),
          collapsing: false,
          layout: const BuiFlamePaneLayout.single(BuiFlamePane.flameGraph),
        ),
      ),
      BuiChartExample(
        index: 13,
        id: 'custom_actions',
        title: 'Custom actions',
        description: 'Your own entry in the frame menu.',
        defaultHeight: 360,
        codeSnippet:
            'BuiFlameGraph(data: profile, actions: [BuiFlameFrameAction(label: "Log to console", onRun: ...)])',
        builder: (BuildContext context, {int seed = 0}) => BuiFlameGraph(
          data: _cpuProfile(seed),
          actions: <BuiFlameFrameAction>[
            BuiFlameFrameAction(
              label: 'Log to console',
              onRun: (BuiFlameSelectedFrame _) {},
            ),
          ],
          layout: const BuiFlamePaneLayout.single(BuiFlamePane.flameGraph),
        ),
      ),
      BuiChartExample(
        index: 14,
        id: 'nested_set',
        title: 'Nested set rows',
        description: 'Grafana\'s level / label / value / self format.',
        defaultHeight: 300,
        codeSnippet: 'BuiFlameGraph(data: BuiProfile.fromNestedSet(rows))',
        builder: (BuildContext context, {int seed = 0}) {
          final parseVal = _jitter(60, seed, 1);
          final lexVal = math.min(parseVal - 5.0, _jitter(50, seed, 2));
          final renderVal = _jitter(35, seed, 3);
          final totalVal = parseVal + renderVal + 5.0;
          return BuiFlameGraph(
            data: BuiProfile.fromNestedSet(<(int, String, double, double)>[
              (0, 'total', totalVal, 0),
              (1, 'main', totalVal, 5),
              (2, 'parse', parseVal, parseVal - lexVal),
              (3, 'lex', lexVal, lexVal),
              (2, 'render', renderVal, renderVal),
            ]),
            layout: const BuiFlamePaneLayout.single(BuiFlamePane.flameGraph),
          );
        },
      ),
      BuiChartExample(
        index: 15,
        id: 'live_profile',
        title: 'Live profile',
        description: 'A signal as data: the graph redraws when it changes.',
        defaultHeight: 400,
        codeSnippet:
            'BuiFlameGraph(listenableData: profileNotifier, keepFocusOnDataChange: true)',
        builder: (BuildContext context, {int seed = 0}) =>
            _LiveProfileDemo(seed: seed),
      ),
    ],
  );
}

// --- #14 Traces (14 examples) ---

BuiChartSpec _buildTracesSpec() {
  return BuiChartSpec(
    order: 14,
    slug: 'traces',
    name: 'Traces',
    tag: 'Traces',
    dartClassName: 'BuiTraces',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'one distributed trace: spans across services on a timeline',
    galleryLayout: BuiChartGalleryLayout.grid1,
    upstreamSource: 'addons/bui-charts/src/traces/',
    doc: kTracesDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'full_view',
        title: 'Trace view',
        description:
            'Header, minimap, filters and the span timeline. Click a span for its details.',
        defaultHeight: 480,
        codeSnippet: 'BuiTraces(data: BuiTrace.fromSpans(checkoutSpans))',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTraces(data: _checkoutTrace(seed)),
      ),
      BuiChartExample(
        index: 1,
        id: 'embedded',
        title: 'Embedded',
        description:
            'hideHeaderDetails keeps only the title above the timeline.',
        defaultHeight: 340,
        codeSnippet: 'BuiTraces(data: trace, hideHeaderDetails: true)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTraces(data: _checkoutTrace(seed), hideHeaderDetails: true),
      ),
      BuiChartExample(
        index: 2,
        id: 'errors_only',
        title: 'Errors only',
        description: 'Preset filters: status = error, showing matches only.',
        defaultHeight: 400,
        codeSnippet:
            'BuiTraces(data: trace, filters: BuiSpanFilters().withTag("status", BuiSpanFilterOp.eq, "error").withMatchesOnly(true))',
        builder: (BuildContext context, {int seed = 0}) => BuiTraces(
          data: _checkoutTrace(seed),
          filters: const BuiSpanFilters()
              .withTag('status', BuiSpanFilterOp.eq, 'error')
              .withMatchesOnly(true),
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'critical_path',
        title: 'Critical path',
        description: 'Only spans on the critical path match.',
        defaultHeight: 420,
        codeSnippet:
            'BuiTraces(data: trace, filters: BuiSpanFilters().withCriticalPathOnly(true))',
        builder: (BuildContext context, {int seed = 0}) => BuiTraces(
          data: _checkoutTrace(seed),
          filters: const BuiSpanFilters().withCriticalPathOnly(true),
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'text_search',
        title: 'Search',
        description:
            'Free text plus a duration filter; step through matches with the arrows.',
        defaultHeight: 420,
        codeSnippet:
            'BuiTraces(data: trace, filters: BuiSpanFilters().withText("redis postgres").withDuration(BuiSpanFilterOp.ge, "50ms"))',
        builder: (BuildContext context, {int seed = 0}) => BuiTraces(
          data: _checkoutTrace(seed),
          filters: const BuiSpanFilters()
              .withText('redis postgres')
              .withDuration(BuiSpanFilterOp.ge, '50ms'),
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'focused',
        title: 'Focused span',
        description: 'Opens and scrolls to a span by id.',
        defaultHeight: 460,
        codeSnippet: 'BuiTraces(data: trace, focusedSpan: "payment-db")',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTraces(data: _checkoutTrace(seed), focusedSpan: 'payment-db'),
      ),
      BuiChartExample(
        index: 6,
        id: 'tag_labels',
        title: 'Labels from a tag',
        description:
            'A tag instead of the duration next to each name, with a narrow name column.',
        defaultHeight: 340,
        codeSnippet:
            'BuiTraces(data: trace, hideHeaderDetails: true, barLabel: BuiSpanBarLabel.tag("db.system"), nameColumn: 0.3)',
        builder: (BuildContext context, {int seed = 0}) => BuiTraces(
          data: _checkoutTrace(seed),
          hideHeaderDetails: true,
          barLabel: const BuiSpanBarLabel.tag('db.system'),
          nameColumn: 0.3,
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'share_and_actions',
        title: 'Share link and actions',
        description: 'Your own buttons in the span details, plus a Share link.',
        defaultHeight: 420,
        codeSnippet:
            'BuiTraces(data: trace, shareLink: (t, s) => "https://traces.example.com/\$t?span=\$s", focusedSpan: "pay")',
        builder: (BuildContext context, {int seed = 0}) => BuiTraces(
          data: _checkoutTrace(seed),
          hideHeaderDetails: true,
          shareLink: (String t, String s) =>
              'https://traces.example.com/$t?span=$s',
          actions: <BuiSpanAction>[
            BuiSpanAction(label: 'Logs', onRun: (BuiSelectedSpan _) {}),
          ],
          focusedSpan: 'pay',
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'jaeger',
        title: 'From Jaeger JSON',
        description: 'BuiTrace.fromJaegerJson reads a Jaeger API response.',
        defaultHeight: 340,
        codeSnippet: 'BuiTraces(data: BuiTrace.fromJaegerJson(jaegerJson))',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTraces(data: BuiTrace.fromJaegerJson(_kJaegerJson)),
      ),
      BuiChartExample(
        index: 9,
        id: 'otlp',
        title: 'From OTLP JSON',
        description:
            'BuiTrace.fromOtlpJson reads OpenTelemetry\'s JSON export.',
        defaultHeight: 340,
        codeSnippet: 'BuiTraces(data: BuiTrace.fromOtlpJson(otlpJson))',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTraces(data: BuiTrace.fromOtlpJson(_kOtlpJson)),
      ),
      BuiChartExample(
        index: 10,
        id: 'large',
        title: '601 spans',
        description: 'Only the visible rows are drawn.',
        defaultHeight: 460,
        codeSnippet: 'BuiTraces(data: bigTrace601Spans)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTraces(data: _bigTrace(seed)),
      ),
      BuiChartExample(
        index: 11,
        id: 'live',
        title: 'Live data',
        description:
            'A signal as data: the view updates when the trace changes.',
        defaultHeight: 400,
        codeSnippet:
            'BuiTraces(listenableData: traceNotifier, hideHeaderDetails: true)',
        builder: (BuildContext context, {int seed = 0}) =>
            _LiveTraceDemo(seed: seed),
      ),
      BuiChartExample(
        index: 12,
        id: 'summary',
        title: 'Summary spans',
        description: 'Aggregated spans from Grafana\'s adaptive traces.',
        defaultHeight: 320,
        codeSnippet: 'BuiTraces(data: BuiTrace.fromSpans(summarySpans))',
        builder: (BuildContext context, {int seed = 0}) => BuiTraces(
          data: BuiTrace.fromSpans(<BuiSpanRow>[
            _mkSpan('s0', 'gateway', 'GET /feed', 0, 400, seed: seed, salt: 1),
            _mkSpan('s1', 'feed', 'LoadPosts', 20, 300, seed: seed, salt: 2)
                .withParent('s0')
                .withTag('aggregation.is_summary', true)
                .withTag('aggregation.span_count', 48)
                .withTag('aggregation.duration_min_ns', 2000000.0)
                .withTag('aggregation.duration_median_ns', 6000000.0)
                .withTag('aggregation.duration_max_ns', 41000000.0),
            _mkSpan(
              's2',
              'feed',
              'Rank',
              330,
              50,
              seed: seed,
              salt: 3,
            ).withParent('s0'),
          ]),
        ),
      ),
      BuiChartExample(
        index: 13,
        id: 'empty',
        title: 'Empty',
        description: 'What an empty trace shows.',
        defaultHeight: 160,
        codeSnippet: 'BuiTraces(data: const BuiTrace.empty())',
        builder: (BuildContext context, {int seed = 0}) =>
            const BuiTraces(data: BuiTrace.empty()),
      ),
    ],
  );
}

// --- #15 Node Graph (13 examples) ---

BuiChartSpec _buildNodeGraphSpec() {
  return BuiChartSpec(
    order: 15,
    slug: 'node-graph',
    name: 'Node Graph',
    tag: 'NodeGraph',
    dartClassName: 'BuiNodeGraph',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'services and the calls between them, with health arcs',
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/node_graph/',
    doc: kNodeGraphDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'service_map',
        title: 'Service map',
        description:
            'Services left to right in layers, with success and error arcs. Hover a node or an edge.',
        defaultHeight: 340,
        codeSnippet:
            'BuiNodeGraph(nodes: services, edges: calls, arcs: healthArcs)',
        builder: (BuildContext context, {int seed = 0}) => BuiNodeGraph(
          nodes: _serviceNodes(1, seed),
          edges: _serviceCalls(1, seed),
          arcs: _kHealthArcs,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'force',
        title: 'Force layout',
        description: 'The same services placed by a force simulation.',
        defaultHeight: 340,
        codeSnippet:
            'BuiNodeGraph(nodes: services, edges: calls, arcs: healthArcs, layout: BuiNodeGraphLayout.force)',
        builder: (BuildContext context, {int seed = 0}) => BuiNodeGraph(
          nodes: _serviceNodes(2, seed),
          edges: _serviceCalls(2, seed),
          arcs: _kHealthArcs,
          layout: BuiNodeGraphLayout.force,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'grid',
        title: 'Grid layout',
        description:
            'Nodes in a grid. Click an arc in the legend to sort by it.',
        defaultHeight: 340,
        codeSnippet:
            'BuiNodeGraph(nodes: services, edges: calls, arcs: healthArcs, layout: BuiNodeGraphLayout.grid)',
        builder: (BuildContext context, {int seed = 0}) => BuiNodeGraph(
          nodes: _serviceNodes(3, seed),
          edges: _serviceCalls(3, seed),
          arcs: _kHealthArcs,
          layout: BuiNodeGraphLayout.grid,
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'colors',
        title: 'Node colours',
        description: 'No arcs: each node\'s outline in its own colour.',
        defaultHeight: 340,
        codeSnippet: 'BuiNodeGraph(nodes: coloredNodes, edges: calls)',
        builder: (BuildContext context, {int seed = 0}) {
          const palette = <Color>[
            Color(0xFF1E66F5),
            Color(0xFF40A02B),
            Color(0xFFDF8E1D),
            Color(0xFF8839EF),
            Color(0xFFD20F39),
            Color(0xFF04A5E5),
            Color(0xFFEA76CB),
            Color(0xFF179299),
          ];
          final base = _serviceNodes(4, seed);
          return BuiNodeGraph(
            nodes: <BuiNodeGraphNode>[
              for (var i = 0; i < base.length; i++)
                base[i]
                    .withArcs(const <double>[])
                    .withColor(palette[i % palette.length]),
            ],
            edges: _serviceCalls(4, seed),
          );
        },
      ),
      BuiChartExample(
        index: 4,
        id: 'highlighted',
        title: 'Highlighted',
        description: 'A highlighted node and the edges into it.',
        defaultHeight: 340,
        codeSnippet:
            'BuiNodeGraph(nodes: nodesWithHighlight, edges: edgesWithHighlight, arcs: healthArcs)',
        builder: (BuildContext context, {int seed = 0}) => BuiNodeGraph(
          nodes: <BuiNodeGraphNode>[
            for (final n in _serviceNodes(5, seed))
              n.withHighlighted(n.id == 'payments'),
          ],
          edges: <BuiNodeGraphEdge>[
            for (final e in _serviceCalls(5, seed))
              e.withHighlighted(e.target == 'payments'),
          ],
          arcs: _kHealthArcs,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'edge_styles',
        title: 'Edge styles',
        description: 'Thicker, coloured and dashed edges.',
        defaultHeight: 340,
        codeSnippet: 'BuiNodeGraph(nodes: services, edges: styledEdges)',
        builder: (BuildContext context, {int seed = 0}) {
          final baseEdges = _serviceCalls(6, seed);
          return BuiNodeGraph(
            nodes: _serviceNodes(6, seed),
            edges: <BuiNodeGraphEdge>[
              for (var i = 0; i < baseEdges.length; i++)
                (i % 3 == 0)
                    ? baseEdges[i]
                          .withThickness(1.0 + (i % 4))
                          .withDashed(true)
                          .withColor(const Color(0xFF8839EF))
                    : baseEdges[i].withThickness(1.0 + (i % 4)),
            ],
            arcs: _kHealthArcs,
          );
        },
      ),
      BuiChartExample(
        index: 6,
        id: 'sizes',
        title: 'Node sizes',
        description: 'A radius per node.',
        defaultHeight: 340,
        codeSnippet: 'BuiNodeGraph(nodes: sizedNodes, edges: calls)',
        builder: (BuildContext context, {int seed = 0}) {
          final base = _serviceNodes(7, seed);
          return BuiNodeGraph(
            nodes: <BuiNodeGraphNode>[
              for (var i = 0; i < base.length; i++)
                base[i].withRadius(25.0 + (i % 4) * 10.0),
            ],
            edges: _serviceCalls(7, seed),
            arcs: _kHealthArcs,
          );
        },
      ),
      BuiChartExample(
        index: 7,
        id: 'node_limit',
        title: 'Node limit',
        description:
            '61 nodes shown 19 at a time; click a marker to explore further.',
        defaultHeight: 340,
        codeSnippet:
            'BuiNodeGraph(nodes: pipelineNodes, edges: pipelineEdges, nodeLimit: 19)',
        builder: (BuildContext context, {int seed = 0}) {
          final (nodes, edges) = _graphPipelines(6, 10, seed);
          return BuiNodeGraph(
            nodes: nodes,
            edges: edges,
            nodeLimit: 19,
            arcs: const <BuiNodeGraphArcSection>[
              BuiNodeGraphArcSection('load', Color(0xFF1E66F5)),
            ],
          );
        },
      ),
      BuiChartExample(
        index: 8,
        id: 'callbacks',
        title: 'Click callbacks',
        description:
            'onNodeClick and onEdgeClick instead of the details popover.',
        defaultHeight: 340,
        codeSnippet:
            'BuiNodeGraph(nodes: services, edges: calls, onNodeClick: ..., onEdgeClick: ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            _NodeGraphCallbacksDemo(seed: seed),
      ),
      BuiChartExample(
        index: 9,
        id: 'numbers',
        title: 'Number formats',
        description: 'Numeric stats formatted with BuiNodeGraphStatFormats.',
        defaultHeight: 340,
        codeSnippet:
            'BuiNodeGraph(nodes: numericNodes, edges: numericEdges, formats: BuiNodeGraphStatFormats(...))',
        builder: (BuildContext context, {int seed = 0}) {
          final baseNodes = _serviceNodes(9, seed);
          final baseEdges = _serviceCalls(9, seed);
          return BuiNodeGraph(
            nodes: <BuiNodeGraphNode>[
              for (var i = 0; i < baseNodes.length; i++)
                baseNodes[i]
                    .withMainStat(50.0 + _noise(i + seed * 7) * 500.0)
                    .withSecondaryStat(_noise(i + 30 + seed * 7) * 80.0),
            ],
            edges: <BuiNodeGraphEdge>[
              for (var i = 0; i < baseEdges.length; i++)
                baseEdges[i]
                    .withMainStat(_noise(i + 60 + seed * 7) * 20.0)
                    .withSecondaryStat(''),
            ],
            arcs: _kHealthArcs,
            formats: BuiNodeGraphStatFormats(
              nodeMain: (double v) => '${v.round()} req/s',
              nodeSecondary: (double v) => '${v.toStringAsFixed(1)} ms',
              edgeMain: (double v) => '${v.toStringAsFixed(1)} ms',
            ),
          );
        },
      ),
      BuiChartExample(
        index: 10,
        id: 'cycles',
        title: 'Cycles',
        description: 'The layered layout handles loops.',
        defaultHeight: 320,
        codeSnippet: 'BuiNodeGraph(nodes: cyclicNodes, edges: cyclicEdges)',
        builder: (BuildContext context, {int seed = 0}) => BuiNodeGraph(
          nodes: <BuiNodeGraphNode>[
            for (final id in const <String>['a', 'b', 'c', 'd', 'e'])
              BuiNodeGraphNode(id).withMainStat(id.toUpperCase()),
          ],
          edges: const <BuiNodeGraphEdge>[
            BuiNodeGraphEdge('a', 'b'),
            BuiNodeGraphEdge('b', 'c'),
            BuiNodeGraphEdge('c', 'a'),
            BuiNodeGraphEdge('c', 'd'),
            BuiNodeGraphEdge('d', 'e'),
            BuiNodeGraphEdge('e', 'c'),
          ],
        ),
      ),
      BuiChartExample(
        index: 11,
        id: 'greedy',
        title: 'Greedy zoom',
        description: 'The wheel zooms without holding Ctrl; no legend.',
        defaultHeight: 340,
        codeSnippet:
            'BuiNodeGraph(nodes: treeNodes, edges: treeEdges, zoomMode: BuiZoomMode.greedy, legend: false)',
        builder: (BuildContext context, {int seed = 0}) {
          final (nodes, edges) = _graphTree(30, seed);
          return BuiNodeGraph(
            nodes: nodes,
            edges: edges,
            zoomMode: BuiZoomMode.greedy,
            legend: false,
            arcs: const <BuiNodeGraphArcSection>[
              BuiNodeGraphArcSection('load', Color(0xFFDF8E1D)),
            ],
          );
        },
      ),
      BuiChartExample(
        index: 12,
        id: 'live',
        title: 'Live data',
        description: 'Signals as data: the stats update in place.',
        defaultHeight: 360,
        codeSnippet:
            'BuiNodeGraph(listenableNodes: nodesNotifier, listenableEdges: edgesNotifier)',
        builder: (BuildContext context, {int seed = 0}) =>
            _LiveNodeGraphDemo(seed: seed),
      ),
    ],
  );
}

// --- #46 Sankey (10 examples) ---

BuiChartSpec _buildSankeySpec() {
  return BuiChartSpec(
    order: 46,
    slug: 'sankey',
    name: 'Sankey',
    tag: 'Sankey',
    dartClassName: 'BuiSankey',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/flow.rs',
    doc: kSankeyDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'energy_flow',
        title: 'Energy flows',
        description: 'Sources to uses; hover a node or a band for its amount.',
        codeSnippet:
            'BuiSankey(data: energyFlows, source: (f) => f.from, target: (f) => f.to, value: (f) => f.amount)',
        builder: (BuildContext context, {int seed = 0}) => BuiSankey<_FlowRow>(
          data: _flowDataset(_kEnergyLinks, seed),
          source: (_FlowRow f) => f.from,
          target: (_FlowRow f) => f.to,
          value: (_FlowRow f) => f.amount,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'budget',
        title: 'Household budget',
        description: 'Income into one budget and out into categories.',
        codeSnippet:
            'BuiSankey(data: budgetFlows, nodeWidth: 18, linkOpacity: 0.55, ...)',
        builder: (BuildContext context, {int seed = 0}) => BuiSankey<_FlowRow>(
          data: _flowDataset(const <(String, String, double)>[
            ('Salary', 'Budget', 4200),
            ('Freelance', 'Budget', 900),
            ('Budget', 'Rent', 1600),
            ('Budget', 'Food', 700),
            ('Budget', 'Savings', 1500),
            ('Budget', 'Transport', 300),
            ('Budget', 'Fun', 1000),
          ], seed),
          source: (_FlowRow f) => f.from,
          target: (_FlowRow f) => f.to,
          value: (_FlowRow f) => f.amount,
          nodeWidth: 18,
          linkOpacity: 0.55,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'funnel_flow',
        title: 'Acquisition',
        description: 'Where visitors come from and where they go.',
        codeSnippet: 'BuiSankey(data: acquisitionFlows, nodePadding: 24, ...)',
        builder: (BuildContext context, {int seed = 0}) => BuiSankey<_FlowRow>(
          data: _flowDataset(const <(String, String, double)>[
            ('Ads', 'Visit', 600),
            ('Search', 'Visit', 900),
            ('Visit', 'Sign-up', 500),
            ('Visit', 'Bounce', 1000),
            ('Sign-up', 'Paid', 120),
            ('Sign-up', 'Free', 380),
          ], seed),
          source: (_FlowRow f) => f.from,
          target: (_FlowRow f) => f.to,
          value: (_FlowRow f) => f.amount,
          nodePadding: 24,
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'thin_links',
        title: 'Thin links',
        description: 'Narrow nodes and faint bands.',
        codeSnippet:
            'BuiSankey(data: energyFlows, nodeWidth: 6, linkOpacity: 0.2, ...)',
        builder: (BuildContext context, {int seed = 0}) => BuiSankey<_FlowRow>(
          data: _flowDataset(_kEnergyLinks, seed),
          source: (_FlowRow f) => f.from,
          target: (_FlowRow f) => f.to,
          value: (_FlowRow f) => f.amount,
          nodeWidth: 6,
          linkOpacity: 0.2,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'no_tooltip',
        title: 'No tooltip',
        description: 'Tight node spacing and no hover tooltip.',
        codeSnippet:
            'BuiSankey(data: energyFlows, nodePadding: 4, tooltip: BuiTooltipConfig.hidden(), ...)',
        builder: (BuildContext context, {int seed = 0}) => BuiSankey<_FlowRow>(
          data: _flowDataset(_kEnergyLinks, seed),
          source: (_FlowRow f) => f.from,
          target: (_FlowRow f) => f.to,
          value: (_FlowRow f) => f.amount,
          nodePadding: 4,
          tooltip: const BuiTooltipConfig.hidden(),
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'water',
        title: 'Water supply',
        description: 'From rivers and wells to users and losses.',
        codeSnippet: 'BuiSankey(data: waterFlows, nodeWidth: 16, ...)',
        builder: (BuildContext context, {int seed = 0}) => BuiSankey<_FlowRow>(
          data: _flowDataset(const <(String, String, double)>[
            ('Rivers', 'Treatment', 700),
            ('Wells', 'Treatment', 300),
            ('Treatment', 'Households', 520),
            ('Treatment', 'Farms', 280),
            ('Treatment', 'Industry', 140),
            ('Treatment', 'Leaks', 60),
            ('Households', 'Sewage', 400),
            ('Industry', 'Sewage', 90),
          ], seed),
          source: (_FlowRow f) => f.from,
          target: (_FlowRow f) => f.to,
          value: (_FlowRow f) => f.amount,
          nodeWidth: 16,
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'supply_chain',
        title: 'Supply chain',
        description: 'Grain through a mill to shops and pubs.',
        codeSnippet:
            'BuiSankey(data: supplyFlows, nodePadding: 20, linkOpacity: 0.5, ...)',
        builder: (BuildContext context, {int seed = 0}) => BuiSankey<_FlowRow>(
          data: _flowDataset(const <(String, String, double)>[
            ('Farms', 'Mill', 800),
            ('Imports', 'Mill', 200),
            ('Mill', 'Bakery', 650),
            ('Mill', 'Brewery', 250),
            ('Mill', 'Waste', 100),
            ('Bakery', 'Supermarkets', 420),
            ('Bakery', 'Cafes', 230),
            ('Brewery', 'Supermarkets', 150),
            ('Brewery', 'Pubs', 100),
          ], seed),
          source: (_FlowRow f) => f.from,
          target: (_FlowRow f) => f.to,
          value: (_FlowRow f) => f.amount,
          nodePadding: 20,
          linkOpacity: 0.5,
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'income',
        title: 'Income statement',
        description: 'Revenue down to net income, wider nodes.',
        codeSnippet: 'BuiSankey(data: incomeFlows, nodeWidth: 20, ...)',
        builder: (BuildContext context, {int seed = 0}) => BuiSankey<_FlowRow>(
          data: _flowDataset(const <(String, String, double)>[
            ('Products', 'Revenue', 620),
            ('Services', 'Revenue', 280),
            ('Revenue', 'Cost of sales', 340),
            ('Revenue', 'Gross profit', 560),
            ('Gross profit', 'Operating costs', 380),
            ('Gross profit', 'Operating profit', 180),
            ('Operating profit', 'Tax', 45),
            ('Operating profit', 'Net income', 135),
          ], seed),
          source: (_FlowRow f) => f.from,
          target: (_FlowRow f) => f.to,
          value: (_FlowRow f) => f.amount,
          nodeWidth: 20,
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'admissions',
        title: 'University admissions',
        description: 'Applicants narrowed to enrolled students by subject.',
        codeSnippet: 'BuiSankey(data: admissionFlows, ...)',
        builder: (BuildContext context, {int seed = 0}) => BuiSankey<_FlowRow>(
          data: _flowDataset(const <(String, String, double)>[
            ('Applicants', 'Admitted', 3200),
            ('Applicants', 'Rejected', 6800),
            ('Admitted', 'Enrolled', 1800),
            ('Admitted', 'Declined', 1400),
            ('Enrolled', 'Science', 800),
            ('Enrolled', 'Arts', 450),
            ('Enrolled', 'Business', 550),
          ], seed),
          source: (_FlowRow f) => f.from,
          target: (_FlowRow f) => f.to,
          value: (_FlowRow f) => f.amount,
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'emissions',
        title: 'Emissions',
        description: 'Fuel to sector emissions with loose spacing.',
        codeSnippet:
            'BuiSankey(data: emissionFlows, nodeWidth: 10, nodePadding: 32, linkOpacity: 0.65, ...)',
        builder: (BuildContext context, {int seed = 0}) => BuiSankey<_FlowRow>(
          data: _flowDataset(const <(String, String, double)>[
            ('Coal', 'Power', 9),
            ('Gas', 'Power', 5),
            ('Gas', 'Buildings', 4),
            ('Oil', 'Transport', 11),
            ('Oil', 'Industry', 3),
            ('Power', 'Buildings', 6),
            ('Power', 'Industry', 8),
          ], seed),
          source: (_FlowRow f) => f.from,
          target: (_FlowRow f) => f.to,
          value: (_FlowRow f) => f.amount,
          nodeWidth: 10,
          nodePadding: 32,
          linkOpacity: 0.65,
        ),
      ),
    ],
  );
}

// --- #47 Sankey Matrix (11 examples) ---

BuiChartSpec _buildSankeyMatrixSpec() {
  return BuiChartSpec(
    order: 47,
    slug: 'sankey-matrix',
    name: 'Sankey Matrix',
    tag: 'SankeyMatrix',
    dartClassName: 'BuiSankeyMatrix',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.hybrid,
    blurb:
        'Flows between two sets with exact values, and grouped networks sized by value.',
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/hybrid.rs',
    doc: kSankeyMatrixDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'migration_flows',
        title: 'Migration',
        description:
            'Rows are origins, columns destinations. The band leaving each row thins as its flow is spent.',
        codeSnippet:
            'BuiSankeyMatrix(data: migration, source: (f) => f.from, target: (f) => f.to, value: (f) => f.amount)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyMatrix<_FlowRow>(
              data: _flowDataset(_kMigrationMatrix, seed),
              source: (_FlowRow f) => f.from,
              target: (_FlowRow f) => f.to,
              value: (_FlowRow f) => f.amount,
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'department_spend',
        title: 'Department spend',
        description:
            'Square area is the amount; hover for the shares of row, column and total.',
        codeSnippet: 'BuiSankeyMatrix(data: spend, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyMatrix<_FlowRow>(
              data: _flowDataset(_kSpendMatrix, seed),
              source: (_FlowRow f) => f.from,
              target: (_FlowRow f) => f.to,
              value: (_FlowRow f) => f.amount,
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'site_traffic',
        title: 'Site traffic',
        description:
            'Visits by source and landing page. Bars above the columns are page totals.',
        codeSnippet: 'BuiSankeyMatrix(data: traffic, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyMatrix<_FlowRow>(
              data: _flowDataset(_kTrafficMatrix, seed),
              source: (_FlowRow f) => f.from,
              target: (_FlowRow f) => f.to,
              value: (_FlowRow f) => f.amount,
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'course_grades',
        title: 'Course grades',
        description: 'Students per mark in each course.',
        codeSnippet: 'BuiSankeyMatrix(data: grades, ...)',
        builder: (BuildContext context, {int seed = 0}) {
          const courses = <String>[
            'Maths',
            'Physics',
            'Biology',
            'History',
            'Art',
          ];
          const marks = <String>['A', 'B', 'C', 'D', 'F'];
          final rows = <_FlowRow>[];
          for (var c = 0; c < courses.length; c++) {
            for (var m = 0; m < marks.length; m++) {
              final bias = (m - c * 0.5).abs();
              final val = math.max(
                1.0,
                (3.0 + _noise(c * 7 + m + seed * 13) * 30.0 - bias * 3.0)
                    .roundToDouble(),
              );
              rows.add(_FlowRow(courses[c], marks[m], val));
            }
          }
          return BuiSankeyMatrix<_FlowRow>(
            data: BuiDataset<_FlowRow>.list(rows),
            source: (_FlowRow f) => f.from,
            target: (_FlowRow f) => f.to,
            value: (_FlowRow f) => f.amount,
          );
        },
      ),
      BuiChartExample(
        index: 4,
        id: 'energy_use',
        title: 'Energy use',
        description: 'Fuel into sector, in terawatt-hours.',
        codeSnippet: 'BuiSankeyMatrix(data: energy, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyMatrix<_FlowRow>(
              data: _flowDataset(const <(String, String, double)>[
                ('Coal', 'Industry', 120),
                ('Coal', 'Power', 340),
                ('Gas', 'Homes', 210),
                ('Gas', 'Industry', 150),
                ('Gas', 'Power', 260),
                ('Oil', 'Transport', 520),
                ('Oil', 'Industry', 90),
                ('Wind', 'Power', 130),
                ('Solar', 'Power', 85),
                ('Solar', 'Homes', 30),
                ('Nuclear', 'Power', 160),
              ], seed),
              source: (_FlowRow f) => f.from,
              target: (_FlowRow f) => f.to,
              value: (_FlowRow f) => f.amount,
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'plain',
        title: 'Without values',
        description: 'showValues off leaves only the squares.',
        codeSnippet: 'BuiSankeyMatrix(data: migration, showValues: false, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyMatrix<_FlowRow>(
              data: _flowDataset(_kMigrationMatrix, seed),
              source: (_FlowRow f) => f.from,
              target: (_FlowRow f) => f.to,
              value: (_FlowRow f) => f.amount,
              showValues: false,
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'legend_right',
        title: 'Legend on the right',
        description:
            'Click a row in the legend to hide it; the matrix re-scales.',
        codeSnippet:
            'BuiSankeyMatrix(data: spend, legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right), ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyMatrix<_FlowRow>(
              data: _flowDataset(_kSpendMatrix, seed),
              source: (_FlowRow f) => f.from,
              target: (_FlowRow f) => f.to,
              value: (_FlowRow f) => f.amount,
              legend: const BuiLegendConfig.list(
                placement: BuiLegendPlacement.right,
              ),
            ),
      ),
      BuiChartExample(
        index: 7,
        id: 'no_legend',
        title: 'No legend',
        description: 'Row names are already on the left.',
        codeSnippet:
            'BuiSankeyMatrix(data: traffic, legend: BuiLegendConfig.hidden(), ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyMatrix<_FlowRow>(
              data: _flowDataset(_kTrafficMatrix, seed),
              source: (_FlowRow f) => f.from,
              target: (_FlowRow f) => f.to,
              value: (_FlowRow f) => f.amount,
              legend: const BuiLegendConfig.hidden(),
            ),
      ),
      BuiChartExample(
        index: 8,
        id: 'twelve_columns',
        title: 'Twelve columns',
        description: 'Wide matrices keep their squares readable.',
        codeSnippet:
            'BuiSankeyMatrix(data: monthlyMatrix, showValues: false, ...)',
        builder: (BuildContext context, {int seed = 0}) {
          const months = <String>[
            'Jan',
            'Feb',
            'Mar',
            'Apr',
            'May',
            'Jun',
            'Jul',
            'Aug',
            'Sep',
            'Oct',
            'Nov',
            'Dec',
          ];
          const rowsNames = <String>['Alpha', 'Beta', 'Gamma', 'Delta'];
          final rows = <_FlowRow>[
            for (var r = 0; r < rowsNames.length; r++)
              for (var c = 0; c < months.length; c++)
                _FlowRow(
                  rowsNames[r],
                  months[c],
                  (10.0 + _noise(r * 31 + c + seed * 17) * 90.0)
                      .roundToDouble(),
                ),
          ];
          return BuiSankeyMatrix<_FlowRow>(
            data: BuiDataset<_FlowRow>.list(rows),
            source: (_FlowRow f) => f.from,
            target: (_FlowRow f) => f.to,
            value: (_FlowRow f) => f.amount,
            showValues: false,
          );
        },
      ),
      BuiChartExample(
        index: 9,
        id: 'sparse_matrix',
        title: 'Sparse',
        description: 'Empty cells stay empty.',
        codeSnippet: 'BuiSankeyMatrix(data: sparseFlows, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyMatrix<_FlowRow>(
              data: _flowDataset(const <(String, String, double)>[
                ('A', 'X', 40),
                ('B', 'Y', 25),
                ('C', 'Z', 60),
                ('A', 'Z', 10),
                ('C', 'X', 5),
              ], seed),
              source: (_FlowRow f) => f.from,
              target: (_FlowRow f) => f.to,
              value: (_FlowRow f) => f.amount,
            ),
      ),
      BuiChartExample(
        index: 10,
        id: 'two_plans',
        title: 'Two rows',
        description: 'Even a pair of rows reads as a Sankey.',
        codeSnippet: 'BuiSankeyMatrix(data: planTransitions, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyMatrix<_FlowRow>(
              data: _flowDataset(const <(String, String, double)>[
                ('Free', 'Stay', 820),
                ('Free', 'Upgrade', 140),
                ('Free', 'Churn', 310),
                ('Paid', 'Stay', 1900),
                ('Paid', 'Churn', 120),
              ], seed),
              source: (_FlowRow f) => f.from,
              target: (_FlowRow f) => f.to,
              value: (_FlowRow f) => f.amount,
            ),
      ),
    ],
  );
}

// --- #48 Treemap Force (12 examples) ---

BuiChartSpec _buildTreemapForceSpec() {
  return BuiChartSpec(
    order: 48,
    slug: 'treemap-force',
    name: 'Treemap Force',
    tag: 'TreemapForce',
    dartClassName: 'BuiTreemapForce',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.hybrid,
    blurb:
        'Flows between two sets with exact values, and grouped networks sized by value.',
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/hybrid.rs',
    doc: kTreemapForceDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'microservices',
        title: 'Microservices',
        description:
            'Each team is a treemap cell sized by its nodes\' values; calls are pulled across cells.',
        codeSnippet:
            'BuiTreemapForce(data: services, name: (n) => n.name, group: (n) => n.group, value: (n) => n.value, links: serviceLinks)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTreemapForce<_TreemapNode>(
              data: BuiDataset<_TreemapNode>.list(_microservicesNodes(seed)),
              name: (_TreemapNode n) => n.name,
              group: (_TreemapNode n) => n.group,
              value: (_TreemapNode n) => n.value,
              links: _kMicroserviceLinks,
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'unlinked',
        title: 'No links',
        description: 'Without links, nodes just pack into their cells.',
        codeSnippet: 'BuiTreemapForce(data: services, links: const [], ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTreemapForce<_TreemapNode>(
              data: BuiDataset<_TreemapNode>.list(_microservicesNodes(seed)),
              name: (_TreemapNode n) => n.name,
              group: (_TreemapNode n) => n.group,
              value: (_TreemapNode n) => n.value,
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'without_labels',
        title: 'Without labels',
        description: 'showLabels off keeps only the circles.',
        codeSnippet:
            'BuiTreemapForce(data: services, links: serviceLinks, showLabels: false, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTreemapForce<_TreemapNode>(
              data: BuiDataset<_TreemapNode>.list(_microservicesNodes(seed)),
              name: (_TreemapNode n) => n.name,
              group: (_TreemapNode n) => n.group,
              value: (_TreemapNode n) => n.value,
              links: _kMicroserviceLinks,
              showLabels: false,
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'loose',
        title: 'Loose',
        description: 'distance 40 holds linked nodes further apart.',
        codeSnippet:
            'BuiTreemapForce(data: services, links: serviceLinks, distance: 40, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTreemapForce<_TreemapNode>(
              data: BuiDataset<_TreemapNode>.list(_microservicesNodes(seed)),
              name: (_TreemapNode n) => n.name,
              group: (_TreemapNode n) => n.group,
              value: (_TreemapNode n) => n.value,
              links: _kMicroserviceLinks,
              distance: 40,
            ),
      ),
      BuiChartExample(
        index: 4,
        id: 'tight',
        title: 'Tight',
        description: 'distance 2 pulls linked nodes together.',
        codeSnippet:
            'BuiTreemapForce(data: services, links: serviceLinks, distance: 2, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTreemapForce<_TreemapNode>(
              data: BuiDataset<_TreemapNode>.list(_microservicesNodes(seed)),
              name: (_TreemapNode n) => n.name,
              group: (_TreemapNode n) => n.group,
              value: (_TreemapNode n) => n.value,
              links: _kMicroserviceLinks,
              distance: 2,
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'legend_right',
        title: 'Legend on the right',
        description: 'Click a team to hide it; the remaining cells grow.',
        codeSnippet:
            'BuiTreemapForce(data: services, legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right), ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTreemapForce<_TreemapNode>(
              data: BuiDataset<_TreemapNode>.list(_microservicesNodes(seed)),
              name: (_TreemapNode n) => n.name,
              group: (_TreemapNode n) => n.group,
              value: (_TreemapNode n) => n.value,
              links: _kMicroserviceLinks,
              legend: const BuiLegendConfig.list(
                placement: BuiLegendPlacement.right,
              ),
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'no_legend',
        title: 'No legend',
        description: 'Cell titles already name the groups.',
        codeSnippet:
            'BuiTreemapForce(data: services, legend: BuiLegendConfig.hidden(), ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTreemapForce<_TreemapNode>(
              data: BuiDataset<_TreemapNode>.list(_microservicesNodes(seed)),
              name: (_TreemapNode n) => n.name,
              group: (_TreemapNode n) => n.group,
              value: (_TreemapNode n) => n.value,
              links: _kMicroserviceLinks,
              legend: const BuiLegendConfig.hidden(),
            ),
      ),
      BuiChartExample(
        index: 7,
        id: 'crates',
        title: 'Modules',
        description: 'Random weighted links between module nodes.',
        codeSnippet:
            'BuiTreemapForce(data: crateModules, links: wiredLinks, ...)',
        builder: (BuildContext context, {int seed = 0}) {
          final items = _mkTreemapNodes(const <
            (String, List<(String, double)>)
          >[
            (
              'core',
              <(String, double)>[
                ('alloc', 30),
                ('hash', 12),
                ('iter', 22),
                ('fmt', 18),
              ],
            ),
            ('net', <(String, double)>[('http', 28), ('tls', 16), ('dns', 8)]),
            ('fs', <(String, double)>[('path', 9), ('watch', 6), ('walk', 11)]),
            ('cli', <(String, double)>[('args', 7), ('shell', 5)]),
          ], seed);
          return BuiTreemapForce<_TreemapNode>(
            data: BuiDataset<_TreemapNode>.list(items),
            name: (_TreemapNode n) => n.name,
            group: (_TreemapNode n) => n.group,
            value: (_TreemapNode n) => n.value,
            links: _wiredLinks(items.length, 14, 4, seed),
          );
        },
      ),
      BuiChartExample(
        index: 8,
        id: 'teams',
        title: 'Teams',
        description: 'Who works with whom across three teams.',
        codeSnippet: 'BuiTreemapForce(data: people, links: collabLinks, ...)',
        builder: (BuildContext context, {int seed = 0}) {
          final items = _mkTreemapNodes(
            const <(String, List<(String, double)>)>[
              (
                'Design',
                <(String, double)>[
                  ('Ana', 5),
                  ('Bo', 3),
                  ('Chi', 4),
                  ('Dee', 2),
                ],
              ),
              (
                'Build',
                <(String, double)>[
                  ('Eli', 6),
                  ('Fay', 5),
                  ('Gus', 4),
                  ('Hal', 5),
                  ('Ivy', 3),
                ],
              ),
              ('Ship', <(String, double)>[('Jun', 4), ('Kai', 3), ('Lou', 2)]),
            ],
            seed,
          );
          return BuiTreemapForce<_TreemapNode>(
            data: BuiDataset<_TreemapNode>.list(items),
            name: (_TreemapNode n) => n.name,
            group: (_TreemapNode n) => n.group,
            value: (_TreemapNode n) => n.value,
            links: _wiredLinks(items.length, 22, 9, seed),
          );
        },
      ),
      BuiChartExample(
        index: 9,
        id: 'crowd',
        title: 'Seventy nodes',
        description: 'Many small nodes still settle without overlapping.',
        codeSnippet:
            'BuiTreemapForce(data: seventyNodes, showLabels: false, ...)',
        builder: (BuildContext context, {int seed = 0}) {
          const groups = <String>['A', 'B', 'C', 'D', 'E'];
          final items = <_TreemapNode>[
            for (var i = 0; i < 70; i++)
              _TreemapNode(
                'n$i',
                groups[(_noise(i * 3 + seed) * 5).floor() % 5],
                1.0 + _noise(i * 5 + 1 + seed) * 9.0,
              ),
          ];
          return BuiTreemapForce<_TreemapNode>(
            data: BuiDataset<_TreemapNode>.list(items),
            name: (_TreemapNode n) => n.name,
            group: (_TreemapNode n) => n.group,
            value: (_TreemapNode n) => n.value,
            links: _wiredLinks(70, 90, 2, seed),
            showLabels: false,
          );
        },
      ),
      BuiChartExample(
        index: 10,
        id: 'quick',
        title: 'Few iterations',
        description: '20 iterations leave the layout half-settled.',
        codeSnippet:
            'BuiTreemapForce(data: services, links: serviceLinks, iterations: 20, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiTreemapForce<_TreemapNode>(
              data: BuiDataset<_TreemapNode>.list(_microservicesNodes(seed)),
              name: (_TreemapNode n) => n.name,
              group: (_TreemapNode n) => n.group,
              value: (_TreemapNode n) => n.value,
              links: _kMicroserviceLinks,
              iterations: 20,
            ),
      ),
      BuiChartExample(
        index: 11,
        id: 'pair',
        title: 'Two groups',
        description: 'The smallest useful treemap.',
        codeSnippet: 'BuiTreemapForce(data: twoGroups, links: links, ...)',
        builder: (BuildContext context, {int seed = 0}) {
          final items = _mkTreemapNodes(
            const <(String, List<(String, double)>)>[
              (
                'Frontend',
                <(String, double)>[
                  ('web', 10),
                  ('ios', 6),
                  ('android', 6),
                  ('ui kit', 4),
                ],
              ),
              (
                'Backend',
                <(String, double)>[('api', 12), ('jobs', 5), ('db', 8)],
              ),
            ],
            seed,
          );
          return BuiTreemapForce<_TreemapNode>(
            data: BuiDataset<_TreemapNode>.list(items),
            name: (_TreemapNode n) => n.name,
            group: (_TreemapNode n) => n.group,
            value: (_TreemapNode n) => n.value,
            links: _wiredLinks(7, 9, 6, seed),
          );
        },
      ),
    ],
  );
}

// --- #52 Alluvial (10 examples) ---

BuiChartSpec _buildAlluvialSpec() {
  return BuiChartSpec(
    order: 52,
    slug: 'alluvial',
    name: 'Alluvial',
    tag: 'Alluvial',
    dartClassName: 'BuiAlluvial',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    galleryLayout: BuiChartGalleryLayout.grid1,
    upstreamSource: 'addons/bui-charts/src/derived/flow.rs',
    doc: kAlluvialDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'passengers',
        title: 'Titanic passengers',
        description:
            'Each band follows one group of passengers through four stages, coloured by class.',
        defaultHeight: 340,
        codeSnippet:
            'BuiAlluvial(data: titanic, value: (p) => p.count, stages: [Class, Sex, Age, Survived])',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiAlluvial<_Passenger>(
              data: _titanicData(seed),
              value: (_Passenger p) => p.count,
              stages: <BuiAlluvialStageSpec<_Passenger>>[
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Class',
                  value: (_Passenger p) => p.cls,
                ),
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Sex',
                  value: (_Passenger p) => p.sex,
                ),
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Age',
                  value: (_Passenger p) => p.age,
                ),
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Survived',
                  value: (_Passenger p) => p.survived,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'two_stages',
        title: 'Class and survival',
        description: 'Two stages, wider nodes and stronger bands.',
        defaultHeight: 300,
        codeSnippet:
            'BuiAlluvial(data: titanic, linkOpacity: 0.6, nodeWidth: 20, stages: [Class, Survived])',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiAlluvial<_Passenger>(
              data: _titanicData(seed),
              value: (_Passenger p) => p.count,
              linkOpacity: 0.6,
              nodeWidth: 20,
              stages: <BuiAlluvialStageSpec<_Passenger>>[
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Class',
                  value: (_Passenger p) => p.cls,
                ),
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Survived',
                  value: (_Passenger p) => p.survived,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'sex_first',
        title: 'Sex first',
        description:
            'Three stages starting from sex, so bands take its colours.',
        defaultHeight: 320,
        codeSnippet:
            'BuiAlluvial(data: titanic, stages: [Sex, Class, Survived])',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiAlluvial<_Passenger>(
              data: _titanicData(seed),
              value: (_Passenger p) => p.count,
              stages: <BuiAlluvialStageSpec<_Passenger>>[
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Sex',
                  value: (_Passenger p) => p.sex,
                ),
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Class',
                  value: (_Passenger p) => p.cls,
                ),
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Survived',
                  value: (_Passenger p) => p.survived,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'age_class',
        title: 'Age and class',
        description: 'Faint bands from age through class to survival.',
        defaultHeight: 300,
        codeSnippet:
            'BuiAlluvial(data: titanic, linkOpacity: 0.3, stages: [Age, Class, Survived])',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiAlluvial<_Passenger>(
              data: _titanicData(seed),
              value: (_Passenger p) => p.count,
              linkOpacity: 0.3,
              stages: <BuiAlluvialStageSpec<_Passenger>>[
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Age',
                  value: (_Passenger p) => p.age,
                ),
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Class',
                  value: (_Passenger p) => p.cls,
                ),
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Survived',
                  value: (_Passenger p) => p.survived,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 4,
        id: 'survival_first',
        title: 'Survival first',
        description:
            'Two stages with the outcome as the first column and loose spacing.',
        defaultHeight: 300,
        codeSnippet:
            'BuiAlluvial(data: titanic, nodePadding: 30, stages: [Survived, Class])',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiAlluvial<_Passenger>(
              data: _titanicData(seed),
              value: (_Passenger p) => p.count,
              nodePadding: 30,
              stages: <BuiAlluvialStageSpec<_Passenger>>[
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Survived',
                  value: (_Passenger p) => p.survived,
                ),
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Class',
                  value: (_Passenger p) => p.cls,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'no_tooltip',
        title: 'No tooltip',
        description: 'Four stages with no hover tooltip.',
        defaultHeight: 320,
        codeSnippet:
            'BuiAlluvial(data: titanic, tooltip: BuiTooltipConfig.hidden(), ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiAlluvial<_Passenger>(
              data: _titanicData(seed),
              value: (_Passenger p) => p.count,
              tooltip: const BuiTooltipConfig.hidden(),
              stages: <BuiAlluvialStageSpec<_Passenger>>[
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Class',
                  value: (_Passenger p) => p.cls,
                ),
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Sex',
                  value: (_Passenger p) => p.sex,
                ),
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Age',
                  value: (_Passenger p) => p.age,
                ),
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Survived',
                  value: (_Passenger p) => p.survived,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'careers',
        title: 'Graduate careers',
        description: 'Schools, fields and sectors for a graduating class.',
        defaultHeight: 340,
        codeSnippet:
            'BuiAlluvial(data: graduates, value: (g) => g.count, stages: [School, Field, Sector])',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiAlluvial<_Graduate>(
              data: _graduateData(seed),
              value: (_Graduate g) => g.count,
              stages: <BuiAlluvialStageSpec<_Graduate>>[
                BuiAlluvialStageSpec<_Graduate>(
                  name: 'School',
                  value: (_Graduate g) => g.school,
                ),
                BuiAlluvialStageSpec<_Graduate>(
                  name: 'Field',
                  value: (_Graduate g) => g.field,
                ),
                BuiAlluvialStageSpec<_Graduate>(
                  name: 'Sector',
                  value: (_Graduate g) => g.job,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 7,
        id: 'field_to_sector',
        title: 'Field to sector',
        description: 'Narrow nodes and tight spacing between two stages.',
        defaultHeight: 300,
        codeSnippet:
            'BuiAlluvial(data: graduates, nodeWidth: 8, nodePadding: 6, linkOpacity: 0.5, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiAlluvial<_Graduate>(
              data: _graduateData(seed),
              value: (_Graduate g) => g.count,
              nodeWidth: 8,
              nodePadding: 6,
              linkOpacity: 0.5,
              stages: <BuiAlluvialStageSpec<_Graduate>>[
                BuiAlluvialStageSpec<_Graduate>(
                  name: 'Field',
                  value: (_Graduate g) => g.field,
                ),
                BuiAlluvialStageSpec<_Graduate>(
                  name: 'Sector',
                  value: (_Graduate g) => g.job,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 8,
        id: 'row_counts',
        title: 'One per row',
        description: 'Without a value every row counts as one.',
        defaultHeight: 300,
        codeSnippet: 'BuiAlluvial(data: graduates, stages: [School, Sector])',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiAlluvial<_Graduate>(
              data: _graduateData(seed),
              stages: <BuiAlluvialStageSpec<_Graduate>>[
                BuiAlluvialStageSpec<_Graduate>(
                  name: 'School',
                  value: (_Graduate g) => g.school,
                ),
                BuiAlluvialStageSpec<_Graduate>(
                  name: 'Sector',
                  value: (_Graduate g) => g.job,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 9,
        id: 'sex_survival',
        title: 'Sex and survival',
        description: 'Wide nodes and nearly opaque bands.',
        defaultHeight: 280,
        codeSnippet:
            'BuiAlluvial(data: titanic, linkOpacity: 0.8, nodeWidth: 30, stages: [Sex, Survived])',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiAlluvial<_Passenger>(
              data: _titanicData(seed),
              value: (_Passenger p) => p.count,
              linkOpacity: 0.8,
              nodeWidth: 30,
              stages: <BuiAlluvialStageSpec<_Passenger>>[
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Sex',
                  value: (_Passenger p) => p.sex,
                ),
                BuiAlluvialStageSpec<_Passenger>(
                  name: 'Survived',
                  value: (_Passenger p) => p.survived,
                ),
              ],
            ),
      ),
    ],
  );
}

// --- #53 Sankey Funnel (10 examples) ---

BuiChartSpec _buildSankeyFunnelSpec() {
  return BuiChartSpec(
    order: 53,
    slug: 'sankey-funnel',
    name: 'Sankey Funnel',
    tag: 'SankeyFunnel',
    dartClassName: 'BuiSankeyFunnel',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    galleryLayout: BuiChartGalleryLayout.grid1,
    upstreamSource: 'addons/bui-charts/src/derived/flow.rs',
    doc: kSankeyFunnelDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'acquisition',
        title: 'Acquisition funnel',
        description:
            'Several entry channels flow through each stage; drop-offs peel off at every step. Hover a band.',
        defaultHeight: 340,
        codeSnippet:
            'BuiSankeyFunnel(data: signup, stages: steps, name: (c) => c.name, value: (c, i) => c.counts[i])',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyFunnel<_ChannelFunnel>(
              data: _signupFunnel(seed),
              stages: _kSignupSteps,
              name: (_ChannelFunnel c) => c.name,
              value: (_ChannelFunnel c, int i) => c.counts[i],
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'no_drops',
        title: 'Without drop-offs',
        description: 'drops false shows only the people who continue.',
        defaultHeight: 340,
        codeSnippet: 'BuiSankeyFunnel(data: signup, drops: false, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyFunnel<_ChannelFunnel>(
              data: _signupFunnel(seed),
              stages: _kSignupSteps,
              name: (_ChannelFunnel c) => c.name,
              value: (_ChannelFunnel c, int i) => c.counts[i],
              drops: false,
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'labels',
        title: 'Custom labels',
        description: 'sourceLabel and dropLabel.',
        defaultHeight: 340,
        codeSnippet:
            'BuiSankeyFunnel(data: signup, sourceLabel: "Channel", dropLabel: "Lost", ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyFunnel<_ChannelFunnel>(
              data: _signupFunnel(seed),
              stages: _kSignupSteps,
              name: (_ChannelFunnel c) => c.name,
              value: (_ChannelFunnel c, int i) => c.counts[i],
              sourceLabel: 'Channel',
              dropLabel: 'Lost',
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'checkout',
        title: 'Checkout by device',
        description: 'Mobile loses most at shipping.',
        defaultHeight: 340,
        codeSnippet:
            'BuiSankeyFunnel(data: devices, stages: ["Cart", "Shipping", "Payment", "Order"], ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyFunnel<_ChannelFunnel>(
              data: _funnelDataset(const <(String, List<double>)>[
                ('Desktop', <double>[9000, 4100, 2600, 2200]),
                ('Mobile', <double>[14000, 4800, 2100, 1500]),
                ('App', <double>[4000, 2600, 2000, 1850]),
              ], seed),
              stages: const <String>['Cart', 'Shipping', 'Payment', 'Order'],
              name: (_ChannelFunnel c) => c.name,
              value: (_ChannelFunnel c, int i) => c.counts[i],
            ),
      ),
      BuiChartExample(
        index: 4,
        id: 'hiring',
        title: 'Hiring pipeline',
        description: 'Five stages from three sources.',
        defaultHeight: 340,
        codeSnippet:
            'BuiSankeyFunnel(data: hiring, stages: ["Applied", "Screened", "Interviewed", "Offer", "Hired"], ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyFunnel<_ChannelFunnel>(
              data: _funnelDataset(const <(String, List<double>)>[
                ('Referrals', <double>[120, 70, 30, 12, 9]),
                ('Job boards', <double>[900, 160, 45, 10, 6]),
                ('Agencies', <double>[200, 80, 30, 9, 5]),
              ], seed),
              stages: const <String>[
                'Applied',
                'Screened',
                'Interviewed',
                'Offer',
                'Hired',
              ],
              name: (_ChannelFunnel c) => c.name,
              value: (_ChannelFunnel c, int i) => c.counts[i],
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'one_channel',
        title: 'One channel',
        description: 'A plain funnel with drop-offs.',
        defaultHeight: 300,
        codeSnippet: 'BuiSankeyFunnel(data: singleChannel, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyFunnel<_ChannelFunnel>(
              data: _funnelDataset(const <(String, List<double>)>[
                ('All traffic', <double>[10000, 3500, 1200, 400]),
              ], seed),
              stages: _kSignupSteps,
              name: (_ChannelFunnel c) => c.name,
              value: (_ChannelFunnel c, int i) => c.counts[i],
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'two_stages',
        title: 'Two stages',
        description: 'The shortest funnel.',
        defaultHeight: 300,
        codeSnippet:
            'BuiSankeyFunnel(data: signup, stages: ["Visit", "Sign-up"], ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyFunnel<_ChannelFunnel>(
              data: _signupFunnel(seed),
              stages: const <String>['Visit', 'Sign-up'],
              name: (_ChannelFunnel c) => c.name,
              value: (_ChannelFunnel c, int i) => c.counts[i],
            ),
      ),
      BuiChartExample(
        index: 7,
        id: 'strong_bands',
        title: 'Strong bands',
        description: 'Wider nodes and stronger bands.',
        defaultHeight: 340,
        codeSnippet:
            'BuiSankeyFunnel(data: signup, linkOpacity: 0.7, nodeWidth: 18, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyFunnel<_ChannelFunnel>(
              data: _signupFunnel(seed),
              stages: _kSignupSteps,
              name: (_ChannelFunnel c) => c.name,
              value: (_ChannelFunnel c, int i) => c.counts[i],
              linkOpacity: 0.7,
              nodeWidth: 18,
            ),
      ),
      BuiChartExample(
        index: 8,
        id: 'onboarding',
        title: 'App onboarding',
        description: 'Retention through onboarding steps.',
        defaultHeight: 340,
        codeSnippet:
            'BuiSankeyFunnel(data: platforms, stages: ["Install", "Open", "Profile", "First task", "Day 7"], ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyFunnel<_ChannelFunnel>(
              data: _funnelDataset(const <(String, List<double>)>[
                ('iOS', <double>[3000, 2600, 2100, 1900, 1500]),
                ('Android', <double>[4200, 3300, 2400, 2000, 1400]),
                ('Web', <double>[2500, 1800, 1500, 1300, 1100]),
              ], seed),
              stages: const <String>[
                'Install',
                'Open',
                'Profile',
                'First task',
                'Day 7',
              ],
              name: (_ChannelFunnel c) => c.name,
              value: (_ChannelFunnel c, int i) => c.counts[i],
            ),
      ),
      BuiChartExample(
        index: 9,
        id: 'spaced',
        title: 'More spacing',
        description: 'nodePadding 28.',
        defaultHeight: 340,
        codeSnippet: 'BuiSankeyFunnel(data: signup, nodePadding: 28, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiSankeyFunnel<_ChannelFunnel>(
              data: _signupFunnel(seed),
              stages: _kSignupSteps,
              name: (_ChannelFunnel c) => c.name,
              value: (_ChannelFunnel c, int i) => c.counts[i],
              nodePadding: 28,
            ),
      ),
    ],
  );
}

// --- #54 Dendrogram (10 examples) ---

BuiChartSpec _buildDendrogramSpec() {
  return BuiChartSpec(
    order: 54,
    slug: 'dendrogram',
    name: 'Dendrogram',
    tag: 'Dendrogram',
    dartClassName: 'BuiDendrogram',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/tree.rs',
    doc: kDendrogramDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'animal_tree',
        title: 'Three clusters',
        description:
            'Average linkage on speed, size, sociability and diet; the tree is cut into three coloured clusters.',
        codeSnippet:
            'BuiDendrogram(data: animals, name: (a) => a.name, features: (a) => a.traits, clusters: 3)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiDendrogram<_FeatureItem>(
              data: _animalData(seed),
              name: (_FeatureItem a) => a.name,
              features: (_FeatureItem a) => a.values,
              clusters: 3,
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'sideways',
        title: 'Ward, horizontal',
        description:
            'Ward linkage cut into four clusters, with the leaves down the side.',
        codeSnippet:
            'BuiDendrogram(data: animals, linkage: BuiDendrogramLinkage.ward, clusters: 4, horizontal: true, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiDendrogram<_FeatureItem>(
              data: _animalData(seed),
              name: (_FeatureItem a) => a.name,
              features: (_FeatureItem a) => a.values,
              linkage: BuiDendrogramLinkage.ward,
              clusters: 4,
              horizontal: true,
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'single_link',
        title: 'Single linkage',
        description: 'Single linkage chains close neighbours together.',
        codeSnippet:
            'BuiDendrogram(data: animals, linkage: BuiDendrogramLinkage.single, color: Color(0xFF179299), ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiDendrogram<_FeatureItem>(
              data: _animalData(seed),
              name: (_FeatureItem a) => a.name,
              features: (_FeatureItem a) => a.values,
              linkage: BuiDendrogramLinkage.single,
              color: const Color(0xFF179299),
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'complete_link',
        title: 'Complete linkage',
        description: 'Complete linkage joins by the farthest members.',
        codeSnippet:
            'BuiDendrogram(data: animals, linkage: BuiDendrogramLinkage.complete, clusters: 3, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiDendrogram<_FeatureItem>(
              data: _animalData(seed),
              name: (_FeatureItem a) => a.name,
              features: (_FeatureItem a) => a.values,
              linkage: BuiDendrogramLinkage.complete,
              clusters: 3,
            ),
      ),
      BuiChartExample(
        index: 4,
        id: 'ward_five',
        title: 'Five clusters',
        description: 'Ward linkage cut into five small groups.',
        codeSnippet:
            'BuiDendrogram(data: animals, linkage: BuiDendrogramLinkage.ward, clusters: 5, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiDendrogram<_FeatureItem>(
              data: _animalData(seed),
              name: (_FeatureItem a) => a.name,
              features: (_FeatureItem a) => a.values,
              linkage: BuiDendrogramLinkage.ward,
              clusters: 5,
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'countries',
        title: 'Countries',
        description:
            'Income, life expectancy and schooling grouped by Ward linkage.',
        codeSnippet:
            'BuiDendrogram(data: countries, linkage: BuiDendrogramLinkage.ward, clusters: 3, horizontal: true, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiDendrogram<_FeatureItem>(
              data: _featureItems(const <(String, List<double>)>[
                ('Norway', <double>[82, 83, 18]),
                ('Germany', <double>[56, 81, 17]),
                ('Japan', <double>[40, 84, 15]),
                ('Brazil', <double>[9, 76, 8]),
                ('Mexico', <double>[11, 75, 9]),
                ('Turkey', <double>[10, 78, 8]),
                ('India', <double>[2, 70, 7]),
                ('Kenya', <double>[2, 67, 7]),
                ('Nigeria', <double>[2, 55, 7]),
                ('Canada', <double>[52, 82, 17]),
              ], seed),
              name: (_FeatureItem i) => i.name,
              features: (_FeatureItem i) => i.values,
              linkage: BuiDendrogramLinkage.ward,
              clusters: 3,
              horizontal: true,
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'foods',
        title: 'Foods',
        description:
            'Twelve foods clustered by calories, protein, carbs, fat and fibre.',
        codeSnippet: 'BuiDendrogram(data: foods, clusters: 4, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiDendrogram<_FeatureItem>(
              data: _featureItems(const <(String, List<double>)>[
                ('Apple', <double>[52, 0.3, 14, 0.2, 2.4]),
                ('Banana', <double>[89, 1.1, 23, 0.3, 2.6]),
                ('Orange', <double>[47, 0.9, 12, 0.1, 2.4]),
                ('Bread', <double>[265, 9, 49, 3.2, 2.7]),
                ('Rice', <double>[130, 2.7, 28, 0.3, 0.4]),
                ('Pasta', <double>[158, 5.8, 31, 0.9, 1.8]),
                ('Chicken', <double>[165, 31, 0, 3.6, 0]),
                ('Salmon', <double>[208, 20, 0, 13, 0]),
                ('Beef', <double>[250, 26, 0, 15, 0]),
                ('Almonds', <double>[579, 21, 22, 50, 12]),
                ('Walnuts', <double>[654, 15, 14, 65, 6.7]),
                ('Lentils', <double>[116, 9, 20, 0.4, 7.9]),
              ], seed),
              name: (_FeatureItem i) => i.name,
              features: (_FeatureItem i) => i.values,
              clusters: 4,
            ),
      ),
      BuiChartExample(
        index: 7,
        id: 'climates',
        title: 'City climates',
        description:
            'Temperature, rainfall and sunshine, leaves down the side.',
        codeSnippet:
            'BuiDendrogram(data: climates, linkage: BuiDendrogramLinkage.complete, clusters: 3, horizontal: true, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiDendrogram<_FeatureItem>(
              data: _featureItems(const <(String, List<double>)>[
                ('Oslo', <double>[6, 760, 1700]),
                ('Moscow', <double>[6, 710, 1750]),
                ('London', <double>[11, 600, 1500]),
                ('Paris', <double>[12, 640, 1650]),
                ('Rome', <double>[16, 800, 2500]),
                ('Athens', <double>[18, 400, 2800]),
                ('Cairo', <double>[22, 25, 3500]),
                ('Dubai', <double>[27, 100, 3600]),
                ('Singapore', <double>[27, 2300, 2000]),
                ('Mumbai', <double>[27, 2400, 2600]),
              ], seed),
              name: (_FeatureItem i) => i.name,
              features: (_FeatureItem i) => i.values,
              linkage: BuiDendrogramLinkage.complete,
              clusters: 3,
              horizontal: true,
            ),
      ),
      BuiChartExample(
        index: 8,
        id: 'plain_tree',
        title: 'One colour',
        description: 'No cut, so the whole tree takes the chosen colour.',
        codeSnippet:
            'BuiDendrogram(data: animals, color: Color(0xFFD20F39), ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiDendrogram<_FeatureItem>(
              data: _animalData(seed),
              name: (_FeatureItem a) => a.name,
              features: (_FeatureItem a) => a.values,
              color: const Color(0xFFD20F39),
            ),
      ),
      BuiChartExample(
        index: 9,
        id: 'few_leaves',
        title: 'Six animals',
        description: 'A small horizontal tree cut into two clusters.',
        codeSnippet:
            'BuiDendrogram(data: sixAnimals, linkage: BuiDendrogramLinkage.single, clusters: 2, horizontal: true, ...)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiDendrogram<_FeatureItem>(
              data: _animalData(seed, takeCount: 6),
              name: (_FeatureItem a) => a.name,
              features: (_FeatureItem a) => a.values,
              linkage: BuiDendrogramLinkage.single,
              clusters: 2,
              horizontal: true,
            ),
      ),
    ],
  );
}

// --- #55 Icicle (10 examples) ---

BuiChartSpec _buildIcicleSpec() {
  return BuiChartSpec(
    order: 55,
    slug: 'icicle',
    name: 'Icicle',
    tag: 'Icicle',
    dartClassName: 'BuiIcicle',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    galleryLayout: BuiChartGalleryLayout.grid1,
    upstreamSource: 'addons/bui-charts/src/derived/profile.rs',
    doc: kIcicleDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'profile',
        title: 'CPU profile',
        description:
            'The root on top and each call below its caller; click to zoom.',
        defaultHeight: 300,
        codeSnippet: 'BuiIcicle(data: cpuProfile)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiIcicle(data: _cpuProfile(seed)),
      ),
      BuiChartExample(
        index: 1,
        id: 'with_header',
        title: 'With search',
        description: 'The header adds search and reset.',
        defaultHeight: 340,
        codeSnippet: 'BuiIcicle(data: cpuProfile, header: true)',
        builder: (BuildContext context, {int seed = 0}) =>
            BuiIcicle(data: _cpuProfile(seed), header: true),
      ),
      BuiChartExample(
        index: 2,
        id: 'game_frame',
        title: 'Game frame',
        description: 'One frame split into update, render and present.',
        defaultHeight: 280,
        codeSnippet: 'BuiIcicle(data: gameFrameProfile)',
        builder: (BuildContext context, {int seed = 0}) => BuiIcicle(
          data: _foldedProfile(const <(String, int)>[
            ('frame;update;physics;broadphase', 120),
            ('frame;update;physics;solve', 210),
            ('frame;update;ai;pathfind', 150),
            ('frame;update;ai;behaviour', 60),
            ('frame;render;cull', 70),
            ('frame;render;draw;submit', 230),
            ('frame;render;draw;shadows', 140),
            ('frame;present;swap', 40),
          ], seed),
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'compile',
        title: 'Compiler',
        description: 'Where a Rust build spends its time, with search.',
        defaultHeight: 320,
        codeSnippet: 'BuiIcicle(data: compilerProfile, header: true)',
        builder: (BuildContext context, {int seed = 0}) => BuiIcicle(
          header: true,
          data: _foldedProfile(const <(String, int)>[
            ('rustc;parse;lex', 80),
            ('rustc;parse;ast', 60),
            ('rustc;expand;macros', 110),
            ('rustc;typeck;infer', 300),
            ('rustc;typeck;traits', 240),
            ('rustc;borrowck', 130),
            ('rustc;codegen;llvm;opt', 520),
            ('rustc;codegen;llvm;emit', 180),
            ('rustc;link;ld', 160),
          ], seed),
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'query',
        title: 'Database query',
        description: 'A query plan dominated by scans and joins.',
        defaultHeight: 260,
        codeSnippet: 'BuiIcicle(data: queryProfile)',
        builder: (BuildContext context, {int seed = 0}) => BuiIcicle(
          data: _foldedProfile(const <(String, int)>[
            ('postgres;parse', 30),
            ('postgres;plan;stats', 70),
            ('postgres;execute;seqscan', 400),
            ('postgres;execute;hashjoin;build', 150),
            ('postgres;execute;hashjoin;probe', 220),
            ('postgres;execute;sort', 120),
            ('postgres;commit;wal', 90),
          ], seed),
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'boot',
        title: 'System boot',
        description: 'Kernel and service start-up, with search.',
        defaultHeight: 300,
        codeSnippet: 'BuiIcicle(data: bootProfile, header: true)',
        builder: (BuildContext context, {int seed = 0}) => BuiIcicle(
          header: true,
          data: _foldedProfile(const <(String, int)>[
            ('boot;kernel;drivers', 300),
            ('boot;kernel;mount', 120),
            ('boot;init;services;network', 250),
            ('boot;init;services;database', 400),
            ('boot;init;services;cache', 90),
            ('boot;init;login', 60),
          ], seed),
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'memory',
        title: 'Allocator',
        description: 'Small and large allocations against frees.',
        defaultHeight: 240,
        codeSnippet: 'BuiIcicle(data: allocatorProfile)',
        builder: (BuildContext context, {int seed = 0}) => BuiIcicle(
          data: _foldedProfile(const <(String, int)>[
            ('alloc;small;freelist', 400),
            ('alloc;small;refill', 90),
            ('alloc;large;mmap', 150),
            ('alloc;large;madvise', 40),
            ('free;coalesce', 110),
            ('free;trim', 30),
          ], seed),
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'make',
        title: 'Build and test',
        description: 'A make run from compile to integration tests.',
        defaultHeight: 280,
        codeSnippet: 'BuiIcicle(data: makeProfile)',
        builder: (BuildContext context, {int seed = 0}) => BuiIcicle(
          data: _foldedProfile(const <(String, int)>[
            ('make;cc;preprocess', 90),
            ('make;cc;compile', 480),
            ('make;cc;assemble', 70),
            ('make;ar', 40),
            ('make;ld', 210),
            ('make;test;unit', 160),
            ('make;test;integration', 300),
          ], seed),
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'deep_stacks',
        title: 'Deep stacks',
        description: 'Narrow, deeply nested calls with the header.',
        defaultHeight: 340,
        codeSnippet: 'BuiIcicle(data: deepProfile, header: true)',
        builder: (BuildContext context, {int seed = 0}) => BuiIcicle(
          header: true,
          data: _foldedProfile(const <(String, int)>[
            ('a;b;c;d;e;f;g;h', 100),
            ('a;b;c;d;e;f;i', 60),
            ('a;b;c;j;k', 80),
            ('a;l;m;n;o;p', 120),
          ], seed),
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'thread_pool',
        title: 'Thread pool',
        description: 'Many equal siblings next to idle time.',
        defaultHeight: 220,
        codeSnippet: 'BuiIcicle(data: workerPoolProfile)',
        builder: (BuildContext context, {int seed = 0}) => BuiIcicle(
          data: _foldedProfile(const <(String, int)>[
            ('pool;worker-1', 140),
            ('pool;worker-2', 120),
            ('pool;worker-3', 135),
            ('pool;worker-4', 60),
            ('pool;worker-5', 150),
            ('pool;worker-6', 95),
            ('pool;worker-7', 20),
            ('pool;worker-8', 110),
            ('pool;idle', 220),
            ('pool;gc', 45),
          ], seed),
        ),
      ),
    ],
  );
}
