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
  int _selectedPhotoIndex = 0;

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
        if (_selectedPhotoIndex >= shop.photoUrls.length) {
          _selectedPhotoIndex = 0;
        }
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
      appBar: null,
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
    final theme = Theme.of(context);
    return CustomScrollView(slivers: [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Row(children: [
            GbIconButton(
                size: 40,
                icon: Directionality.of(context) == TextDirection.rtl
                    ? Icons.arrow_forward
                    : Icons.arrow_back,
                onPressed: () => Navigator.maybePop(context)),
            const SizedBox(width: 12),
            Expanded(
                child: Text(shop.name.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700, letterSpacing: 1))),
            const SizedBox(width: 52),
          ]),
        ),
      ),
      SliverToBoxAdapter(
        child: AspectRatio(
          aspectRatio: 1.34,
          child: ClipRRect(
            child: Stack(fit: StackFit.expand, children: [
              if (shop.photoUrls.isNotEmpty)
                Image.network(
                  shop.photoUrls[_selectedPhotoIndex],
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => ColoredBox(
                      color: theme.colorScheme.surfaceContainerLow,
                      child: Icon(Icons.storefront_outlined,
                          size: 52, color: theme.colorScheme.onSurfaceVariant)),
                )
              else
                ColoredBox(
                    color: theme.colorScheme.surfaceContainerLow,
                    child: Icon(Icons.storefront_outlined,
                        size: 52, color: theme.colorScheme.onSurfaceVariant)),
              Align(
                  alignment: Alignment.bottomCenter,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                          theme.colorScheme.onSurface.withValues(alpha: 0),
                          theme.colorScheme.onSurface.withValues(alpha: .72),
                        ])),
                    child: SizedBox(
                      width: double.infinity,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 48, 16, 14),
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(shop.name,
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(
                                          color: theme.colorScheme.surface)),
                              Text(
                                  shop.address?.isNotEmpty == true
                                      ? '${shop.address}, ${shop.city}'
                                      : shop.city,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.surface
                                          .withValues(alpha: .9))),
                            ]),
                      ),
                    ),
                  )),
            ]),
          ),
        ),
      ),
      if (shop.photoUrls.length > 1)
        SliverToBoxAdapter(
          child: SizedBox(
            height: 76,
            child: ListView.separated(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 0),
              scrollDirection: Axis.horizontal,
              itemCount: shop.photoUrls.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) => InkWell(
                onTap: () => setState(() => _selectedPhotoIndex = index),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 76,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: index == _selectedPhotoIndex
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outlineVariant,
                      width: index == _selectedPhotoIndex ? 2 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.network(
                    shop.photoUrls[index],
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => ColoredBox(
                      color: theme.colorScheme.surfaceContainerLow,
                      child: Icon(Icons.storefront_outlined,
                          color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 112),
        sliver: SliverList.list(children: [
          if (shop.description?.isNotEmpty == true) ...[
            const SizedBox(height: 16),
            Text(shop.description!,
                style: GbCustomerText.muted(context, body: true)),
          ],
          const SizedBox(height: 20),
          const SizedBox(height: 20),
          Text(l.barbers, key: _barbersKey, style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          if (barbers.isEmpty)
            Text(l.noActiveBarbers, style: GbCustomerText.muted(context)),
          if (barbers.isNotEmpty)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: barbers.length,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 210,
                mainAxisExtent: 172,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemBuilder: (context, index) {
                final barber = barbers[index];
                return GbCard(
                  surfaceColor: s.surfaceContainerLow,
                  padding: const EdgeInsets.all(12),
                  onTap: () => openBarberProfile(context, barber),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GbAvatar(
                          soft: true,
                          initials: barber.name.isEmpty ? '?' : barber.name[0],
                          size: 48,
                          image: barber.photoUrl == null
                              ? null
                              : NetworkImage(barber.photoUrl!)),
                      const SizedBox(height: 8),
                      Text(barber.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall),
                      Text(barber.specialty,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GbCustomerText.muted(context)),
                      const SizedBox(height: 8),
                      GbActionPill(
                          label: l.reserve,
                          compact: true,
                          primary: true,
                          onPressed: () => openBarberProfile(context, barber)),
                    ],
                  ),
                );
              },
            ),
          const SizedBox(height: 20),
          Text(l.tariffs, style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          if (services.isEmpty)
            Text(l.noActiveServices, style: GbCustomerText.muted(context)),
          if (services.isNotEmpty)
            GbCard(
              surfaceColor: s.surfaceContainerLow,
              padding: EdgeInsets.zero,
              child: Column(children: [
                for (var i = 0; i < services.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: s.outlineVariant),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    child: Row(children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(services[i].name,
                                style: theme.textTheme.titleSmall),
                            Text(l.minutesShort(services[i].minutes),
                                style: GoBarberTypography.monoSm()
                                    .copyWith(color: s.onSurfaceVariant)),
                          ])),
                      Text(formatTnd(services[i].priceMillimes, l.localeName),
                          style: GoBarberTypography.monoMd()
                              .copyWith(color: s.tertiary)),
                    ]),
                  ),
                ],
              ]),
            ),
        ]),
      ),
    ]);
  }

  Widget _message(String message) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(message, textAlign: TextAlign.center),
            TextButton(onPressed: _load, child: Text(context.l10n.retry))
          ])));
}
