import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/features/orders/sample_data.dart';

/// Repository berisi data contoh, di memori.
Future<JastipRepository> sampleRepository() async {
  final repo = JastipRepository(
    MemoryStore(events: sampleEvents, orders: sampleOrders),
  );
  await repo.load();
  return repo;
}
