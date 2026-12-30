import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/notifications/app_notifier.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/features/customer/barber_profile_screen.dart';
import 'package:gobarber/features/customer/shop_detail_screen.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/shop.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/providers/catalog_provider.dart';

/// Web Mercator cannot display the poles. Incomplete locations stay in the list.
LatLng? shopMapPoint(Shop shop) {
  final lat = shop.latitude, lon = shop.longitude;
  if (lat == null ||
      lon == null ||
      !lat.isFinite ||
      !lon.isFinite ||
      lat.abs() > 85.05112878 ||
      lon.abs() > 180) {
    return null;
  }
  return LatLng(lat, lon);
}

/// Bounds around the customer and every located shop.
/// Null when all those points are the same, since there is no area to fit.
LatLngBounds? shopMapBounds(LatLng customer, List<Shop> shops) {
  final points = [
    customer,
    for (final shop in shops)
      if (shopMapPoint(shop) case final point?) point,
  ];
  if (points.toSet().length < 2) return null;
  return LatLngBounds.fromPoints(points);
}

const _tunis = LatLng(36.8065, 10.1815);

/// Salons shown inside the explore screen, either on a map or nearest first.
class SalonMapView extends StatefulWidget {
  const SalonMapView({
    super.key,
    required this.shops,
    required this.nearby,
    required this.cardBuilder,
    required this.onMapTouch,
  });
  final List<Shop> shops;
  final bool nearby;
  final Widget Function(Shop shop, String subtitle) cardBuilder;

  /// True while a finger is on the map, so the page can stop scrolling.
  final ValueChanged<bool> onMapTouch;

  @override
  State<SalonMapView> createState() => _SalonMapViewState();
}

class _SalonMapViewState extends State<SalonMapView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final _controller = MapController();
  bool _ready = false;
  bool _locating = true;
  bool _serviceOff = false;
  bool _denied = false;
  LatLng? _me;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _locate();
  }

  @override
  void didUpdateWidget(SalonMapView old) {
    super.didUpdateWidget(old);
    // The map is rebuilt after a switch, so wait for it to be ready again.
    if (old.nearby != widget.nearby) _ready = false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _serviceOff = false;
      _denied = false;
    });
    LatLng? point;
    var serviceOff = false;
    var denied = false;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        serviceOff = true;
      } else {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          denied = true;
        } else {
          Position? position;
          try {
            position = await Geolocator.getCurrentPosition(
                locationSettings: const LocationSettings(
                    accuracy: LocationAccuracy.medium,
                    timeLimit: Duration(seconds: 10)));
          } catch (_) {
            position = await Geolocator.getLastKnownPosition();
          }
          if (position != null) {
            point = LatLng(position.latitude, position.longitude);
          }
        }
      }
    } catch (_) {
      // The map stays usable without a position.
    }
    if (!mounted) return;
    setState(() {
      _locating = false;
      _serviceOff = serviceOff;
      _denied = denied;
      _me = point ?? _me;
      _selectedId = null;
    });
    if (point != null && _ready) _controller.move(point, 13);
  }

  Future<void> _openSettings() => _serviceOff
      ? Geolocator.openLocationSettings()
      : Geolocator.openAppSettings();

  double? _distance(Shop shop) {
    final me = _me, point = shopMapPoint(shop);
    if (me == null || point == null) return null;
    return const Distance().as(LengthUnit.Meter, me, point) / 1000;
  }

  String _subtitle(Shop shop) {
    final distance = _distance(shop);
    return [
      shop.address?.isNotEmpty == true ? shop.address! : shop.city,
      if (distance != null) '${distance.toStringAsFixed(1)} km',
    ].join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l = context.l10n;
    // Nearest first; shops without a map position go last.
    final shops = [...widget.shops]..sort((a, b) =>
        (_distance(a) ?? double.infinity)
            .compareTo(_distance(b) ?? double.infinity));
    final located = shops.where((s) => shopMapPoint(s) != null).toList();
    final selected = located.where((s) => s.id == _selectedId).firstOrNull ??
        located.firstOrNull;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_serviceOff || _denied) ...[
        Text(l.mapLocationOff,
            style: GbCustomerText.muted(context, body: true)),
        Wrap(children: [
          // Browsers can't open the system or app settings.
          if (!kIsWeb)
            TextButton(onPressed: _openSettings, child: Text(l.mapSettings)),
          TextButton(onPressed: _locate, child: Text(l.retry)),
        ]),
      ],
      if (_locating && !widget.nearby) ...[
        const LinearProgressIndicator(),
        const SizedBox(height: 8),
      ],
      if (widget.nearby)
        for (final shop in shops) ...[
          widget.cardBuilder(shop, _subtitle(shop)),
          const SizedBox(height: 12),
        ]
      else
        Listener(
          onPointerDown: (_) => widget.onMapTouch(true),
          onPointerUp: (_) => widget.onMapTouch(false),
          onPointerCancel: (_) => widget.onMapTouch(false),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child:
                SizedBox(height: 360, child: _map(context, located, selected)),
          ),
        ),
      if (!widget.nearby && selected != null) ...[
        const SizedBox(height: 12),
        // Keyed by shop so that each salon loads its own barbers.
        _MapSalonCard(
            key: ValueKey(selected.id),
            shop: selected,
            subtitle: _subtitle(selected)),
      ],
    ]);
  }

  Widget _map(BuildContext context, List<Shop> located, Shop? selected) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Stack(fit: StackFit.expand, children: [
      FlutterMap(
        mapController: _controller,
        options: MapOptions(
          initialCenter:
              _me ?? (selected == null ? _tunis : shopMapPoint(selected)!),
          initialZoom: 13,
          onMapReady: () => _ready = true,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'tn.gobarber.app',
          ),
          MarkerLayer(markers: [
            for (final shop in located)
              Marker(
                point: shopMapPoint(shop)!,
                width: 44,
                height: 44,
                child: Semantics(
                  label: shop.name,
                  button: true,
                  selected: shop.id == selected?.id,
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedId = shop.id),
                    child: CircleAvatar(
                        backgroundColor: shop.id == selected?.id
                            ? scheme.primary
                            : scheme.onSurface,
                        child: Icon(Icons.content_cut,
                            size: 20, color: scheme.surface)),
                  ),
                ),
              ),
            if (_me != null)
              Marker(
                point: _me!,
                width: 52,
                height: 52,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: Color(0x40F59E0B)),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFF59E0B),
                            border: Border.fromBorderSide(
                                BorderSide(color: Colors.white, width: 3))),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
          ExpandableAttributionLayer(
            alignment: Alignment.bottomLeft,
            initialExpansionDuration: null,
            forceInitialExpansionDurationElapse: false,
            expandedBuilder: (_) => const Text('© OpenStreetMap contributors'),
          ),
        ],
      ),
      if (selected != null && _me != null && (_distance(selected) ?? 99) < 5)
        PositionedDirectional(
          top: 18,
          start: 12,
          end: 72,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: _Pill(
              color: scheme.surface,
              textColor: scheme.onSurface,
              icon: Icons.circle,
              iconColor: const Color(0xFF1E4D3B),
              label: '${selected.city} • ${l.mapNearby}',
            ),
          ),
        ),
      PositionedDirectional(
        top: 12,
        end: 12,
        child: GbIconButton(
          icon: Icons.my_location,
          tooltip: l.mapMyPosition,
          onPressed: () {
            if (_locating) return;
            _locate();
          },
        ),
      ),
    ]);
  }
}

/// The salon picked on the map, with its barbers so the customer can book directly.
class _MapSalonCard extends StatefulWidget {
  const _MapSalonCard({super.key, required this.shop, required this.subtitle});
  final Shop shop;
  final String subtitle;

  @override
  State<_MapSalonCard> createState() => _MapSalonCardState();
}

class _MapSalonCardState extends State<_MapSalonCard> {
  late Future<List<Barber>> _barbers = _load();
  bool _opening = false;

  Future<List<Barber>> _load() async {
    final all =
        await context.read<CatalogRepository>().barbers(shopId: widget.shop.id);
    return all
        .where((b) => b.shopId == widget.shop.id && b.active)
        .toList(growable: false);
  }

  Future<void> _book(Barber barber) async {
    if (_opening) return;
    setState(() => _opening = true);
    // The booking screen reads this salon's services from the catalog.
    final catalog = context.read<CatalogProvider>();
    await catalog.load(shopId: widget.shop.id);
    if (!mounted) return;
    setState(() => _opening = false);
    final error = catalog.error;
    if (error != null) {
      AppNotifier.error(errorText(context.l10n, error));
      return;
    }
    openBarberProfile(context, barber);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return GbCard(
      salon: true,
      surfaceColor: const Color(0xFFDCE9D8),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child:
                  Text(widget.shop.name, style: GbCustomerText.name(context))),
          if (widget.shop.reviews > 0)
            _Pill(
              color: const Color(0xFFFFF4E6),
              textColor: const Color(0xFF4A2810),
              icon: Icons.star,
              label: widget.shop.rating.toStringAsFixed(1),
            ),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          Icon(Icons.location_on_outlined,
              size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Expanded(
              child: Text(widget.subtitle,
                  style: GbCustomerText.muted(context, body: true))),
        ]),
        const SizedBox(height: 12),
        Divider(height: 1, color: theme.colorScheme.outlineVariant),
        const SizedBox(height: 12),
        Text(l.barbers, style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        FutureBuilder<List<Barber>>(
          future: _barbers,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done || _opening) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) {
              return TextButton(
                  onPressed: () => setState(() {
                        _barbers = _load();
                      }),
                  child: Text(l.retry));
            }
            final barbers = snapshot.data!;
            if (barbers.isEmpty) {
              return Text(l.noActiveBarbers,
                  style: GbCustomerText.muted(context, body: true));
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final barber in barbers)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _book(barber),
                      child: SizedBox(
                        width: 80,
                        child: Column(children: [
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: theme.colorScheme.outlineVariant,
                                  width: 2),
                            ),
                            child: GbAvatar(
                                initials: barber.name.isEmpty
                                    ? '?'
                                    : barber.name[0].toUpperCase(),
                                image: barber.photoUrl == null
                                    ? null
                                    : NetworkImage(barber.photoUrl!),
                                size: 56),
                          ),
                          const SizedBox(height: 6),
                          Text(barber.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall),
                        ]),
                      ),
                    ),
                  ),
              ]),
            );
          },
        ),
        const SizedBox(height: 16),
        GbPillButton(
            label: l.shopMapOpenShop,
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => ShopDetailScreen(shopId: widget.shop.id)))),
      ]),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(
      {required this.color,
      required this.textColor,
      required this.icon,
      required this.label,
      this.iconColor});
  final Color color, textColor;
  final Color? iconColor;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(9999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon,
              size: icon == Icons.circle ? 8 : 14,
              color: iconColor ?? textColor),
          const SizedBox(width: 6),
          Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: textColor))),
        ]),
      );
}
