import 'package:ecsly_flutter_scene_tools/ecsly_flutter_scene_tools.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('detects NaN transform', () {
    final graph = SceneGraph(
      backend: 'test',
      revision: 1,
      nodes: <SceneNode>[
        const SceneNode(
          id: 'bad',
          name: 'Bad',
          type: SceneObjectType.mesh,
          transform: SceneTransform(location: SceneVec3(double.nan, 0, 0)),
        ),
      ],
    );

    final result = const SceneInvariants().validate(graph);
    expect(result.ok, isFalse);
    expect(result.errors.map((e) => e.code), contains('nan_transform'));
  });

  test('detects zero scale', () {
    final graph = SceneGraph(
      backend: 'test',
      revision: 1,
      nodes: <SceneNode>[
        const SceneNode(
          id: 'scaled',
          name: 'Scaled',
          type: SceneObjectType.mesh,
          transform: SceneTransform(scale: SceneVec3(1, 0, 1)),
        ),
      ],
    );

    final result = const SceneInvariants().validate(graph);
    expect(result.ok, isFalse);
    expect(result.errors.map((e) => e.code), contains('zero_scale'));
  });

  test('accepts a minimal valid scene', () {
    final graph = SceneGraph(
      backend: 'test',
      revision: 1,
      nodes: <SceneNode>[
        const SceneNode(
          id: 'cube',
          name: 'Cube',
          type: SceneObjectType.mesh,
          mesh: SceneMeshSummary(vertexCount: 8, triangleCount: 12),
        ),
      ],
      cameras: <SceneCamera>[
        const SceneCamera(id: 'camera', name: 'Camera', near: 0.1, far: 100),
      ],
      activeCameraId: 'camera',
    );

    final result = const SceneInvariants().validate(graph);
    expect(result.ok, isTrue);
  });
}