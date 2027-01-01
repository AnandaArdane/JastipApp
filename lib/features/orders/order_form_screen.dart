import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/contacts_source.dart';
import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/dashed_border.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/svg_icon.dart';
import 'contact_picker_screen.dart';
import 'format.dart';
import 'order.dart';
import 'paste_parser.dart';
import 'widgets/price_sheet.dart';

/// Form titipan baru atau ubah titipan (layar 3 opsi A). Mengembalikan
/// [Order] tersimpan lewat Navigator.pop.
class OrderFormScreen extends StatefulWidget {
  const OrderFormScreen({
    super.key,
    required this.repository,
    required this.event,
    required this.contacts,
    this.order,
  });

  final JastipRepository repository;
  final JastipEvent event;
  final ContactsSource contacts;

  /// Diisi saat mengubah titipan yang sudah ada.
  final Order? order;

  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  static const _sizes = ['S', 'M', 'L', 'XL', 'XXL', 'All'];
  static const _feeChips = [15, 20, 30, 40];

  final _toast = ToastController();
  final _brand = TextEditingController();
  final _name = TextEditingController();
  final _variant = TextEditingController();
  final _note = TextEditingController();
  final _price = TextEditingController();
  final _fee = TextEditingController();
  final _paste = TextEditingController();

  PhoneContact? _customer;
  String _size = 'M';
  bool _priceOpen = false;
  bool _pasteOpen = false;
  bool _tried = false;

  Order? get _editing => widget.order;

  @override
  void initState() {
    super.initState();
    final o = _editing;
    if (o != null) {
      _customer = PhoneContact(o.customer, o.wa);
      _brand.text = o.brand;
      _name.text = o.name;
      _variant.text = o.variant;
      _note.text = o.note;
      _size = o.size;
      if (o.price > 0) _price.text = groupThousands(o.price);
      if (o.fee > 0) _fee.text = groupThousands(o.fee);
      _priceOpen = o.price > 0 || o.fee > 0;
    }
  }

  @override
  void dispose() {
    for (final c in [_brand, _name, _variant, _note, _price, _fee, _paste]) {
      c.dispose();
    }
    _toast.dispose();
    super.dispose();
  }

  List<Order> get _allOrders => widget.repository.allOrders;

  /// Brand terakhir dipakai (terbaru dulu), untuk chip.
  List<String> get _recentBrands {
    final out = <String>[];
    for (final o in _allOrders.reversed) {
      final b = o.brand.trim();
      if (b.isNotEmpty && !out.contains(b)) out.add(b);
      if (out.length == 6) break;
    }
    return out;
  }

  Future<void> _pickCustomer() async {
    final seen = <String>{};
    final recent = <PhoneContact>[];
    for (final o in _allOrders.reversed) {
      final key = waNumber(o.wa).isEmpty
          ? o.customer.toLowerCase()
          : waNumber(o.wa);
      if (seen.add(key)) recent.add(PhoneContact(o.customer, o.wa));
    }
    final known = {
      for (final o in _allOrders)
        if (waNumber(o.wa).isNotEmpty) waNumber(o.wa),
    };
    final picked = await Navigator.of(context).push<PhoneContact>(
      MaterialPageRoute(
        builder: (_) => ContactPickerScreen(
          contacts: widget.contacts,
          recent: recent.take(4).toList(),
          known: known,
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _customer = picked);
  }

  void _readPaste() {
    final groups = parsePastedChat(_paste.text, knownBrands: _recentBrands);
    if (groups.isEmpty) {
      _toast.show('Belum ada barang yang terbaca. Pakai format "Label: isi"');
      return;
    }
    final g = groups.first;
    final it = g.items.first;
    setState(() {
      if (it.name.isNotEmpty) _name.text = it.name;
      if (it.brand.isNotEmpty) _brand.text = it.brand;
      if (it.size.isNotEmpty) _size = it.size;
      if (it.variant.isNotEmpty) _variant.text = it.variant;
      if (it.price > 0) _price.text = groupThousands(it.price);
      if (it.fee > 0) _fee.text = groupThousands(it.fee);
      if (it.price > 0 || it.fee > 0) _priceOpen = true;
      _pasteOpen = false;
    });
    final n = groups.fold<int>(0, (s, x) => s + x.items.length);
    _toast.show(
      n == 1
          ? '1 barang terbaca dari chat'
          : '$n barang terbaca, form diisi barang pertama',
    );
  }

  Future<void> _pasteFromClipboard() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    if (d?.text?.isNotEmpty ?? false) setState(() => _paste.text = d!.text!);
  }

  Future<void> _save() async {
    final nameOk = _name.text.trim().isNotEmpty;
    if (!nameOk || _customer == null) {
      setState(() => _tried = true);
      _toast.show(
        !nameOk
            ? 'Nama barang wajib diisi'
            : 'Pilih pelanggan dari kontak dulu',
      );
      return;
    }
    final c = _customer!;
    final base =
        _editing ??
        Order(
          eventId: widget.event.id,
          name: '',
          brand: '',
          size: '',
          customer: '',
        );
    final saved = await widget.repository.saveOrder(
      base.copyWith(
        eventId: widget.event.id,
        name: _name.text.trim(),
        brand: _brand.text.trim(),
        size: _size,
        variant: _variant.text.trim(),
        note: _note.text.trim(),
        price: parseMoney(_price.text),
        fee: parseMoney(_fee.text),
        customer: c.name,
        wa: c.phone,
      ),
    );
    if (mounted) Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final nameErr = _tried && _name.text.trim().isEmpty
        ? 'Isi nama barangnya dulu'
        : null;
    final sizes = [..._sizes, if (!_sizes.contains(_size)) _size];
    final fee = parseMoney(_fee.text);
    return PopScope(
      canPop: !_pasteOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _pasteOpen = false);
      },
      child: Scaffold(
        body: Stack(
          children: [
            Column(
              children: [
                _header(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: [
                      Text('PELANGGAN', style: AppText.section),
                      const SizedBox(height: AppSpace.x5),
                      _customerCard(),
                      const SizedBox(height: 16),
                      Text('BARANG', style: AppText.section),
                      const SizedBox(height: AppSpace.x5),
                      AppTextField(
                        label: 'Brand',
                        controller: _brand,
                        hint: 'Nama brand atau booth',
                        textCapitalization: TextCapitalization.words,
                      ),
                      if (_recentBrands.isNotEmpty) ...[
                        const SizedBox(height: AppSpace.x3),
                        SizedBox(
                          height: 32,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _recentBrands.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: AppSpace.x3),
                            itemBuilder: (_, i) {
                              final b = _recentBrands[i];
                              final on = _brand.text.trim() == b;
                              return PressScale(
                                onTap: () => setState(() => _brand.text = b),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: on ? AppColors.main : AppColors.chip,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Text(
                                    b,
                                    style: ui(
                                      12.5,
                                      weight: FontWeight.w600,
                                      color: on
                                          ? const Color(0xFFFFFFFF)
                                          : AppColors.ink,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpace.x5),
                      AppTextField(
                        label: 'Nama barang',
                        required: true,
                        controller: _name,
                        hint: 'Contoh: Abaya Kaftan Bordir',
                        error: nameErr,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: AppSpace.x5),
                      Text('Ukuran', style: AppText.fieldLabel),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [for (final z in sizes) _sizePill(z)],
                      ),
                      const SizedBox(height: AppSpace.x5),
                      AppTextField(
                        label: 'Variasi',
                        controller: _variant,
                        hint: 'Warna, motif, atau model',
                      ),
                      const SizedBox(height: AppSpace.x5),
                      AppTextField(
                        label: 'Catatan',
                        controller: _note,
                        hint: 'Mis. kalau habis, ganti warna lain',
                        maxLines: 4,
                      ),
                      SizedBox(height: _priceOpen ? 10 : 12),
                      if (!_priceOpen)
                        PressScale(
                          onTap: () => setState(() => _priceOpen = true),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 52),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warnBg,
                              borderRadius: BorderRadius.circular(
                                AppRadius.input,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Harga dan fee',
                                        style: ui(14, weight: FontWeight.w700),
                                      ),
                                      Text(
                                        'Boleh nanti. Wajib diisi saat ditandai Dibeli.',
                                        style: ui(
                                          12,
                                          color: const Color(0xFF6B5200),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  'Isi',
                                  style: ui(13, weight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        )
                      else ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: AppTextField(
                                label: 'Harga barang',
                                controller: _price,
                                hint: 'Rp 0',
                                keyboardType: TextInputType.number,
                                mono: true,
                                onChanged: (v) => _reformat(_price, v),
                              ),
                            ),
                            const SizedBox(width: AppSpace.x5),
                            Expanded(
                              child: AppTextField(
                                label: 'Fee jastip',
                                controller: _fee,
                                hint: 'Rp 0',
                                keyboardType: TextInputType.number,
                                mono: true,
                                onChanged: (v) => _reformat(_fee, v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.x5),
                        Row(
                          children: [
                            for (var i = 0; i < _feeChips.length; i++) ...[
                              if (i > 0) const SizedBox(width: AppSpace.x3),
                              Expanded(
                                child: PressScale(
                                  onTap: () => setState(
                                    () => _fee.text = groupThousands(
                                      _feeChips[i] * 1000,
                                    ),
                                  ),
                                  child: Container(
                                    height: 34,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: fee == _feeChips[i] * 1000
                                          ? AppColors.ink
                                          : AppColors.chip,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Text(
                                      'Fee ${_feeChips[i]}rb',
                                      style: ui(
                                        12.5,
                                        weight: FontWeight.w700,
                                        color: fee == _feeChips[i] * 1000
                                            ? const Color(0xFFFFFFFF)
                                            : AppColors.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    28 +
                        (MediaQuery.paddingOf(context).bottom > 0
                            ? MediaQuery.paddingOf(context).bottom - 12
                            : 0),
                  ),
                  child: PressScale(
                    onTap: _save,
                    child: Container(
                      height: AppSize.buttonPrimary,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.main,
                        borderRadius: BorderRadius.circular(AppRadius.button),
                      ),
                      child: Text(
                        _editing == null
                            ? 'Simpan titipan'
                            : 'Simpan perubahan',
                        style: ui(
                          16,
                          weight: FontWeight.w800,
                          color: const Color(0xFFFFFFFF),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            AppSheet(
              open: _pasteOpen,
              onClose: () => setState(() => _pasteOpen = false),
              child: _pasteSheet(),
            ),
            AppToast(controller: _toast, bottom: 96),
          ],
        ),
      ),
    );
  }

  /// Tulis ulang isi kolom uang dengan pemisah ribuan.
  void _reformat(TextEditingController c, String v) {
    final f = const ThousandsFormatter().formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(text: v),
    );
    if (f.text != v) c.value = f;
    setState(() {});
  }

  Widget _header() {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _editing == null ? 'Titipan baru' : 'Ubah titipan',
                    style: ui(
                      22,
                      weight: FontWeight.w800,
                      letterSpacingEm: -.02,
                    ),
                  ),
                  Text(
                    widget.event.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ui(12.5, color: AppColors.ink2),
                  ),
                ],
              ),
            ),
            PressScale(
              onTap: () => setState(() => _pasteOpen = true),
              child: DashedBorder(
                child: Container(
                  height: AppSize.tapMin,
                  padding: const EdgeInsets.symmetric(horizontal: 13.33),
                  child: Row(
                    children: [
                      const SvgIcon(
                        Icons24.paste,
                        size: 16,
                        color: AppColors.ink,
                      ),
                      const SizedBox(width: AppSpace.x3),
                      Text('Tempel WA', style: ui(13, weight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.x4),
            PressScale(
              onTap: () => Navigator.of(context).maybePop(),
              semanticLabel: 'Tutup',
              child: Container(
                width: AppSize.tapMin,
                height: AppSize.tapMin,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.chip,
                  borderRadius: BorderRadius.circular(AppRadius.input),
                ),
                child: const SvgIcon(
                  Icons24.close,
                  size: 18,
                  color: AppColors.ink,
                  weight: IconWeight.strong,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _customerCard() {
    final c = _customer;
    final err = _tried && c == null;
    if (c == null) {
      return PressScale(
        onTap: _pickCustomer,
        child: DashedBorder(
          radius: AppRadius.input,
          color: err ? AppColors.danger : AppColors.ink,
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih dari kontak HP',
                        style: ui(15, weight: FontWeight.w700),
                      ),
                      Text(
                        err
                            ? 'Pelanggan wajib dipilih dulu'
                            : 'Nama dan nomor WA terisi otomatis',
                        style: ui(
                          12.5,
                          color: err ? AppColors.danger : AppColors.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SvgIcon(
                  Icons24.chevronRight,
                  size: 16,
                  color: AppColors.ink,
                  weight: IconWeight.strong,
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.tag,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.box),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.ink,
            ),
            child: Text(
              initials(c.name),
              style: ui(
                13,
                weight: FontWeight.w800,
                color: const Color(0xFFFFFFFF),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.x6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ui(15, weight: FontWeight.w700),
                ),
                if (c.phone.isNotEmpty)
                  Text(
                    formatPhone(c.phone),
                    style: mono(12.5, color: AppColors.ink2),
                  ),
              ],
            ),
          ),
          PressScale(
            onTap: _pickCustomer,
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.chip,
                borderRadius: BorderRadius.circular(AppRadius.chip),
              ),
              child: Text('Ganti', style: ui(12.5, weight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sizePill(String z) {
    final on = _size == z;
    return PressScale(
      onTap: () => setState(() => _size = z),
      semanticLabel: 'Ukuran $z',
      child: Container(
        height: 40,
        constraints: const BoxConstraints(minWidth: 44),
        padding: const EdgeInsets.symmetric(horizontal: 9.67),
        decoration: BoxDecoration(
          color: on ? AppColors.main : AppColors.tag,
          border: Border.all(
            color: on ? AppColors.main : AppColors.line,
            width: AppSize.line,
          ),
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        // widthFactor: pil selebar isinya (Container beralignment akan melebar).
        child: Center(
          widthFactor: 1,
          child: Text(
            z,
            style: mono(
              13,
              weight: FontWeight.w600,
              color: on ? const Color(0xFFFFFFFF) : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }

  Widget _pasteSheet() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Tempel chat WA', style: AppText.sheetTitle),
        const SizedBox(height: AppSpace.x6),
        Text(
          'Salin balasan pelanggan dari WhatsApp, tempel di sini. Isian form terisi otomatis.',
          style: ui(13.5, color: AppColors.label),
        ),
        const SizedBox(height: AppSpace.x6),
        Stack(
          children: [
            Container(
              height: 156,
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.tag,
                border: Border.all(color: AppColors.line, width: AppSize.line),
                borderRadius: BorderRadius.circular(AppRadius.input),
              ),
              child: Semantics(
                label: 'Chat WA',
                child: TextField(
                  controller: _paste,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  style: mono(13, height: 1.5),
                  cursorColor: AppColors.ink,
                  decoration: InputDecoration(
                    isCollapsed: true,
                    contentPadding: EdgeInsets.zero,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: 'Nama barang: Abaya Kaftan Bordir\nBrand: Huwaida Atelier\nUkuran: L\nVariasi: Hitam, list emas',
                    hintStyle: mono(13, height: 1.5, color: AppColors.hint),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: PressScale(
                onTap: _pasteFromClipboard,
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.chip,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    'Tempel',
                    style: ui(12.5, weight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.x6),
        PressScale(
          onTap: _readPaste,
          child: Container(
            height: AppSize.buttonPrimary,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.main,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Text(
              'Baca chat',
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
