import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_utils.dart';
import '../../providers/settings_provider.dart';
import '../../providers/sync_provider.dart';
import '../shell/pin_lock_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _urlController;
  bool _testing = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    final url = _urlController.text.trim().replaceAll(RegExp(r'/+$'), '');
    await ref.read(settingsProvider.notifier).setServerUrl(url);
    setState(() => _testing = true);
    try {
      final ok = await ref.read(syncRepositoryProvider).testConnection(url);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Connected to sync server!' : 'Server unhealthy'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connection failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _setupPin() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (ctx) => PinLockScreen(
          title: 'Set 4-Digit PIN',
          subtitle: 'Required when opening the app',
          onCancel: () => Navigator.of(ctx).pop(),
          onCompleted: (pin) async {
            await ref.read(settingsProvider.notifier).setPin(pin);
            if (ctx.mounted) Navigator.of(ctx).pop();
            return null;
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final syncState = ref.watch(syncControllerProvider);

    if (!_initialized) {
      _urlController.text = settings.serverUrl;
      _initialized = true;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sync Server (LAN / Tailscale)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _urlController,
                  decoration: const InputDecoration(
                    labelText: 'Server URL',
                    hintText: 'http://192.168.1.100:8000',
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _testing ? null : _testConnection,
                      icon: const Icon(Icons.wifi_find_outlined, size: 18),
                      label: Text(_testing ? 'Testing...' : 'Save & Test'),
                    ),
                    FilledButton.icon(
                      onPressed: syncState.badge == SyncBadgeState.syncing
                          ? null
                          : () async {
                              await ref
                                  .read(settingsProvider.notifier)
                                  .setServerUrl(_urlController.text);
                              final ok = await ref
                                  .read(syncControllerProvider.notifier)
                                  .syncNow();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok ? 'Sync complete' : 'Sync failed (offline)',
                                  ),
                                ),
                              );
                            },
                      icon: const Icon(Icons.sync, size: 18),
                      label: const Text('Sync Now'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  settings.lastSyncedAt != null
                      ? 'Last synced: ${AppDateUtils.shortDateTime.format(settings.lastSyncedAt!.toLocal())}'
                      : 'Never synced yet',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (syncState.pendingCount > 0)
                  Text(
                    'Pending local changes: ${syncState.pendingCount}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Appearance',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('System'),
                      icon: Icon(Icons.brightness_auto_outlined),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Light'),
                      icon: Icon(Icons.light_mode_outlined),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('Dark'),
                      icon: Icon(Icons.dark_mode_outlined),
                    ),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (selected) {
                    ref
                        .read(settingsProvider.notifier)
                        .setThemeMode(selected.first);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: SwitchListTile(
            title: const Text('4-Digit PIN Lock'),
            subtitle: Text(
              settings.hasPin
                  ? 'PIN protection is enabled'
                  : 'Protect app launch with a 4-digit PIN',
            ),
            value: settings.hasPin,
            onChanged: (enabled) async {
              if (enabled) {
                await _setupPin();
              } else {
                await ref.read(settingsProvider.notifier).clearPin();
              }
            },
          ),
        ),
      ],
    );
  }
}
