import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/notifications/app_notifier.dart';
import 'package:gobarber/models/shop.dart';
import 'package:gobarber/providers/shop_provider.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

class ShopLocationScreen extends StatefulWidget {
  const ShopLocationScreen({super.key, required this.shopId});

  final String shopId;

  @override
  State<ShopLocationScreen> createState() => _ShopLocationScreenState();
}

class _ShopLocationScreenState extends State<ShopLocationScreen> {
  static const _defaultCenter = LatLng(36.8065, 10.1815);
  final _addressController = TextEditingController();
  LatLng? _selectedPoint;
  String? _loadError;
  String? _validationError;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final shop = await context.read<ShopProvider>().ownerShop(widget.shopId);
      if (!mounted) return;
      if (shop == null) {
        setState(() {
          _loadError = context.l10n.shopUnavailable;
          _loading = false;
        });
        return;
      }
      _loadShop(shop);
    } on AppException catch (e) {
      if (mounted) {
        setState(() {
          _loadError = errorText(context.l10n, e.code);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadError = errorText(context.l10n, ErrorCode.unknown);
          _loading = false;
        });
      }
    }
  }

  void _loadShop(Shop shop) {
    setState(() {
      _addressController.text = shop.address ?? '';
      if (shop.latitude != null && shop.longitude != null) {
        _selectedPoint = LatLng(shop.latitude!, shop.longitude!);
      }
      _loading = false;
    });
  }

  Future<void> _save() async {
    final address = _addressController.text.trim();
    final point = _selectedPoint;
    if (address.length < 3 || point == null) {
      setState(() => _validationError = context.l10n.shopLocationRequired);
      return;
    }
    setState(() {
      _saving = true;
      _validationError = null;
    });
    try {
      await context.read<ShopProvider>().updateLocation(
            shopId: widget.shopId,
            address: address,
            latitude: point.latitude,
            longitude: point.longitude,
          );
      if (!mounted) return;
      AppNotifier.success(context.l10n.shopLocationSaved);
      Navigator.pop(context);
    } on AppException catch (e) {
      if (mounted) {
        AppNotifier.error(errorText(context.l10n, e.code));
        setState(() => _saving = false);
      }
    } catch (_) {
      if (mounted) {
        AppNotifier.error(errorText(context.l10n, ErrorCode.unknown));
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final selectedPoint = _selectedPoint;
    return Scaffold(
      appBar: AppBar(title: Text(l.shopLocationTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(_loadError!, textAlign: TextAlign.center),
                        TextButton(
                            onPressed: () {
                              setState(() {
                                _loading = true;
                                _loadError = null;
                              });
                              unawaited(_load());
                            },
                            child: Text(l.retry)),
                      ])))
              : Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: TextField(
                      controller: _addressController,
                      maxLength: 200,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: l.shopAddressLabel,
                        errorText: _validationError,
                      ),
                      onChanged: (_) {
                        if (_validationError != null) {
                          setState(() => _validationError = null);
                        }
                      },
                    ),
                  ),
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(l.shopLocationInstructions))),
                  const SizedBox(height: 8),
                  Expanded(
                      child: FlutterMap(
                    options: MapOptions(
                      initialCenter: selectedPoint ?? _defaultCenter,
                      initialZoom: 15,
                      onTap: (_, point) =>
                          setState(() => _selectedPoint = point),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'tn.gobarber.app',
                      ),
                      if (selectedPoint != null)
                        MarkerLayer(markers: [
                          Marker(
                            point: selectedPoint,
                            width: 44,
                            height: 44,
                            child: const Icon(Icons.location_pin,
                                size: 44, color: Colors.red),
                          ),
                        ]),
                      ExpandableAttributionLayer(
                        initialExpansionDuration: null,
                        forceInitialExpansionDurationElapse: false,
                        minimizeOnMapEvent: (_) => false,
                        expandedBuilder: (_) =>
                            const Text('© OpenStreetMap contributors'),
                      ),
                    ],
                  )),
                ]),
      bottomNavigationBar: _loading || _loadError != null
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(16),
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(l.saveChanges),
              ),
            ),
    );
  }
}
