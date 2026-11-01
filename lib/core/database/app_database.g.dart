// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ConversionHistoryTable extends ConversionHistory
    with TableInfo<$ConversionHistoryTable, ConversionHistoryEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConversionHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _sourceFileNameMeta = const VerificationMeta(
    'sourceFileName',
  );
  @override
  late final GeneratedColumn<String> sourceFileName = GeneratedColumn<String>(
    'source_file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceFormatMeta = const VerificationMeta(
    'sourceFormat',
  );
  @override
  late final GeneratedColumn<String> sourceFormat = GeneratedColumn<String>(
    'source_format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _outputPathMeta = const VerificationMeta(
    'outputPath',
  );
  @override
  late final GeneratedColumn<String> outputPath = GeneratedColumn<String>(
    'output_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _outputTypeMeta = const VerificationMeta(
    'outputType',
  );
  @override
  late final GeneratedColumn<String> outputType = GeneratedColumn<String>(
    'output_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _characterCountMeta = const VerificationMeta(
    'characterCount',
  );
  @override
  late final GeneratedColumn<int> characterCount = GeneratedColumn<int>(
    'character_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _assetCountMeta = const VerificationMeta(
    'assetCount',
  );
  @override
  late final GeneratedColumn<int> assetCount = GeneratedColumn<int>(
    'asset_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sourceSizeBytesMeta = const VerificationMeta(
    'sourceSizeBytes',
  );
  @override
  late final GeneratedColumn<int> sourceSizeBytes = GeneratedColumn<int>(
    'source_size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceFileName,
    sourceFormat,
    outputPath,
    outputType,
    createdAt,
    characterCount,
    assetCount,
    sourceSizeBytes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conversion_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConversionHistoryEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source_file_name')) {
      context.handle(
        _sourceFileNameMeta,
        sourceFileName.isAcceptableOrUnknown(
          data['source_file_name']!,
          _sourceFileNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceFileNameMeta);
    }
    if (data.containsKey('source_format')) {
      context.handle(
        _sourceFormatMeta,
        sourceFormat.isAcceptableOrUnknown(
          data['source_format']!,
          _sourceFormatMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceFormatMeta);
    }
    if (data.containsKey('output_path')) {
      context.handle(
        _outputPathMeta,
        outputPath.isAcceptableOrUnknown(data['output_path']!, _outputPathMeta),
      );
    } else if (isInserting) {
      context.missing(_outputPathMeta);
    }
    if (data.containsKey('output_type')) {
      context.handle(
        _outputTypeMeta,
        outputType.isAcceptableOrUnknown(data['output_type']!, _outputTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_outputTypeMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('character_count')) {
      context.handle(
        _characterCountMeta,
        characterCount.isAcceptableOrUnknown(
          data['character_count']!,
          _characterCountMeta,
        ),
      );
    }
    if (data.containsKey('asset_count')) {
      context.handle(
        _assetCountMeta,
        assetCount.isAcceptableOrUnknown(data['asset_count']!, _assetCountMeta),
      );
    }
    if (data.containsKey('source_size_bytes')) {
      context.handle(
        _sourceSizeBytesMeta,
        sourceSizeBytes.isAcceptableOrUnknown(
          data['source_size_bytes']!,
          _sourceSizeBytesMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConversionHistoryEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConversionHistoryEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sourceFileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_file_name'],
      )!,
      sourceFormat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_format'],
      )!,
      outputPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}output_path'],
      )!,
      outputType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}output_type'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      characterCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}character_count'],
      )!,
      assetCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}asset_count'],
      )!,
      sourceSizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_size_bytes'],
      )!,
    );
  }

  @override
  $ConversionHistoryTable createAlias(String alias) {
    return $ConversionHistoryTable(attachedDatabase, alias);
  }
}

class ConversionHistoryEntry extends DataClass
    implements Insertable<ConversionHistoryEntry> {
  final int id;

  /// Nama file asli, misal "contoh.pdf".
  final String sourceFileName;

  /// docx | pptx | xlsx | pdf
  final String sourceFormat;

  /// Path file .md atau .zip hasil konversi di internal storage.
  final String outputPath;

  /// md | zip (SPEC.md section 3.6 - tanpa gambar -> .md, ada gambar -> .zip)
  final String outputType;
  final DateTime createdAt;

  /// Jumlah karakter markdown hasil, untuk statistik usage.
  final int characterCount;

  /// Jumlah file gambar yang diekstrak (0 kalau tanpa gambar).
  final int assetCount;

  /// Ukuran file sumber, untuk audit limit (SPEC.md section 4).
  final int sourceSizeBytes;
  const ConversionHistoryEntry({
    required this.id,
    required this.sourceFileName,
    required this.sourceFormat,
    required this.outputPath,
    required this.outputType,
    required this.createdAt,
    required this.characterCount,
    required this.assetCount,
    required this.sourceSizeBytes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['source_file_name'] = Variable<String>(sourceFileName);
    map['source_format'] = Variable<String>(sourceFormat);
    map['output_path'] = Variable<String>(outputPath);
    map['output_type'] = Variable<String>(outputType);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['character_count'] = Variable<int>(characterCount);
    map['asset_count'] = Variable<int>(assetCount);
    map['source_size_bytes'] = Variable<int>(sourceSizeBytes);
    return map;
  }

  ConversionHistoryCompanion toCompanion(bool nullToAbsent) {
    return ConversionHistoryCompanion(
      id: Value(id),
      sourceFileName: Value(sourceFileName),
      sourceFormat: Value(sourceFormat),
      outputPath: Value(outputPath),
      outputType: Value(outputType),
      createdAt: Value(createdAt),
      characterCount: Value(characterCount),
      assetCount: Value(assetCount),
      sourceSizeBytes: Value(sourceSizeBytes),
    );
  }

  factory ConversionHistoryEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConversionHistoryEntry(
      id: serializer.fromJson<int>(json['id']),
      sourceFileName: serializer.fromJson<String>(json['sourceFileName']),
      sourceFormat: serializer.fromJson<String>(json['sourceFormat']),
      outputPath: serializer.fromJson<String>(json['outputPath']),
      outputType: serializer.fromJson<String>(json['outputType']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      characterCount: serializer.fromJson<int>(json['characterCount']),
      assetCount: serializer.fromJson<int>(json['assetCount']),
      sourceSizeBytes: serializer.fromJson<int>(json['sourceSizeBytes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sourceFileName': serializer.toJson<String>(sourceFileName),
      'sourceFormat': serializer.toJson<String>(sourceFormat),
      'outputPath': serializer.toJson<String>(outputPath),
      'outputType': serializer.toJson<String>(outputType),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'characterCount': serializer.toJson<int>(characterCount),
      'assetCount': serializer.toJson<int>(assetCount),
      'sourceSizeBytes': serializer.toJson<int>(sourceSizeBytes),
    };
  }

  ConversionHistoryEntry copyWith({
    int? id,
    String? sourceFileName,
    String? sourceFormat,
    String? outputPath,
    String? outputType,
    DateTime? createdAt,
    int? characterCount,
    int? assetCount,
    int? sourceSizeBytes,
  }) => ConversionHistoryEntry(
    id: id ?? this.id,
    sourceFileName: sourceFileName ?? this.sourceFileName,
    sourceFormat: sourceFormat ?? this.sourceFormat,
    outputPath: outputPath ?? this.outputPath,
    outputType: outputType ?? this.outputType,
    createdAt: createdAt ?? this.createdAt,
    characterCount: characterCount ?? this.characterCount,
    assetCount: assetCount ?? this.assetCount,
    sourceSizeBytes: sourceSizeBytes ?? this.sourceSizeBytes,
  );
  ConversionHistoryEntry copyWithCompanion(ConversionHistoryCompanion data) {
    return ConversionHistoryEntry(
      id: data.id.present ? data.id.value : this.id,
      sourceFileName: data.sourceFileName.present
          ? data.sourceFileName.value
          : this.sourceFileName,
      sourceFormat: data.sourceFormat.present
          ? data.sourceFormat.value
          : this.sourceFormat,
      outputPath: data.outputPath.present
          ? data.outputPath.value
          : this.outputPath,
      outputType: data.outputType.present
          ? data.outputType.value
          : this.outputType,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      characterCount: data.characterCount.present
          ? data.characterCount.value
          : this.characterCount,
      assetCount: data.assetCount.present
          ? data.assetCount.value
          : this.assetCount,
      sourceSizeBytes: data.sourceSizeBytes.present
          ? data.sourceSizeBytes.value
          : this.sourceSizeBytes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConversionHistoryEntry(')
          ..write('id: $id, ')
          ..write('sourceFileName: $sourceFileName, ')
          ..write('sourceFormat: $sourceFormat, ')
          ..write('outputPath: $outputPath, ')
          ..write('outputType: $outputType, ')
          ..write('createdAt: $createdAt, ')
          ..write('characterCount: $characterCount, ')
          ..write('assetCount: $assetCount, ')
          ..write('sourceSizeBytes: $sourceSizeBytes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sourceFileName,
    sourceFormat,
    outputPath,
    outputType,
    createdAt,
    characterCount,
    assetCount,
    sourceSizeBytes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConversionHistoryEntry &&
          other.id == this.id &&
          other.sourceFileName == this.sourceFileName &&
          other.sourceFormat == this.sourceFormat &&
          other.outputPath == this.outputPath &&
          other.outputType == this.outputType &&
          other.createdAt == this.createdAt &&
          other.characterCount == this.characterCount &&
          other.assetCount == this.assetCount &&
          other.sourceSizeBytes == this.sourceSizeBytes);
}

class ConversionHistoryCompanion
    extends UpdateCompanion<ConversionHistoryEntry> {
  final Value<int> id;
  final Value<String> sourceFileName;
  final Value<String> sourceFormat;
  final Value<String> outputPath;
  final Value<String> outputType;
  final Value<DateTime> createdAt;
  final Value<int> characterCount;
  final Value<int> assetCount;
  final Value<int> sourceSizeBytes;
  const ConversionHistoryCompanion({
    this.id = const Value.absent(),
    this.sourceFileName = const Value.absent(),
    this.sourceFormat = const Value.absent(),
    this.outputPath = const Value.absent(),
    this.outputType = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.characterCount = const Value.absent(),
    this.assetCount = const Value.absent(),
    this.sourceSizeBytes = const Value.absent(),
  });
  ConversionHistoryCompanion.insert({
    this.id = const Value.absent(),
    required String sourceFileName,
    required String sourceFormat,
    required String outputPath,
    required String outputType,
    required DateTime createdAt,
    this.characterCount = const Value.absent(),
    this.assetCount = const Value.absent(),
    this.sourceSizeBytes = const Value.absent(),
  }) : sourceFileName = Value(sourceFileName),
       sourceFormat = Value(sourceFormat),
       outputPath = Value(outputPath),
       outputType = Value(outputType),
       createdAt = Value(createdAt);
  static Insertable<ConversionHistoryEntry> custom({
    Expression<int>? id,
    Expression<String>? sourceFileName,
    Expression<String>? sourceFormat,
    Expression<String>? outputPath,
    Expression<String>? outputType,
    Expression<DateTime>? createdAt,
    Expression<int>? characterCount,
    Expression<int>? assetCount,
    Expression<int>? sourceSizeBytes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceFileName != null) 'source_file_name': sourceFileName,
      if (sourceFormat != null) 'source_format': sourceFormat,
      if (outputPath != null) 'output_path': outputPath,
      if (outputType != null) 'output_type': outputType,
      if (createdAt != null) 'created_at': createdAt,
      if (characterCount != null) 'character_count': characterCount,
      if (assetCount != null) 'asset_count': assetCount,
      if (sourceSizeBytes != null) 'source_size_bytes': sourceSizeBytes,
    });
  }

  ConversionHistoryCompanion copyWith({
    Value<int>? id,
    Value<String>? sourceFileName,
    Value<String>? sourceFormat,
    Value<String>? outputPath,
    Value<String>? outputType,
    Value<DateTime>? createdAt,
    Value<int>? characterCount,
    Value<int>? assetCount,
    Value<int>? sourceSizeBytes,
  }) {
    return ConversionHistoryCompanion(
      id: id ?? this.id,
      sourceFileName: sourceFileName ?? this.sourceFileName,
      sourceFormat: sourceFormat ?? this.sourceFormat,
      outputPath: outputPath ?? this.outputPath,
      outputType: outputType ?? this.outputType,
      createdAt: createdAt ?? this.createdAt,
      characterCount: characterCount ?? this.characterCount,
      assetCount: assetCount ?? this.assetCount,
      sourceSizeBytes: sourceSizeBytes ?? this.sourceSizeBytes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sourceFileName.present) {
      map['source_file_name'] = Variable<String>(sourceFileName.value);
    }
    if (sourceFormat.present) {
      map['source_format'] = Variable<String>(sourceFormat.value);
    }
    if (outputPath.present) {
      map['output_path'] = Variable<String>(outputPath.value);
    }
    if (outputType.present) {
      map['output_type'] = Variable<String>(outputType.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (characterCount.present) {
      map['character_count'] = Variable<int>(characterCount.value);
    }
    if (assetCount.present) {
      map['asset_count'] = Variable<int>(assetCount.value);
    }
    if (sourceSizeBytes.present) {
      map['source_size_bytes'] = Variable<int>(sourceSizeBytes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConversionHistoryCompanion(')
          ..write('id: $id, ')
          ..write('sourceFileName: $sourceFileName, ')
          ..write('sourceFormat: $sourceFormat, ')
          ..write('outputPath: $outputPath, ')
          ..write('outputType: $outputType, ')
          ..write('createdAt: $createdAt, ')
          ..write('characterCount: $characterCount, ')
          ..write('assetCount: $assetCount, ')
          ..write('sourceSizeBytes: $sourceSizeBytes')
          ..write(')'))
        .toString();
  }
}

class $DailyUsageTable extends DailyUsage
    with TableInfo<$DailyUsageTable, DailyUsageEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyUsageTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usageCountMeta = const VerificationMeta(
    'usageCount',
  );
  @override
  late final GeneratedColumn<int> usageCount = GeneratedColumn<int>(
    'usage_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastResetAtMeta = const VerificationMeta(
    'lastResetAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastResetAt = GeneratedColumn<DateTime>(
    'last_reset_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [date, usageCount, lastResetAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_usage';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyUsageEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('usage_count')) {
      context.handle(
        _usageCountMeta,
        usageCount.isAcceptableOrUnknown(data['usage_count']!, _usageCountMeta),
      );
    }
    if (data.containsKey('last_reset_at')) {
      context.handle(
        _lastResetAtMeta,
        lastResetAt.isAcceptableOrUnknown(
          data['last_reset_at']!,
          _lastResetAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastResetAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {date};
  @override
  DailyUsageEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyUsageEntry(
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      usageCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}usage_count'],
      )!,
      lastResetAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_reset_at'],
      )!,
    );
  }

  @override
  $DailyUsageTable createAlias(String alias) {
    return $DailyUsageTable(attachedDatabase, alias);
  }
}

class DailyUsageEntry extends DataClass implements Insertable<DailyUsageEntry> {
  /// Tanggal UTC format YYYY-MM-DD, jadi primary key tabel ini.
  final String date;

  /// Jumlah file yang sudah dikonversi hari ini.
  final int usageCount;

  /// Waktu reset terakhir (UTC). Kalau jam mundur melewati nilai ini, kuota
  /// TIDAK boleh direset (deteksi anti-cheat SPEC.md section 6).
  final DateTime lastResetAt;
  const DailyUsageEntry({
    required this.date,
    required this.usageCount,
    required this.lastResetAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['date'] = Variable<String>(date);
    map['usage_count'] = Variable<int>(usageCount);
    map['last_reset_at'] = Variable<DateTime>(lastResetAt);
    return map;
  }

  DailyUsageCompanion toCompanion(bool nullToAbsent) {
    return DailyUsageCompanion(
      date: Value(date),
      usageCount: Value(usageCount),
      lastResetAt: Value(lastResetAt),
    );
  }

  factory DailyUsageEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyUsageEntry(
      date: serializer.fromJson<String>(json['date']),
      usageCount: serializer.fromJson<int>(json['usageCount']),
      lastResetAt: serializer.fromJson<DateTime>(json['lastResetAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'date': serializer.toJson<String>(date),
      'usageCount': serializer.toJson<int>(usageCount),
      'lastResetAt': serializer.toJson<DateTime>(lastResetAt),
    };
  }

  DailyUsageEntry copyWith({
    String? date,
    int? usageCount,
    DateTime? lastResetAt,
  }) => DailyUsageEntry(
    date: date ?? this.date,
    usageCount: usageCount ?? this.usageCount,
    lastResetAt: lastResetAt ?? this.lastResetAt,
  );
  DailyUsageEntry copyWithCompanion(DailyUsageCompanion data) {
    return DailyUsageEntry(
      date: data.date.present ? data.date.value : this.date,
      usageCount: data.usageCount.present
          ? data.usageCount.value
          : this.usageCount,
      lastResetAt: data.lastResetAt.present
          ? data.lastResetAt.value
          : this.lastResetAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyUsageEntry(')
          ..write('date: $date, ')
          ..write('usageCount: $usageCount, ')
          ..write('lastResetAt: $lastResetAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(date, usageCount, lastResetAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyUsageEntry &&
          other.date == this.date &&
          other.usageCount == this.usageCount &&
          other.lastResetAt == this.lastResetAt);
}

class DailyUsageCompanion extends UpdateCompanion<DailyUsageEntry> {
  final Value<String> date;
  final Value<int> usageCount;
  final Value<DateTime> lastResetAt;
  final Value<int> rowid;
  const DailyUsageCompanion({
    this.date = const Value.absent(),
    this.usageCount = const Value.absent(),
    this.lastResetAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DailyUsageCompanion.insert({
    required String date,
    this.usageCount = const Value.absent(),
    required DateTime lastResetAt,
    this.rowid = const Value.absent(),
  }) : date = Value(date),
       lastResetAt = Value(lastResetAt);
  static Insertable<DailyUsageEntry> custom({
    Expression<String>? date,
    Expression<int>? usageCount,
    Expression<DateTime>? lastResetAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (date != null) 'date': date,
      if (usageCount != null) 'usage_count': usageCount,
      if (lastResetAt != null) 'last_reset_at': lastResetAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DailyUsageCompanion copyWith({
    Value<String>? date,
    Value<int>? usageCount,
    Value<DateTime>? lastResetAt,
    Value<int>? rowid,
  }) {
    return DailyUsageCompanion(
      date: date ?? this.date,
      usageCount: usageCount ?? this.usageCount,
      lastResetAt: lastResetAt ?? this.lastResetAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (usageCount.present) {
      map['usage_count'] = Variable<int>(usageCount.value);
    }
    if (lastResetAt.present) {
      map['last_reset_at'] = Variable<DateTime>(lastResetAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyUsageCompanion(')
          ..write('date: $date, ')
          ..write('usageCount: $usageCount, ')
          ..write('lastResetAt: $lastResetAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserProfileTable extends UserProfile
    with TableInfo<$UserProfileTable, UserProfileEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserProfileTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customRoleMeta = const VerificationMeta(
    'customRole',
  );
  @override
  late final GeneratedColumn<String> customRole = GeneratedColumn<String>(
    'custom_role',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _majorMeta = const VerificationMeta('major');
  @override
  late final GeneratedColumn<String> major = GeneratedColumn<String>(
    'major',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _onboardingCompletedMeta =
      const VerificationMeta('onboardingCompleted');
  @override
  late final GeneratedColumn<bool> onboardingCompleted = GeneratedColumn<bool>(
    'onboarding_completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("onboarding_completed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _onboardingStepMeta = const VerificationMeta(
    'onboardingStep',
  );
  @override
  late final GeneratedColumn<int> onboardingStep = GeneratedColumn<int>(
    'onboarding_step',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    role,
    customRole,
    major,
    onboardingCompleted,
    onboardingStep,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_profile';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserProfileEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('custom_role')) {
      context.handle(
        _customRoleMeta,
        customRole.isAcceptableOrUnknown(data['custom_role']!, _customRoleMeta),
      );
    }
    if (data.containsKey('major')) {
      context.handle(
        _majorMeta,
        major.isAcceptableOrUnknown(data['major']!, _majorMeta),
      );
    }
    if (data.containsKey('onboarding_completed')) {
      context.handle(
        _onboardingCompletedMeta,
        onboardingCompleted.isAcceptableOrUnknown(
          data['onboarding_completed']!,
          _onboardingCompletedMeta,
        ),
      );
    }
    if (data.containsKey('onboarding_step')) {
      context.handle(
        _onboardingStepMeta,
        onboardingStep.isAcceptableOrUnknown(
          data['onboarding_step']!,
          _onboardingStepMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserProfileEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserProfileEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      customRole: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}custom_role'],
      ),
      major: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}major'],
      ),
      onboardingCompleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}onboarding_completed'],
      )!,
      onboardingStep: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}onboarding_step'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $UserProfileTable createAlias(String alias) {
    return $UserProfileTable(attachedDatabase, alias);
  }
}

class UserProfileEntry extends DataClass
    implements Insertable<UserProfileEntry> {
  final int id;

  /// Nama untuk personalisasi (onboarding step 1).
  final String displayName;

  /// Nama enum UserRole. Disimpan sebagai teks (bukan int) supaya urutan
  /// enum berubah di kode tidak diam-diam mengubah data lama.
  final String role;

  /// Role ketik manual. Hanya terisi kalau [role] == lainnya (SPEC.md section 9).
  final String? customRole;

  /// Bidang/jurusan. Opsional untuk semua role (SPEC.md section 9).
  final String? major;

  /// Gate untuk masuk app: selama false, app hanya menampilkan
  /// splash -> onboarding (acceptance criteria Fase 3).
  final bool onboardingCompleted;

  /// Step onboarding terakhir yang sudah diselesaikan, untuk menyambung
  /// alur kalau app tertutup di tengah jalan.
  final int onboardingStep;
  final DateTime updatedAt;
  const UserProfileEntry({
    required this.id,
    required this.displayName,
    required this.role,
    this.customRole,
    this.major,
    required this.onboardingCompleted,
    required this.onboardingStep,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['display_name'] = Variable<String>(displayName);
    map['role'] = Variable<String>(role);
    if (!nullToAbsent || customRole != null) {
      map['custom_role'] = Variable<String>(customRole);
    }
    if (!nullToAbsent || major != null) {
      map['major'] = Variable<String>(major);
    }
    map['onboarding_completed'] = Variable<bool>(onboardingCompleted);
    map['onboarding_step'] = Variable<int>(onboardingStep);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  UserProfileCompanion toCompanion(bool nullToAbsent) {
    return UserProfileCompanion(
      id: Value(id),
      displayName: Value(displayName),
      role: Value(role),
      customRole: customRole == null && nullToAbsent
          ? const Value.absent()
          : Value(customRole),
      major: major == null && nullToAbsent
          ? const Value.absent()
          : Value(major),
      onboardingCompleted: Value(onboardingCompleted),
      onboardingStep: Value(onboardingStep),
      updatedAt: Value(updatedAt),
    );
  }

  factory UserProfileEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserProfileEntry(
      id: serializer.fromJson<int>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      role: serializer.fromJson<String>(json['role']),
      customRole: serializer.fromJson<String?>(json['customRole']),
      major: serializer.fromJson<String?>(json['major']),
      onboardingCompleted: serializer.fromJson<bool>(
        json['onboardingCompleted'],
      ),
      onboardingStep: serializer.fromJson<int>(json['onboardingStep']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'displayName': serializer.toJson<String>(displayName),
      'role': serializer.toJson<String>(role),
      'customRole': serializer.toJson<String?>(customRole),
      'major': serializer.toJson<String?>(major),
      'onboardingCompleted': serializer.toJson<bool>(onboardingCompleted),
      'onboardingStep': serializer.toJson<int>(onboardingStep),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  UserProfileEntry copyWith({
    int? id,
    String? displayName,
    String? role,
    Value<String?> customRole = const Value.absent(),
    Value<String?> major = const Value.absent(),
    bool? onboardingCompleted,
    int? onboardingStep,
    DateTime? updatedAt,
  }) => UserProfileEntry(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    role: role ?? this.role,
    customRole: customRole.present ? customRole.value : this.customRole,
    major: major.present ? major.value : this.major,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    onboardingStep: onboardingStep ?? this.onboardingStep,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  UserProfileEntry copyWithCompanion(UserProfileCompanion data) {
    return UserProfileEntry(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      role: data.role.present ? data.role.value : this.role,
      customRole: data.customRole.present
          ? data.customRole.value
          : this.customRole,
      major: data.major.present ? data.major.value : this.major,
      onboardingCompleted: data.onboardingCompleted.present
          ? data.onboardingCompleted.value
          : this.onboardingCompleted,
      onboardingStep: data.onboardingStep.present
          ? data.onboardingStep.value
          : this.onboardingStep,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserProfileEntry(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('role: $role, ')
          ..write('customRole: $customRole, ')
          ..write('major: $major, ')
          ..write('onboardingCompleted: $onboardingCompleted, ')
          ..write('onboardingStep: $onboardingStep, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    role,
    customRole,
    major,
    onboardingCompleted,
    onboardingStep,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserProfileEntry &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.role == this.role &&
          other.customRole == this.customRole &&
          other.major == this.major &&
          other.onboardingCompleted == this.onboardingCompleted &&
          other.onboardingStep == this.onboardingStep &&
          other.updatedAt == this.updatedAt);
}

class UserProfileCompanion extends UpdateCompanion<UserProfileEntry> {
  final Value<int> id;
  final Value<String> displayName;
  final Value<String> role;
  final Value<String?> customRole;
  final Value<String?> major;
  final Value<bool> onboardingCompleted;
  final Value<int> onboardingStep;
  final Value<DateTime> updatedAt;
  const UserProfileCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.role = const Value.absent(),
    this.customRole = const Value.absent(),
    this.major = const Value.absent(),
    this.onboardingCompleted = const Value.absent(),
    this.onboardingStep = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  UserProfileCompanion.insert({
    this.id = const Value.absent(),
    required String displayName,
    required String role,
    this.customRole = const Value.absent(),
    this.major = const Value.absent(),
    this.onboardingCompleted = const Value.absent(),
    this.onboardingStep = const Value.absent(),
    required DateTime updatedAt,
  }) : displayName = Value(displayName),
       role = Value(role),
       updatedAt = Value(updatedAt);
  static Insertable<UserProfileEntry> custom({
    Expression<int>? id,
    Expression<String>? displayName,
    Expression<String>? role,
    Expression<String>? customRole,
    Expression<String>? major,
    Expression<bool>? onboardingCompleted,
    Expression<int>? onboardingStep,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (role != null) 'role': role,
      if (customRole != null) 'custom_role': customRole,
      if (major != null) 'major': major,
      if (onboardingCompleted != null)
        'onboarding_completed': onboardingCompleted,
      if (onboardingStep != null) 'onboarding_step': onboardingStep,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  UserProfileCompanion copyWith({
    Value<int>? id,
    Value<String>? displayName,
    Value<String>? role,
    Value<String?>? customRole,
    Value<String?>? major,
    Value<bool>? onboardingCompleted,
    Value<int>? onboardingStep,
    Value<DateTime>? updatedAt,
  }) {
    return UserProfileCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      customRole: customRole ?? this.customRole,
      major: major ?? this.major,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      onboardingStep: onboardingStep ?? this.onboardingStep,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (customRole.present) {
      map['custom_role'] = Variable<String>(customRole.value);
    }
    if (major.present) {
      map['major'] = Variable<String>(major.value);
    }
    if (onboardingCompleted.present) {
      map['onboarding_completed'] = Variable<bool>(onboardingCompleted.value);
    }
    if (onboardingStep.present) {
      map['onboarding_step'] = Variable<int>(onboardingStep.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserProfileCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('role: $role, ')
          ..write('customRole: $customRole, ')
          ..write('major: $major, ')
          ..write('onboardingCompleted: $onboardingCompleted, ')
          ..write('onboardingStep: $onboardingStep, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $AppPreferencesTable extends AppPreferences
    with TableInfo<$AppPreferencesTable, AppPreferenceEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppPreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppPreferenceEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppPreferenceEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppPreferenceEntry(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $AppPreferencesTable createAlias(String alias) {
    return $AppPreferencesTable(attachedDatabase, alias);
  }
}

class AppPreferenceEntry extends DataClass
    implements Insertable<AppPreferenceEntry> {
  final String key;
  final String value;
  const AppPreferenceEntry({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppPreferencesCompanion toCompanion(bool nullToAbsent) {
    return AppPreferencesCompanion(key: Value(key), value: Value(value));
  }

  factory AppPreferenceEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppPreferenceEntry(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  AppPreferenceEntry copyWith({String? key, String? value}) =>
      AppPreferenceEntry(key: key ?? this.key, value: value ?? this.value);
  AppPreferenceEntry copyWithCompanion(AppPreferencesCompanion data) {
    return AppPreferenceEntry(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppPreferenceEntry(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppPreferenceEntry &&
          other.key == this.key &&
          other.value == this.value);
}

class AppPreferencesCompanion extends UpdateCompanion<AppPreferenceEntry> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppPreferencesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppPreferencesCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppPreferenceEntry> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppPreferencesCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return AppPreferencesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppPreferencesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConversionCheckpointsTable extends ConversionCheckpoints
    with TableInfo<$ConversionCheckpointsTable, ConversionCheckpointEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConversionCheckpointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _jobIdMeta = const VerificationMeta('jobId');
  @override
  late final GeneratedColumn<String> jobId = GeneratedColumn<String>(
    'job_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourcePathMeta = const VerificationMeta(
    'sourcePath',
  );
  @override
  late final GeneratedColumn<String> sourcePath = GeneratedColumn<String>(
    'source_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceNameMeta = const VerificationMeta(
    'sourceName',
  );
  @override
  late final GeneratedColumn<String> sourceName = GeneratedColumn<String>(
    'source_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceSizeMeta = const VerificationMeta(
    'sourceSize',
  );
  @override
  late final GeneratedColumn<int> sourceSize = GeneratedColumn<int>(
    'source_size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sourceFormatMeta = const VerificationMeta(
    'sourceFormat',
  );
  @override
  late final GeneratedColumn<String> sourceFormat = GeneratedColumn<String>(
    'source_format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _elementIndexMeta = const VerificationMeta(
    'elementIndex',
  );
  @override
  late final GeneratedColumn<int> elementIndex = GeneratedColumn<int>(
    'element_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _elementTotalMeta = const VerificationMeta(
    'elementTotal',
  );
  @override
  late final GeneratedColumn<int> elementTotal = GeneratedColumn<int>(
    'element_total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _stageMeta = const VerificationMeta('stage');
  @override
  late final GeneratedColumn<String> stage = GeneratedColumn<String>(
    'stage',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('parse'),
  );
  static const VerificationMeta _permilleMeta = const VerificationMeta(
    'permille',
  );
  @override
  late final GeneratedColumn<int> permille = GeneratedColumn<int>(
    'permille',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _assetsSoFarMeta = const VerificationMeta(
    'assetsSoFar',
  );
  @override
  late final GeneratedColumn<String> assetsSoFar = GeneratedColumn<String>(
    'assets_so_far',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _markdownSoFarMeta = const VerificationMeta(
    'markdownSoFar',
  );
  @override
  late final GeneratedColumn<String> markdownSoFar = GeneratedColumn<String>(
    'markdown_so_far',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('running'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    jobId,
    sourcePath,
    sourceName,
    sourceSize,
    sourceFormat,
    elementIndex,
    elementTotal,
    stage,
    permille,
    assetsSoFar,
    markdownSoFar,
    state,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conversion_checkpoints';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConversionCheckpointEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('job_id')) {
      context.handle(
        _jobIdMeta,
        jobId.isAcceptableOrUnknown(data['job_id']!, _jobIdMeta),
      );
    } else if (isInserting) {
      context.missing(_jobIdMeta);
    }
    if (data.containsKey('source_path')) {
      context.handle(
        _sourcePathMeta,
        sourcePath.isAcceptableOrUnknown(data['source_path']!, _sourcePathMeta),
      );
    } else if (isInserting) {
      context.missing(_sourcePathMeta);
    }
    if (data.containsKey('source_name')) {
      context.handle(
        _sourceNameMeta,
        sourceName.isAcceptableOrUnknown(data['source_name']!, _sourceNameMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceNameMeta);
    }
    if (data.containsKey('source_size')) {
      context.handle(
        _sourceSizeMeta,
        sourceSize.isAcceptableOrUnknown(data['source_size']!, _sourceSizeMeta),
      );
    }
    if (data.containsKey('source_format')) {
      context.handle(
        _sourceFormatMeta,
        sourceFormat.isAcceptableOrUnknown(
          data['source_format']!,
          _sourceFormatMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceFormatMeta);
    }
    if (data.containsKey('element_index')) {
      context.handle(
        _elementIndexMeta,
        elementIndex.isAcceptableOrUnknown(
          data['element_index']!,
          _elementIndexMeta,
        ),
      );
    }
    if (data.containsKey('element_total')) {
      context.handle(
        _elementTotalMeta,
        elementTotal.isAcceptableOrUnknown(
          data['element_total']!,
          _elementTotalMeta,
        ),
      );
    }
    if (data.containsKey('stage')) {
      context.handle(
        _stageMeta,
        stage.isAcceptableOrUnknown(data['stage']!, _stageMeta),
      );
    }
    if (data.containsKey('permille')) {
      context.handle(
        _permilleMeta,
        permille.isAcceptableOrUnknown(data['permille']!, _permilleMeta),
      );
    }
    if (data.containsKey('assets_so_far')) {
      context.handle(
        _assetsSoFarMeta,
        assetsSoFar.isAcceptableOrUnknown(
          data['assets_so_far']!,
          _assetsSoFarMeta,
        ),
      );
    }
    if (data.containsKey('markdown_so_far')) {
      context.handle(
        _markdownSoFarMeta,
        markdownSoFar.isAcceptableOrUnknown(
          data['markdown_so_far']!,
          _markdownSoFarMeta,
        ),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {jobId};
  @override
  ConversionCheckpointEntry map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConversionCheckpointEntry(
      jobId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}job_id'],
      )!,
      sourcePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_path'],
      )!,
      sourceName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_name'],
      )!,
      sourceSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_size'],
      )!,
      sourceFormat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_format'],
      )!,
      elementIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}element_index'],
      )!,
      elementTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}element_total'],
      )!,
      stage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stage'],
      )!,
      permille: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}permille'],
      )!,
      assetsSoFar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assets_so_far'],
      )!,
      markdownSoFar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}markdown_so_far'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ConversionCheckpointsTable createAlias(String alias) {
    return $ConversionCheckpointsTable(attachedDatabase, alias);
  }
}

class ConversionCheckpointEntry extends DataClass
    implements Insertable<ConversionCheckpointEntry> {
  /// Id pekerjaan. Sama dengan `jobId` yang dibuat Dart dan diteruskan
  /// ke Python, jadi progress dan checkpoint bisa selalu dipasangkan.
  ///
  /// Primary key: satu baris per pekerjaan. Dua percobaan pada file yang
  /// sama adalah dua pekerjaan berbeda, jadi tidak saling menimpa.
  final String jobId;

  /// Path sumber di internal storage. Kalau file sudah dihapus dari
  /// storage, resume tidak mungkin - service layer akan menolak dengan
  /// pesan yang jelas, bukan diam-diam gagal.
  final String sourcePath;
  final String sourceName;

  /// Ukuran file sumber dalam byte, 0 kalau belum diketahui.
  ///
  /// Disimpan karena inilah identitas dokumen yang STABIL. `sourcePath`
  /// tidak bisa dipakai: isinya memuat prefix timestamp
  /// (`1790839802384_nama.pdf`), jadi setiap impor ulang dokumen yang sama
  /// menghasilkan path berbeda dan tidak ada yang bisa dijatuhkan.
  ///
  /// Pasangan `sourceName + sourceSize` stabil lintas impor ulang, dan
  /// dua dokumen berbeda dengan nama sama tetap terpisah selama
  /// ukurannya berbeda.
  final int sourceSize;

  /// docx / pptx / xlsx / pdf. Dit menyimpan supaya service layer tidak
  /// perlu menebak dari ekstensi tiap kali.
  final String sourceFormat;

  /// Indeks elemen besar terakhir yang SELESAI diproses.
  ///
  /// Titik ini yang menentukan dari mana pekerjaan dilanjutkan: ia
  /// berarti "elemen 0..N sudah beres". Nilai 0 berarti belum ada elemen
  /// yang selesai, jadi pekerjaan baru.
  final int elementIndex;

  /// Berapa elemen besar total yang harus diproses, kalau diketahui.
  /// 0 berarti belum diketahui (beberapa format memberi tahu belakangan).
  final int elementTotal;

  /// Tahap terakhir yang dilaporkan: buka / parse / gambar / rakit /
  /// tulis / selesai. Persis sama dengan `ProgressReporter.STAGE_WEIGHTS`
  /// di Python.
  final String stage;

  /// Kemajuan 0..1000, sama dengan permille yang dikirim Python.
  final int permille;

  /// Nama aset gambar yang sudah terekstraksi sejauh ini.
  ///
  /// Disimpan sebagai JSON, bukan tabel terpisah: jumlahnya kecil (tipikal
  /// < 50 per dokumen) dan hanya dibutuhkan utk resume/menampilkan asset
  /// yang sudah ada. Tabel terpisah akan menambah migrasi tanpa
  /// mayonnaise yang sebcwara.
  final String assetsSoFar;

  /// Markdown yang sudah terkumpul sejauh ini.
  ///
  /// Disimpan sebagai-isinya, bukan base64 - ini SQLite terenkripsi
  /// (SQLCipher), jadi isinya tidak perlu di-encode dua kali.
  ///
  /// Batasannya jelas: kolom ini dipakai untuk MENAMPILKAN hasil parsial
  /// dan mengukur progres. Ini BELUM cukup untuk melanjutkan parse - lihat
  /// catatan di atas soal `elementIndex`.
  final String markdownSoFar;

  /// Salah satu nilai [CheckpointState.stored].
  final String state;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ConversionCheckpointEntry({
    required this.jobId,
    required this.sourcePath,
    required this.sourceName,
    required this.sourceSize,
    required this.sourceFormat,
    required this.elementIndex,
    required this.elementTotal,
    required this.stage,
    required this.permille,
    required this.assetsSoFar,
    required this.markdownSoFar,
    required this.state,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['job_id'] = Variable<String>(jobId);
    map['source_path'] = Variable<String>(sourcePath);
    map['source_name'] = Variable<String>(sourceName);
    map['source_size'] = Variable<int>(sourceSize);
    map['source_format'] = Variable<String>(sourceFormat);
    map['element_index'] = Variable<int>(elementIndex);
    map['element_total'] = Variable<int>(elementTotal);
    map['stage'] = Variable<String>(stage);
    map['permille'] = Variable<int>(permille);
    map['assets_so_far'] = Variable<String>(assetsSoFar);
    map['markdown_so_far'] = Variable<String>(markdownSoFar);
    map['state'] = Variable<String>(state);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ConversionCheckpointsCompanion toCompanion(bool nullToAbsent) {
    return ConversionCheckpointsCompanion(
      jobId: Value(jobId),
      sourcePath: Value(sourcePath),
      sourceName: Value(sourceName),
      sourceSize: Value(sourceSize),
      sourceFormat: Value(sourceFormat),
      elementIndex: Value(elementIndex),
      elementTotal: Value(elementTotal),
      stage: Value(stage),
      permille: Value(permille),
      assetsSoFar: Value(assetsSoFar),
      markdownSoFar: Value(markdownSoFar),
      state: Value(state),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ConversionCheckpointEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConversionCheckpointEntry(
      jobId: serializer.fromJson<String>(json['jobId']),
      sourcePath: serializer.fromJson<String>(json['sourcePath']),
      sourceName: serializer.fromJson<String>(json['sourceName']),
      sourceSize: serializer.fromJson<int>(json['sourceSize']),
      sourceFormat: serializer.fromJson<String>(json['sourceFormat']),
      elementIndex: serializer.fromJson<int>(json['elementIndex']),
      elementTotal: serializer.fromJson<int>(json['elementTotal']),
      stage: serializer.fromJson<String>(json['stage']),
      permille: serializer.fromJson<int>(json['permille']),
      assetsSoFar: serializer.fromJson<String>(json['assetsSoFar']),
      markdownSoFar: serializer.fromJson<String>(json['markdownSoFar']),
      state: serializer.fromJson<String>(json['state']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'jobId': serializer.toJson<String>(jobId),
      'sourcePath': serializer.toJson<String>(sourcePath),
      'sourceName': serializer.toJson<String>(sourceName),
      'sourceSize': serializer.toJson<int>(sourceSize),
      'sourceFormat': serializer.toJson<String>(sourceFormat),
      'elementIndex': serializer.toJson<int>(elementIndex),
      'elementTotal': serializer.toJson<int>(elementTotal),
      'stage': serializer.toJson<String>(stage),
      'permille': serializer.toJson<int>(permille),
      'assetsSoFar': serializer.toJson<String>(assetsSoFar),
      'markdownSoFar': serializer.toJson<String>(markdownSoFar),
      'state': serializer.toJson<String>(state),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ConversionCheckpointEntry copyWith({
    String? jobId,
    String? sourcePath,
    String? sourceName,
    int? sourceSize,
    String? sourceFormat,
    int? elementIndex,
    int? elementTotal,
    String? stage,
    int? permille,
    String? assetsSoFar,
    String? markdownSoFar,
    String? state,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ConversionCheckpointEntry(
    jobId: jobId ?? this.jobId,
    sourcePath: sourcePath ?? this.sourcePath,
    sourceName: sourceName ?? this.sourceName,
    sourceSize: sourceSize ?? this.sourceSize,
    sourceFormat: sourceFormat ?? this.sourceFormat,
    elementIndex: elementIndex ?? this.elementIndex,
    elementTotal: elementTotal ?? this.elementTotal,
    stage: stage ?? this.stage,
    permille: permille ?? this.permille,
    assetsSoFar: assetsSoFar ?? this.assetsSoFar,
    markdownSoFar: markdownSoFar ?? this.markdownSoFar,
    state: state ?? this.state,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ConversionCheckpointEntry copyWithCompanion(
    ConversionCheckpointsCompanion data,
  ) {
    return ConversionCheckpointEntry(
      jobId: data.jobId.present ? data.jobId.value : this.jobId,
      sourcePath: data.sourcePath.present
          ? data.sourcePath.value
          : this.sourcePath,
      sourceName: data.sourceName.present
          ? data.sourceName.value
          : this.sourceName,
      sourceSize: data.sourceSize.present
          ? data.sourceSize.value
          : this.sourceSize,
      sourceFormat: data.sourceFormat.present
          ? data.sourceFormat.value
          : this.sourceFormat,
      elementIndex: data.elementIndex.present
          ? data.elementIndex.value
          : this.elementIndex,
      elementTotal: data.elementTotal.present
          ? data.elementTotal.value
          : this.elementTotal,
      stage: data.stage.present ? data.stage.value : this.stage,
      permille: data.permille.present ? data.permille.value : this.permille,
      assetsSoFar: data.assetsSoFar.present
          ? data.assetsSoFar.value
          : this.assetsSoFar,
      markdownSoFar: data.markdownSoFar.present
          ? data.markdownSoFar.value
          : this.markdownSoFar,
      state: data.state.present ? data.state.value : this.state,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConversionCheckpointEntry(')
          ..write('jobId: $jobId, ')
          ..write('sourcePath: $sourcePath, ')
          ..write('sourceName: $sourceName, ')
          ..write('sourceSize: $sourceSize, ')
          ..write('sourceFormat: $sourceFormat, ')
          ..write('elementIndex: $elementIndex, ')
          ..write('elementTotal: $elementTotal, ')
          ..write('stage: $stage, ')
          ..write('permille: $permille, ')
          ..write('assetsSoFar: $assetsSoFar, ')
          ..write('markdownSoFar: $markdownSoFar, ')
          ..write('state: $state, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    jobId,
    sourcePath,
    sourceName,
    sourceSize,
    sourceFormat,
    elementIndex,
    elementTotal,
    stage,
    permille,
    assetsSoFar,
    markdownSoFar,
    state,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConversionCheckpointEntry &&
          other.jobId == this.jobId &&
          other.sourcePath == this.sourcePath &&
          other.sourceName == this.sourceName &&
          other.sourceSize == this.sourceSize &&
          other.sourceFormat == this.sourceFormat &&
          other.elementIndex == this.elementIndex &&
          other.elementTotal == this.elementTotal &&
          other.stage == this.stage &&
          other.permille == this.permille &&
          other.assetsSoFar == this.assetsSoFar &&
          other.markdownSoFar == this.markdownSoFar &&
          other.state == this.state &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ConversionCheckpointsCompanion
    extends UpdateCompanion<ConversionCheckpointEntry> {
  final Value<String> jobId;
  final Value<String> sourcePath;
  final Value<String> sourceName;
  final Value<int> sourceSize;
  final Value<String> sourceFormat;
  final Value<int> elementIndex;
  final Value<int> elementTotal;
  final Value<String> stage;
  final Value<int> permille;
  final Value<String> assetsSoFar;
  final Value<String> markdownSoFar;
  final Value<String> state;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ConversionCheckpointsCompanion({
    this.jobId = const Value.absent(),
    this.sourcePath = const Value.absent(),
    this.sourceName = const Value.absent(),
    this.sourceSize = const Value.absent(),
    this.sourceFormat = const Value.absent(),
    this.elementIndex = const Value.absent(),
    this.elementTotal = const Value.absent(),
    this.stage = const Value.absent(),
    this.permille = const Value.absent(),
    this.assetsSoFar = const Value.absent(),
    this.markdownSoFar = const Value.absent(),
    this.state = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConversionCheckpointsCompanion.insert({
    required String jobId,
    required String sourcePath,
    required String sourceName,
    this.sourceSize = const Value.absent(),
    required String sourceFormat,
    this.elementIndex = const Value.absent(),
    this.elementTotal = const Value.absent(),
    this.stage = const Value.absent(),
    this.permille = const Value.absent(),
    this.assetsSoFar = const Value.absent(),
    this.markdownSoFar = const Value.absent(),
    this.state = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : jobId = Value(jobId),
       sourcePath = Value(sourcePath),
       sourceName = Value(sourceName),
       sourceFormat = Value(sourceFormat),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ConversionCheckpointEntry> custom({
    Expression<String>? jobId,
    Expression<String>? sourcePath,
    Expression<String>? sourceName,
    Expression<int>? sourceSize,
    Expression<String>? sourceFormat,
    Expression<int>? elementIndex,
    Expression<int>? elementTotal,
    Expression<String>? stage,
    Expression<int>? permille,
    Expression<String>? assetsSoFar,
    Expression<String>? markdownSoFar,
    Expression<String>? state,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (jobId != null) 'job_id': jobId,
      if (sourcePath != null) 'source_path': sourcePath,
      if (sourceName != null) 'source_name': sourceName,
      if (sourceSize != null) 'source_size': sourceSize,
      if (sourceFormat != null) 'source_format': sourceFormat,
      if (elementIndex != null) 'element_index': elementIndex,
      if (elementTotal != null) 'element_total': elementTotal,
      if (stage != null) 'stage': stage,
      if (permille != null) 'permille': permille,
      if (assetsSoFar != null) 'assets_so_far': assetsSoFar,
      if (markdownSoFar != null) 'markdown_so_far': markdownSoFar,
      if (state != null) 'state': state,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConversionCheckpointsCompanion copyWith({
    Value<String>? jobId,
    Value<String>? sourcePath,
    Value<String>? sourceName,
    Value<int>? sourceSize,
    Value<String>? sourceFormat,
    Value<int>? elementIndex,
    Value<int>? elementTotal,
    Value<String>? stage,
    Value<int>? permille,
    Value<String>? assetsSoFar,
    Value<String>? markdownSoFar,
    Value<String>? state,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ConversionCheckpointsCompanion(
      jobId: jobId ?? this.jobId,
      sourcePath: sourcePath ?? this.sourcePath,
      sourceName: sourceName ?? this.sourceName,
      sourceSize: sourceSize ?? this.sourceSize,
      sourceFormat: sourceFormat ?? this.sourceFormat,
      elementIndex: elementIndex ?? this.elementIndex,
      elementTotal: elementTotal ?? this.elementTotal,
      stage: stage ?? this.stage,
      permille: permille ?? this.permille,
      assetsSoFar: assetsSoFar ?? this.assetsSoFar,
      markdownSoFar: markdownSoFar ?? this.markdownSoFar,
      state: state ?? this.state,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (jobId.present) {
      map['job_id'] = Variable<String>(jobId.value);
    }
    if (sourcePath.present) {
      map['source_path'] = Variable<String>(sourcePath.value);
    }
    if (sourceName.present) {
      map['source_name'] = Variable<String>(sourceName.value);
    }
    if (sourceSize.present) {
      map['source_size'] = Variable<int>(sourceSize.value);
    }
    if (sourceFormat.present) {
      map['source_format'] = Variable<String>(sourceFormat.value);
    }
    if (elementIndex.present) {
      map['element_index'] = Variable<int>(elementIndex.value);
    }
    if (elementTotal.present) {
      map['element_total'] = Variable<int>(elementTotal.value);
    }
    if (stage.present) {
      map['stage'] = Variable<String>(stage.value);
    }
    if (permille.present) {
      map['permille'] = Variable<int>(permille.value);
    }
    if (assetsSoFar.present) {
      map['assets_so_far'] = Variable<String>(assetsSoFar.value);
    }
    if (markdownSoFar.present) {
      map['markdown_so_far'] = Variable<String>(markdownSoFar.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConversionCheckpointsCompanion(')
          ..write('jobId: $jobId, ')
          ..write('sourcePath: $sourcePath, ')
          ..write('sourceName: $sourceName, ')
          ..write('sourceSize: $sourceSize, ')
          ..write('sourceFormat: $sourceFormat, ')
          ..write('elementIndex: $elementIndex, ')
          ..write('elementTotal: $elementTotal, ')
          ..write('stage: $stage, ')
          ..write('permille: $permille, ')
          ..write('assetsSoFar: $assetsSoFar, ')
          ..write('markdownSoFar: $markdownSoFar, ')
          ..write('state: $state, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ConversionHistoryTable conversionHistory =
      $ConversionHistoryTable(this);
  late final $DailyUsageTable dailyUsage = $DailyUsageTable(this);
  late final $UserProfileTable userProfile = $UserProfileTable(this);
  late final $AppPreferencesTable appPreferences = $AppPreferencesTable(this);
  late final $ConversionCheckpointsTable conversionCheckpoints =
      $ConversionCheckpointsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    conversionHistory,
    dailyUsage,
    userProfile,
    appPreferences,
    conversionCheckpoints,
  ];
}

typedef $$ConversionHistoryTableCreateCompanionBuilder =
    ConversionHistoryCompanion Function({
      Value<int> id,
      required String sourceFileName,
      required String sourceFormat,
      required String outputPath,
      required String outputType,
      required DateTime createdAt,
      Value<int> characterCount,
      Value<int> assetCount,
      Value<int> sourceSizeBytes,
    });
typedef $$ConversionHistoryTableUpdateCompanionBuilder =
    ConversionHistoryCompanion Function({
      Value<int> id,
      Value<String> sourceFileName,
      Value<String> sourceFormat,
      Value<String> outputPath,
      Value<String> outputType,
      Value<DateTime> createdAt,
      Value<int> characterCount,
      Value<int> assetCount,
      Value<int> sourceSizeBytes,
    });

class $$ConversionHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $ConversionHistoryTable> {
  $$ConversionHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceFileName => $composableBuilder(
    column: $table.sourceFileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceFormat => $composableBuilder(
    column: $table.sourceFormat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outputPath => $composableBuilder(
    column: $table.outputPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outputType => $composableBuilder(
    column: $table.outputType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get characterCount => $composableBuilder(
    column: $table.characterCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get assetCount => $composableBuilder(
    column: $table.assetCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sourceSizeBytes => $composableBuilder(
    column: $table.sourceSizeBytes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ConversionHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $ConversionHistoryTable> {
  $$ConversionHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceFileName => $composableBuilder(
    column: $table.sourceFileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceFormat => $composableBuilder(
    column: $table.sourceFormat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outputPath => $composableBuilder(
    column: $table.outputPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outputType => $composableBuilder(
    column: $table.outputType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get characterCount => $composableBuilder(
    column: $table.characterCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get assetCount => $composableBuilder(
    column: $table.assetCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sourceSizeBytes => $composableBuilder(
    column: $table.sourceSizeBytes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConversionHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConversionHistoryTable> {
  $$ConversionHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceFileName => $composableBuilder(
    column: $table.sourceFileName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceFormat => $composableBuilder(
    column: $table.sourceFormat,
    builder: (column) => column,
  );

  GeneratedColumn<String> get outputPath => $composableBuilder(
    column: $table.outputPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get outputType => $composableBuilder(
    column: $table.outputType,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get characterCount => $composableBuilder(
    column: $table.characterCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get assetCount => $composableBuilder(
    column: $table.assetCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sourceSizeBytes => $composableBuilder(
    column: $table.sourceSizeBytes,
    builder: (column) => column,
  );
}

class $$ConversionHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConversionHistoryTable,
          ConversionHistoryEntry,
          $$ConversionHistoryTableFilterComposer,
          $$ConversionHistoryTableOrderingComposer,
          $$ConversionHistoryTableAnnotationComposer,
          $$ConversionHistoryTableCreateCompanionBuilder,
          $$ConversionHistoryTableUpdateCompanionBuilder,
          (
            ConversionHistoryEntry,
            BaseReferences<
              _$AppDatabase,
              $ConversionHistoryTable,
              ConversionHistoryEntry
            >,
          ),
          ConversionHistoryEntry,
          PrefetchHooks Function()
        > {
  $$ConversionHistoryTableTableManager(
    _$AppDatabase db,
    $ConversionHistoryTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConversionHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConversionHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConversionHistoryTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> sourceFileName = const Value.absent(),
                Value<String> sourceFormat = const Value.absent(),
                Value<String> outputPath = const Value.absent(),
                Value<String> outputType = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> characterCount = const Value.absent(),
                Value<int> assetCount = const Value.absent(),
                Value<int> sourceSizeBytes = const Value.absent(),
              }) => ConversionHistoryCompanion(
                id: id,
                sourceFileName: sourceFileName,
                sourceFormat: sourceFormat,
                outputPath: outputPath,
                outputType: outputType,
                createdAt: createdAt,
                characterCount: characterCount,
                assetCount: assetCount,
                sourceSizeBytes: sourceSizeBytes,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String sourceFileName,
                required String sourceFormat,
                required String outputPath,
                required String outputType,
                required DateTime createdAt,
                Value<int> characterCount = const Value.absent(),
                Value<int> assetCount = const Value.absent(),
                Value<int> sourceSizeBytes = const Value.absent(),
              }) => ConversionHistoryCompanion.insert(
                id: id,
                sourceFileName: sourceFileName,
                sourceFormat: sourceFormat,
                outputPath: outputPath,
                outputType: outputType,
                createdAt: createdAt,
                characterCount: characterCount,
                assetCount: assetCount,
                sourceSizeBytes: sourceSizeBytes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConversionHistoryTable, ConversionHistoryEntry>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $ConversionHistoryTable,
                    ConversionHistoryEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ConversionHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConversionHistoryTable,
      ConversionHistoryEntry,
      $$ConversionHistoryTableFilterComposer,
      $$ConversionHistoryTableOrderingComposer,
      $$ConversionHistoryTableAnnotationComposer,
      $$ConversionHistoryTableCreateCompanionBuilder,
      $$ConversionHistoryTableUpdateCompanionBuilder,
      (
        ConversionHistoryEntry,
        BaseReferences<
          _$AppDatabase,
          $ConversionHistoryTable,
          ConversionHistoryEntry
        >,
      ),
      ConversionHistoryEntry,
      PrefetchHooks Function()
    >;
typedef $$DailyUsageTableCreateCompanionBuilder = DailyUsageCompanion Function({
  required String date,
  Value<int> usageCount,
  required DateTime lastResetAt,
  Value<int> rowid,
});
typedef $$DailyUsageTableUpdateCompanionBuilder = DailyUsageCompanion Function({
  Value<String> date,
  Value<int> usageCount,
  Value<DateTime> lastResetAt,
  Value<int> rowid,
});

class $$DailyUsageTableFilterComposer
    extends Composer<_$AppDatabase, $DailyUsageTable> {
  $$DailyUsageTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get usageCount => $composableBuilder(
    column: $table.usageCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastResetAt => $composableBuilder(
    column: $table.lastResetAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DailyUsageTableOrderingComposer
    extends Composer<_$AppDatabase, $DailyUsageTable> {
  $$DailyUsageTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get usageCount => $composableBuilder(
    column: $table.usageCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastResetAt => $composableBuilder(
    column: $table.lastResetAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DailyUsageTableAnnotationComposer
    extends Composer<_$AppDatabase, $DailyUsageTable> {
  $$DailyUsageTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<int> get usageCount => $composableBuilder(
    column: $table.usageCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastResetAt => $composableBuilder(
    column: $table.lastResetAt,
    builder: (column) => column,
  );
}

class $$DailyUsageTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailyUsageTable,
          DailyUsageEntry,
          $$DailyUsageTableFilterComposer,
          $$DailyUsageTableOrderingComposer,
          $$DailyUsageTableAnnotationComposer,
          $$DailyUsageTableCreateCompanionBuilder,
          $$DailyUsageTableUpdateCompanionBuilder,
          (
            DailyUsageEntry,
            BaseReferences<_$AppDatabase, $DailyUsageTable, DailyUsageEntry>,
          ),
          DailyUsageEntry,
          PrefetchHooks Function()
        > {
  $$DailyUsageTableTableManager(_$AppDatabase db, $DailyUsageTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailyUsageTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyUsageTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyUsageTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> date = const Value.absent(),
                Value<int> usageCount = const Value.absent(),
                Value<DateTime> lastResetAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyUsageCompanion(
                date: date,
                usageCount: usageCount,
                lastResetAt: lastResetAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String date,
                Value<int> usageCount = const Value.absent(),
                required DateTime lastResetAt,
                Value<int> rowid = const Value.absent(),
              }) => DailyUsageCompanion.insert(
                date: date,
                usageCount: usageCount,
                lastResetAt: lastResetAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DailyUsageTable, DailyUsageEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DailyUsageTable,
                    DailyUsageEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DailyUsageTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailyUsageTable,
      DailyUsageEntry,
      $$DailyUsageTableFilterComposer,
      $$DailyUsageTableOrderingComposer,
      $$DailyUsageTableAnnotationComposer,
      $$DailyUsageTableCreateCompanionBuilder,
      $$DailyUsageTableUpdateCompanionBuilder,
      (
        DailyUsageEntry,
        BaseReferences<_$AppDatabase, $DailyUsageTable, DailyUsageEntry>,
      ),
      DailyUsageEntry,
      PrefetchHooks Function()
    >;
typedef $$UserProfileTableCreateCompanionBuilder =
    UserProfileCompanion Function({
      Value<int> id,
      required String displayName,
      required String role,
      Value<String?> customRole,
      Value<String?> major,
      Value<bool> onboardingCompleted,
      Value<int> onboardingStep,
      required DateTime updatedAt,
    });
typedef $$UserProfileTableUpdateCompanionBuilder =
    UserProfileCompanion Function({
      Value<int> id,
      Value<String> displayName,
      Value<String> role,
      Value<String?> customRole,
      Value<String?> major,
      Value<bool> onboardingCompleted,
      Value<int> onboardingStep,
      Value<DateTime> updatedAt,
    });

class $$UserProfileTableFilterComposer
    extends Composer<_$AppDatabase, $UserProfileTable> {
  $$UserProfileTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customRole => $composableBuilder(
    column: $table.customRole,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get major => $composableBuilder(
    column: $table.major,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get onboardingStep => $composableBuilder(
    column: $table.onboardingStep,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserProfileTableOrderingComposer
    extends Composer<_$AppDatabase, $UserProfileTable> {
  $$UserProfileTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customRole => $composableBuilder(
    column: $table.customRole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get major => $composableBuilder(
    column: $table.major,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get onboardingStep => $composableBuilder(
    column: $table.onboardingStep,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserProfileTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserProfileTable> {
  $$UserProfileTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get customRole => $composableBuilder(
    column: $table.customRole,
    builder: (column) => column,
  );

  GeneratedColumn<String> get major =>
      $composableBuilder(column: $table.major, builder: (column) => column);

  GeneratedColumn<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => column,
  );

  GeneratedColumn<int> get onboardingStep => $composableBuilder(
    column: $table.onboardingStep,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$UserProfileTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserProfileTable,
          UserProfileEntry,
          $$UserProfileTableFilterComposer,
          $$UserProfileTableOrderingComposer,
          $$UserProfileTableAnnotationComposer,
          $$UserProfileTableCreateCompanionBuilder,
          $$UserProfileTableUpdateCompanionBuilder,
          (
            UserProfileEntry,
            BaseReferences<_$AppDatabase, $UserProfileTable, UserProfileEntry>,
          ),
          UserProfileEntry,
          PrefetchHooks Function()
        > {
  $$UserProfileTableTableManager(_$AppDatabase db, $UserProfileTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserProfileTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserProfileTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserProfileTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String?> customRole = const Value.absent(),
                Value<String?> major = const Value.absent(),
                Value<bool> onboardingCompleted = const Value.absent(),
                Value<int> onboardingStep = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => UserProfileCompanion(
                id: id,
                displayName: displayName,
                role: role,
                customRole: customRole,
                major: major,
                onboardingCompleted: onboardingCompleted,
                onboardingStep: onboardingStep,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String displayName,
                required String role,
                Value<String?> customRole = const Value.absent(),
                Value<String?> major = const Value.absent(),
                Value<bool> onboardingCompleted = const Value.absent(),
                Value<int> onboardingStep = const Value.absent(),
                required DateTime updatedAt,
              }) => UserProfileCompanion.insert(
                id: id,
                displayName: displayName,
                role: role,
                customRole: customRole,
                major: major,
                onboardingCompleted: onboardingCompleted,
                onboardingStep: onboardingStep,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserProfileTable, UserProfileEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $UserProfileTable,
                    UserProfileEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserProfileTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserProfileTable,
      UserProfileEntry,
      $$UserProfileTableFilterComposer,
      $$UserProfileTableOrderingComposer,
      $$UserProfileTableAnnotationComposer,
      $$UserProfileTableCreateCompanionBuilder,
      $$UserProfileTableUpdateCompanionBuilder,
      (
        UserProfileEntry,
        BaseReferences<_$AppDatabase, $UserProfileTable, UserProfileEntry>,
      ),
      UserProfileEntry,
      PrefetchHooks Function()
    >;
typedef $$AppPreferencesTableCreateCompanionBuilder =
    AppPreferencesCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$AppPreferencesTableUpdateCompanionBuilder =
    AppPreferencesCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$AppPreferencesTableFilterComposer
    extends Composer<_$AppDatabase, $AppPreferencesTable> {
  $$AppPreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppPreferencesTableOrderingComposer
    extends Composer<_$AppDatabase, $AppPreferencesTable> {
  $$AppPreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppPreferencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppPreferencesTable> {
  $$AppPreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppPreferencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppPreferencesTable,
          AppPreferenceEntry,
          $$AppPreferencesTableFilterComposer,
          $$AppPreferencesTableOrderingComposer,
          $$AppPreferencesTableAnnotationComposer,
          $$AppPreferencesTableCreateCompanionBuilder,
          $$AppPreferencesTableUpdateCompanionBuilder,
          (
            AppPreferenceEntry,
            BaseReferences<
              _$AppDatabase,
              $AppPreferencesTable,
              AppPreferenceEntry
            >,
          ),
          AppPreferenceEntry,
          PrefetchHooks Function()
        > {
  $$AppPreferencesTableTableManager(
    _$AppDatabase db,
    $AppPreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppPreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppPreferencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppPreferencesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => AppPreferencesCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => AppPreferencesCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppPreferencesTable, AppPreferenceEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AppPreferencesTable,
                    AppPreferenceEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppPreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppPreferencesTable,
      AppPreferenceEntry,
      $$AppPreferencesTableFilterComposer,
      $$AppPreferencesTableOrderingComposer,
      $$AppPreferencesTableAnnotationComposer,
      $$AppPreferencesTableCreateCompanionBuilder,
      $$AppPreferencesTableUpdateCompanionBuilder,
      (
        AppPreferenceEntry,
        BaseReferences<_$AppDatabase, $AppPreferencesTable, AppPreferenceEntry>,
      ),
      AppPreferenceEntry,
      PrefetchHooks Function()
    >;
typedef $$ConversionCheckpointsTableCreateCompanionBuilder =
    ConversionCheckpointsCompanion Function({
      required String jobId,
      required String sourcePath,
      required String sourceName,
      Value<int> sourceSize,
      required String sourceFormat,
      Value<int> elementIndex,
      Value<int> elementTotal,
      Value<String> stage,
      Value<int> permille,
      Value<String> assetsSoFar,
      Value<String> markdownSoFar,
      Value<String> state,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ConversionCheckpointsTableUpdateCompanionBuilder =
    ConversionCheckpointsCompanion Function({
      Value<String> jobId,
      Value<String> sourcePath,
      Value<String> sourceName,
      Value<int> sourceSize,
      Value<String> sourceFormat,
      Value<int> elementIndex,
      Value<int> elementTotal,
      Value<String> stage,
      Value<int> permille,
      Value<String> assetsSoFar,
      Value<String> markdownSoFar,
      Value<String> state,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$ConversionCheckpointsTableFilterComposer
    extends Composer<_$AppDatabase, $ConversionCheckpointsTable> {
  $$ConversionCheckpointsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get jobId => $composableBuilder(
    column: $table.jobId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourcePath => $composableBuilder(
    column: $table.sourcePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sourceSize => $composableBuilder(
    column: $table.sourceSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceFormat => $composableBuilder(
    column: $table.sourceFormat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get elementIndex => $composableBuilder(
    column: $table.elementIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get elementTotal => $composableBuilder(
    column: $table.elementTotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get permille => $composableBuilder(
    column: $table.permille,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get assetsSoFar => $composableBuilder(
    column: $table.assetsSoFar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get markdownSoFar => $composableBuilder(
    column: $table.markdownSoFar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ConversionCheckpointsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConversionCheckpointsTable> {
  $$ConversionCheckpointsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get jobId => $composableBuilder(
    column: $table.jobId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourcePath => $composableBuilder(
    column: $table.sourcePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sourceSize => $composableBuilder(
    column: $table.sourceSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceFormat => $composableBuilder(
    column: $table.sourceFormat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get elementIndex => $composableBuilder(
    column: $table.elementIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get elementTotal => $composableBuilder(
    column: $table.elementTotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get permille => $composableBuilder(
    column: $table.permille,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get assetsSoFar => $composableBuilder(
    column: $table.assetsSoFar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get markdownSoFar => $composableBuilder(
    column: $table.markdownSoFar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConversionCheckpointsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConversionCheckpointsTable> {
  $$ConversionCheckpointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get jobId =>
      $composableBuilder(column: $table.jobId, builder: (column) => column);

  GeneratedColumn<String> get sourcePath => $composableBuilder(
    column: $table.sourcePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sourceSize => $composableBuilder(
    column: $table.sourceSize,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceFormat => $composableBuilder(
    column: $table.sourceFormat,
    builder: (column) => column,
  );

  GeneratedColumn<int> get elementIndex => $composableBuilder(
    column: $table.elementIndex,
    builder: (column) => column,
  );

  GeneratedColumn<int> get elementTotal => $composableBuilder(
    column: $table.elementTotal,
    builder: (column) => column,
  );

  GeneratedColumn<String> get stage =>
      $composableBuilder(column: $table.stage, builder: (column) => column);

  GeneratedColumn<int> get permille =>
      $composableBuilder(column: $table.permille, builder: (column) => column);

  GeneratedColumn<String> get assetsSoFar => $composableBuilder(
    column: $table.assetsSoFar,
    builder: (column) => column,
  );

  GeneratedColumn<String> get markdownSoFar => $composableBuilder(
    column: $table.markdownSoFar,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ConversionCheckpointsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConversionCheckpointsTable,
          ConversionCheckpointEntry,
          $$ConversionCheckpointsTableFilterComposer,
          $$ConversionCheckpointsTableOrderingComposer,
          $$ConversionCheckpointsTableAnnotationComposer,
          $$ConversionCheckpointsTableCreateCompanionBuilder,
          $$ConversionCheckpointsTableUpdateCompanionBuilder,
          (
            ConversionCheckpointEntry,
            BaseReferences<
              _$AppDatabase,
              $ConversionCheckpointsTable,
              ConversionCheckpointEntry
            >,
          ),
          ConversionCheckpointEntry,
          PrefetchHooks Function()
        > {
  $$ConversionCheckpointsTableTableManager(
    _$AppDatabase db,
    $ConversionCheckpointsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConversionCheckpointsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ConversionCheckpointsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ConversionCheckpointsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> jobId = const Value.absent(),
                Value<String> sourcePath = const Value.absent(),
                Value<String> sourceName = const Value.absent(),
                Value<int> sourceSize = const Value.absent(),
                Value<String> sourceFormat = const Value.absent(),
                Value<int> elementIndex = const Value.absent(),
                Value<int> elementTotal = const Value.absent(),
                Value<String> stage = const Value.absent(),
                Value<int> permille = const Value.absent(),
                Value<String> assetsSoFar = const Value.absent(),
                Value<String> markdownSoFar = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConversionCheckpointsCompanion(
                jobId: jobId,
                sourcePath: sourcePath,
                sourceName: sourceName,
                sourceSize: sourceSize,
                sourceFormat: sourceFormat,
                elementIndex: elementIndex,
                elementTotal: elementTotal,
                stage: stage,
                permille: permille,
                assetsSoFar: assetsSoFar,
                markdownSoFar: markdownSoFar,
                state: state,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String jobId,
                required String sourcePath,
                required String sourceName,
                Value<int> sourceSize = const Value.absent(),
                required String sourceFormat,
                Value<int> elementIndex = const Value.absent(),
                Value<int> elementTotal = const Value.absent(),
                Value<String> stage = const Value.absent(),
                Value<int> permille = const Value.absent(),
                Value<String> assetsSoFar = const Value.absent(),
                Value<String> markdownSoFar = const Value.absent(),
                Value<String> state = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ConversionCheckpointsCompanion.insert(
                jobId: jobId,
                sourcePath: sourcePath,
                sourceName: sourceName,
                sourceSize: sourceSize,
                sourceFormat: sourceFormat,
                elementIndex: elementIndex,
                elementTotal: elementTotal,
                stage: stage,
                permille: permille,
                assetsSoFar: assetsSoFar,
                markdownSoFar: markdownSoFar,
                state: state,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $ConversionCheckpointsTable,
                    ConversionCheckpointEntry
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ConversionCheckpointsTable,
                    ConversionCheckpointEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ConversionCheckpointsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConversionCheckpointsTable,
      ConversionCheckpointEntry,
      $$ConversionCheckpointsTableFilterComposer,
      $$ConversionCheckpointsTableOrderingComposer,
      $$ConversionCheckpointsTableAnnotationComposer,
      $$ConversionCheckpointsTableCreateCompanionBuilder,
      $$ConversionCheckpointsTableUpdateCompanionBuilder,
      (
        ConversionCheckpointEntry,
        BaseReferences<
          _$AppDatabase,
          $ConversionCheckpointsTable,
          ConversionCheckpointEntry
        >,
      ),
      ConversionCheckpointEntry,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ConversionHistoryTableTableManager get conversionHistory =>
      $$ConversionHistoryTableTableManager(_db, _db.conversionHistory);
  $$DailyUsageTableTableManager get dailyUsage =>
      $$DailyUsageTableTableManager(_db, _db.dailyUsage);
  $$UserProfileTableTableManager get userProfile =>
      $$UserProfileTableTableManager(_db, _db.userProfile);
  $$AppPreferencesTableTableManager get appPreferences =>
      $$AppPreferencesTableTableManager(_db, _db.appPreferences);
  $$ConversionCheckpointsTableTableManager get conversionCheckpoints =>
      $$ConversionCheckpointsTableTableManager(_db, _db.conversionCheckpoints);
}
