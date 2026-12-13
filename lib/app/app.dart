import 'package:material_ui/material_ui.dart';

import '../features/orders/order_list_screen.dart';
import '../features/orders/sample_data.dart';
import '../theme/app_theme.dart';

class JastipApp extends StatelessWidget {
  const JastipApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Catatan Jastip',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const OrderListScreen(event: sampleEvent),
    );
  }
}
