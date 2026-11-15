// SPEC.md section 10.7 - Subscription Page.
//
// Halaman custom dalam app: perbandingan tabel fitur Gratis vs Premium
// plus harga (harga diskon Rp13.999/bulan dari harga normal Rp34.999).
//
// KENAPA "Subscribe" TIDAK AKTIF
// ------------------------------
// SPEC section 10.7 menyebut tombol "Subscribe" memicu Google Play Billing
// dialog native. Billing adalah Fase 5 dan belum ada sama sekali - tidak
// ada `android.permission.BILLING` di manifest, tidak ada plugin billing,
// tidak ada purchase token. Jadi tombolnya ada tapi benar-benar nonaktif
// (`onPressed: null`), dengan alasan yang ditulis terbuka di layar.
//
// MenEnabledkan tombol tanpa Billing di belakangnya akan menghasilkan apa
// yang paling buruk: dialog purchases-asli yang gagal, atau - lebih buruk
// lagi - pengguna mengira sudah berlangganan. Tombol nonaktif yang
// jujur lebih baik daripada tombol yang menipu.
//
// Harga diambil dari `PricingPlan` agar konsisten dengan modal Premium.
// Keputusan harga produk dicatat di SPEC.md section 5.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/onboarding/premium_sheet.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_card.dart';
import 'package:domark/views/widgets/app_line_art.dart';
import 'package:domark/views/widgets/app_premium_badge.dart';
import 'package:domark/views/widgets/app_section_header.dart';
import 'package:domark/views/widgets/page_header.dart';

/// Satu baris tabel perbandingan fitur.
///
/// [gratis] dan [premium] diisi `true` / `false` supaya tampilan tidak
/// bergantung pada string yang ditulis ulang di beberapa tempat - dan
/// supaya tabel ini bisa diuji tanpa teks.
class FeatureRow {
  const FeatureRow({
    required this.label,
    required this.gratis,
    required this.premium,
  });

  final String label;
  final bool gratis;
  final bool premium;
}

/// Tabel perbandingan, diturunkan dari tabel fitur SPEC.md section 4.
///
/// Sengaja TIDAK parsing markdown SPEC.md: file itu boleh berubah
/// redaksinya kapan saja, dan UI yang gagal diam-diam kalau format-nya
/// bergeser lebih buruk daripada tabel yang perlu disinkronkan manual.
///
/// KENAPA EKSTENSI DITULIS TANPA TITIK AWAL
/// ----------------------------------------
/// Label format tidak boleh memuat ".docx" dan sejenisnya. Titik di
/// depan ekstensi memberi Flutter kesempatan patah di dalam satu kata,
/// sehingga ".xlsx" tampil sebagai ".xl" lalu "sx" di baris berikutnya.
///
/// Menambah lebar kolom saja tidak menutup masalah ini. Pengukuran di
/// `test/subscription_layout_test.dart` menunjukkan label yang masih
/// memakai titik patah di tengah kata pada 73 dari 191 lebar kolom yang
/// diuji, dan aman pada lebar yang sisanya. Jadi patahnya berpindah
/// tempat mengikuti lebar layar, bukan hilang.
///
/// Opsi `softWrap: true` juga tidak menolong. Itu sudah nilai bawaan
/// `Text`, jadi mengaturnya tidak mengubah apa pun.
///
/// Tanpa titik, tidak ada lebar yang patah, pada skala font 1.0 sampai
/// 1.5. Huruf kapital tanpa titik juga lebih enak dibaca user awam, dan
/// bentuk yang sama sudah dipakai di badge format halaman konversi.
const List<FeatureRow> kFeatureComparison = <FeatureRow>[
  FeatureRow(
    label: 'Konversi DOCX, PPTX, XLSX, dan PDF',
    gratis: true,
    premium: true,
  ),
  FeatureRow(label: 'Jumlah file per hari', gratis: false, premium: true),
  FeatureRow(label: 'Ukuran maksimum file', gratis: false, premium: true),
  FeatureRow(
    label: 'Gabung beberapa file jadi satu',
    gratis: false,
    premium: true,
  ),
  FeatureRow(label: 'Preview sebelum disimpan', gratis: false, premium: true),
  FeatureRow(label: 'Editor hasil Markdown', gratis: false, premium: true),
  FeatureRow(
    label: 'Notifikasi saat konversi selesai',
    gratis: true,
    premium: true,
  ),
  FeatureRow(
    label: 'Resume proses gagal di tengah jalan',
    gratis: true,
    premium: true,
  ),
];

/// Keterangan nilai `gratis` / `premium` di tabel.
///
/// [gratis: false] berarti BATAS, bukan "tidak ada". "2 file per hari"
/// lebih jujur ditulis sebagai batas daripada sebagai tanda centang yang
/// hilang, jadi batasnya ditulis terpisah di [_limitNote].
const String kFreeLimitNote =
    'Paket gratis: 2 file per hari, maksimal 10 MB per file, '
    '1 file per proses.';

class SubscriptionPage extends StatelessWidget {
  const SubscriptionPage({super.key, this.plan = PricingPlan.current});

  final PricingPlan plan;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tombol kembali, bukan tombol menu. Halaman ini di-push dari
          // halaman kuota habis dan tidak punya drawer - sebelum ada
          // `onBack` di sini, satu-satunya jalan keluar hanya back
          // sistem Android yang tidak terlihat di layar.
          AppPageHeader(
            title: l10n.subscriptionPremium,
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Center(child: AppLineArtCrown(size: 64)),
                const SizedBox(height: AppSpacing.md),
                const Center(child: AppPremiumBadge()),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'DoMark Premium',
                  textAlign: TextAlign.center,
                  style: AppTypography.h2.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.premiumSummary,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                SectionHeader(l10n.subscriptionComparison),
                _ComparisonTable(plan: plan),

                const SizedBox(height: AppSpacing.lg),
                SectionHeader(l10n.subscriptionPrice),
                _PriceCard(plan: plan),

                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: l10n.premiumSubscribe,
                  variant: AppButtonVariant.premium,
                  // Sengaja null: Billing belum ada (Fase 5). Lihat catatan
                  // di kepala berkas.
                  onPressed: null,
                ),
                const SizedBox(height: AppSpacing.sm),
                _BillingNotice(),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lebar kolom tanda pada tabel perbandingan.
///
/// Diperkecil dari 62/74 menjadi 52/64. Tujuannya bukan membuat label muat
/// dalam satu baris. [_ComparisonTable] menjelaskan bahwa lebar saja tidak
/// cukup untuk itu. Tujuannya memberi ruang: kedua kolom ini hanya memuat
/// satu ikon 18px, sedangkan lebar lama memakan 136dp, lebih dari separuh
/// ruang di dalam kartu pada layar 320dp. Ruang itu kepunyaan label.
///
/// Angka ini juga mengikat `test/subscription_layout_test.dart`: label
/// dirender pada lebar yang tersisa setelah kolom ini dikurangi, dan tes
/// memeriksa apakah ada patah di dalam kata.
const double _gratisColumnWidth = 52;
const double _premiumColumnWidth = 64;

/// Jarak antar kolom tanda, memakai skala spacing yang sudah ada.
const double _columnGap = AppSpacing.xs;

class _ComparisonTable extends StatelessWidget {
  const _ComparisonTable({required this.plan});

  final PricingPlan plan;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.subscriptionFeature,
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: _columnGap),
              _ColumnHead(
                width: _gratisColumnWidth,
                label: l10n.subscriptionFree,
                color: colors.textSecondary,
              ),
              const SizedBox(width: _columnGap),
              _ColumnHead(
                width: _premiumColumnWidth,
                label: l10n.subscriptionPremium,
                color: colors.premium,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Divider(height: 1, color: colors.border),
          for (final row in kFeatureComparison) ...[
            const SizedBox(height: AppSpacing.sm),
            _FeatureRowLine(row: row),
          ],
          const SizedBox(height: AppSpacing.sm),
          Divider(height: 1, color: colors.border),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.subscriptionFreeLimitNote,
            style: AppTypography.caption.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Judul kolom tanda, di dalam lebar kolomnya sendiri.
///
/// `FittedBox` dengan `maxLines: 1` membuat judul menyusut kalau font
/// diperbesar, bukan patah di dalam kata. Tanpa itu, "Premium" pada
/// skala font 1.5 tidak muat di 64dp dan turun ke baris kedua. Melindungi
/// satu cacat sambil membuka cacat lain bukan hasil yang baik.
class _ColumnHead extends StatelessWidget {
  const _ColumnHead({
    required this.width,
    required this.label,
    required this.color,
  });

  final double width;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          textAlign: TextAlign.center,
          style: AppTypography.caption.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _FeatureRowLine extends StatelessWidget {
  const _FeatureRowLine({required this.row});

  final FeatureRow row;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final localizedLabel = switch (row.label) {
      'Konversi DOCX, PPTX, XLSX, dan PDF' =>
        l10n.subscriptionFeatureConversion,
      'Jumlah file per hari' => l10n.subscriptionFeatureDailyCount,
      'Ukuran maksimum file' => l10n.subscriptionFeatureMaxSize,
      'Gabung beberapa file jadi satu' => l10n.subscriptionFeatureMerge,
      'Preview sebelum disimpan' => l10n.subscriptionFeaturePreview,
      'Editor hasil Markdown' => l10n.subscriptionFeatureEditor,
      'Notifikasi saat konversi selesai' =>
        l10n.subscriptionFeatureNotifications,
      _ => l10n.subscriptionFeatureResume,
    };
    final limit = switch (row.label) {
      'Jumlah file per hari' => l10n.subscriptionDailyLimit,
      'Ukuran maksimum file' => l10n.subscriptionFileLimit,
      _ => '',
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                localizedLabel,
                style: AppTypography.body.copyWith(color: colors.textPrimary),
              ),
              // Batas gratis ditulis apa adanya, bukan disembunyikan di balik
              // tanda silang - "tidak tersedia" dan "ada tapi dibatasi" itu
              // dua hal berbeda bagi user.
              if (!row.gratis && limit.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  limit,
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: _columnGap),
        SizedBox(
          width: _gratisColumnWidth,
          child: _Mark(yes: row.gratis),
        ),
        const SizedBox(width: _columnGap),
        SizedBox(
          width: _premiumColumnWidth,
          child: _Mark(yes: row.premium, premium: true),
        ),
      ],
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({required this.yes, this.premium = false});

  final bool yes;
  final bool premium;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (yes) {
      // Kedua kolom memakai ikon yang sama; yang membedakan hanya warnanya.
      // Percabangan ikon yang sama-sama bernilai `LucideIcons.check` pernah
      // ada di sini dan hanya menutupi disengaja itu.
      return Icon(
        LucideIcons.check,
        size: 18,
        color: premium ? colors.premium : colors.primary,
      );
    }
    return Icon(LucideIcons.minus, size: 18, color: colors.textSecondary);
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.plan});

  final PricingPlan plan;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // `Wrap`, bukan `Row`. Ketiga bagian ini tidak punya
                // faktor flex apa pun, jadi pada layar 320dp dengan
                // font diperbesar 1.5, barisnya meluber 28px ke kanan
                // dan harga reguler jadi tidak terlihat. `Wrap` memberi
                // harga reguler baris sendiri hanya di kondisi itu,
                // dan tetap satu baris di kondisi normal.
                //
                // `Wrap` tidak punya baseline, jadi penyelarasan
                // digeser ke bawah. Untuk teks bergaris coret itu
                // justru terbaca rapi, bukan compensar.
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: AppSpacing.xs,
                  runSpacing: 0,
                  children: [
                    Text(
                      plan.formattedDiscounted,
                      style: AppTypography.h2.copyWith(color: colors.premium),
                    ),
                    Text(
                      l10n.perMonth,
                      style: AppTypography.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    Text(
                      plan.formattedOriginal,
                      style: AppTypography.caption.copyWith(
                        color: colors.textSecondary,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.discountPriceNote(
                    plan.formattedDiscounted,
                    plan.formattedOriginal,
                  ),
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Alasan tombol Subscribe nonaktif, ditulis terbuka.
///
/// Sengaja bukan dialog atau toast tersembunyi: user yang menekan area
/// itu perlu tahu kenapa tidak ada apa-apa yang terjadi, dan alasannya
/// adalah fitur yang belum ada - bukan error.
class _BillingNotice extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.info, size: 18, color: colors.textSecondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              l10n.subscriptionBillingNotice,
              style: AppTypography.caption.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
