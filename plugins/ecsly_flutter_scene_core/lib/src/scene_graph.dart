// Parameters carry no `final`: this package compiles under language 3.13
// (where that modifier is an error) as well as 3.12.
// ignore_for_file: prefer_final_parameters

import 'dart:typed_data';

import 'package:vector_math/vector_math.dart';

/// Blender-inspired object type vocabulary. Only a subset is required to
/// be supported by a backend; unsupported types must be reported as
/// structured errors rather than silently ignored.
enum SceneObjectType {
  mesh,
  light,
  camera,
  empty,
  collection,
  curve,
  text,
  volume,
}

/// Blender-inspired light type vocabulary.
enum SceneLightType {
  point,
  sun,
  spot,
  area,
}

/// Blender-inspired camera type vocabulary.
enum SceneCameraType {
  perspective,
  orthographic,
}

/// Blender-inspired euler rotation order.
enum SceneRotationOrder {
  xyz,
  xzy,
  yxz,
  yzx,
  zxy,
  zyx,
}

/// A 3D vector in scene units. Defaults to meters, matching Blender.
class SceneVec3 {
  const SceneVec3(this.x, this.y, this.z);

  const SceneVec3.zero() : this(0, 0, 0);
  const SceneVec3.one() : this(1, 1, 1);

  final double x;
  final double y;
  final double z;

  Vector3 toVector3() => Vector3(x, y, z);

  static SceneVec3 fromVector3(Vector3 value) =>
      SceneVec3(value.x, value.y, value.z);

  static SceneVec3 fromList(List<num> value) {
    if (value.length != 3) {
      throw ArgumentError.value(value, 'value', 'expected 3 numbers');
    }
    return SceneVec3(
      value[0].toDouble(),
      value[1].toDouble(),
      value[2].toDouble(),
    );
  }

  List<double> toJson() => <double>[x, y, z];

  static SceneVec3 fromJson(Object? value) {
    if (value is List && value.length == 3) {
      return SceneVec3(
        (value[0] as num).toDouble(),
        (value[1] as num).toDouble(),
        (value[2] as num).toDouble(),
      );
    }
    throw ArgumentError.value(value, 'value', 'expected [x, y, z]');
  }

  SceneVec3 operator +(SceneVec3 other) =>
      SceneVec3(x + other.x, y + other.y, z + other.z);

  SceneVec3 operator -(SceneVec3 other) =>
      SceneVec3(x - other.x, y - other.y, z - other.z);

  SceneVec3 operator *(double scalar) =>
      SceneVec3(x * scalar, y * scalar, z * scalar);

  bool get isNaN => x.isNaN || y.isNaN || z.isNaN;
  bool get isInfinite => x.isInfinite || y.isInfinite || z.isInfinite;

  @override
  bool operator ==(Object other) =>
      other is SceneVec3 && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => 'SceneVec3($x, $y, $z)';
}

/// Blender-style transform. Rotation is in radians, matching bpy.
class SceneTransform {
  const SceneTransform({
    this.location = const SceneVec3.zero(),
    this.rotationEuler = const SceneVec3.zero(),
    this.rotationOrder = SceneRotationOrder.xyz,
    this.scale = const SceneVec3.one(),
  });

  final SceneVec3 location;
  final SceneVec3 rotationEuler;
  final SceneRotationOrder rotationOrder;
  final SceneVec3 scale;

  Map<String, Object?> toJson() => <String, Object?>{
        'location': location.toJson(),
        'rotation_euler': rotationEuler.toJson(),
        'rotation_order': rotationOrder.name,
        'scale': scale.toJson(),
      };

  static SceneTransform fromJson(Map<String, Object?> json) => SceneTransform(
        location: json['location'] == null
            ? const SceneVec3.zero()
            : SceneVec3.fromJson(json['location']),
        rotationEuler: json['rotation_euler'] == null
            ? const SceneVec3.zero()
            : SceneVec3.fromJson(json['rotation_euler']),
        rotationOrder: _rotationOrderFromName(
          json['rotation_order'] as String?,
        ),
        scale: json['scale'] == null
            ? const SceneVec3.one()
            : SceneVec3.fromJson(json['scale']),
      );

  static SceneRotationOrder _rotationOrderFromName(String? name) {
    for (final value in SceneRotationOrder.values) {
      if (value.name == name) return value;
    }
    return SceneRotationOrder.xyz;
  }
}

/// Axis-aligned bounds in scene units.
class SceneBounds {
  const SceneBounds({required this.min, required this.max});

  final SceneVec3 min;
  final SceneVec3 max;

  SceneVec3 get size => max - min;
  SceneVec3 get center => (min + max) * 0.5;

  bool get isValid =>
      !min.isNaN &&
      !max.isNaN &&
      !min.isInfinite &&
      !max.isInfinite &&
      max.x >= min.x &&
      max.y >= min.y &&
      max.z >= min.z;

  Map<String, Object?> toJson() => <String, Object?>{
        'min': min.toJson(),
        'max': max.toJson(),
      };
}

/// Mesh summary. This is intentionally a summary, not a full mesh payload.
class SceneMeshSummary {
  const SceneMeshSummary({
    required this.vertexCount,
    required this.triangleCount,
    this.attributeNames = const <String>[],
    this.hasNormals = false,
    this.hasUvs = false,
    this.hasColors = false,
    this.bounds,
  });

  final int vertexCount;
  final int triangleCount;
  final List<String> attributeNames;
  final bool hasNormals;
  final bool hasUvs;
  final bool hasColors;
  final SceneBounds? bounds;

  Map<String, Object?> toJson() => <String, Object?>{
        'vertex_count': vertexCount,
        'triangle_count': triangleCount,
        'attributes': attributeNames,
        'has_normals': hasNormals,
        'has_uvs': hasUvs,
        'has_colors': hasColors,
        if (bounds != null) 'bounds': bounds!.toJson(),
      };
}

/// PBR material summary using Principled BSDF-like fields.
class SceneMaterialSummary {
  const SceneMaterialSummary({
    required this.name,
    this.baseColor = const <double>[1, 1, 1, 1],
    this.metallic = 0,
    this.roughness = 0.5,
    this.ior = 1.45,
    this.alpha = 1,
    this.emissionColor = const <double>[0, 0, 0],
    this.emissionStrength = 0,
    this.doubleSided = false,
    this.transparent = false,
    this.textureNames = const <String>[],
  });

  final String name;
  final List<double> baseColor;
  final double metallic;
  final double roughness;
  final double ior;
  final double alpha;
  final List<double> emissionColor;
  final double emissionStrength;
  final bool doubleSided;
  final bool transparent;
  final List<String> textureNames;

  Map<String, Object?> toJson() => <String, Object?>{
        'name': name,
        'base_color': baseColor,
        'metallic': metallic,
        'roughness': roughness,
        'ior': ior,
        'alpha': alpha,
        'emission_color': emissionColor,
        'emission_strength': emissionStrength,
        'double_sided': doubleSided,
        'transparent': transparent,
        'textures': textureNames,
      };
}

/// Light summary.
class SceneLight {
  const SceneLight({
    required this.id,
    required this.name,
    required this.type,
    this.color = const <double>[1, 1, 1],
    this.intensity = 1,
    this.range = 0,
    this.spotAngle = 0.7853981633974483,
    this.castShadow = false,
    this.transform = const SceneTransform(),
  });

  final String id;
  final String name;
  final SceneLightType type;
  final List<double> color;
  final double intensity;
  final double range;
  final double spotAngle;
  final bool castShadow;
  final SceneTransform transform;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'type': type.name,
        'color': color,
        'intensity': intensity,
        'range': range,
        'spot_angle': spotAngle,
        'cast_shadow': castShadow,
        'transform': transform.toJson(),
      };
}

/// Camera summary. Both FOV and focal length are exposed because Blender
/// users often think in focal length while runtime renderers often use FOV.
class SceneCamera {
  const SceneCamera({
    required this.id,
    required this.name,
    this.type = SceneCameraType.perspective,
    this.transform = const SceneTransform(),
    this.fovY = 0.7853981633974483,
    this.focalLengthMm = 50,
    this.sensorWidthMm = 36,
    this.near = 0.1,
    this.far = 1000,
    this.orthographicScale = 1,
  });

  final String id;
  final String name;
  final SceneCameraType type;
  final SceneTransform transform;
  final double fovY;
  final double focalLengthMm;
  final double sensorWidthMm;
  final double near;
  final double far;
  final double orthographicScale;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'type': type.name,
        'transform': transform.toJson(),
        'fov_y': fovY,
        'focal_length_mm': focalLengthMm,
        'sensor_width_mm': sensorWidthMm,
        'near': near,
        'far': far,
        'orthographic_scale': orthographicScale,
      };
}

/// A node in the Blender-inspired scene graph.
class SceneNode {
  const SceneNode({
    required this.id,
    required this.name,
    required this.type,
    this.parentId,
    this.childIds = const <String>[],
    this.transform = const SceneTransform(),
    this.visible = true,
    this.renderOrder = 0,
    this.mesh,
    this.material,
    this.bounds,
    this.pickId,
  });

  final String id;
  final String name;
  final SceneObjectType type;
  final String? parentId;
  final List<String> childIds;
  final SceneTransform transform;
  final bool visible;
  final int renderOrder;
  final SceneMeshSummary? mesh;
  final SceneMaterialSummary? material;
  final SceneBounds? bounds;
  final String? pickId;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'type': type.name,
        'parent': parentId,
        'children': childIds,
        'transform': transform.toJson(),
        'visible': visible,
        'render_order': renderOrder,
        if (mesh != null) 'mesh': mesh!.toJson(),
        if (material != null) 'material': material!.toJson(),
        if (bounds != null) 'bounds': bounds!.toJson(),
        if (pickId != null) 'pick_id': pickId,
      };
}

/// The full scene graph.
class SceneGraph {
  const SceneGraph({
    required this.backend,
    required this.revision,
    this.unit = 'meters',
    this.upAxis = 'Y',
    this.handedness = 'right',
    this.nodes = const <SceneNode>[],
    this.lights = const <SceneLight>[],
    this.cameras = const <SceneCamera>[],
    this.activeCameraId,
  });

  final String backend;
  final int revision;
  final String unit;
  final String upAxis;
  final String handedness;
  final List<SceneNode> nodes;
  final List<SceneLight> lights;
  final List<SceneCamera> cameras;
  final String? activeCameraId;

  Map<String, Object?> toJson() => <String, Object?>{
        'backend': backend,
        'revision': revision,
        'unit': unit,
        'up_axis': upAxis,
        'handedness': handedness,
        'nodes': nodes.map((node) => node.toJson()).toList(),
        'lights': lights.map((light) => light.toJson()).toList(),
        'cameras': cameras.map((camera) => camera.toJson()).toList(),
        'active_camera': activeCameraId,
      };
}

/// Renderer statistics.
class RenderStats {
  const RenderStats({
    this.drawCalls = 0,
    this.triangles = 0,
    this.lines = 0,
    this.points = 0,
    this.textures = 0,
    this.programs = 0,
    this.geometries = 0,
    this.estimatedBytes = 0,
    this.fps,
  });

  final int drawCalls;
  final int triangles;
  final int lines;
  final int points;
  final int textures;
  final int programs;
  final int geometries;
  final int estimatedBytes;
  final double? fps;

  Map<String, Object?> toJson() => <String, Object?>{
        'draw_calls': drawCalls,
        'triangles': triangles,
        'lines': lines,
        'points': points,
        'textures': textures,
        'programs': programs,
        'geometries': geometries,
        'estimated_bytes': estimatedBytes,
        if (fps != null) 'fps': fps,
      };
}

/// A structured scene error. [blenderEquivalent] is optional and is used
/// to help Blender-trained models map the failure.
class SceneError {
  const SceneError({
    required this.code,
    required this.message,
    this.objectId,
    this.blenderEquivalent,
  });

  final String code;
  final String message;
  final String? objectId;
  final String? blenderEquivalent;

  Map<String, Object?> toJson() => <String, Object?>{
        'code': code,
        'message': message,
        if (objectId != null) 'object_id': objectId,
        if (blenderEquivalent != null)
          'blender_equivalent': blenderEquivalent,
      };
}

/// Validation result.
class SceneValidationResult {
  const SceneValidationResult({
    required this.ok,
    this.errors = const <SceneError>[],
    this.warnings = const <SceneError>[],
  });

  final bool ok;
  final List<SceneError> errors;
  final List<SceneError> warnings;

  Map<String, Object?> toJson() => <String, Object?>{
        'ok': ok,
        'errors': errors.map((error) => error.toJson()).toList(),
        'warnings': warnings.map((error) => error.toJson()).toList(),
      };
}

/// Capture result.
class SceneCaptureResult {
  const SceneCaptureResult({
    required this.pngBytes,
    required this.width,
    required this.height,
    this.metadata = const <String, Object?>{},
  });

  final Uint8List pngBytes;
  final int width;
  final int height;
  final Map<String, Object?> metadata;
}

/// Export result.
class SceneExportResult {
  const SceneExportResult({
    required this.format,
    this.path,
    this.bytes,
    this.mimeType,
  });

  final String format;
  final String? path;
  final Uint8List? bytes;
  final String? mimeType;

  Map<String, Object?> toJson() => <String, Object?>{
        'format': format,
        if (path != null) 'path': path,
        if (mimeType != null) 'mime_type': mimeType,
        'byte_count': bytes?.length,
      };
}

/// Checkpoint handle.
class SceneCheckpoint {
  const SceneCheckpoint({
    required this.id,
    required this.label,
    required this.revision,
  });

  final String id;
  final String label;
  final int revision;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'label': label,
        'revision': revision,
      };
}