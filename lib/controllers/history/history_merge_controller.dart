import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/services/platform/output_store_channel.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/models/validators/conversion_validator.dart';
import 'package:domark/controllers/subscription/premium_access_provider.dart';

final historyMergeControllerProvider = Provider<HistoryMergeController>(
  (ref) => HistoryMergeController(ref),
);

class HistoryMergeController {
  HistoryMergeController(this._ref);

  final Ref _ref;
  final ConversionValidator _validator = const ConversionValidator();

  Future<HistoryMergeOutcome> merge({
    required List<ConversionHistoryEntry> entries,
    required String title,
    required bool includeToc,
  }) async {
    if (!_ref.read(premiumAccessProvider)) {
      return const HistoryMergeAccessLocked();
    }
    if (entries.length < 2 ||
        entries.any((entry) => entry.outputPath.isEmpty)) {
      return const HistoryMergeUnavailable(
        'Pilih setidaknya dua hasil yang masih tersedia.',
      );
    }

    final merged = await ConverterChannel.mergeResultMarkdown(
      paths: entries.map((entry) => entry.outputPath).toList(growable: false),
      sourceNames: entries
          .map((entry) => entry.sourceFileName)
          .toList(growable: false),
      title: title,
      includeToc: includeToc,
    );
    if (merged is MergeMarkdownUnavailable) {
      return HistoryMergeUnavailable(merged.message);
    }
    if (merged is MergeMarkdownChannelBroken) {
      return const HistoryMergeChannelBroken();
    }
    if (merged is! MergeMarkdownSaved) {
      return const HistoryMergeChannelBroken();
    }
    if (merged.sourceCount != entries.length) {
      await OutputStoreChannel.deleteIfExists(merged.path);
      return const HistoryMergeUnavailable(
        'Jumlah sumber hasil gabungan tidak sesuai pilihan.',
      );
    }

    final loaded = await ConverterChannel.readResultMarkdown(merged.path);
    if (loaded is! MarkdownLoaded) {
      await OutputStoreChannel.deleteIfExists(merged.path);
      return HistoryMergeReadFailed(
        loaded is MarkdownUnavailable
            ? loaded.message
            : loaded is MarkdownChannelBroken
            ? loaded.message
            : 'Hasil gabungan belum bisa dibaca untuk divalidasi.',
      );
    }
    if (loaded.assets.length != merged.assetCount) {
      await OutputStoreChannel.deleteIfExists(merged.path);
      return const HistoryMergeUnavailable(
        'Daftar aset hasil gabungan tidak konsisten.',
      );
    }

    final validation = _validator.validate(loaded.markdown, loaded.assets);
    if (!validation.isValid) {
      await OutputStoreChannel.deleteIfExists(merged.path);
      return HistoryMergeValidationFailed(validation);
    }

    try {
      final database = await _ref.read(databaseProvider.future);
      final id = await database.addConversion(
        sourceFileName: title.trim(),
        sourceFormat: 'merge',
        outputPath: merged.path,
        outputType: merged.outputType,
        characterCount: loaded.markdown.length,
        assetCount: loaded.assets.length,
        sourceSizeBytes: entries.fold<int>(
          0,
          (total, entry) => total + entry.sourceSizeBytes,
        ),
      );
      return HistoryMergeCreated(id: id);
    } catch (_) {
      await OutputStoreChannel.deleteIfExists(merged.path);
      return const HistoryMergeHistoryFailed();
    }
  }
}

sealed class HistoryMergeOutcome {
  const HistoryMergeOutcome();
}

final class HistoryMergeCreated extends HistoryMergeOutcome {
  const HistoryMergeCreated({required this.id});

  final int id;
}

final class HistoryMergeAccessLocked extends HistoryMergeOutcome {
  const HistoryMergeAccessLocked();
}

final class HistoryMergeUnavailable extends HistoryMergeOutcome {
  const HistoryMergeUnavailable(this.message);

  final String message;
}

final class HistoryMergeChannelBroken extends HistoryMergeOutcome {
  const HistoryMergeChannelBroken();
}

final class HistoryMergeReadFailed extends HistoryMergeOutcome {
  const HistoryMergeReadFailed(this.message);

  final String message;
}

final class HistoryMergeValidationFailed extends HistoryMergeOutcome {
  const HistoryMergeValidationFailed(this.validation);

  final ValidationResult validation;
}

final class HistoryMergeHistoryFailed extends HistoryMergeOutcome {
  const HistoryMergeHistoryFailed();
}
