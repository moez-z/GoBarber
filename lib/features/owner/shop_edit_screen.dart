import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/notifications/app_notifier.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/core/widgets/ui.dart' show chevronForward;
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/features/owner/shop_location_screen.dart';
import 'package:gobarber/l10n/app_localizations.dart';
import 'package:gobarber/models/shop.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/shop_provider.dart';
import 'package:gobarber/services/image_upload_service.dart';

class OwnerShopEditScreen extends StatefulWidget {
  const OwnerShopEditScreen({super.key, required this.shopId});

  final String shopId;

  @override
  State<OwnerShopEditScreen> createState() => _OwnerShopEditScreenState();
}

class _OwnerShopEditScreenState extends State<OwnerShopEditScreen> {
  final _name = TextEditingController();
  final _city = TextEditingController();
  final List<String> _photoUrls = [];
  Shop? _shop;
  bool _loading = true;
  bool _saving = false;
  bool _uploadingPhotos = false;
  String? _loadError;
  int _selectedPhotoIndex = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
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
      setState(() {
        _shop = shop;
        _name.text = shop.name;
        _city.text = shop.city;
        _photoUrls
          ..clear()
          ..addAll(shop.photoUrls);
        if (_selectedPhotoIndex >= _photoUrls.length) {
          _selectedPhotoIndex = 0;
        }
        _loading = false;
      });
    } on AppException catch (error) {
      if (mounted) {
        setState(() {
          _loadError = errorText(context.l10n, error.code);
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

  Future<void> _addPhotos() async {
    final available = 6 - _photoUrls.length;
    if (available <= 0) return;
    try {
      final photos = await ImagePicker().pickMultiImage(
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (photos.isEmpty || !mounted) return;
      setState(() => _uploadingPhotos = true);
      final nextUrls = [..._photoUrls];
      final selectedPhotos = photos.take(available).toList(growable: false);
      for (var index = 0; index < selectedPhotos.length; index++) {
        final photo = selectedPhotos[index];
        final extension = photo.name.contains('.')
            ? photo.name.split('.').last.toLowerCase()
            : 'jpg';
        final bytes = await photo.readAsBytes();
        final filename =
            'shop_${DateTime.now().microsecondsSinceEpoch}_$index.$extension';
        nextUrls.add(await ImageUploadService().upload(bytes, filename));
      }
      await context
          .read<ShopProvider>()
          .updatePhotos(shopId: widget.shopId, photoUrls: nextUrls);
      if (mounted) {
        setState(() {
          _photoUrls
            ..clear()
            ..addAll(nextUrls);
          _selectedPhotoIndex = nextUrls.length - selectedPhotos.length;
        });
        AppNotifier.success(context.l10n.ownerPhotosSaved);
      }
    } on AppException catch (error) {
      if (mounted) AppNotifier.error(errorText(context.l10n, error.code));
    } catch (_) {
      if (mounted) AppNotifier.error(context.l10n.ownerPhotoUploadFailed);
    } finally {
      if (mounted) setState(() => _uploadingPhotos = false);
    }
  }

  Future<void> _editLocation() async {
    await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
            builder: (_) => ShopLocationScreen(shopId: widget.shopId)));
    if (mounted) await _load();
  }

  Future<void> _save() async {
    final user = context.read<AuthProvider>().user;
    if (user == null || user.isDemo) return;
    setState(() => _saving = true);
    try {
      await context.read<ShopProvider>().updateIdentity(
            shopId: widget.shopId,
            name: _name.text,
            city: _city.text,
          );
      if (!mounted) return;
      AppNotifier.success(context.l10n.ownerShopSaved);
      await _load();
    } on AppException catch (error) {
      if (mounted) AppNotifier.error(errorText(context.l10n, error.code));
    } catch (_) {
      if (mounted) {
        AppNotifier.error(errorText(context.l10n, ErrorCode.unknown));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final demo = context.watch<AuthProvider>().user?.isDemo ?? false;

    return GbScaffold(
      appBar: GbSubAppBar(title: l.ownerEditShop, uppercaseTitle: false),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(_loadError!, textAlign: TextAlign.center),
                        TextButton(onPressed: _load, child: Text(l.retry)),
                      ])))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    _photoHeader(context, l, allowEdit: !demo),
                    const SizedBox(height: 16),
                    GbSectionLabel(l.ownerShopIdentity, uppercase: false),
                    const SizedBox(height: 8),
                    GbCard(
                        surfaceColor: scheme.surfaceContainerLow,
                        borderColor: scheme.outlineVariant,
                        child: Column(children: [
                          GbLabeledField(
                            label: l.shopName,
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                          ),
                          const SizedBox(height: 12),
                          GbLabeledField(
                            label: l.shopCity,
                            controller: _city,
                            textCapitalization: TextCapitalization.words,
                          ),
                        ])),
                    if (_shop?.description?.isNotEmpty == true) ...[
                      const SizedBox(height: 12),
                      GbSectionLabel(l.ownerShopPresentation, uppercase: false),
                      const SizedBox(height: 8),
                      GbCard(
                          surfaceColor: scheme.surfaceContainerLow,
                          borderColor: scheme.outlineVariant,
                          child: Text(_shop!.description!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: scheme.onSurface))),
                    ],
                    const SizedBox(height: 16),
                    GbSectionLabel(l.ownerShopAddress, uppercase: false),
                    const SizedBox(height: 8),
                    GbCard(
                        surfaceColor: scheme.surfaceContainerLow,
                        borderColor: scheme.outlineVariant,
                        onTap: demo ? null : _editLocation,
                        child: Row(children: [
                          Icon(Icons.location_on_outlined,
                              color: scheme.tertiary),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(
                                  _shop?.address?.isNotEmpty == true
                                      ? _shop!.address!
                                      : l.shopLocationInstructions,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                          color:
                                              _shop?.address?.isNotEmpty == true
                                                  ? scheme.onSurface
                                                  : scheme.onSurfaceVariant))),
                          Icon(chevronForward(context), color: scheme.tertiary),
                        ])),
                    const SizedBox(height: 16),
                    // TODO(redesign): Shop has no salon-level hours or phone model.
                    GbSectionLabel(l.ownerShopHours, uppercase: false),
                    const SizedBox(height: 8),
                    GbCard(
                        surfaceColor: scheme.surfaceContainerLow,
                        borderColor: scheme.outlineVariant,
                        child: Row(children: [
                          Icon(Icons.schedule, color: scheme.onSurfaceVariant),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(l.ownerHoursUnavailable,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                          color: scheme.onSurfaceVariant))),
                        ])),
                    const SizedBox(height: 20),
                    GbPillButton(
                        label: l.saveChanges,
                        onPressed: _saving || demo ? null : _save),
                    if (_saving) ...[
                      const SizedBox(height: 8),
                      const Center(child: CircularProgressIndicator()),
                    ],
                  ],
                ),
    );
  }

  Widget _photoHeader(BuildContext context, AppLocalizations l,
      {required bool allowEdit}) {
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Stack(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            width: double.infinity,
            height: 190,
            child: _photoUrls.isNotEmpty
                ? _photoImage(_photoUrls[_selectedPhotoIndex])
                : ColoredBox(
                    color: scheme.surfaceContainerLow,
                    child: Icon(Icons.storefront_outlined,
                        size: 48, color: scheme.onSurfaceVariant)),
          ),
        ),
        PositionedDirectional(
          top: 12,
          start: 12,
          child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(9999)),
              child: Text(l.ownerPhotoCount(_photoUrls.length),
                  style: GoBarberTypography.monoSm()
                      .copyWith(color: scheme.onSurface))),
        ),
        PositionedDirectional(
          top: 12,
          end: 12,
          child: GbActionPill(
              label: l.ownerAddPhoto,
              icon: Icons.photo_camera_outlined,
              primary: true,
              compact: true,
              onPressed:
                  !allowEdit || _uploadingPhotos || _photoUrls.length >= 6
                      ? null
                      : _addPhotos),
        ),
        PositionedDirectional(
          start: 14,
          end: 14,
          bottom: 14,
          child: IgnorePointer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.ownerEditShop,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: scheme.surface,
                        shadows: [
                          Shadow(
                              color: scheme.onSurface.withValues(alpha: .8),
                              blurRadius: 12)
                        ])),
                Text(_shop?.name ?? '',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.surface,
                        shadows: [
                          Shadow(
                              color: scheme.onSurface.withValues(alpha: .8),
                              blurRadius: 12)
                        ])),
              ],
            ),
          ),
        ),
      ]),
      const SizedBox(height: 8),
      GbSectionLabel(l.ownerShopPhotos, uppercase: false),
      const SizedBox(height: 8),
      Row(children: [
        for (var index = 0; index < 2; index++) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(
              child: SizedBox(
                  height: 76,
                  child: index < _photoUrls.length
                      ? InkWell(
                          onTap: () =>
                              setState(() => _selectedPhotoIndex = index),
                          borderRadius: BorderRadius.circular(12),
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: _photoImage(_photoUrls[index])))
                      : _photoPlaceholder(context))),
        ],
        const SizedBox(width: 8),
        Expanded(
            child: InkWell(
          onTap: !allowEdit || _uploadingPhotos || _photoUrls.length >= 6
              ? null
              : _addPhotos,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 76,
            decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: scheme.outline, style: BorderStyle.solid)),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              _uploadingPhotos
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: scheme.tertiary))
                  : Icon(Icons.add_a_photo_outlined,
                      color: scheme.onSurfaceVariant),
              Text(l.ownerAddPhoto,
                  style: Theme.of(context).textTheme.labelSmall),
            ]),
          ),
        )),
      ]),
    ]);
  }

  Widget _photoPlaceholder(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.outlineVariant)),
      child: Icon(Icons.storefront_outlined,
          color: scheme.onSurfaceVariant, size: 24),
    );
  }

  Widget _photoImage(String url) => Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _photoPlaceholder(context),
      );
}
