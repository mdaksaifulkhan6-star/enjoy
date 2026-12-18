import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../data/channel_repository.dart';
import 'channel_profile_screen.dart';
import 'edit_channel_screen.dart';

class ChannelsScreen extends StatefulWidget {
  const ChannelsScreen({super.key});

  @override
  State<ChannelsScreen> createState() => _ChannelsScreenState();
}

class _ChannelsScreenState extends State<ChannelsScreen> {
  Future<void> _create() async {
    final nameCtrl = TextEditingController();
    final handleCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final picker = ImagePicker();
    String? avatarUrl;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(AppStrings.t('new_channel')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            GestureDetector(
              onTap: () async {
                final img = await picker.pickImage(
                    source: ImageSource.gallery, maxWidth: 800);
                if (img == null) return;
                final bytes = await img.readAsBytes();
                final tmpId =
                    'tmp_${DateTime.now().millisecondsSinceEpoch}';
                final url = await ChannelRepository.uploadAvatarBytes(
                    bytes, tmpId);
                setD(() => avatarUrl = url);
              },
              child: CircleAvatar(
                radius: 36,
                backgroundImage: avatarUrl != null
                    ? NetworkImage(avatarUrl!)
                    : null,
                child: avatarUrl == null
                    ? const Icon(Icons.add_photo_alternate, size: 28)
                    : null,
              ),
            ),
            TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                    labelText: AppStrings.t('channel_name'))),
            TextField(
                controller: handleCtrl,
                decoration: InputDecoration(
                    labelText: AppStrings.t('channel_handle'))),
            TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                    labelText: AppStrings.t('channel_email'))),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(AppStrings.t('cancel'))),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(AppStrings.t('create'))),
          ],
        ),
      ),
    );

    if (ok == true && nameCtrl.text.isNotEmpty) {
      try {
        final c = await ChannelRepository.createChannel(
          nameCtrl.text.trim(),
          handleCtrl.text.trim(),
          email: emailCtrl.text.trim().isEmpty
              ? null
              : emailCtrl.text.trim(),
        );
        if (avatarUrl != null) {
          await ChannelRepository.updateChannel(c.id,
              avatarUrl: avatarUrl);
        }
        setState(() {});
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(
                  e.toString().replaceAll('Exception: ', ''))));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppStrings.t('my_channels'))),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: _create,
            icon: const Icon(Icons.add),
            label: Text(AppStrings.t('new_channel'))),
        body: FutureBuilder<List<Channel>>(
          future: ChannelRepository.myChannels(),
          builder: (context, snap) {
            if (!snap.hasData) return AppStates.loading();
            if (snap.data!.isEmpty) {
              return AppStates.empty(
                  title: AppStrings.t('no_channels'),
                  subtitle: AppStrings.t('no_channels_sub'),
                  icon: Icons.video_library_outlined);
            }
            return ListView.builder(
              itemCount: snap.data!.length,
              itemBuilder: (_, i) {
                final c = snap.data![i];
                return Card(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  child: ListTile(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                ChannelProfileScreen(channel: c))),
                    leading: CircleAvatar(
                        backgroundImage: c.avatarUrl != null
                            ? NetworkImage(c.avatarUrl!)
                            : null,
                        child: c.avatarUrl == null
                            ? const Icon(Icons.tv)
                            : null),
                    title: Row(children: [
                      Flexible(
                          child: Text(c.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700))),
                      if (c.verified) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified,
                            size: 16, color: AppColors.primary),
                      ],
                    ]),
                    subtitle: Text('@${c.handle}'
                        '${c.email != null ? ' • ${c.email}' : ''}'),
                    trailing: Row(
                        mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        tooltip: AppStrings.t('edit_profile_title'),
                        icon: const Icon(Icons.edit_outlined,
                            size: 20, color: AppColors.primary),
                        onPressed: () async {
                          await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      EditChannelScreen(channel: c)));
                          setState(() {});
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.red),
                        onPressed: () async {
                          await ChannelRepository.deleteChannel(c.id);
                          setState(() {});
                        },
                      ),
                    ]),
                  ),
                );
              },
            );
          },
        ),
      );
}