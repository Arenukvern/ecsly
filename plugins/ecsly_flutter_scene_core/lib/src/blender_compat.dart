// Parameters carry no `final`: this package compiles under language 3.13
// (where that modifier is an error) as well as 3.12.
// ignore_for_file: prefer_final_parameters

/// Blender compatibility helpers and mappings.
///
/// This package is Blender-*inspired*, not a full bpy implementation. The
/// constants and maps here help agents transfer Blender knowledge to the
/// smaller runtime scene API.
library;

/// Common Blender primitive names mapped to runtime primitive names.
const Map<String, String> blenderPrimitiveMap = <String, String>{
  'cube': 'cube',
  'uv_sphere': 'sphere',
  'plane': 'plane',
  'cylinder': 'cylinder',
  'cone': 'cone',
  'torus': 'torus',
};

/// Common Blender light type names mapped to runtime light types.
const Map<String, String> blenderLightMap = <String, String>{
  'POINT': 'point',
  'SUN': 'sun',
  'SPOT': 'spot',
  'AREA': 'area',
};

/// Principled BSDF input names that this package understands.
const List<String> blenderPrincipledInputs = <String>[
  'Base Color',
  'Metallic',
  'Roughness',
  'IOR',
  'Alpha',
  'Emission Color',
  'Emission Strength',
  'Normal',
  'Clearcoat',
  'Clearcoat Roughness',
  'Transmission',
  'Subsurface',
  'Subsurface Radius',
  'Anisotropy',
  'Anisotropic Rotation',
];

/// Coordinate convention note for agents trained on Blender.
const String blenderCoordinateNote = '''
Blender uses a Z-up, right-handed coordinate system with meters as the
default unit and radians for rotations. This package uses scene units and
radians as well, but the concrete up-axis is chosen by the backend. The
default flutter_scene backend is Y-up. Convert explicitly when moving
data between Blender and a runtime scene.
''';

/// Returns a structured unsupported-operation error payload.
Map<String, Object?> unsupportedBlenderOperation(
  String operation, {
  List<String> supported = const <String>[],
}) {
  return <String, Object?>{
    'error': 'unsupported_operation',
    'requested': operation,
    'supported': supported,
    'note':
        'This API is Blender-inspired, not a full bpy implementation. '
        'Use the supported operations or export/import through GLTF.',
  };
}