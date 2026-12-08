import 'dart:io';

import 'package:lexware_office_client/lexware_office_client.dart';
import 'package:test/test.dart';

void main() {
  test('package version matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('name: $packageName'));
    expect(pubspec, contains('version: $packageVersion'));
  });
}
