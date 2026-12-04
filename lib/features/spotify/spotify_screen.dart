import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melody/data/spotify/spotify_api.dart';
import 'package:melody/data/spotify/spotify_auth.dart';
import 'package:melody/data/spotify/spotify_settings.dart';
import 'package:melody/features/settings/widgets/section_header.dart';
import 'package:melody/features/spotify/spotify_controller.dart';
import 'package:melody/l10n/l10n.dart';
import 'package:melody/player/spotify_mirror.dart';

/// Text for a Spotify playback error.
String spotifyErrorText(AppLocalizations l10n, SpotifyError error) =>
    switch (error) {
      SpotifyError.signedOut => l10n.spotifyErrorSignedOut,
      SpotifyError.premiumRequired => l10n.spotifyErrorPremium,
      SpotifyError.noDevice => l10n.spotifyErrorNoDevice,
      SpotifyError.volumeUnsupported => l10n.spotifyErrorVolume,
      SpotifyError.rateLimited => l10n.spotifyErrorRateLimited,
      SpotifyError.network => l10n.spotifyErrorNetwork,
      SpotifyError.other => l10n.spotifyErrorOther,
    };

String _loginErrorText(AppLocalizations l10n, SpotifyLoginError error) =>
    switch (error) {
      SpotifyLoginError.denied => l10n.spotifyLoginDenied,
      SpotifyLoginError.portBusy => l10n.spotifyLoginPortBusy,
      SpotifyLoginError.timeout => l10n.spotifyLoginTimeout,
      SpotifyLoginError.rejected => l10n.spotifyLoginRejected,
    };

/// Connects a Spotify account and sets up playing along on Spotify.
class SpotifyScreen extends ConsumerWidget {
  /// Creates the screen.
  const SpotifyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final account = ref.watch(spotifyAccountProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.spotifySection)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(l10n.spotifySyncBody),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(l10n.spotifyRequirements),
                  ),
                ),
              ),
              switch (account) {
                AsyncData(value: final profile?) => _Connected(profile),
                AsyncData() => const _Setup(),
                AsyncError(:final error) => Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.error_outline),
                      title: Text(
                        error is SpotifyException
                            ? spotifyErrorText(l10n, error.error)
                            : l10n.spotifyErrorOther,
                      ),
                    ),
                    const _Setup(),
                  ],
                ),
                _ => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _Setup extends ConsumerStatefulWidget {
  const _Setup();

  @override
  ConsumerState<_Setup> createState() => _SetupState();
}

class _SetupState extends ConsumerState<_Setup> {
  late final _clientId = TextEditingController(
    text: ref.read(spotifySettingsControllerProvider).clientId,
  );
  bool _busy = false;

  @override
  void dispose() {
    _clientId.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (_clientId.text.trim().isEmpty) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.spotifyClientIdNeeded)),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(spotifyAccountProvider.notifier)
          .connect(_clientId.text, donePage: l10n.spotifyDonePage);
      messenger.showSnackBar(SnackBar(content: Text(l10n.spotifyConnected)));
    } on SpotifyLoginException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(_loginErrorText(l10n, e.error))),
      );
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.spotifyErrorNetwork)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(l10n.spotifySetup),
        ListTile(
          leading: const CircleAvatar(child: Text('1')),
          title: Text(l10n.spotifyStep1),
          subtitle: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(Icons.open_in_new),
              label: Text(l10n.spotifyOpenDashboard),
              onPressed: () => unawaited(
                ref.read(spotifyUrlOpenerProvider)(SpotifyAuth.dashboard),
              ),
            ),
          ),
        ),
        ListTile(
          leading: const CircleAvatar(child: Text('2')),
          title: Text(l10n.spotifyStep2),
          subtitle: Row(
            children: [
              Expanded(
                child: SelectableText(
                  SpotifyAuth.redirectUri,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontFamily: 'JetBrainsMono',
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.spotifyCopy,
                icon: const Icon(Icons.copy),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(
                    const ClipboardData(text: SpotifyAuth.redirectUri),
                  );
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.spotifyCopied)),
                  );
                },
              ),
            ],
          ),
        ),
        ListTile(
          leading: const CircleAvatar(child: Text('3')),
          title: Text(l10n.spotifyStep3),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _clientId,
            enabled: !_busy,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: l10n.spotifyClientId,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FilledButton.icon(
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.link),
            label: Text(l10n.spotifyConnect),
            onPressed: _busy ? null : _connect,
          ),
        ),
        if (_busy)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(l10n.spotifyConnecting, textAlign: TextAlign.center),
          ),
      ],
    );
  }
}

class _Connected extends ConsumerWidget {
  const _Connected(this.profile);

  final SpotifyProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(spotifySettingsControllerProvider);
    final controller = ref.read(spotifySettingsControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.account_circle_outlined),
          title: Text(profile.name),
          subtitle: profile.premium
              ? Text(l10n.spotifyPremium)
              : Text(l10n.spotifyNotPremium),
          trailing: TextButton(
            onPressed: () => unawaited(
              ref.read(spotifyAccountProvider.notifier).disconnect(),
            ),
            child: Text(l10n.spotifyDisconnect),
          ),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.sync),
          title: Text(l10n.spotifySync),
          value: settings.enabled,
          onChanged: (on) =>
              unawaited(controller.update((s) => s.copyWith(enabled: on))),
        ),
        const _Status(),
        SectionHeader(l10n.spotifyDevice),
        const _Devices(),
        SwitchListTile(
          secondary: const Icon(Icons.volume_off_outlined),
          title: Text(l10n.spotifyMute),
          subtitle: Text(l10n.spotifyMuteBody),
          value: settings.mute,
          onChanged: (on) =>
              unawaited(controller.update((s) => s.copyWith(mute: on))),
        ),
      ],
    );
  }
}

class _Status extends ConsumerWidget {
  const _Status();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (!ref.watch(spotifySettingsControllerProvider).enabled) {
      return const SizedBox.shrink();
    }
    final status = ref.watch(spotifyMirrorStateProvider);
    final lines = [
      if (status.playing case final title?) l10n.spotifyNowPlaying(title),
      if (status.unmatched case final title?) l10n.spotifyNotFound(title),
      if (status.error case final error?) spotifyErrorText(l10n, error),
    ];
    if (lines.isEmpty) return const SizedBox.shrink();
    return ListTile(
      leading: Icon(
        status.error == null ? Icons.check_circle_outline : Icons.error_outline,
      ),
      title: Text(lines.join('\n')),
    );
  }
}

class _Devices extends ConsumerWidget {
  const _Devices();

  static IconData _icon(String type) => switch (type.toLowerCase()) {
    'computer' => Icons.computer,
    'smartphone' => Icons.smartphone,
    'tablet' => Icons.tablet,
    'speaker' => Icons.speaker,
    'tv' => Icons.tv,
    _ => Icons.devices_other,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(spotifySettingsControllerProvider);
    final controller = ref.read(spotifySettingsControllerProvider.notifier);
    final devices = ref.watch(spotifyDevicesProvider);
    final list = devices.value ?? const <SpotifyDevice>[];
    final saved = settings.deviceId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: Icon(
            saved == null ? Icons.radio_button_checked : Icons.radio_button_off,
          ),
          title: Text(l10n.spotifyDeviceActive),
          onTap: () => unawaited(
            controller.update((s) => s.copyWith(clearDevice: true)),
          ),
        ),
        // The saved device, even while it is offline.
        if (saved != null && !list.any((d) => d.id == saved))
          ListTile(
            leading: const Icon(Icons.radio_button_checked),
            title: Text(settings.deviceName ?? saved),
            subtitle: Text(l10n.spotifyErrorNoDevice),
          ),
        for (final device in list)
          ListTile(
            leading: Icon(
              device.id == saved
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
            ),
            title: Text(device.name),
            trailing: Icon(_icon(device.type)),
            onTap: () => unawaited(
              controller.update(
                (s) => s.copyWith(deviceId: device.id, deviceName: device.name),
              ),
            ),
          ),
        if (devices case AsyncData(value: final found) when found.isEmpty)
          ListTile(title: Text(l10n.spotifyNoDevices)),
        if (devices case AsyncError(:final error))
          ListTile(
            title: Text(
              error is SpotifyException
                  ? spotifyErrorText(l10n, error.error)
                  : l10n.spotifyErrorOther,
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TextButton.icon(
              icon: devices.isLoading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
              label: Text(l10n.spotifyDevicesRefresh),
              onPressed: () => ref.invalidate(spotifyDevicesProvider),
            ),
          ),
        ),
      ],
    );
  }
}
