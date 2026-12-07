# Blender as asset backend and oracle

Blender is not the runtime renderer for `ecsly_flutter_scene_tools`. It is an
optional asset backend and reference renderer.

## Workflow

1. Generate or edit an asset in Blender.
2. Normalize the scene to meters and a known coordinate convention.
3. Export GLB.
4. Import the GLB into the runtime scene.
5. Capture a runtime frame.
6. Render the same scene in Blender.
7. Compare the two images with `comparePngBytes` or a pixel-aware comparator.

## Coordinate convention

Blender is Z-up and right-handed. The default flutter_scene backend is Y-up.
Convert explicitly when moving data between Blender and runtime.

## Why use Blender this way

- Leverages models' Blender training.
- Keeps Blender's modeling/material/rendering strengths.
- Avoids reimplementing Blender inside Dart or TypeScript.
- Provides a trusted reference image for golden tests.