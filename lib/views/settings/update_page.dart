import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/controllers/app/update_controller.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/account/account_widgets.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/skeleton.dart';

class UpdatePage extends ConsumerStatefulWidget {
  const UpdatePage({super.key});

  @override
  ConsumerState<UpdatePage> createState() => _UpdatePageState();
}

class _UpdatePageState extends ConsumerState<UpdatePage>
    with WidgetsBindingObserver {
  double? _progress;
  String? _path;
  String? _error;
  bool _needsPermission = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Kembali dari setelan "Instal aplikasi tidak dikenal".
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _needsPermission) _install();
  }

  Future<void> _run(AppRelease release) async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _progress = 0;
      _error = null;
    });
    try {
      final path = await ref
          .read(updateServiceProvider)
          .download(
            release,
            onProgress: (p) {
              if (mounted) setState(() => _progress = p);
            },
          );
      if (!mounted) return;
      setState(() {
        _path = path;
        _progress = null;
      });
      await _install();
    } on UpdateException catch (e) {
      if (!mounted) return;
      setState(() {
        _progress = null;
        _error = switch (e.failure) {
          UpdateFailure.download => l10n.updateErrDownload,
          UpdateFailure.checksum => l10n.updateErrChecksum,
          UpdateFailure.signature => l10n.updateErrSignature,
        };
      });
    }
  }

  Future<void> _install() async {
    final path = _path;
    if (path == null) return;
    final platform = ref.read(updateServiceProvider).platform;
    final allowed = await platform.canInstall();
    if (!mounted) return;
    setState(() => _needsPermission = !allowed);
    if (allowed) await platform.install(path);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final check = ref.watch(availableUpdateProvider);
    final release = check.value;
    return AccountScaffold(
      title: l10n.updateTitle,
      children: [
        if (check.isLoading)
          const DmSkeletonList(rows: 2)
        else if (release == null) ...[
          DmNote(icon: LucideIcons.check, text: l10n.updateNone),
          AppButton(
            label: l10n.updateCheck,
            variant: AppButtonVariant.secondary,
            onPressed: () => ref.invalidate(availableUpdateProvider),
          ),
        ] else ...[
          DmCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DmText(
                  l10n.updateAvailable(release.version),
                  size: 19,
                  weight: FontWeight.w700,
                ),
                DmText(
                  l10n.updateSize(
                    (release.sizeBytes / (1024 * 1024)).toStringAsFixed(0),
                  ),
                  size: 13.5,
                ),
              ],
            ),
          ),
          DmText(l10n.updateNote, size: 13.5),
          if (_error != null)
            Semantics(
              liveRegion: true,
              child: DmNote(
                icon: LucideIcons.circleAlert,
                text: _error!,
                tone: DmTone.error,
              ),
            ),
          if (_progress != null) ...[
            LinearProgressIndicator(
              value: _progress,
              semanticsLabel: l10n.updateDownloading,
            ),
            DmText(
              '${l10n.updateDownloading} ${(_progress! * 100).round()}%',
              size: 13.5,
            ),
          ] else if (_needsPermission) ...[
            DmNote(icon: LucideIcons.shield, text: l10n.updatePermission),
            AppButton(
              label: l10n.updateOpenSettings,
              onPressed: () => ref
                  .read(updateServiceProvider)
                  .platform
                  .openInstallSettings(),
            ),
          ] else
            AppButton(
              label: _path == null ? l10n.updateDownload : l10n.updateInstall,
              icon: LucideIcons.download,
              size: AppButtonSize.large,
              onPressed: () => _path == null ? _run(release) : _install(),
            ),
        ],
      ],
    );
  }
}
