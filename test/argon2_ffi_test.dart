import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:argon2_ffi_base/argon2_ffi_base.dart';
import 'package:flutter_test/flutter_test.dart';

/// Finds the native library: the path in the ARGON2_FFI_LIB environment
/// variable, else build/test_lib/libargon2_ffi.so relative to the package root.
/// Build it with:
///
///   cmake -S ios/Classes -B build/test_lib -DCMAKE_BUILD_TYPE=Release
///   cmake --build build/test_lib
String? _findLibrary() {
  final fromEnv = Platform.environment['ARGON2_FFI_LIB'];
  if (fromEnv != null && fromEnv.isNotEmpty) {
    final f = File(fromEnv);
    return f.existsSync() ? f.absolute.path : null;
  }
  final local = File('build/test_lib/libargon2_ffi.so');
  return local.existsSync() ? local.absolute.path : null;
}

Uint8List _hex(String hex) {
  final out = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

String _toHex(Uint8List bytes) => bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List _utf8(String s) => Uint8List.fromList(utf8.encode(s));

// Expected values were computed with an independent implementation,
// argon2-cffi 25.1.0 (argon2.low_level.hash_secret_raw), hash length 32 bytes
// for every vector. Argon2Arguments order: key, salt, memory (KiB), iterations,
// length, parallelism, type (0=d, 1=i, 2=id), version (0x10 or 0x13).
const _vectorKeyA = '01080f161d242b323940474e555c636a71787f868d949ba2a9b0b7bec5ccd3da';
const _vectorSaltA = '646b727980878e959ca3aab1b8bfc6cdd4dbe2e9f0f7fe050c131a21282f363d';

void main() {
  final libPath = _findLibrary();
  final skipReason = libPath == null
      ? 'libargon2_ffi.so not found. Build it with: '
          'cmake -S ios/Classes -B build/test_lib -DCMAKE_BUILD_TYPE=Release && '
          'cmake --build build/test_lib (or set ARGON2_FFI_LIB to its path).'
      : null;

  group(
    'hp_argon2_hash known answers',
    () {
      late Argon2FfiFlutter argon2;

      setUpAll(() {
        Argon2.resolveLibraryForceDynamic = true;
        argon2 = Argon2FfiFlutter(resolveLibrary: (_) => libPath!);
      });

      Uint8List run({
        required Uint8List key,
        required Uint8List salt,
        required int memoryKiB,
        required int iterations,
        required int parallelism,
        required int type,
        required int version,
      }) {
        return argon2.argon2(Argon2Arguments(
          key,
          salt,
          memoryKiB,
          iterations,
          32,
          parallelism,
          type,
          version,
        ));
      }

      // A) iterations=3, memory=32 KiB, parallelism=4
      final keyA = _hex(_vectorKeyA);
      final saltA = _hex(_vectorSaltA);

      test('A: type 0 (Argon2d) version 0x13', () {
        final result = run(
          key: keyA,
          salt: saltA,
          memoryKiB: 32,
          iterations: 3,
          parallelism: 4,
          type: 0,
          version: 0x13,
        );
        expect(_toHex(result), '6fb452ede095042f0657e3e10776460a7df381f345d2fb23a9215306b121828c');
      });

      test('A: type 0 (Argon2d) version 0x10', () {
        final result = run(
          key: keyA,
          salt: saltA,
          memoryKiB: 32,
          iterations: 3,
          parallelism: 4,
          type: 0,
          version: 0x10,
        );
        expect(_toHex(result), '48c347614cfcd7fb2c9b83c72d261023bae7729b3a1f85d81bd66653d6f0e8eb');
      });

      test('A: type 2 (Argon2id) version 0x13', () {
        final result = run(
          key: keyA,
          salt: saltA,
          memoryKiB: 32,
          iterations: 3,
          parallelism: 4,
          type: 2,
          version: 0x13,
        );
        expect(_toHex(result), '991f650cca088363ea696394d3a5a65ef27384c248f083b323d96a2647c3f368');
      });

      test('A: type 2 (Argon2id) version 0x10', () {
        final result = run(
          key: keyA,
          salt: saltA,
          memoryKiB: 32,
          iterations: 3,
          parallelism: 4,
          type: 2,
          version: 0x10,
        );
        expect(_toHex(result), '4a1121948350b7d9442c44b7dee8ea7ffa3d5d1ab4f836a0180ffdbfee24de7d');
      });

      // B) key='password', salt='somesaltsomesalt', iterations=2,
      // memory=65536 KiB, parallelism=4
      test('B: type 0 (Argon2d) version 0x13', () {
        final result = run(
          key: _utf8('password'),
          salt: _utf8('somesaltsomesalt'),
          memoryKiB: 65536,
          iterations: 2,
          parallelism: 4,
          type: 0,
          version: 0x13,
        );
        expect(_toHex(result), '712e04d2df55e83482da42a359f9ad85ad84e7da7eed3ad6a62823d689feb893');
      });

      test('B: type 2 (Argon2id) version 0x13', () {
        final result = run(
          key: _utf8('password'),
          salt: _utf8('somesaltsomesalt'),
          memoryKiB: 65536,
          iterations: 2,
          parallelism: 4,
          type: 2,
          version: 0x13,
        );
        expect(_toHex(result), 'ef68e65f3629bffdbcc81c7488c3a1d194b768a32db1a28575a4d675dba0da0f');
      });

      // C) key='password', salt='somesaltsomesalt', iterations=2,
      // memory=1024 KiB, parallelism=1
      test('C: type 0 (Argon2d) version 0x13', () {
        final result = run(
          key: _utf8('password'),
          salt: _utf8('somesaltsomesalt'),
          memoryKiB: 1024,
          iterations: 2,
          parallelism: 1,
          type: 0,
          version: 0x13,
        );
        expect(_toHex(result), 'da8b0f07d4e9cf5adf1e5f0f9b1f2520ebb61c23722d924882f690cc9917c163');
      });

      test('C: type 2 (Argon2id) version 0x13', () {
        final result = run(
          key: _utf8('password'),
          salt: _utf8('somesaltsomesalt'),
          memoryKiB: 1024,
          iterations: 2,
          parallelism: 1,
          type: 2,
          version: 0x13,
        );
        expect(_toHex(result), '08a19ee7f6d7f589c2ab6af18d6e724172b19f7d6fd462b38430ab31ceabeaf0');
      });

      test('type 2 is deterministic', () {
        Uint8List call() => run(
              key: _utf8('password'),
              salt: _utf8('somesaltsomesalt'),
              memoryKiB: 1024,
              iterations: 2,
              parallelism: 1,
              type: 2,
              version: 0x13,
            );
        expect(_toHex(call()), _toHex(call()));
      });

      test('type 3 throws', () {
        expect(
          () => run(
            key: _utf8('password'),
            salt: _utf8('somesaltsomesalt'),
            memoryKiB: 1024,
            iterations: 2,
            parallelism: 1,
            type: 3,
            version: 0x13,
          ),
          throwsA(anything),
        );
      });

      test('version 0x12 throws', () {
        expect(
          () => run(
            key: _utf8('password'),
            salt: _utf8('somesaltsomesalt'),
            memoryKiB: 1024,
            iterations: 2,
            parallelism: 1,
            type: 2,
            version: 0x12,
          ),
          throwsA(anything),
        );
      });
    },
    skip: skipReason,
  );
}
