import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/widgets/ui.dart';
import 'package:gobarber/features/customer/shop_detail_screen.dart';
import 'package:gobarber/models/shop.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/shop_provider.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreState();
}

class _ExploreState extends State<ExploreScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final marketplace = context.watch<ShopProvider>();
    final user = context.watch<AuthProvider>().user;
    final q = query.trim().toLowerCase();
    final shops = marketplace.shops
        .where((shop) => '${shop.name} ${shop.city}'.toLowerCase().contains(q))
        .toList();

    return ListView(padding: const EdgeInsets.all(16), children: [
      if (user != null)
        Text(l.hello(user.name.split(' ').first).toUpperCase(),
            style: const TextStyle(
                color: C.amberHi, fontSize: 12, fontWeight: FontWeight.w600)),
      Text(l.findShops,
          style: const TextStyle(
              fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -.8)),
      const SizedBox(height: 16),
      TextField(
        onChanged: (value) => setState(() => query = value),
        decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search), hintText: l.searchShopsHint),
      ),
      const SizedBox(height: 20),
      if (marketplace.loading && !marketplace.loaded)
        const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()))
      else if (marketplace.error != null)
        _MessageState(
            text: errorText(l, marketplace.error!),
            action: l.retry,
            onPressed: marketplace.load)
      else if (shops.isEmpty)
        Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: Text(l.noShops, style: muted)))
      else
        for (final shop in shops) _shopCard(context, shop),
    ]);
  }

  Widget _shopCard(BuildContext context, Shop shop) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: box(
            Row(children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: C.el,
                child: Text(shop.name.isEmpty ? '?' : shop.name[0],
                    style: const TextStyle(
                        color: C.amberHi, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(shop.name,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Row(children: [
                        const Icon(Icons.location_on_outlined,
                            size: 16, color: C.muted),
                        const SizedBox(width: 4),
                        Expanded(child: Text(shop.city, style: muted))
                      ]),
                      if (shop.description?.isNotEmpty == true) ...[
                        const SizedBox(height: 6),
                        Text(shop.description!,
                            style: muted,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ]),
              ),
              const SizedBox(width: 8),
              Icon(chevronForward(context), color: C.muted),
            ]),
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => ShopDetailScreen(shopId: shop.id))),
          ),
        ),
      );
}

class _MessageState extends StatelessWidget {
  const _MessageState(
      {required this.text, required this.action, required this.onPressed});
  final String text;
  final String action;
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Text(text, textAlign: TextAlign.center, style: muted),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onPressed, child: Text(action)),
        ]),
      );
}
