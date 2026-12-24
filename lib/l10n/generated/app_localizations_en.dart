// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navHistory => 'History';

  @override
  String get navEditor => 'Editor';

  @override
  String get navSettings => 'Settings';

  @override
  String get actionConvertFile => 'Convert File';

  @override
  String get actionConvertFileNow => 'Convert File Now';

  @override
  String get actionConvertAgain => 'Convert Again';

  @override
  String get actionStartConversion => 'Convert a file';

  @override
  String get actionMergeFiles => 'Merge files';

  @override
  String get actionContinue => 'Continue';

  @override
  String get actionBack => 'Back';

  @override
  String get confirmNoFile => 'No file selected.';

  @override
  String get confirmTitle => 'Confirm';

  @override
  String get xlsxHiddenSheetTitle => 'Hidden sheets detected';

  @override
  String get xlsxHiddenSheetMessage =>
      'Exporting them can reveal data that is not visible in the spreadsheet.';

  @override
  String get xlsxHiddenSheetExportAll => 'Export hidden sheets';

  @override
  String get xlsxHiddenSheetVisibleOnly => 'Visible sheets only';

  @override
  String get xlsxInspectionFailed =>
      'Sheet visibility could not be checked. Conversion is blocked to prevent exporting hidden data without confirmation.';

  @override
  String get quotaChecking => 'Checking quota...';

  @override
  String quotaRemaining(int remaining, int limit) {
    return '$remaining of $limit quota remaining';
  }

  @override
  String get quotaUnavailable => 'Conversion unavailable';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionLater => 'Not now';

  @override
  String get actionStart => 'Start';

  @override
  String get settingsProfile => 'Profile';

  @override
  String get settingsName => 'Name';

  @override
  String get settingsRole => 'Role';

  @override
  String get settingsMajor => 'Field / major';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'Follow device';

  @override
  String get settingsLanguageIndonesian => 'Indonesia';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsOnboarding => 'Onboarding';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsNotificationTitle => 'Conversion notifications';

  @override
  String get settingsNotificationLoading => 'Loading status...';

  @override
  String get settingsNotificationDisabled => 'Not allowed yet. Tap to enable.';

  @override
  String get settingsNotificationHelp =>
      'Open system settings > Notifications > DoMark to enable.';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get homeBatchConvert => 'Convert multiple files';

  @override
  String get homeSupportedFormats =>
      'Choose .docx, .pptx, .xlsx, .csv, or .pdf. Everything is processed on this device.';

  @override
  String get homeSupportedFormatsHeading => 'Supported formats';

  @override
  String get homePrivacy => 'Your documents never leave this device.';

  @override
  String get homeGreeting => 'Hello!';

  @override
  String homeGreetingNamed(String name) {
    return 'Hello, $name';
  }

  @override
  String get formatDocx => 'Word document';

  @override
  String get formatDocxDetails => 'Headings, bold, tables, images';

  @override
  String get formatPptx => 'Presentation';

  @override
  String get formatPptxDetails => 'Per slide, including images';

  @override
  String get formatXlsx => 'Spreadsheet';

  @override
  String get formatXlsxDetails => 'Table per sheet';

  @override
  String get formatPdf => 'PDF document';

  @override
  String get formatPdfDetails => 'Outline or font heuristics';

  @override
  String get homeRecentConversions => 'Recent conversions';

  @override
  String get homeLastConverted => 'Last converted';

  @override
  String get resumeTitle => 'Conversion in progress';

  @override
  String resumeJobSummary(String fileName, String summary) {
    return '$fileName, $summary';
  }

  @override
  String get resumeAbandon => 'Discard';

  @override
  String resumeFailed(String error) {
    return 'Could not resume: $error';
  }

  @override
  String resumeAbandonFailed(String error) {
    return 'Could not discard the job: $error';
  }

  @override
  String get historyNoFilterMatch => 'No matches';

  @override
  String get historyNoFilterMatchSingular =>
      'Your history has items, but none match this filter.';

  @override
  String get historyNoFilterMatchPlural =>
      'Your history has items, but none match the active filters.';

  @override
  String get historySearchHint => 'Search file names';

  @override
  String get historyFormatCombined => 'Merged';

  @override
  String get historyPeriodAll => 'All';

  @override
  String get historyPeriodToday => 'Today';

  @override
  String get historyPeriodWeek => '7 days';

  @override
  String get historyPeriodMonth => '30 days';

  @override
  String get historyMergeChoose => 'Choose files to merge';

  @override
  String get historyMergeTitle => 'Merge files';

  @override
  String historyMergeSelected(int count) {
    return '$count selected. Choose at least 2 results.';
  }

  @override
  String get historyMergeDescription =>
      'Combine several Markdown results into one.';

  @override
  String get historyChooseCancel => 'Cancel selection';

  @override
  String get historyChooseContinue => 'Continue';

  @override
  String get historyChooseFiles => 'Select to merge';

  @override
  String get tourTitle => 'App tour';

  @override
  String get tourConvertTitle => 'Start with the plus button';

  @override
  String get tourConvertBody =>
      'Choose a DOCX, PPTX, XLSX, CSV, or PDF file. Everything is processed on this device, without a server.';

  @override
  String get tourHistoryTitle => 'Your results are saved in History';

  @override
  String get tourHistoryBody =>
      'Every conversion is saved in the History tab, including extracted images.';

  @override
  String get tourEditorTitle => 'Open the Editor anytime';

  @override
  String get tourEditorBody =>
      'Edit Markdown results in the app, then copy or share them.';

  @override
  String get tourSettingsTitle => 'Manage your settings';

  @override
  String get tourSettingsBody =>
      'Change the theme or language and manage other preferences here.';

  @override
  String get tourSkip => 'Skip';

  @override
  String get tourFinished => 'Finish';

  @override
  String get mergePageTitle => 'Merge files';

  @override
  String get mergeOrderTitle => 'Document order';

  @override
  String get mergeReorderHint =>
      'Press and hold the handle to change the order.';

  @override
  String get mergeOutputTitle => 'Output title';

  @override
  String get mergeTitleHint => 'e.g. Class notes';

  @override
  String get mergeIncludeToc => 'Include an automatic table of contents';

  @override
  String get mergeTocDescription => 'Added at the start of the document';

  @override
  String get mergeAction => 'Merge';

  @override
  String get drawerUser => 'User';

  @override
  String get drawerUnconfigured => 'Not set up';

  @override
  String get drawerAbout => 'About the app';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutVersionLabel => 'Version';

  @override
  String get aboutGithubLabel => 'Source code';

  @override
  String get aboutLicenseLabel => 'License';

  @override
  String get aboutLicenseBody =>
      'Apache-2.0. The DoMark name and logo are not covered by the license (see NOTICE).';

  @override
  String get aboutUpdateTitle => 'Updating the app';

  @override
  String get aboutUpdateBody =>
      'Download the latest APK from GitHub Releases, open it, allow installs from this source, then install it over the old version without uninstalling. History stays on this device and is not part of the Android backup.';

  @override
  String get drawerHelp => 'Help and FAQ';

  @override
  String get drawerPrivacy => 'Privacy policy';

  @override
  String get drawerComingSoon => 'Coming soon';

  @override
  String get drawerOfflineNote =>
      'All conversion runs on this device. Documents are not uploaded to a conversion server.';

  @override
  String get close => 'Close';

  @override
  String get emptyEditorTitle => 'Markdown Editor';

  @override
  String get emptyEditorTip =>
      'Open a result from History, then choose Edit Markdown.';

  @override
  String get emptyHistoryTitle => 'No conversion history yet';

  @override
  String get emptyHistoryTip =>
      'Convert your first document and save AI tokens.';

  @override
  String get openHistory => 'Open History';

  @override
  String get conversionComplete => 'Conversion complete';

  @override
  String get conversionFailed => 'Conversion failed';

  @override
  String get conversionFinished => 'Done';

  @override
  String get conversionSuccess => 'Document converted successfully';

  @override
  String get conversionBatchResults => 'Batch results';

  @override
  String get noConversionResult => 'No conversion result yet.';

  @override
  String batchSummary(int succeeded, int total) {
    return '$succeeded of $total files converted successfully.';
  }

  @override
  String get batchConversionSuccess => 'Conversion successful';

  @override
  String conversionDuration(String duration) {
    return 'Finished in $duration';
  }

  @override
  String get resultActionsHeading => 'Save or share the result';

  @override
  String get markdownWithAssets => 'Markdown + assets';

  @override
  String get markdownOnly => 'Markdown';

  @override
  String get copyMarkdown => 'Copy Markdown text';

  @override
  String get markdownCopied => 'Markdown copied to clipboard.';

  @override
  String get shareFile => 'Share file';

  @override
  String get previewResult => 'Preview result';

  @override
  String get previewTitle => 'Preview';

  @override
  String get previewLoading => 'Loading preview';

  @override
  String get previewCopyTooltip => 'Copy Markdown';

  @override
  String get previewShareTooltip => 'Share or download file';

  @override
  String get previewEditTooltip => 'Edit Markdown';

  @override
  String get previewRenderedMode => 'Preview';

  @override
  String get previewRawMode => 'Markdown';

  @override
  String get previewUnavailable =>
      'The result could not be loaded. Please try again.';

  @override
  String get previewEmpty =>
      'The result file is readable but contains no Markdown text.';

  @override
  String get retryLoad => 'Try again';

  @override
  String get detailTitle => 'History detail';

  @override
  String get detailCopied => 'Markdown copied to clipboard.';

  @override
  String get detailCopiedLabel => 'Copied';

  @override
  String get editMarkdown => 'Edit Markdown';

  @override
  String get imageUnavailable => 'Image unavailable';

  @override
  String get editorWriteMarkdown => 'Write Markdown here';

  @override
  String get editorSaving => 'Saving';

  @override
  String get editorSaved => 'Saved';

  @override
  String get editorUnsaved => 'Unsaved changes';

  @override
  String get editorBold => 'Bold';

  @override
  String get editorItalic => 'Italic';

  @override
  String get editorBoldPlaceholder => 'bold text';

  @override
  String get editorItalicPlaceholder => 'italic text';

  @override
  String get editorHeading => 'Heading';

  @override
  String get editorTable => 'Table';

  @override
  String get characters => 'Characters';

  @override
  String get images => 'Images';

  @override
  String get type => 'Type';

  @override
  String get historyDeleteTitle => 'Remove from history?';

  @override
  String historyDeleteMessage(String fileName) {
    return '$fileName and its converted output will be deleted. This cannot be undone.';
  }

  @override
  String get onboardingNameTitle => 'What is your name?';

  @override
  String get onboardingNameSubtitle =>
      'Used to greet you in DoMark. Stored on this device.';

  @override
  String get onboardingRoleTitle => 'What describes you?';

  @override
  String get onboardingRoleSubtitle => 'So the examples in DoMark fit you.';

  @override
  String get onboardingNameHint => 'e.g. Alex';

  @override
  String get onboardingMajorHint => 'e.g. Computer Science';

  @override
  String get onboardingOptional => 'optional';

  @override
  String get onboardingRole => 'Role';

  @override
  String get onboardingMajor => 'Field / major';

  @override
  String get onboardingBegin => 'Get started';

  @override
  String onboardingStepLabel(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get roleStudent => 'Student';

  @override
  String get roleStudentHint => 'classes, assignments, papers';

  @override
  String get roleTeacher => 'Lecturer or teacher';

  @override
  String get roleTeacherHint => 'materials, exams, research';

  @override
  String get roleProfessional => 'Professional';

  @override
  String get roleProfessionalHint => 'work documents, reports';

  @override
  String get roleOther => 'Other';

  @override
  String get roleOtherHint => 'enter your own role';

  @override
  String get onboardingOtherRole => 'Other role';

  @override
  String get onboardingOtherRoleHint => 'e.g. Freelancer';

  @override
  String get editorMarkdown => 'Markdown Editor';

  @override
  String get editorSaveNow => 'Save now';

  @override
  String get editorLink => 'Link';

  @override
  String get historyClearSearch => 'Clear search';

  @override
  String get historyClearFilter => 'Clear filters';

  @override
  String get historySelectFile => 'Select file';

  @override
  String get historyCancelSelection => 'Cancel selection';

  @override
  String get historyDelete => 'Delete';

  @override
  String get menu => 'Menu';

  @override
  String get back => 'Back';

  @override
  String get unknownValue => '-';

  @override
  String get actionPickFile => 'Choose file';

  @override
  String get actionPickOther => 'Choose another file';

  @override
  String get actionConvert => 'Convert';

  @override
  String actionConvertCount(int count) {
    return 'Convert $count files';
  }

  @override
  String get actionNext => 'Next';

  @override
  String get actionViewPreview => 'View preview';

  @override
  String get actionOpenPreview => 'Open preview';

  @override
  String get actionCopy => 'Copy';

  @override
  String get actionShare => 'Share';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionRetry => 'Try again';

  @override
  String get homeQuotaToday => 'Left today';

  @override
  String homeQuotaOf(int limit) {
    return 'of $limit files';
  }

  @override
  String get homeOnDevice => 'On device';

  @override
  String homeResetNote(String time) {
    return 'Resets at $time. Max 15 MB per file.';
  }

  @override
  String get homeSeeAll => 'See all';

  @override
  String get homeTipTitle => 'Save AI tokens';

  @override
  String get homeTipBody =>
      'Markdown is compact and easy to paste into an AI assistant.';

  @override
  String get confirmReady => 'Ready';

  @override
  String get confirmTooLarge => 'Too large';

  @override
  String get confirmRejected => 'Rejected';

  @override
  String get confirmTooLargeNote =>
      'This file is larger than 15 MB. Choose a smaller file. Your quota is unchanged.';

  @override
  String confirmQuotaNote(int remaining, int limit) {
    return 'Left today: $remaining of $limit.';
  }

  @override
  String batchSelected(int count) {
    return '$count files selected';
  }

  @override
  String get batchSequential => 'Processed one by one on this device.';

  @override
  String batchUsesQuota(int count, int remaining) {
    return 'Uses $count of $remaining left today.';
  }

  @override
  String get progressTitle => 'Converting';

  @override
  String get progressPreparing => 'Preparing...';

  @override
  String get progressNotify =>
      'A \"Conversion finished\" notification appears if notifications are allowed.';

  @override
  String progressBatch(int index, int total) {
    return 'File $index of $total';
  }

  @override
  String get resultTitle => 'Conversion result';

  @override
  String get resultDone => 'Done';

  @override
  String resultZip(String name) {
    return '$name, Markdown and assets';
  }

  @override
  String resultMd(String name) {
    return '$name, Markdown';
  }

  @override
  String get statDuration => 'Duration';

  @override
  String get statSize => 'Size';

  @override
  String durationSeconds(String value) {
    return '$value s';
  }

  @override
  String batchSummaryShort(int succeeded, int failed) {
    return '$succeeded done, $failed failed';
  }

  @override
  String get batchFailNote => 'A failed file does not stop the others.';

  @override
  String get statusOk => 'Done';

  @override
  String get statusFail => 'Failed';

  @override
  String get errScreenTitle => 'Conversion';

  @override
  String get errFailedBody =>
      'DoMark could not finish this file. Try again, or save the document again from the app that made it.';

  @override
  String get errQuotaTitle => 'No quota left today';

  @override
  String errQuotaBody(int limit, String time) {
    return 'You have converted $limit files. Quota resets at $time. History and the editor still work.';
  }

  @override
  String get errLockedTitle => 'Password-protected file';

  @override
  String get errLockedBody =>
      'Unlock the document in the app that made it, save it again, then choose it again.';

  @override
  String get errCorruptTitle => 'The file cannot be read';

  @override
  String get errCorruptBody =>
      'The document may be damaged. Save it again from the app that made it, then retry.';

  @override
  String get errScanTitle => 'This PDF has no text';

  @override
  String get errScanBody =>
      'Scanned PDFs are not supported. Use a PDF whose text can be selected.';

  @override
  String get errXlsTitle => '.xls is not supported';

  @override
  String get errXlsBody =>
      'Save it as .xlsx in a spreadsheet app, then choose it again.';

  @override
  String quotaMsgDaily(int used, int limit, String time) {
    return 'No quota left today. You used $used of $limit files. Resets at $time.';
  }

  @override
  String quotaMsgTooLarge(int mb) {
    return 'File too large. The maximum size of one file is $mb MB.';
  }

  @override
  String get quotaMsgFormat =>
      'This file format is not supported. Supported: .docx, .pptx, .xlsx, .csv, and .pdf.';

  @override
  String quotaMsgClock(String time) {
    return 'The device clock appears to have been set back, so quota was not reset. Resets at $time.';
  }

  @override
  String get quotaMsgDenied => 'Conversion is not allowed.';

  @override
  String get previewUnavailableTitle => 'The result cannot be loaded yet';

  @override
  String get previewMode => 'View mode';

  @override
  String get historyFormatAll => 'All';

  @override
  String historySelectedCount(int count) {
    return '$count selected';
  }

  @override
  String historyMergeCount(int count) {
    return 'Merge $count files';
  }

  @override
  String historyDeleteOne(String name) {
    return 'Delete $name';
  }

  @override
  String historySelectOne(String name) {
    return 'Select $name';
  }

  @override
  String get detailSelectHint => 'Select a result in the list to preview it.';

  @override
  String get detailFileMissing =>
      'The result file is no longer on this device.';

  @override
  String mergeOrderNumber(int number) {
    return 'Position $number';
  }

  @override
  String mergeDragTooltip(String name) {
    return 'Drag to reorder $name';
  }

  @override
  String get settingsConversion => 'Conversion';

  @override
  String get drawerProfile => 'Profile';

  @override
  String get drawerTerms => 'Terms of Service';

  @override
  String get drawerClose => 'Close menu';

  @override
  String aboutVersionPill(String version) {
    return 'Version $version';
  }

  @override
  String get aboutLicenseTitle => 'Apache-2.0 license';

  @override
  String get aboutLicenseSub => 'Open source; name and logo excluded';

  @override
  String get aboutContact => 'Contact us';

  @override
  String copiedValue(String value) {
    return '$value copied.';
  }

  @override
  String get faqAiQ => 'Does DoMark use AI?';

  @override
  String get faqAiA =>
      'No. Document reader libraries on your device do the conversion.';

  @override
  String get faqFormatsQ => 'Which formats are supported?';

  @override
  String get faqFormatsA =>
      'DOCX, PPTX, XLSX, CSV, and PDFs with selectable text. The old .xls format is not supported.';

  @override
  String get faqPdfQ => 'Why was my PDF rejected?';

  @override
  String get faqPdfA =>
      'A scanned PDF has no text, and a locked PDF must be unlocked first in the app that made it. The size limit is 15 MB.';

  @override
  String get faqQuotaQ => 'When does the quota reset?';

  @override
  String faqQuotaA(String time) {
    return 'Every day at $time. The limit is 5 files per day.';
  }

  @override
  String get faqMergeQ => 'How do I merge files?';

  @override
  String get faqMergeA =>
      'Open History, press the merge button at the top right, select at least two results, then continue.';

  @override
  String get helpMore => 'Still need help?';

  @override
  String get helpMoreBody =>
      'WhatsApp is for general questions. Send security reports by email.';

  @override
  String get helpEmail => 'Email';

  @override
  String get helpWhatsapp => 'WhatsApp';

  @override
  String get legalDraft => 'Draft, not yet in effect.';

  @override
  String get privacyDocsTitle => 'Documents and conversion';

  @override
  String get privacyDocsBody =>
      'The document you choose is copied into app storage and converted on the device. It is not sent to a conversion service or processed by AI.';

  @override
  String get privacyBackupTitle => 'Android backup';

  @override
  String get privacyBackupBody =>
      'Documents, results, and the history database are left out of Android backup, so they do not move to a new phone. Keep your own copy of results you want.';

  @override
  String get privacyDataTitle => 'Data on the device';

  @override
  String get privacyDataBody =>
      'History, daily quota, profile, and conversion checkpoints. The database uses SQLCipher.';

  @override
  String get privacyDeleteTitle => 'Storage and deletion';

  @override
  String get privacyDeleteBody =>
      'Deleting a History entry removes the record and its result file. Uninstalling removes app data.';

  @override
  String get privacyAccountTitle => 'Accounts and permissions';

  @override
  String get privacyAccountBody =>
      'There is no account. The app asks for notification permission.';

  @override
  String get privacyContactTitle => 'Contact';

  @override
  String get termsServiceTitle => 'Service';

  @override
  String get termsServiceBody =>
      'DoMark converts DOCX, PPTX, XLSX, CSV, and text-based PDF to Markdown.';

  @override
  String get termsResultTitle => 'Results';

  @override
  String get termsResultBody =>
      'Check results before using or sharing them. Damaged, locked, or unsupported files may fail.';

  @override
  String get termsDocsTitle => 'Your documents';

  @override
  String get termsDocsBody =>
      'You are responsible for having the right to process and share the document.';

  @override
  String get termsLimitTitle => 'Usage limits';

  @override
  String get termsLimitBody =>
      '5 files per day, 15 MB per file, the same for everyone.';

  @override
  String get termsLawTitle => 'Liability and law';

  @override
  String get termsLawBody =>
      'Warranties, liability limits, and governing law have not been decided.';

  @override
  String get splashOnDevice => 'Everything runs on your device';

  @override
  String get limitsTitle => 'Ready to go';

  @override
  String get limitsSubtitle => 'Everything runs on your phone, no account.';

  @override
  String get limitsFormats => 'Convert 5 formats';

  @override
  String get limitsFormatsSub => 'DOCX, PPTX, XLSX, CSV, text PDF';

  @override
  String get limitsPreview => 'Preview and editor';

  @override
  String get limitsPreviewSub => 'Read, copy, tidy up';

  @override
  String get limitsMerge => 'Merge results';

  @override
  String get limitsMergeSub => 'Combine several files';

  @override
  String get limitsPerDay => 'files per day, max 15 MB per file';

  @override
  String limitsReset(String time) {
    return 'Resets at $time.';
  }

  @override
  String get tourNext => 'Next';

  @override
  String get onboardingMajorField => 'Field or major';

  @override
  String get wikilinkTitle => 'Wikilinks for images';

  @override
  String get wikilinkSubtitle => 'Write images as ![[name]]';

  @override
  String get actionCancelConversion => 'Cancel conversion';

  @override
  String get cancellingConversion => 'Cancelling...';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String progressPages(String count) {
    return 'page $count';
  }

  @override
  String progressSlides(String count) {
    return 'slide $count';
  }

  @override
  String progressParagraphs(String count) {
    return 'paragraph $count';
  }

  @override
  String progressSheets(String count) {
    return 'sheet $count';
  }

  @override
  String get historyDeleteAll => 'Delete all history';

  @override
  String get historyDeleteAllTitle => 'Delete all history?';

  @override
  String get historyDeleteAllMessage =>
      'Every history entry and its converted file will be deleted. This cannot be undone.';

  @override
  String historyDeletedCount(int count) {
    return 'History entries deleted: $count';
  }

  @override
  String get settingsData => 'Data';

  @override
  String get settingsHelpAndData => 'Help and data';

  @override
  String get profileEdit => 'Edit profile';

  @override
  String get profileSaved => 'Profile saved.';

  @override
  String get profileSaveFailed => 'Could not save the profile.';

  @override
  String get actionSave => 'Save';
}
