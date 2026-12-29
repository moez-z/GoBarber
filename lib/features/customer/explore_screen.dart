import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/format/money.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/features/customer/barber_profile_screen.dart';
import 'package:gobarber/features/customer/shop_detail_screen.dart';
import 'package:gobarber/features/customer/customer_shop_map.dart';
import 'package:gobarber/features/profile/profile_screen.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/shop.dart';
import 'package:gobarber/providers/appointment_provider.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/catalog_provider.dart';
import 'package:gobarber/providers/shop_provider.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreState();
}

class _ExploreState extends State<ExploreScreen> {
  String query = '';
  bool _showMap = false;
  bool _touchingMap = false;
  final Map<String, Future<String?>> _photoUrls = {};

  Future<String?> _photoUrl(String userId) {
    if (userId.isEmpty) return Future.value(null);
    return _photoUrls.putIfAbsent(
        userId, () => context.read<UserProfileRepository>().photoUrl(userId));
  }

  void _openShop(Shop shop) => Navigator.push(
      context,
      MaterialPageRoute<void>(
          builder: (_) => ShopDetailScreen(shopId: shop.id)));

  Future<void> _openProfile(String? userId) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
    if (userId != null) _photoUrls.remove(userId);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final marketplace = context.watch<ShopProvider>();
    final user = context.watch<AuthProvider>().user;
    final appointments = context.watch<AppointmentProvider>();
    final catalog = context.watch<CatalogProvider>();
    final q = query.trim().toLowerCase();
    final shops = marketplace.shops
        .where((shop) => '${shop.name} ${shop.city} ${shop.address ?? ''}'
            .toLowerCase()
            .contains(q))
        .toList();

    final pastBooking = user == null || !appointments.loaded
        ? null
        : (appointments.forCustomer(user.id)
              ..removeWhere((a) =>
                  a.status != Status.completed &&
                  a.status != Status.cancelled &&
                  a.status != Status.rejected))
            .lastOrNull;
    final barber =
        pastBooking == null ? null : catalog.barberById(pastBooking.barberId);
    return ListView(
        physics: _showMap && _touchingMap
            ? const NeverScrollableScrollPhysics()
            : null,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            child: Row(children: [
              const GbLogo(size: 36),
              const Spacer(),
              FutureBuilder<String?>(
                  future: _photoUrl(user?.id ?? ''),
                  builder: (context, snapshot) => GbAvatar(
                        initials: (user?.name.isNotEmpty ?? false)
                            ? user!.name[0].toUpperCase()
                            : '?',
                        image: snapshot.data == null
                            ? null
                            : NetworkImage(snapshot.data!),
                        onTap: () => _openProfile(user?.id),
                        size: 40,
                      )),
            ]),
          ),
          Text.rich(
            TextSpan(children: [
              TextSpan(text: l.exploreHeadlineStart),
              TextSpan(
                  text: l.exploreHeadlineEnd,
                  style:
                      TextStyle(color: Theme.of(context).colorScheme.tertiary)),
            ]),
            style: Theme.of(context).textTheme.displayMedium,
          ),
          const SizedBox(height: 14),
          GbSearchField(
              onChanged: (value) => setState(() => query = value),
              hintText: l.exploreSearchHint),
          if (pastBooking != null && barber != null) ...[
            const SizedBox(height: 20),
            Text(l.quickRebook, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            GbCard(
              onTap: () => openBarberProfile(context, barber),
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                GbAvatar(
                    initials: pastBooking.barberName.isEmpty
                        ? '?'
                        : pastBooking.barberName[0],
                    image: barber.photoUrl == null
                        ? null
                        : NetworkImage(barber.photoUrl!),
                    size: 48),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(pastBooking.barberName,
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(
                          '${pastBooking.displayServiceName} • ${l.minutesShort(pastBooking.minutes)}',
                          style: GbCustomerText.muted(context)),
                      Text(formatTnd(pastBooking.priceMillimes, l.localeName),
                          style: GoBarberTypography.monoSm().copyWith(
                              color: Theme.of(context).colorScheme.tertiary)),
                    ])),
                GbActionPill(
                    label: l.rebook,
                    primary: true,
                    compact: true,
                    onPressed: () => openBarberProfile(context, barber)),
              ]),
            ),
          ],
          const SizedBox(height: 24),
          Row(children: [
            Expanded(
                child: Text(l.salonsNearby,
                    style: Theme.of(context).textTheme.titleMedium)),
            Text('${shops.length}',
                style: GoBarberTypography.monoSm().copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final map in [true, false])
              ChoiceChip(
                  showCheckmark: false,
                  selected: _showMap == map,
                  selectedColor: Theme.of(context).colorScheme.primary,
                  labelStyle: TextStyle(
                      color: _showMap == map
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context).colorScheme.onSurface),
                  label: Text(map ? l.mapOnMap : l.mapNearby),
                  onSelected: (_) => setState(() {
                        _showMap = map;
                        _touchingMap = false;
                      })),
          ]),
          const SizedBox(height: 8),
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
            SalonMapView(
                shops: shops,
                nearby: !_showMap,
                cardBuilder: (shop, subtitle) =>
                    _shopCard(context, shop, subtitle),
                onMapTouch: (touching) =>
                    setState(() => _touchingMap = touching)),
        ]);
  }

  Widget _shopCard(BuildContext context, Shop shop, String subtitle) =>
      GbSalonCard(
        name: shop.name,
        subtitle: subtitle,
        action: context.l10n.view,
        image:
            shop.photoUrls.isEmpty ? null : NetworkImage(shop.photoUrls.first),
        rating: shop.reviews == 0
            ? null
            : context.l10n.rating(shop.rating.toStringAsFixed(1), shop.reviews),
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
