import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';

void main() {
  final root = Directory.current.resolveSymbolicLinksSync();
  final spec = File('$root/contracts/api/openapi.yaml');
  final lock =
      jsonDecode(File('$root/contract.lock.json').readAsStringSync()) as Map;
  final digest = sha256.convert(spec.readAsBytesSync()).toString();
  if (digest != lock['sha256']) {
    throw StateError(
      'App API contract differs from its lock. Sync from the canonical backend.',
    );
  }
  final backend = File(
    '${Directory(root).parent.path}/jimmy&wax_backend/contracts/api/openapi.yaml',
  );
  if (backend.existsSync() &&
      sha256.convert(backend.readAsBytesSync()).toString() != digest) {
    throw StateError('App API contract differs from the adjacent backend.');
  }
  stdout.writeln('API contract ${lock['version']} verified ($digest).');
}
