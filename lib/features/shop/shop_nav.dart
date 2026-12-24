import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/contacts_source.dart';
import '../../data/jastip_repository.dart';
import '../../widgets/main_tab_bar.dart';
import '../orders/order.dart';
import '../orders/order_form_screen.dart';
import '../orders/order_list_screen.dart';
import '../payment/payment_screen.dart';
import '../payment/send_group_screen.dart';
import '../payment/send_info_screen.dart';
import '../report/report_screen.dart';
import 'shop_screen.dart';

/// Pindah antar tab (Titipan / Belanja) untuk satu bazaar. Layar lama diganti,
/// jadi tombol kembali tetap menuju daftar bazaar.
void switchTab(
  BuildContext context, {
  required MainTab from,
  required MainTab to,
  required JastipRepository repository,
  required JastipEvent event,
  required ContactsSource contacts,
  required Future<bool> Function(Uri uri, {LaunchMode mode}) launcher,
}) {
  if (from == to) return;
  final Widget next = switch (to) {
    MainTab.orders => OrderListScreen(
      repository: repository,
      event: event,
      contacts: contacts,
      launcher: launcher,
    ),
    MainTab.shop => ShopScreen(
      repository: repository,
      event: event,
      contacts: contacts,
      launcher: launcher,
    ),
    MainTab.report => ReportScreen(
      repository: repository,
      event: event,
      contacts: contacts,
      launcher: launcher,
    ),
  };
  Navigator.of(context).pushReplacement(
    PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => next,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
    ),
  );
}

/// Buka form titipan baru dan beri tahu pemanggil kalau tersimpan.
Future<void> openNewOrder(
  BuildContext context, {
  required JastipRepository repository,
  required JastipEvent event,
  required ContactsSource contacts,
  required void Function(Order saved) onSaved,
}) async {
  final saved = await Navigator.of(context).push<Order>(
    MaterialPageRoute(
      builder: (_) => OrderFormScreen(
        repository: repository,
        event: event,
        contacts: contacts,
      ),
    ),
  );
  if (saved != null) onSaved(saved);
}

/// Buka layar kirim info harga dan transfer (papan C1). Setelah terkirim,
/// "Lihat menunggu transfer" membuka layar Pembayaran menggantikan layar ini.
Future<void> openSendInfo(
  BuildContext context, {
  required JastipRepository repository,
  required String orderId,
  required JastipEvent event,
  required ContactsSource contacts,
  required Future<bool> Function(Uri uri, {LaunchMode mode}) launcher,
  bool replaceWithPayment = true,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (routeContext) => SendInfoScreen(
        repository: repository,
        orderId: orderId,
        launcher: launcher,
        onSeeWaiting: () {
          final next = MaterialPageRoute<void>(
            builder: (_) => PaymentScreen(
              repository: repository,
              event: event,
              contacts: contacts,
              launcher: launcher,
            ),
          );
          if (replaceWithPayment) {
            Navigator.of(routeContext).pushReplacement(next);
          } else {
            Navigator.of(routeContext).maybePop();
          }
        },
      ),
    ),
  );
}

/// Buka layar Pembayaran (papan C3) untuk satu bazaar.
Future<void> openPayment(
  BuildContext context, {
  required JastipRepository repository,
  required JastipEvent event,
  required ContactsSource contacts,
  required Future<bool> Function(Uri uri, {LaunchMode mode}) launcher,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => PaymentScreen(
        repository: repository,
        event: event,
        contacts: contacts,
        launcher: launcher,
      ),
    ),
  );
}

/// Ikon WA di kartu belanja: kalau pelanggan punya beberapa barang Ada yang
/// belum transfer, buka satu pesan gabungan (C4); kalau cuma satu, form C1.
Future<void> openSendInfoFor(
  BuildContext context, {
  required JastipRepository repository,
  required Order order,
  required JastipEvent event,
  required ContactsSource contacts,
  required Future<bool> Function(Uri uri, {LaunchMode mode}) launcher,
  VoidCallback? onSent,
}) async {
  if (groupableFor(repository, order).length > 1) {
    final sent = await showBillSheet(
      context,
      repository: repository,
      orderId: order.id,
      launcher: launcher,
    );
    if (sent) onSent?.call();
    return;
  }
  if (!context.mounted) return;
  return openSendInfo(
    context,
    repository: repository,
    orderId: order.id,
    event: event,
    contacts: contacts,
    launcher: launcher,
  );
}
