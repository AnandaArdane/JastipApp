import '../orders/order.dart';

/// Satu brand di kartu "Siap dibeli": barang yang sudah transfer.
class ReadyBrand {
  const ReadyBrand(this.brand, this.count, this.spend, this.fee);
  final String brand;
  final int count;

  /// Uang untuk beli barang (jumlah harga).
  final int spend;
  final int fee;
}

/// Satu pelanggan di kartu "Belum transfer".
class UnpaidCustomer {
  const UnpaidCustomer({
    required this.name,
    required this.count,
    required this.total,
    required this.noPrice,
    required this.billed,
  });
  final String name;
  final int count;

  /// Harga + fee barang yang sudah terisi.
  final int total;

  /// Barang yang harga atau fee-nya belum terisi (tidak ikut [total]).
  final int noPrice;

  /// Semua barang yang bisa ditagih sudah dikirim infonya (Menunggu transfer).
  final bool billed;
}

/// Angka tab "Hari ini" untuk satu bazaar, semua dari status pesanan:
/// uang titipan yang dipegang, siap dibeli, belum transfer, dan persentase
/// berhasil dibeli.
class TodayReport {
  TodayReport(List<Order> orders) {
    final ready = <String, List<Order>>{};
    final unpaid = <String, List<Order>>{};
    for (final o in orders) {
      if (o.paidWaiting) {
        ready
            .putIfAbsent(
              o.brand.trim().isEmpty ? 'Tanpa brand' : o.brand,
              () => [],
            )
            .add(o);
      } else if (o.inPlay && !o.paid) {
        unpaid
            .putIfAbsent(
              o.customerId.isEmpty ? o.customer : o.customerId,
              () => [],
            )
            .add(o);
      } else if (o.needsRefund) {
        refundCount++;
        refund += o.price + o.fee;
      }
      switch (o.status) {
        case OrderStatus.dibeli:
          bought++;
        case OrderStatus.kosong:
          kosong++;
          lostFee += o.fee;
        case OrderStatus.batal:
          batal++;
          lostFee += o.fee;
        case OrderStatus.baru || OrderStatus.tersedia:
          running++;
      }
    }
    readyBrands =
        [
          for (final e in ready.entries)
            ReadyBrand(
              e.key,
              e.value.length,
              e.value.fold(0, (s, o) => s + o.price),
              e.value.fold(0, (s, o) => s + o.fee),
            ),
        ]..sort(
          (a, b) => b.spend != a.spend
              ? b.spend.compareTo(a.spend)
              : a.brand.compareTo(b.brand),
        );
    unpaidCustomers =
        [
          for (final list in unpaid.values)
            UnpaidCustomer(
              name: list.first.customer,
              count: list.length,
              total: list
                  .where((o) => !o.needsPrice)
                  .fold(0, (s, o) => s + o.price + o.fee),
              noPrice: list.where((o) => o.needsPrice).length,
              billed: list
                  .where((o) => !o.needsPrice)
                  .every((o) => o.infoSentAt != null),
            ),
        ]..sort(
          (a, b) => b.total != a.total
              ? b.total.compareTo(a.total)
              : a.name.compareTo(b.name),
        );
  }

  int bought = 0;
  int kosong = 0;
  int batal = 0;

  /// Barang yang masih berjalan (Belum dicek atau Ada).
  int running = 0;

  /// Fee barang Kosong dan Batal. Hanya yang fee-nya sudah diisi.
  int lostFee = 0;
  int refund = 0;
  int refundCount = 0;
  late final List<ReadyBrand> readyBrands;
  late final List<UnpaidCustomer> unpaidCustomers;

  int get readyCount => readyBrands.fold(0, (s, b) => s + b.count);

  /// Uang untuk beli barang yang sudah transfer.
  int get readySpend => readyBrands.fold(0, (s, b) => s + b.spend);

  /// Fee yang jadi milik setelah barangnya dibeli.
  int get heldFee => readyBrands.fold(0, (s, b) => s + b.fee);

  /// Uang pelanggan yang dipegang: untuk beli + fee tertahan + refund.
  int get held => readySpend + heldFee + refund;

  int get unpaidItems => unpaidCustomers.fold(0, (s, c) => s + c.count);
  int get unpaidTotal => unpaidCustomers.fold(0, (s, c) => s + c.total);

  /// Barang yang sudah diputuskan (Dibeli, Kosong, Batal).
  int get decided => bought + kosong + batal;

  /// Persen Dibeli dari yang sudah diputuskan, null kalau belum ada.
  int? get successPercent =>
      decided == 0 ? null : (bought * 100 / decided).round();
}
