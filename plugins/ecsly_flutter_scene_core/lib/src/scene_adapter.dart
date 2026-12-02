// Parameters carry no `final`: this package compiles under language 3.13
// (where that modifier is an error) as well as 3.12.
// ignore_for_file: prefer_final_parameters

import 'dart:typed_data';

import 'scene_graph.dart';

/// The backend seam. flutter_scene is the default implementation, but
/// this interface can be implemented for another renderer without changing
/// the tool layer.
abstract class SceneAdapter {
  /// Human-readable backend name, e.g. "flutter_scene", "r3f".
  String get backendName;

  /// Current scene revision. Incremented by every successful mutation.
  int get revision;

  /// Returns the full Blender-inspired scene graph.
  SceneGraph getSceneGraph();

  /// Returns one node by id, or null.
  SceneNode? getObject(String id);

  /// Returns the current transform for an object.
  SceneTransform getTransform(String id);

  /// Applies a partial transform update. Null fields are left unchanged.
  void setTransform(
    String id, {
    SceneVec3? location,
    SceneVec3? rotationEuler,
    SceneVec3? scale,
  });

  /// Moves [childId] under [parentId], or to the scene root when null.
  void setParent(String childId, String? parentId);

  /// Attaches a GLB asset to the scene.
  void attachGlb(Uint8List bytes, {String? name});

  /// Returns the active camera.
  SceneCamera getCamera();

  /// Replaces the active camera.
  void setCamera(SceneCamera camera);

  /// Returns renderer statistics.
  RenderStats getRenderStats();

  /// Returns structured renderer/runtime errors.
  List<SceneError> getErrors();

  /// Captures one frame. Returns null when capture is unavailable.
  Future<SceneCaptureResult?> captureFrame({
    required int width,
    required int height,
    Duration timeout = const Duration(milliseconds: 1000),
  });

  /// Runs all invariants and returns a structured result.
  SceneValidationResult validateScene();

  /// Creates a checkpoint. The adapter decides whether this is a deep
  /// snapshot or a revision marker.
  SceneCheckpoint checkpoint({String? label});

  /// Restores a checkpoint created by this adapter.
  void restoreCheckpoint(String id);

  /// Undoes the last mutation if supported.
  void undo();

  /// Exports the scene. The backend chooses whether [path] is required.
  Future<SceneExportResult> exportScene({
    required String format,
    String? path,
  });
}

/// Result of a mutation.
class SceneMutationResult {
  const SceneMutationResult({
    required this.success,
    required this.revision,
    this.objectId,
    this.message,
    this.errors = const <SceneError>[],
  });

  final bool success;
  final int revision;
  final String? objectId;
  final String? message;
  final List<SceneError> errors;

  Map<String, Object?> toJson() => <String, Object?>{
        'success': success,
        'revision': revision,
        if (objectId != null) 'object_id': objectId,
        if (message != null) 'message': message,
        'errors': errors.map((error) => error.toJson()).toList(),
      };
}

/// A no-op adapter useful for tests and unsupported backends.
class UnsupportedSceneAdapter implements SceneAdapter {
  const UnsupportedSceneAdapter({this.backendName = 'unsupported'});

  @override
  final String backendName;

  @override
  int get revision => 0;

  @override
  SceneGraph getSceneGraph() => SceneGraph(
        backend: backendName,
        revision: revision,
      );

  @override
  SceneNode? getObject(String id) => null;

  @override
  SceneTransform getTransform(String id) => const SceneTransform();

  @override
  void setTransform(
    String id, {
    SceneVec3? location,
    SceneVec3? rotationEuler,
    SceneVec3? scale,
  }) {}

  @override
  void setParent(String childId, String? parentId) {}

  @override
  void attachGlb(Uint8List bytes, {String? name}) {}

  @override
  SceneCamera getCamera() => const SceneCamera(id: 'camera', name: 'Camera');

  @override
  void setCamera(SceneCamera camera) {}

  @override
  RenderStats getRenderStats() => const RenderStats();

  @override
  List<SceneError> getErrors() => const <SceneError>[];

  @override
  Future<SceneCaptureResult?> captureFrame({
    required int width,
    required int height,
    Duration timeout = const Duration(milliseconds: 1000),
  }) async =>
      null;

  @override
  SceneValidationResult validateScene() =>
      const SceneValidationResult(ok: true);

  @override
  SceneCheckpoint checkpoint({String? label}) =>
      SceneCheckpoint(id: 'unsupported', label: label ?? 'unsupported', revision: 0);

  @override
  void restoreCheckpoint(String id) {}

  @override
  void undo() {}

  @override
  Future<SceneExportResult> exportScene({
    required String format,
    String? path,
  }) async =>
      SceneExportResult(format: format, path: path);
}