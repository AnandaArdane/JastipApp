import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/contacts_source.dart';
import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/main_tab_bar.dart';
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
  int? _priceFor;

  JastipRepository get _repo => widget.repository;

  @override
  void dispose() {
    _toast.dispose();
    super.dispose();
  }

  Future<void> _set(Order o, OrderStatus s, {bool undoable = true}) async {
    final prev = o;
    await _repo.saveOrder(o.withStatus(s));
    _toast.show(
      '${o.name}: ${s.label}',
      onUndo: undoable ? () => _repo.saveOrder(prev) : null,
    );
  }

  void _bought(Order o) {
    if (o.needsPrice) {
      setState(() => _priceFor = o.id);
    } else {
      _set(o, OrderStatus.dibeli);
    }
  }

  Future<void> _confirmPrice(Order o, int price, int fee) async {
    final prev = o;
    await _repo.saveOrder(
      o.copyWith(price: price, fee: fee).withStatus(OrderStatus.dibeli),
    );
    setState(() => _priceFor = null);
    _toast.show(
      '${o.name}: ${OrderStatus.dibeli.label}',
      onUndo: () => _repo.saveOrder(prev),
    );
  }

  void _redo(Order o) => _repo.saveOrder(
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
        final groups = <String, List<Order>>{};
        for (final o in orders) {
          groups
              .putIfAbsent(
                o.brand.trim().isEmpty ? 'Tanpa brand' : o.brand,
                () => [],
              )
              .add(o);
        }
        bool done(Order o) =>
            o.status == OrderStatus.dibeli || o.status == OrderStatus.kosong;
        final brands = groups.keys.toList()
          ..sort((a, b) {
            final da = groups[a]!.every(done), db = groups[b]!.every(done);
            if (da != db) return da ? 1 : -1;
            return a.toLowerCase().compareTo(b.toLowerCase());
          });
        final doneCount = orders.where(done).length;
        final priceOrder = _priceFor == null
            ? null
            : _repo.orderById(_priceFor!);
        final bottomInset = MediaQuery.paddingOf(context).bottom;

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
                          : ListView(
                              padding: EdgeInsets.fromLTRB(
                                16,
                                8,
                                16,
                                AppSpace.listBottom + bottomInset,
                              ),
                              children: [
                                for (final b in brands)
                                  BrandGroup(
                                    brand: b,
                                    orders: groups[b]!,
                                    onAda: (o) => _set(o, OrderStatus.tersedia),
                                    onKosong: (o) =>
                                        _set(o, OrderStatus.kosong),
                                    onBought: _bought,
                                    onRedo: _redo,
                                    onSendInfo: (o) => openSendInfo(
                                      context,
                                      repository: _repo,
                                      orderId: o.id,
                                      event: widget.event,
                                      contacts: widget.contacts,
                                      launcher: widget.launcher,
                                    ),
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
                          onConfirm: (p, f) => _confirmPrice(priceOrder, p, f),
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
