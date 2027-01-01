import 'package:material_ui/material_ui.dart';

import '../../data/contacts_source.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/svg_icon.dart';
import 'format.dart';

/// Pilih pelanggan dari kontak HP (layar 4 opsi A). Mengembalikan
/// [PhoneContact] lewat Navigator.pop.
class ContactPickerScreen extends StatefulWidget {
  const ContactPickerScreen({
    super.key,
    required this.contacts,
    this.recent = const [],
    this.known = const {},
  });

  final ContactsSource contacts;

  /// Pelanggan terakhir (dari titipan sebelumnya), terbaru dulu.
  final List<PhoneContact> recent;

  /// Nomor (bentuk wa.me) pelanggan yang pernah titip, untuk penanda.
  final Set<String> known;

  @override
  State<ContactPickerScreen> createState() => _ContactPickerScreenState();
}

class _ContactPickerScreenState extends State<ContactPickerScreen> {
  final _query = TextEditingController();
  ContactsAccess? _access;
  List<PhoneContact> _all = const [];
  bool _loading = true;
  bool _manual = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final access = await widget.contacts.requestAccess();
    final all = access == ContactsAccess.granted
        ? await widget.contacts.loadAll()
        : const <PhoneContact>[];
    if (!mounted) return;
    setState(() {
      _access = access;
      _all = all;
      _loading = false;
    });
  }

  bool _isKnown(PhoneContact c) => widget.known.contains(waNumber(c.phone));

  List<PhoneContact> get _filtered {
    final q = _query.text.toLowerCase().trim();
    if (q.isEmpty) {
      return _all;
    }
    final digits = q.replaceAll(RegExp(r'\D'), '');
    return [
      for (final c in _all)
        if (c.name.toLowerCase().contains(q) ||
            (digits.isNotEmpty &&
                c.phone.replaceAll(RegExp(r'\D'), '').contains(digits)))
          c,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final noAccess = _access != null && _access != ContactsAccess.granted;
    return Scaffold(
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColors.main,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 10, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        PressScale(
                          onTap: () => Navigator.of(context).maybePop(),
                          semanticLabel: 'Kembali ke form',
                          child: const SizedBox(
                            width: AppSize.tapMin,
                            height: AppSize.tapMin,
                            child: Center(
                              child: SvgIcon(
                                Icons24.back,
                                size: 22,
                                color: Color(0xFFFFFFFF),
                                weight: IconWeight.strong,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.x2),
                        Text(
                          'Pilih pelanggan',
                          style: AppText.sheetTitle.copyWith(
                            color: const Color(0xFFFFFFFF),
                          ),
                        ),
                      ],
                    ),
                    if (!noAccess) ...[
                      const SizedBox(height: AppSpace.x6),
                      Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: _SearchBox(
                          controller: _query,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const SizedBox.shrink()
                : noAccess
                ? _NoAccess(
                    permanent: _access == ContactsAccess.permanentlyDenied,
                    manual: _manual,
                    onRetry: _load,
                    onManual: () => setState(() => _manual = true),
                    onPick: (c) => Navigator.of(context).pop(c),
                  )
                : _buildList(),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    final q = _query.text.trim();
    final list = _filtered;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (q.isEmpty && widget.recent.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
            child: Text('PELANGGAN TERAKHIR', style: AppText.section),
          ),
          Row(
            children: [
              for (var i = 0; i < widget.recent.length && i < 4; i++) ...[
                if (i > 0) const SizedBox(width: AppSpace.x4),
                Expanded(
                  child: _RecentTile(
                    widget.recent[i],
                    onTap: () => Navigator.of(context).pop(widget.recent[i]),
                  ),
                ),
              ],
              for (var i = widget.recent.length; i < 4; i++) ...[
                const SizedBox(width: AppSpace.x4),
                const Spacer(),
              ],
            ],
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
          child: Text('SEMUA KONTAK HP', style: AppText.section),
        ),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.tag,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          padding: const EdgeInsets.all(1),
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: list.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _all.isEmpty
                        ? 'Belum ada kontak dengan nomor di HP ini.'
                        : 'Tidak ada kontak dengan nama itu.',
                    style: ui(14, color: AppColors.ink2),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < list.length; i++)
                      _ContactRow(
                        list[i],
                        known: _isKnown(list[i]),
                        onTap: () => Navigator.of(context).pop(list[i]),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

String initials(String name) {
  final w = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((e) => e.isNotEmpty)
      .take(2);
  return w.map((e) => e[0]).join().toUpperCase();
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSize.input + 2 * AppSize.line,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.tag,
        borderRadius: BorderRadius.circular(AppRadius.box),
      ),
      child: Row(
        children: [
          const SvgIcon(Icons24.search, size: 18, color: AppColors.ink2),
          const SizedBox(width: AppSpace.x5),
          Expanded(
            child: Semantics(
              label: 'Cari kontak',
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                style: ui(15),
                cursorColor: AppColors.ink,
                decoration: InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.only(left: 2),
                  hintText: 'Cari nama atau nomor',
                  hintStyle: ui(15, color: AppColors.hint),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar(this.name, {required this.dark, this.size = 38});

  final String name;
  final bool dark;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: dark ? AppColors.main : AppColors.avatar,
    ),
    child: Text(
      initials(name),
      style: ui(
        size >= 40 ? 13 : 12.5,
        weight: FontWeight.w800,
        color: dark ? const Color(0xFFFFFFFF) : AppColors.ink,
      ),
    ),
  );
}

class _RecentTile extends StatelessWidget {
  const _RecentTile(this.c, {required this.onTap});

  final PhoneContact c;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      semanticLabel: 'Pilih ${c.name}',
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: AppColors.tag,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppRadius.box),
        ),
        child: Column(
          children: [
            _Avatar(c.name, dark: true, size: 40),
            const SizedBox(height: 6),
            Text(
              c.name.split(' ').first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ui(12, weight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow(this.c, {required this.known, required this.onTap});

  final PhoneContact c;
  final bool known;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      semanticLabel: 'Pilih ${c.name}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 61),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.tag,
          border: const Border(top: BorderSide(color: AppColors.rowLine)),
        ),
        child: Row(
          children: [
            _Avatar(c.name, dark: known),
            const SizedBox(width: AppSpace.x6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          c.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ui(15, weight: FontWeight.w700),
                        ),
                      ),
                      if (known) ...[
                        const SizedBox(width: AppSpace.x3),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.knownBg,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            'PERNAH TITIP',
                            style: ui(
                              10,
                              weight: FontWeight.w800,
                              color: AppColors.knownInk,
                              letterSpacingEm: .05,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatPhone(c.phone),
                    style: mono(12.5, color: AppColors.ink2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tampilan kalau izin kontak ditolak: minta lagi, atau ketik manual.
class _NoAccess extends StatefulWidget {
  const _NoAccess({
    required this.permanent,
    required this.manual,
    required this.onRetry,
    required this.onManual,
    required this.onPick,
  });

  final bool permanent;
  final bool manual;
  final VoidCallback onRetry;
  final VoidCallback onManual;
  final ValueChanged<PhoneContact> onPick;

  @override
  State<_NoAccess> createState() => _NoAccessState();
}

class _NoAccessState extends State<_NoAccess> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String? _nameErr, _phoneErr;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _use() {
    final n = _name.text.trim(), p = _phone.text.trim();
    setState(() {
      _nameErr = n.isEmpty ? 'Isi namanya dulu' : null;
      _phoneErr = waNumber(p).length < 8 ? 'Isi nomor WA-nya dulu' : null;
    });
    if (_nameErr == null && _phoneErr == null) {
      widget.onPick(PhoneContact(n, p));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.warnBg,
            borderRadius: BorderRadius.circular(AppRadius.box),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Izin kontak belum diberikan',
                style: ui(
                  15,
                  weight: FontWeight.w800,
                  color: AppColors.kosongInk,
                ),
              ),
              const SizedBox(height: AppSpace.x2),
              Text(
                widget.permanent
                    ? 'Aktifkan izin Kontak untuk aplikasi ini di pengaturan HP, lalu kembali ke sini.'
                    : 'Aplikasi memakai kontak HP untuk mengisi nama dan nomor pelanggan otomatis.',
                style: ui(13.5, color: AppColors.kosongInk, height: 1.45),
              ),
              const SizedBox(height: AppSpace.x6),
              Row(
                children: [
                  PressScale(
                    onTap: widget.onRetry,
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.main,
                        borderRadius: BorderRadius.circular(AppRadius.input),
                      ),
                      child: Text(
                        widget.permanent ? 'Cek lagi' : 'Izinkan kontak',
                        style: ui(
                          14,
                          weight: FontWeight.w800,
                          color: const Color(0xFFFFFFFF),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.x4),
                  PressScale(
                    onTap: widget.onManual,
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      child: Text(
                        'Ketik manual',
                        style: ui(
                          14,
                          weight: FontWeight.w800,
                          color: AppColors.kosongInk,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (widget.manual) ...[
          const SizedBox(height: 16),
          AppTextField(
            label: 'Nama pelanggan',
            controller: _name,
            error: _nameErr,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 10),
          AppTextField(
            label: 'Nomor WA',
            controller: _phone,
            error: _phoneErr,
            keyboardType: TextInputType.phone,
            mono: true,
          ),
          const SizedBox(height: 14),
          PressScale(
            onTap: _use,
            child: Container(
              height: AppSize.buttonPrimary,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.main,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: Text(
                'Pakai pelanggan ini',
                style: ui(
                  16,
                  weight: FontWeight.w800,
                  color: const Color(0xFFFFFFFF),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
