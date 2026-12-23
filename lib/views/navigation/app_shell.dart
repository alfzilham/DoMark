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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/controllers/onboarding/current_profile_provider.dart';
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

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, this.tourAnchors});

  /// Tinggi bottom nav. Diekspos supaya overlay (App Tour) bisa menyisakan
  /// ruang yang sama - kalau tidak, tombol aksi tour menimpa tab yang
  /// justru sedang disorot.
  static const double bottomNavHeight = 64;

  /// Kalau null, App Tour tidak bisa menyorot elemen nyata dan akan
  /// memakai fallback panel full-screen.
  final TourAnchors? tourAnchors;

  @override
  ConsumerState<AppShell> createState() => AppShellState();
}

class AppShellState extends ConsumerState<AppShell> {
  int _index = 0;
  final _convertPageKey = GlobalKey<ConvertPageState>();

  /// Lebar mulai rail tablet: handoff bagian 7 (834 = lebar tablet).
  static const double railBreakpoint = 834;

  /// Dipanggil dari dalam tab (misal tombol CTA empty state Riwayat) untuk
  /// pindah tab tanpa memunculkan navigator baru.
  static void goToTab(BuildContext context, AppTab tab) {
    context.findAncestorStateOfType<AppShellState>()?.select(tab);
  }

  void select(AppTab tab) {
    if (!mounted || _index == tab.index) return;
    setState(() => _index = tab.index);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final anchors = widget.tourAnchors;
    final profile = ref.watch(currentProfileProvider).value;
    final isWide =
        MediaQuery.sizeOf(context).width >= AppShellState.railBreakpoint;

    // DESIGN.md section 4.4: transisi navigasi lain di luar liquid fill
    // TIDAK dikustomisasi, jadi pakai fade bawaan IndexedStack.
    final pages = <Widget>[
      ConvertPage(key: _convertPageKey, tourAnchorKey: anchors?.convertCta),
      HistoryPage(tourAnchorKey: anchors?.tabHistory),
      EditorPage(tourAnchorKey: anchors?.tabEditor),
      SettingsPage(tourAnchorKey: anchors?.tabSettings),
    ];

    return Scaffold(
      backgroundColor: colors.background,
      drawer: isWide ? null : AppDrawer(profile: profile),
      body: SafeArea(
        // IndexedStack, bukan PageView: tiap tab harus mempertahankan
        // scroll & state-nya sendiri saat user pindah-pindah tab.
        child: Row(
          children: [
            if (isWide)
              _NavRail(
                current: AppTab.values[_index],
                onSelect: (t) => select(t),
                onConvert: () async {
                  await _convertPageKey.currentState?.startFromBottomBar();
                },
              ),
            Expanded(child: IndexedStack(index: _index, children: pages)),
          ],
        ),
      ),
      bottomNavigationBar: isWide
          ? null
          : _BottomNav(
              current: AppTab.values[_index],
              onSelect: (t) => select(t),
              onConvert: () async {
                await _convertPageKey.currentState?.startFromBottomBar();
              },
              anchors: anchors,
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
    final l10n = AppLocalizations.of(context);

    return Container(
      key: const Key('bottom-nav'),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          // DESIGN.md section 7: tinggi baris cukup memberi 48dp+ per ikon.
          height: AppShell.bottomNavHeight,
          child: Row(
            children: [
              _NavItem(
                tab: AppTab.convert,
                isActive: current == AppTab.convert,
                onTap: onSelect,
              ),
              _NavItem(
                tab: AppTab.history,
                isActive: current == AppTab.history,
                onTap: onSelect,
                anchorKey: anchors?.tabHistory,
              ),
              Expanded(
                child: Center(
                  child: Transform.translate(
                    offset: const Offset(0, -8),
                    child: FloatingActionButton(
                      heroTag: 'bottom-nav-convert',
                      tooltip: l10n.actionStartConversion,
                      onPressed: onConvert,
                      child: const Icon(LucideIcons.fileText),
                    ),
                  ),
                ),
              ),
              _NavItem(
                tab: AppTab.editor,
                isActive: current == AppTab.editor,
                onTap: onSelect,
                anchorKey: anchors?.tabEditor,
              ),
              _NavItem(
                tab: AppTab.settings,
                isActive: current == AppTab.settings,
                onTap: onSelect,
                anchorKey: anchors?.tabSettings,
              ),
            ],
          ),
        ),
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

    return Expanded(
      child: Semantics(
        selected: isActive,
        button: true,
        label: tab.labelFor(l10n),
        excludeSemantics: true,
        onTap: () => onTap(tab),
        child: InkWell(
          key: anchorKey,
          onTap: () => onTap(tab),
          // Bar 64dp memberi ruang label saat skala teks sistem diperbesar.
          child: SizedBox(
            height: AppShell.bottomNavHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handoff bagian 5: tab aktif berlatar goldsoft.
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isActive ? colors.goldSoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                  ),
                  child: Icon(
                    tab.iconFor(isActive: isActive),
                    size: 20,
                    color: color,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  tab.labelFor(l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: color,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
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
  });

  final AppTab current;
  final ValueChanged<AppTab> onSelect;
  final Future<void> Function() onConvert;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);

    return Container(
      key: const Key('nav-rail'),
      width: 104,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.horizontal(
          right: Radius.circular(AppRadii.sheet),
        ),
        border: Border(right: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.lg),
            const AppLineArtLogo(size: 40),
            const SizedBox(height: AppSpacing.lg),
            FloatingActionButton(
              heroTag: 'rail-convert',
              tooltip: l10n.actionStartConversion,
              onPressed: onConvert,
              child: const Icon(LucideIcons.fileText),
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final tab in AppTab.values)
              _RailItem(
                tab: tab,
                isActive: current == tab,
                onTap: onSelect,
              ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.tab,
    required this.isActive,
    required this.onTap,
  });

  final AppTab tab;
  final bool isActive;
  final ValueChanged<AppTab> onTap;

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
        onTap: () => onTap(tab),
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isActive ? colors.goldSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadii.control),
                ),
                child: Icon(
                  tab.iconFor(isActive: isActive),
                  size: 22,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                tab.labelFor(l10n),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: color,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
