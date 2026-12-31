import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Penjaga ke depan: semua isian sudah otomatis tercakup pengaman keyboard di
/// level aplikasi (lihat lib/widgets/keyboard_guard.dart). Tes ini mencegah
/// kode baru yang memintanya fokus sendiri atau melewati pengaman itu.
void main() {
  final dart = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  test('tidak ada autofocus / requestFocus di lib', () {
    final bad = <String>[];
    for (final f in dart) {
      final text = f.readAsStringSync();
      if (RegExp(r'autofocus:\s*true|\.requestFocus\(').hasMatch(text)) {
        bad.add(f.path);
      }
    }
    expect(
      bad,
      isEmpty,
      reason: 'Jangan minta fokus sendiri; keyboard hanya naik saat diketuk.',
    );
  });

  test('JastipApp memasang pengaman keyboard', () {
    final app = File('lib/app/app.dart').readAsStringSync();
    expect(app, contains('KeyboardDismissObserver'));
    expect(app, contains('TapOutsideToDismiss'));
  });

  test('semua Navigator tambahan tidak dibuat tanpa pengamat', () {
    final bad = dart
        .where((f) => f.readAsStringSync().contains('Navigator('))
        .map((f) => f.path)
        .toList();
    expect(
      bad,
      isEmpty,
      reason: 'Navigator baru perlu KeyboardDismissObserver',
    );
  });
}
