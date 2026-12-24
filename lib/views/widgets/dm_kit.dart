// Komponen bersama dari board desain (handoff bagian 5).
//
// Semua ukuran mengikuti board: kartu 24, baris daftar 22 (min 72), tile 34%
// dari sisi, tombol pil. Warna selalu lewat AppColors.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';

/// Lebar minimum yang dianggap tablet (rail, dua kolom, dialog tengah).
const double kTabletBreakpoint = 700;

/// Skala teks besar: tata letak berdampingan ditumpuk.
bool isLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 14;

bool isTabletWidth(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kTabletBreakpoint;

/// Bayangan lembut kartu.
List<BoxShadow> dmShadow(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return [
    BoxShadow(
      color: dark ? const Color(0x99000000) : const Color(0x59263628),
      blurRadius: 28,
      spreadRadius: -18,
      offset: Offset(0, dark ? 14 : 10),
    ),
  ];
}

/// Teks dengan gaya body sebagai dasar.
class DmText extends StatelessWidget {
  const DmText(
    this.text, {
    super.key,
    this.size = 15,
    this.weight = FontWeight.w500,
    this.color,
    this.align,
    this.maxLines,
    this.height = 1.45,
  });

  final String text;
  final double size;
  final FontWeight weight;
  final Color? color;
  final TextAlign? align;
  final int? maxLines;
  final double height;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    style: AppTypography.body.copyWith(
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: color ?? context.colors.textPrimary,
    ),
  );
}

/// Kartu permukaan dengan garis halus.
class DmCard extends StatelessWidget {
  const DmCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = AppRadii.card,
    this.onTap,
    this.borderColor,
    this.borderWidth = 1,
    this.shadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? borderColor;
  final double borderWidth;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: shadow ? dmShadow(context) : null,
      ),
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: BorderSide(
            color: borderColor ?? colors.border,
            width: borderWidth,
          ),
        ),
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}

/// Kartu hijau dengan dua cincin emas samar di kanan atas.
class DmHero extends StatelessWidget {
  const DmHero({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = AppRadii.hero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: const Alignment(-0.5, -1),
            end: const Alignment(0.5, 1),
            colors: [colors.heroStart, colors.heroEnd],
          ),
        ),
        child: Stack(
          children: [
            const _Ring(size: 220, alpha: 0.13),
            const _Ring(size: 120, alpha: 0.10),
            Padding(
              padding: padding,
              child: DefaultTextStyle.merge(
                style: TextStyle(color: colors.onHero),
                child: SizedBox(width: double.infinity, child: child),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.size, required this.alpha});

  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) => Positioned(
    right: -size / 3,
    top: -size / 2,
    child: IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: context.colors.gold.withValues(alpha: alpha),
            width: (size / 9).floorToDouble(),
          ),
        ),
      ),
    ),
  );
}

/// Warna latar dan isi sebuah tile ikon.
enum DmTone { soft, gold, terra, primary, error }

(Color, Color) toneColors(AppColors c, DmTone tone) => switch (tone) {
  DmTone.soft => (c.soft, c.textPrimary),
  DmTone.gold => (c.goldSoft, c.textPrimary),
  DmTone.terra => (c.terraSoft, c.terra),
  DmTone.primary => (c.primary, c.onPrimary),
  DmTone.error => (c.errorSoft, c.error),
};

/// Kotak membulat berisi ikon (radius 34% dari sisi).
class DmTile extends StatelessWidget {
  const DmTile(this.icon, {super.key, this.tone = DmTone.soft, this.size = 46});

  final IconData icon;
  final DmTone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = toneColors(context.colors, tone);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(size * 0.34),
        ),
        child: Icon(icon, size: size * 0.46, color: fg),
      ),
    );
  }
}

/// Tile format dokumen: DOCX, PPTX, XLSX, CSV, PDF, ZIP, MD, atau gabungan.
class DmFormatTile extends StatelessWidget {
  const DmFormatTile(this.format, {super.key, this.size = 46});

  final String format;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = switch (format.trim().toLowerCase()) {
      'docx' => (LucideIcons.fileText, DmTone.primary),
      'pptx' => (LucideIcons.presentation, DmTone.terra),
      'xlsx' => (LucideIcons.table2, DmTone.gold),
      'csv' => (LucideIcons.sheet, DmTone.gold),
      'pdf' => (LucideIcons.fileType, DmTone.soft),
      'zip' => (LucideIcons.fileArchive, DmTone.gold),
      'merge' => (LucideIcons.combine, DmTone.gold),
      _ => (LucideIcons.fileCode, DmTone.soft),
    };
    return Semantics(
      label: format.toUpperCase(),
      child: DmTile(icon, tone: tone, size: size),
    );
  }
}

/// Tombol bulat di bar atas. Area sentuh minimal 48dp.
class DmIconButton extends StatelessWidget {
  const DmIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = true,
    this.color,
    this.size = 48,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      width: size,
      height: size,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        iconSize: 21,
        style: IconButton.styleFrom(
          backgroundColor: filled ? colors.surface : Colors.transparent,
          foregroundColor: color ?? colors.textPrimary,
          side: filled ? BorderSide(color: colors.border) : null,
          shape: const CircleBorder(),
        ),
        icon: Icon(icon),
      ),
    );
  }
}

/// Pil status.
class DmPill extends StatelessWidget {
  const DmPill(this.label, {super.key, this.tone = DmTone.soft, this.icon});

  final String label;

  /// `gold` di sini berarti emas penuh (di atas kartu hijau).
  final DmTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (bg, fg) = tone == DmTone.gold
        ? (colors.gold, colors.onGold)
        : toneColors(colors, tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: DmText(
              label,
              size: 12.5,
              weight: FontWeight.w700,
              color: fg,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris daftar: tile, judul satu baris, keterangan, aksi di kanan.
class DmRow extends StatelessWidget {
  const DmRow({
    super.key,
    required this.lead,
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.trailing,
    this.onTap,
    this.selected = false,
    this.padding = 12,
  });

  final Widget lead;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool selected;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final large = isLargeText(context);
    // Pada teks besar pil status turun ke bawah keterangan supaya nama file
    // tidak terpotong habis.
    final below = large && trailing is DmPill;
    return DmCard(
      onTap: onTap,
      radius: AppRadii.listRow,
      padding: EdgeInsets.all(selected ? padding - 1 : padding),
      borderColor: selected ? colors.primary : null,
      borderWidth: selected ? 2 : 1,
      shadow: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Row(
          children: [
            lead,
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DmText(
                    title,
                    weight: FontWeight.w700,
                    maxLines: large ? 2 : 1,
                  ),
                  if (subtitle != null)
                    DmText(
                      subtitle!,
                      size: 12.5,
                      color: subtitleColor ?? colors.textSecondary,
                    ),
                  if (below) ...[const SizedBox(height: 4), trailing!],
                ],
              ),
            ),
            if (trailing != null && !below) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Judul bagian dengan tautan opsional di kanan.
class DmSectionHead extends StatelessWidget {
  const DmSectionHead(this.title, {super.key, this.link, this.onLink});

  final String title;
  final String? link;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: DmText(title, size: 17, weight: FontWeight.w700),
        ),
      ),
      if (link != null)
        TextButton(
          onPressed: onLink,
          style: TextButton.styleFrom(
            foregroundColor: context.colors.link,
            padding: const EdgeInsets.only(left: 12),
            textStyle: AppTypography.label,
          ),
          child: Text(link!),
        ),
    ],
  );
}

/// Chip pil: tinggi tampak 40, area sentuh 48.
class DmChip extends StatelessWidget {
  const DmChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.padding = 14,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// Padding kiri-kanan di dalam pil.
  final double padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
            padding: EdgeInsets.symmetric(horizontal: padding, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? colors.primary : colors.surface,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: selected ? colors.primary : colors.border,
                width: 1.5,
              ),
            ),
            child: DmText(
              label,
              size: 13,
              weight: FontWeight.w700,
              color: selected ? colors.onPrimary : colors.textPrimary,
              align: TextAlign.center,
              height: 1.3,
            ),
          ),
        ),
      ),
    );
  }
}

/// Catatan berwarna dengan ikon.
class DmNote extends StatelessWidget {
  const DmNote({
    super.key,
    required this.icon,
    required this.text,
    this.tone = DmTone.soft,
  });

  final IconData icon;
  final String text;
  final DmTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (bg, fg) = toneColors(colors, tone);
    return Semantics(
      liveRegion: tone == DmTone.error,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: 19, color: fg),
            ),
            const SizedBox(width: 11),
            Expanded(child: DmText(text, size: 14)),
          ],
        ),
      ),
    );
  }
}

/// Kartu tips emas dengan judul serif miring.
class DmTip extends StatelessWidget {
  const DmTip({super.key, required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: colors.goldSoft,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colors.gold,
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.sparkles, size: 18, color: colors.onGold),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.serif.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                DmText(text, size: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu angka ringkas (durasi, karakter, gambar).
class DmStats extends StatelessWidget {
  const DmStats(this.items, {super.key});

  /// Pasangan (nilai, label).
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: MergeSemantics(
              child: DmCard(
                radius: 20,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: DmText(
                        items[i].$1,
                        size: 21,
                        weight: FontWeight.w700,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: DmText(
                        items[i].$2,
                        size: 12,
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

/// Kolom isi halaman, dibatasi lebarnya dan diletakkan di tengah.
class DmColumn extends StatelessWidget {
  const DmColumn({
    super.key,
    required this.children,
    this.gap = 12,
    this.maxWidth = 620,
    this.padding = const EdgeInsets.fromLTRB(20, 0, 20, 20),
  });

  final List<Widget> children;
  final double gap;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(height: gap),
              children[i],
            ],
          ],
        ),
      ),
    ),
  );
}

/// Area aksi di dasar layar.
class DmBottomActions extends StatelessWidget {
  const DmBottomActions({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Center(
      heightFactor: 1,
      child: DmColumn(
        gap: 10,
        maxWidth: 520,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
        children: children,
      ),
    ),
  );
}

/// Isi di tengah layar (status kosong, progres, error). Bisa digulir.
class DmCenter extends StatelessWidget {
  const DmCenter({super.key, required this.children, this.gap = 16});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(height: gap),
              children[i],
            ],
          ],
        ),
      ),
    ),
  );
}

/// Sheet bawah di ponsel, dialog tengah (maks 460) di tablet atau bila
/// [dialog] benar.
Future<T?> showDmSheet<T>(
  BuildContext context, {
  required List<Widget> Function(BuildContext) builder,
  bool dialog = false,
  bool dismissible = true,
}) {
  final colors = context.colors;
  Widget body(BuildContext inner) => SingleChildScrollView(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in builder(inner).indexed) ...[
          if (i > 0) const SizedBox(height: 14),
          child,
        ],
      ],
    ),
  );
  if (dialog || isTabletWidth(context)) {
    return showDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      barrierColor: colors.scrim,
      builder: (inner) => Dialog(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.dialog),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(padding: const EdgeInsets.all(24), child: body(inner)),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    useSafeArea: true,
    backgroundColor: colors.background,
    barrierColor: colors.scrim,
    builder: (inner) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 14),
            Flexible(child: body(inner)),
          ],
        ),
      ),
    ),
  );
}

/// Markdown mentah: baris heading berwarna terra.
class DmRawMarkdown extends StatelessWidget {
  const DmRawMarkdown(
    this.markdown, {
    super.key,
    this.maxLines,
    this.size = 13.5,
    this.selectable = false,
  });

  final String markdown;
  final int? maxLines;
  final double size;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    var lines = markdown.split('\n');
    if (maxLines != null && lines.length > maxLines!) {
      lines = lines.sublist(0, maxLines);
    }
    final style = AppTypography.rawMarkdown.copyWith(
      fontSize: size,
      height: 1.7,
      color: colors.textPrimary,
    );
    final span = TextSpan(
      style: style,
      children: [
        for (var i = 0; i < lines.length; i++)
          TextSpan(
            text: i == lines.length - 1 ? lines[i] : '${lines[i]}\n',
            style: lines[i].startsWith('#')
                ? TextStyle(color: colors.terra, fontWeight: FontWeight.w500)
                : null,
          ),
      ],
    );
    return selectable ? SelectableText.rich(span) : Text.rich(span);
  }
}

/// Kolom setinggi layar yang bisa digulir kalau ruangnya kurang dari
/// [minHeight] (skala teks besar, landscape, atau keyboard terbuka).
class DmFlexScroll extends StatelessWidget {
  const DmFlexScroll({super.key, required this.child, this.minHeight = 480});

  final Widget child;
  final double minHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wanted = MediaQuery.textScalerOf(context).scale(minHeight);
      return SingleChildScrollView(
        child: SizedBox(
          height: box.maxHeight > wanted ? box.maxHeight : wanted,
          child: child,
        ),
      );
    },
  );
}

/// Dua tombol berdampingan; ditumpuk pada skala teks besar.
class DmButtonPair extends StatelessWidget {
  const DmButtonPair({super.key, required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => isLargeText(context)
      ? Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, const SizedBox(height: 10), second],
        )
      : Row(
          children: [
            Expanded(child: first),
            const SizedBox(width: 10),
            Expanded(child: second),
          ],
        );
}
