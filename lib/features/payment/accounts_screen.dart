import 'package:material_ui/material_ui.dart';

import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/dashed_border.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/svg_icon.dart';
import '../orders/order.dart';

/// Lencana tiga huruf nama bank.
class BankBadge extends StatelessWidget {
  const BankBadge(this.text, {super.key, this.size = 44});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.ink,
      borderRadius: BorderRadius.circular(size > 42 ? 12 : 10),
    ),
    child: Text(
      text,
      style: ui(
        size > 42 ? 12 : 11.5,
        weight: FontWeight.w800,
        color: const Color(0xFFFFFFFF),
      ),
    ),
  );
}

/// Rekening transfer (papan C2): daftar, pilih default, tambah, hapus, dan
/// catatan di akhir pesan WA.
class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key, required this.repository});

  final JastipRepository repository;

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  final _toast = ToastController();
  // Kursor di awal, supaya catatan panjang terbaca dari depan.
  late final _note = TextEditingController.fromValue(
    TextEditingValue(
      text: widget.repository.paymentNote,
      selection: const TextSelection.collapsed(offset: 0),
    ),
  );
  bool _adding = false;

  JastipRepository get _repo => widget.repository;

  @override
  void dispose() {
    _toast.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    await _repo.savePaymentNote(_note.text);
    if (mounted) Navigator.of(context).maybePop();
  }

  Future<void> _add(String bank, String number, String holder) async {
    await _repo.addAccount(
      BankAccount(bank: bank, number: number, holder: holder),
    );
    setState(() => _adding = false);
    _toast.show('Rekening $bank ditambahkan');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final top = MediaQuery.paddingOf(context).top;
        final bottom = MediaQuery.paddingOf(context).bottom;
        final accounts = _repo.accounts;
        final def = _repo.defaultAccount;
        return PopScope(
          canPop: !_adding,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) setState(() => _adding = false);
          },
          child: Scaffold(
            body: Stack(
              children: [
                ListView(
                  padding: EdgeInsets.fromLTRB(16, top + 10, 16, 110 + bottom),
                  children: [
                    const ScreenHeader(
                      title: 'Rekening transfer',
                      subtitle: 'Tampil di pesan WA ke pelanggan',
                    ),
                    const SizedBox(height: 16),
                    if (accounts.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 24,
                        ),
                        child: Text(
                          'Belum ada rekening. Tambahkan satu supaya pelanggan tahu mau transfer ke mana.',
                          textAlign: TextAlign.center,
                          style: AppText.bodySecondary,
                        ),
                      ),
                    for (final a in accounts) ...[
                      _AccountRow(
                        account: a,
                        isDefault: a.id == def?.id,
                        onUse: () {
                          _repo.setDefaultAccount(a.id);
                          _toast.show('${a.bank} dipakai di pesan WA');
                        },
                        onDelete: () {
                          _repo.deleteAccount(a.id);
                          _toast.show(
                            'Rekening ${a.bank} dihapus',
                            onUndo: () => _repo.addAccount(a),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                    PressScale(
                      onTap: () => setState(() => _adding = true),
                      child: SizedBox(
                        height: 52,
                        child: DashedBorder(
                          radius: AppRadius.box,
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SvgIcon(
                                  Icons24.add,
                                  size: 18,
                                  color: AppColors.ink,
                                  strokeWidth: 2.6,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Tambah rekening atau e-wallet',
                                  style: ui(14.5, weight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    AppTextField(
                      label: 'Catatan di akhir pesan',
                      controller: _note,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Data rekening hanya tersimpan di HP kamu dan dipakai untuk menyusun pesan. Aplikasi tidak memeriksa transfer: kamu tandai sendiri saat uang masuk.',
                      style: ui(12.5, color: AppColors.ink2, height: 1.5),
                    ),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      12,
                      16,
                      bottom > 0 ? bottom + 4 : 28,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      border: Border(top: BorderSide(color: AppColors.line)),
                    ),
                    child: PressScale(
                      onTap: _done,
                      child: Container(
                        height: AppSize.buttonPrimary,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.ink,
                          borderRadius: BorderRadius.circular(AppRadius.button),
                        ),
                        child: Text(
                          'Selesai',
                          style: ui(
                            16,
                            weight: FontWeight.w800,
                            color: const Color(0xFFFFFFFF),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                AppSheet(
                  open: _adding,
                  onClose: () => setState(() => _adding = false),
                  child: _adding ? _AddAccountSheet(onSave: _add) : null,
                ),
                AppToast(controller: _toast),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.account,
    required this.isDefault,
    required this.onUse,
    required this.onDelete,
  });
  final BankAccount account;
  final bool isDefault;
  final VoidCallback onUse;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final a = account;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.tag,
        border: Border.all(
          color: isDefault ? AppColors.ink : AppColors.line,
          width: isDefault ? AppSize.line : 1,
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          BankBadge(a.badge),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.number,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mono(14.5, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'a.n. ${a.holder}',
                  style: ui(12.5, color: AppColors.ink2),
                ),
                if (isDefault) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Dipakai di pesan WA',
                    style: ui(
                      11,
                      weight: FontWeight.w800,
                      color: AppColors.beli,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isDefault)
                PressScale(
                  onTap: onUse,
                  child: Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.chip,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      'Pakai',
                      style: ui(12, weight: FontWeight.w800),
                    ),
                  ),
                ),
              if (!isDefault) const SizedBox(height: 4),
              PressScale(
                onTap: onDelete,
                semanticLabel: 'Hapus rekening ${a.bank}',
                child: const SizedBox(
                  width: 34,
                  height: 34,
                  child: Center(
                    child: SvgIcon(
                      Icons24.trash,
                      size: 16,
                      strokeWidth: 2.2,
                      color: AppColors.ink2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddAccountSheet extends StatefulWidget {
  const _AddAccountSheet({required this.onSave});
  final void Function(String bank, String number, String holder) onSave;

  @override
  State<_AddAccountSheet> createState() => _AddAccountSheetState();
}

class _AddAccountSheetState extends State<_AddAccountSheet> {
  final _bank = TextEditingController();
  final _number = TextEditingController();
  final _holder = TextEditingController();
  bool _tried = false;

  @override
  void dispose() {
    _bank.dispose();
    _number.dispose();
    _holder.dispose();
    super.dispose();
  }

  void _save() {
    if (_bank.text.trim().isEmpty ||
        _number.text.trim().isEmpty ||
        _holder.text.trim().isEmpty) {
      setState(() => _tried = true);
      return;
    }
    widget.onSave(_bank.text.trim(), _number.text.trim(), _holder.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    String? err(TextEditingController c) =>
        _tried && c.text.trim().isEmpty ? 'Wajib diisi' : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Tambah rekening', style: AppText.sheetTitle),
        const SizedBox(height: 12),
        AppTextField(
          label: 'Nama bank atau e-wallet',
          controller: _bank,
          hint: 'Contoh: BCA, Mandiri, GoPay',
          required: true,
          error: err(_bank),
        ),
        const SizedBox(height: 12),
        AppTextField(
          label: 'Nomor rekening atau HP',
          controller: _number,
          hint: 'Contoh: 1234567890',
          required: true,
          keyboardType: TextInputType.number,
          mono: true,
          error: err(_number),
        ),
        const SizedBox(height: 12),
        AppTextField(
          label: 'Atas nama',
          controller: _holder,
          hint: 'Nama pemilik rekening',
          required: true,
          textCapitalization: TextCapitalization.words,
          error: err(_holder),
        ),
        const SizedBox(height: 12),
        PressScale(
          onTap: _save,
          child: Container(
            height: AppSize.buttonPrimary,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Text(
              'Simpan rekening',
              style: ui(
                16,
                weight: FontWeight.w800,
                color: const Color(0xFFFFFFFF),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
