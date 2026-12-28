import '../features/orders/order.dart';

/// Versi skema database dan format file cadangan. Naik setiap ada perubahan
/// tabel (tambah migrasi di `SqliteStore.migrate`).
const schemaVersion = 6;

/// Nama tabel dan kolom kunci. Urutan = urutan aman untuk menulis (induk dulu).
const tableNames = [
  'events',
  'customers',
  'orders',
  'event_costs',
  'accounts',
  'settings',
];

String keyOf(String table) => table == 'settings' ? 'key' : 'uid';

String _d(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Map<String, Object?> eventToRow(JastipEvent e) => {
  'uid': e.id,
  'name': e.name,
  'organizer': e.organizer,
  'start_date': _d(e.start),
  'end_date': _d(e.end),
  'venue': e.venue,
  'instagram': e.instagram,
};

JastipEvent eventFromRow(Map<String, Object?> r) => JastipEvent(
  id: r['uid'] as String,
  name: r['name'] as String,
  organizer: (r['organizer'] as String?) ?? '',
  start: DateTime.parse(r['start_date'] as String),
  endDate: DateTime.parse(r['end_date'] as String),
  venue: (r['venue'] as String?) ?? '',
  instagram: (r['instagram'] as String?) ?? '',
);

Map<String, Object?> customerToRow(Customer c) => {
  'uid': c.id,
  'name': c.name,
  'wa_norm': c.waNorm,
  'wa_raw': c.waRaw,
};

Customer customerFromRow(Map<String, Object?> r) => Customer(
  id: r['uid'] as String,
  name: r['name'] as String,
  waNorm: (r['wa_norm'] as String?) ?? '',
  waRaw: (r['wa_raw'] as String?) ?? '',
);

Map<String, Object?> orderToRow(Order o) => {
  'uid': o.id,
  'event_uid': o.eventId,
  'customer_uid': o.customerId,
  'name': o.name,
  'brand': o.brand,
  'size': o.size,
  'variant': o.variant,
  'note': o.note,
  'price': o.price,
  'fee': o.fee,
  'status': o.status.name,
  'paid': o.paid ? 1 : 0,
  'refunded': o.refunded ? 1 : 0,
  'info_sent_at': o.infoSentAt?.millisecondsSinceEpoch,
  'hidden': o.hidden ? 1 : 0,
};

Order orderFromRow(Map<String, Object?> r) => Order(
  id: r['uid'] as String,
  eventId: r['event_uid'] as String,
  customerId: (r['customer_uid'] as String?) ?? '',
  name: r['name'] as String,
  brand: r['brand'] as String,
  size: r['size'] as String,
  variant: (r['variant'] as String?) ?? '',
  note: (r['note'] as String?) ?? '',
  price: (r['price'] as int?) ?? 0,
  fee: (r['fee'] as int?) ?? 0,
  customer: '',
  status: OrderStatus.values.byName(r['status'] as String),
  paid: (r['paid'] as int?) == 1,
  refunded: (r['refunded'] as int?) == 1,
  hidden: (r['hidden'] as int?) == 1,
  infoSentAt: r['info_sent_at'] == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(r['info_sent_at'] as int),
);

Map<String, Object?> costToRow(EventCost c) => {
  'uid': c.id,
  'event_uid': c.eventId,
  'label': c.label,
  'amount': c.amount,
};

EventCost costFromRow(Map<String, Object?> r) => EventCost(
  id: r['uid'] as String,
  eventId: r['event_uid'] as String,
  label: r['label'] as String,
  amount: (r['amount'] as int?) ?? 0,
);

Map<String, Object?> accountToRow(BankAccount a) => {
  'uid': a.id,
  'bank': a.bank,
  'number': a.number,
  'holder': a.holder,
  'is_default': a.isDefault ? 1 : 0,
};

BankAccount accountFromRow(Map<String, Object?> r) => BankAccount(
  id: r['uid'] as String,
  bank: r['bank'] as String,
  number: r['number'] as String,
  holder: r['holder'] as String,
  isDefault: (r['is_default'] as int?) == 1,
);
