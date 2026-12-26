import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/notifications/app_notifier.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/portfolio_photo.dart';
import 'package:gobarber/services/image_upload_service.dart';

/// Gallery of one barber's work. With [editable] the barber can add and delete photos.
/// Pass [barberId], or [ownerUid] to look up the signed-in barber's own card.
class PortfolioView extends StatefulWidget {
  const PortfolioView({
    super.key,
    required this.shopId,
    this.barberId,
    this.ownerUid,
    this.editable = false,
  });
  final String shopId;
  final String? barberId, ownerUid;
  final bool editable;

  @override
  State<PortfolioView> createState() => _PortfolioViewState();
}

class _Draft {
  _Draft(this.bytes, this.filename, this.title, this.category, this.minutes);
  final Uint8List bytes;
  final String filename, title;
  final PortfolioCategory category;
  final int? minutes;

  /// Kept after a successful upload so that a retry does not upload twice.
  String? url;
}

class _PortfolioViewState extends State<PortfolioView> {
  late final PortfolioRepository repository =
      context.read<PortfolioRepository>();
  String? barberId;
  List<PortfolioPhoto> photos = const [];
  PortfolioCategory? filter;
  bool loading = true;
  bool loadFailed = false;
  bool saving = false;
  _Draft? failed;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      loadFailed = false;
    });
    try {
      final id = widget.barberId ??
          await repository.barberIdFor(
              shopId: widget.shopId, uid: widget.ownerUid!);
      final result = id == null
          ? const <PortfolioPhoto>[]
          : await repository.photos(shopId: widget.shopId, barberId: id);
      if (!mounted) return;
      setState(() {
        barberId = id;
        photos = result;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        loadFailed = true;
      });
    }
  }

  String _categoryLabel(PortfolioCategory category) => switch (category) {
        PortfolioCategory.fade => context.l10n.portfolioFade,
        PortfolioCategory.beard => context.l10n.portfolioBeard,
        PortfolioCategory.cut => context.l10n.portfolioCut,
      };

  Future<void> _pick() async {
    try {
      final file = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final draft = await showDialog<_Draft>(
          context: context,
          builder: (_) => _DetailsDialog(
              bytes: bytes,
              filename: file.name,
              categoryLabel: _categoryLabel));
      if (draft != null && mounted) await _save(draft);
    } catch (_) {
      if (mounted) AppNotifier.error(context.l10n.portfolioUploadFailed);
    }
  }

  Future<void> _save(_Draft draft) async {
    setState(() {
      saving = true;
      failed = null;
    });
    try {
      draft.url ??=
          await ImageUploadService().upload(draft.bytes, draft.filename);
      await repository.add(
          shopId: widget.shopId,
          barberId: barberId!,
          imageUrl: draft.url!,
          title: draft.title,
          category: draft.category,
          minutes: draft.minutes);
      if (!mounted) return;
      setState(() => saving = false);
      await _load();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        saving = false;
        failed = draft;
      });
      AppNotifier.error(context.l10n.portfolioUploadFailed);
    }
  }

  Future<void> _delete(PortfolioPhoto photo) async {
    final l = context.l10n;
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
              title: Text(l.portfolioDeleteConfirm),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: Text(l.cancel)),
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: Text(l.portfolioDelete)),
              ],
            ));
    if (confirmed != true || !mounted) return;
    try {
      await repository.remove(
          shopId: widget.shopId, barberId: barberId!, photoId: photo.id);
      if (mounted) await _load();
    } catch (_) {
      if (mounted) AppNotifier.error(context.l10n.portfolioDeleteFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    if (loading) {
      return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()));
    }
    if (loadFailed) {
      return GbCard(
          child: Column(children: [
        Text(l.portfolioLoadFailed, textAlign: TextAlign.center),
        TextButton(onPressed: _load, child: Text(l.retry)),
      ]));
    }
    if (widget.editable && barberId == null) {
      return GbCard(child: Text(l.portfolioNoCard));
    }
    final visible = filter == null
        ? photos
        : photos.where((photo) => photo.category == filter).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.editable) ...[
        GbCard(
            child: Column(children: [
          Icon(Icons.add_photo_alternate_outlined,
              size: 32, color: theme.colorScheme.primary),
          const SizedBox(height: 8),
          Text(l.portfolioAddTitle,
              textAlign: TextAlign.center, style: theme.textTheme.titleSmall),
          Text(l.portfolioAddHint,
              textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          if (saving)
            const LinearProgressIndicator()
          else
            FilledButton.icon(
                onPressed: _pick,
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(l.portfolioImport)),
          if (failed != null)
            TextButton(
                onPressed: () => _save(failed!), child: Text(l.retry)),
        ])),
        const SizedBox(height: 12),
      ],
      if (photos.isNotEmpty)
        Wrap(spacing: 8, children: [
          for (final category in <PortfolioCategory?>[
            null,
            ...PortfolioCategory.values
          ])
            ChoiceChip(
                showCheckmark: false,
                selected: filter == category,
                selectedColor: theme.colorScheme.primary,
                labelStyle: TextStyle(
                    color: filter == category
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurface),
                label: Text(category == null
                    ? l.portfolioAll
                    : _categoryLabel(category)),
                onSelected: (_) => setState(() => filter = category)),
        ]),
      const SizedBox(height: 12),
      if (visible.isEmpty)
        GbCard(child: Text(l.noPortfolio))
      else
        GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: visible.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.72),
            itemBuilder: (_, index) => _tile(visible[index])),
    ]);
  }

  Widget _tile(PortfolioPhoto photo) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final minutes = photo.minutes;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
            child: Stack(fit: StackFit.expand, children: [
          Image.network(photo.imageUrl,
              fit: BoxFit.cover,
              semanticLabel: photo.title,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.broken_image_outlined)),
          if (widget.editable)
            PositionedDirectional(
                top: 4,
                end: 4,
                child: IconButton.filledTonal(
                    tooltip: l.portfolioDelete,
                    onPressed: () => _delete(photo),
                    icon: const Icon(Icons.delete_outline))),
        ])),
        Padding(
          padding: const EdgeInsets.all(10),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(photo.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall),
            Text(
                [
                  _categoryLabel(photo.category),
                  if (minutes != null) l.minutesShort(minutes),
                ].join(' • '),
                style: theme.textTheme.bodySmall),
          ]),
        ),
      ]),
    );
  }
}

class _DetailsDialog extends StatefulWidget {
  const _DetailsDialog(
      {required this.bytes,
      required this.filename,
      required this.categoryLabel});
  final Uint8List bytes;
  final String filename;
  final String Function(PortfolioCategory) categoryLabel;

  @override
  State<_DetailsDialog> createState() => _DetailsDialogState();
}

class _DetailsDialogState extends State<_DetailsDialog> {
  final title = TextEditingController();
  final minutes = TextEditingController();
  PortfolioCategory category = PortfolioCategory.fade;

  @override
  void dispose() {
    title.dispose();
    minutes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final duration = int.tryParse(minutes.text.trim());
    final valid = title.text.trim().isNotEmpty &&
        (minutes.text.trim().isEmpty ||
            (duration != null && duration > 0 && duration <= 240));
    return AlertDialog(
      title: Text(l.portfolioAddTitle),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Image.memory(widget.bytes, height: 140, fit: BoxFit.cover),
          TextField(
              controller: title,
              maxLength: 60,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l.portfolioPhotoTitle)),
          Wrap(spacing: 8, children: [
            for (final value in PortfolioCategory.values)
              ChoiceChip(
                  selected: category == value,
                  label: Text(widget.categoryLabel(value)),
                  onSelected: (_) => setState(() => category = value)),
          ]),
          TextField(
              controller: minutes,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l.portfolioDuration)),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
            onPressed: valid
                ? () => Navigator.pop(
                    context,
                    _Draft(widget.bytes, widget.filename, title.text.trim(),
                        category, duration))
                : null,
            child: Text(l.portfolioSave)),
      ],
    );
  }
}
