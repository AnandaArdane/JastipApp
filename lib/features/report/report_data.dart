import '../orders/order.dart';

/// Rekap satu brand: barang Dibeli.
class BrandTotal {
  const BrandTotal(this.brand, this.count, this.spend, this.fee);
  final String brand;
  final int count;
  final int spend;
  final int fee;
}

/// Baris rekap brand untuk tabel Laporan: semua barang aktif (bukan Batal),
/// termasuk brand yang belum ada yang dibeli.
class BrandRow {
  const BrandRow({
    required this.brand,
    required this.total,
    required this.bought,
    required this.kosong,
    required this.spend,
    required this.fee,
  });
  final String brand;
  final int total;
  final int bought;
  final int kosong;
  final int spend;
  final int fee;

  String get sub => bought == 0 && kosong > 0
      ? '0 dari $total · $kosong kosong'
      : '$bought dari $total dibeli';
}

/// Angka laporan satu bazaar.
class EventReport {
  EventReport(List<Order> orders, List<EventCost> costs)
    : bought = [
        for (final o in orders)
          if (o.status == OrderStatus.dibeli) o,
      ],
      refunds = [
        for (final o in orders)
          if (o.needsRefund) o,
      ],
      costItems = costs,
      _all = orders;

  final List<Order> _all;
  final List<Order> bought;
  final List<Order> refunds;
  final List<EventCost> costItems;

  int get fee => bought.fold(0, (s, o) => s + o.fee);
  int get spend => bought.fold(0, (s, o) => s + o.price);
  int get costTotal => costItems.fold(0, (s, c) => s + c.amount);
  int get net => fee - costTotal;

  /// Semua brand di bazaar ini, fee terbesar dulu, lalu belanja, lalu nama.
  List<BrandRow> get brandRows {
    final m = <String, List<Order>>{};
    for (final o in _all) {
      if (o.status == OrderStatus.batal) continue;
      m
          .putIfAbsent(
            o.brand.trim().isEmpty ? 'Tanpa brand' : o.brand,
            () => [],
          )
          .add(o);
    }
    return [
      for (final e in m.entries)
        BrandRow(
          brand: e.key,
          total: e.value.length,
          bought: e.value.where((o) => o.status == OrderStatus.dibeli).length,
          kosong: e.value.where((o) => o.status == OrderStatus.kosong).length,
          spend: e.value
              .where((o) => o.status == OrderStatus.dibeli)
              .fold(0, (s, o) => s + o.price),
          fee: e.value
              .where((o) => o.status == OrderStatus.dibeli)
              .fold(0, (s, o) => s + o.fee),
        ),
    ]..sort(
      (a, b) => b.fee != a.fee
          ? b.fee.compareTo(a.fee)
          : b.spend != a.spend
          ? b.spend.compareTo(a.spend)
          : a.brand.compareTo(b.brand),
    );
  }

  /// Per brand, fee terbesar dulu.
  List<BrandTotal> get brands {
    final m = <String, List<Order>>{};
    for (final o in bought) {
      m
          .putIfAbsent(
            o.brand.trim().isEmpty ? 'Tanpa brand' : o.brand,
            () => [],
          )
          .add(o);
    }
    final list =
        [
          for (final e in m.entries)
            BrandTotal(
              e.key,
              e.value.length,
              e.value.fold(0, (s, o) => s + o.price),
              e.value.fold(0, (s, o) => s + o.fee),
            ),
        ]..sort(
          (a, b) => b.fee != a.fee
              ? b.fee.compareTo(a.fee)
              : a.brand.compareTo(b.brand),
        );
    return list;
  }
}

/// Fee jastip sebuah bazaar (jumlah fee barang Dibeli).
int eventFee(List<Order> orders) => orders
    .where((o) => o.status == OrderStatus.dibeli)
    .fold(0, (s, o) => s + o.fee);

/// Total belanja sebuah bazaar (harga barang Dibeli).
int eventSpend(List<Order> orders) => orders
    .where((o) => o.status == OrderStatus.dibeli)
    .fold(0, (s, o) => s + o.price);
