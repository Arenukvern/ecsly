# ecsly_flutter_scene_tools

Blender-inspired agent tooling for ecsly worlds rendered through a swappable 3D backend.

The default backend is `flutter_scene`, but the tool layer talks to a
`SceneAdapter`, so another renderer can be used without changing the tool
contracts.

## What it provides

- Blender-inspired scene graph types: nodes, transforms, meshes, materials,
  lights, cameras, bounds and render stats.
- A backend seam: `SceneAdapter`.
- A callback adapter for app-owned renderers.
- Scene invariants for common silent 3D failures.
- AgentCallEntry tools for MCP/VM-service driven inspection and mutation.
- Checkpoints, undo, capture and GLTF-oriented export results.

## Blender compatibility

This package is Blender-inspired, not a full `bpy` implementation. It uses
familiar vocabulary and PBR material fields so Blender-trained models can
transfer knowledge, while unsupported operations return structured errors.

Preferred interchange format: GLTF/GLB.

## Usage

```dart
final adapter = CallbackSceneAdapter(
  backendName: 'flutter_scene',
  sceneGraphSupplier: () => mySceneGraph,
);

final entries = createSceneToolEntries(adapter);
MCPToolkitBinding.instance.addEntries(entries: entries);
```
