import 'package:flutter/foundation.dart';

import '../features/orders/order.dart';
import 'jastip_store.dart';

/// Sumber data untuk UI: menyimpan salinan di memori, menulis ke [JastipStore],
/// dan memberi tahu pendengar (layar) saat data berubah.
class JastipRepository extends ChangeNotifier {
  JastipRepository(this._store);

  final JastipStore _store;
  List<JastipEvent> _events = [];
  List<Order> _orders = [];
  List<EventCost> _costs = [];

  /// Semua pesanan di semua bazaar, urut id (lama ke baru).
  List<Order> get allOrders => List.unmodifiable(_orders);

  List<JastipEvent> get events => List.unmodifiable(_events);

  Future<void> load() async {
    _events = await _store.loadEvents();
    _orders = await _store.loadOrders();
    _costs = await _store.loadCosts();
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
}
