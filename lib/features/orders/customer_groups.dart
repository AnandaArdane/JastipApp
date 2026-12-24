import 'order.dart';

/// Titipan satu pelanggan di satu bazaar (papan F1).
class CustomerGroup {
  CustomerGroup(this.all, this.shown, {this.brand});

  /// Terisi kalau kelompok ini per brand, bukan per pelanggan.
  final String? brand;

  /// Semua titipan pelanggan ini, tanpa filter. Tidak pernah kosong.
  final List<Order> all;

  /// Titipan yang lolos filter status, Dibeli lebih dulu.
  final List<Order> shown;

  String get id => brand ?? all.first.customerId;
  String get name => brand ?? all.first.customer;
  String get wa => all.first.wa;

  late final List<Order> bought = [
    for (final o in all)
      if (o.status == OrderStatus.dibeli) o,
  ];
  late final int price = bought.fold(0, (s, o) => s + o.price);
  late final int fee = bought.fold(0, (s, o) => s + o.fee);

  /// Bisa ditagih sekarang (belum transfer, harga lengkap).
  late final List<Order> billable = [
    for (final o in all)
      if (o.billable) o,
  ];
  late final int billableTotal = billable.fold(
    0,
    (s, o) => s + o.price + o.fee,
  );

  /// Dari [billable], yang sudah ditagih lewat WA.
  late final bool allBilled =
      billable.isNotEmpty && billable.every((o) => o.infoSentAt != null);

  /// Masih berjalan, belum transfer, tapi harga atau fee belum lengkap.
  late final List<Order> needPrice = [
    for (final o in all)
      if (o.inPlay && !o.paid && o.needsPrice) o,
  ];

  /// Perlu refund: kosong atau batal, sudah transfer, belum dikembalikan.
  late final List<Order> refunds = [
    for (final o in all)
      if (o.needsRefund) o,
  ];
  late final int refundTotal = refunds.fold(0, (s, o) => s + o.price + o.fee);

  /// Ada barang yang sudah transfer dan belum selesai (tinggal belanja).
  late final bool hasPaid = all.any(
    (o) => o.paid && (o.inPlay || o.status == OrderStatus.dibeli),
  );

  /// Sudah transfer dan masih harus dibelanjakan.
  late final bool toShop = all.any((o) => o.paid && o.inPlay);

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

/// Kelompokkan per brand (A-Z). Tanpa brand masuk "Tanpa brand". Brand tanpa
/// barang yang lolos [filter] tidak ikut.
List<CustomerGroup> groupByBrand(List<Order> orders, [OrderStatus? filter]) {
  final map = <String, List<Order>>{};
  for (final o in orders) {
    (map[o.brand.trim().isEmpty ? 'Tanpa brand' : o.brand.trim()] ??= []).add(
      o,
    );
  }
  final groups = <CustomerGroup>[];
  for (final e in map.entries) {
    final shown = [
      for (final s in _statusOrder)
        if (filter == null || s == filter)
          for (final o in e.value)
            if (o.status == s) o,
    ];
    if (shown.isNotEmpty) {
      groups.add(CustomerGroup(e.value, shown, brand: e.key));
    }
  }
  groups.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return groups;
}
