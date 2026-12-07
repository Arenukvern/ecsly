import 'dart:typed_data';

import 'package:ecsly_flutter_scene_tools/ecsly_flutter_scene_tools.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('identical bytes match', () {
    final bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
    final result = comparePngBytes(bytes, bytes);
    expect(result.matches, isTrue);
    expect(result.differingBytes, 0);
  });

  test('different lengths do not match', () {
    final actual = Uint8List.fromList(<int>[1, 2, 3]);
    final expected = Uint8List.fromList(<int>[1, 2, 3, 4]);
    final result = comparePngBytes(actual, expected);
    expect(result.matches, isFalse);
    expect(result.differingBytes, 1);
  });

  test('different bytes do not match', () {
    final actual = Uint8List.fromList(<int>[1, 2, 3, 4]);
    final expected = Uint8List.fromList(<int>[1, 2, 9, 4]);
    final result = comparePngBytes(actual, expected);
    expect(result.matches, isFalse);
    expect(result.differingBytes, 1);
  });
}