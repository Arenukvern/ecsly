// Parameters carry no `final`: this package compiles under language 3.13
// (where that modifier is an error) as well as 3.12.
// ignore_for_file: prefer_final_parameters

import 'dart:typed_data';

import 'package:flutter_scene/fscene.dart' show realizeScene;
import 'package:flutter_scene/scene.dart' as fls;
import 'package:flutter_scene/src/components/directional_light_component.dart';
import 'package:flutter_scene/src/components/point_light_component.dart';
import 'package:flutter_scene/src/components/rect_area_light_component.dart';
import 'package:flutter_scene/src/components/spot_light_component.dart';
import 'package:flutter_scene/src/importer/in_memory_import.dart'
    show importGlbToSceneDocument;
import 'package:vector_math/vector_math.dart';

import 'package:ecsly_flutter_scene_core/ecsly_flutter_scene_core.dart';

/// A [SceneAdapter] backed by a real flutter_scene [fls.Scene].
class FlutterSceneAdapter implements SceneAdapter {
  FlutterSceneAdapter({
    required this.scene,
    required this.camera,
    this.capture,
  });

  final fls.Scene scene;
  final fls.Camera camera;
  final dynamic capture;

  int _revision = 0;
  final Map<String, fls.Node> _nodes = <String, fls.Node>{};

  @override
  String get backendName => 'flutter_scene';

  @override
  int get revision => _revision;

  Map<String, fls.Node> _indexNodes() {
    _nodes.clear();
    void visit(fls.Node node) {
      final id = _idFor(node);
      _nodes[id] = node;
      for (final child in node.children) {
        visit(child);
      }
    }

    for (final child in scene.root.children) {
      visit(child);
    }
    return _nodes;
  }

  String _idFor(fls.Node node) =>
      node.name.isNotEmpty ? node.name : identityHashCode(node).toString();

  SceneNode _toSceneNode(fls.Node node) {
    final mesh = node.mesh;
    SceneMeshSummary? meshSummary;
    if (mesh != null) {
      meshSummary = SceneMeshSummary(
        vertexCount: 0,
        triangleCount: 0,
      );
    }
    SceneMaterialSummary? materialSummary;
    if (mesh != null && mesh.primitives.isNotEmpty) {
      materialSummary = SceneMaterialSummary(
        name: mesh.primitives.first.material.name.isEmpty
            ? 'material'
            : mesh.primitives.first.material.name,
      );
    }
    return SceneNode(
      id: _idFor(node),
      name: node.name,
      type: SceneObjectType.mesh,
      transform: SceneTransform(
        location: SceneVec3(
          node.position.x,
          node.position.y,
          node.position.z,
        ),
        rotationEuler: SceneVec3(0, 0, 0),
        scale: SceneVec3(node.scale.x, node.scale.y, node.scale.z),
      ),
      visible: node.visible,
      renderOrder: node.renderOrder.round(),
      mesh: meshSummary,
      material: materialSummary,
      bounds: null,
    );
  }

  @override
  SceneGraph getSceneGraph() {
    _indexNodes();
    final nodes = <SceneNode>[];
    void visit(fls.Node node) {
      nodes.add(_toSceneNode(node));
      for (final child in node.children) {
        visit(child);
      }
    }

    for (final child in scene.root.children) {
      visit(child);
    }

    final lights = _collectLights();

    return SceneGraph(
      backend: backendName,
      revision: _revision,
      unit: 'meters',
      upAxis: 'Y',
      handedness: 'right',
      nodes: nodes,
      lights: lights,
      cameras: <SceneCamera>[
        SceneCamera(
          id: 'camera',
          name: 'Camera',
          transform: SceneTransform(
            location: SceneVec3(
              camera.position.x,
              camera.position.y,
              camera.position.z,
            ),
          ),
        ),
      ],
      activeCameraId: 'camera',
    );
  }

  List<SceneLight> _collectLights() {
    final lights = <SceneLight>[];
    void visit(fls.Node node) {
      final directional = node.getComponents<DirectionalLightComponent>();
      for (final component in directional) {
        lights.add(
          SceneLight(
            id: _idFor(node),
            name: node.name.isEmpty ? 'directional_light' : node.name,
            type: SceneLightType.sun,
            color: <double>[
              component.light.color.x,
              component.light.color.y,
              component.light.color.z,
            ],
            intensity: component.light.intensity,
            castShadow: component.light.castsShadow,
            transform: SceneTransform(
              location: SceneVec3(node.position.x, node.position.y, node.position.z),
            ),
          ),
        );
      }
      final points = node.getComponents<PointLightComponent>();
      for (final component in points) {
        lights.add(
          SceneLight(
            id: _idFor(node),
            name: node.name.isEmpty ? 'point_light' : node.name,
            type: SceneLightType.point,
            color: <double>[
              component.light.color.x,
              component.light.color.y,
              component.light.color.z,
            ],
            intensity: component.light.intensity,
            range: component.light.range,
            transform: SceneTransform(
              location: SceneVec3(node.position.x, node.position.y, node.position.z),
            ),
          ),
        );
      }
      final spots = node.getComponents<SpotLightComponent>();
      for (final component in spots) {
        lights.add(
          SceneLight(
            id: _idFor(node),
            name: node.name.isEmpty ? 'spot_light' : node.name,
            type: SceneLightType.spot,
            color: <double>[
              component.light.color.x,
              component.light.color.y,
              component.light.color.z,
            ],
            intensity: component.light.intensity,
            range: component.light.range,
            spotAngle: component.light.outerConeAngle,
            castShadow: component.light.castsShadow,
            transform: SceneTransform(
              location: SceneVec3(node.position.x, node.position.y, node.position.z),
            ),
          ),
        );
      }
      final rects = node.getComponents<RectAreaLightComponent>();
      for (final component in rects) {
        lights.add(
          SceneLight(
            id: _idFor(node),
            name: node.name.isEmpty ? 'area_light' : node.name,
            type: SceneLightType.area,
            color: <double>[
              component.light.color.x,
              component.light.color.y,
              component.light.color.z,
            ],
            intensity: component.light.intensity,
            range: component.light.range,
            transform: SceneTransform(
              location: SceneVec3(node.position.x, node.position.y, node.position.z),
            ),
          ),
        );
      }
      for (final child in node.children) {
        visit(child);
      }
    }

    for (final child in scene.root.children) {
      visit(child);
    }
    return lights;
  }

  fls.Node? _node(String id) {
    if (_nodes.isEmpty) _indexNodes();
    return _nodes[id];
  }

  @override
  SceneNode? getObject(String id) {
    final node = _node(id);
    if (node == null) return null;
    return _toSceneNode(node);
  }

  @override
  SceneTransform getTransform(String id) {
    final node = _node(id);
    if (node == null) return const SceneTransform();
    return SceneTransform(
      location: SceneVec3(node.position.x, node.position.y, node.position.z),
      scale: SceneVec3(node.scale.x, node.scale.y, node.scale.z),
    );
  }

  @override
  void setTransform(
    String id, {
    SceneVec3? location,
    SceneVec3? rotationEuler,
    SceneVec3? scale,
  }) {
    final node = _node(id);
    if (node == null) {
      throw ArgumentError('Unknown node: $id');
    }
    if (location != null) {
      node.position = Vector3(location.x, location.y, location.z);
    }
    if (rotationEuler != null) {
      node.rotation = Quaternion.euler(
        rotationEuler.y,
        rotationEuler.x,
        rotationEuler.z,
      );
    }
    if (scale != null) {
      node.scale = Vector3(scale.x, scale.y, scale.z);
    }
    _revision++;
  }

  void setParent(String childId, String? parentId) {
    final child = _node(childId);
    if (child == null) throw ArgumentError('Unknown child: $childId');
    if (child.parent != null) {
      child.parent!.remove(child);
    }
    if (parentId == null) {
      scene.add(child);
    } else {
      final parent = _node(parentId);
      if (parent == null) throw ArgumentError('Unknown parent: $parentId');
      parent.add(child);
    }
    _revision++;
  }

  void attachGlb(Uint8List bytes, {String? name}) {
    final document = importGlbToSceneDocument(bytes);
    final node = realizeScene(document);
    if (name != null && name.isNotEmpty) {
      node.name = name;
    }
    scene.add(node);
    _revision++;
  }

  @override
  SceneCamera getCamera() => SceneCamera(
        id: 'camera',
        name: 'Camera',
        transform: SceneTransform(
          location: SceneVec3(camera.position.x, camera.position.y, camera.position.z),
        ),
      );

  @override
  void setCamera(SceneCamera next) {
    final dynamic mutableCamera = camera;
    mutableCamera.position = Vector3(
      next.transform.location.x,
      next.transform.location.y,
      next.transform.location.z,
    );
    _revision++;
  }

  @override
  RenderStats getRenderStats() => const RenderStats();

  @override
  List<SceneError> getErrors() => const <SceneError>[];

  @override
  Future<SceneCaptureResult?> captureFrame({
    required int width,
    required int height,
    Duration timeout = const Duration(milliseconds: 1000),
  }) async {
    if (capture == null) return null;
    capture.armed = true;
    final bytes = await capture.capture(width: width, height: height, timeout: timeout);
    if (bytes == null) return null;
    return SceneCaptureResult(pngBytes: bytes, width: width, height: height);
  }

  @override
  SceneValidationResult validateScene() => const SceneInvariants().validate(getSceneGraph());

  @override
  SceneCheckpoint checkpoint({String? label}) =>
      SceneCheckpoint(id: 'flutter_${_revision}', label: label ?? 'checkpoint', revision: _revision);

  @override
  void restoreCheckpoint(String id) {}

  @override
  void undo() {
    if (_revision > 0) _revision--;
  }

  @override
  Future<SceneExportResult> exportScene({
    required String format,
    String? path,
  }) async =>
      SceneExportResult(format: format, path: path);
}