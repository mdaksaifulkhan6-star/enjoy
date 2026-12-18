import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../data/profile_repository.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _bioCtrl;
  bool _loading = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _usernameCtrl = TextEditingController();
    _bioCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final p = await ProfileRepository.getMyProfile();
      _nameCtrl.text = p.fullName ?? '';
      _usernameCtrl.text = p.username ?? '';
      _bioCtrl.text = p.bio ?? '';
    } catch (_) {}
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ProfileRepository.updateProfile(
        fullName: _nameCtrl.text.trim(),
        username: _usernameCtrl.text.trim().toLowerCase(),
        bio: _bioCtrl.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${AppStrings.t('saving_failed')}: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('edit_profile_title')),
        actions: [
          _loading
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2)))
              : TextButton(
                  onPressed: _save,
                  child: Text(AppStrings.t('save_btn'))),
        ],
      ),
      body: FutureBuilder(
        future: _load(),
        builder: (context, snap) {
          if (!_loaded && snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                      labelText: AppStrings.t('full_name'),
                      prefixIcon: const Icon(Icons.badge_outlined)),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? AppStrings.t('name_required')
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _usernameCtrl,
                  decoration: InputDecoration(
                      labelText: AppStrings.t('username_label'),
                      helperText: AppStrings.t('username_hint'),
                      prefixIcon: const Icon(Icons.alternate_email)),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return AppStrings.t('username_required');
                    }
                    if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(v.trim())) {
                      return AppStrings.t('username_hint');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _bioCtrl,
                  maxLines: 4,
                  maxLength: 150,
                  decoration: InputDecoration(
                      labelText: AppStrings.t('bio_label'),
                      prefixIcon: const Icon(Icons.notes_outlined)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}