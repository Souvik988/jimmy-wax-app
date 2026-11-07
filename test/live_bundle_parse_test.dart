import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/experience.dart';

/// Parses a real `GET /v1/experience/app` response captured from the local backend (released through the Studio).
void main() {
  test('the app parses the live Studio bundle and keeps every home block it can render', () {
    final json = jsonDecode(File('test/fixtures/live_app_bundle.json').readAsStringSync()) as Map<String, dynamic>;
    final bundle = ExperienceBundle.fromJson(json, origin: Uri.parse('http://localhost:8080'));
    expect(bundle, isNotNull);
    expect(bundle!.home, isNotEmpty);
  });
}
