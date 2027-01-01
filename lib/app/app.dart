import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/backup_platform.dart';
import '../data/contacts_source.dart';
import '../data/jastip_repository.dart';
import '../features/events/event_list_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/keyboard_guard.dart';

class JastipApp extends StatelessWidget {
  const JastipApp({
    super.key,
    required this.repository,
    this.contacts = const DeviceContactsSource(),
    this.now = DateTime.now,
    this.launcher = launchUrl,
    this.backupPlatform = const DeviceBackupPlatform(),
  });

  final JastipRepository repository;
  final ContactsSource contacts;
  final DateTime Function() now;
  final BackupPlatform backupPlatform;

  /// Pembuka tautan (WhatsApp). Bisa diganti di test.
  final Future<bool> Function(Uri uri, {LaunchMode mode}) launcher;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Catatan Jastip',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // Ukuran huruf Android ("Ukuran font" di Pengaturan) tidak ikut
      // membesarkan teks, supaya tampilan persis sama dengan mockup.
      navigatorObservers: [KeyboardDismissObserver()],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: TapOutsideToDismiss(child: child!),
      ),
      home: EventListScreen(
        repository: repository,
        contacts: contacts,
        now: now,
        launcher: launcher,
        backupPlatform: backupPlatform,
      ),
    );
  }
}
