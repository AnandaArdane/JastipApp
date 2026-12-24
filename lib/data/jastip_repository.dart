import 'package:flutter/foundation.dart';

import '../features/orders/order.dart';
import '../features/orders/format.dart';
import '../features/payment/payment_message.dart' show cleanReceiptTitle;
import 'jastip_store.dart';
import 'uid.dart';

/// Sumber data untuk UI: menyimpan salinan di memori, menulis ke [JastipStore],
/// dan memberi tahu pendengar (layar) saat data berubah.
/// Catatan bawaan di akhir pesan WA permintaan transfer.
const defaultPaymentNote =
    'Kirim bukti transfer ya kak. Setelah transfer masuk, langsung aku belikan.';

/// Judul bawaan di baris atas pesan tagihan.
const defaultReceiptTitle = 'Titipan Abaya';

class JastipRepository extends ChangeNotifier {
  JastipRepository(this._store);

  final JastipStore _store;

  /// Penyimpanan di bawahnya, untuk cadangan dan impor.
  JastipStore get store => _store;
  List<JastipEvent> _events = [];
  List<Order> _orders = [];
  List<Customer> _customers = [];
  List<EventCost> _costs = [];
  List<BankAccount> _accounts = [];
  String _note = defaultPaymentNote;
  String _receiptTitle = defaultReceiptTitle;

  /// Semua pesanan di semua bazaar, urut id (lama ke baru).
  List<Order> get allOrders => List.unmodifiable(_orders);

  List<JastipEvent> get events => List.unmodifiable(_events);

  /// Semua pelanggan (satu orang satu baris).
  List<Customer> get customers => List.unmodifiable(_customers);

  Future<void> load() async {
    _events = await _store.loadEvents();
    _customers = await _store.loadCustomers();
    _orders = [for (final o in await _store.loadOrders()) _hydrate(o)];
    // Data lama: Dibeli tanpa transfer dianggap sudah transfer.
    for (var i = 0; i < _orders.length; i++) {
      final o = _orders[i];
      if (o.status == OrderStatus.dibeli && !o.paid) {
        _orders[i] = o.copyWith(paid: true);
        await _store.saveOrder(_orders[i]);
      }
    }
    _costs = await _store.loadCosts();
    _accounts = await _store.loadAccounts();
    _note = await _store.loadSetting('payment_note') ?? defaultPaymentNote;
    _receiptTitle =
        await _store.loadSetting('receipt_title') ?? defaultReceiptTitle;
    notifyListeners();
  }

  /// Isi nama dan nomor tampilan dari pelanggan.
  Order _hydrate(Order o) {
    final c = customerById(o.customerId);
    return c == null ? o : o.copyWith(customer: c.name, wa: c.waRaw);
  }

  Customer? customerById(String id) {
    for (final c in _customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Cari pelanggan dari nomor WA seragam (atau nama kalau tak ada nomor);
  /// kalau belum ada, dibuat. Satu orang tidak pernah tercatat ganda.
  Future<Customer> _resolveCustomer(String name, String wa) async {
    final n = cleanName(name);
    final norm = waNumber(wa);
    for (final c in _customers) {
      final same = norm.isNotEmpty
          ? c.waNorm == norm
          : c.waNorm.isEmpty && c.name.toLowerCase() == n.toLowerCase();
      if (same) return c;
    }
    final c = Customer(id: newUid(), name: n, waNorm: norm, waRaw: wa.trim());
    await _store.saveCustomer(c);
    _customers = [..._customers, c];
    return c;
  }

  /// Ganti nama pelanggan; semua titipannya ikut berubah.
  Future<void> renameCustomer(String id, String name) async {
    final c = customerById(id);
    if (c == null) return;
    final next = c.copyWith(name: cleanName(name));
    await _store.saveCustomer(next);
    _customers = [for (final x in _customers) x.id == id ? next : x];
    _orders = [for (final o in _orders) o.customerId == id ? _hydrate(o) : o];
    notifyListeners();
  }

  JastipEvent? eventById(String id) {
    for (final e in _events) {
      if (e.id == id) return e;
    }
    return null;
  }

  List<Order> ordersOf(String eventId) => [
    for (final o in _orders)
      if (o.eventId == eventId) o,
  ];

  Order? orderById(String id) {
    for (final o in _orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// Simpan pesanan baru (id kosong) atau perubahan; kembalian = pesanan tersimpan.
  Future<Order> saveOrder(Order order) async {
    if (order.status == OrderStatus.dibeli && !order.paid) {
      throw ArgumentError(
        'Barang belum transfer, tidak boleh berstatus Dibeli.',
      );
    }
    final c = await _resolveCustomer(order.customer, order.wa);
    final id = order.id.isEmpty ? newUid() : order.id;
    final stored = order.copyWith(id: id, customerId: c.id);
    await _store.saveOrder(stored);
    final saved = _hydrate(stored);
    final i = _orders.indexWhere((o) => o.id == id);
    if (i < 0) {
      _orders = [..._orders, saved];
    } else {
      _orders = [..._orders]..[i] = saved;
    }
    notifyListeners();
    return saved;
  }

  /// Tandai beberapa barang sudah transfer (atau batalkan tandanya). Dipakai
  /// tombol "Sudah transfer" per pelanggan.
  Future<void> setPaid(Iterable<String> ids, bool paid) async {
    for (final id in ids.toList()) {
      final o = orderById(id);
      if (o == null || o.paid == paid) continue;
      await saveOrder(o.copyWith(paid: paid));
    }
  }

  Future<void> setStatus(String id, OrderStatus status) async {
    final o = orderById(id);
    if (o == null || o.status == status) return;
    await saveOrder(o.withStatus(status));
  }

  Future<void> deleteOrder(String id) async {
    await _store.deleteOrder(id);
    _orders = [
      for (final o in _orders)
        if (o.id != id) o,
    ];
    notifyListeners();
  }

  Future<void> saveEvent(JastipEvent event) async {
    await _store.saveEvent(event);
    final i = _events.indexWhere((e) => e.id == event.id);
    _events = i < 0 ? [..._events, event] : ([..._events]..[i] = event);
    notifyListeners();
  }

  Future<void> deleteEvent(String id) async {
    await _store.deleteEvent(id);
    _events = [
      for (final e in _events)
        if (e.id != id) e,
    ];
    _orders = [
      for (final o in _orders)
        if (o.eventId != id) o,
    ];
    _costs = [
      for (final c in _costs)
        if (c.eventId != id) c,
    ];
    notifyListeners();
  }

  List<EventCost> costsOf(String eventId) => [
    for (final c in _costs)
      if (c.eventId == eventId) c,
  ];

  Future<EventCost> saveCost(EventCost cost) async {
    final id = cost.id.isEmpty ? newUid() : cost.id;
    final saved = cost.copyWith(id: id);
    await _store.saveCost(saved);
    final i = _costs.indexWhere((c) => c.id == id);
    _costs = i < 0 ? [..._costs, saved] : ([..._costs]..[i] = saved);
    notifyListeners();
    return saved;
  }

  Future<void> deleteCost(String id) async {
    await _store.deleteCost(id);
    _costs = [
      for (final c in _costs)
        if (c.id != id) c,
    ];
    notifyListeners();
  }

  List<BankAccount> get accounts => List.unmodifiable(_accounts);

  /// Rekening yang dipakai di pesan WA (yang bertanda default, atau yang pertama).
  BankAccount? get defaultAccount {
    for (final a in _accounts) {
      if (a.isDefault) return a;
    }
    return _accounts.isEmpty ? null : _accounts.first;
  }

  /// Catatan di akhir pesan WA permintaan transfer.
  String get paymentNote => _note;

  Future<void> savePaymentNote(String note) async {
    _note = note.trim();
    await _store.saveSetting('payment_note', _note);
    notifyListeners();
  }

  /// Judul di baris atas pesan tagihan. Kosong = pesan tanpa judul.
  String get receiptTitle => _receiptTitle;

  Future<void> saveReceiptTitle(String title) async {
    _receiptTitle = cleanReceiptTitle(title);
    await _store.saveSetting('receipt_title', _receiptTitle);
    notifyListeners();
  }

  /// Tambah rekening. Rekening pertama otomatis jadi default.
  Future<BankAccount> addAccount(BankAccount a) async {
    final account = a.copyWith(isDefault: _accounts.isEmpty);
    final saved = account.copyWith(id: newUid());
    await _store.saveAccount(saved);
    _accounts = [..._accounts, saved];
    notifyListeners();
    return saved;
  }

  Future<void> setDefaultAccount(String id) async {
    final next = <BankAccount>[];
    for (final a in _accounts) {
      final updated = a.copyWith(isDefault: a.id == id);
      if (updated.isDefault != a.isDefault) await _store.saveAccount(updated);
      next.add(updated);
    }
    _accounts = next;
    notifyListeners();
  }

  Future<void> deleteAccount(String id) async {
    final wasDefault = _accounts.any((a) => a.id == id && a.isDefault);
    await _store.deleteAccount(id);
    _accounts = [
      for (final a in _accounts)
        if (a.id != id) a,
    ];
    if (wasDefault && _accounts.isNotEmpty) {
      await setDefaultAccount(_accounts.first.id);
      return;
    }
    notifyListeners();
  }
}
