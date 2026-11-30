// ignore_for_file: prefer_int_literals, prefer_foreach

import 'package:ecsly/ecsly.dart';
import 'package:test/test.dart';

import '_test_components.dart';
import 'component_query_deep_paths_test.dart' show D1, D2;
import 'nested_query_column_binding_test.dart' show fixture, typedFixture;

void main() {
  group('reusable query templates', () {
    test('convenience queries return the same rows across repeated calls', () {
      final world = fixture();
      final expected = [for (final (_, name) in world.query<NameComponent>()) name.value];

      for (var i = 0; i < 5; i++) {
        expect(
          [for (final (_, name) in world.query<NameComponent>()) name.value],
          expected,
        );
        expect(
          [for (final (_, a, b) in world.query2<NameComponent, D1>()) '${a.value}:${b.v}'],
          [for (var r = 0; r < expected.length; r++) 'row$r:$r'],
        );
      }
    });

    test('templates see structural changes after a flush', () {
      final world = fixture();
      expect(world.query<NameComponent>().length, 4);

      final entity = world.reserveEmptyEntity().entity;
      world.spawnBundle(
        entity,
        ComponentBundle.fromLists([const NameComponent('row4')]),
      );
      world.flush();

      expect(
        [for (final (_, name) in world.query<NameComponent>()) name.value],
        ['row0', 'row1', 'row2', 'row3', 'row4'],
      );

      world.despawnEntity(entity);
      world.flush();
      expect(world.query<NameComponent>().length, 4);
    });

    test('per-archetype column caching survives nested queries', () {
      final world = fixture();
      final seen = <String>[];
      for (final (_, name, d1) in world.query2<NameComponent, D1>()) {
        seen.add(name.value);
        // Inner iteration rebinds the shared object-column facade factory.
        world.query<NameComponent>().toList();
        expect(d1.v, int.parse(name.value.substring(3)));
      }
      expect(seen, ['row0', 'row1', 'row2', 'row3']);
    });

    test('cached column still restores typed facade each row', () {
      final world = typedFixture(10.0);
      final seen = <double>[];
      for (final (_, position) in world.queryExt<PositionComponent, Position>()) {
        seen.add(position.x);
        // Nested typed query rebinds Position.column; row n must read row n.
        for (final (_, inner) in world.queryExt<PositionComponent, Position>()) {
          inner.x += 0;
        }
      }
      expect(seen, [10.0, 11.0, 12.0, 13.0]);
    });
  });

  group('allocation-free length', () {
    test('length matches a full iteration (object and typed queries)', () {
      final objectWorld = fixture();
      expect(
        objectWorld.query<NameComponent>().length,
        objectWorld.query<NameComponent>().toList().length,
      );
      expect(
        objectWorld.query2<NameComponent, D2>().length,
        objectWorld.query2<NameComponent, D2>().toList().length,
      );

      final typedWorld = typedFixture(3.0);
      expect(
        typedWorld.queryExt<PositionComponent, Position>().length,
        typedWorld.queryExt<PositionComponent, Position>().toList().length,
      );
    });

    test('length skips dead rows left in an archetype', () {
      final world = fixture();
      final victims = <Entity>[];
      for (final (entity, _) in world.query<NameComponent>()) {
        victims.add(entity.entity);
      }
      // Despawn is deferred: the rows stay in the archetype until flush, and
      // queries must not count them.
      for (final entity in victims) {
        world.despawnEntity(entity);
      }
      final iterable = world.query<NameComponent>();
      expect(iterable.length, 0);
      expect(iterable.toList().length, 0);
    });
  });
}
