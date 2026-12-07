import 'package:ecsly_flutter_scene_tools/ecsly_flutter_scene_tools.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('callback adapter increments revision on transform', () {
    final adapter = CallbackSceneAdapter(
      backendName: 'test',
      sceneGraphSupplier: () => const SceneGraph(backend: 'test', revision: 0),
      transformSetter: (id, {location, rotationEuler, scale}) {},
    );

    expect(adapter.revision, 0);
    adapter.setTransform('cube', location: const SceneVec3(1, 2, 3));
    expect(adapter.revision, 1);
  });

  test('callback adapter validates through invariants', () {
    final adapter = CallbackSceneAdapter(
      backendName: 'test',
      sceneGraphSupplier: () => SceneGraph(
        backend: 'test',
        revision: 0,
        nodes: <SceneNode>[
          const SceneNode(
            id: 'cube',
            name: 'Cube',
            type: SceneObjectType.mesh,
            transform: SceneTransform(scale: SceneVec3(1, 0, 1)),
          ),
        ],
      ),
    );

    final result = adapter.validateScene();
    expect(result.ok, isFalse);
    expect(result.errors.map((e) => e.code), contains('zero_scale'));
  });
}