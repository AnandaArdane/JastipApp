import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/apps_script_source.dart';
import '../../data/sheets_export.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/app_toast.dart';
import 'backup_widgets.dart';

/// Panduan sekali pasang: salin skrip, tempel di Apps Script, deploy, lalu
/// tempel alamat web app di sini.
class SheetsSetupScreen extends StatefulWidget {
  const SheetsSetupScreen({
    super.key,
    required this.service,
    this.launcher = launchUrl,
  });

  final SheetsExportService service;
  final Future<bool> Function(Uri uri, {LaunchMode mode}) launcher;

  @override
  State<SheetsSetupScreen> createState() => _SheetsSetupScreenState();
}

class _SheetsSetupScreenState extends State<SheetsSetupScreen> {
  final _toast = ToastController();
  final _url = TextEditingController();
  bool _busy = false;
  bool _connected = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.service.url().then((u) {
      if (!mounted || u == null) return;
      setState(() {
        _url.text = u;
        _connected = true;
      });
    });
  }

  @override
  void dispose() {
    _toast.dispose();
    _url.dispose();
    super.dispose();
  }

  Future<void> _copy() async {
    final token = await widget.service.token();
    await Clipboard.setData(ClipboardData(text: appsScriptFor(token)));
    _toast.show('Skrip disalin');
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    final t = d?.text?.trim();
    if (t != null && t.isNotEmpty) setState(() => _url.text = t);
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.service.connect(_url.text);
      if (!mounted) return;
      setState(() => _connected = true);
      _toast.show('Tersambung');
    } on SheetsException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disconnect() async {
    await widget.service.disconnect();
    if (!mounted) return;
    setState(() {
      _url.clear();
      _connected = false;
    });
  }

  Widget _step(String n, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$n.', style: ui(15, weight: FontWeight.w800)),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: ui(15))),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(16, top + 6, 16, 30 + bottom),
            children: [
              const BackupHeader('Atur Google Sheets'),
              const SizedBox(height: 10),
              BackupCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _step(
                      '1',
                      'Buka sheets.new di browser (akun Google Anda) untuk membuat Sheet kosong.',
                    ),
                    _step('2', 'Menu Ekstensi > Apps Script. Hapus isinya.'),
                    _step(
                      '3',
                      'Tekan Salin skrip di bawah, lalu tempel di Apps Script dan simpan.',
                    ),
                    _step(
                      '4',
                      'Terapkan > Deployment baru > jenis Aplikasi web. Jalankan sebagai: Saya. Yang memiliki akses: Siapa saja. Setujui izin saat diminta.',
                    ),
                    _step(
                      '5',
                      'Salin URL aplikasi web (berakhiran /exec), tempel di bawah.',
                    ),
                    Text(
                      'Skrip memuat token rahasia yang dibuat aplikasi, jadi orang yang tahu URL saja tidak bisa mengisi Sheet Anda.',
                      style: ui(13, color: AppColors.ink2),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              BigButton('Salin skrip', onTap: _copy, primary: false),
              const SizedBox(height: 10),
              BigButton(
                'Buka sheets.new',
                onTap: () => widget.launcher(
                  Uri.parse('https://sheets.new'),
                  mode: LaunchMode.externalApplication,
                ),
                primary: false,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'URL aplikasi web',
                controller: _url,
                hint: 'https://script.google.com/macros/s/.../exec',
                keyboardType: TextInputType.url,
                error: _error,
                textCapitalization: TextCapitalization.none,
                onChanged: (_) => setState(() => _connected = false),
              ),
              const SizedBox(height: 10),
              BigButton('Tempel dari clipboard', onTap: _paste, primary: false),
              const SizedBox(height: 10),
              BigButton(
                _connected ? 'Tersambung' : 'Simpan dan uji',
                onTap: _url.text.trim().isEmpty || _connected ? null : _save,
                busy: _busy,
              ),
              if (_connected) ...[
                const SizedBox(height: 10),
                BigButton('Putuskan', onTap: _disconnect, primary: false),
                const SizedBox(height: 8),
                Text(
                  'Memutuskan membuat token baru. Skrip lama berhenti bekerja.',
                  style: ui(13, color: AppColors.ink2),
                ),
              ],
            ],
          ),
          AppToast(controller: _toast, bottom: 40),
        ],
      ),
    );
  }
}
