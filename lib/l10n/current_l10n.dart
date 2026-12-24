// Teks untuk kode tanpa BuildContext (controller, service, formatter).
// MaterialApp di app.dart menyetelnya setiap kali bahasa berubah. Default
// Indonesia: bahasa asli pesan-pesan ini.

import 'dart:ui' show Locale;

import 'package:domark/l10n/generated/app_localizations.dart';

AppLocalizations _current = lookupAppLocalizations(const Locale('id'));

AppLocalizations get currentL10n => _current;

void setCurrentL10n(AppLocalizations l10n) => _current = l10n;
