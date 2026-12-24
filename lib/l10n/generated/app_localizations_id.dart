// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get navHome => 'Beranda';

  @override
  String get navHistory => 'Riwayat';

  @override
  String get navEditor => 'Editor';

  @override
  String get navSettings => 'Pengaturan';

  @override
  String get actionConvertFile => 'Convert File';

  @override
  String get actionConvertFileNow => 'Convert File Sekarang';

  @override
  String get actionConvertAgain => 'Convert lagi';

  @override
  String get actionStartConversion => 'Konversi file';

  @override
  String get actionMergeFiles => 'Gabungkan file';

  @override
  String get actionContinue => 'Lanjutkan';

  @override
  String get actionBack => 'Kembali';

  @override
  String get confirmNoFile => 'Tidak ada file yang dipilih.';

  @override
  String get confirmTitle => 'Konfirmasi';

  @override
  String get xlsxHiddenSheetTitle => 'Sheet tersembunyi ditemukan';

  @override
  String get xlsxHiddenSheetMessage =>
      'Mengekspornya dapat menampilkan data yang tidak terlihat di spreadsheet.';

  @override
  String get xlsxHiddenSheetExportAll => 'Ekspor sheet tersembunyi';

  @override
  String get xlsxHiddenSheetVisibleOnly => 'Sheet terlihat saja';

  @override
  String get xlsxInspectionFailed =>
      'Visibilitas sheet tidak dapat diperiksa. Konversi diblokir agar data tersembunyi tidak diekspor tanpa konfirmasi.';

  @override
  String get quotaChecking => 'Memeriksa kuota...';

  @override
  String quotaRemaining(int remaining, int limit) {
    return '$remaining dari $limit kuota tersisa';
  }

  @override
  String get quotaUnavailable => 'Tidak bisa dikonversi';

  @override
  String get actionCancel => 'Batal';

  @override
  String get actionDelete => 'Hapus';

  @override
  String get actionLater => 'Nanti saja';

  @override
  String get actionStart => 'Mulai';

  @override
  String get settingsProfile => 'Profil';

  @override
  String get settingsName => 'Nama';

  @override
  String get settingsRole => 'Peran';

  @override
  String get settingsMajor => 'Bidang / jurusan';

  @override
  String get settingsAppearance => 'Tampilan';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsLanguage => 'Bahasa';

  @override
  String get settingsLanguageSystem => 'Ikuti perangkat';

  @override
  String get settingsLanguageIndonesian => 'Indonesia';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsOnboarding => 'Onboarding';

  @override
  String get settingsNotifications => 'Notifikasi';

  @override
  String get settingsNotificationTitle => 'Notifikasi konversi selesai';

  @override
  String get settingsNotificationLoading => 'Memuat status...';

  @override
  String get settingsNotificationDisabled =>
      'Belum diizinkan. Tekan untuk mengaktifkan.';

  @override
  String get settingsNotificationHelp =>
      'Buka setelan sistem > Notifikasi > DoMark untuk mengaktifkan.';

  @override
  String get settingsThemeSystem => 'Sistem';

  @override
  String get settingsThemeLight => 'Terang';

  @override
  String get settingsThemeDark => 'Gelap';

  @override
  String get homeBatchConvert => 'Konversi beberapa file';

  @override
  String get homeSupportedFormats =>
      'Pilih format .docx, .pptx, .xlsx, .csv, atau .pdf. Semua diproses di perangkat ini.';

  @override
  String get homeSupportedFormatsHeading => 'Format yang didukung';

  @override
  String get homePrivacy =>
      'Dokumen Anda tidak pernah meninggalkan perangkat ini.';

  @override
  String get homeGreeting => 'Halo!';

  @override
  String homeGreetingNamed(String name) {
    return 'Halo, $name';
  }

  @override
  String get formatDocx => 'Dokumen Word';

  @override
  String get formatDocxDetails => 'Heading, tebal, tabel, gambar';

  @override
  String get formatPptx => 'Presentasi';

  @override
  String get formatPptxDetails => 'Per slide, termasuk gambar';

  @override
  String get formatXlsx => 'Spreadsheet';

  @override
  String get formatXlsxDetails => 'Tabel per sheet';

  @override
  String get formatPdf => 'Dokumen PDF';

  @override
  String get formatPdfDetails => 'Outline atau heuristik font';

  @override
  String get homeRecentConversions => 'Konversi terbaru';

  @override
  String get homeLastConverted => 'Terakhir dikonversi';

  @override
  String get resumeTitle => 'Konversi belum selesai';

  @override
  String resumeJobSummary(String fileName, String summary) {
    return '$fileName, $summary';
  }

  @override
  String get resumeAbandon => 'Abaikan';

  @override
  String resumeFailed(String error) {
    return 'Gagal melanjutkan: $error';
  }

  @override
  String resumeAbandonFailed(String error) {
    return 'Gagal membuang pekerjaan: $error';
  }

  @override
  String get historyNoFilterMatch => 'Tidak ada yang cocok';

  @override
  String get historyNoFilterMatchSingular =>
      'Riwayat Anda ada, tetapi tidak ada entri yang cocok dengan filter ini.';

  @override
  String get historyNoFilterMatchPlural =>
      'Riwayat Anda ada, tetapi tidak ada entri yang cocok dengan filter aktif.';

  @override
  String get historySearchHint => 'Cari nama file';

  @override
  String get historyFormatCombined => 'Gabungan';

  @override
  String get historyPeriodAll => 'Semua';

  @override
  String get historyPeriodToday => 'Hari ini';

  @override
  String get historyPeriodWeek => '7 hari';

  @override
  String get historyPeriodMonth => '30 hari';

  @override
  String get historyMergeChoose => 'Pilih file untuk digabung';

  @override
  String get historyMergeTitle => 'Gabungkan file';

  @override
  String historyMergeSelected(int count) {
    return '$count dipilih. Pilih minimal 2 hasil.';
  }

  @override
  String get historyMergeDescription =>
      'Gabungkan beberapa hasil Markdown menjadi satu.';

  @override
  String get historyChooseCancel => 'Batal memilih';

  @override
  String get historyChooseContinue => 'Lanjutkan';

  @override
  String get historyChooseFiles => 'Pilih untuk digabung';

  @override
  String get tourTitle => 'Tur aplikasi';

  @override
  String get tourConvertTitle => 'Mulai dari tombol tambah';

  @override
  String get tourConvertBody =>
      'Pilih file DOCX, PPTX, XLSX, CSV, atau PDF. Semua diproses di perangkat ini tanpa server.';

  @override
  String get tourHistoryTitle => 'Hasil tersimpan di Riwayat';

  @override
  String get tourHistoryBody =>
      'Setiap hasil konversi tersimpan di tab Riwayat, termasuk gambar hasil ekstraksi.';

  @override
  String get tourEditorTitle => 'Buka Editor kapan saja';

  @override
  String get tourEditorBody =>
      'Edit hasil Markdown di aplikasi, lalu salin atau bagikan.';

  @override
  String get tourSettingsTitle => 'Atur preferensi aplikasi';

  @override
  String get tourSettingsBody =>
      'Ubah tema atau bahasa dan atur preferensi lainnya di sini.';

  @override
  String get tourSkip => 'Lewati';

  @override
  String get tourFinished => 'Selesai';

  @override
  String get mergePageTitle => 'Gabung file';

  @override
  String get mergeOrderTitle => 'Urutan dokumen';

  @override
  String get mergeReorderHint => 'Tekan dan tahan ikon untuk mengubah urutan.';

  @override
  String get mergeOutputTitle => 'Judul hasil';

  @override
  String get mergeTitleHint => 'misal: Catatan kuliah';

  @override
  String get mergeIncludeToc => 'Sertakan daftar isi otomatis';

  @override
  String get mergeTocDescription => 'Ditambahkan di awal dokumen';

  @override
  String get mergeAction => 'Gabungkan';

  @override
  String get drawerUser => 'Pengguna';

  @override
  String get drawerUnconfigured => 'Belum diatur';

  @override
  String get drawerAbout => 'Tentang Aplikasi';

  @override
  String get aboutTitle => 'Tentang';

  @override
  String get aboutVersionLabel => 'Versi';

  @override
  String get aboutGithubLabel => 'Kode sumber';

  @override
  String get aboutLicenseLabel => 'Lisensi';

  @override
  String get aboutLicenseBody =>
      'Apache-2.0. Nama dan logo DoMark tidak termasuk lisensi (lihat NOTICE).';

  @override
  String get aboutUpdateTitle => 'Memperbarui aplikasi';

  @override
  String get aboutUpdateBody =>
      'Unduh APK terbaru dari GitHub Releases, buka filenya, izinkan pemasangan dari sumber ini, lalu pasang di atas versi lama tanpa mencopot aplikasi. Riwayat tetap di perangkat ini dan tidak ikut cadangan Android.';

  @override
  String get drawerHelp => 'Bantuan dan FAQ';

  @override
  String get drawerPrivacy => 'Kebijakan Privasi';

  @override
  String get drawerComingSoon => 'Segera hadir';

  @override
  String get drawerOfflineNote =>
      'Semua konversi berjalan di perangkat ini. Dokumen tidak diunggah ke server konversi.';

  @override
  String get close => 'Tutup';

  @override
  String get emptyEditorTitle => 'Editor Markdown';

  @override
  String get emptyEditorTip =>
      'Buka hasil dari Riwayat, lalu pilih Edit Markdown.';

  @override
  String get emptyHistoryTitle => 'Belum ada riwayat konversi';

  @override
  String get emptyHistoryTip =>
      'Konversi dokumen pertama Anda dan hemat token AI.';

  @override
  String get openHistory => 'Buka Riwayat';

  @override
  String get conversionComplete => 'Konversi selesai';

  @override
  String get conversionFailed => 'Konversi gagal';

  @override
  String get conversionFinished => 'Selesai';

  @override
  String get conversionSuccess => 'Dokumen berhasil dikonversi';

  @override
  String get conversionBatchResults => 'Hasil beberapa file';

  @override
  String get noConversionResult => 'Belum ada hasil konversi.';

  @override
  String batchSummary(int succeeded, int total) {
    return '$succeeded dari $total file berhasil dikonversi.';
  }

  @override
  String get batchConversionSuccess => 'Konversi berhasil';

  @override
  String conversionDuration(String duration) {
    return 'Selesai dalam $duration';
  }

  @override
  String get resultActionsHeading => 'Simpan atau bagikan hasilnya';

  @override
  String get markdownWithAssets => 'Markdown + aset';

  @override
  String get markdownOnly => 'Markdown';

  @override
  String get copyMarkdown => 'Salin teks Markdown';

  @override
  String get markdownCopied => 'Markdown disalin ke clipboard.';

  @override
  String get shareFile => 'Bagikan file';

  @override
  String get previewResult => 'Preview hasil';

  @override
  String get previewTitle => 'Pratinjau';

  @override
  String get previewLoading => 'Memuat pratinjau';

  @override
  String get previewCopyTooltip => 'Salin Markdown';

  @override
  String get previewShareTooltip => 'Bagikan atau unduh file';

  @override
  String get previewEditTooltip => 'Edit Markdown';

  @override
  String get previewRenderedMode => 'Preview';

  @override
  String get previewRawMode => 'Markdown';

  @override
  String get previewUnavailable =>
      'Hasil belum bisa dimuat. Silakan coba lagi.';

  @override
  String get previewEmpty =>
      'File hasil terbaca, tetapi tidak berisi teks Markdown.';

  @override
  String get retryLoad => 'Coba lagi';

  @override
  String get detailTitle => 'Detail riwayat';

  @override
  String get detailCopied => 'Markdown disalin ke clipboard.';

  @override
  String get detailCopiedLabel => 'Tersalin';

  @override
  String get editMarkdown => 'Edit Markdown';

  @override
  String get imageUnavailable => 'Gambar tidak tersedia';

  @override
  String get editorWriteMarkdown => 'Tulis Markdown di sini';

  @override
  String get editorSaving => 'Menyimpan';

  @override
  String get editorSaved => 'Tersimpan';

  @override
  String get editorUnsaved => 'Perubahan belum disimpan';

  @override
  String get editorBold => 'Tebal';

  @override
  String get editorItalic => 'Miring';

  @override
  String get editorBoldPlaceholder => 'tebal';

  @override
  String get editorItalicPlaceholder => 'miring';

  @override
  String get editorHeading => 'Heading';

  @override
  String get editorTable => 'Tabel';

  @override
  String get characters => 'Karakter';

  @override
  String get images => 'Gambar';

  @override
  String get type => 'Jenis';

  @override
  String get historyDeleteTitle => 'Hapus dari riwayat?';

  @override
  String historyDeleteMessage(String fileName) {
    return '$fileName dan hasil konversinya akan dihapus. Tindakan ini tidak dapat dibatalkan.';
  }

  @override
  String get onboardingNameTitle => 'Siapa nama Anda?';

  @override
  String get onboardingNameSubtitle =>
      'Dipakai untuk menyapa Anda di DoMark. Disimpan di perangkat ini.';

  @override
  String get onboardingRoleTitle => 'Anda siapa?';

  @override
  String get onboardingRoleSubtitle => 'Agar contoh di DoMark relevan.';

  @override
  String get onboardingNameHint => 'misal: Alex';

  @override
  String get onboardingMajorHint => 'misal: Ilmu Komputer';

  @override
  String get onboardingOptional => 'opsional';

  @override
  String get onboardingRole => 'Peran';

  @override
  String get onboardingMajor => 'Bidang / jurusan';

  @override
  String get onboardingBegin => 'Mulai';

  @override
  String onboardingStepLabel(int step, int total) {
    return 'Langkah $step dari $total';
  }

  @override
  String get roleStudent => 'Mahasiswa';

  @override
  String get roleStudentHint => 'kuliah, tugas, makalah';

  @override
  String get roleTeacher => 'Dosen atau pengajar';

  @override
  String get roleTeacherHint => 'materi, soal, riset';

  @override
  String get roleProfessional => 'Profesional atau pekerja';

  @override
  String get roleProfessionalHint => 'dokumen kerja, laporan';

  @override
  String get roleOther => 'Lainnya';

  @override
  String get roleOtherHint => 'tulis sendiri peran Anda';

  @override
  String get onboardingOtherRole => 'Peran lainnya';

  @override
  String get onboardingOtherRoleHint => 'misal: Freelancer';

  @override
  String get editorMarkdown => 'Editor Markdown';

  @override
  String get editorSaveNow => 'Simpan sekarang';

  @override
  String get editorLink => 'Tautan';

  @override
  String get historyClearSearch => 'Bersihkan pencarian';

  @override
  String get historyClearFilter => 'Bersihkan filter';

  @override
  String get historySelectFile => 'Pilih file';

  @override
  String get historyCancelSelection => 'Batal memilih';

  @override
  String get historyDelete => 'Hapus';

  @override
  String get menu => 'Menu';

  @override
  String get back => 'Kembali';

  @override
  String get unknownValue => '-';

  @override
  String get actionPickFile => 'Pilih file';

  @override
  String get actionPickOther => 'Pilih file lain';

  @override
  String get actionConvert => 'Konversi';

  @override
  String actionConvertCount(int count) {
    return 'Konversi $count file';
  }

  @override
  String get actionNext => 'Lanjut';

  @override
  String get actionViewPreview => 'Lihat pratinjau';

  @override
  String get actionOpenPreview => 'Buka pratinjau';

  @override
  String get actionCopy => 'Salin';

  @override
  String get actionShare => 'Bagikan';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionRetry => 'Coba lagi';

  @override
  String get homeQuotaToday => 'Sisa kuota hari ini';

  @override
  String homeQuotaOf(int limit) {
    return 'dari $limit file';
  }

  @override
  String get homeOnDevice => 'Di perangkat';

  @override
  String homeResetNote(String time) {
    return 'Diatur ulang pukul $time. Maks. 15 MB per file.';
  }

  @override
  String get homeSeeAll => 'Lihat semua';

  @override
  String get homeTipTitle => 'Hemat token AI';

  @override
  String get homeTipBody =>
      'Markdown ringkas dan mudah ditempel ke asisten AI.';

  @override
  String get confirmReady => 'Siap';

  @override
  String get confirmTooLarge => 'Terlalu besar';

  @override
  String get confirmRejected => 'Ditolak';

  @override
  String get confirmTooLargeNote =>
      'Ukuran file melebihi 15 MB. Pilih file yang lebih kecil. Kuota Anda tidak berkurang.';

  @override
  String confirmQuotaNote(int remaining, int limit) {
    return 'Sisa kuota hari ini: $remaining dari $limit.';
  }

  @override
  String batchSelected(int count) {
    return '$count file dipilih';
  }

  @override
  String get batchSequential => 'Diproses satu per satu di perangkat ini.';

  @override
  String batchUsesQuota(int count, int remaining) {
    return 'Memakai $count dari $remaining sisa kuota hari ini.';
  }

  @override
  String get progressTitle => 'Mengonversi';

  @override
  String get progressPreparing => 'Menyiapkan...';

  @override
  String get progressNotify =>
      'Notifikasi \"Konversi selesai\" muncul jika notifikasi diizinkan.';

  @override
  String progressBatch(int index, int total) {
    return 'File $index dari $total';
  }

  @override
  String get resultTitle => 'Hasil konversi';

  @override
  String get resultDone => 'Selesai';

  @override
  String resultZip(String name) {
    return '$name, Markdown dan aset';
  }

  @override
  String resultMd(String name) {
    return '$name, Markdown';
  }

  @override
  String get statDuration => 'Durasi';

  @override
  String get statSize => 'Ukuran';

  @override
  String durationSeconds(String value) {
    return '$value dtk';
  }

  @override
  String batchSummaryShort(int succeeded, int failed) {
    return '$succeeded berhasil, $failed gagal';
  }

  @override
  String get batchFailNote => 'File yang gagal tidak menghentikan file lain.';

  @override
  String get statusOk => 'Berhasil';

  @override
  String get statusFail => 'Gagal';

  @override
  String get errScreenTitle => 'Konversi';

  @override
  String get errFailedBody =>
      'DoMark tidak bisa menyelesaikan file ini. Coba lagi, atau simpan ulang dokumen dari aplikasi asalnya.';

  @override
  String get errQuotaTitle => 'Kuota hari ini habis';

  @override
  String errQuotaBody(int limit, String time) {
    return 'Anda sudah mengonversi $limit file. Kuota diatur ulang pukul $time. Riwayat dan editor tetap bisa dipakai.';
  }

  @override
  String get errLockedTitle => 'File dilindungi kata sandi';

  @override
  String get errLockedBody =>
      'Buka kunci dokumen di aplikasi asalnya, simpan ulang, lalu pilih lagi.';

  @override
  String get errCorruptTitle => 'File tidak bisa dibaca';

  @override
  String get errCorruptBody =>
      'Dokumen mungkin rusak. Simpan ulang dari aplikasi asalnya, lalu coba lagi.';

  @override
  String get errScanTitle => 'PDF ini tidak berisi teks';

  @override
  String get errScanBody =>
      'PDF hasil pindaian tidak didukung. Gunakan PDF yang teksnya bisa diseleksi.';

  @override
  String get errXlsTitle => 'Format .xls tidak didukung';

  @override
  String get errXlsBody =>
      'Simpan sebagai .xlsx di aplikasi spreadsheet, lalu pilih lagi.';

  @override
  String quotaMsgDaily(int used, int limit, String time) {
    return 'Kuota hari ini habis. Kamu sudah memakai $used dari $limit file. Reset pukul $time.';
  }

  @override
  String quotaMsgTooLarge(int mb) {
    return 'File terlalu besar. Ukuran maksimum satu file adalah $mb MB.';
  }

  @override
  String get quotaMsgFormat =>
      'Format file ini belum didukung. Format yang didukung: .docx, .pptx, .xlsx, .csv, dan .pdf.';

  @override
  String quotaMsgClock(String time) {
    return 'Waktu perangkat terlihat dimundurkan, jadi kuota tidak direset. Reset pukul $time.';
  }

  @override
  String get quotaMsgDenied => 'Konversi tidak diizinkan.';

  @override
  String get previewUnavailableTitle => 'Hasil belum bisa dimuat';

  @override
  String get previewMode => 'Mode tampilan';

  @override
  String get historyFormatAll => 'Semua';

  @override
  String historySelectedCount(int count) {
    return '$count dipilih';
  }

  @override
  String historyMergeCount(int count) {
    return 'Gabungkan $count file';
  }

  @override
  String historyDeleteOne(String name) {
    return 'Hapus $name';
  }

  @override
  String historySelectOne(String name) {
    return 'Pilih $name';
  }

  @override
  String get detailSelectHint =>
      'Pilih hasil di daftar untuk melihat pratinjaunya.';

  @override
  String get detailFileMissing =>
      'File hasil sudah tidak ada di perangkat ini.';

  @override
  String mergeOrderNumber(int number) {
    return 'Urutan $number';
  }

  @override
  String mergeDragTooltip(String name) {
    return 'Seret untuk mengurutkan $name';
  }

  @override
  String get settingsConversion => 'Konversi';

  @override
  String get drawerProfile => 'Profil';

  @override
  String get drawerTerms => 'Ketentuan Layanan';

  @override
  String get drawerClose => 'Tutup menu';

  @override
  String aboutVersionPill(String version) {
    return 'Versi $version';
  }

  @override
  String get aboutLicenseTitle => 'Lisensi Apache-2.0';

  @override
  String get aboutLicenseSub => 'Sumber terbuka; nama dan logo dikecualikan';

  @override
  String get aboutContact => 'Hubungi kami';

  @override
  String copiedValue(String value) {
    return '$value disalin.';
  }

  @override
  String get faqAiQ => 'Apakah DoMark memakai AI?';

  @override
  String get faqAiA =>
      'Tidak. Konversi dikerjakan pustaka pembaca dokumen di perangkat Anda.';

  @override
  String get faqFormatsQ => 'Format apa yang didukung?';

  @override
  String get faqFormatsA =>
      'DOCX, PPTX, XLSX, CSV, dan PDF yang teksnya bisa diseleksi. Format .xls lama tidak didukung.';

  @override
  String get faqPdfQ => 'Mengapa PDF saya ditolak?';

  @override
  String get faqPdfA =>
      'PDF hasil pindaian tidak berisi teks, dan PDF terkunci harus dibuka dulu di aplikasi asalnya. Ukuran maksimal 15 MB.';

  @override
  String get faqQuotaQ => 'Kapan kuota diatur ulang?';

  @override
  String faqQuotaA(String time) {
    return 'Setiap hari pukul $time. Batasnya 5 file per hari.';
  }

  @override
  String get faqMergeQ => 'Bagaimana menggabungkan file?';

  @override
  String get faqMergeA =>
      'Buka Riwayat, tekan tombol gabung di kanan atas, pilih minimal dua hasil, lalu lanjutkan.';

  @override
  String get helpMore => 'Masih butuh bantuan?';

  @override
  String get helpMoreBody =>
      'WhatsApp untuk pertanyaan umum. Laporan keamanan lewat email.';

  @override
  String get helpEmail => 'Email';

  @override
  String get helpWhatsapp => 'WhatsApp';

  @override
  String get legalDraft => 'Draf, belum berlaku.';

  @override
  String get privacyDocsTitle => 'Dokumen dan konversi';

  @override
  String get privacyDocsBody =>
      'Dokumen pilihan Anda disalin ke penyimpanan internal aplikasi lalu dikonversi di perangkat. Tidak dikirim ke layanan konversi dan tidak diproses AI.';

  @override
  String get privacyBackupTitle => 'Cadangan Android';

  @override
  String get privacyBackupBody =>
      'Dokumen, hasil konversi, dan basis data riwayat tidak disertakan dalam cadangan Android, jadi tidak berpindah ke ponsel baru. Simpan sendiri hasil yang ingin dipertahankan.';

  @override
  String get privacyDataTitle => 'Data di perangkat';

  @override
  String get privacyDataBody =>
      'Riwayat, kuota harian, profil, dan titik lanjut konversi. Basis data memakai SQLCipher.';

  @override
  String get privacyDeleteTitle => 'Penyimpanan dan penghapusan';

  @override
  String get privacyDeleteBody =>
      'Menghapus entri Riwayat menghapus baris dan file hasilnya. Mencopot aplikasi menghapus data aplikasi.';

  @override
  String get privacyAccountTitle => 'Akun dan izin';

  @override
  String get privacyAccountBody =>
      'Tidak ada akun. Aplikasi meminta izin notifikasi.';

  @override
  String get privacyContactTitle => 'Kontak';

  @override
  String get termsServiceTitle => 'Layanan';

  @override
  String get termsServiceBody =>
      'DoMark mengonversi DOCX, PPTX, XLSX, CSV, dan PDF berbasis teks menjadi Markdown.';

  @override
  String get termsResultTitle => 'Hasil konversi';

  @override
  String get termsResultBody =>
      'Periksa hasil sebelum dipakai atau dibagikan. File rusak, terkunci, atau tidak didukung bisa gagal dibaca.';

  @override
  String get termsDocsTitle => 'Dokumen Anda';

  @override
  String get termsDocsBody =>
      'Anda bertanggung jawab atas hak untuk memproses dan membagikan dokumen tersebut.';

  @override
  String get termsLimitTitle => 'Batas pemakaian';

  @override
  String get termsLimitBody =>
      '5 file per hari, maksimal 15 MB per file, sama untuk semua orang.';

  @override
  String get termsLawTitle => 'Tanggung jawab dan hukum';

  @override
  String get termsLawBody =>
      'Jaminan, batas tanggung jawab, dan hukum yang berlaku belum ditetapkan.';

  @override
  String get splashOnDevice => 'Semua diproses di perangkat';

  @override
  String get limitsTitle => 'Siap dipakai';

  @override
  String get limitsSubtitle => 'Semua diproses di ponsel Anda, tanpa akun.';

  @override
  String get limitsFormats => 'Konversi 5 format';

  @override
  String get limitsFormatsSub => 'DOCX, PPTX, XLSX, CSV, PDF teks';

  @override
  String get limitsPreview => 'Pratinjau dan editor';

  @override
  String get limitsPreviewSub => 'Baca, salin, rapikan';

  @override
  String get limitsMerge => 'Gabungkan hasil';

  @override
  String get limitsMergeSub => 'Satukan beberapa file';

  @override
  String get limitsPerDay => 'file per hari, maks. 15 MB per file';

  @override
  String limitsReset(String time) {
    return 'Diatur ulang pukul $time.';
  }

  @override
  String get tourNext => 'Berikutnya';

  @override
  String get onboardingMajorField => 'Bidang atau jurusan';

  @override
  String get wikilinkTitle => 'Wikilink untuk gambar';

  @override
  String get wikilinkSubtitle => 'Tulis gambar sebagai ![[nama]]';

  @override
  String get actionCancelConversion => 'Batalkan';

  @override
  String get cancellingConversion => 'Membatalkan...';

  @override
  String get statusCancelled => 'Dibatalkan';

  @override
  String progressPages(String count) {
    return 'halaman $count';
  }

  @override
  String progressSlides(String count) {
    return 'slide $count';
  }

  @override
  String progressParagraphs(String count) {
    return 'paragraf $count';
  }

  @override
  String progressSheets(String count) {
    return 'sheet $count';
  }

  @override
  String get historyDeleteAll => 'Hapus semua riwayat';

  @override
  String get historyDeleteAllTitle => 'Hapus semua riwayat?';

  @override
  String get historyDeleteAllMessage =>
      'Semua entri Riwayat dan file hasil konversinya akan dihapus. Tindakan ini tidak dapat dibatalkan.';

  @override
  String historyDeletedCount(int count) {
    return '$count entri Riwayat dihapus.';
  }

  @override
  String get settingsData => 'Data';

  @override
  String get settingsHelpAndData => 'Bantuan dan data';

  @override
  String get profileEdit => 'Ubah profil';

  @override
  String get profileSaved => 'Profil disimpan.';

  @override
  String get profileSaveFailed => 'Profil tidak bisa disimpan.';

  @override
  String get actionSave => 'Simpan';
}
