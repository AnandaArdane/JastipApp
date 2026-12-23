import 'order.dart';

/// Titipan satu pelanggan di satu bazaar (papan F1).
class CustomerGroup {
  CustomerGroup(this.all, this.shown);

  /// Semua titipan pelanggan ini, tanpa filter. Tidak pernah kosong.
  final List<Order> all;

  /// Titipan yang lolos filter status, Dibeli lebih dulu.
  final List<Order> shown;

  String get id => all.first.customerId;
  String get name => all.first.customer;
  String get wa => all.first.wa;

  late final List<Order> bought = [
    for (final o in all)
      if (o.status == OrderStatus.dibeli) o,
  ];
  late final int price = bought.fold(0, (s, o) => s + o.price);
  late final int fee = bought.fold(0, (s, o) => s + o.fee);

  String get summary => bought.isEmpty
      ? '${all.length} barang, belum ada yang dibeli'
      : '${bought.length} dari ${all.length} barang dibeli';
}

/// Urutan barang di dalam kartu pelanggan.
const _statusOrder = [
  OrderStatus.dibeli,
  OrderStatus.tersedia,
  OrderStatus.baru,
  OrderStatus.kosong,
  OrderStatus.batal,
];

/// Kelompokkan per pelanggan (memakai customerId, jadi dua orang bernama sama
/// tetap terpisah), urut nama. Pelanggan tanpa barang yang lolos [filter]
/// tidak ikut.
List<CustomerGroup> groupByCustomer(List<Order> orders, [OrderStatus? filter]) {
  final map = <String, List<Order>>{};
  for (final o in orders) {
    (map[o.customerId] ??= []).add(o);
  }
  final groups = <CustomerGroup>[];
  for (final all in map.values) {
    // Per status, supaya urutan catat di dalam status yang sama tetap.
    final shown = [
      for (final s in _statusOrder)
        if (filter == null || s == filter)
          for (final o in all)
            if (o.status == s) o,
    ];
    if (shown.isNotEmpty) groups.add(CustomerGroup(all, shown));
  }
  groups.sort((a, b) {
    final c = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return c != 0 ? c : a.id.compareTo(b.id);
  });
  return groups;
}
