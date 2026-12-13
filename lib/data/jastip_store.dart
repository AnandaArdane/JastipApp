import '../features/orders/order.dart';

/// Penyimpanan data. Dipisah dari repository supaya bisa diganti
/// (SQLite di HP, memori di test).
abstract class JastipStore {
  Future<List<JastipEvent>> loadEvents();
  Future<List<Order>> loadOrders();

  /// Simpan pesanan. Kalau [Order.id] == 0 dibuat baru, kembalian = id-nya.
  Future<int> saveOrder(Order order);
  Future<void> deleteOrder(int id);
  Future<void> saveEvent(JastipEvent event);
  Future<void> deleteEvent(String id);
}

/// Penyimpanan di memori, untuk test.
class MemoryStore implements JastipStore {
  MemoryStore({
    List<JastipEvent> events = const [],
    List<Order> orders = const [],
  }) : _events = [...events],
       _orders = [...orders];

  final List<JastipEvent> _events;
  final List<Order> _orders;
  int _next = 1000;

  @override
  Future<List<JastipEvent>> loadEvents() async => [..._events];

  @override
  Future<List<Order>> loadOrders() async => [..._orders];

  @override
  Future<int> saveOrder(Order order) async {
    final id = order.id == 0 ? _next++ : order.id;
    final saved = order.copyWith(id: id);
    final i = _orders.indexWhere((o) => o.id == id);
    if (i < 0) {
      _orders.add(saved);
    } else {
      _orders[i] = saved;
    }
    return id;
  }

  @override
  Future<void> deleteOrder(int id) async =>
      _orders.removeWhere((o) => o.id == id);

  @override
  Future<void> saveEvent(JastipEvent event) async {
    final i = _events.indexWhere((e) => e.id == event.id);
    if (i < 0) {
      _events.add(event);
    } else {
      _events[i] = event;
    }
  }

  @override
  Future<void> deleteEvent(String id) async {
    _events.removeWhere((e) => e.id == id);
    _orders.removeWhere((o) => o.eventId == id);
  }
}
