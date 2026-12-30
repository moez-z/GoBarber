import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gobarber/services/image_upload_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/features/customer/invitations_screen.dart';
import 'package:gobarber/core/ui/ui.dart' as gb;
import 'package:gobarber/core/widgets/ui.dart'
    show roleLabel, confirmSignOut, chevronForward;
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/features/owner/shop_edit_screen.dart';
import 'package:gobarber/models/shop.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/appointment_provider.dart';
import 'package:gobarber/providers/invitation_provider.dart';
import 'package:gobarber/providers/locale_provider.dart';
import 'package:gobarber/providers/shop_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen(
      {super.key,
      this.showBottomClearance = false,
      this.onBack,
      this.employeePresentation = false});
  final bool showBottomClearance;
  final VoidCallback? onBack;
  final bool employeePresentation;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late String _languageCode;
  late Future<String?> _photoUrl;
  late Future<Shop?> _ownerShop;
  bool _saving = false;
  bool _uploadingPhoto = false;
  bool _saved = false;
  ErrorCode? _saveError;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _name = TextEditingController(text: user?.name ?? '');
    final preferred = context.read<LocaleProvider>().locale?.languageCode ??
        user?.languageCode;
    _languageCode = preferred == 'ar' ? 'ar' : 'fr';
    _photoUrl = user == null
        ? Future.value(null)
        : context.read<UserProfileRepository>().photoUrl(user.id);
    _ownerShop = user?.role == Role.owner && user?.shopId != null
        ? context.read<ShopProvider>().ownerShop(user!.shopId!)
        : Future.value(null);
  }

  String _photoContentType(XFile photo, Uint8List bytes) {
    final nameType = switch (photo.name.toLowerCase()) {
      final name when name.endsWith('.png') => 'image/png',
      final name when name.endsWith('.webp') => 'image/webp',
      final name when name.endsWith('.jpg') || name.endsWith('.jpeg') =>
        'image/jpeg',
      _ => null,
    };
    if (nameType != null) return nameType;

    if (bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0d &&
        bytes[5] == 0x0a &&
        bytes[6] == 0x1a &&
        bytes[7] == 0x0a) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return 'image/webp';
    }
    return photo.mimeType?.toLowerCase() ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save(AppUser user) async {
    if (!_formKey.currentState!.validate() || user.isDemo) return;
    final name = _name.text.trim();
    final languageCode = _languageCode;
    setState(() {
      _saving = true;
      _saved = false;
      _saveError = null;
    });
    try {
      await context.read<UserProfileRepository>().updateProfile(
            uid: user.id,
            name: name,
            languageCode: languageCode,
          );
      if (!mounted) return;
      context
          .read<AuthProvider>()
          .updateProfile(name: name, languageCode: languageCode);
      context.read<LocaleProvider>().set(Locale(languageCode));
      setState(() => _saved = true);
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _saveError = e.code);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saveError = ErrorCode.unknown);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _choosePhoto(AppUser user) async {
    final l = context.l10n;
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (photo == null || !mounted) return;

      final bytes = await photo.readAsBytes();
      final contentType = _photoContentType(photo, bytes);
      if (bytes.length > 5 * 1024 * 1024 ||
          !const ['image/jpeg', 'image/png', 'image/webp']
              .contains(contentType)) {
        throw const AppException(ErrorCode.invalidInput);
      }

      setState(() => _uploadingPhoto = true);
      if (!mounted) return;
      final profiles = context.read<UserProfileRepository>();
      final url = await ImageUploadService().upload(bytes, photo.name);
      await profiles.updatePhotoUrl(user.id, url);
      if (!mounted) return;
      setState(() {
        _photoUrl = Future.value(url);
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.profilePhotoSaved)));
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(errorText(l, e.code))));
      }
    }
  }

  Future<void> _pickLanguage() async {
    final l = context.l10n;
    final choice = await showDialog<String>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: Text(l.language),
        children: [
          for (final entry in {'fr': l.languageFr, 'ar': l.languageAr}.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog, entry.key),
              child: Text(entry.value),
            ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    setState(() => _languageCode = choice);
    context.read<LocaleProvider>().set(Locale(choice));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final user = context.watch<AuthProvider>().user;
    if (user == null) {
      return const gb.GbScaffold(
          child: Center(child: CircularProgressIndicator()));
    }
    final owner = user.role == Role.owner;
    final employee = user.role == Role.employee && widget.employeePresentation;
    final appointments = user.role == Role.customer
        ? context.watch<AppointmentProvider>()
        : null;
    final completedCount = appointments?.loaded == true
        ? appointments!
            .forCustomer(user.id)
            .where((appointment) => appointment.status == Status.completed)
            .length
        : null;
    final s = Theme.of(context).colorScheme;
    final decoration =
        gb.GbProfileLabeledField.decoration(context, owner: owner);
    return gb.GbScaffold(
      appBar: gb.GbProfileAppBar(
        owner: owner || employee,
        showBack: owner || employee,
        showLanguage: employee,
        title: employee ? l.employeeProfileTitle : l.profileTitle,
        languageLabel: l.language,
        logoutLabel: l.signOut,
        onLanguage: _pickLanguage,
        onLogout: () => confirmSignOut(context),
        onBack: widget.onBack,
      ),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
            owner ? 16 : 20,
            owner || employee ? 16 : 12,
            owner ? 16 : 20,
            (widget.showBottomClearance ? 112 : 24) +
                MediaQuery.paddingOf(context).bottom),
        children: [
          if (!owner && !employee && !user.isDemo) ...[
            Align(
                alignment: AlignmentDirectional.centerEnd,
                child: gb.GbIconButton(
                    tooltip: l.myInvitationsTitle,
                    icon: Icons.mail_outline,
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const MyInvitationsScreen())))),
            const SizedBox(height: 8),
          ],
          FutureBuilder<Shop?>(
              future: _ownerShop,
              builder: (context, shopSnapshot) => gb.GbProfileIdentityCard(
                    name: user.name,
                    role: user.role,
                    roleLabel:
                        employee ? l.roleEmployee : roleLabel(l, user.role),
                    subtitle: owner
                        ? '${shopSnapshot.data?.name ?? l.profileShop} • ${l.profileActiveAccount}'
                        : employee
                            ? l.employeeRoleShop(context
                                    .watch<InvitationProvider>()
                                    .acceptedEmploymentInvitation
                                    ?.shopName ??
                                l.profileShop)
                            : null,
                    photoLabel: l.profilePhoto,
                    onPhoto: user.isDemo || _uploadingPhoto
                        ? null
                        : () => _choosePhoto(user),
                    avatar: FutureBuilder<String?>(
                      future: _photoUrl,
                      builder: (context, snapshot) => snapshot.data != null
                          ? Image.network(snapshot.data!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _initial(user))
                          : _initial(user),
                    ),
                  )),
          if (completedCount != null) ...[
            const SizedBox(height: 12),
            _LoyaltyCard(completedCount: completedCount),
          ],
          if (owner && user.shopId != null) ...[
            const SizedBox(height: 16),
            gb.GbCard(
                surfaceColor: s.surfaceContainerLow,
                borderColor: s.outlineVariant,
                onTap: () async {
                  await Navigator.push<void>(
                      context,
                      MaterialPageRoute<void>(
                          builder: (_) =>
                              OwnerShopEditScreen(shopId: user.shopId!)));
                  if (mounted) {
                    setState(() {
                      _ownerShop =
                          context.read<ShopProvider>().ownerShop(user.shopId!);
                    });
                  }
                },
                child: Row(children: [
                  Icon(Icons.storefront,
                      color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(l.ownerEditShop,
                            style: Theme.of(context).textTheme.titleMedium),
                        Text(l.ownerEditShopSubtitle,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: s.onSurfaceVariant)),
                      ])),
                  Icon(chevronForward(context), color: s.tertiary),
                ])),
          ],
          if (user.isDemo) ...[
            const SizedBox(height: 12),
            Text(l.profileDemoReadOnly,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: s.onSurfaceVariant)),
          ],
          const SizedBox(height: 24),
          if (employee) ...[
            gb.GbSectionLabel(l.employeePersonalInfo),
            const SizedBox(height: 12),
            gb.GbProfileLabeledField(
              label: l.profileName,
              counter: '${_name.text.length}/80',
              child: TextFormField(
                controller: _name,
                maxLength: 80,
                enabled: false,
                decoration: decoration.copyWith(counterText: ''),
              ),
            ),
            const SizedBox(height: 24),
            gb.GbSectionLabel(l.employeeAccount),
            const SizedBox(height: 12),
            gb.GbInfoRowsCard(rows: [
              gb.GbInfoRow(
                  label: l.profileEmail, value: user.email, icon: Icons.lock),
              gb.GbInfoRow(
                  label: l.profileRole,
                  value: l.roleEmployee,
                  icon: Icons.verified_user),
            ]),
          ] else
            Form(
              key: _formKey,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    gb.GbSectionLabel(l.profilePersonalInfo),
                    const SizedBox(height: 12),
                    gb.GbProfileLabeledField(
                      label: l.profileName,
                      counter: '${_name.text.length}/80',
                      child: TextFormField(
                        controller: _name,
                        maxLength: 80,
                        textInputAction: TextInputAction.done,
                        style: Theme.of(context).textTheme.bodyMedium,
                        decoration: decoration.copyWith(counterText: ''),
                        onChanged: (_) => setState(() {
                          _saved = false;
                          _saveError = null;
                        }),
                        validator: (value) => value == null ||
                                value.trim().isEmpty ||
                                value.trim().length > 80
                            ? l.profileNameRequired
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    gb.GbProfileLabeledField(
                      label: l.language,
                      child: DropdownButtonFormField<String>(
                        key: ValueKey(_languageCode),
                        initialValue: _languageCode,
                        isExpanded: true,
                        decoration: decoration,
                        style: Theme.of(context).textTheme.bodyMedium,
                        items: [
                          DropdownMenuItem(
                              value: 'fr', child: Text(l.languageFr)),
                          DropdownMenuItem(
                              value: 'ar', child: Text(l.languageAr)),
                        ],
                        onChanged: user.isDemo
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() {
                                    _languageCode = value;
                                    _saved = false;
                                    _saveError = null;
                                  });
                                }
                              },
                      ),
                    ),
                    const SizedBox(height: 24),
                    gb.GbSectionLabel(
                        owner ? l.profileAccountSalon : l.profileAccount),
                    const SizedBox(height: 12),
                    gb.GbInfoRowsCard(rows: [
                      gb.GbInfoRow(
                          label: l.profileEmail,
                          value: user.email,
                          icon: Icons.lock),
                      gb.GbInfoRow(
                          label: l.profileRole,
                          value: roleLabel(l, user.role),
                          icon: Icons.verified_user),
                      if (owner && user.shopId != null)
                        gb.GbInfoRow(
                          label: l.profileShop,
                          value: l.profileShop,
                          detail: 'ID : ${user.shopId}',
                          icon: Icons.content_copy,
                          actionLabel: l.copySalonId,
                          onAction: () => Clipboard.setData(
                              ClipboardData(text: user.shopId!)),
                        ),
                    ]),
                    const SizedBox(height: 24),
                    gb.GbPillButton(
                        label: l.saveChanges,
                        onPressed:
                            _saving || user.isDemo ? null : () => _save(user)),
                    if (_saved || _saveError != null) ...[
                      const SizedBox(height: 10),
                      gb.GbProfileFeedback(
                        message: _saved
                            ? l.profileSaveSuccess
                            : errorText(l, _saveError!),
                        error: _saveError != null,
                      ),
                    ],
                  ]),
            ),
        ],
      ),
    );
  }

  Widget _initial(AppUser user) => Center(
        child: Text(user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: user.role == Role.owner
                    ? Theme.of(context).colorScheme.onPrimary
                    : Theme.of(context).colorScheme.onSurface)),
      );
}

class _LoyaltyCard extends StatelessWidget {
  const _LoyaltyCard({required this.completedCount});
  final int completedCount;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final progress = completedCount == 0
        ? 0
        : completedCount % 50 == 0
            ? 50
            : completedCount % 50;
    final earned = completedCount ~/ 50;
    final remaining = 50 - (completedCount % 50);
    return gb.GbCard(
      surfaceColor: scheme.surfaceContainerLowest,
      borderColor: scheme.outlineVariant,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.card_giftcard, color: scheme.tertiary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(l.loyaltyTitle,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(l.loyaltyProgress(progress, 50),
                    style: Theme.of(context).textTheme.labelLarge),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(l.loyaltyOfferSummary,
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress / 50,
              minHeight: 9,
              backgroundColor: scheme.secondaryContainer,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(l.completedAppointments(completedCount),
                    style: Theme.of(context).textTheme.labelLarge),
              ),
              Text(
                l.loyaltyRemaining(remaining),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          if (earned > 0) ...[
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(l.loyaltyEarned(earned),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      )),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_awesome, size: 18, color: scheme.tertiary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(l.loyaltyNextReward,
                      style: Theme.of(context).textTheme.bodySmall),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
