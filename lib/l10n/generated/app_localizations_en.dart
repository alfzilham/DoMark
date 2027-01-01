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
  String get guestQuotaLabel => 'Without an account';

  @override
  String guestQuotaNote(int mb) {
    return 'Sign in for 5 files per day. Max $mb MB per file.';
  }

  @override
  String get stTrialTitle => 'Free trial used';

  @override
  String confirmGuestNote(int remaining, int limit) {
    return 'Without an account: $remaining of $limit conversion left.';
  }

  @override
  String get homeQuotaToday => 'Left today';

  @override
  String homeQuotaOf(int limit) {
    return 'of $limit files';
  }

  @override
  String get homeOnDevice => 'On device';

  @override
  String homeResetNote(String time, int mb) {
    return 'Resets at $time. Max $mb MB per file.';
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
  String confirmTooLargeNote(int mb) {
    return 'This file is larger than $mb MB. Choose a smaller file. Your quota is unchanged.';
  }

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
      'A scanned PDF has no text, and a locked PDF must be unlocked first in the app that made it. The size limit depends on your plan: 15 MB free, 25 MB Plus, 35 MB Pro.';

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
  String get splashOnDevice => 'Everything runs on your device';

  @override
  String get limitsTitle => 'Ready to go';

  @override
  String get limitsSubtitle => 'Conversion runs on your phone.';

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
  String get limitsPerDay =>
      'files per day with a free account, max 15 MB per file. Without an account: 1 conversion.';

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

  @override
  String legalEffective(String date) {
    return 'Effective from $date.';
  }

  @override
  String get legalEffectiveOnPublication =>
      'Effective from the date of publication.';

  @override
  String get bootErrorTitle => 'DoMark can\'t be opened';

  @override
  String bootErrorBody(Object error) {
    return 'Encrypted storage could not be opened.\n$error';
  }

  @override
  String get actionTryAgain => 'Try again';

  @override
  String get errEngineUnreachable => 'Can\'t reach the conversion engine.';

  @override
  String get errEngineNotReady => 'The conversion engine is not ready yet.';

  @override
  String get errResultUnreadable => 'The conversion result can\'t be read.';

  @override
  String get errConversionFailed => 'Conversion failed.';

  @override
  String get errResultEmpty => 'The conversion result is empty.';

  @override
  String get errResultNoText => 'The conversion result contains no text.';

  @override
  String get errResultInvalid =>
      'The resulting document is not valid, so the conversion was cancelled.';

  @override
  String get errFileNotFound => 'File not found.';

  @override
  String get errPermissionDenied =>
      'The file cannot be read (permission denied).';

  @override
  String get errCorruptDocument =>
      'The file cannot be read. It may be damaged or not a valid format.';

  @override
  String get errPasswordProtected => 'The file is locked with a password.';

  @override
  String get errEncryptedPdf => 'This PDF file is encrypted.';

  @override
  String get errUnsupportedFormat => 'This file format is not supported yet.';

  @override
  String get errLegacyXls =>
      'The .xls format (Excel 97-2003) is not supported yet. Save it as .xlsx and try again.';

  @override
  String get errEmptyDocument =>
      'This document is empty; there is nothing to convert.';

  @override
  String get errTooLarge => 'The file is too large to process.';

  @override
  String get errWriteFailed => 'The conversion result could not be saved.';

  @override
  String get errResumeRejected =>
      'The unfinished job does not match this document, so the conversion started over.';

  @override
  String get errCancelled => 'Conversion cancelled.';

  @override
  String get errInternal => 'Something went wrong inside the app.';

  @override
  String errPrepareFile(Object error) {
    return 'Can\'t prepare the file: $error';
  }

  @override
  String errCheckFile(Object error) {
    return 'Can\'t check the file: $error';
  }

  @override
  String errCheckQuota(Object error) {
    return 'Can\'t check the quota: $error';
  }

  @override
  String get errDoneButUnreadable =>
      'The conversion finished, but the result cannot be read.';

  @override
  String errQuotaRecordFailed(Object error) {
    return 'The document is ready, but recording the quota failed: $error';
  }

  @override
  String errCheckpointCleanupFailed(Object error) {
    return 'The document is ready, but cleaning up the checkpoint failed: $error';
  }

  @override
  String get errResultNotReadable => 'The conversion result could not be read.';

  @override
  String errReadyQuotaFailed(Object error) {
    return 'The result is ready, but recording the quota failed: $error';
  }

  @override
  String get errReadyHistoryFailed =>
      'The result is ready, but it was not added to History.';

  @override
  String batchDoneNotice(Object done, Object total) {
    return '$done of $total files converted.';
  }

  @override
  String get notifDoneTitle => 'Conversion finished';

  @override
  String notifDoneBody(Object name) {
    return '$name is now Markdown.';
  }

  @override
  String errHistorySaveFailed(Object error) {
    return 'The document is ready, but it could not be saved to History: $error';
  }

  @override
  String get mergeErrSelectTwo =>
      'Select at least two results that are still available.';

  @override
  String get mergeErrSourceCount =>
      'The number of sources in the merged result does not match your selection.';

  @override
  String get mergeErrUnreadable =>
      'The merged result cannot be read for validation yet.';

  @override
  String get mergeErrAssets =>
      'The asset list of the merged result is inconsistent.';

  @override
  String get keyErrResponse => 'The Android Keystore response is not valid.';

  @override
  String get keyErrEmpty => 'The key is empty.';

  @override
  String keyErrOpen(Object code) {
    return 'The database key could not be opened from Android Keystore: $code';
  }

  @override
  String get keyErrEnvelope => 'The database key envelope is damaged.';

  @override
  String get keyErrFormat => 'The database key has an invalid format.';

  @override
  String get keyErrMissing =>
      'An encrypted database was found, but its recovery key is missing. The database was not changed.';

  @override
  String get keyErrLegacy =>
      'The old database key is damaged; your data was not changed.';

  @override
  String get keyErrVersion => 'This envelope version is not supported.';

  @override
  String get keyErrEnvelopeUnsupported =>
      'The database key envelope is damaged or not supported.';

  @override
  String get nameErrorEmpty => 'Name cannot be empty.';

  @override
  String get nameErrorShort => 'Name must be at least 2 characters.';

  @override
  String get nameErrorLong => 'Name can be at most 60 characters.';

  @override
  String get roleErrorMissing => 'Choose a role first.';

  @override
  String warnImagesMissing(Object detected, Object extracted, Object missing) {
    return '$detected images detected, only $extracted extracted. $missing images were not saved.';
  }

  @override
  String warnImageReference(Object name) {
    return 'Image \"$name\" is referenced in the Markdown but is not among the extracted images.';
  }

  @override
  String warnTableColumns(Object line, Object bad, Object expected) {
    return 'The table starting at line $line has $bad rows with the wrong number of columns ($expected columns).';
  }

  @override
  String get warnBoldMarkers =>
      'Odd number of bold markers (**): one is not closed.';

  @override
  String get warnItalicMarkers =>
      'Odd number of italic markers (*): one is not closed.';

  @override
  String get warnCodeBlock => 'A code block (```) is not closed.';

  @override
  String get warnImagePlaceholder =>
      'An internal image placeholder was not replaced in the output.';

  @override
  String get stageOpening => 'Opening document';

  @override
  String get stageReading => 'Reading content';

  @override
  String get stageImages => 'Extracting images';

  @override
  String get stageWriting => 'Building Markdown';

  @override
  String get stageSaving => 'Saving result';

  @override
  String get stageDone => 'Done';

  @override
  String get stageWorking => 'Processing';

  @override
  String progressPercent(Object percent, Object stage) {
    return '$percent% done - $stage';
  }

  @override
  String get errSheetReplyEmpty => 'The sheet check returned nothing.';

  @override
  String get errReplyUnknown => 'Unrecognized reply.';

  @override
  String get errSheetListMissing => 'The sheet list is not available.';

  @override
  String get mergeErrTitle => 'Enter a title for the merged file.';

  @override
  String get mergeErrFileMissing =>
      'One of the result files is no longer on this device.';

  @override
  String get errOutsideStorage => 'The result file is outside app storage.';

  @override
  String get mergeErrDuplicate =>
      'Your selection contains the same result file more than once.';

  @override
  String get mergeErrFormat =>
      'One of the result formats cannot be merged yet.';

  @override
  String get mergeErrNoMarkdown => 'One of the archives has no Markdown file.';

  @override
  String get mergeErrTooLarge => 'The merged result is too large to validate.';

  @override
  String get mergeErrBadMarkdown =>
      'One of the results contains Markdown that cannot be read.';

  @override
  String get mergeErrCorrupt =>
      'One of the result archives is damaged or has ambiguous assets.';

  @override
  String get mergeErrWrite => 'The merged file could not be saved. Try again.';

  @override
  String get mergeErrGeneric => 'The results could not be merged. Try again.';

  @override
  String get mergeErrNotReady =>
      'Merging is not ready yet. Try again in a moment.';

  @override
  String get errResultFileGone =>
      'The result file is no longer on this device.';

  @override
  String get saveErrFormat =>
      'The editor does not support this result format yet.';

  @override
  String get saveErrNoMarkdown => 'The result archive has no Markdown file.';

  @override
  String get saveErrTooLarge => 'The Markdown is too large to save.';

  @override
  String get saveErrCorrupt =>
      'The result archive is damaged and cannot be updated.';

  @override
  String get saveErrGeneric => 'Your changes could not be saved. Try again.';

  @override
  String get saveErrNotReady =>
      'Storage is not ready yet. Try again in a moment.';

  @override
  String get readErrNotFound =>
      'The result file is no longer on this phone. Convert the document again.';

  @override
  String get readErrOutside =>
      'This result file is outside app storage, so the app cannot read it. Convert the document again.';

  @override
  String get copyTooLarge => 'Too large to copy. Share the file instead.';

  @override
  String get readErrTooLarge =>
      'The Markdown is too large to show here. Share the file instead.';

  @override
  String get readErrType =>
      'The app can\'t read this result type yet. Share the file directly instead.';

  @override
  String get readErrNoMarkdown =>
      'The result archive has no Markdown file, so there is no text to copy. Share the .zip file instead.';

  @override
  String get readErrCorrupt =>
      'The result archive is damaged or unreadable. Convert the document again.';

  @override
  String get readErrNoPath =>
      'The result file location is unknown, so it can\'t be opened. Convert the document again.';

  @override
  String get readErrUnknown =>
      'There is a problem with the result file and the cause is unknown. Reload it, or share the file instead.';

  @override
  String get readErrGeneric =>
      'There is a problem with the result file. Share the file instead.';

  @override
  String get readErrNotReady =>
      'The app can\'t read the result file yet. Try again in a moment.';

  @override
  String get resumePartial => 'partly processed';

  @override
  String get pickCancelled => 'File selection cancelled.';

  @override
  String get pickBusy => 'A file picker is already open.';

  @override
  String get pickNotReady => 'The app is not ready to pick a file yet.';

  @override
  String get previewUnsupported => 'A preview cannot be created for this file.';

  @override
  String get pickUnreadable => 'The file can\'t be read. Try another file.';

  @override
  String get pickFailed => 'Could not open the file picker.';

  @override
  String get pickChannelMissing =>
      'The file import channel is not registered on the native side.';

  @override
  String get pickNoResult => 'The system did not return a result.';

  @override
  String get pickInvalid => 'The import data is not valid.';

  @override
  String get pickNoPath => 'The system did not return a readable file path.';

  @override
  String get thumbEmpty => 'The thumbnail is empty.';

  @override
  String get thumbNoImage => 'The thumbnail contains no image data.';

  @override
  String get previewFailed => 'The preview could not be created.';

  @override
  String get thumbChannelMissing => 'The thumbnail channel is not registered.';

  @override
  String get shareErrNoPath => 'The result file location is unknown.';

  @override
  String get shareErrGone =>
      'The result file no longer exists. Convert the document again.';

  @override
  String get shareErrForbidden =>
      'This result file cannot be shared outside the app.';

  @override
  String get shareErrPrepare =>
      'The result file could not be prepared for sharing.';

  @override
  String get shareErrNoApp =>
      'No app on this phone can open a .zip file. Install a file manager or archive app first.';

  @override
  String get appNotReady => 'The app is not ready. Try again in a moment.';

  @override
  String get shareErrNotReady => 'Sharing is not ready in this app.';

  @override
  String get shareErrMenu => 'Can\'t open the share menu.';

  @override
  String get editorLoadFailed => 'The document content could not be loaded.';

  @override
  String get editorSavedNoSummary =>
      'Saved, but the History summary was not updated';

  @override
  String get editorSaveFailed => 'Your changes could not be saved';

  @override
  String get editorSaveFailedSentence => 'Your changes could not be saved.';

  @override
  String get editorLinkText => 'link text';

  @override
  String get editorTableTemplate =>
      '\n| Column 1 | Column 2 |\n| --- | --- |\n| Cell | Cell |\n';

  @override
  String get detailNoPath =>
      'This entry is still here, but the result file location is unknown. Convert the document again.';

  @override
  String get detailEmptyContent =>
      'The result file was read but it is empty, so there is no text to copy.';

  @override
  String historyTodayAt(Object time) {
    return 'Today, $time';
  }

  @override
  String historyYesterdayAt(Object time) {
    return 'Yesterday, $time';
  }

  @override
  String get mergeDefaultTitle => 'Merged documents';

  @override
  String get mergeTitleRequired => 'Enter a title for the result.';

  @override
  String get mergeProcessFailed =>
      'The result could not be processed. Please try again.';

  @override
  String get mergeHistoryFailed =>
      'The merged file was created, but it could not be added to History.';

  @override
  String get historyLoadFailed => 'Could not load history';

  @override
  String get progressSemantics => 'Conversion progress';

  @override
  String resumeUnitPage(Object index, Object total) {
    return 'page $index of $total';
  }

  @override
  String resumeUnitSlide(Object index, Object total) {
    return 'slide $index of $total';
  }

  @override
  String resumeUnitParagraph(Object index, Object total) {
    return 'paragraph $index of $total';
  }

  @override
  String resumeUnitSection(Object index, Object total) {
    return 'section $index of $total';
  }

  @override
  String get monthShortNames =>
      'Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec';

  @override
  String quotaBatchSegments(int used, int limit) {
    return 'This conversion uses $used of $limit daily files';
  }

  @override
  String get editorSavingMsg => 'Saving changes';

  @override
  String get editorSavedMsg => 'All changes saved';

  @override
  String get fallbackFileName => 'document';

  @override
  String get pickNoApp => 'No file manager app is available on this device.';

  @override
  String get accSignIn => 'Sign in';

  @override
  String get accSignUp => 'Create account';

  @override
  String get accSignOut => 'Sign out';

  @override
  String get accEmail => 'Email';

  @override
  String get accPassword => 'Password';

  @override
  String get accName => 'Name';

  @override
  String get accCode => '6-digit code';

  @override
  String get accNewPassword => 'New password';

  @override
  String get accCurrentPassword => 'Current password';

  @override
  String get accNewEmail => 'New email';

  @override
  String get accPasswordHint => 'At least 8 characters';

  @override
  String get accConsent => 'I agree to the Terms of Service and Privacy Policy';

  @override
  String get accReadTerms => 'Read the Terms';

  @override
  String get accReadPrivacy => 'Read the Privacy Policy';

  @override
  String get accNoAccount => 'No account yet? Create one';

  @override
  String get accForgot => 'Forgot password?';

  @override
  String get accVerifyTitle => 'Check your email';

  @override
  String accVerifyBody(String email) {
    return 'We sent a code to $email. It is valid for 10 minutes.';
  }

  @override
  String get accVerify => 'Verify';

  @override
  String get accResend => 'Send the code again';

  @override
  String get accCodeSent => 'Code sent.';

  @override
  String get accForgotTitle => 'Reset password';

  @override
  String get accForgotBody => 'Enter your email and we will send a reset code.';

  @override
  String get accSendCode => 'Send code';

  @override
  String get accContinue => 'Continue';

  @override
  String get accSavePassword => 'Save password';

  @override
  String get accPasswordSaved =>
      'Password saved. Sign in with the new password.';

  @override
  String get accTitle => 'Account';

  @override
  String get accGuest => 'You are not signed in';

  @override
  String get accGuestBody =>
      'Sign in for 5 files per day and to keep your activity.';

  @override
  String get accEditProfile => 'Edit profile';

  @override
  String get accChangeEmail => 'Change email';

  @override
  String get accChangePassword => 'Change password';

  @override
  String get accDevices => 'Devices and sessions';

  @override
  String get accThisDevice => 'This device';

  @override
  String get accOtherDevice => 'Other device';

  @override
  String get accRevoke => 'Sign out this device';

  @override
  String get accDelete => 'Delete account';

  @override
  String get accDeleteBody =>
      'This removes your account and synced activity and cancels an active subscription. Files and history on this device stay. It cannot be undone.';

  @override
  String get accDeleteConfirm => 'Delete my account';

  @override
  String get accDeleted => 'Account deleted.';

  @override
  String get accSaved => 'Saved.';

  @override
  String get accEmailChanged => 'Email changed.';

  @override
  String get actTitle => 'Activity';

  @override
  String get actChars => 'Characters';

  @override
  String get actFiles => 'Files';

  @override
  String get actStreak => 'Day streak';

  @override
  String get actFormats => 'By format';

  @override
  String get actEmpty => 'No conversions yet.';

  @override
  String actDay(String day, String chars) {
    return '$day: $chars characters';
  }

  @override
  String actHeatmapLabel(String weeks) {
    return 'Characters converted per day, last $weeks weeks';
  }

  @override
  String get planTitle => 'Plans';

  @override
  String get planCurrent => 'Current plan';

  @override
  String get planGuest => 'Guest';

  @override
  String get planFree => 'Free';

  @override
  String get planPlus => 'Plus';

  @override
  String get planPro => 'Pro';

  @override
  String planRemaining(String remaining, String limit) {
    return '$remaining of $limit files left today';
  }

  @override
  String get planUnlimited => 'Unlimited files per day';

  @override
  String planLimits(String files, String mb) {
    return '$files files per day, up to $mb MB each';
  }

  @override
  String planLimitsUnlimited(String mb) {
    return 'Unlimited files, up to $mb MB each';
  }

  @override
  String planPrice(String price) {
    return 'USD $price per month';
  }

  @override
  String planChoose(String plan) {
    return 'Choose $plan';
  }

  @override
  String get checkoutTitle => 'Checkout';

  @override
  String get checkoutNote =>
      'Billed monthly by PayPal. No trial. You can cancel at any time; access stays until the end of the paid period.';

  @override
  String get checkoutSandbox => 'Test mode: no real money is charged.';

  @override
  String get checkoutPay => 'Continue to PayPal';

  @override
  String get payProcessing => 'Checking your payment...';

  @override
  String get paySuccess => 'Subscription active';

  @override
  String get paySuccessBody => 'Thank you. Your new limits apply now.';

  @override
  String get payPending => 'Payment not confirmed yet';

  @override
  String get payPendingBody =>
      'PayPal has not confirmed it. Nothing changes until it does.';

  @override
  String get payCheckAgain => 'Check again';

  @override
  String get payCanceled => 'Payment canceled';

  @override
  String get payCanceledBody => 'You were not charged.';

  @override
  String get payFailed => 'Payment failed';

  @override
  String get payFailedBody => 'Try again, or check your PayPal account.';

  @override
  String get subManage => 'Manage subscription';

  @override
  String subRenews(String date) {
    return 'Renews on $date';
  }

  @override
  String subEnds(String date) {
    return 'Access ends on $date';
  }

  @override
  String get subCancel => 'Cancel subscription';

  @override
  String get subCancelAsk => 'Cancel the subscription?';

  @override
  String get subCancelBody =>
      'No further charges. Access stays until the paid period ends.';

  @override
  String get subKeep => 'Keep subscription';

  @override
  String get subHistory => 'Payment history';

  @override
  String get subNoPayments => 'No payments yet.';

  @override
  String get subPaid => 'Paid';

  @override
  String get subFailedRow => 'Failed';

  @override
  String get stQuotaTitle => 'Daily quota used up';

  @override
  String get stSeePlans => 'See plans';

  @override
  String get stExpiredTitle => 'Session expired';

  @override
  String get stExpiredBody => 'Sign in again to continue with your account.';

  @override
  String get stOfflineTitle => 'No internet';

  @override
  String get stOfflineBody =>
      'Accounts and subscriptions need a connection. Converting works offline.';

  @override
  String get stRetry => 'Try again';

  @override
  String get errAccCredentials => 'Wrong email or password.';

  @override
  String get errAccCode => 'That code is wrong or has expired.';

  @override
  String get errAccTooMany => 'Too many attempts. Wait a minute and try again.';

  @override
  String get errAccEmail => 'Enter a valid email address.';

  @override
  String get errAccPassword => 'The password needs at least 8 characters.';

  @override
  String get errAccConsent =>
      'Agree to the Terms and Privacy Policy to continue.';

  @override
  String get errAccRequired => 'Fill in every field.';

  @override
  String get errAccGeneric => 'Something went wrong. Try again.';

  @override
  String get quotaMsgLogin =>
      'Your free trial conversion is used. Sign in to keep converting.';

  @override
  String get homeQuotaUnlimited => 'unlimited files';

  @override
  String get loadingLabel => 'Loading';

  @override
  String get accGoogle => 'Continue with Google';

  @override
  String get accOr => 'or';

  @override
  String get accGoogleConsent =>
      'By continuing with Google you agree to the Terms of Service and the Privacy Policy.';

  @override
  String get accDeleteGoogle => 'Confirm with Google and delete';

  @override
  String get errAccGoogle => 'Could not sign in with Google. Try again.';

  @override
  String get errAccGoogleLink =>
      'This email already has an account that was not verified. Use your password, or reset it.';

  @override
  String get errAccGoogleOther =>
      'Choose the Google account that has the same email as this account.';

  @override
  String get offerTitle => 'Need more?';

  @override
  String get offerBody =>
      'Your free account is ready. Paid plans raise the daily and file size limits.';

  @override
  String get offerSee => 'See plans';

  @override
  String get offerLater => 'Maybe later';

  @override
  String get photoChange => 'Change photo';

  @override
  String get photoRemove => 'Remove photo';

  @override
  String get photoNote => 'The photo stays on this phone only.';

  @override
  String get photoFailed => 'The photo could not be saved. Try another one.';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get authWelcome => 'Welcome back';

  @override
  String get authWelcomeBody =>
      'Sign in to keep your daily quota and plan on any phone.';

  @override
  String get authCreate => 'Create your account';

  @override
  String get authCreateBody =>
      'Free: 5 files a day. Your documents stay on your phone.';

  @override
  String get updateTitle => 'App update';

  @override
  String get updateOpen => 'Update';

  @override
  String get updateCheck => 'Check again';

  @override
  String get updateNone =>
      'No newer version found. If you are offline, check again later.';

  @override
  String get updateDownload => 'Download and install';

  @override
  String get updateInstall => 'Install';

  @override
  String get updateDownloading => 'Downloading';

  @override
  String get updateNote =>
      'The file is checked against its published SHA-256 and the app signing certificate before Android installs it. Your history stays.';

  @override
  String get updatePermission =>
      'Android needs your permission for DoMark to install updates.';

  @override
  String get updateOpenSettings => 'Open settings';

  @override
  String get updateErrDownload =>
      'The download failed. Check your connection and try again.';

  @override
  String get updateErrChecksum =>
      'The file does not match the published release and was removed.';

  @override
  String get updateErrSignature =>
      'The file is not signed by DoMark and was removed.';

  @override
  String updateAvailable(String version) {
    return 'DoMark $version is available';
  }

  @override
  String updateSize(String mb) {
    return 'Download size: about $mb MB';
  }

  @override
  String get subRefundedRow => 'Refunded';
}
