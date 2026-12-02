// Parameters carry no `final`: this package compiles under language 3.13
// (where that modifier is an error) as well as 3.12.
// ignore_for_file: prefer_final_parameters

import 'scene_graph.dart';

/// Pure invariants for a [SceneGraph]. These are intentionally conservative
/// and backend-agnostic: they catch the common silent 3D failures that a
/// compiler cannot see.
class SceneInvariants {
  const SceneInvariants();

  SceneValidationResult validate(SceneGraph graph) {
    final errors = <SceneError>[];
    final warnings = <SceneError>[];

    if (graph.nodes.isEmpty && graph.lights.isEmpty && graph.cameras.isEmpty) {
      warnings.add(
        const SceneError(
          code: 'empty_scene',
          message: 'Scene has no nodes, lights or cameras.',
        ),
      );
    }

    final nodeIds = graph.nodes.map((node) => node.id).toSet();
    if (nodeIds.length != graph.nodes.length) {
      errors.add(
        const SceneError(
          code: 'duplicate_node_id',
          message: 'Two or more scene nodes share the same id.',
        ),
      );
    }

    for (final node in graph.nodes) {
      _validateNode(node, nodeIds, errors, warnings);
    }

    for (final camera in graph.cameras) {
      _validateCamera(camera, errors, warnings);
    }

    if (graph.activeCameraId != null &&
        !graph.cameras.any((camera) => camera.id == graph.activeCameraId)) {
      errors.add(
        SceneError(
          code: 'unknown_active_camera',
          message: 'Active camera "${graph.activeCameraId}" is not in cameras.',
          objectId: graph.activeCameraId,
        ),
      );
    }

    if (graph.cameras.isEmpty) {
      warnings.add(
        const SceneError(
          code: 'no_camera',
          message: 'Scene has no camera; rendering will be undefined.',
        ),
      );
    }

    return SceneValidationResult(
      ok: errors.isEmpty,
      errors: errors,
      warnings: warnings,
    );
  }

  void _validateNode(
    SceneNode node,
    Set<String> nodeIds,
    List<SceneError> errors,
    List<SceneError> warnings,
  ) {
    final transform = node.transform;
    if (transform.location.isNaN ||
        transform.rotationEuler.isNaN ||
        transform.scale.isNaN) {
      errors.add(
        SceneError(
          code: 'nan_transform',
          message: 'Node transform contains NaN.',
          objectId: node.id,
          blenderEquivalent: 'Object.location / rotation_euler / scale',
        ),
      );
    }
    if (transform.location.isInfinite ||
        transform.rotationEuler.isInfinite ||
        transform.scale.isInfinite) {
      errors.add(
        SceneError(
          code: 'infinite_transform',
          message: 'Node transform contains Infinity.',
          objectId: node.id,
        ),
      );
    }
    if (transform.scale.x == 0 ||
        transform.scale.y == 0 ||
        transform.scale.z == 0) {
      errors.add(
        SceneError(
          code: 'zero_scale',
          message: 'Node scale has a zero component.',
          objectId: node.id,
          blenderEquivalent: 'Object.scale',
        ),
      );
    }
    if (transform.scale.x < 0 ||
        transform.scale.y < 0 ||
        transform.scale.z < 0) {
      warnings.add(
        SceneError(
          code: 'negative_scale',
          message: 'Node has negative scale; may invert normals.',
          objectId: node.id,
        ),
      );
    }

    if (node.parentId != null && !nodeIds.contains(node.parentId)) {
      errors.add(
        SceneError(
          code: 'unknown_parent',
          message: 'Node parent "${node.parentId}" does not exist.',
          objectId: node.id,
        ),
      );
    }
    for (final childId in node.childIds) {
      if (!nodeIds.contains(childId)) {
        errors.add(
          SceneError(
            code: 'unknown_child',
            message: 'Node child "$childId" does not exist.',
            objectId: node.id,
          ),
        );
      }
    }

    if (node.mesh != null) {
      final mesh = node.mesh!;
      if (mesh.vertexCount <= 0) {
        errors.add(
          SceneError(
            code: 'empty_mesh',
            message: 'Mesh has no vertices.',
            objectId: node.id,
            blenderEquivalent: 'Mesh data with zero vertices',
          ),
        );
      }
      if (mesh.triangleCount <= 0 && mesh.vertexCount > 0) {
        warnings.add(
          SceneError(
            code: 'mesh_no_faces',
            message: 'Mesh has vertices but no triangles.',
            objectId: node.id,
          ),
        );
      }
      if (!mesh.hasNormals) {
        warnings.add(
          SceneError(
            code: 'mesh_no_normals',
            message: 'Mesh has no normals; lighting may be wrong.',
            objectId: node.id,
          ),
        );
      }
      if (mesh.bounds != null && !mesh.bounds!.isValid) {
        errors.add(
          SceneError(
            code: 'invalid_bounds',
            message: 'Mesh bounds are invalid.',
            objectId: node.id,
          ),
        );
      }
    }

    if (node.visible && node.bounds != null) {
      final bounds = node.bounds!;
      if (bounds.size.x == 0 && bounds.size.y == 0 && bounds.size.z == 0) {
        warnings.add(
          SceneError(
            code: 'zero_size_bounds',
            message: 'Visible node has zero-size bounds.',
            objectId: node.id,
          ),
        );
      }
    }

    if (node.material != null) {
      final material = node.material!;
      if (material.baseColor.length != 4) {
        errors.add(
          SceneError(
            code: 'invalid_base_color',
            message: 'Material base color must have 4 components.',
            objectId: node.id,
          ),
        );
      }
      if (material.roughness < 0 || material.roughness > 1) {
        warnings.add(
          SceneError(
            code: 'roughness_out_of_range',
            message: 'Material roughness is outside [0, 1].',
            objectId: node.id,
          ),
        );
      }
      if (material.metallic < 0 || material.metallic > 1) {
        warnings.add(
          SceneError(
            code: 'metallic_out_of_range',
            message: 'Material metallic is outside [0, 1].',
            objectId: node.id,
          ),
        );
      }
      if (material.alpha < 0 || material.alpha > 1) {
        warnings.add(
          SceneError(
            code: 'alpha_out_of_range',
            message: 'Material alpha is outside [0, 1].',
            objectId: node.id,
          ),
        );
      }
    }
  }

  void _validateCamera(
    SceneCamera camera,
    List<SceneError> errors,
    List<SceneError> warnings,
  ) {
    if (camera.near <= 0) {
      errors.add(
        SceneError(
          code: 'invalid_near_clip',
          message: 'Camera near clip must be greater than zero.',
          objectId: camera.id,
        ),
      );
    }
    if (camera.far <= camera.near) {
      errors.add(
        SceneError(
          code: 'invalid_far_clip',
          message: 'Camera far clip must be greater than near clip.',
          objectId: camera.id,
        ),
      );
    }
    if (camera.type == SceneCameraType.perspective && camera.fovY <= 0) {
      errors.add(
        SceneError(
          code: 'invalid_fov',
          message: 'Perspective camera FOV must be greater than zero.',
          objectId: camera.id,
        ),
      );
    }
    if (camera.transform.location.isNaN || camera.transform.scale.isNaN) {
      errors.add(
        SceneError(
          code: 'nan_camera_transform',
          message: 'Camera transform contains NaN.',
          objectId: camera.id,
        ),
      );
    }
  }
}