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
  /// **'Start conversion'**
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
  /// **'This workbook contains hidden sheets. Exporting them may reveal data that is not visible in the spreadsheet.'**
  String get xlsxHiddenSheetMessage;

  /// No description provided for @xlsxHiddenSheetListTitle.
  ///
  /// In en, this message translates to:
  /// **'Hidden sheets found:'**
  String get xlsxHiddenSheetListTitle;

  /// No description provided for @xlsxHiddenSheetFile.
  ///
  /// In en, this message translates to:
  /// **'{fileName}: {sheetNames}'**
  String xlsxHiddenSheetFile(String fileName, String sheetNames);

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

  /// No description provided for @quotaPremiumUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Daily quota is unlimited for Premium'**
  String get quotaPremiumUnlimited;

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

  /// No description provided for @quotaViewPremium.
  ///
  /// In en, this message translates to:
  /// **'View Premium plans'**
  String get quotaViewPremium;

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
  /// **'Follow device language'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageIndonesian.
  ///
  /// In en, this message translates to:
  /// **'Bahasa Indonesia'**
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

  /// No description provided for @settingsRepeatOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Repeat onboarding'**
  String get settingsRepeatOnboarding;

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

  /// No description provided for @settingsNotificationEnabled.
  ///
  /// In en, this message translates to:
  /// **'Active. You will be notified when each document is done.'**
  String get settingsNotificationEnabled;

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

  /// No description provided for @settingsComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get settingsComingSoon;

  /// No description provided for @settingsBillingPending.
  ///
  /// In en, this message translates to:
  /// **'Daily quota and data reset are waiting for Google Play Billing integration.'**
  String get settingsBillingPending;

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
  /// **'Choose .docx, .pptx, .xlsx, or .pdf. Everything is processed on this device.'**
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
  /// **'Hello, {name}!'**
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
  /// **'{fileName} - {summary}, {percent}% complete'**
  String resumeJobSummary(String fileName, String summary, int percent);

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
  /// **'Any time'**
  String get historyPeriodAll;

  /// No description provided for @historyPeriodToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get historyPeriodToday;

  /// No description provided for @historyPeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get historyPeriodWeek;

  /// No description provided for @historyPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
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
  /// **'Select files'**
  String get historyChooseFiles;

  /// No description provided for @tourTitle.
  ///
  /// In en, this message translates to:
  /// **'App tour'**
  String get tourTitle;

  /// No description provided for @tourConvertTitle.
  ///
  /// In en, this message translates to:
  /// **'Start with Convert'**
  String get tourConvertTitle;

  /// No description provided for @tourConvertBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a DOCX, PPTX, XLSX, or PDF file. Everything is processed on this device, without a server.'**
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
  /// **'A table of contents will be added at the beginning.'**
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

  /// No description provided for @drawerSubscriptionDetail.
  ///
  /// In en, this message translates to:
  /// **'Subscription details'**
  String get drawerSubscriptionDetail;

  /// No description provided for @drawerNotSubscribed.
  ///
  /// In en, this message translates to:
  /// **'Not subscribed'**
  String get drawerNotSubscribed;

  /// No description provided for @drawerCheckSubscription.
  ///
  /// In en, this message translates to:
  /// **'View plan and subscription status'**
  String get drawerCheckSubscription;

  /// No description provided for @drawerAbout.
  ///
  /// In en, this message translates to:
  /// **'About the app'**
  String get drawerAbout;

  /// No description provided for @drawerHelp.
  ///
  /// In en, this message translates to:
  /// **'Help / FAQ'**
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
  /// **'All conversions run on this device. Your documents are never uploaded to a server.'**
  String get drawerOfflineNote;

  /// No description provided for @drawerFreePlan.
  ///
  /// In en, this message translates to:
  /// **'Free plan: 2 files per day, up to 10 MB per file.'**
  String get drawerFreePlan;

  /// No description provided for @drawerBillingPending.
  ///
  /// In en, this message translates to:
  /// **'Google Play Billing is not integrated yet.'**
  String get drawerBillingPending;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @premiumTitle.
  ///
  /// In en, this message translates to:
  /// **'DoMark Premium'**
  String get premiumTitle;

  /// No description provided for @premiumSummary.
  ///
  /// In en, this message translates to:
  /// **'Save AI tokens and convert without limits.'**
  String get premiumSummary;

  /// No description provided for @premiumFeatureUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited conversions, no 2-file daily limit'**
  String get premiumFeatureUnlimited;

  /// No description provided for @premiumFeatureLargeFiles.
  ///
  /// In en, this message translates to:
  /// **'Files up to 50 MB and batch conversion'**
  String get premiumFeatureLargeFiles;

  /// No description provided for @premiumFeaturePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview results before saving'**
  String get premiumFeaturePreview;

  /// No description provided for @premiumFeatureMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge multiple files into one Markdown file'**
  String get premiumFeatureMerge;

  /// No description provided for @perMonth.
  ///
  /// In en, this message translates to:
  /// **'/month'**
  String get perMonth;

  /// No description provided for @discountPriceNote.
  ///
  /// In en, this message translates to:
  /// **'Discounted price {discounted}/month, reduced from {original}.'**
  String discountPriceNote(String discounted, String original);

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

  /// No description provided for @emptyEditorTipPremium.
  ///
  /// In en, this message translates to:
  /// **'Edit a conversion result with Premium access.'**
  String get emptyEditorTipPremium;

  /// No description provided for @emptyHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'No conversion history yet'**
  String get emptyHistoryTitle;

  /// No description provided for @emptyHistoryTip.
  ///
  /// In en, this message translates to:
  /// **'Convert a document and save your AI tokens.'**
  String get emptyHistoryTip;

  /// No description provided for @openHistory.
  ///
  /// In en, this message translates to:
  /// **'Open History'**
  String get openHistory;

  /// No description provided for @viewPremium.
  ///
  /// In en, this message translates to:
  /// **'View Premium plan'**
  String get viewPremium;

  /// No description provided for @premiumEditorNotice.
  ///
  /// In en, this message translates to:
  /// **'Use Edit Markdown from Preview or History.'**
  String get premiumEditorNotice;

  /// No description provided for @premiumBillingNotice.
  ///
  /// In en, this message translates to:
  /// **'Premium Editor access is waiting for Billing integration.'**
  String get premiumBillingNotice;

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
  /// **'Batch conversion results'**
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

  /// No description provided for @freeTierPreviewNote.
  ///
  /// In en, this message translates to:
  /// **'Preview is available with Premium. Free access still lets you copy, share, and save the result.'**
  String get freeTierPreviewNote;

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

  /// No description provided for @previewPremium.
  ///
  /// In en, this message translates to:
  /// **'Open Premium Preview'**
  String get previewPremium;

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

  /// No description provided for @previewLocked.
  ///
  /// In en, this message translates to:
  /// **'Preview is available with Premium.'**
  String get previewLocked;

  /// No description provided for @previewBillingPending.
  ///
  /// In en, this message translates to:
  /// **'Premium access will be available when payment integration is enabled.'**
  String get previewBillingPending;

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
  /// **'Retry loading'**
  String get retryLoad;

  /// No description provided for @detailTitle.
  ///
  /// In en, this message translates to:
  /// **'Result details'**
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

  /// No description provided for @editMarkdownPremium.
  ///
  /// In en, this message translates to:
  /// **'Edit Markdown with Premium'**
  String get editMarkdownPremium;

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

  /// No description provided for @editorPremiumLocked.
  ///
  /// In en, this message translates to:
  /// **'The Markdown Editor is available with Premium.'**
  String get editorPremiumLocked;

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

  /// No description provided for @subscriptionComparison.
  ///
  /// In en, this message translates to:
  /// **'Feature comparison'**
  String get subscriptionComparison;

  /// No description provided for @subscriptionPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get subscriptionPrice;

  /// No description provided for @subscriptionFeature.
  ///
  /// In en, this message translates to:
  /// **'Feature'**
  String get subscriptionFeature;

  /// No description provided for @subscriptionFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get subscriptionFree;

  /// No description provided for @subscriptionPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get subscriptionPremium;

  /// No description provided for @subscriptionFeatureConversion.
  ///
  /// In en, this message translates to:
  /// **'Convert DOCX, PPTX, XLSX, and PDF'**
  String get subscriptionFeatureConversion;

  /// No description provided for @subscriptionFeatureDailyCount.
  ///
  /// In en, this message translates to:
  /// **'Files per day'**
  String get subscriptionFeatureDailyCount;

  /// No description provided for @subscriptionFeatureMaxSize.
  ///
  /// In en, this message translates to:
  /// **'Maximum file size'**
  String get subscriptionFeatureMaxSize;

  /// No description provided for @subscriptionFeatureMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge multiple files into one'**
  String get subscriptionFeatureMerge;

  /// No description provided for @subscriptionFeaturePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview before saving'**
  String get subscriptionFeaturePreview;

  /// No description provided for @subscriptionFeatureEditor.
  ///
  /// In en, this message translates to:
  /// **'Markdown result editor'**
  String get subscriptionFeatureEditor;

  /// No description provided for @subscriptionFeatureNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notification when conversion completes'**
  String get subscriptionFeatureNotifications;

  /// No description provided for @subscriptionFeatureResume.
  ///
  /// In en, this message translates to:
  /// **'Resume an interrupted conversion'**
  String get subscriptionFeatureResume;

  /// No description provided for @subscriptionDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'2 files per day'**
  String get subscriptionDailyLimit;

  /// No description provided for @subscriptionFileLimit.
  ///
  /// In en, this message translates to:
  /// **'10 MB per file'**
  String get subscriptionFileLimit;

  /// No description provided for @subscriptionFreeLimitNote.
  ///
  /// In en, this message translates to:
  /// **'Free plan: 2 files per day, up to 10 MB per file, 1 file per conversion.'**
  String get subscriptionFreeLimitNote;

  /// No description provided for @subscriptionBillingNotice.
  ///
  /// In en, this message translates to:
  /// **'Google Play payment is not available in this version. Subscribe will work after Billing integration.'**
  String get subscriptionBillingNotice;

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
  /// **'Used to personalize greetings in DoMark.'**
  String get onboardingNameSubtitle;

  /// No description provided for @onboardingRoleTitle.
  ///
  /// In en, this message translates to:
  /// **'What describes you?'**
  String get onboardingRoleTitle;

  /// No description provided for @onboardingRoleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'So DoMark can provide relevant examples.'**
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
  /// **'Teacher / lecturer'**
  String get roleTeacher;

  /// No description provided for @roleTeacherHint.
  ///
  /// In en, this message translates to:
  /// **'materials, exams, research'**
  String get roleTeacherHint;

  /// No description provided for @roleProfessional.
  ///
  /// In en, this message translates to:
  /// **'Professional / employee'**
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

  /// No description provided for @premiumSubscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get premiumSubscribe;

  /// No description provided for @premiumLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get premiumLater;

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
