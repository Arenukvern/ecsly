// Parameters carry no `final`: this package compiles under language 3.13
// (where that modifier is an error) as well as 3.12.
// ignore_for_file: prefer_final_parameters

import 'dart:convert';
import 'dart:io';

import 'package:mcp_toolkit/mcp_toolkit.dart'
    show AgentArguments, AgentCallEntry, AgentResult;

import 'package:ecsly_flutter_scene_core/ecsly_flutter_scene_core.dart';

/// Creates AgentCallEntry tools for a [SceneAdapter].
///
/// The adapter is captured by closure, so callers can create one adapter
/// per live scene and register its tools during app startup.
Set<AgentCallEntry> createSceneToolEntries(
  SceneAdapter adapter, {
  String namespace = 'scene',
}) {
  return <AgentCallEntry>{
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'scene_graph',
      description:
          'Returns the full Blender-inspired scene graph: nodes, transforms, '
          'mesh summaries, materials, lights, cameras and active camera. '
          'Blender equivalent: inspecting bpy.context.scene and bpy.data.objects.',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'properties': <String, Object?>{},
      },
      handler: (args) async {
        try {
          final graph = adapter.getSceneGraph();
          return AgentResult.success(data: graph.toJson());
        } on Object catch (error) {
          return AgentResult.failure(code: 'scene_graph_error', message: '$error');
        }
      },
    ),
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'get_object',
      description:
          'Returns one scene node by id. Blender equivalent: bpy.data.objects[name].',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'required': <String>['id'],
        'properties': <String, Object?>{
          'id': <String, Object?>{'type': 'string'},
        },
      },
      handler: (args) async {
        final id = _stringArg(args, 'id');
        if (id == null) {
          return AgentResult.failure(
            code: 'missing_id',
            message: 'id is required.',
          );
        }
        final node = adapter.getObject(id);
        if (node == null) {
          return AgentResult.failure(
            code: 'object_not_found',
            message: 'No object named "$id".',
            details: <String, Object?>{'blender_equivalent': 'bpy.data.objects[name]'},
          );
        }
        return AgentResult.success(data: node.toJson());
      },
    ),
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'get_transform',
      description:
          'Returns an object transform. Blender equivalent: Object.location, '
          'Object.rotation_euler and Object.scale.',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'required': <String>['id'],
        'properties': <String, Object?>{
          'id': <String, Object?>{'type': 'string'},
        },
      },
      handler: (args) async {
        final id = _stringArg(args, 'id');
        if (id == null) {
          return AgentResult.failure(code: 'missing_id', message: 'id is required.');
        }
        try {
          return AgentResult.success(data: adapter.getTransform(id).toJson());
        } on Object catch (error) {
          return AgentResult.failure(code: 'get_transform_error', message: '$error');
        }
      },
    ),
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'set_transform',
      description:
          'Applies a partial transform update. Null fields are unchanged. '
          'Rotation is radians. Blender equivalent: assigning Object.location, '
          'Object.rotation_euler and Object.scale.',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'required': <String>['id'],
        'properties': <String, Object?>{
          'id': <String, Object?>{'type': 'string'},
          'location': <String, Object?>{
            'type': 'array',
            'items': <String, Object?>{'type': 'number'},
            'minItems': 3,
            'maxItems': 3,
          },
          'rotation_euler': <String, Object?>{
            'type': 'array',
            'items': <String, Object?>{'type': 'number'},
            'minItems': 3,
            'maxItems': 3,
          },
          'scale': <String, Object?>{
            'type': 'array',
            'items': <String, Object?>{'type': 'number'},
            'minItems': 3,
            'maxItems': 3,
          },
        },
      },
      handler: (args) async {
        final id = _stringArg(args, 'id');
        if (id == null) {
          return AgentResult.failure(code: 'missing_id', message: 'id is required.');
        }
        try {
          adapter.setTransform(
            id,
            location: _vec3Arg(args, 'location'),
            rotationEuler: _vec3Arg(args, 'rotation_euler'),
            scale: _vec3Arg(args, 'scale'),
          );
          return AgentResult.success(
            data: <String, Object?>{
              'success': true,
              'id': id,
              'revision': adapter.revision,
              'transform': adapter.getTransform(id).toJson(),
            },
          );
        } on Object catch (error) {
          return AgentResult.failure(code: 'set_transform_error', message: '$error');
        }
      },
    ),
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'get_camera',
      description:
          'Returns the active camera. Blender equivalent: bpy.context.scene.camera.',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'properties': <String, Object?>{},
      },
      handler: (args) async {
        try {
          return AgentResult.success(data: adapter.getCamera().toJson());
        } on Object catch (error) {
          return AgentResult.failure(code: 'get_camera_error', message: '$error');
        }
      },
    ),
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'set_camera',
      description:
          'Replaces the active camera. Blender equivalent: assigning '
          'bpy.context.scene.camera and editing its data.',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'required': <String>['id', 'name'],
        'properties': <String, Object?>{
          'id': <String, Object?>{'type': 'string'},
          'name': <String, Object?>{'type': 'string'},
          'type': <String, Object?>{
            'type': 'string',
            'enum': <String>['perspective', 'orthographic'],
          },
          'location': <String, Object?>{
            'type': 'array',
            'items': <String, Object?>{'type': 'number'},
            'minItems': 3,
            'maxItems': 3,
          },
          'rotation_euler': <String, Object?>{
            'type': 'array',
            'items': <String, Object?>{'type': 'number'},
            'minItems': 3,
            'maxItems': 3,
          },
          'fov_y': <String, Object?>{'type': 'number'},
          'focal_length_mm': <String, Object?>{'type': 'number'},
          'near': <String, Object?>{'type': 'number'},
          'far': <String, Object?>{'type': 'number'},
        },
      },
      handler: (args) async {
        final id = _stringArg(args, 'id');
        final name = _stringArg(args, 'name');
        if (id == null || name == null) {
          return AgentResult.failure(
            code: 'missing_camera_fields',
            message: 'id and name are required.',
          );
        }
        try {
          final location = _vec3Arg(args, 'location');
          final rotation = _vec3Arg(args, 'rotation_euler');
          final camera = SceneCamera(
            id: id,
            name: name,
            type: _cameraTypeArg(args, 'type'),
            transform: SceneTransform(
              location: location ?? const SceneVec3.zero(),
              rotationEuler: rotation ?? const SceneVec3.zero(),
            ),
            fovY: _doubleArg(args, 'fov_y') ?? 0.7853981633974483,
            focalLengthMm: _doubleArg(args, 'focal_length_mm') ?? 50,
            near: _doubleArg(args, 'near') ?? 0.1,
            far: _doubleArg(args, 'far') ?? 1000,
          );
          adapter.setCamera(camera);
          return AgentResult.success(data: adapter.getCamera().toJson());
        } on Object catch (error) {
          return AgentResult.failure(code: 'set_camera_error', message: '$error');
        }
      },
    ),
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'render_stats',
      description:
          'Returns renderer statistics. Blender equivalent: render info and '
          'viewport statistics.',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'properties': <String, Object?>{},
      },
      handler: (args) async {
        try {
          return AgentResult.success(data: adapter.getRenderStats().toJson());
        } on Object catch (error) {
          return AgentResult.failure(code: 'render_stats_error', message: '$error');
        }
      },
    ),
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'get_errors',
      description:
          'Returns structured renderer/runtime errors. Blender equivalent: '
          'checking the console and info editor.',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'properties': <String, Object?>{},
      },
      handler: (args) async {
        try {
          return AgentResult.success(
            data: <String, Object?>{
              'errors': adapter.getErrors().map((error) => error.toJson()).toList(),
            },
          );
        } on Object catch (error) {
          return AgentResult.failure(code: 'get_errors_error', message: '$error');
        }
      },
    ),
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'validate_scene',
      description:
          'Runs scene invariants and returns errors/warnings. Blender '
          'equivalent: checking for invalid geometry, NaNs and broken constraints.',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'properties': <String, Object?>{},
      },
      handler: (args) async {
        try {
          final result = adapter.validateScene();
          return AgentResult.success(data: result.toJson());
        } on Object catch (error) {
          return AgentResult.failure(code: 'validate_scene_error', message: '$error');
        }
      },
    ),
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'capture_frame',
      description:
          'Captures one rendered frame as base64 PNG. Blender equivalent: '
          'rendering a viewport or final image.',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'properties': <String, Object?>{
          'width': <String, Object?>{'type': 'integer'},
          'height': <String, Object?>{'type': 'integer'},
          'timeout_ms': <String, Object?>{'type': 'integer'},
          'expected_png_base64': <String, Object?>{'type': 'string'},
          'golden_path': <String, Object?>{'type': 'string'},
        },
      },
      handler: (args) async {
        final width = _intArg(args, 'width') ?? 512;
        final height = _intArg(args, 'height') ?? 512;
        final timeoutMs = _intArg(args, 'timeout_ms') ?? 1000;
        try {
          final capture = await adapter.captureFrame(
            width: width,
            height: height,
            timeout: Duration(milliseconds: timeoutMs),
          );
          if (capture == null) {
            return AgentResult.failure(
              code: 'capture_unavailable',
              message: 'Frame capture is unavailable for this backend.',
            );
          }
          final expectedBase64 = _stringArg(args, 'expected_png_base64');
          final goldenPath = _stringArg(args, 'golden_path');
          Map<String, Object?>? golden;
          if (expectedBase64 != null) {
            final expected = base64Decode(expectedBase64);
            final comparison = comparePngBytes(capture.pngBytes, expected);
            golden = comparison.toJson();
          } else if (goldenPath != null) {
            final file = File(goldenPath);
            if (file.existsSync()) {
              final expected = await file.readAsBytes();
              final comparison = comparePngBytes(capture.pngBytes, expected);
              golden = comparison.toJson();
            }
          }
          return AgentResult.success(
            data: <String, Object?>{
              'width': capture.width,
              'height': capture.height,
              'png_base64': base64Encode(capture.pngBytes),
              'metadata': capture.metadata,
              if (golden != null) 'golden': golden,
            },
          );
        } on Object catch (error) {
          return AgentResult.failure(code: 'capture_frame_error', message: '$error');
        }
      },
    ),
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'checkpoint',
      description:
          'Creates a scene checkpoint. Blender equivalent: saving a version '
          'or creating a backup before an edit.',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'properties': <String, Object?>{
          'label': <String, Object?>{'type': 'string'},
        },
      },
      handler: (args) async {
        try {
          final checkpoint = adapter.checkpoint(label: _stringArg(args, 'label'));
          return AgentResult.success(data: checkpoint.toJson());
        } on Object catch (error) {
          return AgentResult.failure(code: 'checkpoint_error', message: '$error');
        }
      },
    ),
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'undo',
      description:
          'Undoes the last mutation when supported. Blender equivalent: Ctrl+Z.',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'properties': <String, Object?>{},
      },
      handler: (args) async {
        try {
          adapter.undo();
          return AgentResult.success(
            data: <String, Object?>{
              'success': true,
              'revision': adapter.revision,
            },
          );
        } on Object catch (error) {
          return AgentResult.failure(code: 'undo_error', message: '$error');
        }
      },
    ),
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'export_scene',
      description:
          'Exports the scene. GLTF/GLB is the preferred interchange format. '
          'Blender equivalent: File > Export > glTF 2.0.',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'required': <String>['format'],
        'properties': <String, Object?>{
          'format': <String, Object?>{'type': 'string'},
          'path': <String, Object?>{'type': 'string'},
        },
      },
      handler: (args) async {
        final format = _stringArg(args, 'format');
        if (format == null) {
          return AgentResult.failure(code: 'missing_format', message: 'format is required.');
        }
        try {
          final result = await adapter.exportScene(
            format: format,
            path: _stringArg(args, 'path'),
          );
          return AgentResult.success(data: result.toJson());
        } on Object catch (error) {
          return AgentResult.failure(code: 'export_scene_error', message: '$error');
        }
      },
    ),
    AgentCallEntry.tool(
      namespace: namespace,
      name: 'golden_baseline',
      description:
          'Captures a frame and either creates a golden baseline PNG at path '
          'or compares the capture to the existing baseline.',
      inputSchema: const <String, Object?>{
        'type': 'object',
        'required': <String>['path'],
        'properties': <String, Object?>{
          'path': <String, Object?>{'type': 'string'},
          'width': <String, Object?>{'type': 'integer'},
          'height': <String, Object?>{'type': 'integer'},
        },
      },
      handler: (args) async {
        final path = _stringArg(args, 'path');
        if (path == null) {
          return AgentResult.failure(code: 'missing_path', message: 'path is required.');
        }
        final width = _intArg(args, 'width') ?? 512;
        final height = _intArg(args, 'height') ?? 512;
        try {
          final capture = await adapter.captureFrame(width: width, height: height);
          if (capture == null) {
            return AgentResult.failure(
              code: 'capture_unavailable',
              message: 'Frame capture is unavailable for this backend.',
            );
          }
          final file = File(path);
          if (!file.existsSync()) {
            await file.parent.create(recursive: true);
            await file.writeAsBytes(capture.pngBytes);
            return AgentResult.success(data: <String, Object?>{
              'created': true,
              'path': path,
              'width': capture.width,
              'height': capture.height,
            });
          }
          final expected = await file.readAsBytes();
          final comparison = comparePngBytes(capture.pngBytes, expected);
          return AgentResult.success(data: <String, Object?>{
            'created': false,
            'path': path,
            'golden': comparison.toJson(),
          });
        } on Object catch (error) {
          return AgentResult.failure(code: 'golden_baseline_error', message: '$error');
        }
      },
    ),
  };
}

SceneVec3? _vec3Arg(AgentArguments args, String name) {
  final value = args[name];
  if (value == null) return null;
  if (value is List) {
    return SceneVec3.fromList(value.cast<num>());
  }
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
      final parsed = jsonDecode(trimmed);
      if (parsed is List) {
        return SceneVec3.fromList(parsed.cast<num>());
      }
    }
  }
  throw ArgumentError('Expected $name to be [x, y, z].');
}

String? _stringArg(AgentArguments args, String name) {
  final value = args[name];
  if (value is String && value.trim().isNotEmpty) return value.trim();
  return null;
}

int? _intArg(AgentArguments args, String name) {
  final value = args[name];
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

double? _doubleArg(AgentArguments args, String name) {
  final value = args[name];
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

SceneCameraType _cameraTypeArg(AgentArguments args, String name) {
  final value = _stringArg(args, name);
  return value == 'orthographic'
      ? SceneCameraType.orthographic
      : SceneCameraType.perspective;
}