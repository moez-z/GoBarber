import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/format/money.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/features/customer/barber_profile_screen.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/service.dart';
import 'package:gobarber/models/shop.dart';
import 'package:gobarber/providers/catalog_provider.dart';
import 'package:gobarber/providers/shop_provider.dart';

class ShopDetailScreen extends StatefulWidget {
  const ShopDetailScreen({super.key, required this.shopId});
  final String shopId;
  @override
  State<ShopDetailScreen> createState() => _ShopDetailScreenState();
}

class _ShopDetailScreenState extends State<ShopDetailScreen> {
  Shop? _shop;
  bool _loading = true;
  ErrorCode? _error;
  final _barbersKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final shop = await context.read<ShopProvider>().activeShop(widget.shopId);
      if (!mounted) return;
      if (shop == null) {
        setState(() {
          _shop = null;
          _loading = false;
        });
        return;
      }
      await context.read<CatalogProvider>().load(shopId: shop.id);
      if (!mounted) return;
      final error = context.read<CatalogProvider>().error;
      setState(() {
        _shop = shop;
        _error = error;
        _loading = false;
      });
    } on AppException catch (e) {
      if (mounted)
        setState(() {
          _error = e.code;
          _loading = false;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          _error = ErrorCode.unknown;
          _loading = false;
        });
    }
  }

  void _showBarbers(List<Barber> barbers) {
    if (barbers.length == 1) {
      openBarberProfile(context, barbers.first);
      return;
    }
    final target = _barbersKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(target,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          alignment: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final catalog = context.watch<CatalogProvider>();
    final shop = _shop;
    final barbers =
        catalog.barbers.where((b) => b.shopId == shop?.id && b.active).toList();
    return GbScaffold(
      appBar: GbSubAppBar(title: shop?.name ?? l.shopDetails),
      bottomNavigationBar: !_loading && _error == null && shop != null
          ? GbBottomActionBar(
              label: l.bookAppointment,
              onPressed:
                  barbers.isNotEmpty ? () => _showBarbers(barbers) : null)
          : null,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _message(errorText(l, _error!))
              : shop == null
                  ? _message(l.shopUnavailable)
                  : _content(shop, catalog.servicesForShop(shop.id), barbers),
    );
  }

  Widget _content(Shop shop, List<Service> services, List<Barber> barbers) {
    final l = context.l10n;
    final s = Theme.of(context).colorScheme;
    return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 112),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // TODO(redesign): public shop data has no photo, opening hours or review count.
          const GbSalonCover(detail: true),
          const SizedBox(height: 16),
          Text(shop.name, style: GbCustomerText.name(context)),
          Text(shop.city, style: GbCustomerText.muted(context)),
          if (shop.address?.isNotEmpty == true) ...[
            const SizedBox(height: 4),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.location_on_outlined,
                  size: 18, color: s.onSurfaceVariant),
              const SizedBox(width: 4),
              Expanded(
                  child: Text(shop.address!,
                      style: GbCustomerText.muted(context))),
            ]),
          ],
          if (shop.description?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(shop.description!,
                style: GbCustomerText.muted(context, body: true)),
          ],
          const SizedBox(height: 24),
          Text(l.services, style: GbCustomerText.section(context)),
          const SizedBox(height: 12),
          if (services.isEmpty)
            Text(l.noActiveServices, style: GbCustomerText.muted(context)),
          // TODO(redesign): service popularity is not available in the catalog.
          for (final service in services)
            GbCard(
                compact: true,
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(service.name,
                            style: GbCustomerText.section(context)),
                        Text(l.minutesShort(service.minutes),
                            style: GbCustomerText.muted(context)),
                      ])),
                  Text(formatTnd(service.priceMillimes, l.localeName),
                      style: GoBarberTypography.monoMd().copyWith(
                          color: s.onSurface, fontWeight: FontWeight.w700)),
                ])),
          const SizedBox(height: 12),
          Text(l.barbers,
              key: _barbersKey, style: GbCustomerText.section(context)),
          const SizedBox(height: 12),
          if (barbers.isEmpty)
            Text(l.noActiveBarbers, style: GbCustomerText.muted(context)),
          for (var i = 0; i < barbers.length; i++)
            GbCard(
                compact: true,
                onTap: () => openBarberProfile(context, barbers[i]),
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Expanded(
                    child: Row(children: [
                      GbAvatar(
                          soft: true,
                          initials: barbers[i].name.isEmpty
                              ? '?'
                              : barbers[i].name[0],
                          size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(barbers[i].name,
                                style: GbCustomerText.section(context)),
                            Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(barbers[i].specialty,
                                      style: GbCustomerText.muted(context)),
                                  if (barbers[i].reviews > 0) ...[
                                    Text(' • ',
                                        style: GbCustomerText.muted(context)),
                                    Text(
                                        '${barbers[i].rating.toStringAsFixed(1)} ★',
                                        style: GoBarberTypography.monoSm()
                                            .copyWith(
                                                color: s.onSurfaceVariant)),
                                  ],
                                ]),
                          ])),
                    ]),
                  ),
                  GbActionPill(
                      label: l.reserve,
                      compact: true,
                      primary: i == 0,
                      onPressed: () => openBarberProfile(context, barbers[i])),
                ])),
        ]));
  }

  Widget _message(String message) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(message, textAlign: TextAlign.center),
            TextButton(onPressed: _load, child: Text(context.l10n.retry))
          ])));
}
