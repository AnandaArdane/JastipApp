import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'data/jastip_repository.dart';
import 'data/sqlite_store.dart';
import 'features/orders/sample_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await SqliteStore.open();
  final repository = JastipRepository(store);
  await repository.load();
  // Sementara: isi data contoh saat database masih kosong, sampai form
  // tambah event dan pesanan selesai.
  if (repository.events.isEmpty) {
    for (final e in sampleEvents) {
      await repository.saveEvent(e);
    }
    for (final o in sampleOrders) {
      await repository.saveOrder(o);
    }
  }
  runApp(JastipApp(repository: repository));
}
