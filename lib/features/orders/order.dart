/// Status pesanan. Urutan enum = urutan sort (Belum dicek dulu).
enum OrderStatus {
  baru(
    'Belum dicek',
    'Baru dicatat, belum dicek',
    '<circle cx="12" cy="12" r="7"/>',
  ),
  tersedia('Ada', 'Barang ada di booth', '<path d="M12 4v16M4 12h16"/>'),
  dibeli('Dibeli', 'Sudah dibayar ke booth', '<path d="m5 12 4.5 4.5L19 7"/>'),
  kosong('Kosong', 'Stok atau ukuran habis', '<path d="M6 12h12"/>'),
  batal('Batal', 'Pelanggan batal beli', '<path d="M7 7l10 10M17 7 7 17"/>');

  const OrderStatus(this.label, this.description, this.iconSvg);

  /// Nama di stiker dan chip filter.
  final String label;

  /// Keterangan di lembar ubah status.
  final String description;

  /// Isi `<svg>` (viewBox 24) untuk ikon.
  final String iconSvg;
}

/// Tahap pembayaran barang yang Ada.
enum PayStage { none, waiting, paid }

class Order {
  const Order({
    this.id = '',
    this.eventId = '',
    this.customerId = '',
    required this.name,
    required this.brand,
    required this.size,
    this.variant = '',
    this.note = '',
    this.price = 0,
    this.fee = 0,
    required this.customer,
    this.wa = '',
    this.status = OrderStatus.baru,
    this.paid = false,
    this.refunded = false,
    this.infoSentAt,
    this.hidden = false,
  });

  /// Kosong = belum disimpan (uid dibuat repository).
  final String id;
  final String eventId;

  /// Pelanggan di tabel customers. [customer] dan [wa] di bawah adalah salinan
  /// untuk tampilan, diisi repository dari pelanggan ini.
  final String customerId;
  final String name;
  final String brand;
  final String size;
  final String variant;

  /// Catatan bebas untuk barang ini (mis. "kalau habis ganti warna lain").
  final String note;
  final int price;
  final int fee;
  final String customer;

  /// Nomor WhatsApp pelanggan (format bebas, mis. 0812...).
  final String wa;
  final OrderStatus status;

  /// Pelanggan sudah bayar (lunas).
  final bool paid;
  final bool refunded;

  /// Kapan info harga dan rekening terakhir dikirim ke pelanggan (null = belum).
  final DateTime? infoSentAt;

  /// Disembunyikan dari Mode belanja (hanya tampilan, status tidak berubah).
  final bool hidden;

  /// Belum dicek atau Ada: masih berjalan, bisa ditagih dan dibelanjakan.
  bool get inPlay =>
      status == OrderStatus.baru || status == OrderStatus.tersedia;

  /// Bisa ditagih sekarang: masih berjalan, harga + fee terisi, belum transfer.
  /// Pelanggan boleh ditagih sebelum barangnya dicek Ada.
  bool get billable => inPlay && !paid && !needsPrice;

  /// Sudah ditagih lewat WA, pelanggan belum transfer.
  bool get awaitingPayment => inPlay && infoSentAt != null && !paid;

  /// Belum ditagih lewat WA dan belum transfer.
  bool get infoUnsent => inPlay && infoSentAt == null && !paid;

  /// Tahap pembayaran barang Ada: belum transfer, menunggu, atau sudah transfer.
  PayStage get payStage => paid
      ? PayStage.paid
      : infoSentAt != null
      ? PayStage.waiting
      : PayStage.none;

  /// Boleh ditandai Dibeli: pelanggan sudah transfer dan harga + fee terisi.
  bool get canBuy => paid && !needsPrice;

  /// Barang masih berjalan (belum dicek atau Ada) dan pelanggan sudah
  /// transfer (tinggal dibelanjakan).
  bool get paidWaiting => inPlay && paid;

  /// Barang kosong/batal tapi pelanggan sudah bayar dan belum direfund.
  bool get needsRefund =>
      (status == OrderStatus.kosong || status == OrderStatus.batal) &&
      paid &&
      !refunded;

  /// Harga dan fee wajib terisi dua-duanya sebelum status Dibeli.
  bool get needsPrice => price <= 0 || fee <= 0;

  /// Salinan dengan status baru. Dibeli hanya sah kalau pelanggan sudah
  /// transfer (lihat [canBuy] dan penjagaan di `JastipRepository.saveOrder`).
  /// Berpindah status membuka kembali barang yang tadinya disembunyikan.
  Order withStatus(OrderStatus s) => copyWith(status: s, hidden: false);

  Order copyWith({
    String? id,
    String? eventId,
    String? customerId,
    String? name,
    String? brand,
    String? size,
    String? variant,
    String? note,
    int? price,
    int? fee,
    String? customer,
    String? wa,
    OrderStatus? status,
    bool? paid,
    bool? refunded,
    DateTime? infoSentAt,
    bool? hidden,
  }) => Order(
    id: id ?? this.id,
    eventId: eventId ?? this.eventId,
    customerId: customerId ?? this.customerId,
    name: name ?? this.name,
    brand: brand ?? this.brand,
    size: size ?? this.size,
    variant: variant ?? this.variant,
    note: note ?? this.note,
    price: price ?? this.price,
    fee: fee ?? this.fee,
    customer: customer ?? this.customer,
    wa: wa ?? this.wa,
    status: status ?? this.status,
    paid: paid ?? this.paid,
    refunded: refunded ?? this.refunded,
    infoSentAt: infoSentAt ?? this.infoSentAt,
    hidden: hidden ?? this.hidden,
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

/// Nama bulan tiga huruf (1 = Jan).
String monthShort(int month) => _mon[month - 1];

/// Posisi bazaar terhadap hari ini.
enum EventPhase { live, upcoming, done }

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

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Sedang berlangsung, akan datang, atau selesai pada hari [today].
  EventPhase phaseOn(DateTime today) {
    final t = _day(today);
    if (t.isBefore(_day(start))) return EventPhase.upcoming;
    if (t.isAfter(_day(end))) return EventPhase.done;
    return EventPhase.live;
  }

  /// Jumlah hari sampai mulai (untuk badge "H-12").
  int daysUntil(DateTime today) => _day(start).difference(_day(today)).inDays;

  /// Hari ke berapa dari berapa hari, mis. (2, 3) = "Hari 2 dari 3".
  (int, int) dayOfTotal(DateTime today) => (
    _day(today).difference(_day(start)).inDays + 1,
    _day(end).difference(_day(start)).inDays + 1,
  );

  /// Blok tanggal di kartu: "27–29", "30–2".
  String get dayBlock {
    final a = start, b = end;
    if (a == b) return '${a.day}';
    return '${a.day}–${b.day}';
  }

  /// Bulan 3 huruf kapital: "NOV", atau "NOV–DES" kalau lintas bulan.
  String get monthBlock {
    final a = _mon[start.month - 1].toUpperCase();
    if (start.month == end.month) return a;
    return '$a–${_mon[end.month - 1].toUpperCase()}';
  }
}

/// Biaya yang dikeluarkan untuk satu bazaar (tiket, transport, parkir, ...).
class EventCost {
  const EventCost({
    this.id = '',
    required this.eventId,
    required this.label,
    required this.amount,
  });

  final String id;
  final String eventId;
  final String label;
  final int amount;

  EventCost copyWith({String? id}) => EventCost(
    id: id ?? this.id,
    eventId: eventId,
    label: label,
    amount: amount,
  );
}

/// Rekening bank atau e-wallet untuk menerima transfer pelanggan.
class BankAccount {
  const BankAccount({
    this.id = '',
    required this.bank,
    required this.number,
    required this.holder,
    this.isDefault = false,
  });

  final String id;

  /// Nama bank atau e-wallet, diketik bebas.
  final String bank;
  final String number;
  final String holder;
  final bool isDefault;

  /// Tiga huruf kapital untuk lencana ("BCA", "GOP").
  String get badge {
    final t = bank.trim();
    return (t.length <= 3 ? t : t.substring(0, 3)).toUpperCase();
  }

  BankAccount copyWith({String? id, bool? isDefault}) => BankAccount(
    id: id ?? this.id,
    bank: bank,
    number: number,
    holder: holder,
    isDefault: isDefault ?? this.isDefault,
  );
}

/// Pelanggan: satu orang satu baris. Nomor WA diseragamkan ke [waNorm]
/// (628xxx) dan dipakai untuk mencocokkan, supaya tidak tercatat ganda.
class Customer {
  const Customer({
    this.id = '',
    required this.name,
    this.waNorm = '',
    this.waRaw = '',
  });

  final String id;
  final String name;

  /// Nomor WA bentuk seragam (hanya angka, awalan 62). Kosong kalau tak ada.
  final String waNorm;

  /// Nomor seperti yang diketik atau diambil dari kontak.
  final String waRaw;

  Customer copyWith({
    String? id,
    String? name,
    String? waNorm,
    String? waRaw,
  }) => Customer(
    id: id ?? this.id,
    name: name ?? this.name,
    waNorm: waNorm ?? this.waNorm,
    waRaw: waRaw ?? this.waRaw,
  );
}
