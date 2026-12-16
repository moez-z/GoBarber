import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/config/app_config.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/format/money.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/widgets/ui.dart';
import 'package:gobarber/features/customer/book_screen.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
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
      final catalogError = context.read<CatalogProvider>().error;
      setState(() {
        _shop = shop;
        _error = catalogError;
        _loading = false;
      });
    } on AppException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.code;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = ErrorCode.unknown;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final catalog = context.watch<CatalogProvider>();
    final shop = _shop;
    return Scaffold(
      appBar: AppBar(title: Text(shop?.name ?? l.shopDetails)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _stateMessage(errorText(l, _error!), l.retry, _load)
              : shop == null
                  ? _stateMessage(l.shopUnavailable, l.retry, _load)
                  : _content(
                      shop,
                      catalog.servicesForShop(shop.id),
                      catalog.barbers
                          .where((barber) =>
                              barber.shopId == shop.id && barber.active)
                          .toList()),
    );
  }

  Widget _content(Shop shop, List<Service> services, List<Barber> barbers) {
    final l = context.l10n;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  box(Row(children: [
                    CircleAvatar(
                        radius: 30,
                        backgroundColor: C.el,
                        child: Text(shop.name.isEmpty ? '?' : shop.name[0],
                            style: const TextStyle(
                                color: C.amberHi, fontSize: 22))),
                    const SizedBox(width: 14),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(shop.name,
                              style: const TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text(shop.city, style: muted),
                        ])),
                  ])),
                  box(Text(
                      shop.description?.isNotEmpty == true
                          ? shop.description!
                          : l.shopDescriptionUnavailable,
                      style: muted)),
                  Text(l.services,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  if (services.isEmpty)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(l.noActiveServices, style: muted)),
                  for (final service in services)
                    box(Row(children: [
                      const Icon(Icons.content_cut, color: C.amberHi),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(service.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            Text(l.minutesShort(service.minutes), style: muted),
                            if (service.desc.isNotEmpty)
                              Text(service.desc, style: muted),
                          ])),
                      Text(formatTnd(service.priceMillimes, l.localeName),
                          style: const TextStyle(
                              color: C.amberHi, fontWeight: FontWeight.w700)),
                    ])),
                  const SizedBox(height: 8),
                  Text(l.barbers,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  if (barbers.isEmpty)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(l.noActiveBarbers, style: muted)),
                  for (final barber in barbers)
                    box(Column(children: [
                      Row(children: [
                        avatar(barber.name),
                        const SizedBox(width: 12),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(barber.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              if (barber.specialty.isNotEmpty)
                                Text(barber.specialty, style: muted),
                            ])),
                      ]),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed:
                              AppConfig.useMockData || barber.userId.isNotEmpty
                                  ? () => openBooking(context, barber)
                                  : null,
                          icon: const Icon(Icons.event_available),
                          label: Text(
                              !AppConfig.useMockData && barber.userId.isEmpty
                                  ? l.bookingUnavailable
                                  : l.bookAppointment),
                        ),
                      ),
                    ])),
                ],
              ))),
    ]);
  }

  Widget _stateMessage(
          String message, String action, Future<void> Function() onPressed) =>
      Center(
        child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(message, textAlign: TextAlign.center, style: muted),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onPressed, child: Text(action)),
            ])),
      );
}
