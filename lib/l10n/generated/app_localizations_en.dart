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
  String get actionStartConversion => 'Start conversion';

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
      'This workbook contains hidden sheets. Exporting them may reveal data that is not visible in the spreadsheet.';

  @override
  String get xlsxHiddenSheetListTitle => 'Hidden sheets found:';

  @override
  String xlsxHiddenSheetFile(String fileName, String sheetNames) {
    return '$fileName: $sheetNames';
  }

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
  String get settingsLanguageSystem => 'Follow device language';

  @override
  String get settingsLanguageIndonesian => 'Bahasa Indonesia';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsOnboarding => 'Onboarding';

  @override
  String get settingsRepeatOnboarding => 'Repeat onboarding';

  @override
  String get settingsLimitsTitle => 'Usage limits';

  @override
  String get settingsLimitsBody =>
      '5 files per day, up to 15 MB per file. Quota resets at 00:00 UTC.';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsNotificationTitle => 'Conversion notifications';

  @override
  String get settingsNotificationLoading => 'Loading status...';

  @override
  String get settingsNotificationEnabled =>
      'Active. You will be notified when each document is done.';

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
      'Choose .docx, .pptx, .xlsx, or .pdf. Everything is processed on this device.';

  @override
  String get homeSupportedFormatsHeading => 'Supported formats';

  @override
  String get homePrivacy => 'Your documents never leave this device.';

  @override
  String get homeGreeting => 'Hello!';

  @override
  String homeGreetingNamed(String name) {
    return 'Hello, $name!';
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
  String resumeJobSummary(String fileName, String summary, int percent) {
    return '$fileName - $summary, $percent% complete';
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
  String get historyPeriodAll => 'Any time';

  @override
  String get historyPeriodToday => 'Today';

  @override
  String get historyPeriodWeek => 'Last 7 days';

  @override
  String get historyPeriodMonth => 'Last 30 days';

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
  String get historyChooseFiles => 'Select files';

  @override
  String get tourTitle => 'App tour';

  @override
  String get tourConvertTitle => 'Start with Convert';

  @override
  String get tourConvertBody =>
      'Choose a DOCX, PPTX, XLSX, or PDF file. Everything is processed on this device, without a server.';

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
  String get mergeTocDescription =>
      'A table of contents will be added at the beginning.';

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
  String get drawerHelp => 'Help / FAQ';

  @override
  String get drawerPrivacy => 'Privacy policy';

  @override
  String get drawerComingSoon => 'Coming soon';

  @override
  String get drawerOfflineNote =>
      'All conversions run on this device. Your documents are never uploaded to a server.';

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
  String get emptyHistoryTip => 'Convert a document and save your AI tokens.';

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
  String get conversionBatchResults => 'Batch conversion results';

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
  String get retryLoad => 'Retry loading';

  @override
  String get detailTitle => 'Result details';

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
      'Used to personalize greetings in DoMark.';

  @override
  String get onboardingRoleTitle => 'What describes you?';

  @override
  String get onboardingRoleSubtitle =>
      'So DoMark can provide relevant examples.';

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
  String get roleTeacher => 'Teacher / lecturer';

  @override
  String get roleTeacherHint => 'materials, exams, research';

  @override
  String get roleProfessional => 'Professional / employee';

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
}
