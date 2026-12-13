import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../data/jastip_repository.dart';
import 'order.dart';
import 'widgets/order_header.dart';
import 'widgets/order_tab_bar.dart';
import 'widgets/order_tag.dart';

/// Layar daftar pesanan satu event (tab "Pesanan" di mockup v1):
/// cari, filter status, dan kartu-kartu label pesanan.
class OrderListScreen extends StatefulWidget {
  const OrderListScreen({
    super.key,
    required this.repository,
    required this.event,
  });

  final JastipRepository repository;
  final JastipEvent event;

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  OrderStatus? _filter;
  String _query = '';

  List<Order> _rows(List<Order> all) {
    final q = _query.trim().toLowerCase();
    return [
      for (final o in all)
        if ((_filter == null || o.status == _filter) &&
            (q.isEmpty ||
                [
                  o.name,
                  o.brand,
                  o.customer,
                  o.size,
                  o.variant,
                ].join(' ').toLowerCase().contains(q)))
          o,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) =>
          _buildBody(context, widget.repository.ordersOf(widget.event.id)),
    );
  }

  Widget _buildBody(BuildContext context, List<Order> orders) {
    final rows = _rows(orders);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: Column(
        children: [
          OrderHeader(
            event: widget.event,
            orders: orders,
            filter: _filter,
            onFilter: (s) => setState(() => _filter = s),
            onQuery: (q) => setState(() => _query = q),
          ),
          Expanded(
            child: Stack(
              children: [
                if (orders.isEmpty)
                  const _Empty(
                    'Belum ada titipan',
                    'Ketuk tombol oranye untuk mencatat pesanan pertama di event ini.',
                  )
                else if (rows.isEmpty)
                  const _Empty(
                    'Nggak ketemu',
                    'Coba kata kunci atau filter lain.',
                  )
                else
                  ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      AppSpace.listH,
                      AppSpace.x5,
                      AppSpace.listH,
                      AppSpace.listBottom + bottomInset,
                    ),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpace.listGap),
                    itemBuilder: (_, i) =>
                        OrderTag(key: ValueKey(rows[i].id), order: rows[i]),
                  ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: OrderTabBar(current: OrderTab.orders),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.title, this.body);
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 60),
      child: Align(
        alignment: Alignment.topCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: ui(16, weight: FontWeight.w700, height: 1.5),
            ),
            const SizedBox(height: AppSpace.x2),
            Text(
              body,
              textAlign: TextAlign.center,
              style: ui(14, color: AppColors.ink2, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
