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
  String get guestQuotaLabel => 'Tanpa akun';

  @override
  String guestQuotaNote(int mb) {
    return 'Masuk untuk 5 file per hari. Maks. $mb MB per file.';
  }

  @override
  String get stTrialTitle => 'Jatah tanpa akun sudah dipakai';

  @override
  String confirmGuestNote(int remaining, int limit) {
    return 'Tanpa akun: sisa $remaining dari $limit konversi.';
  }

  @override
  String get homeQuotaToday => 'Sisa kuota hari ini';

  @override
  String homeQuotaOf(int limit) {
    return 'dari $limit file';
  }

  @override
  String get homeOnDevice => 'Di perangkat';

  @override
  String homeResetNote(String time, int mb) {
    return 'Diatur ulang pukul $time. Maks. $mb MB per file.';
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
  String confirmTooLargeNote(int mb) {
    return 'Ukuran file melebihi $mb MB. Pilih file yang lebih kecil. Kuota Anda tidak berkurang.';
  }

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
      'PDF hasil pindaian tidak berisi teks, dan PDF terkunci harus dibuka dulu di aplikasi asalnya. Ukuran maksimal mengikuti paket: 15 MB Gratis, 25 MB Plus, 35 MB Pro.';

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
  String get splashOnDevice => 'Semua diproses di perangkat';

  @override
  String get limitsTitle => 'Siap dipakai';

  @override
  String get limitsSubtitle => 'Konversi berjalan di ponsel Anda.';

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
  String get limitsPerDay =>
      'file per hari dengan akun gratis, maks. 15 MB per file. Tanpa akun: 1 konversi.';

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

  @override
  String legalEffective(String date) {
    return 'Berlaku sejak $date.';
  }

  @override
  String get legalEffectiveOnPublication => 'Berlaku sejak dipublikasikan.';

  @override
  String get bootErrorTitle => 'DoMark tidak bisa dibuka';

  @override
  String bootErrorBody(Object error) {
    return 'Penyimpanan terenkripsi gagal dibuka.\n$error';
  }

  @override
  String get actionTryAgain => 'Coba lagi';

  @override
  String get errEngineUnreachable => 'Tidak bisa menghubungi mesin konversi.';

  @override
  String get errEngineNotReady => 'Mesin konversi belum siap.';

  @override
  String get errResultUnreadable => 'Hasil konversi tidak bisa dibaca.';

  @override
  String get errConversionFailed => 'Konversi gagal.';

  @override
  String get errResultEmpty => 'Hasil konversi kosong.';

  @override
  String get errResultNoText => 'Hasil konversi tidak berisi teks.';

  @override
  String get errResultInvalid =>
      'Dokumen hasil tidak valid, konversi dibatalkan.';

  @override
  String get errFileNotFound => 'File tidak ditemukan.';

  @override
  String get errPermissionDenied => 'File tidak dapat dibaca (izin ditolak).';

  @override
  String get errCorruptDocument =>
      'File tidak dapat dibaca - mungkin rusak atau bukan format yang valid.';

  @override
  String get errPasswordProtected => 'File terkunci password.';

  @override
  String get errEncryptedPdf => 'File PDF ini terenkripsi.';

  @override
  String get errUnsupportedFormat => 'Format file ini belum didukung.';

  @override
  String get errLegacyXls =>
      'Format .xls belum didukung. Simpan ulang sebagai .xlsx.';

  @override
  String get errEmptyDocument =>
      'Dokumen ini kosong, tidak ada isi yang bisa dikonversi.';

  @override
  String get errTooLarge => 'File terlalu besar untuk diproses.';

  @override
  String get errWriteFailed => 'Hasil konversi gagal disimpan.';

  @override
  String get errResumeRejected =>
      'Pekerjaan yang tersisa tidak cocok dengan dokumen ini, jadi konversi diulang dari awal.';

  @override
  String get errCancelled => 'Konversi dibatalkan.';

  @override
  String get errInternal => 'Terjadi kesalahan di dalam aplikasi.';

  @override
  String errPrepareFile(Object error) {
    return 'Tidak bisa menyiapkan file: $error';
  }

  @override
  String errCheckFile(Object error) {
    return 'Tidak bisa memeriksa file: $error';
  }

  @override
  String errCheckQuota(Object error) {
    return 'Tidak bisa memeriksa kuota: $error';
  }

  @override
  String get errDoneButUnreadable =>
      'Konversi selesai tapi hasilnya tidak terbaca.';

  @override
  String errQuotaRecordFailed(Object error) {
    return 'Dokumen siap, tapi pencatatan kuota gagal: $error';
  }

  @override
  String errCheckpointCleanupFailed(Object error) {
    return 'Dokumen siap, tapi pembersihan checkpoint gagal: $error';
  }

  @override
  String get errResultNotReadable => 'Hasil konversi tidak terbaca.';

  @override
  String errReadyQuotaFailed(Object error) {
    return 'Hasil siap, tetapi pencatatan kuota gagal: $error';
  }

  @override
  String get errReadyHistoryFailed => 'Hasil siap, tetapi gagal masuk Riwayat.';

  @override
  String batchDoneNotice(Object done, Object total) {
    return '$done dari $total file berhasil dikonversi.';
  }

  @override
  String get notifDoneTitle => 'Konversi selesai';

  @override
  String notifDoneBody(Object name) {
    return '$name sudah jadi Markdown.';
  }

  @override
  String errHistorySaveFailed(Object error) {
    return 'Dokumen siap, tapi gagal disimpan ke riwayat: $error';
  }

  @override
  String get mergeErrSelectTwo =>
      'Pilih setidaknya dua hasil yang masih tersedia.';

  @override
  String get mergeErrSourceCount =>
      'Jumlah sumber hasil gabungan tidak sesuai pilihan.';

  @override
  String get mergeErrUnreadable =>
      'Hasil gabungan belum bisa dibaca untuk divalidasi.';

  @override
  String get mergeErrAssets => 'Daftar aset hasil gabungan tidak konsisten.';

  @override
  String get keyErrResponse => 'Respons Android Keystore tidak valid.';

  @override
  String get keyErrEmpty => 'Kunci kosong.';

  @override
  String keyErrOpen(Object code) {
    return 'Kunci database tidak dapat dibuka dari Android Keystore: $code';
  }

  @override
  String get keyErrEnvelope => 'Envelope kunci database rusak.';

  @override
  String get keyErrFormat => 'Kunci database memiliki format tidak valid.';

  @override
  String get keyErrMissing =>
      'Database terenkripsi ditemukan, tetapi kunci pemulihannya tidak ada. Database tidak diubah.';

  @override
  String get keyErrLegacy => 'Kunci lama database rusak; data tidak diubah.';

  @override
  String get keyErrVersion => 'Versi envelope tidak didukung.';

  @override
  String get keyErrEnvelopeUnsupported =>
      'Envelope kunci database rusak atau tidak didukung.';

  @override
  String get nameErrorEmpty => 'Nama tidak boleh kosong.';

  @override
  String get nameErrorShort => 'Nama minimal 2 karakter.';

  @override
  String get nameErrorLong => 'Nama maksimal 60 karakter.';

  @override
  String get roleErrorMissing => 'Pilih role dulu.';

  @override
  String warnImagesMissing(Object detected, Object extracted, Object missing) {
    return '$detected gambar terdeteksi, hanya $extracted yang berhasil diekstrak. $missing gambar tidak ikut disimpan.';
  }

  @override
  String warnImageReference(Object name) {
    return 'Gambar \"$name\" dirujuk di markdown tapi tidak ada di hasil ekstraksi.';
  }

  @override
  String warnTableColumns(Object line, Object bad, Object expected) {
    return 'Tabel mulai di baris $line memiliki $bad baris dengan jumlah kolom tidak sesuai ($expected kolom).';
  }

  @override
  String get warnBoldMarkers =>
      'Jumlah penanda bold (**) ganjil - ada yang tidak tertutup.';

  @override
  String get warnItalicMarkers =>
      'Jumlah penanda italic (*) ganjil - ada yang tidak tertutup.';

  @override
  String get warnCodeBlock => 'Code block (```) tidak tertutup.';

  @override
  String get warnImagePlaceholder =>
      'Placeholder gambar internal belum tergantikan di output.';

  @override
  String get stageOpening => 'Membuka dokumen';

  @override
  String get stageReading => 'Membaca isi';

  @override
  String get stageImages => 'Mengambil gambar';

  @override
  String get stageWriting => 'Menyusun Markdown';

  @override
  String get stageSaving => 'Menyimpan hasil';

  @override
  String get stageDone => 'Selesai';

  @override
  String get stageWorking => 'Memproses';

  @override
  String progressPercent(Object percent, Object stage) {
    return '$percent% selesai - $stage';
  }

  @override
  String get errSheetReplyEmpty => 'Balasan pemeriksaan sheet kosong.';

  @override
  String get errReplyUnknown => 'Balasan tidak dikenal.';

  @override
  String get errSheetListMissing => 'Daftar sheet tidak tersedia.';

  @override
  String get mergeErrTitle => 'Judul gabungan belum diisi.';

  @override
  String get mergeErrFileMissing =>
      'Salah satu file hasil sudah tidak ada di perangkat.';

  @override
  String get errOutsideStorage =>
      'File hasil berada di luar penyimpanan aplikasi.';

  @override
  String get mergeErrDuplicate =>
      'Pilihan berisi file hasil yang sama lebih dari sekali.';

  @override
  String get mergeErrFormat =>
      'Salah satu format hasil belum didukung untuk digabung.';

  @override
  String get mergeErrNoMarkdown =>
      'Salah satu arsip tidak berisi file Markdown.';

  @override
  String get mergeErrTooLarge =>
      'Hasil gabungan terlalu besar untuk divalidasi.';

  @override
  String get mergeErrBadMarkdown =>
      'Salah satu hasil berisi Markdown yang tidak dapat dibaca.';

  @override
  String get mergeErrCorrupt =>
      'Salah satu arsip hasil rusak atau memiliki aset ambigu.';

  @override
  String get mergeErrWrite =>
      'File gabungan belum berhasil disimpan. Coba lagi.';

  @override
  String get mergeErrGeneric => 'Hasil belum berhasil digabung. Coba lagi.';

  @override
  String get mergeErrNotReady =>
      'Fitur gabung file belum siap. Coba lagi sebentar.';

  @override
  String get errResultFileGone => 'File hasil sudah tidak ada di perangkat.';

  @override
  String get saveErrFormat => 'Format file hasil ini belum didukung editor.';

  @override
  String get saveErrNoMarkdown => 'Arsip hasil tidak berisi file Markdown.';

  @override
  String get saveErrTooLarge => 'Markdown terlalu besar untuk disimpan.';

  @override
  String get saveErrCorrupt => 'Arsip hasil rusak dan tidak dapat diperbarui.';

  @override
  String get saveErrGeneric => 'Perubahan belum berhasil disimpan. Coba lagi.';

  @override
  String get saveErrNotReady => 'Penyimpanan belum siap. Coba lagi sebentar.';

  @override
  String get readErrNotFound =>
      'File hasilnya sudah tidak ada di HP ini. Coba convert ulang dokumennya.';

  @override
  String get readErrOutside =>
      'File hasil ini berada di luar penyimpanan aplikasi, jadi aplikasi tidak bisa membacanya. Coba convert ulang dokumennya.';

  @override
  String get copyTooLarge =>
      'Terlalu besar untuk disalin. Bagikan berkasnya saja.';

  @override
  String get readErrTooLarge =>
      'Isi markdown-nya terlalu besar untuk ditampilkan di sini. Bagikan file hasilnya saja.';

  @override
  String get readErrType =>
      'Jenis file hasil ini belum bisa dibaca di aplikasi. Bagikan file-nya langsung sebagai gantinya.';

  @override
  String get readErrNoMarkdown =>
      'Arsip hasilnya tidak berisi file Markdown, jadi tidak ada teks yang bisa disalin. Bagikan file .zip-nya sebagai gantinya.';

  @override
  String get readErrCorrupt =>
      'Arsip hasilnya rusak atau tidak terbaca. Coba convert ulang dokumennya.';

  @override
  String get readErrNoPath =>
      'Lokasi file hasilnya tidak diketahui, jadi isinya tidak bisa dibuka. Coba convert ulang dokumennya.';

  @override
  String get readErrUnknown =>
      'File hasilnya bermasalah dan penyebabnya belum dikenali. Coba muat ulang, atau bagikan file-nya sebagai gantinya.';

  @override
  String get readErrGeneric =>
      'File hasilnya bermasalah. Bagikan file-nya sebagai gantinya.';

  @override
  String get readErrNotReady =>
      'Aplikasi belum bisa membaca file hasil. Coba lagi sebentar.';

  @override
  String get resumePartial => 'diproses sebagian';

  @override
  String get pickCancelled => 'Pemilihan file dibatalkan.';

  @override
  String get pickBusy => 'Ada file picker yang sedang terbuka.';

  @override
  String get pickNotReady => 'Aplikasi belum siap memilih file.';

  @override
  String get previewUnsupported =>
      'Pratinjau tidak bisa dibuat untuk file ini.';

  @override
  String get pickUnreadable => 'File tidak bisa dibaca. Coba pilih file lain.';

  @override
  String get pickFailed => 'Gagal membuka file picker.';

  @override
  String get pickChannelMissing =>
      'Channel impor file belum terdaftar di sisi native.';

  @override
  String get pickNoResult => 'Native tidak mengirim hasil.';

  @override
  String get pickInvalid => 'Data impor tidak valid.';

  @override
  String get pickNoPath =>
      'Native tidak mengembalikan path file yang bisa dibaca.';

  @override
  String get thumbEmpty => 'Thumbnail kosong.';

  @override
  String get thumbNoImage => 'Thumbnail tidak berisi data gambar.';

  @override
  String get previewFailed => 'Pratinjau gagal dibuat.';

  @override
  String get thumbChannelMissing => 'Channel thumbnail belum terdaftar.';

  @override
  String get shareErrNoPath => 'Lokasi file hasilnya tidak diketahui.';

  @override
  String get shareErrGone =>
      'File hasilnya sudah tidak ada. Coba convert ulang dokumennya.';

  @override
  String get shareErrForbidden =>
      'File hasil ini tidak bisa dibagikan dari luar aplikasi.';

  @override
  String get shareErrPrepare =>
      'File hasil tidak bisa disiapkan untuk dibagikan.';

  @override
  String get shareErrNoApp =>
      'Tidak ada aplikasi di HP ini yang bisa membuka file .zip. Pasang file manager atau aplikasi arsip dulu.';

  @override
  String get appNotReady => 'Aplikasi belum siap. Coba lagi sebentar.';

  @override
  String get shareErrNotReady => 'Fitur berbagi belum siap di aplikasi ini.';

  @override
  String get shareErrMenu => 'Tidak bisa membuka menu berbagi.';

  @override
  String get editorLoadFailed => 'Isi dokumen belum bisa dimuat.';

  @override
  String get editorSavedNoSummary =>
      'Tersimpan, tetapi ringkasan Riwayat belum diperbarui';

  @override
  String get editorSaveFailed => 'Perubahan belum berhasil disimpan';

  @override
  String get editorSaveFailedSentence => 'Perubahan belum berhasil disimpan.';

  @override
  String get editorLinkText => 'teks tautan';

  @override
  String get editorTableTemplate =>
      '\n| Kolom 1 | Kolom 2 |\n| --- | --- |\n| Isi | Isi |\n';

  @override
  String get detailNoPath =>
      'Entry ini tetap ada, tapi lokasi file hasilnya tidak diketahui. Coba convert ulang dokumennya.';

  @override
  String get detailEmptyContent =>
      'File hasilnya terbaca tapi isinya kosong, jadi tidak ada teks yang bisa disalin.';

  @override
  String historyTodayAt(Object time) {
    return 'Hari ini, $time';
  }

  @override
  String historyYesterdayAt(Object time) {
    return 'Kemarin, $time';
  }

  @override
  String get mergeDefaultTitle => 'Gabungan dokumen';

  @override
  String get mergeTitleRequired => 'Judul hasil perlu diisi.';

  @override
  String get mergeProcessFailed =>
      'Hasil belum bisa diproses. Silakan coba lagi.';

  @override
  String get mergeHistoryFailed =>
      'Hasil gabungan dibuat, tetapi gagal dicatat ke Riwayat.';

  @override
  String get historyLoadFailed => 'Gagal memuat riwayat';

  @override
  String get progressSemantics => 'Progres konversi';

  @override
  String resumeUnitPage(Object index, Object total) {
    return 'halaman $index dari $total';
  }

  @override
  String resumeUnitSlide(Object index, Object total) {
    return 'slide $index dari $total';
  }

  @override
  String resumeUnitParagraph(Object index, Object total) {
    return 'paragraf $index dari $total';
  }

  @override
  String resumeUnitSection(Object index, Object total) {
    return 'bagian $index dari $total';
  }

  @override
  String get monthShortNames =>
      'Jan,Feb,Mar,Apr,Mei,Jun,Jul,Agu,Sep,Okt,Nov,Des';

  @override
  String quotaBatchSegments(int used, int limit) {
    return 'Konversi ini memakai $used dari $limit kuota harian';
  }

  @override
  String get editorSavingMsg => 'Menyimpan perubahan';

  @override
  String get editorSavedMsg => 'Semua perubahan tersimpan';

  @override
  String get fallbackFileName => 'dokumen';

  @override
  String get pickNoApp => 'Tidak ada aplikasi file manager di perangkat ini.';

  @override
  String get accSignIn => 'Masuk';

  @override
  String get accSignUp => 'Buat akun';

  @override
  String get accSignOut => 'Keluar';

  @override
  String get accEmail => 'Email';

  @override
  String get accPassword => 'Kata sandi';

  @override
  String get accName => 'Nama';

  @override
  String get accCode => 'Kode 6 digit';

  @override
  String get accNewPassword => 'Kata sandi baru';

  @override
  String get accCurrentPassword => 'Kata sandi saat ini';

  @override
  String get accNewEmail => 'Email baru';

  @override
  String get accPasswordHint => 'Minimal 8 karakter';

  @override
  String get accConsent =>
      'Saya menyetujui Ketentuan Layanan dan Kebijakan Privasi';

  @override
  String get accReadTerms => 'Baca Ketentuan';

  @override
  String get accReadPrivacy => 'Baca Kebijakan Privasi';

  @override
  String get accNoAccount => 'Belum punya akun? Buat akun';

  @override
  String get accForgot => 'Lupa kata sandi?';

  @override
  String get accVerifyTitle => 'Periksa email Anda';

  @override
  String accVerifyBody(String email) {
    return 'Kami mengirim kode ke $email. Berlaku 10 menit.';
  }

  @override
  String get accVerify => 'Verifikasi';

  @override
  String get accResend => 'Kirim ulang kode';

  @override
  String get accCodeSent => 'Kode sudah dikirim.';

  @override
  String get accForgotTitle => 'Atur ulang kata sandi';

  @override
  String get accForgotBody =>
      'Masukkan email Anda, kami kirim kode atur ulang.';

  @override
  String get accSendCode => 'Kirim kode';

  @override
  String get accContinue => 'Lanjutkan';

  @override
  String get accSavePassword => 'Simpan kata sandi';

  @override
  String get accPasswordSaved =>
      'Kata sandi tersimpan. Masuk dengan kata sandi baru.';

  @override
  String get accTitle => 'Akun';

  @override
  String get accGuest => 'Anda belum masuk';

  @override
  String get accGuestBody =>
      'Masuk untuk 5 file per hari dan menyimpan aktivitas Anda.';

  @override
  String get accEditProfile => 'Ubah profil';

  @override
  String get accChangeEmail => 'Ganti email';

  @override
  String get accChangePassword => 'Ganti kata sandi';

  @override
  String get accDevices => 'Perangkat dan sesi';

  @override
  String get accThisDevice => 'Perangkat ini';

  @override
  String get accOtherDevice => 'Perangkat lain';

  @override
  String get accRevoke => 'Keluarkan perangkat ini';

  @override
  String get accDelete => 'Hapus akun';

  @override
  String get accDeleteBody =>
      'Ini menghapus akun dan aktivitas tersinkron serta membatalkan langganan aktif. File dan riwayat di perangkat ini tetap ada. Tidak bisa dibatalkan.';

  @override
  String get accDeleteConfirm => 'Hapus akun saya';

  @override
  String get accDeleted => 'Akun dihapus.';

  @override
  String get accSaved => 'Tersimpan.';

  @override
  String get accEmailChanged => 'Email diganti.';

  @override
  String get actTitle => 'Aktivitas';

  @override
  String get actChars => 'Karakter';

  @override
  String get actFiles => 'File';

  @override
  String get actStreak => 'Hari beruntun';

  @override
  String get actFormats => 'Per format';

  @override
  String get actEmpty => 'Belum ada konversi.';

  @override
  String actDay(String day, String chars) {
    return '$day: $chars karakter';
  }

  @override
  String actHeatmapLabel(String weeks) {
    return 'Karakter yang dikonversi per hari, $weeks minggu terakhir';
  }

  @override
  String get planTitle => 'Paket';

  @override
  String get planCurrent => 'Paket saat ini';

  @override
  String get planGuest => 'Tamu';

  @override
  String get planFree => 'Gratis';

  @override
  String get planPlus => 'Plus';

  @override
  String get planPro => 'Pro';

  @override
  String planRemaining(String remaining, String limit) {
    return 'Sisa $remaining dari $limit file hari ini';
  }

  @override
  String get planUnlimited => 'File tanpa batas per hari';

  @override
  String planLimits(String files, String mb) {
    return '$files file per hari, maksimal $mb MB per file';
  }

  @override
  String planLimitsUnlimited(String mb) {
    return 'File tanpa batas, maksimal $mb MB per file';
  }

  @override
  String planPrice(String price) {
    return 'USD $price per bulan';
  }

  @override
  String planChoose(String plan) {
    return 'Pilih $plan';
  }

  @override
  String get checkoutTitle => 'Ringkasan pembayaran';

  @override
  String get checkoutNote =>
      'Ditagih bulanan lewat PayPal. Tanpa masa coba. Bisa dibatalkan kapan saja; akses berlaku sampai akhir periode yang sudah dibayar.';

  @override
  String get checkoutSandbox =>
      'Mode uji: tidak ada uang sungguhan yang ditagih.';

  @override
  String get checkoutPay => 'Lanjut ke PayPal';

  @override
  String get payProcessing => 'Memeriksa pembayaran...';

  @override
  String get paySuccess => 'Langganan aktif';

  @override
  String get paySuccessBody => 'Terima kasih. Batas baru langsung berlaku.';

  @override
  String get payPending => 'Pembayaran belum terkonfirmasi';

  @override
  String get payPendingBody =>
      'PayPal belum mengonfirmasi. Tidak ada perubahan sampai terkonfirmasi.';

  @override
  String get payCheckAgain => 'Periksa lagi';

  @override
  String get payCanceled => 'Pembayaran dibatalkan';

  @override
  String get payCanceledBody => 'Anda tidak ditagih.';

  @override
  String get payFailed => 'Pembayaran gagal';

  @override
  String get payFailedBody => 'Coba lagi, atau periksa akun PayPal Anda.';

  @override
  String get subManage => 'Kelola langganan';

  @override
  String subRenews(String date) {
    return 'Diperpanjang $date';
  }

  @override
  String subEnds(String date) {
    return 'Akses berakhir $date';
  }

  @override
  String get subCancel => 'Batalkan langganan';

  @override
  String get subCancelAsk => 'Batalkan langganan?';

  @override
  String get subCancelBody =>
      'Tidak ada tagihan lagi. Akses tetap sampai periode yang dibayar berakhir.';

  @override
  String get subKeep => 'Tetap berlangganan';

  @override
  String get subHistory => 'Riwayat pembayaran';

  @override
  String get subNoPayments => 'Belum ada pembayaran.';

  @override
  String get subPaid => 'Dibayar';

  @override
  String get subFailedRow => 'Gagal';

  @override
  String get stQuotaTitle => 'Kuota harian habis';

  @override
  String get stSeePlans => 'Lihat paket';

  @override
  String get stExpiredTitle => 'Sesi berakhir';

  @override
  String get stExpiredBody => 'Masuk lagi untuk melanjutkan dengan akun Anda.';

  @override
  String get stOfflineTitle => 'Tidak ada internet';

  @override
  String get stOfflineBody =>
      'Akun dan langganan butuh koneksi. Konversi tetap berjalan offline.';

  @override
  String get stRetry => 'Coba lagi';

  @override
  String get errAccCredentials => 'Email atau kata sandi salah.';

  @override
  String get errAccCode => 'Kode salah atau sudah kedaluwarsa.';

  @override
  String get errAccTooMany =>
      'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';

  @override
  String get errAccEmail => 'Masukkan alamat email yang benar.';

  @override
  String get errAccPassword => 'Kata sandi minimal 8 karakter.';

  @override
  String get errAccConsent =>
      'Setujui Ketentuan dan Kebijakan Privasi untuk melanjutkan.';

  @override
  String get errAccRequired => 'Isi semua kolom.';

  @override
  String get errAccGeneric => 'Terjadi kesalahan. Coba lagi.';

  @override
  String get quotaMsgLogin =>
      'Konversi percobaan sudah terpakai. Masuk untuk melanjutkan.';

  @override
  String get homeQuotaUnlimited => 'file tanpa batas';

  @override
  String get loadingLabel => 'Memuat';

  @override
  String get accGoogle => 'Lanjutkan dengan Google';

  @override
  String get accOr => 'atau';

  @override
  String get accGoogleConsent =>
      'Dengan melanjutkan lewat Google, Anda menyetujui Ketentuan Layanan dan Kebijakan Privasi.';

  @override
  String get accDeleteGoogle => 'Konfirmasi dengan Google dan hapus';

  @override
  String get errAccGoogle => 'Tidak bisa masuk lewat Google. Coba lagi.';

  @override
  String get errAccGoogleLink =>
      'Email ini sudah punya akun yang belum diverifikasi. Masuk dengan kata sandi, atau atur ulang kata sandi.';

  @override
  String get errAccGoogleOther =>
      'Pilih akun Google dengan email yang sama dengan akun ini.';

  @override
  String get offerTitle => 'Butuh lebih banyak?';

  @override
  String get offerBody =>
      'Akun gratis Anda sudah siap. Paket berbayar menaikkan batas harian dan ukuran file.';

  @override
  String get offerSee => 'Lihat paket';

  @override
  String get offerLater => 'Nanti saja';

  @override
  String get photoChange => 'Ganti foto';

  @override
  String get photoRemove => 'Hapus foto';

  @override
  String get photoNote => 'Foto hanya disimpan di ponsel ini.';

  @override
  String get photoFailed => 'Foto tidak bisa disimpan. Coba foto lain.';

  @override
  String get showPassword => 'Tampilkan kata sandi';

  @override
  String get hidePassword => 'Sembunyikan kata sandi';

  @override
  String get authWelcome => 'Selamat datang kembali';

  @override
  String get authWelcomeBody =>
      'Masuk agar kuota harian dan paket Anda ikut di ponsel mana pun.';

  @override
  String get authCreate => 'Buat akun Anda';

  @override
  String get authCreateBody =>
      'Gratis: 5 file per hari. Dokumen Anda tetap di ponsel.';

  @override
  String get updateTitle => 'Pembaruan aplikasi';

  @override
  String get updateOpen => 'Perbarui';

  @override
  String get updateCheck => 'Periksa lagi';

  @override
  String get updateNone =>
      'Tidak ada versi yang lebih baru. Kalau sedang offline, periksa lagi nanti.';

  @override
  String get updateDownload => 'Unduh dan pasang';

  @override
  String get updateInstall => 'Pasang';

  @override
  String get updateDownloading => 'Mengunduh';

  @override
  String get updateNote =>
      'Berkas diperiksa terhadap SHA-256 yang dipublikasikan dan sertifikat aplikasi sebelum dipasang Android. Riwayat Anda tetap ada.';

  @override
  String get updatePermission =>
      'Android perlu izin Anda agar DoMark boleh memasang pembaruan.';

  @override
  String get updateOpenSettings => 'Buka setelan';

  @override
  String get updateErrDownload =>
      'Unduhan gagal. Periksa koneksi lalu coba lagi.';

  @override
  String get updateErrChecksum =>
      'Berkas tidak cocok dengan rilis yang dipublikasikan dan sudah dihapus.';

  @override
  String get updateErrSignature =>
      'Berkas tidak ditandatangani DoMark dan sudah dihapus.';

  @override
  String updateAvailable(String version) {
    return 'DoMark $version tersedia';
  }

  @override
  String updateSize(String mb) {
    return 'Ukuran unduhan: sekitar $mb MB';
  }

  @override
  String get subRefundedRow => 'Dikembalikan';
}
