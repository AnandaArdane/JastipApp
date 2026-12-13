import '../orders/order.dart';

/// Rekap satu brand: barang Dibeli.
class BrandTotal {
  const BrandTotal(this.brand, this.count, this.spend, this.fee);
  final String brand;
  final int count;
  final int spend;
  final int fee;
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
      costItems = costs;

  final List<Order> bought;
  final List<Order> refunds;
  final List<EventCost> costItems;

  int get fee => bought.fold(0, (s, o) => s + o.fee);
  int get spend => bought.fold(0, (s, o) => s + o.price);
  int get costTotal => costItems.fold(0, (s, c) => s + c.amount);
  int get net => fee - costTotal;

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
