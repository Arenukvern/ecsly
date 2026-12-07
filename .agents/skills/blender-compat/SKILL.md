---
name: blender-compat
description: >-
  Translate Blender knowledge into the narrower Blender-inspired scene API used by
  ecsly Flutter scene tools and swarm R3F. Use for GLB import, coordinate conversion,
  PBR materials, golden renders, scene invariants, checkpoints, undo, capture, and
  unsupported-operation handling.
---

# Blender compatibility

Use Blender as an asset backend and oracle, not as the runtime renderer. The runtime
scene is Blender-*inspired*: it borrows names and PBR concepts, but it is not `bpy`.

## Packages

- Dart MCP-free core: `ecsly_flutter_scene_core` (`SceneGraph`, `SceneAdapter`,
  `SceneInvariants`, `GoldenImageComparison`, `blenderCoordinateNote`,
  `unsupportedBlenderOperation`).
- Dart MCP tools: `ecsly_flutter_scene_tools` (`createSceneToolEntries`,
  `CallbackSceneAdapter`, `FlutterSceneAdapter`).
- TypeScript core: `@swarm/scene-agent-core`.
- TypeScript R3F adapter: `@swarm/scene-agent-r3f`.

## Coordinate conversion

- Blender: Z-up, right-handed, meters, radians.
- Default Flutter scene backend: Y-up, right-handed, meters, radians.
- Swarm R3F: Y-up, right-handed, meters, radians.
- Always convert explicitly. Never assume silent conversion.
- Typical conversion for a position: `(x, y, z)_blender -> (x, z, -y)_runtime`
  or the inverse, depending on the chosen convention. Document the convention in the
  asset pipeline.

## Naming

Use Blender-like names:

- Objects: `Object`, `Mesh`, `Material`, `Light`, `Camera`
- Transforms: `location`, `rotation_euler`, `scale`
- Materials: `base_color`, `metallic`, `roughness`, `ior`, `alpha`, `emission`
- Camera: `near`, `far`, `fov_y`, `focal_length_mm`

## Supported operations

Prefer these operations through the scene tools:

- Read `scene_graph`
- Mutate transforms (`set_location`, `set_rotation_euler`, `set_scale`)
- Re-parent nodes
- Inspect meshes, materials, lights, cameras
- Get/set camera
- Validate scene invariants
- Capture frames
- Create checkpoints and undo
- Export/import GLTF-GLB
- Attach GLB assets

## Unsupported operations

Do not claim full `bpy` support. Return structured errors:

```json
{
  "error": "unsupported_operation",
  "requested": "<operation>",
  "supported": ["..."],
  "blenderEquivalent": "<bpy path or workflow>"
}
```

## Golden image workflow

1. Capture a runtime frame.
2. Render the same scene in Blender.
3. Compare with `comparePngBytes` or a pixel-aware comparator.
4. Treat golden comparison as optional/manual for live captures because frames are
   not byte-stable across runs. Use it for committed baselines and regression checks.

## Invariants to check

- No NaN or infinite transforms.
- Positive scales.
- Valid parent references.
- Camera exists and is finite.
- Mesh bounds are finite.
- Material values are in valid ranges.

## Verification checklist

Every asset or scene change must be followed by:

1. Scene graph read.
2. Invariant validation.
3. Screenshot capture.
4. Golden-image comparison when a baseline exists.
5. Blender oracle render when Blender is available.