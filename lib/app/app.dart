import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';

class JastipApp extends StatelessWidget {
  const JastipApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Catatan Jastip',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const _TokenPreview(),
    );
  }
}

/// Layar sementara untuk mengecek token (warna & font) di HP.
/// Akan diganti layar daftar pesanan.
class _TokenPreview extends StatelessWidget {
  const _TokenPreview();

  @override
  Widget build(BuildContext context) {
    const swatches = {
      'brand': AppColors.brand,
      'ada': AppColors.ada,
      'beli': AppColors.beli,
      'kosong': AppColors.kosong,
      'batal': AppColors.batal,
      'danger': AppColors.danger,
      'ink': AppColors.ink,
      'line': AppColors.line,
    };
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.screenH),
          children: [
            Text('Catatan Jastip', style: AppText.title),
            const SizedBox(height: AppSpace.x6),
            Wrap(
              spacing: AppSpace.x3,
              runSpacing: AppSpace.x3,
              children: [
                for (final e in swatches.entries)
                  Container(
                    width: 80,
                    height: 44,
                    alignment: Alignment.bottomLeft,
                    padding: const EdgeInsets.all(AppSpace.x2),
                    decoration: BoxDecoration(
                      color: e.value,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(e.key, style: mono(10.5, color: Colors.white)),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.x8),
            Text('ZAHRA ABAYA', style: AppText.brand),
            Text('Abaya Hitam Polos', style: AppText.itemName),
            Text('Rp 450.000', style: AppText.price),
            Text('Siti · Hitam', style: AppText.meta),
          ],
        ),
      ),
    );
  }
}
