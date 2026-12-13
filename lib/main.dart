import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'data/jastip_repository.dart';
import 'data/sqlite_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = JastipRepository(await SqliteStore.open());
  await repository.load();
  runApp(JastipApp(repository: repository));
}
