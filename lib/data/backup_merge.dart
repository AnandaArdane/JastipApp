import 'codec.dart';
import 'jastip_store.dart';

/// Pengaturan yang tidak ikut cadangan: milik HP ini saja.
bool localOnlySetting(String key) =>
    key == 'device_id' || key.startsWith('last_') || key.startsWith('auto_');

/// Jumlah baris yang ditambah, diperbarui, dan tidak berubah dalam satu tabel.
class TableStats {
  int added = 0;
  int updated = 0;
  int unchanged = 0;
}

class MergeResult {
  MergeResult(this.tables, this.stats);
  final TableRows tables;
  final Map<String, TableStats> stats;
}

int _ts(Map<String, Object?> r) => (r['updated_at'] as int?) ?? 0;

/// Gabungkan [incoming] ke [local] per baris: kunci yang sama dipilih yang
/// `updated_at`-nya lebih baru (seri = tetap yang lokal). Baris berstatus hapus
/// ikut bersaing, jadi tanda hapus yang lebih baru menang. Pelanggan dengan
/// nomor sama disatukan. Hasilnya sudah dirapikan oleh [sanitize].
MergeResult mergeTables(
  TableRows local,
  TableRows incoming, {
  required int now,
}) {
  final out = <String, List<Map<String, Object?>>>{};
  final stats = {for (final t in tableNames) t: TableStats()};
  for (final t in tableNames) {
    final k = keyOf(t);
    final rows = <Map<String, Object?>>[
      for (final r in local[t] ?? const <Map<String, Object?>>[]) {...r},
    ];
    final index = {for (var i = 0; i < rows.length; i++) rows[i][k]: i};
    for (final r in incoming[t] ?? const <Map<String, Object?>>[]) {
      if (t == 'settings' && localOnlySetting(r['key'] as String)) continue;
      final i = index[r[k]];
      if (i == null) {
        index[r[k]] = rows.length;
        rows.add({...r});
        stats[t]!.added++;
      } else if (_ts(r) > _ts(rows[i])) {
        rows[i] = {...r};
        stats[t]!.updated++;
      } else {
        stats[t]!.unchanged++;
      }
    }
    out[t] = rows;
  }
  _mergeDuplicateCustomers(out, now);
  return MergeResult(sanitize(out, now: now), stats);
}

/// Pelanggan hidup dengan nomor WA seragam yang sama (dibuat di dua HP) jadi
/// satu: yang pertama dipertahankan, lainnya ditandai hapus dan titipannya
/// dipindah.
void _mergeDuplicateCustomers(TableRows t, int now) {
  final keeper = <String, String>{};
  final remap = <String, String>{};
  for (final c in t['customers']!) {
    final wa = (c['wa_norm'] as String?) ?? '';
    if (c['deleted_at'] != null || wa.isEmpty) continue;
    final first = keeper.putIfAbsent(wa, () => c['uid'] as String);
    if (first != c['uid']) {
      remap[c['uid'] as String] = first;
      c['deleted_at'] = now;
      c['updated_at'] = now;
    }
  }
  if (remap.isEmpty) return;
  for (final o in t['orders']!) {
    final to = remap[o['customer_uid']];
    if (to != null) {
      o['customer_uid'] = to;
      o['updated_at'] = now;
    }
  }
}

/// Rapikan data sebelum ditulis: buang titipan dan biaya yang bazaarnya tidak
/// ada, titipan dari bazaar terhapus ikut terhapus, dan Dibeli selalu sudah
/// transfer.
TableRows sanitize(TableRows t, {required int now}) {
  final events = {for (final e in t['events']!) e['uid']: e};
  final out = {
    for (final e in t.entries) e.key: [...e.value],
  };
  out['orders'] = [
    for (final o in t['orders']!)
      if (events.containsKey(o['event_uid'])) _fix(o, events, now),
  ];
  out['event_costs'] = [
    for (final c in t['event_costs']!)
      if (events.containsKey(c['event_uid'])) _cascade(c, events, now),
  ];
  return out;
}

Map<String, Object?> _cascade(
  Map<String, Object?> r,
  Map<Object?, Map<String, Object?>> events,
  int now,
) {
  final e = events[r['event_uid']]!;
  if (e['deleted_at'] != null && r['deleted_at'] == null) {
    return {...r, 'deleted_at': e['deleted_at'], 'updated_at': now};
  }
  return r;
}

Map<String, Object?> _fix(
  Map<String, Object?> o,
  Map<Object?, Map<String, Object?>> events,
  int now,
) {
  var r = _cascade(o, events, now);
  if (r['status'] == 'dibeli' && r['paid'] != 1) {
    r = {...r, 'paid': 1, 'updated_at': now};
  }
  return r;
}
