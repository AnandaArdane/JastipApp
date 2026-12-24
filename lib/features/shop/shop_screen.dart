import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/contacts_source.dart';
import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/dashed_border.dart';
import '../../widgets/main_tab_bar.dart';
import '../../widgets/press_scale.dart';
import '../orders/order.dart';
import '../orders/widgets/price_sheet.dart';
import 'shop_nav.dart';
import 'widgets/shop_widgets.dart';

/// Mode belanja (layar 5 opsi A): barang yang dicari di bazaar, dikelompokkan
/// per brand, dengan tombol Ada / Kosong / Sudah dibeli.
class ShopScreen extends StatefulWidget {
  const ShopScreen({
    super.key,
    required this.repository,
    required this.event,
    this.contacts = const DeviceContactsSource(),
    this.launcher = launchUrl,
  });

  final JastipRepository repository;
  final JastipEvent event;
  final ContactsSource contacts;
  final Future<bool> Function(Uri uri, {LaunchMode mode}) launcher;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final _toast = ToastController();
  String? _priceFor;
  bool _showHidden = false;
  bool _showUnpaid = false;

  JastipRepository get _repo => widget.repository;

  @override
  void dispose() {
    _toast.dispose();
    super.dispose();
  }

  Future<void> _set(Order o, OrderStatus s) async {
    final prev = o;
    await _repo.saveOrder(o.withStatus(s));
    _toast.show('${o.name}: ${s.label}', onUndo: () => _repo.saveOrder(prev));
  }

  Future<void> _markPaid(Order o) async {
    final prev = o;
    await _repo.saveOrder(o.copyWith(paid: true));
    _toast.show(
      '${o.name}: sudah transfer, siap dibelanjakan',
      onUndo: () => _repo.saveOrder(prev),
    );
  }

  void _bought(Order o) {
    // Dibeli hanya setelah transfer dan dengan harga + fee terisi.
    if (!o.paid) {
      _toast.show('Belum transfer. Tandai Sudah transfer dulu.');
    } else if (o.needsPrice) {
      setState(() => _priceFor = o.id);
    } else {
      _set(o, OrderStatus.dibeli);
    }
  }

  Future<void> _savePrice(Order o, int price, int fee) async {
    final prev = o;
    await _repo.saveOrder(o.copyWith(price: price, fee: fee));
    setState(() => _priceFor = null);
    _toast.show(
      '${o.name}: harga dan fee tersimpan',
      onUndo: () => _repo.saveOrder(prev),
    );
  }

  Future<void> _toggleHidden(Order o) async {
    await _repo.saveOrder(o.copyWith(hidden: !o.hidden));
    _toast.show(
      o.hidden
          ? '${o.name} ditampilkan lagi'
          : '${o.name} disembunyikan dari Mode belanja',
    );
  }

  Future<void> _redo(Order o) => _repo.saveOrder(
    o.withStatus(
      o.status == OrderStatus.dibeli ? OrderStatus.tersedia : OrderStatus.baru,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final orders = [
          for (final o in _repo.ordersOf(widget.event.id))
            if (o.status != OrderStatus.batal) o,
        ];
        bool done(Order o) =>
            o.status == OrderStatus.dibeli || o.status == OrderStatus.kosong;
        final all = <String, List<Order>>{};
        for (final o in orders) {
          all
              .putIfAbsent(
                o.brand.trim().isEmpty ? 'Tanpa brand' : o.brand,
                () => [],
              )
              .add(o);
        }
        final brands = all.keys.toList()
          ..sort((a, b) {
            final da = all[a]!.every(done), db = all[b]!.every(done);
            if (da != db) return da ? 1 : -1;
            return a.toLowerCase().compareTo(b.toLowerCase());
          });
        // Barang yang belum transfer disembunyikan: belum boleh dibelanjakan.
        bool locked(Order o) => !done(o) && !o.paid;
        final unpaidCount = orders.where(locked).length;
        final hiddenCount = orders.where((o) => o.hidden).length;
        final doneCount = orders.where(done).length;
        final priceOrder = _priceFor == null
            ? null
            : _repo.orderById(_priceFor!);
        final bottomInset = MediaQuery.paddingOf(context).bottom;

        final slivers = <Widget>[];
        for (final b in brands) {
          final items = [
            for (final o in all[b]!)
              if ((_showHidden || !o.hidden) && (_showUnpaid || !locked(o))) o,
          ];
          if (items.isEmpty) continue;
          final todo = all[b]!.where((o) => !done(o)).length;
          final pct = ((all[b]!.length - todo) / all[b]!.length * 100).round();
          slivers.add(
            SliverMainAxisGroup(
              slivers: [
                SliverPersistentHeader(
                  pinned: true,
                  delegate: BrandHeaderDelegate(
                    brand: b,
                    todo: todo,
                    percent: pct,
                  ),
                ),
                SliverList.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpace.x3),
                  itemBuilder: (_, i) {
                    final o = items[i];
                    return ShopCard(
                      key: ValueKey(o.id),
                      order: o,
                      onAda: () => _set(o, OrderStatus.tersedia),
                      onKosong: () => _set(o, OrderStatus.kosong),
                      onFillPrice: () => setState(() => _priceFor = o.id),
                      onMarkPaid: () => _markPaid(o),
                      onBought: () => _bought(o),
                      onSendInfo: () => openSendInfoFor(
                        context,
                        repository: _repo,
                        order: o,
                        event: widget.event,
                        contacts: widget.contacts,
                        launcher: widget.launcher,
                      ),
                      onToggleHidden: () => _toggleHidden(o),
                      onRedo: () => _redo(o),
                    );
                  },
                ),
              ],
            ),
          );
        }
        if (unpaidCount > 0) {
          slivers.insert(
            0,
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: PressScale(
                  onTap: () => setState(() => _showUnpaid = !_showUnpaid),
                  child: DashedBorder(
                    child: SizedBox(
                      height: 46,
                      child: Center(
                        child: Text(
                          _showUnpaid
                              ? 'Sembunyikan yang belum transfer'
                              : 'Tampilkan belum transfer ($unpaidCount)',
                          style: ui(
                            13.5,
                            weight: FontWeight.w800,
                            color: AppColors.label,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        if (hiddenCount > 0) {
          slivers.add(
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: PressScale(
                  onTap: () => setState(() => _showHidden = !_showHidden),
                  child: DashedBorder(
                    child: SizedBox(
                      height: 46,
                      child: Center(
                        child: Text(
                          _showHidden
                              ? 'Sembunyikan lagi yang sudah beres'
                              : 'Tampilkan $hiddenCount barang yang sudah beres',
                          style: ui(
                            13.5,
                            weight: FontWeight.w800,
                            color: AppColors.label,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return PopScope(
          canPop: priceOrder == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) setState(() => _priceFor = null);
          },
          child: Scaffold(
            body: Stack(
              children: [
                Column(
                  children: [
                    ShopHeader(
                      event: widget.event,
                      total: orders.length,
                      done: doneCount,
                      onBack: () => Navigator.of(context).maybePop(),
                      waiting: orders.where((o) => o.awaitingPayment).length,
                      onPayment: () => openPayment(
                        context,
                        repository: _repo,
                        event: widget.event,
                        contacts: widget.contacts,
                        launcher: widget.launcher,
                      ),
                    ),
                    Expanded(
                      child: orders.isEmpty
                          ? const _Empty(
                              'Belum ada titipan untuk dicari. Catat titipan dulu di tab Titipan.',
                            )
                          : CustomScrollView(
                              slivers: [
                                SliverPadding(
                                  padding: EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    AppSpace.listBottom + bottomInset,
                                  ),
                                  sliver: SliverMainAxisGroup(slivers: slivers),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: MainTabBar(
                    current: MainTab.shop,
                    onTab: (t) => switchTab(
                      context,
                      from: MainTab.shop,
                      to: t,
                      repository: _repo,
                      event: widget.event,
                      contacts: widget.contacts,
                      launcher: widget.launcher,
                    ),
                    onAdd: () => openNewOrder(
                      context,
                      repository: _repo,
                      event: widget.event,
                      contacts: widget.contacts,
                      onSaved: (o) => _toast.show('Titipan ${o.name} disimpan'),
                    ),
                  ),
                ),
                AppSheet(
                  open: priceOrder != null,
                  onClose: () => setState(() => _priceFor = null),
                  child: priceOrder == null
                      ? null
                      : PriceSheet(
                          key: ValueKey('price-${priceOrder.id}'),
                          order: priceOrder,
                          confirmLabel: 'Simpan harga',
                          blurb: 'Harga dan fee wajib terisi sebelum barang dibeli.',
                          onConfirm: (p, f) => _savePrice(priceOrder, p, f),
                          onCancel: () => setState(() => _priceFor = null),
                        ),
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

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(36, 40, 36, 0),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: ui(14, color: AppColors.ink2),
      ),
    ),
  );
}
