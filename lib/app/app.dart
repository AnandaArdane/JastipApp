import 'package:material_ui/material_ui.dart';

import '../data/jastip_repository.dart';
import '../features/orders/order_list_screen.dart';
import '../theme/app_theme.dart';

class JastipApp extends StatelessWidget {
  const JastipApp({super.key, required this.repository});

  final JastipRepository repository;

  @override
  Widget build(BuildContext context) {
    // Sementara langsung buka event pertama; daftar event menyusul.
    final event = repository.events.first;
    return MaterialApp(
      title: 'Catatan Jastip',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: OrderListScreen(repository: repository, event: event),
    );
  }
}
