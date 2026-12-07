// Local diagnostic benchmark for the car_vs_walk_game performance lane.
//
// Mirrors the query shapes the game actually uses (world.query/query2/query4,
// queryExt, repeated per-frame query construction, and command churn), rather
// than the chunk/raw paths covered by benchmark/run.dart.
//
//   dart run benchmark/hot_paths.dart
//   dart run benchmark/hot_paths.dart --sizes=10000,100000 --samples=3

// ignore_for_file: parameter_assignments, prefer_foreach, avoid_private_typedef_functions

import 'dart:io';

import 'package:ecsly/ecsly.dart';

void main(List<String> args) {
  final sizes = _argInts(args, '--sizes=', const [10000, 100000]);
  final samples = _argInt(args, '--samples=', 3);
  stdout.writeln('# ecsly hot-path microbenchmark (lower micros/frame is better)');
  for (final size in sizes) {
    final world = _buildWorld();
    _seed(world, size);
    stdout.writeln('entities=$size');
    _report('query1_object', size, world, samples, _benchQuery1);
    _report('query2_object', size, world, samples, _benchQuery2);
    _report('query4_object', size, world, samples, _benchQuery4);
    _report('queryExt1_column', size, world, samples, _benchQueryExt1);
    _report('query_query_length', size, world, samples, _benchQueryLength);
    _report('query_setup_x1000', size, world, samples, _benchQuerySetup);
    _report('churn_spawn_despawn_500', size, world, samples, _benchChurn);
  }
}

List<int> _argInts(List<String> args, String prefix, List<int> fallback) {
  for (final arg in args) {
    if (arg.startsWith(prefix)) {
      return arg
          .substring(prefix.length)
          .split(',')
          .map((s) => int.parse(s.trim()))
          .toList();
    }
  }
  return fallback;
}

int _argInt(List<String> args, String prefix, int fallback) {
  for (final arg in args) {
    if (arg.startsWith(prefix)) return int.parse(arg.substring(prefix.length));
  }
  return fallback;
}

typedef _FrameBench = int Function(World world, int runs, int sink);

void _report(
  String name,
  int entities,
  World world,
  int samples,
  _FrameBench bench,
) {
  final runs = switch (name) {
    'query_setup_x1000' => 1,
    'churn_spawn_despawn_500' => 60,
    _ => (3000000 / entities).clamp(5, 120).round(),
  };
  // Warm-up (JIT) with the same frame count as one measurement.
  var sink = bench(world, runs, 0);
  final timings = <double>[];
  for (var s = 0; s < samples; s++) {
    final before = DateTime.now().microsecondsSinceEpoch;
    sink = bench(world, runs, sink);
    final elapsed = DateTime.now().microsecondsSinceEpoch - before;
    timings.add(elapsed / runs);
  }
  timings.sort();
  final median = timings[timings.length ~/ 2];
  final min = timings.first;
  final ops = 1000000.0 / median;
  stdout.writeln(
    '$name entities=$entities runs=$runs '
    'us_per_frame=${median.toStringAsFixed(2)} '
    'min_us=${min.toStringAsFixed(2)} '
    'ops_per_sec=${ops.toStringAsFixed(0)} '
    'sink=${sink & 0xff}',
  );
}

int _benchQuery1(World world, int runs, int sink) {
  for (var i = 0; i < runs; i++) {
    for (final (_, a) in world.query<_ObjA>()) {
      sink += a.value;
    }
  }
  return sink;
}

int _benchQuery2(World world, int runs, int sink) {
  for (var i = 0; i < runs; i++) {
    for (final (_, a, b) in world.query2<_ObjA, _ObjB>()) {
      sink += a.value + b.value;
    }
  }
  return sink;
}

int _benchQuery4(World world, int runs, int sink) {
  for (var i = 0; i < runs; i++) {
    for (final (_, a, b, c, d) in world.query4<_ObjA, _ObjB, _ObjC, _ObjD>()) {
      sink += a.value + b.value + c.value + d.value;
    }
  }
  return sink;
}

int _benchQueryExt1(World world, int runs, int sink) {
  for (var i = 0; i < runs; i++) {
    for (final (_, col) in world.queryExt<_ExtComponent, _Ext>()) {
      sink += col.value;
    }
  }
  return sink;
}

int _benchQueryLength(World world, int runs, int sink) {
  for (var i = 0; i < runs; i++) {
    sink += world.query<_ObjA>().length;
  }
  return sink;
}

int _benchQuerySetup(World world, int runs, int sink) {
  // 1000 fresh query objects per frame: per-query setup allocations.
  for (var i = 0; i < 1000; i++) {
    final query = world.query<_ObjA>();
    sink += identityHashCode(query) & 1;
  }
  return sink;
}

int _benchChurn(World world, int runs, int sink) {
  final bundle = ComponentBundle.fromLists([
    _ObjA(1),
    _ObjB(2),
    _ObjC(3),
    _ObjD(4),
  ]);
  final victims = world.reserveEmptyEntities(500);
  for (final entity in victims) {
    world.spawnBundle(entity, bundle);
  }
  world.flush();
  for (var frame = 0; frame < runs; frame++) {
    final spawned = world.reserveEmptyEntities(500);
    for (final entity in spawned) {
      world.spawnBundle(entity, bundle);
    }
    for (final entity in victims) {
      world.despawnEntity(entity);
    }
    world.flush();
    victims
      ..clear()
      ..addAll(spawned);
    sink += spawned.length;
  }
  return sink;
}

World _buildWorld() {
  final world = World();
  world.components
    ..registerObjectComponent<_ObjA>()
    ..registerObjectComponent<_ObjB>()
    ..registerObjectComponent<_ObjC>()
    ..registerObjectComponent<_ObjD>()
    ..registerExtension<_ExtComponent, _Ext>(
      columnFactory: _ExtColumnFactory(),
      facadeFactory: _ExtFacadeFactory(),
    );
  return world;
}

void _seed(World world, int count) {
  final entities = world.reserveEmptyEntities(count);
  final bundle = ComponentBundle.fromLists([
    _ObjA(1),
    _ObjB(2),
    _ObjC(3),
    _ObjD(4),
  ], const [
    (_ExtComponent, _Ext),
  ]);
  for (final entity in entities) {
    world.spawnBundle(entity, bundle);
  }
  world.flush();
}

class _ObjA extends Component {
  _ObjA(this.value);
  int value;
}

class _ObjB extends Component {
  _ObjB(this.value);
  int value;
}

class _ObjC extends Component {
  _ObjC(this.value);
  int value;
}

class _ObjD extends Component {
  _ObjD(this.value);
  int value;
}

class _ExtComponent extends Component {
  const _ExtComponent();
}

extension type _Ext._(int index) {
  static late IntColumn _column;

  int get value => _column.getValueAt(index);
  set value(int v) => _column.setValueAt(index, v);
}

final class _ExtColumnFactory extends ColumnFactory {
  @override
  DataColumn createColumn(
    ComponentId componentId, {
    int initialCapacity = 8,
  }) => IntColumn(initialCapacity: initialCapacity);
}

final class _ExtFacadeFactory extends ComponentFacadeFactory<_Ext> {
  @override
  _Ext create(int index) => _Ext._(index);

  @override
  void initialize(DataColumn column) {
    _Ext._column = column as IntColumn;
  }
}
