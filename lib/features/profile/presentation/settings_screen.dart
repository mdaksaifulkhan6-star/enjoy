import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/services/deep_link_service.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/sign_in_screen.dart';
import '../../quickcall/data/quick_call_repository.dart';
import '../data/profile_repository.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _showOnline = true;
  bool _darkMode = false;
  QcSettings _qc = const QcSettings();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await ProfileRepository.getMyProfile();
      final qc = await QuickCallRepository.settings();
      setState(() {
        _showOnline = p.showOnlineStatus;
        _qc = qc;
      });
    } catch (_) {}
  }

  Future<void> _logout() async {
    await ProfileRepository.setOnlineStatus(false);
    await DeepLinkService.dispose();
    await AuthRepository.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SignInScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.t('settings'))),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.account_circle_outlined),
            title: Text(user?.email ?? ''),
            subtitle: const Text('Google'),
          ),
          const Divider(),
          // ★ Phase 01 (Updated Plan): Language Switcher
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(AppStrings.t('language')),
            subtitle: Text(AppStrings.lang == 'bn'
                ? AppStrings.t('lang_bn') : AppStrings.t('lang_en')),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () async {
              final l = await showDialog<String>(
                context: context,
                builder: (ctx) => SimpleDialog(
                  title: Text(AppStrings.t('language')),
                  children: [
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(ctx, 'en'),
                      child: Row(children: [
                        if (AppStrings.lang == 'en')
                          const Icon(Icons.check, color: Colors.pink),
                        const SizedBox(width: 8),
                        Text(AppStrings.t('lang_en')),
                      ]),
                    ),
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(ctx, 'bn'),
                      child: Row(children: [
                        if (AppStrings.lang == 'bn')
                          const Icon(Icons.check, color: Colors.pink),
                        const SizedBox(width: 8),
                        Text(AppStrings.t('lang_bn')),
                      ]),
                    ),
                  ],
                ),
              );
              if (l != null) {
                await AppStrings.setLanguage(l);
                if (mounted) setState(() {});
              }
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.circle_outlined),
            title: Text(AppStrings.t('online_status')),
            subtitle: Text(AppStrings.t('online_status_sub')),
            value: _showOnline,
            onChanged: (v) async {
              setState(() => _showOnline = v);
              await ProfileRepository.updateProfile(showOnlineStatus: v);
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: Text(AppStrings.t('dark_mode')),
            value: _darkMode,
            onChanged: (v) => setState(() => _darkMode = v),
          ),
          const Divider(),
          // ★ Phase 04 (Updated Plan): Quick Borrow Call Settings
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(AppStrings.t('quick_call_settings'),
                style: const TextStyle(fontWeight: FontWeight.w800,
                    color: Colors.pink)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.call_received),
            title: Text(AppStrings.t('auto_accept')),
            subtitle: Text(AppStrings.t('auto_accept_sub')),
            value: _qc.autoAccept,
            onChanged: (v) async {
              setState(() => _qc = QcSettings(
                  autoAccept: v,
                  autoCamera: _qc.autoCamera,
                  quietMode: _qc.quietMode));
              await QuickCallRepository.saveSettings(_qc);
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.videocam_outlined),
            title: Text(AppStrings.t('auto_camera')),
            subtitle: Text(AppStrings.t('auto_camera_sub')),
            value: _qc.autoCamera,
            onChanged: (v) async {
              setState(() => _qc = QcSettings(
                  autoAccept: _qc.autoAccept,
                  autoCamera: v,
                  quietMode: _qc.quietMode));
              await QuickCallRepository.saveSettings(_qc);
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_off_outlined),
            title: Text(AppStrings.t('quiet_mode')),
            subtitle: Text(AppStrings.t('quiet_mode_sub')),
            value: _qc.quietMode,
            onChanged: (v) async {
              setState(() => _qc = QcSettings(
                  autoAccept: _qc.autoAccept,
                  autoCamera: _qc.autoCamera,
                  quietMode: v));
              await QuickCallRepository.saveSettings(_qc);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(AppStrings.t('privacy_security')),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.flag_outlined),
            title: Text(AppStrings.t('report_problem')),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(AppStrings.t('privacy_policy')),
            subtitle: Text(AppConfig.privacyUrl,
                maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () {},
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: Text(AppStrings.t('logout'),
                style: const TextStyle(color: Colors.red)),
            onTap: () => showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(AppStrings.t('logout_confirm')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(AppStrings.t('cancel'))),
                  FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _logout();
                      },
                      child: Text(AppStrings.t('logout'))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}