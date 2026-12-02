// Parameters carry no `final`: this package compiles under language 3.13
// (where that modifier is an error) as well as 3.12.
// ignore_for_file: prefer_final_parameters

import 'dart:async';

import 'dart:typed_data';

import 'scene_adapter.dart';
import 'scene_graph.dart';
import 'scene_invariants.dart';

/// A [SceneAdapter] implemented through callbacks.
///
/// This is the recommended integration point for Flutter apps: the app keeps
/// ownership of its renderer and scene graph, while this package provides
/// the typed tool layer and invariants.
class CallbackSceneAdapter implements SceneAdapter {
  CallbackSceneAdapter({
    required this.backendName,
    required this.sceneGraphSupplier,
    this.cameraSupplier,
    this.cameraSetter,
    this.transformSupplier,
    this.transformSetter,
    this.renderStatsSupplier,
    this.errorSupplier,
    this.captureFrameImpl,
    this.validateImpl,
    this.checkpointImpl,
    this.restoreCheckpointImpl,
    this.undoImpl,
    this.exportSceneImpl,
  });

  @override
  final String backendName;

  final SceneGraph Function() sceneGraphSupplier;
  final SceneCamera Function()? cameraSupplier;
  final void Function(SceneCamera camera)? cameraSetter;
  final SceneTransform Function(String id)? transformSupplier;
  final void Function(
    String id, {
    SceneVec3? location,
    SceneVec3? rotationEuler,
    SceneVec3? scale,
  })? transformSetter;
  final RenderStats Function()? renderStatsSupplier;
  final List<SceneError> Function()? errorSupplier;
  final Future<SceneCaptureResult?> Function({
    required int width,
    required int height,
    required Duration timeout,
  })? captureFrameImpl;
  final SceneValidationResult Function(SceneGraph graph)? validateImpl;
  final SceneCheckpoint Function({String? label})? checkpointImpl;
  final void Function(String id)? restoreCheckpointImpl;
  final void Function()? undoImpl;
  final Future<SceneExportResult> Function({
    required String format,
    String? path,
  })? exportSceneImpl;

  int _revision = 0;
  final List<SceneCheckpoint> _checkpoints = <SceneCheckpoint>[];

  @override
  int get revision => _revision;

  @override
  SceneGraph getSceneGraph() => sceneGraphSupplier();

  @override
  SceneNode? getObject(String id) {
    for (final node in getSceneGraph().nodes) {
      if (node.id == id) return node;
    }
    return null;
  }

  @override
  SceneTransform getTransform(String id) {
    final transform = transformSupplier?.call(id);
    if (transform != null) return transform;
    final node = getObject(id);
    if (node != null) return node.transform;
    return const SceneTransform();
  }

  @override
  void setTransform(
    String id, {
    SceneVec3? location,
    SceneVec3? rotationEuler,
    SceneVec3? scale,
  }) {
    if (transformSetter == null) {
      throw UnsupportedError('setTransform is not supported by this backend.');
    }
    transformSetter!(
      id,
      location: location,
      rotationEuler: rotationEuler,
      scale: scale,
    );
    _revision++;
  }

  @override
  void setParent(String childId, String? parentId) {
    throw UnsupportedError('setParent is not supported by this backend.');
  }

  @override
  void attachGlb(Uint8List bytes, {String? name}) {
    throw UnsupportedError('attachGlb is not supported by this backend.');
  }

  @override
  SceneCamera getCamera() =>
      cameraSupplier?.call() ?? getSceneGraph().cameras.firstOrNull ??
      const SceneCamera(id: 'camera', name: 'Camera');

  @override
  void setCamera(SceneCamera camera) {
    if (cameraSetter == null) {
      throw UnsupportedError('setCamera is not supported by this backend.');
    }
    cameraSetter!(camera);
    _revision++;
  }

  @override
  RenderStats getRenderStats() => renderStatsSupplier?.call() ?? const RenderStats();

  @override
  List<SceneError> getErrors() => errorSupplier?.call() ?? const <SceneError>[];

  @override
  Future<SceneCaptureResult?> captureFrame({
    required int width,
    required int height,
    Duration timeout = const Duration(milliseconds: 1000),
  }) async {
    if (captureFrameImpl == null) return null;
    return captureFrameImpl!(width: width, height: height, timeout: timeout);
  }

  @override
  SceneValidationResult validateScene() {
    if (validateImpl != null) return validateImpl!(getSceneGraph());
    return const SceneInvariants().validate(getSceneGraph());
  }

  @override
  SceneCheckpoint checkpoint({String? label}) {
    if (checkpointImpl != null) {
      final result = checkpointImpl!(label: label);
      _checkpoints.add(result);
      return result;
    }
    final result = SceneCheckpoint(
      id: 'checkpoint_${_checkpoints.length}',
      label: label ?? 'checkpoint',
      revision: _revision,
    );
    _checkpoints.add(result);
    return result;
  }

  @override
  void restoreCheckpoint(String id) {
    if (restoreCheckpointImpl != null) {
      restoreCheckpointImpl!(id);
      return;
    }
    final checkpoint = _checkpoints
        .where((item) => item.id == id)
        .firstOrNull;
    if (checkpoint == null) {
      throw ArgumentError('Unknown checkpoint: $id');
    }
    _revision = checkpoint.revision;
  }

  @override
  void undo() {
    if (undoImpl != null) {
      undoImpl!();
      _revision = _revision > 0 ? _revision - 1 : 0;
      return;
    }
    throw UnsupportedError('undo is not supported by this backend.');
  }

  @override
  Future<SceneExportResult> exportScene({
    required String format,
    String? path,
  }) async {
    if (exportSceneImpl != null) {
      return exportSceneImpl!(format: format, path: path);
    }
    return SceneExportResult(format: format, path: path);
  }
}

extension<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}