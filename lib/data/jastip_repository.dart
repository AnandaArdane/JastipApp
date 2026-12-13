import 'package:flutter/foundation.dart';

import '../features/orders/order.dart';
import 'jastip_store.dart';

/// Sumber data untuk UI: menyimpan salinan di memori, menulis ke [JastipStore],
/// dan memberi tahu pendengar (layar) saat data berubah.
/// Catatan bawaan di akhir pesan WA permintaan transfer.
const defaultPaymentNote =
    'Kirim bukti transfer ya kak. Setelah transfer masuk, langsung aku belikan.';

class JastipRepository extends ChangeNotifier {
  JastipRepository(this._store);

  final JastipStore _store;
  List<JastipEvent> _events = [];
  List<Order> _orders = [];
  List<EventCost> _costs = [];
  List<BankAccount> _accounts = [];
  String _note = defaultPaymentNote;

  /// Semua pesanan di semua bazaar, urut id (lama ke baru).
  List<Order> get allOrders => List.unmodifiable(_orders);

  List<JastipEvent> get events => List.unmodifiable(_events);

  Future<void> load() async {
    _events = await _store.loadEvents();
    _orders = await _store.loadOrders();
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

  Order? orderById(int id) {
    for (final o in _orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// Simpan pesanan baru (id 0) atau perubahan; kembalian = pesanan tersimpan.
  Future<Order> saveOrder(Order order) async {
    if (order.status == OrderStatus.dibeli && !order.paid) {
      throw ArgumentError(
        'Barang belum transfer, tidak boleh berstatus Dibeli.',
      );
    }
    final id = await _store.saveOrder(order);
    final saved = order.copyWith(id: id);
    final i = _orders.indexWhere((o) => o.id == id);
    if (i < 0) {
      _orders = [..._orders, saved];
    } else {
      _orders = [..._orders]..[i] = saved;
    }
    notifyListeners();
    return saved;
  }

  Future<void> setStatus(int id, OrderStatus status) async {
    final o = orderById(id);
    if (o == null || o.status == status) return;
    await saveOrder(o.withStatus(status));
  }

  Future<void> deleteOrder(int id) async {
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
    final id = await _store.saveCost(cost);
    final saved = cost.copyWith(id: id);
    final i = _costs.indexWhere((c) => c.id == id);
    _costs = i < 0 ? [..._costs, saved] : ([..._costs]..[i] = saved);
    notifyListeners();
    return saved;
  }

  Future<void> deleteCost(int id) async {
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

  /// Tambah rekening. Rekening pertama otomatis jadi default.
  Future<BankAccount> addAccount(BankAccount a) async {
    final account = a.copyWith(isDefault: _accounts.isEmpty);
    final id = await _store.saveAccount(account);
    final saved = account.copyWith(id: id);
    _accounts = [..._accounts, saved];
    notifyListeners();
    return saved;
  }

  Future<void> setDefaultAccount(int id) async {
    final next = <BankAccount>[];
    for (final a in _accounts) {
      final updated = a.copyWith(isDefault: a.id == id);
      if (updated.isDefault != a.isDefault) await _store.saveAccount(updated);
      next.add(updated);
    }
    _accounts = next;
    notifyListeners();
  }

  Future<void> deleteAccount(int id) async {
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
