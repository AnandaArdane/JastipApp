import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/features/orders/paste_parser.dart';

void main() {
  test('harga: rb, jt, dan format Rp', () {
    expect(parsePrice('589rb'), 589000);
    expect(parsePrice('1,2jt'), 1200000);
    expect(parsePrice('Rp 159.000'), 159000);
    expect(parsePrice('kosong'), 0);
  });

  test('ukuran dirapikan', () {
    expect(normalizeSize('all size'), 'All');
    expect(normalizeSize('xl'), 'XL');
    expect(normalizeSize('2xl'), 'XXL');
    expect(normalizeSize('Anak 6-8'), 'Anak 6-8');
  });

  test('membaca satu barang, Warna jadi Variasi', () {
    final g = parsePastedChat(
      'Nama barang: Abaya Kaftan Bordir\nBrand: huwaida\nUkuran: L\nWarna: Hitam, list emas\nHarga: 589rb',
      knownBrands: ['Huwaida Atelier'],
    );
    expect(g, hasLength(1));
    final it = g.single.items.single;
    expect(it.name, 'Abaya Kaftan Bordir');
    expect(it.brand, 'Huwaida Atelier');
    expect(it.size, 'L');
    expect(it.variant, 'Hitam, list emas');
    expect(it.price, 589000);
  });

  test('beberapa barang dan nomor WA dalam satu chat', () {
    final g = parsePastedChat(
      'Nama: Nadia\nNo WA: +62 812-3456-7890\n\n*Barang 1*\nNama barang: Abaya\nUkuran: M\n\n*Barang 2*\nNama barang: Khimar\nVariasi: Pink\nFee: 20rb',
    );
    expect(g.single.customer, 'Nadia');
    expect(g.single.wa, '081234567890');
    expect(g.single.items.map((i) => i.name), ['Abaya', 'Khimar']);
    expect(g.single.items[1].variant, 'Pink');
    expect(g.single.items[1].fee, 20000);
  });

  test('teks tanpa format menghasilkan daftar kosong', () {
    expect(parsePastedChat('halo kak mau titip abaya dong'), isEmpty);
  });
}
