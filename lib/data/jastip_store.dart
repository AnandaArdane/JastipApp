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

  Future<List<EventCost>> loadCosts();

  /// Simpan biaya. Kalau [EventCost.id] == 0 dibuat baru, kembalian = id-nya.
  Future<int> saveCost(EventCost cost);
  Future<void> deleteCost(int id);

  Future<List<BankAccount>> loadAccounts();
  Future<int> saveAccount(BankAccount account);
  Future<void> deleteAccount(int id);

  /// Pengaturan sederhana (kunci -> teks), mis. catatan di akhir pesan WA.
  Future<String?> loadSetting(String key);
  Future<void> saveSetting(String key, String value);
}

/// Penyimpanan di memori, untuk test.
class MemoryStore implements JastipStore {
  MemoryStore({
    List<JastipEvent> events = const [],
    List<Order> orders = const [],
    List<EventCost> costs = const [],
    List<BankAccount> accounts = const [],
  }) : _events = [...events],
       _orders = [...orders],
       _costs = [...costs],
       _accounts = [...accounts];

  final List<JastipEvent> _events;
  final List<Order> _orders;
  final List<EventCost> _costs;
  final List<BankAccount> _accounts;
  final Map<String, String> _settings = {};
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
    _costs.removeWhere((c) => c.eventId == id);
  }

  @override
  Future<List<EventCost>> loadCosts() async => [..._costs];

  @override
  Future<int> saveCost(EventCost cost) async {
    final id = cost.id == 0 ? _next++ : cost.id;
    final saved = cost.copyWith(id: id);
    final i = _costs.indexWhere((c) => c.id == id);
    if (i < 0) {
      _costs.add(saved);
    } else {
      _costs[i] = saved;
    }
    return id;
  }

  @override
  Future<void> deleteCost(int id) async =>
      _costs.removeWhere((c) => c.id == id);

  @override
  Future<List<BankAccount>> loadAccounts() async => [..._accounts];

  @override
  Future<int> saveAccount(BankAccount a) async {
    final id = a.id == 0 ? _next++ : a.id;
    final saved = a.copyWith(id: id);
    final i = _accounts.indexWhere((x) => x.id == id);
    if (i < 0) {
      _accounts.add(saved);
    } else {
      _accounts[i] = saved;
    }
    return id;
  }

  @override
  Future<void> deleteAccount(int id) async =>
      _accounts.removeWhere((a) => a.id == id);

  @override
  Future<String?> loadSetting(String key) async => _settings[key];

  @override
  Future<void> saveSetting(String key, String value) async =>
      _settings[key] = value;
}
