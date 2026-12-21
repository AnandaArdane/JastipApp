/// Skrip Apps Script penerima ekspor. Sama dengan `apps_script/Code.gs`;
/// `__TOKEN__` diganti token rahasia milik pengguna saat disalin.
const appsScriptTemplate = r'''// Jastip: penerima ekspor ke Google Sheets.
// Tempel di Sheet milik Anda: Ekstensi > Apps Script. Ganti TOKEN dengan
// token dari aplikasi (atau pakai tombol "Salin skrip" di aplikasi, token
// sudah terisi). Deploy sebagai Aplikasi web: Execute as "Me",
// Who has access "Anyone".
const TOKEN = '__TOKEN__';

function doGet() {
  return out_({ ok: true, info: 'Jastip siap menerima data.' });
}

function doPost(e) {
  const lock = LockService.getScriptLock();
  lock.waitLock(20000);
  try {
    const d = JSON.parse(e.postData.contents);
    if (d.token !== TOKEN) return out_({ ok: false, error: 'token' });
    if (d.action === 'ping') {
      return out_({ ok: true, url: SpreadsheetApp.getActive().getUrl() });
    }
    const names = Object.keys(d.sheets || {});
    const ss = d.newFile
      ? SpreadsheetApp.create(String(d.title || 'Laporan Jastip'))
      : SpreadsheetApp.getActive();
    names.forEach(function (name, i) {
      let sh = ss.getSheetByName(name);
      if (!sh) {
        sh = d.newFile && i === 0 ? ss.getSheets()[0].setName(name) : ss.insertSheet(name);
      }
      sh.clearContents();
      const rows = d.sheets[name].map(function (r) { return r.map(cell_); });
      const width = rows.reduce(function (m, r) { return Math.max(m, r.length); }, 1);
      rows.forEach(function (r) { while (r.length < width) r.push(''); });
      if (rows.length) {
        sh.getRange(1, 1, rows.length, width).setValues(rows);
        sh.getRange(1, 1, 1, width).setFontWeight('bold');
        sh.setFrozenRows(1);
      }
    });
    SpreadsheetApp.flush();
    return out_({ ok: true, url: ss.getUrl() });
  } catch (err) {
    return out_({ ok: false, error: String(err) });
  } finally {
    lock.releaseLock();
  }
}

// Angka tetap angka. Teks yang terbaca sebagai angka (nomor WA "0812...") atau
// rumus diberi awalan ' supaya tetap teks.
function cell_(v) {
  if (v === null || v === undefined) return '';
  if (typeof v === 'number') return v;
  const s = String(v);
  return /^[=+\-@]/.test(s) || /^[0-9.,\s]+$/.test(s) ? "'" + s : s;
}

function out_(o) {
  return ContentService.createTextOutput(JSON.stringify(o))
    .setMimeType(ContentService.MimeType.JSON);
}
''';

String appsScriptFor(String token) =>
    appsScriptTemplate.replaceFirst('__TOKEN__', token);
