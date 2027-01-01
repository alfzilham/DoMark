// SPEC.md section 8 - Struktur Navigasi.
//
// Bottom navigation 4 tab: Home/Convert, Riwayat, Editor, Settings.
// Sidebar/drawer: profil/akun, subscription detail, tentang aplikasi,
// bantuan/FAQ, kebijakan privasi.
//
// DESAIN CATATAN (deviasi dari DESIGN.md section 4.2, lihat laporan Fase 3):
// DESIGN.md meminta ikon "filled" untuk state tab aktif. Lucide Icons -
// satu-satunya library yang DESIGN.md section 4.2 tetapkan - memang
// tidak punya varian filled sama sekali (seluruh ikonnya outline, itu
// sifat intrinsic set-nya). Deviasi: state aktif dibedakan lewat
//   1. warna `primary` (DESIGN.md section 2 memang sudah menentukan
//      `primary` untuk "ikon aktif"), dan
//   2. stroke lebih tebal (varian bereksikusi 600 untuk aktif vs 200
//      untuk non-aktif, sesuai API thickness package tersebut).
// Efeknya konsisten dengan "filled = aktif" tanpa mengganti library.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/controllers/app/update_controller.dart';
import 'package:domark/views/settings/update_page.dart';
import 'package:domark/controllers/onboarding/current_profile_provider.dart';
import 'package:domark/controllers/app/import_cleanup_provider.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/convert/convert_page.dart';
import 'package:domark/views/editor/editor_page.dart';
import 'package:domark/views/history/history_page.dart';
import 'package:domark/views/settings/settings_page.dart';
import 'package:domark/views/navigation/app_routes.dart';
import 'package:domark/views/navigation/drawer_items.dart';
import 'package:domark/views/widgets/app_line_art.dart';
import 'package:domark/views/widgets/dm_kit.dart';

/// Key elemen yang boleh disorot App Tour (SPEC.md section 9 step 3).
class TourAnchors {
  const TourAnchors({
    required this.convertCta,
    required this.tabHistory,
    required this.tabEditor,
    required this.tabSettings,
  });

  final GlobalKey convertCta;
  final GlobalKey tabHistory;
  final GlobalKey tabEditor;
  final GlobalKey tabSettings;

  static TourAnchors create() => TourAnchors(
    convertCta: GlobalKey(debugLabel: 'tour.convertCta'),
    tabHistory: GlobalKey(debugLabel: 'tour.tabHistory'),
    tabEditor: GlobalKey(debugLabel: 'tour.tabEditor'),
    tabSettings: GlobalKey(debugLabel: 'tour.tabSettings'),
  );

  Map<String, GlobalKey> asMap() => <String, GlobalKey>{
    'convertCta': convertCta,
    'tabHistory': tabHistory,
    'tabEditor': tabEditor,
    'tabSettings': tabSettings,
  };
}

/// Permintaan dari halaman yang di-push (di atas shell) ke shell.
enum ShellRequest { openHistory, pickFile }

final ValueNotifier<ShellRequest?> shellRequests = ValueNotifier(null);

/// Mode pilih Riwayat: navigasi bawah disembunyikan (board "select").
final ValueNotifier<bool> historySelecting = ValueNotifier(false);

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, this.tourAnchors});

  /// Tinggi bottom nav termasuk FAB yang menonjol. Diekspos supaya overlay
  /// (App Tour) bisa menyisakan ruang yang sama.
  static const double bottomNavHeight = 98;

  /// Kalau null, App Tour tidak bisa menyorot elemen nyata dan akan
  /// memakai fallback panel full-screen.
  final TourAnchors? tourAnchors;

  @override
  ConsumerState<AppShell> createState() => AppShellState();
}

class AppShellState extends ConsumerState<AppShell> {
  int _index = 0;

  /// Tab yang dilalui sebelum yang sekarang, untuk back sistem.
  final _trail = <int>[];
  final _convertPageKey = GlobalKey<ConvertPageState>();

  /// Lebar mulai rail tablet (DESIGN.md: tablet mulai 700).
  static const double railBreakpoint = kTabletBreakpoint;

  /// Dipanggil dari dalam tab (misal tombol CTA empty state Riwayat) untuk
  /// pindah tab tanpa memunculkan navigator baru.
  static void goToTab(BuildContext context, AppTab tab) {
    context.findAncestorStateOfType<AppShellState>()?.select(tab);
  }

  @override
  void initState() {
    super.initState();
    shellRequests.value = null;
    historySelecting.value = false;
    shellRequests.addListener(_onShellRequest);
    ref.read(importCleanupProvider);
  }

  @override
  void dispose() {
    shellRequests.removeListener(_onShellRequest);
    super.dispose();
  }

  void _onShellRequest() {
    final request = shellRequests.value;
    if (request == null) return;
    shellRequests.value = null;
    switch (request) {
      case ShellRequest.openHistory:
        select(AppTab.history);
      case ShellRequest.pickFile:
        select(AppTab.convert);
        _convertPageKey.currentState?.startFromBottomBar();
    }
  }

  void select(AppTab tab) {
    if (!mounted || _index == tab.index) return;
    setState(() {
      _trail
        ..remove(tab.index)
        ..add(_index);
      if (tab == AppTab.convert) _trail.clear();
      _index = tab.index;
    });
  }

  /// Back di shell: tutup mode pilih, lalu tab sebelumnya. Aplikasi hanya
  /// tertutup dari Beranda.
  void _onBack(bool didPop, Object? result) {
    if (didPop) return;
    if (historySelecting.value) {
      historySelecting.value = false;
      return;
    }
    setState(() => _index = _trail.isEmpty ? 0 : _trail.removeLast());
  }

  void _announceUpdate(AppRelease release) {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.updateAvailable(release.version)),
        duration: const Duration(seconds: 10),
        // Tanpa ini SnackBar beraksi tidak pernah hilang sendiri.
        persist: false,
        action: SnackBarAction(
          label: l10n.updateOpen,
          onPressed: () => navigator.push(
            MaterialPageRoute<void>(builder: (_) => const UpdatePage()),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final anchors = widget.tourAnchors;
    final profile = ref.watch(currentProfileProvider).value;
    ref.listen(availableUpdateProvider, (_, next) {
      final release = next.value;
      if (release != null) _announceUpdate(release);
    });
    final isWide =
        MediaQuery.sizeOf(context).width >= AppShellState.railBreakpoint;

    // DESIGN.md section 4.4: transisi navigasi lain di luar liquid fill
    // TIDAK dikustomisasi, jadi pakai fade bawaan IndexedStack.
    final pages = <Widget>[
      ConvertPage(key: _convertPageKey),
      const HistoryPage(),
      const EditorPage(),
      const SettingsPage(),
    ];

    Future<void> convert() async {
      await _convertPageKey.currentState?.startFromBottomBar();
    }

    final scaffold = Scaffold(
      backgroundColor: colors.background,
      endDrawerEnableOpenDragGesture: false,
      endDrawer: AppDrawer(
        profile: profile,
        onProfileTap: () => select(AppTab.settings),
      ),
      body: ValueListenableBuilder<bool>(
        valueListenable: historySelecting,
        builder: (context, selecting, content) {
          final hideNav = selecting && AppTab.values[_index] == AppTab.history;
          final showRail = isWide && !hideNav;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showRail)
                _NavRail(
                  current: AppTab.values[_index],
                  onSelect: select,
                  onConvert: convert,
                  anchors: anchors,
                ),
              Expanded(
                key: const ValueKey('shell-content'),
                child: SafeArea(left: !showRail, child: content!),
              ),
            ],
          );
        },
        // IndexedStack, bukan PageView: tiap tab harus mempertahankan
        // scroll dan state-nya sendiri saat user pindah-pindah tab.
        child: IndexedStack(index: _index, children: pages),
      ),
      bottomNavigationBar: isWide
          ? null
          : ValueListenableBuilder<bool>(
              valueListenable: historySelecting,
              builder: (context, selecting, nav) =>
                  selecting && AppTab.values[_index] == AppTab.history
                  ? const SizedBox.shrink()
                  : nav!,
              child: _BottomNav(
                current: AppTab.values[_index],
                onSelect: select,
                onConvert: convert,
                anchors: anchors,
              ),
            ),
    );
    return ValueListenableBuilder<bool>(
      valueListenable: historySelecting,
      builder: (context, selecting, child) => PopScope<Object?>(
        canPop: _index == 0 && !selecting,
        onPopInvokedWithResult: _onBack,
        child: child!,
      ),
      child: scaffold,
    );
  }
}

/// Tombol konversi bulat 64 dengan cincin warna latar.
class DmConvertFab extends StatelessWidget {
  const DmConvertFab({super.key, required this.onPressed, this.heroTag});

  final VoidCallback onPressed;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: colors.background,
        shape: BoxShape.circle,
      ),
      child: SizedBox(
        width: 54,
        height: 54,
        child: FloatingActionButton(
          heroTag: heroTag,
          tooltip: AppLocalizations.of(context).actionStartConversion,
          onPressed: onPressed,
          elevation: 3,
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          shape: const CircleBorder(),
          child: const Icon(LucideIcons.plus600, size: 27),
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.current,
    required this.onSelect,
    required this.onConvert,
    required this.anchors,
  });

  final AppTab current;
  final ValueChanged<AppTab> onSelect;
  final Future<void> Function() onConvert;
  final TourAnchors? anchors;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Widget item(AppTab tab, [GlobalKey? anchor]) => Expanded(
      child: _NavItem(
        tab: tab,
        isActive: current == tab,
        onTap: onSelect,
        anchorKey: anchor,
      ),
    );

    // Label nav dibatasi 1.3x supaya empat tab tetap muat berdampingan.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Stack(
        key: const Key('bottom-nav'),
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 22),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                border: Border.all(color: colors.border),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
                  child: Row(
                    children: [
                      item(AppTab.convert),
                      item(AppTab.history, anchors?.tabHistory),
                      const SizedBox(width: 72),
                      item(AppTab.editor, anchors?.tabEditor),
                      item(AppTab.settings, anchors?.tabSettings),
                    ],
                  ),
                ),
              ),
            ),
          ),
          KeyedSubtree(
            key: anchors?.convertCta,
            child: DmConvertFab(
              heroTag: 'bottom-nav-convert',
              onPressed: onConvert,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.isActive,
    required this.onTap,
    this.anchorKey,
  });

  final AppTab tab;
  final bool isActive;
  final ValueChanged<AppTab> onTap;
  final GlobalKey? anchorKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final color = isActive ? colors.textPrimary : colors.textSecondary;

    return Semantics(
      selected: isActive,
      button: true,
      label: tab.labelFor(l10n),
      excludeSemantics: true,
      onTap: () => onTap(tab),
      child: InkWell(
        key: anchorKey,
        onTap: () => onTap(tab),
        borderRadius: BorderRadius.circular(18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isActive ? colors.goldSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Icon(
                  tab.iconFor(isActive: isActive),
                  size: 21,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  tab.labelFor(l10n),
                  maxLines: 1,
                  style: AppTypography.caption.copyWith(
                    color: color,
                    fontSize: 11.5,
                    height: 1.3,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rail kiri untuk tablet (handoff bagian 5 dan 7): lebar 104, mark, FAB
/// konversi, lalu 4 tab. Menggantikan bottom nav.
class _NavRail extends StatelessWidget {
  const _NavRail({
    required this.current,
    required this.onSelect,
    required this.onConvert,
    required this.anchors,
  });

  final AppTab current;
  final ValueChanged<AppTab> onSelect;
  final Future<void> Function() onConvert;
  final TourAnchors? anchors;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final anchorFor = {
      AppTab.history: anchors?.tabHistory,
      AppTab.editor: anchors?.tabEditor,
      AppTab.settings: anchors?.tabSettings,
    };

    // Rail menyentuh tepi atas dan bawah layar, seperti di board: status
    // bar menimpa latarnya, hanya isinya yang menghindar.
    final inset = MediaQuery.paddingOf(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Container(
        key: const Key('nav-rail'),
        width: 104,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.horizontal(
            right: Radius.circular(AppRadii.sheet),
          ),
          border: Border.all(color: colors.border),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            top: math.max(28, inset.top + 4),
            bottom: 28 + inset.bottom,
          ),
          child: Column(
            children: [
              const AppLineArtLogo(size: 40),
              const SizedBox(height: 22),
              KeyedSubtree(
                key: anchors?.convertCta,
                child: DmConvertFab(
                  heroTag: 'rail-convert',
                  onPressed: onConvert,
                ),
              ),
              const SizedBox(height: 22),
              for (final tab in AppTab.values) ...[
                SizedBox(
                  width: 84,
                  child: _NavItem(
                    tab: tab,
                    isActive: current == tab,
                    onTap: onSelect,
                    anchorKey: anchorFor[tab],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
