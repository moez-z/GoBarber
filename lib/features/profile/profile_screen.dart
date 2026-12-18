import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/widgets/ui.dart';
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
    final l = context.l10n;
    setState(() => _saving = true);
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
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.profileSaved)));
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(errorText(l, e.code))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errorText(l, ErrorCode.unknown))));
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

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final user = context.watch<AuthProvider>().user;
    if (user == null) {
      return Scaffold(
          appBar: bar(context, l.profileTitle),
          body: const Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: bar(context, l.profileTitle),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(
            child: Column(children: [
              FutureBuilder<String?>(
                future: _photoUrl,
                builder: (context, snapshot) => CircleAvatar(
                  radius: 44,
                  backgroundColor: C.el,
                  backgroundImage: snapshot.data == null
                      ? null
                      : NetworkImage(snapshot.data!),
                  child: snapshot.data == null
                      ? Text(user.name.isEmpty ? '?' : user.name[0],
                          style: const TextStyle(
                              color: C.amberHi,
                              fontSize: 28,
                              fontWeight: FontWeight.w700))
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: user.isDemo || _uploadingPhoto
                    ? null
                    : () => _choosePhoto(user),
                icon: _uploadingPhoto
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.photo_camera_outlined),
                label: Text(l.profilePhoto),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          Text(user.name,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(roleLabel(l, user.role), style: muted),
        ])),
        if (user.isDemo)
          Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(l.profileDemoReadOnly, style: muted)),
        Form(
          key: _formKey,
          child: Column(children: [
            TextFormField(
              controller: _name,
              maxLength: 80,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(labelText: l.profileName),
              validator: (value) => value == null ||
                      value.trim().isEmpty ||
                      value.trim().length > 80
                  ? l.profileNameRequired
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _languageCode,
              decoration: InputDecoration(labelText: l.language),
              items: [
                DropdownMenuItem(value: 'fr', child: Text(l.languageFr)),
                DropdownMenuItem(value: 'ar', child: Text(l.languageAr)),
              ],
              onChanged: user.isDemo
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _languageCode = value);
                      }
                    },
            ),
            const SizedBox(height: 20),
            _readOnlyField(l.profileEmail, user.email),
            _readOnlyField(l.profileRole, roleLabel(l, user.role)),
            if (user.shopId != null)
              _readOnlyField(l.profileShop, user.shopId!),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _saving || user.isDemo ? null : () => _save(user),
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(l.saveChanges),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _readOnlyField(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InputDecorator(
          decoration: InputDecoration(labelText: label),
          child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(value, style: muted)),
        ),
      );
}
