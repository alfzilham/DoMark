// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get navHome => 'Home';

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
  String get actionStartConversion => 'Mulai konversi';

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
      'Workbook ini berisi sheet tersembunyi. Mengekspornya dapat menampilkan data yang tidak terlihat di spreadsheet.';

  @override
  String get xlsxHiddenSheetListTitle => 'Sheet tersembunyi yang ditemukan:';

  @override
  String xlsxHiddenSheetFile(String fileName, String sheetNames) {
    return '$fileName: $sheetNames';
  }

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
  String get quotaPremiumUnlimited =>
      'Kuota harian tidak dibatasi untuk Premium';

  @override
  String quotaRemaining(int remaining, int limit) {
    return '$remaining dari $limit kuota tersisa';
  }

  @override
  String get quotaUnavailable => 'Tidak bisa dikonversi';

  @override
  String get quotaViewPremium => 'Lihat paket Premium';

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
  String get settingsLanguageSystem => 'Ikuti bahasa perangkat';

  @override
  String get settingsLanguageIndonesian => 'Bahasa Indonesia';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsOnboarding => 'Onboarding';

  @override
  String get settingsRepeatOnboarding => 'Ulangi onboarding';

  @override
  String get settingsNotifications => 'Notifikasi';

  @override
  String get settingsNotificationTitle => 'Notifikasi konversi selesai';

  @override
  String get settingsNotificationLoading => 'Memuat status...';

  @override
  String get settingsNotificationEnabled =>
      'Aktif. Anda akan diberi tahu saat dokumen selesai.';

  @override
  String get settingsNotificationDisabled =>
      'Belum diizinkan. Tekan untuk mengaktifkan.';

  @override
  String get settingsNotificationHelp =>
      'Buka setelan sistem > Notifikasi > DoMark untuk mengaktifkan.';

  @override
  String get settingsComingSoon => 'Segera';

  @override
  String get settingsBillingPending =>
      'Kuota harian dan reset data menunggu integrasi Google Play Billing.';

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
      'Pilih format .docx, .pptx, .xlsx, atau .pdf. Semua diproses di perangkat ini.';

  @override
  String get homeSupportedFormatsHeading => 'Format yang didukung';

  @override
  String get homePrivacy =>
      'Dokumen Anda tidak pernah meninggalkan perangkat ini.';

  @override
  String get homeGreeting => 'Halo!';

  @override
  String homeGreetingNamed(String name) {
    return 'Halo, $name!';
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
  String resumeJobSummary(String fileName, String summary, int percent) {
    return '$fileName - $summary, $percent% selesai';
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
  String get historyPeriodAll => 'Semua waktu';

  @override
  String get historyPeriodToday => 'Hari ini';

  @override
  String get historyPeriodWeek => '7 hari terakhir';

  @override
  String get historyPeriodMonth => '30 hari terakhir';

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
  String get historyChooseFiles => 'Pilih file';

  @override
  String get tourTitle => 'Tur aplikasi';

  @override
  String get tourConvertTitle => 'Mulai dari tombol Convert';

  @override
  String get tourConvertBody =>
      'Pilih file DOCX, PPTX, XLSX, atau PDF. Semua diproses di perangkat ini tanpa server.';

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
  String get mergeTocDescription => 'Daftar isi akan ditambahkan di awal.';

  @override
  String get mergeAction => 'Gabungkan';

  @override
  String get drawerUser => 'Pengguna';

  @override
  String get drawerUnconfigured => 'Belum diatur';

  @override
  String get drawerSubscriptionDetail => 'Detail langganan';

  @override
  String get drawerNotSubscribed => 'Belum berlangganan';

  @override
  String get drawerCheckSubscription => 'Cek paket dan status langganan';

  @override
  String get drawerAbout => 'Tentang Aplikasi';

  @override
  String get drawerHelp => 'Bantuan / FAQ';

  @override
  String get drawerPrivacy => 'Kebijakan Privasi';

  @override
  String get drawerComingSoon => 'Segera hadir';

  @override
  String get drawerOfflineNote =>
      'Semua konversi berjalan di perangkat ini. Dokumen Anda tidak pernah diunggah ke server.';

  @override
  String get drawerFreePlan =>
      'Paket gratis: 2 file per hari, maksimal 10 MB per file.';

  @override
  String get drawerBillingPending =>
      'Integrasi Google Play Billing belum tersedia.';

  @override
  String get close => 'Tutup';

  @override
  String get premiumTitle => 'DoMark Premium';

  @override
  String get premiumSummary => 'Hemat token AI dan konversi tanpa batas.';

  @override
  String get premiumFeatureUnlimited =>
      'Konversi tanpa batas, tanpa batas 2 file per hari';

  @override
  String get premiumFeatureLargeFiles => 'File hingga 50 MB dan konversi batch';

  @override
  String get premiumFeaturePreview => 'Preview hasil sebelum disimpan';

  @override
  String get premiumFeatureMerge =>
      'Gabungkan beberapa file menjadi satu Markdown';

  @override
  String get perMonth => '/bulan';

  @override
  String discountPriceNote(String discounted, String original) {
    return 'Harga diskon $discounted/bulan dari harga normal $original.';
  }

  @override
  String get emptyEditorTitle => 'Editor Markdown';

  @override
  String get emptyEditorTip =>
      'Buka hasil dari Riwayat, lalu pilih Edit Markdown.';

  @override
  String get emptyEditorTipPremium =>
      'Edit hasil konversi dengan akses Premium.';

  @override
  String get emptyHistoryTitle => 'Belum ada riwayat konversi';

  @override
  String get emptyHistoryTip => 'Konversi dokumen dan hemat token AI Anda.';

  @override
  String get openHistory => 'Buka Riwayat';

  @override
  String get viewPremium => 'Lihat paket Premium';

  @override
  String get premiumEditorNotice =>
      'Gunakan Edit Markdown dari Preview atau Riwayat.';

  @override
  String get premiumBillingNotice =>
      'Akses Editor Premium menunggu integrasi Billing.';

  @override
  String get conversionComplete => 'Konversi selesai';

  @override
  String get conversionFailed => 'Konversi gagal';

  @override
  String get conversionFinished => 'Selesai';

  @override
  String get conversionSuccess => 'Dokumen berhasil dikonversi';

  @override
  String get conversionBatchResults => 'Hasil konversi batch';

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
  String get freeTierPreviewNote =>
      'Preview tersedia di paket Premium. Akses gratis tetap bisa menyalin, membagikan, dan menyimpan hasil.';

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
  String get previewPremium => 'Buka Preview Premium';

  @override
  String get previewTitle => 'Preview';

  @override
  String get previewLoading => 'Memuat Preview';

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
  String get previewLocked => 'Preview tersedia di paket Premium.';

  @override
  String get previewBillingPending =>
      'Akses Premium tersedia setelah integrasi pembayaran aktif.';

  @override
  String get previewUnavailable =>
      'Hasil belum bisa dimuat. Silakan coba lagi.';

  @override
  String get previewEmpty =>
      'File hasil terbaca, tetapi tidak berisi teks Markdown.';

  @override
  String get retryLoad => 'Coba muat ulang';

  @override
  String get detailTitle => 'Detail hasil';

  @override
  String get detailCopied => 'Markdown disalin ke clipboard.';

  @override
  String get detailCopiedLabel => 'Tersalin';

  @override
  String get editMarkdownPremium => 'Edit Markdown Premium';

  @override
  String get imageUnavailable => 'Gambar tidak tersedia';

  @override
  String get editorWriteMarkdown => 'Tulis Markdown di sini';

  @override
  String get editorPremiumLocked =>
      'Editor Markdown tersedia di paket Premium.';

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
  String get subscriptionComparison => 'Perbandingan fitur';

  @override
  String get subscriptionPrice => 'Harga';

  @override
  String get subscriptionFeature => 'Fitur';

  @override
  String get subscriptionFree => 'Gratis';

  @override
  String get subscriptionPremium => 'Premium';

  @override
  String get subscriptionFeatureConversion =>
      'Konversi DOCX, PPTX, XLSX, dan PDF';

  @override
  String get subscriptionFeatureDailyCount => 'Jumlah file per hari';

  @override
  String get subscriptionFeatureMaxSize => 'Ukuran maksimum file';

  @override
  String get subscriptionFeatureMerge => 'Gabung beberapa file jadi satu';

  @override
  String get subscriptionFeaturePreview => 'Preview sebelum disimpan';

  @override
  String get subscriptionFeatureEditor => 'Editor hasil Markdown';

  @override
  String get subscriptionFeatureNotifications =>
      'Notifikasi saat konversi selesai';

  @override
  String get subscriptionFeatureResume => 'Resume proses gagal di tengah jalan';

  @override
  String get subscriptionDailyLimit => '2 file per hari';

  @override
  String get subscriptionFileLimit => '10 MB per file';

  @override
  String get subscriptionFreeLimitNote =>
      'Paket gratis: 2 file per hari, maksimal 10 MB per file, 1 file per proses.';

  @override
  String get subscriptionBillingNotice =>
      'Pembayaran Google Play belum tersedia di versi ini. Tombol Berlangganan aktif setelah integrasi Billing.';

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
      'Dipakai untuk personalisasi sapaan di dalam DoMark.';

  @override
  String get onboardingRoleTitle => 'Anda siapa?';

  @override
  String get onboardingRoleSubtitle =>
      'Agar DoMark bisa memberikan contoh yang relevan.';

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
  String get roleTeacher => 'Dosen/Pengajar';

  @override
  String get roleTeacherHint => 'materi, soal, riset';

  @override
  String get roleProfessional => 'Profesional/Pekerja';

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
  String get premiumSubscribe => 'Berlangganan';

  @override
  String get premiumLater => 'Nanti saja';

  @override
  String get menu => 'Menu';

  @override
  String get back => 'Kembali';

  @override
  String get unknownValue => '-';
}
