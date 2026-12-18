import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// UUID v4 teks, dipakai sebagai kunci utama semua tabel.
String newUid() => _uuid.v4();
