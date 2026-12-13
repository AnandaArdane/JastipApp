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
    this.id = 0,
    this.eventId = '',
    required this.name,
    required this.brand,
    required this.size,
    this.variant = '',
    this.price = 0,
    this.fee = 0,
    required this.customer,
    this.wa = '',
    this.status = OrderStatus.baru,
    this.paid = false,
    this.refunded = false,
  });

  /// 0 = belum disimpan (id dibuat database).
  final int id;
  final String eventId;
  final String name;
  final String brand;
  final String size;
  final String variant;
  final int price;
  final int fee;
  final String customer;

  /// Nomor WhatsApp pelanggan (format bebas, mis. 0812...).
  final String wa;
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

  /// Harga dan fee wajib terisi sebelum status Dibeli (aturan mockup).
  bool get needsPrice => price <= 0;

  Order copyWith({
    int? id,
    String? eventId,
    String? name,
    String? brand,
    String? size,
    String? variant,
    int? price,
    int? fee,
    String? customer,
    String? wa,
    OrderStatus? status,
    bool? paid,
    bool? refunded,
  }) => Order(
    id: id ?? this.id,
    eventId: eventId ?? this.eventId,
    name: name ?? this.name,
    brand: brand ?? this.brand,
    size: size ?? this.size,
    variant: variant ?? this.variant,
    price: price ?? this.price,
    fee: fee ?? this.fee,
    customer: customer ?? this.customer,
    wa: wa ?? this.wa,
    status: status ?? this.status,
    paid: paid ?? this.paid,
    refunded: refunded ?? this.refunded,
  );
}

const _mon = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

class JastipEvent {
  const JastipEvent({
    required this.id,
    required this.name,
    this.organizer = '',
    required this.start,
    this.endDate,
    this.venue = '',
    this.instagram = '',
  });

  final String id;
  final String name;
  final String organizer;
  final DateTime start;

  /// Tanggal selesai; kosong berarti sehari.
  final DateTime? endDate;
  final String venue;
  final String instagram;

  DateTime get end => endDate ?? start;

  /// Teks tanggal seperti `range()` di mockup: "27–29 Nov", "30 Nov – 2 Des".
  String get dateRange {
    final a = start, b = end;
    if (a == b) return '${a.day} ${_mon[a.month - 1]}';
    if (a.month == b.month) return '${a.day}–${b.day} ${_mon[a.month - 1]}';
    return '${a.day} ${_mon[a.month - 1]} – ${b.day} ${_mon[b.month - 1]}';
  }
}
