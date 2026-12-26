import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/models/shop.dart';
import 'package:latlong2/latlong.dart';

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

class CustomerShopMap extends StatefulWidget {
  const CustomerShopMap({super.key, required this.shops, required this.onOpen});
  final List<Shop> shops;
  final ValueChanged<Shop> onOpen;

  @override
  State<CustomerShopMap> createState() => _CustomerShopMapState();
}

class _CustomerShopMapState extends State<CustomerShopMap> {
  String? selectedId;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final located = widget.shops.where((s) => shopMapPoint(s) != null).toList();
    final unlocated =
        widget.shops.where((s) => shopMapPoint(s) == null).toList();
    final selected = located.where((s) => s.id == selectedId).firstOrNull ??
        (located.isEmpty ? null : located.first);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (selected != null) ...[
        _ShopMapCanvas(
          key: ValueKey(located
              .map((s) => '${s.id}:${s.latitude}:${s.longitude}')
              .join('|')),
          shops: located,
          selectedId: selected.id,
          onSelected: (id) => setState(() => selectedId = id),
        ),
        const SizedBox(height: 12),
        GbCard(
          salon: true,
          padding: const EdgeInsets.all(20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(selected.name, style: GbCustomerText.name(context)),
            const SizedBox(height: 4),
            Text(
                selected.address?.isNotEmpty == true
                    ? selected.address!
                    : selected.city,
                style: GbCustomerText.muted(context, body: true)),
            const SizedBox(height: 16),
            GbPillButton(
                label: l.shopMapOpenShop,
                onPressed: () => widget.onOpen(selected)),
          ]),
        ),
      ],
      if (unlocated.isNotEmpty) ...[
        Text(located.isEmpty ? l.shopMapNoLocations : l.shopMapUnlocated,
            style: GbCustomerText.muted(context, body: true)),
        const SizedBox(height: 12),
        for (final shop in unlocated)
          GbSalonCard(
              name: shop.name,
              subtitle: shop.city,
              action: l.view,
              image: shop.photoUrls.isEmpty
                  ? null
                  : NetworkImage(shop.photoUrls.first),
              onTap: () => widget.onOpen(shop)),
      ],
    ]);
  }
}

class _ShopMapCanvas extends StatefulWidget {
  const _ShopMapCanvas(
      {super.key,
      required this.shops,
      required this.selectedId,
      required this.onSelected});
  final List<Shop> shops;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  State<_ShopMapCanvas> createState() => _ShopMapCanvasState();
}

class _ShopMapCanvasState extends State<_ShopMapCanvas> {
  final _controller = MapController();
  bool _ready = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final points = widget.shops.map((s) => shopMapPoint(s)!).toList();
    final distinct = points.toSet().length > 1;
    final fit = distinct
        ? CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(points),
            padding: const EdgeInsets.all(48),
            maxZoom: 15,
          )
        : null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 320,
        child: Stack(fit: StackFit.expand, children: [
          FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: points.first,
              initialZoom: 14,
              initialCameraFit: fit,
              onMapReady: () => _ready = true,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'tn.gobarber.app',
              ),
              MarkerLayer(markers: [
                for (final shop in widget.shops)
                  Marker(
                    point: shopMapPoint(shop)!,
                    width: 44,
                    height: 44,
                    child: Semantics(
                      label: shop.name,
                      button: true,
                      selected: shop.id == widget.selectedId,
                      child: GestureDetector(
                        onTap: () => widget.onSelected(shop.id),
                        child: Icon(Icons.location_on,
                            size: 42,
                            color: shop.id == widget.selectedId
                                ? scheme.primary
                                : scheme.onSurfaceVariant),
                      ),
                    ),
                  ),
              ]),
              ExpandableAttributionLayer(
                initialExpansionDuration: null,
                forceInitialExpansionDurationElapse: false,
                expandedBuilder: (_) =>
                    const Text('© OpenStreetMap contributors'),
              ),
            ],
          ),
          PositionedDirectional(
            top: 12,
            end: 12,
            child: GbIconButton(
              icon: Icons.center_focus_strong,
              tooltip: context.l10n.shopMapFitAll,
              onPressed: () {
                if (!_ready) return;
                if (fit != null) {
                  _controller.fitCamera(fit);
                } else {
                  _controller.move(points.first, 14);
                }
              },
            ),
          ),
        ]),
      ),
    );
  }
}
