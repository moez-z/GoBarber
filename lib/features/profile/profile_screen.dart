import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/ui/ui.dart' as gb;
import 'package:gobarber/core/widgets/ui.dart' show roleLabel, confirmSignOut;
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/locale_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late String _languageCode;
  late Future<String?> _photoUrl;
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
    _photoUrl = user == null ? Future.value(null) : _loadPhotoUrl(user.id);
  }

  Future<String?> _loadPhotoUrl(String uid) async {
    try {
      final url = await FirebaseStorage.instance
          .ref('userProfilePhotos/$uid/avatar')
          .getDownloadURL();
      return _cacheBustUrl(url);
    } on FirebaseException catch (e) {
      if (e.code == 'object-not-found') return null;
      rethrow;
    }
  }

  String _cacheBustUrl(String url) {
    final separator = url.contains('?') ? '&' : '?';
    return '$url${separator}cb=${DateTime.now().millisecondsSinceEpoch}';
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
      final reference =
          FirebaseStorage.instance.ref('userProfilePhotos/${user.id}/avatar');
      await reference.putData(
        bytes,
        SettableMetadata(
          contentType: contentType,
          cacheControl: 'public,max-age=3600',
        ),
      );
      final url = await reference.getDownloadURL();
      if (!mounted) return;
      setState(() => _photoUrl = Future.value(_cacheBustUrl(url)));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.profilePhotoSaved)));
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(errorText(l, e.code))));
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        final code = switch (e.code) {
          'unauthorized' || 'unauthenticated' => ErrorCode.permissionDenied,
          'retry-limit-exceeded' => ErrorCode.network,
          _ => ErrorCode.unknown,
        };
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(errorText(l, code))));
      }
    } on PlatformException catch (e) {
      if (mounted) {
        final code = switch (e.code) {
          'photo_access_denied' ||
          'camera_access_denied' ||
          'permissionDenied' ||
          'denied' =>
            ErrorCode.permissionDenied,
          _ => ErrorCode.unknown,
        };
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(errorText(l, code))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errorText(l, ErrorCode.unknown))));
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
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
    final s = Theme.of(context).colorScheme;
    final decoration =
        gb.GbProfileLabeledField.decoration(context, owner: owner);
    return gb.GbScaffold(
      appBar: gb.GbProfileAppBar(
        owner: owner,
        title: l.profileTitle,
        languageLabel: l.language,
        logoutLabel: l.signOut,
        onLanguage: _pickLanguage,
        onLogout: () => confirmSignOut(context),
      ),
      child: ListView(
        padding: EdgeInsets.fromLTRB(owner ? 16 : 20, owner ? 16 : 12,
            owner ? 16 : 20, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          gb.GbProfileIdentityCard(
            name: user.name,
            role: user.role,
            roleLabel: roleLabel(l, user.role),
            subtitle:
                owner ? '${l.ownerTitle} • ${l.profileActiveAccount}' : null,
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
          ),
          if (user.isDemo) ...[
            const SizedBox(height: 12),
            Text(l.profileDemoReadOnly,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: s.onSurfaceVariant)),
          ],
          const SizedBox(height: 24),
          Form(
            key: _formKey,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  gb.GbSectionLabel(l.profilePersonalInfo, uppercase: !owner),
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
                        // The app currently ships French and Arabic localizations.
                        const DropdownMenuItem(
                            value: 'en',
                            enabled: false,
                            child: Text('English')),
                      ],
                      onChanged: user.isDemo
                          ? null
                          : (value) {
                              if (value != null)
                                setState(() {
                                  _languageCode = value;
                                  _saved = false;
                                  _saveError = null;
                                });
                            },
                    ),
                  ),
                  const SizedBox(height: 24),
                  gb.GbSectionLabel(
                      owner ? l.profileAccountSalon : l.profileAccount,
                      uppercase: !owner),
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
                        value: l.ownerTitle,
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
            style: Theme.of(context).textTheme.titleLarge),
      );
}
