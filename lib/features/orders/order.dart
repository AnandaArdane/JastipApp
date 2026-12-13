import 'package:flutter/painting.dart';

import '../../theme/tokens.dart';

/// Status pesanan. Urutan enum = urutan sort di mockup (SORT).
enum OrderStatus {
  baru(
    'Cek',
    'Belum dicek',
    '<circle cx="12" cy="12" r="7"/>',
    Color(0xFFC9C9C2),
  ),
  tersedia('Ada', 'Tersedia', '<path d="M12 4v16M4 12h16"/>', AppColors.ada),
  dibeli('Dibeli', 'Dibeli', '<path d="m5 12 4.5 4.5L19 7"/>', AppColors.beli),
  kosong('Kosong', 'Kosong', '<path d="M6 12h12"/>', AppColors.kosong),
  batal(
    'Batal',
    'Nggak jadi',
    '<path d="M7 7l10 10M17 7 7 17"/>',
    AppColors.batal,
  );

  const OrderStatus(this.label, this.fullLabel, this.iconSvg, this.color);

  /// Teks singkat di stiker.
  final String label;

  /// Nama lengkap di chip filter.
  final String fullLabel;

  /// Isi `<svg>` (viewBox 24) persis seperti di mockup.
  final String iconSvg;

  /// Warna di bar ringkasan (COL di mockup).
  final Color color;
}

class Order {
  const Order({
    required this.id,
    required this.name,
    required this.brand,
    required this.size,
    this.variant = '',
    this.price = 0,
    this.fee = 0,
    required this.customer,
    required this.status,
    this.paid = false,
    this.refunded = false,
  });

  final int id;
  final String name;
  final String brand;
  final String size;
  final String variant;
  final int price;
  final int fee;
  final String customer;
  final OrderStatus status;

  /// Pelanggan sudah bayar (lunas).
  final bool paid;
  final bool refunded;

  /// Barang kosong/batal tapi pelanggan sudah bayar dan belum direfund.
  bool get needsRefund =>
      (status == OrderStatus.kosong || status == OrderStatus.batal) &&
      paid &&
      !refunded;

  /// Tampilkan label "Belum bayar".
  bool get showUnpaid =>
      !paid && status != OrderStatus.batal && status != OrderStatus.kosong;

  Order copyWith({OrderStatus? status}) => Order(
    id: id,
    name: name,
    brand: brand,
    size: size,
    variant: variant,
    price: price,
    fee: fee,
    customer: customer,
    status: status ?? this.status,
    paid: paid,
    refunded: refunded,
  );
}

class JastipEvent {
  const JastipEvent({
    required this.name,
    required this.dateRange,
    required this.orders,
  });

  final String name;

  /// Teks tanggal siap tampil, mis. "27–29 Nov".
  final String dateRange;
  final List<Order> orders;
}
