import 'package:ecsly_flutter_scene_tools/ecsly_flutter_scene_tools.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SceneVec3 rejects invalid length', () {
    expect(() => SceneVec3.fromList(<num>[1, 2]), throwsArgumentError);
  });

  test('SceneNode serializes transform', () {
    const node = SceneNode(
      id: 'cube',
      name: 'Cube',
      type: SceneObjectType.mesh,
      transform: SceneTransform(
        location: SceneVec3(1, 2, 3),
        scale: SceneVec3(2, 2, 2),
      ),
      mesh: SceneMeshSummary(vertexCount: 8, triangleCount: 12),
    );

    final json = node.toJson();
    expect(json['id'], 'cube');
    expect((json['transform'] as Map)['location'], <double>[1, 2, 3]);
    expect((json['mesh'] as Map)['vertex_count'], 8);
  });

  test('SceneGraph serializes backend and revision', () {
    const graph = SceneGraph(backend: 'flutter_scene', revision: 7);
    final json = graph.toJson();
    expect(json['backend'], 'flutter_scene');
    expect(json['revision'], 7);
  });
}