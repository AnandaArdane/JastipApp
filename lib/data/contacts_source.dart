import 'package:flutter_contacts/flutter_contacts.dart';

/// Satu kontak HP (nama + nomor) yang dipakai sebagai pelanggan.
class PhoneContact {
  const PhoneContact(this.name, this.phone);

  final String name;
  final String phone;
}

enum ContactsAccess { granted, denied, permanentlyDenied }

/// Sumber kontak HP. Diganti di test.
abstract class ContactsSource {
  /// Minta izin kontak (menampilkan dialog sistem kalau belum ditentukan).
  Future<ContactsAccess> requestAccess();

  /// Semua kontak yang punya nomor, urut nama.
  Future<List<PhoneContact>> loadAll();
}

/// Kontak asli dari HP (Android dan iOS) lewat flutter_contacts.
class DeviceContactsSource implements ContactsSource {
  const DeviceContactsSource();

  @override
  Future<ContactsAccess> requestAccess() async {
    final s = await FlutterContacts.permissions.request(PermissionType.read);
    return switch (s) {
      PermissionStatus.granted ||
      PermissionStatus.limited => ContactsAccess.granted,
      PermissionStatus.permanentlyDenied ||
      PermissionStatus.restricted => ContactsAccess.permanentlyDenied,
      _ => ContactsAccess.denied,
    };
  }

  @override
  Future<List<PhoneContact>> loadAll() async {
    final all = await FlutterContacts.getAll(
      properties: {ContactProperty.name, ContactProperty.phone},
    );
    final out = <PhoneContact>[
      for (final c in all)
        if (c.phones.isNotEmpty && (c.displayName ?? '').trim().isNotEmpty)
          PhoneContact(c.displayName!.trim(), c.phones.first.number),
    ];
    out.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return out;
  }
}
