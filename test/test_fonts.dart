import 'dart:io';

import 'package:flutter/services.dart';

/// Muat font bundel aplikasi ke test, supaya ukuran teks sama dengan di HP
/// (tanpa ini test memakai font kotak "Ahem").
Future<void> loadAppFonts() async {
  Future<ByteData> bytes(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());

  final ui = FontLoader('PlusJakartaSans')
    ..addFont(bytes('assets/fonts/PlusJakartaSans.ttf'));
  final mono = FontLoader('IBMPlexMono')
    ..addFont(bytes('assets/fonts/IBMPlexMono-Regular.ttf'))
    ..addFont(bytes('assets/fonts/IBMPlexMono-Medium.ttf'))
    ..addFont(bytes('assets/fonts/IBMPlexMono-SemiBold.ttf'));
  await ui.load();
  await mono.load();
}
