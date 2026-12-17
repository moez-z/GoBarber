import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/widgets/ui.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/locale_provider.dart';

class UsersManagementScreen extends StatefulWidget {
  const UsersManagementScreen({super.key});

  @override
  State<UsersManagementScreen> createState() => _UsersManagementScreenState();
}

class _UsersManagementScreenState extends State<UsersManagementScreen> {
  final _search = TextEditingController();
  List<UserProfile> _users = const [];
  bool _loading = true;
  ErrorCode? _error;
  String? _savingUid;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    if (user != null && user.role == Role.platformAdmin && !user.isDemo) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final users = await context.read<UserProfileRepository>().allUsers();
      if (!mounted) return;
      setState(() {
        _users = users;
        _loading = false;
        _error = null;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.code;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = ErrorCode.unknown;
      });
    }
  }

  Future<void> _edit(UserProfile user) async {
    final l = context.l10n;
    final profiles = context.read<UserProfileRepository>();
    final auth = context.read<AuthProvider>();
    final locale = context.read<LocaleProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: user.name);
    var languageCode = user.languageCode == 'ar' ? 'ar' : 'fr';
    final result = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(l.editProfile),
          content: Form(
            key: formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                controller: name,
                maxLength: 80,
                decoration: InputDecoration(labelText: l.profileName),
                validator: (value) => value == null ||
                        value.trim().isEmpty ||
                        value.trim().length > 80
                    ? l.profileNameRequired
                    : null,
              ),
              DropdownButtonFormField<String>(
                initialValue: languageCode,
                decoration: InputDecoration(labelText: l.language),
                items: [
                  DropdownMenuItem(value: 'fr', child: Text(l.languageFr)),
                  DropdownMenuItem(value: 'ar', child: Text(l.languageAr)),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => languageCode = value);
                  }
                },
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(l.cancel)),
            TextButton(
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;
                  final value = name.text.trim();
                  Navigator.pop(dialogContext, [value, languageCode]);
                },
                child: Text(l.saveChanges)),
          ],
        ),
      ),
    );
    name.dispose();
    if (result == null || !mounted) return;
    setState(() => _savingUid = user.uid);
    try {
      await profiles.updateProfile(
        uid: user.uid,
        name: result[0],
        languageCode: result[1],
      );
      if (!mounted) return;
      final currentUser = auth.user;
      if (currentUser?.id == user.uid) {
        auth.updateProfile(
          name: result[0],
          languageCode: result[1],
        );
        locale.set(Locale(result[1]));
      }
      if (!mounted) return;
      setState(() {
        _users = [
          for (final existing in _users)
            if (existing.uid == user.uid)
              existing.copyWith(name: result[0], languageCode: result[1])
            else
              existing,
        ];
      });
      messenger.showSnackBar(SnackBar(content: Text(l.profileSaved)));
    } on AppException catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(errorText(l, e.code))));
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
            SnackBar(content: Text(errorText(l, ErrorCode.unknown))));
      }
    } finally {
      if (mounted) setState(() => _savingUid = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final authUser = context.watch<AuthProvider>().user;
    final permitted =
        authUser?.role == Role.platformAdmin && authUser?.isDemo == false;
    if (!permitted) {
      return Scaffold(
          appBar: bar(context, l.usersTitle),
          body: Center(
              child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(l.profileDemoReadOnly,
                      textAlign: TextAlign.center, style: muted))));
    }
    final query = _search.text.trim().toLowerCase();
    final users = _users.where((user) {
      return query.isEmpty ||
          user.name.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query) ||
          user.role.name.toLowerCase().contains(query);
    }).toList();
    return Scaffold(
      appBar: bar(context, l.usersTitle),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(errorText(l, _error!)),
                  const SizedBox(height: 12),
                  ElevatedButton(onPressed: _load, child: Text(l.retry)),
                ]))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                            labelText: l.usersSearchHint,
                            prefixIcon: const Icon(Icons.search)),
                      ),
                      const SizedBox(height: 12),
                      if (users.isEmpty)
                        Padding(
                            padding: const EdgeInsets.all(24),
                            child: Center(
                                child: Text(l.usersEmpty, style: muted))),
                      for (final user in users)
                        box(
                          Row(children: [
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(user.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  Text(user.email, style: muted),
                                  const SizedBox(height: 4),
                                  Text(
                                      '${roleLabel(l, user.role)}'
                                      '${user.shopId == null ? '' : ' · ${user.shopId}'}',
                                      style: muted),
                                ])),
                            IconButton(
                              tooltip: l.editProfile,
                              onPressed: _savingUid == user.uid
                                  ? null
                                  : () => _edit(user),
                              icon: _savingUid == user.uid
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2))
                                  : const Icon(Icons.edit_outlined),
                            ),
                          ]),
                          p: const EdgeInsets.all(12),
                        ),
                    ],
                  ),
                ),
    );
  }
}
