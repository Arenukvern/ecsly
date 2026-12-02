// Parameters carry no `final`: this package compiles under language 3.13
// (where that modifier is an error) as well as 3.12.
// ignore_for_file: prefer_final_parameters

import 'dart:typed_data';

import 'scene_adapter.dart';
import 'scene_graph.dart';

class DelegatingSceneAdapter implements SceneAdapter {
  DelegatingSceneAdapter({SceneAdapter? initial})
      : _delegate = initial;

  SceneAdapter? _delegate;

  SceneAdapter? get delegate => _delegate;

  set delegate(SceneAdapter? value) {
    _delegate = value;
  }

  SceneAdapter _requireDelegate() {
    final delegate = _delegate;
    if (delegate == null) {
      throw StateError('No scene adapter is currently attached.');
    }
    return delegate;
  }

  @override
  String get backendName => _delegate?.backendName ?? 'unattached';

  @override
  int get revision => _delegate?.revision ?? 0;

  @override
  SceneGraph getSceneGraph() => _requireDelegate().getSceneGraph();

  @override
  SceneNode? getObject(String id) => _requireDelegate().getObject(id);

  @override
  SceneTransform getTransform(String id) => _requireDelegate().getTransform(id);

  @override
  void setTransform(String id, {SceneVec3? location, SceneVec3? rotationEuler, SceneVec3? scale}) =>
      _requireDelegate().setTransform(id, location: location, rotationEuler: rotationEuler, scale: scale);

  @override
  void setParent(String childId, String? parentId) =>
      _requireDelegate().setParent(childId, parentId);

  @override
  void attachGlb(Uint8List bytes, {String? name}) =>
      _requireDelegate().attachGlb(bytes, name: name);

  @override
  SceneCamera getCamera() => _requireDelegate().getCamera();

  @override
  void setCamera(SceneCamera camera) => _requireDelegate().setCamera(camera);

  @override
  RenderStats getRenderStats() => _requireDelegate().getRenderStats();

  @override
  List<SceneError> getErrors() => _requireDelegate().getErrors();

  @override
  Future<SceneCaptureResult?> captureFrame({required int width, required int height, Duration timeout = const Duration(milliseconds: 1000)}) =>
      _requireDelegate().captureFrame(width: width, height: height, timeout: timeout);

  @override
  SceneValidationResult validateScene() => _requireDelegate().validateScene();

  @override
  SceneCheckpoint checkpoint({String? label}) => _requireDelegate().checkpoint(label: label);

  @override
  void restoreCheckpoint(String id) => _requireDelegate().restoreCheckpoint(id);

  @override
  void undo() => _requireDelegate().undo();

  @override
  Future<SceneExportResult> exportScene({required String format, String? path}) =>
      _requireDelegate().exportScene(format: format, path: path);
}