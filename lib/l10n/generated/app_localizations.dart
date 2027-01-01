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

  /// No description provided for @guestQuotaLabel.
  ///
  /// In en, this message translates to:
  /// **'Without an account'**
  String get guestQuotaLabel;

  /// No description provided for @guestQuotaNote.
  ///
  /// In en, this message translates to:
  /// **'Sign in for 5 files per day. Max {mb} MB per file.'**
  String guestQuotaNote(int mb);

  /// No description provided for @stTrialTitle.
  ///
  /// In en, this message translates to:
  /// **'Free trial used'**
  String get stTrialTitle;

  /// No description provided for @confirmGuestNote.
  ///
  /// In en, this message translates to:
  /// **'Without an account: {remaining} of {limit} conversion left.'**
  String confirmGuestNote(int remaining, int limit);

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
  /// **'Resets at {time}. Max {mb} MB per file.'**
  String homeResetNote(String time, int mb);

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
  /// **'This file is larger than {mb} MB. Choose a smaller file. Your quota is unchanged.'**
  String confirmTooLargeNote(int mb);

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
  /// **'A scanned PDF has no text, and a locked PDF must be unlocked first in the app that made it. The size limit depends on your plan: 15 MB free, 25 MB Plus, 35 MB Pro.'**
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
  /// **'Conversion runs on your phone.'**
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
  /// **'files per day with a free account, max 15 MB per file. Without an account: 1 conversion.'**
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

  /// No description provided for @legalEffective.
  ///
  /// In en, this message translates to:
  /// **'Effective from {date}.'**
  String legalEffective(String date);

  /// No description provided for @legalEffectiveOnPublication.
  ///
  /// In en, this message translates to:
  /// **'Effective from the date of publication.'**
  String get legalEffectiveOnPublication;

  /// No description provided for @bootErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'DoMark can\'t be opened'**
  String get bootErrorTitle;

  /// No description provided for @bootErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Encrypted storage could not be opened.\n{error}'**
  String bootErrorBody(Object error);

  /// No description provided for @actionTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get actionTryAgain;

  /// No description provided for @errEngineUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the conversion engine.'**
  String get errEngineUnreachable;

  /// No description provided for @errEngineNotReady.
  ///
  /// In en, this message translates to:
  /// **'The conversion engine is not ready yet.'**
  String get errEngineNotReady;

  /// No description provided for @errResultUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The conversion result can\'t be read.'**
  String get errResultUnreadable;

  /// No description provided for @errConversionFailed.
  ///
  /// In en, this message translates to:
  /// **'Conversion failed.'**
  String get errConversionFailed;

  /// No description provided for @errResultEmpty.
  ///
  /// In en, this message translates to:
  /// **'The conversion result is empty.'**
  String get errResultEmpty;

  /// No description provided for @errResultNoText.
  ///
  /// In en, this message translates to:
  /// **'The conversion result contains no text.'**
  String get errResultNoText;

  /// No description provided for @errResultInvalid.
  ///
  /// In en, this message translates to:
  /// **'The resulting document is not valid, so the conversion was cancelled.'**
  String get errResultInvalid;

  /// No description provided for @errFileNotFound.
  ///
  /// In en, this message translates to:
  /// **'File not found.'**
  String get errFileNotFound;

  /// No description provided for @errPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'The file cannot be read (permission denied).'**
  String get errPermissionDenied;

  /// No description provided for @errCorruptDocument.
  ///
  /// In en, this message translates to:
  /// **'The file cannot be read. It may be damaged or not a valid format.'**
  String get errCorruptDocument;

  /// No description provided for @errPasswordProtected.
  ///
  /// In en, this message translates to:
  /// **'The file is locked with a password.'**
  String get errPasswordProtected;

  /// No description provided for @errEncryptedPdf.
  ///
  /// In en, this message translates to:
  /// **'This PDF file is encrypted.'**
  String get errEncryptedPdf;

  /// No description provided for @errUnsupportedFormat.
  ///
  /// In en, this message translates to:
  /// **'This file format is not supported yet.'**
  String get errUnsupportedFormat;

  /// No description provided for @errLegacyXls.
  ///
  /// In en, this message translates to:
  /// **'The .xls format (Excel 97-2003) is not supported yet. Save it as .xlsx and try again.'**
  String get errLegacyXls;

  /// No description provided for @errEmptyDocument.
  ///
  /// In en, this message translates to:
  /// **'This document is empty; there is nothing to convert.'**
  String get errEmptyDocument;

  /// No description provided for @errTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The file is too large to process.'**
  String get errTooLarge;

  /// No description provided for @errWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'The conversion result could not be saved.'**
  String get errWriteFailed;

  /// No description provided for @errResumeRejected.
  ///
  /// In en, this message translates to:
  /// **'The unfinished job does not match this document, so the conversion started over.'**
  String get errResumeRejected;

  /// No description provided for @errCancelled.
  ///
  /// In en, this message translates to:
  /// **'Conversion cancelled.'**
  String get errCancelled;

  /// No description provided for @errInternal.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong inside the app.'**
  String get errInternal;

  /// No description provided for @errPrepareFile.
  ///
  /// In en, this message translates to:
  /// **'Can\'t prepare the file: {error}'**
  String errPrepareFile(Object error);

  /// No description provided for @errCheckFile.
  ///
  /// In en, this message translates to:
  /// **'Can\'t check the file: {error}'**
  String errCheckFile(Object error);

  /// No description provided for @errCheckQuota.
  ///
  /// In en, this message translates to:
  /// **'Can\'t check the quota: {error}'**
  String errCheckQuota(Object error);

  /// No description provided for @errDoneButUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The conversion finished, but the result cannot be read.'**
  String get errDoneButUnreadable;

  /// No description provided for @errQuotaRecordFailed.
  ///
  /// In en, this message translates to:
  /// **'The document is ready, but recording the quota failed: {error}'**
  String errQuotaRecordFailed(Object error);

  /// No description provided for @errCheckpointCleanupFailed.
  ///
  /// In en, this message translates to:
  /// **'The document is ready, but cleaning up the checkpoint failed: {error}'**
  String errCheckpointCleanupFailed(Object error);

  /// No description provided for @errResultNotReadable.
  ///
  /// In en, this message translates to:
  /// **'The conversion result could not be read.'**
  String get errResultNotReadable;

  /// No description provided for @errReadyQuotaFailed.
  ///
  /// In en, this message translates to:
  /// **'The result is ready, but recording the quota failed: {error}'**
  String errReadyQuotaFailed(Object error);

  /// No description provided for @errReadyHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'The result is ready, but it was not added to History.'**
  String get errReadyHistoryFailed;

  /// No description provided for @batchDoneNotice.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} files converted.'**
  String batchDoneNotice(Object done, Object total);

  /// No description provided for @notifDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Conversion finished'**
  String get notifDoneTitle;

  /// No description provided for @notifDoneBody.
  ///
  /// In en, this message translates to:
  /// **'{name} is now Markdown.'**
  String notifDoneBody(Object name);

  /// No description provided for @errHistorySaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The document is ready, but it could not be saved to History: {error}'**
  String errHistorySaveFailed(Object error);

  /// No description provided for @mergeErrSelectTwo.
  ///
  /// In en, this message translates to:
  /// **'Select at least two results that are still available.'**
  String get mergeErrSelectTwo;

  /// No description provided for @mergeErrSourceCount.
  ///
  /// In en, this message translates to:
  /// **'The number of sources in the merged result does not match your selection.'**
  String get mergeErrSourceCount;

  /// No description provided for @mergeErrUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The merged result cannot be read for validation yet.'**
  String get mergeErrUnreadable;

  /// No description provided for @mergeErrAssets.
  ///
  /// In en, this message translates to:
  /// **'The asset list of the merged result is inconsistent.'**
  String get mergeErrAssets;

  /// No description provided for @keyErrResponse.
  ///
  /// In en, this message translates to:
  /// **'The Android Keystore response is not valid.'**
  String get keyErrResponse;

  /// No description provided for @keyErrEmpty.
  ///
  /// In en, this message translates to:
  /// **'The key is empty.'**
  String get keyErrEmpty;

  /// No description provided for @keyErrOpen.
  ///
  /// In en, this message translates to:
  /// **'The database key could not be opened from Android Keystore: {code}'**
  String keyErrOpen(Object code);

  /// No description provided for @keyErrEnvelope.
  ///
  /// In en, this message translates to:
  /// **'The database key envelope is damaged.'**
  String get keyErrEnvelope;

  /// No description provided for @keyErrFormat.
  ///
  /// In en, this message translates to:
  /// **'The database key has an invalid format.'**
  String get keyErrFormat;

  /// No description provided for @keyErrMissing.
  ///
  /// In en, this message translates to:
  /// **'An encrypted database was found, but its recovery key is missing. The database was not changed.'**
  String get keyErrMissing;

  /// No description provided for @keyErrLegacy.
  ///
  /// In en, this message translates to:
  /// **'The old database key is damaged; your data was not changed.'**
  String get keyErrLegacy;

  /// No description provided for @keyErrVersion.
  ///
  /// In en, this message translates to:
  /// **'This envelope version is not supported.'**
  String get keyErrVersion;

  /// No description provided for @keyErrEnvelopeUnsupported.
  ///
  /// In en, this message translates to:
  /// **'The database key envelope is damaged or not supported.'**
  String get keyErrEnvelopeUnsupported;

  /// No description provided for @nameErrorEmpty.
  ///
  /// In en, this message translates to:
  /// **'Name cannot be empty.'**
  String get nameErrorEmpty;

  /// No description provided for @nameErrorShort.
  ///
  /// In en, this message translates to:
  /// **'Name must be at least 2 characters.'**
  String get nameErrorShort;

  /// No description provided for @nameErrorLong.
  ///
  /// In en, this message translates to:
  /// **'Name can be at most 60 characters.'**
  String get nameErrorLong;

  /// No description provided for @roleErrorMissing.
  ///
  /// In en, this message translates to:
  /// **'Choose a role first.'**
  String get roleErrorMissing;

  /// No description provided for @warnImagesMissing.
  ///
  /// In en, this message translates to:
  /// **'{detected} images detected, only {extracted} extracted. {missing} images were not saved.'**
  String warnImagesMissing(Object detected, Object extracted, Object missing);

  /// No description provided for @warnImageReference.
  ///
  /// In en, this message translates to:
  /// **'Image \"{name}\" is referenced in the Markdown but is not among the extracted images.'**
  String warnImageReference(Object name);

  /// No description provided for @warnTableColumns.
  ///
  /// In en, this message translates to:
  /// **'The table starting at line {line} has {bad} rows with the wrong number of columns ({expected} columns).'**
  String warnTableColumns(Object line, Object bad, Object expected);

  /// No description provided for @warnBoldMarkers.
  ///
  /// In en, this message translates to:
  /// **'Odd number of bold markers (**): one is not closed.'**
  String get warnBoldMarkers;

  /// No description provided for @warnItalicMarkers.
  ///
  /// In en, this message translates to:
  /// **'Odd number of italic markers (*): one is not closed.'**
  String get warnItalicMarkers;

  /// No description provided for @warnCodeBlock.
  ///
  /// In en, this message translates to:
  /// **'A code block (```) is not closed.'**
  String get warnCodeBlock;

  /// No description provided for @warnImagePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'An internal image placeholder was not replaced in the output.'**
  String get warnImagePlaceholder;

  /// No description provided for @stageOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening document'**
  String get stageOpening;

  /// No description provided for @stageReading.
  ///
  /// In en, this message translates to:
  /// **'Reading content'**
  String get stageReading;

  /// No description provided for @stageImages.
  ///
  /// In en, this message translates to:
  /// **'Extracting images'**
  String get stageImages;

  /// No description provided for @stageWriting.
  ///
  /// In en, this message translates to:
  /// **'Building Markdown'**
  String get stageWriting;

  /// No description provided for @stageSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving result'**
  String get stageSaving;

  /// No description provided for @stageDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get stageDone;

  /// No description provided for @stageWorking.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get stageWorking;

  /// No description provided for @progressPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% done - {stage}'**
  String progressPercent(Object percent, Object stage);

  /// No description provided for @errSheetReplyEmpty.
  ///
  /// In en, this message translates to:
  /// **'The sheet check returned nothing.'**
  String get errSheetReplyEmpty;

  /// No description provided for @errReplyUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unrecognized reply.'**
  String get errReplyUnknown;

  /// No description provided for @errSheetListMissing.
  ///
  /// In en, this message translates to:
  /// **'The sheet list is not available.'**
  String get errSheetListMissing;

  /// No description provided for @mergeErrTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter a title for the merged file.'**
  String get mergeErrTitle;

  /// No description provided for @mergeErrFileMissing.
  ///
  /// In en, this message translates to:
  /// **'One of the result files is no longer on this device.'**
  String get mergeErrFileMissing;

  /// No description provided for @errOutsideStorage.
  ///
  /// In en, this message translates to:
  /// **'The result file is outside app storage.'**
  String get errOutsideStorage;

  /// No description provided for @mergeErrDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Your selection contains the same result file more than once.'**
  String get mergeErrDuplicate;

  /// No description provided for @mergeErrFormat.
  ///
  /// In en, this message translates to:
  /// **'One of the result formats cannot be merged yet.'**
  String get mergeErrFormat;

  /// No description provided for @mergeErrNoMarkdown.
  ///
  /// In en, this message translates to:
  /// **'One of the archives has no Markdown file.'**
  String get mergeErrNoMarkdown;

  /// No description provided for @mergeErrTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The merged result is too large to validate.'**
  String get mergeErrTooLarge;

  /// No description provided for @mergeErrBadMarkdown.
  ///
  /// In en, this message translates to:
  /// **'One of the results contains Markdown that cannot be read.'**
  String get mergeErrBadMarkdown;

  /// No description provided for @mergeErrCorrupt.
  ///
  /// In en, this message translates to:
  /// **'One of the result archives is damaged or has ambiguous assets.'**
  String get mergeErrCorrupt;

  /// No description provided for @mergeErrWrite.
  ///
  /// In en, this message translates to:
  /// **'The merged file could not be saved. Try again.'**
  String get mergeErrWrite;

  /// No description provided for @mergeErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'The results could not be merged. Try again.'**
  String get mergeErrGeneric;

  /// No description provided for @mergeErrNotReady.
  ///
  /// In en, this message translates to:
  /// **'Merging is not ready yet. Try again in a moment.'**
  String get mergeErrNotReady;

  /// No description provided for @errResultFileGone.
  ///
  /// In en, this message translates to:
  /// **'The result file is no longer on this device.'**
  String get errResultFileGone;

  /// No description provided for @saveErrFormat.
  ///
  /// In en, this message translates to:
  /// **'The editor does not support this result format yet.'**
  String get saveErrFormat;

  /// No description provided for @saveErrNoMarkdown.
  ///
  /// In en, this message translates to:
  /// **'The result archive has no Markdown file.'**
  String get saveErrNoMarkdown;

  /// No description provided for @saveErrTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The Markdown is too large to save.'**
  String get saveErrTooLarge;

  /// No description provided for @saveErrCorrupt.
  ///
  /// In en, this message translates to:
  /// **'The result archive is damaged and cannot be updated.'**
  String get saveErrCorrupt;

  /// No description provided for @saveErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'Your changes could not be saved. Try again.'**
  String get saveErrGeneric;

  /// No description provided for @saveErrNotReady.
  ///
  /// In en, this message translates to:
  /// **'Storage is not ready yet. Try again in a moment.'**
  String get saveErrNotReady;

  /// No description provided for @readErrNotFound.
  ///
  /// In en, this message translates to:
  /// **'The result file is no longer on this phone. Convert the document again.'**
  String get readErrNotFound;

  /// No description provided for @readErrOutside.
  ///
  /// In en, this message translates to:
  /// **'This result file is outside app storage, so the app cannot read it. Convert the document again.'**
  String get readErrOutside;

  /// No description provided for @copyTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Too large to copy. Share the file instead.'**
  String get copyTooLarge;

  /// No description provided for @readErrTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The Markdown is too large to show here. Share the file instead.'**
  String get readErrTooLarge;

  /// No description provided for @readErrType.
  ///
  /// In en, this message translates to:
  /// **'The app can\'t read this result type yet. Share the file directly instead.'**
  String get readErrType;

  /// No description provided for @readErrNoMarkdown.
  ///
  /// In en, this message translates to:
  /// **'The result archive has no Markdown file, so there is no text to copy. Share the .zip file instead.'**
  String get readErrNoMarkdown;

  /// No description provided for @readErrCorrupt.
  ///
  /// In en, this message translates to:
  /// **'The result archive is damaged or unreadable. Convert the document again.'**
  String get readErrCorrupt;

  /// No description provided for @readErrNoPath.
  ///
  /// In en, this message translates to:
  /// **'The result file location is unknown, so it can\'t be opened. Convert the document again.'**
  String get readErrNoPath;

  /// No description provided for @readErrUnknown.
  ///
  /// In en, this message translates to:
  /// **'There is a problem with the result file and the cause is unknown. Reload it, or share the file instead.'**
  String get readErrUnknown;

  /// No description provided for @readErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'There is a problem with the result file. Share the file instead.'**
  String get readErrGeneric;

  /// No description provided for @readErrNotReady.
  ///
  /// In en, this message translates to:
  /// **'The app can\'t read the result file yet. Try again in a moment.'**
  String get readErrNotReady;

  /// No description provided for @resumePartial.
  ///
  /// In en, this message translates to:
  /// **'partly processed'**
  String get resumePartial;

  /// No description provided for @pickCancelled.
  ///
  /// In en, this message translates to:
  /// **'File selection cancelled.'**
  String get pickCancelled;

  /// No description provided for @pickBusy.
  ///
  /// In en, this message translates to:
  /// **'A file picker is already open.'**
  String get pickBusy;

  /// No description provided for @pickNotReady.
  ///
  /// In en, this message translates to:
  /// **'The app is not ready to pick a file yet.'**
  String get pickNotReady;

  /// No description provided for @previewUnsupported.
  ///
  /// In en, this message translates to:
  /// **'A preview cannot be created for this file.'**
  String get previewUnsupported;

  /// No description provided for @pickUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The file can\'t be read. Try another file.'**
  String get pickUnreadable;

  /// No description provided for @pickFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the file picker.'**
  String get pickFailed;

  /// No description provided for @pickChannelMissing.
  ///
  /// In en, this message translates to:
  /// **'The file import channel is not registered on the native side.'**
  String get pickChannelMissing;

  /// No description provided for @pickNoResult.
  ///
  /// In en, this message translates to:
  /// **'The system did not return a result.'**
  String get pickNoResult;

  /// No description provided for @pickInvalid.
  ///
  /// In en, this message translates to:
  /// **'The import data is not valid.'**
  String get pickInvalid;

  /// No description provided for @pickNoPath.
  ///
  /// In en, this message translates to:
  /// **'The system did not return a readable file path.'**
  String get pickNoPath;

  /// No description provided for @thumbEmpty.
  ///
  /// In en, this message translates to:
  /// **'The thumbnail is empty.'**
  String get thumbEmpty;

  /// No description provided for @thumbNoImage.
  ///
  /// In en, this message translates to:
  /// **'The thumbnail contains no image data.'**
  String get thumbNoImage;

  /// No description provided for @previewFailed.
  ///
  /// In en, this message translates to:
  /// **'The preview could not be created.'**
  String get previewFailed;

  /// No description provided for @thumbChannelMissing.
  ///
  /// In en, this message translates to:
  /// **'The thumbnail channel is not registered.'**
  String get thumbChannelMissing;

  /// No description provided for @shareErrNoPath.
  ///
  /// In en, this message translates to:
  /// **'The result file location is unknown.'**
  String get shareErrNoPath;

  /// No description provided for @shareErrGone.
  ///
  /// In en, this message translates to:
  /// **'The result file no longer exists. Convert the document again.'**
  String get shareErrGone;

  /// No description provided for @shareErrForbidden.
  ///
  /// In en, this message translates to:
  /// **'This result file cannot be shared outside the app.'**
  String get shareErrForbidden;

  /// No description provided for @shareErrPrepare.
  ///
  /// In en, this message translates to:
  /// **'The result file could not be prepared for sharing.'**
  String get shareErrPrepare;

  /// No description provided for @shareErrNoApp.
  ///
  /// In en, this message translates to:
  /// **'No app on this phone can open a .zip file. Install a file manager or archive app first.'**
  String get shareErrNoApp;

  /// No description provided for @appNotReady.
  ///
  /// In en, this message translates to:
  /// **'The app is not ready. Try again in a moment.'**
  String get appNotReady;

  /// No description provided for @shareErrNotReady.
  ///
  /// In en, this message translates to:
  /// **'Sharing is not ready in this app.'**
  String get shareErrNotReady;

  /// No description provided for @shareErrMenu.
  ///
  /// In en, this message translates to:
  /// **'Can\'t open the share menu.'**
  String get shareErrMenu;

  /// No description provided for @editorLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The document content could not be loaded.'**
  String get editorLoadFailed;

  /// No description provided for @editorSavedNoSummary.
  ///
  /// In en, this message translates to:
  /// **'Saved, but the History summary was not updated'**
  String get editorSavedNoSummary;

  /// No description provided for @editorSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Your changes could not be saved'**
  String get editorSaveFailed;

  /// No description provided for @editorSaveFailedSentence.
  ///
  /// In en, this message translates to:
  /// **'Your changes could not be saved.'**
  String get editorSaveFailedSentence;

  /// No description provided for @editorLinkText.
  ///
  /// In en, this message translates to:
  /// **'link text'**
  String get editorLinkText;

  /// No description provided for @editorTableTemplate.
  ///
  /// In en, this message translates to:
  /// **'\n| Column 1 | Column 2 |\n| --- | --- |\n| Cell | Cell |\n'**
  String get editorTableTemplate;

  /// No description provided for @detailNoPath.
  ///
  /// In en, this message translates to:
  /// **'This entry is still here, but the result file location is unknown. Convert the document again.'**
  String get detailNoPath;

  /// No description provided for @detailEmptyContent.
  ///
  /// In en, this message translates to:
  /// **'The result file was read but it is empty, so there is no text to copy.'**
  String get detailEmptyContent;

  /// No description provided for @historyTodayAt.
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String historyTodayAt(Object time);

  /// No description provided for @historyYesterdayAt.
  ///
  /// In en, this message translates to:
  /// **'Yesterday, {time}'**
  String historyYesterdayAt(Object time);

  /// No description provided for @mergeDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Merged documents'**
  String get mergeDefaultTitle;

  /// No description provided for @mergeTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a title for the result.'**
  String get mergeTitleRequired;

  /// No description provided for @mergeProcessFailed.
  ///
  /// In en, this message translates to:
  /// **'The result could not be processed. Please try again.'**
  String get mergeProcessFailed;

  /// No description provided for @mergeHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'The merged file was created, but it could not be added to History.'**
  String get mergeHistoryFailed;

  /// No description provided for @historyLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load history'**
  String get historyLoadFailed;

  /// No description provided for @progressSemantics.
  ///
  /// In en, this message translates to:
  /// **'Conversion progress'**
  String get progressSemantics;

  /// No description provided for @resumeUnitPage.
  ///
  /// In en, this message translates to:
  /// **'page {index} of {total}'**
  String resumeUnitPage(Object index, Object total);

  /// No description provided for @resumeUnitSlide.
  ///
  /// In en, this message translates to:
  /// **'slide {index} of {total}'**
  String resumeUnitSlide(Object index, Object total);

  /// No description provided for @resumeUnitParagraph.
  ///
  /// In en, this message translates to:
  /// **'paragraph {index} of {total}'**
  String resumeUnitParagraph(Object index, Object total);

  /// No description provided for @resumeUnitSection.
  ///
  /// In en, this message translates to:
  /// **'section {index} of {total}'**
  String resumeUnitSection(Object index, Object total);

  /// No description provided for @monthShortNames.
  ///
  /// In en, this message translates to:
  /// **'Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec'**
  String get monthShortNames;

  /// No description provided for @quotaBatchSegments.
  ///
  /// In en, this message translates to:
  /// **'This conversion uses {used} of {limit} daily files'**
  String quotaBatchSegments(int used, int limit);

  /// No description provided for @editorSavingMsg.
  ///
  /// In en, this message translates to:
  /// **'Saving changes'**
  String get editorSavingMsg;

  /// No description provided for @editorSavedMsg.
  ///
  /// In en, this message translates to:
  /// **'All changes saved'**
  String get editorSavedMsg;

  /// No description provided for @fallbackFileName.
  ///
  /// In en, this message translates to:
  /// **'document'**
  String get fallbackFileName;

  /// No description provided for @pickNoApp.
  ///
  /// In en, this message translates to:
  /// **'No file manager app is available on this device.'**
  String get pickNoApp;

  /// No description provided for @accSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get accSignIn;

  /// No description provided for @accSignUp.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get accSignUp;

  /// No description provided for @accSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accSignOut;

  /// No description provided for @accEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get accEmail;

  /// No description provided for @accPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get accPassword;

  /// No description provided for @accName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get accName;

  /// No description provided for @accCode.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get accCode;

  /// No description provided for @accNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get accNewPassword;

  /// No description provided for @accCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get accCurrentPassword;

  /// No description provided for @accNewEmail.
  ///
  /// In en, this message translates to:
  /// **'New email'**
  String get accNewEmail;

  /// No description provided for @accPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get accPasswordHint;

  /// No description provided for @accConsent.
  ///
  /// In en, this message translates to:
  /// **'I agree to the Terms of Service and Privacy Policy'**
  String get accConsent;

  /// No description provided for @accReadTerms.
  ///
  /// In en, this message translates to:
  /// **'Read the Terms'**
  String get accReadTerms;

  /// No description provided for @accReadPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Read the Privacy Policy'**
  String get accReadPrivacy;

  /// No description provided for @accNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account yet? Create one'**
  String get accNoAccount;

  /// No description provided for @accForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get accForgot;

  /// No description provided for @accVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get accVerifyTitle;

  /// No description provided for @accVerifyBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a code to {email}. It is valid for 10 minutes.'**
  String accVerifyBody(String email);

  /// No description provided for @accVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get accVerify;

  /// No description provided for @accResend.
  ///
  /// In en, this message translates to:
  /// **'Send the code again'**
  String get accResend;

  /// No description provided for @accCodeSent.
  ///
  /// In en, this message translates to:
  /// **'Code sent.'**
  String get accCodeSent;

  /// No description provided for @accForgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get accForgotTitle;

  /// No description provided for @accForgotBody.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we will send a reset code.'**
  String get accForgotBody;

  /// No description provided for @accSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get accSendCode;

  /// No description provided for @accContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get accContinue;

  /// No description provided for @accSavePassword.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get accSavePassword;

  /// No description provided for @accPasswordSaved.
  ///
  /// In en, this message translates to:
  /// **'Password saved. Sign in with the new password.'**
  String get accPasswordSaved;

  /// No description provided for @accTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accTitle;

  /// No description provided for @accGuest.
  ///
  /// In en, this message translates to:
  /// **'You are not signed in'**
  String get accGuest;

  /// No description provided for @accGuestBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in for 5 files per day and to keep your activity.'**
  String get accGuestBody;

  /// No description provided for @accEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get accEditProfile;

  /// No description provided for @accChangeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get accChangeEmail;

  /// No description provided for @accChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get accChangePassword;

  /// No description provided for @accDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices and sessions'**
  String get accDevices;

  /// No description provided for @accThisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get accThisDevice;

  /// No description provided for @accOtherDevice.
  ///
  /// In en, this message translates to:
  /// **'Other device'**
  String get accOtherDevice;

  /// No description provided for @accRevoke.
  ///
  /// In en, this message translates to:
  /// **'Sign out this device'**
  String get accRevoke;

  /// No description provided for @accDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accDelete;

  /// No description provided for @accDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This removes your account and synced activity and cancels an active subscription. Files and history on this device stay. It cannot be undone.'**
  String get accDeleteBody;

  /// No description provided for @accDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get accDeleteConfirm;

  /// No description provided for @accDeleted.
  ///
  /// In en, this message translates to:
  /// **'Account deleted.'**
  String get accDeleted;

  /// No description provided for @accSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get accSaved;

  /// No description provided for @accEmailChanged.
  ///
  /// In en, this message translates to:
  /// **'Email changed.'**
  String get accEmailChanged;

  /// No description provided for @actTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get actTitle;

  /// No description provided for @actChars.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get actChars;

  /// No description provided for @actFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get actFiles;

  /// No description provided for @actStreak.
  ///
  /// In en, this message translates to:
  /// **'Day streak'**
  String get actStreak;

  /// No description provided for @actFormats.
  ///
  /// In en, this message translates to:
  /// **'By format'**
  String get actFormats;

  /// No description provided for @actEmpty.
  ///
  /// In en, this message translates to:
  /// **'No conversions yet.'**
  String get actEmpty;

  /// No description provided for @actDay.
  ///
  /// In en, this message translates to:
  /// **'{day}: {chars} characters'**
  String actDay(String day, String chars);

  /// No description provided for @actHeatmapLabel.
  ///
  /// In en, this message translates to:
  /// **'Characters converted per day, last {weeks} weeks'**
  String actHeatmapLabel(String weeks);

  /// No description provided for @planTitle.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get planTitle;

  /// No description provided for @planCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current plan'**
  String get planCurrent;

  /// No description provided for @planGuest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get planGuest;

  /// No description provided for @planFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get planFree;

  /// No description provided for @planPlus.
  ///
  /// In en, this message translates to:
  /// **'Plus'**
  String get planPlus;

  /// No description provided for @planPro.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get planPro;

  /// No description provided for @planRemaining.
  ///
  /// In en, this message translates to:
  /// **'{remaining} of {limit} files left today'**
  String planRemaining(String remaining, String limit);

  /// No description provided for @planUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited files per day'**
  String get planUnlimited;

  /// No description provided for @planLimits.
  ///
  /// In en, this message translates to:
  /// **'{files} files per day, up to {mb} MB each'**
  String planLimits(String files, String mb);

  /// No description provided for @planLimitsUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited files, up to {mb} MB each'**
  String planLimitsUnlimited(String mb);

  /// No description provided for @planPrice.
  ///
  /// In en, this message translates to:
  /// **'USD {price} per month'**
  String planPrice(String price);

  /// No description provided for @planChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose {plan}'**
  String planChoose(String plan);

  /// No description provided for @checkoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get checkoutTitle;

  /// No description provided for @checkoutNote.
  ///
  /// In en, this message translates to:
  /// **'Billed monthly by PayPal. No trial. You can cancel at any time; access stays until the end of the paid period.'**
  String get checkoutNote;

  /// No description provided for @checkoutSandbox.
  ///
  /// In en, this message translates to:
  /// **'Test mode: no real money is charged.'**
  String get checkoutSandbox;

  /// No description provided for @checkoutPay.
  ///
  /// In en, this message translates to:
  /// **'Continue to PayPal'**
  String get checkoutPay;

  /// No description provided for @payProcessing.
  ///
  /// In en, this message translates to:
  /// **'Checking your payment...'**
  String get payProcessing;

  /// No description provided for @paySuccess.
  ///
  /// In en, this message translates to:
  /// **'Subscription active'**
  String get paySuccess;

  /// No description provided for @paySuccessBody.
  ///
  /// In en, this message translates to:
  /// **'Thank you. Your new limits apply now.'**
  String get paySuccessBody;

  /// No description provided for @payPending.
  ///
  /// In en, this message translates to:
  /// **'Payment not confirmed yet'**
  String get payPending;

  /// No description provided for @payPendingBody.
  ///
  /// In en, this message translates to:
  /// **'PayPal has not confirmed it. Nothing changes until it does.'**
  String get payPendingBody;

  /// No description provided for @payCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get payCheckAgain;

  /// No description provided for @payCanceled.
  ///
  /// In en, this message translates to:
  /// **'Payment canceled'**
  String get payCanceled;

  /// No description provided for @payCanceledBody.
  ///
  /// In en, this message translates to:
  /// **'You were not charged.'**
  String get payCanceledBody;

  /// No description provided for @payFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment failed'**
  String get payFailed;

  /// No description provided for @payFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Try again, or check your PayPal account.'**
  String get payFailedBody;

  /// No description provided for @subManage.
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get subManage;

  /// No description provided for @subRenews.
  ///
  /// In en, this message translates to:
  /// **'Renews on {date}'**
  String subRenews(String date);

  /// No description provided for @subEnds.
  ///
  /// In en, this message translates to:
  /// **'Access ends on {date}'**
  String subEnds(String date);

  /// No description provided for @subCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel subscription'**
  String get subCancel;

  /// No description provided for @subCancelAsk.
  ///
  /// In en, this message translates to:
  /// **'Cancel the subscription?'**
  String get subCancelAsk;

  /// No description provided for @subCancelBody.
  ///
  /// In en, this message translates to:
  /// **'No further charges. Access stays until the paid period ends.'**
  String get subCancelBody;

  /// No description provided for @subKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep subscription'**
  String get subKeep;

  /// No description provided for @subHistory.
  ///
  /// In en, this message translates to:
  /// **'Payment history'**
  String get subHistory;

  /// No description provided for @subNoPayments.
  ///
  /// In en, this message translates to:
  /// **'No payments yet.'**
  String get subNoPayments;

  /// No description provided for @subPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get subPaid;

  /// No description provided for @subFailedRow.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get subFailedRow;

  /// No description provided for @stQuotaTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily quota used up'**
  String get stQuotaTitle;

  /// No description provided for @stSeePlans.
  ///
  /// In en, this message translates to:
  /// **'See plans'**
  String get stSeePlans;

  /// No description provided for @stExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Session expired'**
  String get stExpiredTitle;

  /// No description provided for @stExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to continue with your account.'**
  String get stExpiredBody;

  /// No description provided for @stOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'No internet'**
  String get stOfflineTitle;

  /// No description provided for @stOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Accounts and subscriptions need a connection. Converting works offline.'**
  String get stOfflineBody;

  /// No description provided for @stRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get stRetry;

  /// No description provided for @errAccCredentials.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password.'**
  String get errAccCredentials;

  /// No description provided for @errAccCode.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired.'**
  String get errAccCode;

  /// No description provided for @errAccTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a minute and try again.'**
  String get errAccTooMany;

  /// No description provided for @errAccEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get errAccEmail;

  /// No description provided for @errAccPassword.
  ///
  /// In en, this message translates to:
  /// **'The password needs at least 8 characters.'**
  String get errAccPassword;

  /// No description provided for @errAccConsent.
  ///
  /// In en, this message translates to:
  /// **'Agree to the Terms and Privacy Policy to continue.'**
  String get errAccConsent;

  /// No description provided for @errAccRequired.
  ///
  /// In en, this message translates to:
  /// **'Fill in every field.'**
  String get errAccRequired;

  /// No description provided for @errAccGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get errAccGeneric;

  /// No description provided for @quotaMsgLogin.
  ///
  /// In en, this message translates to:
  /// **'Your free trial conversion is used. Sign in to keep converting.'**
  String get quotaMsgLogin;

  /// No description provided for @homeQuotaUnlimited.
  ///
  /// In en, this message translates to:
  /// **'unlimited files'**
  String get homeQuotaUnlimited;

  /// No description provided for @loadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loadingLabel;

  /// No description provided for @accGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get accGoogle;

  /// No description provided for @accOr.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get accOr;

  /// No description provided for @accGoogleConsent.
  ///
  /// In en, this message translates to:
  /// **'By continuing with Google you agree to the Terms of Service and the Privacy Policy.'**
  String get accGoogleConsent;

  /// No description provided for @accDeleteGoogle.
  ///
  /// In en, this message translates to:
  /// **'Confirm with Google and delete'**
  String get accDeleteGoogle;

  /// No description provided for @errAccGoogle.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in with Google. Try again.'**
  String get errAccGoogle;

  /// No description provided for @errAccGoogleLink.
  ///
  /// In en, this message translates to:
  /// **'This email already has an account that was not verified. Use your password, or reset it.'**
  String get errAccGoogleLink;

  /// No description provided for @errAccGoogleOther.
  ///
  /// In en, this message translates to:
  /// **'Choose the Google account that has the same email as this account.'**
  String get errAccGoogleOther;

  /// No description provided for @offerTitle.
  ///
  /// In en, this message translates to:
  /// **'Need more?'**
  String get offerTitle;

  /// No description provided for @offerBody.
  ///
  /// In en, this message translates to:
  /// **'Your free account is ready. Paid plans raise the daily and file size limits.'**
  String get offerBody;

  /// No description provided for @offerSee.
  ///
  /// In en, this message translates to:
  /// **'See plans'**
  String get offerSee;

  /// No description provided for @offerLater.
  ///
  /// In en, this message translates to:
  /// **'Maybe later'**
  String get offerLater;

  /// No description provided for @photoChange.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get photoChange;

  /// No description provided for @photoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get photoRemove;

  /// No description provided for @photoNote.
  ///
  /// In en, this message translates to:
  /// **'The photo stays on this phone only.'**
  String get photoNote;

  /// No description provided for @photoFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be saved. Try another one.'**
  String get photoFailed;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @authWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get authWelcome;

  /// No description provided for @authWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to keep your daily quota and plan on any phone.'**
  String get authWelcomeBody;

  /// No description provided for @authCreate.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get authCreate;

  /// No description provided for @authCreateBody.
  ///
  /// In en, this message translates to:
  /// **'Free: 5 files a day. Your documents stay on your phone.'**
  String get authCreateBody;

  /// No description provided for @updateTitle.
  ///
  /// In en, this message translates to:
  /// **'App update'**
  String get updateTitle;

  /// No description provided for @updateOpen.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateOpen;

  /// No description provided for @updateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get updateCheck;

  /// No description provided for @updateNone.
  ///
  /// In en, this message translates to:
  /// **'No newer version found. If you are offline, check again later.'**
  String get updateNone;

  /// No description provided for @updateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download and install'**
  String get updateDownload;

  /// No description provided for @updateInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get updateInstall;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get updateDownloading;

  /// No description provided for @updateNote.
  ///
  /// In en, this message translates to:
  /// **'The file is checked against its published SHA-256 and the app signing certificate before Android installs it. Your history stays.'**
  String get updateNote;

  /// No description provided for @updatePermission.
  ///
  /// In en, this message translates to:
  /// **'Android needs your permission for DoMark to install updates.'**
  String get updatePermission;

  /// No description provided for @updateOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get updateOpenSettings;

  /// No description provided for @updateErrDownload.
  ///
  /// In en, this message translates to:
  /// **'The download failed. Check your connection and try again.'**
  String get updateErrDownload;

  /// No description provided for @updateErrChecksum.
  ///
  /// In en, this message translates to:
  /// **'The file does not match the published release and was removed.'**
  String get updateErrChecksum;

  /// No description provided for @updateErrSignature.
  ///
  /// In en, this message translates to:
  /// **'The file is not signed by DoMark and was removed.'**
  String get updateErrSignature;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'DoMark {version} is available'**
  String updateAvailable(String version);

  /// No description provided for @updateSize.
  ///
  /// In en, this message translates to:
  /// **'Download size: about {mb} MB'**
  String updateSize(String mb);

  /// No description provided for @subRefundedRow.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get subRefundedRow;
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
