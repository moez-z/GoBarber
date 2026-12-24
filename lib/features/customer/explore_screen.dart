import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/features/customer/shop_detail_screen.dart';
import 'package:gobarber/features/customer/customer_shop_map.dart';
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
  bool mapView = true;

  void _openShop(Shop shop) => Navigator.push(
      context,
      MaterialPageRoute<void>(
          builder: (_) => ShopDetailScreen(shopId: shop.id)));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final marketplace = context.watch<ShopProvider>();
    final user = context.watch<AuthProvider>().user;
    final q = query.trim().toLowerCase();
    final shops = marketplace.shops
        .where((shop) => '${shop.name} ${shop.city} ${shop.address ?? ''}'
            .toLowerCase()
            .contains(q))
        .toList();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 112),
        children: [
          if (user != null)
            Text(l.hello(user.name.split(' ').first).toUpperCase(),
                style: GbCustomerText.label(context)),
          Text(l.findShops, style: GbCustomerText.page(context)),
          const SizedBox(height: 16),
          GbSearchField(
              onChanged: (value) => setState(() => query = value),
              hintText: l.searchShopsHint),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            ChoiceChip(
              avatar: const Icon(Icons.map_outlined, size: 18),
              label: Text(l.shopMapTab),
              selected: mapView,
              onSelected: (_) => setState(() => mapView = true),
            ),
            ChoiceChip(
              avatar: const Icon(Icons.list_alt, size: 18),
              label: Text(l.shopListTab),
              selected: !mapView,
              onSelected: (_) => setState(() => mapView = false),
            ),
          ]),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
                child: Text(l.chooseShopTitle,
                    style: GbCustomerText.section(context))),
            Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: '${shops.length}',
                      style: GoBarberTypography.monoSm()
                          .copyWith(color: scheme.onSurfaceVariant)),
                  TextSpan(text: ' ${l.salonsLabel}'),
                ]),
                style: GbCustomerText.muted(context))
          ]),
          const SizedBox(height: 12),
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
          else if (mapView)
            CustomerShopMap(shops: shops, onOpen: _openShop)
          else
            for (var i = 0; i < shops.length; i++)
              _shopCard(context, shops[i], i == 0),
        ]);
  }

  Widget _shopCard(BuildContext context, Shop shop, bool primary) =>
      GbSalonCard(
        name: shop.name, subtitle: shop.city, action: context.l10n.view,
        primary: primary,
        // TODO(redesign): the public shop model has no photo, rating or barber count.
        onTap: () => _openShop(shop),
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
