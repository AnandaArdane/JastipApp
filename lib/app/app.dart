import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/contacts_source.dart';
import '../data/jastip_repository.dart';
import '../features/events/event_list_screen.dart';
import '../theme/app_theme.dart';

class JastipApp extends StatelessWidget {
  const JastipApp({
    super.key,
    required this.repository,
    this.contacts = const DeviceContactsSource(),
    this.now = DateTime.now,
    this.launcher = launchUrl,
  });

  final JastipRepository repository;
  final ContactsSource contacts;
  final DateTime Function() now;

  /// Pembuka tautan (WhatsApp). Bisa diganti di test.
  final Future<bool> Function(Uri uri, {LaunchMode mode}) launcher;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Catatan Jastip',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: EventListScreen(
        repository: repository,
        contacts: contacts,
        now: now,
        launcher: launcher,
      ),
    );
  }
}
