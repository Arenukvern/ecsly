// Parameters carry no `final`: this package compiles under language 3.13
// (where that modifier is an error) as well as 3.12.
// ignore_for_file: prefer_final_parameters

import 'dart:typed_data';

/// Result of comparing two PNG byte buffers.
class GoldenImageComparison {
  const GoldenImageComparison({
    required this.matches,
    required this.actualBytes,
    required this.expectedBytes,
    required this.differingBytes,
  });

  final bool matches;
  final int actualBytes;
  final int expectedBytes;
  final int differingBytes;

  Map<String, Object?> toJson() => <String, Object?>{
        'matches': matches,
        'actual_bytes': actualBytes,
        'expected_bytes': expectedBytes,
        'differing_bytes': differingBytes,
      };
}

/// Compares two PNG byte buffers.
///
/// This is a byte-level comparison by default. Pixel-aware comparison should
/// be layered on top when a decoder is available, but byte equality is a
/// useful, deterministic first gate for CI.
GoldenImageComparison comparePngBytes(
  Uint8List actual,
  Uint8List expected,
) {
  if (actual.length != expected.length) {
    return GoldenImageComparison(
      matches: false,
      actualBytes: actual.length,
      expectedBytes: expected.length,
      differingBytes: (actual.length - expected.length).abs(),
    );
  }

  var differing = 0;
  for (var i = 0; i < actual.length; i++) {
    if (actual[i] != expected[i]) differing++;
  }

  return GoldenImageComparison(
    matches: differing == 0,
    actualBytes: actual.length,
    expectedBytes: expected.length,
    differingBytes: differing,
  );
}