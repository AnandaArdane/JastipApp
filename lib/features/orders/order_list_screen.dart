import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/contacts_source.dart';
import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/main_tab_bar.dart';
import '../payment/send_group_screen.dart';
import '../shop/shop_nav.dart';
import 'customer_groups.dart';
import 'format.dart';
import 'order.dart';
import 'order_form_screen.dart';
import 'widgets/customer_card.dart';
import 'widgets/order_card.dart';
import 'widgets/order_detail_sheet.dart';
import 'widgets/order_header.dart';
import 'widgets/price_sheet.dart';

/// Titipan di satu bazaar (layar 2 opsi A): header + chip filter, kartu
/// titipan per barang atau per pelanggan (papan F1), lembar detail (ubah status), lembar "Isi harga dulu", dan toast
/// dengan Urungkan.
class OrderListScreen extends StatefulWidget {
  const OrderListScreen({
    super.key,
    required this.repository,
    required this.event,
    this.contacts = const DeviceContactsSource(),
    this.launcher = launchUrl,
  });

  final JastipRepository repository;
  final JastipEvent event;

  /// Sumber kontak HP untuk memilih pelanggan.
  final ContactsSource contacts;

  /// Pembuka tautan (WhatsApp). Bisa diganti di test.
  final Future<bool> Function(Uri uri, {LaunchMode mode}) launcher;

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

enum _Sheet { detail, price }

class _OrderListScreenState extends State<OrderListScreen> {
  final _toast = ToastController();
  OrderView _view = OrderView.customer;

  /// Pelanggan (customerId) yang kartunya ditutup.
  final _collapsed = <String>{};
  OrderStatus? _filter;
  String? _selectedId;
  _Sheet _sheet = _Sheet.detail;
  bool _priceHint = false;

  /// Lembar harga dibuka karena memilih Dibeli, jadi sekalian ditandai Dibeli.
  bool _priceBuys = false;

  JastipRepository get _repo => widget.repository;

  @override
  void dispose() {
    _toast.dispose();
    super.dispose();
  }

  void _open(Order o) => setState(() {
    _selectedId = o.id;
    _sheet = _Sheet.detail;
    _priceHint = false;
  });

  void _close() => setState(() {
    _selectedId = null;
    _priceHint = false;
  });

  /// Ubah status. Dibeli butuh harga dan fee; kalau kosong, buka lembar isi harga.
  Future<void> _changeStatus(Order o, OrderStatus s) async {
    if (o.status == s) return;
    if (s == OrderStatus.dibeli && !o.paid) {
      _toast.show('Belum transfer. Tandai Sudah transfer dulu.');
      return;
    }
    if (s == OrderStatus.dibeli && o.needsPrice) {
      setState(() {
        _selectedId = o.id;
        _sheet = _Sheet.price;
        _priceBuys = true;
      });
      return;
    }
    final prev = o;
    await _repo.saveOrder(o.withStatus(s));
    _toast.show('${o.name}: ${s.label}', onUndo: () => _repo.saveOrder(prev));
  }

  void _openPrice(Order o) => setState(() {
    _selectedId = o.id;
    _sheet = _Sheet.price;
    _priceBuys = false;
  });

  Future<void> _confirmPrice(Order o, int price, int fee) async {
    final prev = o;
    final buys = _priceBuys && o.paid;
    final filled = o.copyWith(price: price, fee: fee);
    await _repo.saveOrder(
      buys ? filled.withStatus(OrderStatus.dibeli) : filled,
    );
    if (!mounted) return;
    setState(() {
      _selectedId = null;
      _sheet = _Sheet.detail;
      _priceHint = false;
    });
    _toast.show(
      buys
          ? '${o.name}: ${OrderStatus.dibeli.label}'
          : '${o.name}: harga dan fee tersimpan',
      onUndo: () => _repo.saveOrder(prev),
    );
  }

  Future<void> _chatWa(String customer, String wa) async {
    final number = waNumber(wa);
    if (number.isEmpty) {
      _toast.show('Nomor WA $customer belum ada');
      return;
    }
    final ok = await widget.launcher(
      Uri.parse('https://wa.me/$number'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) _toast.show('WhatsApp tidak bisa dibuka');
  }

  Future<void> _openForm([Order? o]) async {
    if (o != null) _close();
    final saved = await Navigator.of(context).push<Order>(
      MaterialPageRoute(
        builder: (_) => OrderFormScreen(
          repository: _repo,
          event: widget.event,
          contacts: widget.contacts,
          order: o,
        ),
      ),
    );
    if (saved != null && mounted) {
      _toast.show(
        o == null ? 'Titipan ${saved.name} disimpan' : 'Perubahan disimpan',
      );
    }
  }

  Future<void> _delete(Order o) async {
    await _repo.deleteOrder(o.id);
    _close();
    _toast.show('Titipan dihapus', onUndo: () => _repo.saveOrder(o));
  }

  Widget _itemList(List<Order> rows, EdgeInsets padding) => ListView.separated(
    key: const ValueKey(OrderView.item),
    padding: padding,
    itemCount: rows.length,
    separatorBuilder: (_, _) => const SizedBox(height: AppSpace.x4),
    itemBuilder: (_, i) => OrderCard(
      key: ValueKey(rows[i].id),
      order: rows[i],
      onTap: () => _open(rows[i]),
    ),
  );

  Future<void> _bill(CustomerGroup g) async {
    final sent = await showBillSheet(
      context,
      repository: _repo,
      orderId: g.billable.first.id,
      launcher: widget.launcher,
    );
    if (sent && mounted) {
      _toast.show('Pesan tagihan terkirim. Menunggu transfer.');
    }
  }

  Future<void> _paid(CustomerGroup g) async {
    final ids = [for (final o in g.billable) o.id];
    await _repo.setPaid(ids, true);
    _toast.show(
      '${g.name}: ${ids.length} barang sudah transfer',
      onUndo: () => _repo.setPaid(ids, false),
    );
  }

  Future<void> _refund(CustomerGroup g) async {
    final prev = g.refunds;
    final sent = await showRefundSheet(
      context,
      repository: _repo,
      orders: prev,
      launcher: widget.launcher,
    );
    if (!sent || !mounted) return;
    _toast.show(
      'Refund ${g.name} dicatat. Beres.',
      onUndo: () async {
        for (final o in prev) {
          await _repo.saveOrder(o);
        }
      },
    );
  }

  Widget _groupList(
    List<Order> orders,
    EdgeInsets padding, {
    required bool brand,
  }) {
    final groups = brand
        ? groupByBrand(orders, _filter)
        : groupByCustomer(orders, _filter);
    return ListView.separated(
      key: ValueKey(brand ? OrderView.brand : OrderView.customer),
      padding: padding,
      itemCount: groups.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.x4),
      itemBuilder: (_, i) {
        final g = groups[i];
        return CustomerCard(
          key: ValueKey(g.id),
          group: g,
          open: !_collapsed.contains(g.id),
          onToggle: () => setState(() {
            if (!_collapsed.remove(g.id)) _collapsed.add(g.id);
          }),
          onOrder: _open,
          onFillPrice: _openPrice,
          onChatWa: () => _chatWa(g.name, g.wa),
          onBill: brand ? null : () => _bill(g),
          onPaid: brand ? null : () => _paid(g),
          onRefund: brand ? null : () => _refund(g),
          onShop: brand
              ? null
              : () => switchTab(
                  context,
                  from: MainTab.orders,
                  to: MainTab.shop,
                  repository: _repo,
                  event: widget.event,
                  contacts: widget.contacts,
                  launcher: widget.launcher,
                ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final orders = _repo.ordersOf(widget.event.id);
        final rows = [
          for (final o in orders)
            if (_filter == null || o.status == _filter) o,
        ];
        final selected = _selectedId == null
            ? null
            : _repo.orderById(_selectedId!);
        final open = selected != null;
        final listPadding = EdgeInsets.fromLTRB(
          16,
          12,
          16,
          AppSpace.listBottom + MediaQuery.paddingOf(context).bottom,
        );

        return PopScope(
          canPop: !open,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _close();
          },
          child: Scaffold(
            body: Stack(
              children: [
                Column(
                  children: [
                    OrderHeader(
                      event: widget.event,
                      orders: orders,
                      filter: _filter,
                      onBack: () => Navigator.of(context).maybePop(),
                      onFilter: (s) => setState(() => _filter = s),
                      view: _view,
                      onPayment: () => openPayment(
                        context,
                        repository: _repo,
                        event: widget.event,
                        contacts: widget.contacts,
                        launcher: widget.launcher,
                      ),
                      onView: (v) => setState(() => _view = v),
                    ),
                    Expanded(
                      child: rows.isEmpty
                          ? _Empty(
                              orders.isEmpty
                                  ? 'Belum ada titipan. Ketuk tombol + untuk mencatat.'
                                  : 'Tidak ada titipan dengan status ini.',
                            )
                          : _view == OrderView.item
                          ? _itemList(rows, listPadding)
                          : _groupList(
                              orders,
                              listPadding,
                              brand: _view == OrderView.brand,
                            ),
                    ),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: MainTabBar(
                    current: MainTab.orders,
                    onTab: (t) => switchTab(
                      context,
                      from: MainTab.orders,
                      to: t,
                      repository: _repo,
                      event: widget.event,
                      contacts: widget.contacts,
                      launcher: widget.launcher,
                    ),
                    onAdd: _openForm,
                  ),
                ),
                AppSheet(
                  open: open,
                  onClose: _close,
                  child: selected == null
                      ? null
                      : _sheet == _Sheet.price
                      ? PriceSheet(
                          key: ValueKey('price-${selected.id}'),
                          order: selected,
                          confirmLabel: _priceBuys
                              ? 'Tandai Dibeli'
                              : 'Simpan harga',
                          onConfirm: (p, f) => _confirmPrice(selected, p, f),
                          onCancel: () => _priceBuys
                              ? setState(() {
                                  _sheet = _Sheet.detail;
                                  _priceHint = true;
                                })
                              : _close(),
                        )
                      : OrderDetailSheet(
                          order: selected,
                          showPriceHint: _priceHint,
                          onStatus: (s) => _changeStatus(selected, s),
                          onPaid: (v) {
                            if (!v && selected.status == OrderStatus.dibeli) {
                              _toast.show(
                                'Sudah dibeli. Ubah status dulu sebelum membatalkan transfer.',
                              );
                              return;
                            }
                            _repo.saveOrder(selected.copyWith(paid: v));
                          },
                          onChatWa: () =>
                              _chatWa(selected.customer, selected.wa),
                          // Banner ini hanya muncul setelah memilih Dibeli.
                          onFillPrice: () =>
                              _changeStatus(selected, OrderStatus.dibeli),
                          onDelete: () => _delete(selected),
                          onSendInfo: () {
                            _close();
                            openSendInfo(
                              context,
                              repository: _repo,
                              orderId: selected.id,
                              event: widget.event,
                              contacts: widget.contacts,
                              launcher: widget.launcher,
                            );
                          },
                          onEdit: () => _openForm(selected),
                          onClose: _close,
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
