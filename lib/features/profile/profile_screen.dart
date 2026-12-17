import 'package:flutter/material.dart';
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
      return await FirebaseStorage.instance
          .ref('userProfilePhotos/$uid/avatar')
          .getDownloadURL();
    } on FirebaseException catch (e) {
      if (e.code == 'object-not-found') return null;
      rethrow;
    }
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

      final contentType = photo.mimeType?.toLowerCase() ?? 'image/jpeg';
      if (await photo.length() > 5 * 1024 * 1024 ||
          !const ['image/jpeg', 'image/png', 'image/webp'].contains(contentType)) {
        throw const AppException(ErrorCode.invalidInput);
      }
      final bytes = await photo.readAsBytes();

      setState(() => _uploadingPhoto = true);
      final reference =
          FirebaseStorage.instance.ref('userProfilePhotos/${user.id}/avatar');
      await reference.putData(
        bytes,
        SettableMetadata(contentType: contentType),
      );
      final url = await reference.getDownloadURL();
      if (!mounted) return;
      setState(() => _photoUrl = Future.value(url));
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
