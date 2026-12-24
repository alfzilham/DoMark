import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you'll need to edit this
/// file.
///
/// First, open your project's ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project's Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navEditor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get navEditor;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @actionConvertFile.
  ///
  /// In en, this message translates to:
  /// **'Convert File'**
  String get actionConvertFile;

  /// No description provided for @actionConvertFileNow.
  ///
  /// In en, this message translates to:
  /// **'Convert File Now'**
  String get actionConvertFileNow;

  /// No description provided for @actionConvertAgain.
  ///
  /// In en, this message translates to:
  /// **'Convert Again'**
  String get actionConvertAgain;

  /// No description provided for @actionStartConversion.
  ///
  /// In en, this message translates to:
  /// **'Convert a file'**
  String get actionStartConversion;

  /// No description provided for @actionMergeFiles.
  ///
  /// In en, this message translates to:
  /// **'Merge files'**
  String get actionMergeFiles;

  /// No description provided for @actionContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get actionContinue;

  /// No description provided for @actionBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get actionBack;

  /// No description provided for @confirmNoFile.
  ///
  /// In en, this message translates to:
  /// **'No file selected.'**
  String get confirmNoFile;

  /// No description provided for @confirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmTitle;

  /// No description provided for @xlsxHiddenSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Hidden sheets detected'**
  String get xlsxHiddenSheetTitle;

  /// No description provided for @xlsxHiddenSheetMessage.
  ///
  /// In en, this message translates to:
  /// **'Exporting them can reveal data that is not visible in the spreadsheet.'**
  String get xlsxHiddenSheetMessage;

  /// No description provided for @xlsxHiddenSheetExportAll.
  ///
  /// In en, this message translates to:
  /// **'Export hidden sheets'**
  String get xlsxHiddenSheetExportAll;

  /// No description provided for @xlsxHiddenSheetVisibleOnly.
  ///
  /// In en, this message translates to:
  /// **'Visible sheets only'**
  String get xlsxHiddenSheetVisibleOnly;

  /// No description provided for @xlsxInspectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Sheet visibility could not be checked. Conversion is blocked to prevent exporting hidden data without confirmation.'**
  String get xlsxInspectionFailed;

  /// No description provided for @quotaChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking quota...'**
  String get quotaChecking;

  /// No description provided for @quotaRemaining.
  ///
  /// In en, this message translates to:
  /// **'{remaining} of {limit} quota remaining'**
  String quotaRemaining(int remaining, int limit);

  /// No description provided for @quotaUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Conversion unavailable'**
  String get quotaUnavailable;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get actionLater;

  /// No description provided for @actionStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get actionStart;

  /// No description provided for @settingsProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get settingsProfile;

  /// No description provided for @settingsName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get settingsName;

  /// No description provided for @settingsRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get settingsRole;

  /// No description provided for @settingsMajor.
  ///
  /// In en, this message translates to:
  /// **'Field / major'**
  String get settingsMajor;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow device'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageIndonesian.
  ///
  /// In en, this message translates to:
  /// **'Indonesia'**
  String get settingsLanguageIndonesian;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Onboarding'**
  String get settingsOnboarding;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Conversion notifications'**
  String get settingsNotificationTitle;

  /// No description provided for @settingsNotificationLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading status...'**
  String get settingsNotificationLoading;

  /// No description provided for @settingsNotificationDisabled.
  ///
  /// In en, this message translates to:
  /// **'Not allowed yet. Tap to enable.'**
  String get settingsNotificationDisabled;

  /// No description provided for @settingsNotificationHelp.
  ///
  /// In en, this message translates to:
  /// **'Open system settings > Notifications > DoMark to enable.'**
  String get settingsNotificationHelp;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @homeBatchConvert.
  ///
  /// In en, this message translates to:
  /// **'Convert multiple files'**
  String get homeBatchConvert;

  /// No description provided for @homeSupportedFormats.
  ///
  /// In en, this message translates to:
  /// **'Choose .docx, .pptx, .xlsx, .csv, or .pdf. Everything is processed on this device.'**
  String get homeSupportedFormats;

  /// No description provided for @homeSupportedFormatsHeading.
  ///
  /// In en, this message translates to:
  /// **'Supported formats'**
  String get homeSupportedFormatsHeading;

  /// No description provided for @homePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your documents never leave this device.'**
  String get homePrivacy;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello!'**
  String get homeGreeting;

  /// No description provided for @homeGreetingNamed.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String homeGreetingNamed(String name);

  /// No description provided for @formatDocx.
  ///
  /// In en, this message translates to:
  /// **'Word document'**
  String get formatDocx;

  /// No description provided for @formatDocxDetails.
  ///
  /// In en, this message translates to:
  /// **'Headings, bold, tables, images'**
  String get formatDocxDetails;

  /// No description provided for @formatPptx.
  ///
  /// In en, this message translates to:
  /// **'Presentation'**
  String get formatPptx;

  /// No description provided for @formatPptxDetails.
  ///
  /// In en, this message translates to:
  /// **'Per slide, including images'**
  String get formatPptxDetails;

  /// No description provided for @formatXlsx.
  ///
  /// In en, this message translates to:
  /// **'Spreadsheet'**
  String get formatXlsx;

  /// No description provided for @formatXlsxDetails.
  ///
  /// In en, this message translates to:
  /// **'Table per sheet'**
  String get formatXlsxDetails;

  /// No description provided for @formatPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF document'**
  String get formatPdf;

  /// No description provided for @formatPdfDetails.
  ///
  /// In en, this message translates to:
  /// **'Outline or font heuristics'**
  String get formatPdfDetails;

  /// No description provided for @homeRecentConversions.
  ///
  /// In en, this message translates to:
  /// **'Recent conversions'**
  String get homeRecentConversions;

  /// No description provided for @homeLastConverted.
  ///
  /// In en, this message translates to:
  /// **'Last converted'**
  String get homeLastConverted;

  /// No description provided for @resumeTitle.
  ///
  /// In en, this message translates to:
  /// **'Conversion in progress'**
  String get resumeTitle;

  /// No description provided for @resumeJobSummary.
  ///
  /// In en, this message translates to:
  /// **'{fileName}, {summary}'**
  String resumeJobSummary(String fileName, String summary);

  /// No description provided for @resumeAbandon.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get resumeAbandon;

  /// No description provided for @resumeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not resume: {error}'**
  String resumeFailed(String error);

  /// No description provided for @resumeAbandonFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not discard the job: {error}'**
  String resumeAbandonFailed(String error);

  /// No description provided for @historyNoFilterMatch.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get historyNoFilterMatch;

  /// No description provided for @historyNoFilterMatchSingular.
  ///
  /// In en, this message translates to:
  /// **'Your history has items, but none match this filter.'**
  String get historyNoFilterMatchSingular;

  /// No description provided for @historyNoFilterMatchPlural.
  ///
  /// In en, this message translates to:
  /// **'Your history has items, but none match the active filters.'**
  String get historyNoFilterMatchPlural;

  /// No description provided for @historySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search file names'**
  String get historySearchHint;

  /// No description provided for @historyFormatCombined.
  ///
  /// In en, this message translates to:
  /// **'Merged'**
  String get historyFormatCombined;

  /// No description provided for @historyPeriodAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get historyPeriodAll;

  /// No description provided for @historyPeriodToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get historyPeriodToday;

  /// No description provided for @historyPeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get historyPeriodWeek;

  /// No description provided for @historyPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get historyPeriodMonth;

  /// No description provided for @historyMergeChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose files to merge'**
  String get historyMergeChoose;

  /// No description provided for @historyMergeTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge files'**
  String get historyMergeTitle;

  /// No description provided for @historyMergeSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected. Choose at least 2 results.'**
  String historyMergeSelected(int count);

  /// No description provided for @historyMergeDescription.
  ///
  /// In en, this message translates to:
  /// **'Combine several Markdown results into one.'**
  String get historyMergeDescription;

  /// No description provided for @historyChooseCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel selection'**
  String get historyChooseCancel;

  /// No description provided for @historyChooseContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get historyChooseContinue;

  /// No description provided for @historyChooseFiles.
  ///
  /// In en, this message translates to:
  /// **'Select to merge'**
  String get historyChooseFiles;

  /// No description provided for @tourTitle.
  ///
  /// In en, this message translates to:
  /// **'App tour'**
  String get tourTitle;

  /// No description provided for @tourConvertTitle.
  ///
  /// In en, this message translates to:
  /// **'Start with the plus button'**
  String get tourConvertTitle;

  /// No description provided for @tourConvertBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a DOCX, PPTX, XLSX, CSV, or PDF file. Everything is processed on this device, without a server.'**
  String get tourConvertBody;

  /// No description provided for @tourHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your results are saved in History'**
  String get tourHistoryTitle;

  /// No description provided for @tourHistoryBody.
  ///
  /// In en, this message translates to:
  /// **'Every conversion is saved in the History tab, including extracted images.'**
  String get tourHistoryBody;

  /// No description provided for @tourEditorTitle.
  ///
  /// In en, this message translates to:
  /// **'Open the Editor anytime'**
  String get tourEditorTitle;

  /// No description provided for @tourEditorBody.
  ///
  /// In en, this message translates to:
  /// **'Edit Markdown results in the app, then copy or share them.'**
  String get tourEditorBody;

  /// No description provided for @tourSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage your settings'**
  String get tourSettingsTitle;

  /// No description provided for @tourSettingsBody.
  ///
  /// In en, this message translates to:
  /// **'Change the theme or language and manage other preferences here.'**
  String get tourSettingsBody;

  /// No description provided for @tourSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get tourSkip;

  /// No description provided for @tourFinished.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get tourFinished;

  /// No description provided for @mergePageTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge files'**
  String get mergePageTitle;

  /// No description provided for @mergeOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Document order'**
  String get mergeOrderTitle;

  /// No description provided for @mergeReorderHint.
  ///
  /// In en, this message translates to:
  /// **'Press and hold the handle to change the order.'**
  String get mergeReorderHint;

  /// No description provided for @mergeOutputTitle.
  ///
  /// In en, this message translates to:
  /// **'Output title'**
  String get mergeOutputTitle;

  /// No description provided for @mergeTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Class notes'**
  String get mergeTitleHint;

  /// No description provided for @mergeIncludeToc.
  ///
  /// In en, this message translates to:
  /// **'Include an automatic table of contents'**
  String get mergeIncludeToc;

  /// No description provided for @mergeTocDescription.
  ///
  /// In en, this message translates to:
  /// **'Added at the start of the document'**
  String get mergeTocDescription;

  /// No description provided for @mergeAction.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get mergeAction;

  /// No description provided for @drawerUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get drawerUser;

  /// No description provided for @drawerUnconfigured.
  ///
  /// In en, this message translates to:
  /// **'Not set up'**
  String get drawerUnconfigured;

  /// No description provided for @drawerAbout.
  ///
  /// In en, this message translates to:
  /// **'About the app'**
  String get drawerAbout;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get aboutVersionLabel;

  /// No description provided for @aboutGithubLabel.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get aboutGithubLabel;

  /// No description provided for @aboutLicenseLabel.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get aboutLicenseLabel;

  /// No description provided for @aboutLicenseBody.
  ///
  /// In en, this message translates to:
  /// **'Apache-2.0. The DoMark name and logo are not covered by the license (see NOTICE).'**
  String get aboutLicenseBody;

  /// No description provided for @aboutUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Updating the app'**
  String get aboutUpdateTitle;

  /// No description provided for @aboutUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'Download the latest APK from GitHub Releases, open it, allow installs from this source, then install it over the old version without uninstalling. History stays on this device and is not part of the Android backup.'**
  String get aboutUpdateBody;

  /// No description provided for @drawerHelp.
  ///
  /// In en, this message translates to:
  /// **'Help and FAQ'**
  String get drawerHelp;

  /// No description provided for @drawerPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get drawerPrivacy;

  /// No description provided for @drawerComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get drawerComingSoon;

  /// No description provided for @drawerOfflineNote.
  ///
  /// In en, this message translates to:
  /// **'All conversion runs on this device. Documents are not uploaded to a conversion server.'**
  String get drawerOfflineNote;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @emptyEditorTitle.
  ///
  /// In en, this message translates to:
  /// **'Markdown Editor'**
  String get emptyEditorTitle;

  /// No description provided for @emptyEditorTip.
  ///
  /// In en, this message translates to:
  /// **'Open a result from History, then choose Edit Markdown.'**
  String get emptyEditorTip;

  /// No description provided for @emptyHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'No conversion history yet'**
  String get emptyHistoryTitle;

  /// No description provided for @emptyHistoryTip.
  ///
  /// In en, this message translates to:
  /// **'Convert your first document and save AI tokens.'**
  String get emptyHistoryTip;

  /// No description provided for @openHistory.
  ///
  /// In en, this message translates to:
  /// **'Open History'**
  String get openHistory;

  /// No description provided for @conversionComplete.
  ///
  /// In en, this message translates to:
  /// **'Conversion complete'**
  String get conversionComplete;

  /// No description provided for @conversionFailed.
  ///
  /// In en, this message translates to:
  /// **'Conversion failed'**
  String get conversionFailed;

  /// No description provided for @conversionFinished.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get conversionFinished;

  /// No description provided for @conversionSuccess.
  ///
  /// In en, this message translates to:
  /// **'Document converted successfully'**
  String get conversionSuccess;

  /// No description provided for @conversionBatchResults.
  ///
  /// In en, this message translates to:
  /// **'Batch results'**
  String get conversionBatchResults;

  /// No description provided for @noConversionResult.
  ///
  /// In en, this message translates to:
  /// **'No conversion result yet.'**
  String get noConversionResult;

  /// No description provided for @batchSummary.
  ///
  /// In en, this message translates to:
  /// **'{succeeded} of {total} files converted successfully.'**
  String batchSummary(int succeeded, int total);

  /// No description provided for @batchConversionSuccess.
  ///
  /// In en, this message translates to:
  /// **'Conversion successful'**
  String get batchConversionSuccess;

  /// No description provided for @conversionDuration.
  ///
  /// In en, this message translates to:
  /// **'Finished in {duration}'**
  String conversionDuration(String duration);

  /// No description provided for @resultActionsHeading.
  ///
  /// In en, this message translates to:
  /// **'Save or share the result'**
  String get resultActionsHeading;

  /// No description provided for @markdownWithAssets.
  ///
  /// In en, this message translates to:
  /// **'Markdown + assets'**
  String get markdownWithAssets;

  /// No description provided for @markdownOnly.
  ///
  /// In en, this message translates to:
  /// **'Markdown'**
  String get markdownOnly;

  /// No description provided for @copyMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Copy Markdown text'**
  String get copyMarkdown;

  /// No description provided for @markdownCopied.
  ///
  /// In en, this message translates to:
  /// **'Markdown copied to clipboard.'**
  String get markdownCopied;

  /// No description provided for @shareFile.
  ///
  /// In en, this message translates to:
  /// **'Share file'**
  String get shareFile;

  /// No description provided for @previewResult.
  ///
  /// In en, this message translates to:
  /// **'Preview result'**
  String get previewResult;

  /// No description provided for @previewTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get previewTitle;

  /// No description provided for @previewLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading preview'**
  String get previewLoading;

  /// No description provided for @previewCopyTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy Markdown'**
  String get previewCopyTooltip;

  /// No description provided for @previewShareTooltip.
  ///
  /// In en, this message translates to:
  /// **'Share or download file'**
  String get previewShareTooltip;

  /// No description provided for @previewEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit Markdown'**
  String get previewEditTooltip;

  /// No description provided for @previewRenderedMode.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get previewRenderedMode;

  /// No description provided for @previewRawMode.
  ///
  /// In en, this message translates to:
  /// **'Markdown'**
  String get previewRawMode;

  /// No description provided for @previewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The result could not be loaded. Please try again.'**
  String get previewUnavailable;

  /// No description provided for @previewEmpty.
  ///
  /// In en, this message translates to:
  /// **'The result file is readable but contains no Markdown text.'**
  String get previewEmpty;

  /// No description provided for @retryLoad.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retryLoad;

  /// No description provided for @detailTitle.
  ///
  /// In en, this message translates to:
  /// **'History detail'**
  String get detailTitle;

  /// No description provided for @detailCopied.
  ///
  /// In en, this message translates to:
  /// **'Markdown copied to clipboard.'**
  String get detailCopied;

  /// No description provided for @detailCopiedLabel.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get detailCopiedLabel;

  /// No description provided for @editMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Edit Markdown'**
  String get editMarkdown;

  /// No description provided for @imageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Image unavailable'**
  String get imageUnavailable;

  /// No description provided for @editorWriteMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Write Markdown here'**
  String get editorWriteMarkdown;

  /// No description provided for @editorSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get editorSaving;

  /// No description provided for @editorSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get editorSaved;

  /// No description provided for @editorUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get editorUnsaved;

  /// No description provided for @editorBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get editorBold;

  /// No description provided for @editorItalic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get editorItalic;

  /// No description provided for @editorBoldPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'bold text'**
  String get editorBoldPlaceholder;

  /// No description provided for @editorItalicPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'italic text'**
  String get editorItalicPlaceholder;

  /// No description provided for @editorHeading.
  ///
  /// In en, this message translates to:
  /// **'Heading'**
  String get editorHeading;

  /// No description provided for @editorTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get editorTable;

  /// No description provided for @characters.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get characters;

  /// No description provided for @images.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get images;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @historyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove from history?'**
  String get historyDeleteTitle;

  /// No description provided for @historyDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'{fileName} and its converted output will be deleted. This cannot be undone.'**
  String historyDeleteMessage(String fileName);

  /// No description provided for @onboardingNameTitle.
  ///
  /// In en, this message translates to:
  /// **'What is your name?'**
  String get onboardingNameTitle;

  /// No description provided for @onboardingNameSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Used to greet you in DoMark. Stored on this device.'**
  String get onboardingNameSubtitle;

  /// No description provided for @onboardingRoleTitle.
  ///
  /// In en, this message translates to:
  /// **'What describes you?'**
  String get onboardingRoleTitle;

  /// No description provided for @onboardingRoleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'So the examples in DoMark fit you.'**
  String get onboardingRoleSubtitle;

  /// No description provided for @onboardingNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Alex'**
  String get onboardingNameHint;

  /// No description provided for @onboardingMajorHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Computer Science'**
  String get onboardingMajorHint;

  /// No description provided for @onboardingOptional.
  ///
  /// In en, this message translates to:
  /// **'optional'**
  String get onboardingOptional;

  /// No description provided for @onboardingRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get onboardingRole;

  /// No description provided for @onboardingMajor.
  ///
  /// In en, this message translates to:
  /// **'Field / major'**
  String get onboardingMajor;

  /// No description provided for @onboardingBegin.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingBegin;

  /// No description provided for @onboardingStepLabel.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String onboardingStepLabel(int step, int total);

  /// No description provided for @roleStudent.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get roleStudent;

  /// No description provided for @roleStudentHint.
  ///
  /// In en, this message translates to:
  /// **'classes, assignments, papers'**
  String get roleStudentHint;

  /// No description provided for @roleTeacher.
  ///
  /// In en, this message translates to:
  /// **'Lecturer or teacher'**
  String get roleTeacher;

  /// No description provided for @roleTeacherHint.
  ///
  /// In en, this message translates to:
  /// **'materials, exams, research'**
  String get roleTeacherHint;

  /// No description provided for @roleProfessional.
  ///
  /// In en, this message translates to:
  /// **'Professional'**
  String get roleProfessional;

  /// No description provided for @roleProfessionalHint.
  ///
  /// In en, this message translates to:
  /// **'work documents, reports'**
  String get roleProfessionalHint;

  /// No description provided for @roleOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get roleOther;

  /// No description provided for @roleOtherHint.
  ///
  /// In en, this message translates to:
  /// **'enter your own role'**
  String get roleOtherHint;

  /// No description provided for @onboardingOtherRole.
  ///
  /// In en, this message translates to:
  /// **'Other role'**
  String get onboardingOtherRole;

  /// No description provided for @onboardingOtherRoleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Freelancer'**
  String get onboardingOtherRoleHint;

  /// No description provided for @editorMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Markdown Editor'**
  String get editorMarkdown;

  /// No description provided for @editorSaveNow.
  ///
  /// In en, this message translates to:
  /// **'Save now'**
  String get editorSaveNow;

  /// No description provided for @editorLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get editorLink;

  /// No description provided for @historyClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get historyClearSearch;

  /// No description provided for @historyClearFilter.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get historyClearFilter;

  /// No description provided for @historySelectFile.
  ///
  /// In en, this message translates to:
  /// **'Select file'**
  String get historySelectFile;

  /// No description provided for @historyCancelSelection.
  ///
  /// In en, this message translates to:
  /// **'Cancel selection'**
  String get historyCancelSelection;

  /// No description provided for @historyDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get historyDelete;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @unknownValue.
  ///
  /// In en, this message translates to:
  /// **'-'**
  String get unknownValue;

  /// No description provided for @actionPickFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get actionPickFile;

  /// No description provided for @actionPickOther.
  ///
  /// In en, this message translates to:
  /// **'Choose another file'**
  String get actionPickOther;

  /// No description provided for @actionConvert.
  ///
  /// In en, this message translates to:
  /// **'Convert'**
  String get actionConvert;

  /// No description provided for @actionConvertCount.
  ///
  /// In en, this message translates to:
  /// **'Convert {count} files'**
  String actionConvertCount(int count);

  /// No description provided for @actionNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get actionNext;

  /// No description provided for @actionViewPreview.
  ///
  /// In en, this message translates to:
  /// **'View preview'**
  String get actionViewPreview;

  /// No description provided for @actionOpenPreview.
  ///
  /// In en, this message translates to:
  /// **'Open preview'**
  String get actionOpenPreview;

  /// No description provided for @actionCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get actionCopy;

  /// No description provided for @actionShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get actionShare;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get actionRetry;

  /// No description provided for @homeQuotaToday.
  ///
  /// In en, this message translates to:
  /// **'Left today'**
  String get homeQuotaToday;

  /// No description provided for @homeQuotaOf.
  ///
  /// In en, this message translates to:
  /// **'of {limit} files'**
  String homeQuotaOf(int limit);

  /// No description provided for @homeOnDevice.
  ///
  /// In en, this message translates to:
  /// **'On device'**
  String get homeOnDevice;

  /// No description provided for @homeResetNote.
  ///
  /// In en, this message translates to:
  /// **'Resets at {time}. Max 15 MB per file.'**
  String homeResetNote(String time);

  /// No description provided for @homeSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// No description provided for @homeTipTitle.
  ///
  /// In en, this message translates to:
  /// **'Save AI tokens'**
  String get homeTipTitle;

  /// No description provided for @homeTipBody.
  ///
  /// In en, this message translates to:
  /// **'Markdown is compact and easy to paste into an AI assistant.'**
  String get homeTipBody;

  /// No description provided for @confirmReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get confirmReady;

  /// No description provided for @confirmTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Too large'**
  String get confirmTooLarge;

  /// No description provided for @confirmRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get confirmRejected;

  /// No description provided for @confirmTooLargeNote.
  ///
  /// In en, this message translates to:
  /// **'This file is larger than 15 MB. Choose a smaller file. Your quota is unchanged.'**
  String get confirmTooLargeNote;

  /// No description provided for @confirmQuotaNote.
  ///
  /// In en, this message translates to:
  /// **'Left today: {remaining} of {limit}.'**
  String confirmQuotaNote(int remaining, int limit);

  /// No description provided for @batchSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} files selected'**
  String batchSelected(int count);

  /// No description provided for @batchSequential.
  ///
  /// In en, this message translates to:
  /// **'Processed one by one on this device.'**
  String get batchSequential;

  /// No description provided for @batchUsesQuota.
  ///
  /// In en, this message translates to:
  /// **'Uses {count} of {remaining} left today.'**
  String batchUsesQuota(int count, int remaining);

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'Converting'**
  String get progressTitle;

  /// No description provided for @progressPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing...'**
  String get progressPreparing;

  /// No description provided for @progressNotify.
  ///
  /// In en, this message translates to:
  /// **'A \"Conversion finished\" notification appears if notifications are allowed.'**
  String get progressNotify;

  /// No description provided for @progressBatch.
  ///
  /// In en, this message translates to:
  /// **'File {index} of {total}'**
  String progressBatch(int index, int total);

  /// No description provided for @resultTitle.
  ///
  /// In en, this message translates to:
  /// **'Conversion result'**
  String get resultTitle;

  /// No description provided for @resultDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get resultDone;

  /// No description provided for @resultZip.
  ///
  /// In en, this message translates to:
  /// **'{name}, Markdown and assets'**
  String resultZip(String name);

  /// No description provided for @resultMd.
  ///
  /// In en, this message translates to:
  /// **'{name}, Markdown'**
  String resultMd(String name);

  /// No description provided for @statDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get statDuration;

  /// No description provided for @statSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get statSize;

  /// No description provided for @durationSeconds.
  ///
  /// In en, this message translates to:
  /// **'{value} s'**
  String durationSeconds(String value);

  /// No description provided for @batchSummaryShort.
  ///
  /// In en, this message translates to:
  /// **'{succeeded} done, {failed} failed'**
  String batchSummaryShort(int succeeded, int failed);

  /// No description provided for @batchFailNote.
  ///
  /// In en, this message translates to:
  /// **'A failed file does not stop the others.'**
  String get batchFailNote;

  /// No description provided for @statusOk.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get statusOk;

  /// No description provided for @statusFail.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get statusFail;

  /// No description provided for @errScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Conversion'**
  String get errScreenTitle;

  /// No description provided for @errFailedBody.
  ///
  /// In en, this message translates to:
  /// **'DoMark could not finish this file. Try again, or save the document again from the app that made it.'**
  String get errFailedBody;

  /// No description provided for @errQuotaTitle.
  ///
  /// In en, this message translates to:
  /// **'No quota left today'**
  String get errQuotaTitle;

  /// No description provided for @errQuotaBody.
  ///
  /// In en, this message translates to:
  /// **'You have converted {limit} files. Quota resets at {time}. History and the editor still work.'**
  String errQuotaBody(int limit, String time);

  /// No description provided for @errLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Password-protected file'**
  String get errLockedTitle;

  /// No description provided for @errLockedBody.
  ///
  /// In en, this message translates to:
  /// **'Unlock the document in the app that made it, save it again, then choose it again.'**
  String get errLockedBody;

  /// No description provided for @errCorruptTitle.
  ///
  /// In en, this message translates to:
  /// **'The file cannot be read'**
  String get errCorruptTitle;

  /// No description provided for @errCorruptBody.
  ///
  /// In en, this message translates to:
  /// **'The document may be damaged. Save it again from the app that made it, then retry.'**
  String get errCorruptBody;

  /// No description provided for @errScanTitle.
  ///
  /// In en, this message translates to:
  /// **'This PDF has no text'**
  String get errScanTitle;

  /// No description provided for @errScanBody.
  ///
  /// In en, this message translates to:
  /// **'Scanned PDFs are not supported. Use a PDF whose text can be selected.'**
  String get errScanBody;

  /// No description provided for @errXlsTitle.
  ///
  /// In en, this message translates to:
  /// **'.xls is not supported'**
  String get errXlsTitle;

  /// No description provided for @errXlsBody.
  ///
  /// In en, this message translates to:
  /// **'Save it as .xlsx in a spreadsheet app, then choose it again.'**
  String get errXlsBody;

  /// No description provided for @quotaMsgDaily.
  ///
  /// In en, this message translates to:
  /// **'No quota left today. You used {used} of {limit} files. Resets at {time}.'**
  String quotaMsgDaily(int used, int limit, String time);

  /// No description provided for @quotaMsgTooLarge.
  ///
  /// In en, this message translates to:
  /// **'File too large. The maximum size of one file is {mb} MB.'**
  String quotaMsgTooLarge(int mb);

  /// No description provided for @quotaMsgFormat.
  ///
  /// In en, this message translates to:
  /// **'This file format is not supported. Supported: .docx, .pptx, .xlsx, .csv, and .pdf.'**
  String get quotaMsgFormat;

  /// No description provided for @quotaMsgClock.
  ///
  /// In en, this message translates to:
  /// **'The device clock appears to have been set back, so quota was not reset. Resets at {time}.'**
  String quotaMsgClock(String time);

  /// No description provided for @quotaMsgDenied.
  ///
  /// In en, this message translates to:
  /// **'Conversion is not allowed.'**
  String get quotaMsgDenied;

  /// No description provided for @previewUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'The result cannot be loaded yet'**
  String get previewUnavailableTitle;

  /// No description provided for @previewMode.
  ///
  /// In en, this message translates to:
  /// **'View mode'**
  String get previewMode;

  /// No description provided for @historyFormatAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get historyFormatAll;

  /// No description provided for @historySelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String historySelectedCount(int count);

  /// No description provided for @historyMergeCount.
  ///
  /// In en, this message translates to:
  /// **'Merge {count} files'**
  String historyMergeCount(int count);

  /// No description provided for @historyDeleteOne.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String historyDeleteOne(String name);

  /// No description provided for @historySelectOne.
  ///
  /// In en, this message translates to:
  /// **'Select {name}'**
  String historySelectOne(String name);

  /// No description provided for @detailSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Select a result in the list to preview it.'**
  String get detailSelectHint;

  /// No description provided for @detailFileMissing.
  ///
  /// In en, this message translates to:
  /// **'The result file is no longer on this device.'**
  String get detailFileMissing;

  /// No description provided for @mergeOrderNumber.
  ///
  /// In en, this message translates to:
  /// **'Position {number}'**
  String mergeOrderNumber(int number);

  /// No description provided for @mergeDragTooltip.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder {name}'**
  String mergeDragTooltip(String name);

  /// No description provided for @settingsConversion.
  ///
  /// In en, this message translates to:
  /// **'Conversion'**
  String get settingsConversion;

  /// No description provided for @drawerProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get drawerProfile;

  /// No description provided for @drawerTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get drawerTerms;

  /// No description provided for @drawerClose.
  ///
  /// In en, this message translates to:
  /// **'Close menu'**
  String get drawerClose;

  /// No description provided for @aboutVersionPill.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersionPill(String version);

  /// No description provided for @aboutLicenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Apache-2.0 license'**
  String get aboutLicenseTitle;

  /// No description provided for @aboutLicenseSub.
  ///
  /// In en, this message translates to:
  /// **'Open source; name and logo excluded'**
  String get aboutLicenseSub;

  /// No description provided for @aboutContact.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get aboutContact;

  /// No description provided for @copiedValue.
  ///
  /// In en, this message translates to:
  /// **'{value} copied.'**
  String copiedValue(String value);

  /// No description provided for @faqAiQ.
  ///
  /// In en, this message translates to:
  /// **'Does DoMark use AI?'**
  String get faqAiQ;

  /// No description provided for @faqAiA.
  ///
  /// In en, this message translates to:
  /// **'No. Document reader libraries on your device do the conversion.'**
  String get faqAiA;

  /// No description provided for @faqFormatsQ.
  ///
  /// In en, this message translates to:
  /// **'Which formats are supported?'**
  String get faqFormatsQ;

  /// No description provided for @faqFormatsA.
  ///
  /// In en, this message translates to:
  /// **'DOCX, PPTX, XLSX, CSV, and PDFs with selectable text. The old .xls format is not supported.'**
  String get faqFormatsA;

  /// No description provided for @faqPdfQ.
  ///
  /// In en, this message translates to:
  /// **'Why was my PDF rejected?'**
  String get faqPdfQ;

  /// No description provided for @faqPdfA.
  ///
  /// In en, this message translates to:
  /// **'A scanned PDF has no text, and a locked PDF must be unlocked first in the app that made it. The size limit is 15 MB.'**
  String get faqPdfA;

  /// No description provided for @faqQuotaQ.
  ///
  /// In en, this message translates to:
  /// **'When does the quota reset?'**
  String get faqQuotaQ;

  /// No description provided for @faqQuotaA.
  ///
  /// In en, this message translates to:
  /// **'Every day at {time}. The limit is 5 files per day.'**
  String faqQuotaA(String time);

  /// No description provided for @faqMergeQ.
  ///
  /// In en, this message translates to:
  /// **'How do I merge files?'**
  String get faqMergeQ;

  /// No description provided for @faqMergeA.
  ///
  /// In en, this message translates to:
  /// **'Open History, press the merge button at the top right, select at least two results, then continue.'**
  String get faqMergeA;

  /// No description provided for @helpMore.
  ///
  /// In en, this message translates to:
  /// **'Still need help?'**
  String get helpMore;

  /// No description provided for @helpMoreBody.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp is for general questions. Send security reports by email.'**
  String get helpMoreBody;

  /// No description provided for @helpEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get helpEmail;

  /// No description provided for @helpWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get helpWhatsapp;

  /// No description provided for @legalDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft, not yet in effect.'**
  String get legalDraft;

  /// No description provided for @privacyDocsTitle.
  ///
  /// In en, this message translates to:
  /// **'Documents and conversion'**
  String get privacyDocsTitle;

  /// No description provided for @privacyDocsBody.
  ///
  /// In en, this message translates to:
  /// **'The document you choose is copied into app storage and converted on the device. It is not sent to a conversion service or processed by AI.'**
  String get privacyDocsBody;

  /// No description provided for @privacyBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Android backup'**
  String get privacyBackupTitle;

  /// No description provided for @privacyBackupBody.
  ///
  /// In en, this message translates to:
  /// **'Documents, results, and the history database are left out of Android backup, so they do not move to a new phone. Keep your own copy of results you want.'**
  String get privacyBackupBody;

  /// No description provided for @privacyDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Data on the device'**
  String get privacyDataTitle;

  /// No description provided for @privacyDataBody.
  ///
  /// In en, this message translates to:
  /// **'History, daily quota, profile, and conversion checkpoints. The database uses SQLCipher.'**
  String get privacyDataBody;

  /// No description provided for @privacyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage and deletion'**
  String get privacyDeleteTitle;

  /// No description provided for @privacyDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Deleting a History entry removes the record and its result file. Uninstalling removes app data.'**
  String get privacyDeleteBody;

  /// No description provided for @privacyAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts and permissions'**
  String get privacyAccountTitle;

  /// No description provided for @privacyAccountBody.
  ///
  /// In en, this message translates to:
  /// **'There is no account. The app asks for notification permission.'**
  String get privacyAccountBody;

  /// No description provided for @privacyContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get privacyContactTitle;

  /// No description provided for @termsServiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get termsServiceTitle;

  /// No description provided for @termsServiceBody.
  ///
  /// In en, this message translates to:
  /// **'DoMark converts DOCX, PPTX, XLSX, CSV, and text-based PDF to Markdown.'**
  String get termsServiceBody;

  /// No description provided for @termsResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get termsResultTitle;

  /// No description provided for @termsResultBody.
  ///
  /// In en, this message translates to:
  /// **'Check results before using or sharing them. Damaged, locked, or unsupported files may fail.'**
  String get termsResultBody;

  /// No description provided for @termsDocsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your documents'**
  String get termsDocsTitle;

  /// No description provided for @termsDocsBody.
  ///
  /// In en, this message translates to:
  /// **'You are responsible for having the right to process and share the document.'**
  String get termsDocsBody;

  /// No description provided for @termsLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage limits'**
  String get termsLimitTitle;

  /// No description provided for @termsLimitBody.
  ///
  /// In en, this message translates to:
  /// **'5 files per day, 15 MB per file, the same for everyone.'**
  String get termsLimitBody;

  /// No description provided for @termsLawTitle.
  ///
  /// In en, this message translates to:
  /// **'Liability and law'**
  String get termsLawTitle;

  /// No description provided for @termsLawBody.
  ///
  /// In en, this message translates to:
  /// **'Warranties, liability limits, and governing law have not been decided.'**
  String get termsLawBody;

  /// No description provided for @splashOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Everything runs on your device'**
  String get splashOnDevice;

  /// No description provided for @limitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to go'**
  String get limitsTitle;

  /// No description provided for @limitsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Everything runs on your phone, no account.'**
  String get limitsSubtitle;

  /// No description provided for @limitsFormats.
  ///
  /// In en, this message translates to:
  /// **'Convert 5 formats'**
  String get limitsFormats;

  /// No description provided for @limitsFormatsSub.
  ///
  /// In en, this message translates to:
  /// **'DOCX, PPTX, XLSX, CSV, text PDF'**
  String get limitsFormatsSub;

  /// No description provided for @limitsPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview and editor'**
  String get limitsPreview;

  /// No description provided for @limitsPreviewSub.
  ///
  /// In en, this message translates to:
  /// **'Read, copy, tidy up'**
  String get limitsPreviewSub;

  /// No description provided for @limitsMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge results'**
  String get limitsMerge;

  /// No description provided for @limitsMergeSub.
  ///
  /// In en, this message translates to:
  /// **'Combine several files'**
  String get limitsMergeSub;

  /// No description provided for @limitsPerDay.
  ///
  /// In en, this message translates to:
  /// **'files per day, max 15 MB per file'**
  String get limitsPerDay;

  /// No description provided for @limitsReset.
  ///
  /// In en, this message translates to:
  /// **'Resets at {time}.'**
  String limitsReset(String time);

  /// No description provided for @tourNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tourNext;

  /// No description provided for @onboardingMajorField.
  ///
  /// In en, this message translates to:
  /// **'Field or major'**
  String get onboardingMajorField;

  /// No description provided for @wikilinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Wikilinks for images'**
  String get wikilinkTitle;

  /// No description provided for @wikilinkSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Write images as ![[name]]'**
  String get wikilinkSubtitle;

  /// No description provided for @actionCancelConversion.
  ///
  /// In en, this message translates to:
  /// **'Cancel conversion'**
  String get actionCancelConversion;

  /// No description provided for @cancellingConversion.
  ///
  /// In en, this message translates to:
  /// **'Cancelling...'**
  String get cancellingConversion;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @progressPages.
  ///
  /// In en, this message translates to:
  /// **'page {count}'**
  String progressPages(String count);

  /// No description provided for @progressSlides.
  ///
  /// In en, this message translates to:
  /// **'slide {count}'**
  String progressSlides(String count);

  /// No description provided for @progressParagraphs.
  ///
  /// In en, this message translates to:
  /// **'paragraph {count}'**
  String progressParagraphs(String count);

  /// No description provided for @progressSheets.
  ///
  /// In en, this message translates to:
  /// **'sheet {count}'**
  String progressSheets(String count);

  /// No description provided for @historyDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all history'**
  String get historyDeleteAll;

  /// No description provided for @historyDeleteAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all history?'**
  String get historyDeleteAllTitle;

  /// No description provided for @historyDeleteAllMessage.
  ///
  /// In en, this message translates to:
  /// **'Every history entry and its converted file will be deleted. This cannot be undone.'**
  String get historyDeleteAllMessage;

  /// No description provided for @historyDeletedCount.
  ///
  /// In en, this message translates to:
  /// **'History entries deleted: {count}'**
  String historyDeletedCount(int count);

  /// No description provided for @settingsData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsData;

  /// No description provided for @settingsHelpAndData.
  ///
  /// In en, this message translates to:
  /// **'Help and data'**
  String get settingsHelpAndData;

  /// No description provided for @profileEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profileEdit;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved.'**
  String get profileSaved;

  /// No description provided for @profileSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the profile.'**
  String get profileSaveFailed;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
