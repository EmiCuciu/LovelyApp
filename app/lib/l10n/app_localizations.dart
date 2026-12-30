import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ro.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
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
    Locale('ro'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Lovely'**
  String get appTitle;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Our days, our story'**
  String get tagline;

  /// No description provided for @navCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// No description provided for @navMemories.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get navMemories;

  /// No description provided for @navDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get navDates;

  /// No description provided for @navUs.
  ///
  /// In en, this message translates to:
  /// **'Us'**
  String get navUs;

  /// No description provided for @addMemory.
  ///
  /// In en, this message translates to:
  /// **'Add memory'**
  String get addMemory;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search memories...'**
  String get searchHint;

  /// No description provided for @discreet.
  ///
  /// In en, this message translates to:
  /// **'Discreet'**
  String get discreet;

  /// No description provided for @discreetPreviewHint.
  ///
  /// In en, this message translates to:
  /// **'Hides the app preview in the app switcher and blurs the window when it loses focus. Screenshots are also blocked on Android.'**
  String get discreetPreviewHint;

  /// No description provided for @discreetOn.
  ///
  /// In en, this message translates to:
  /// **'Discreet on'**
  String get discreetOn;

  /// No description provided for @monthHintDec.
  ///
  /// In en, this message translates to:
  /// **'A quiet month, full of little things.'**
  String get monthHintDec;

  /// No description provided for @monthHintJan.
  ///
  /// In en, this message translates to:
  /// **'A fresh month. Add your first memory.'**
  String get monthHintJan;

  /// No description provided for @prevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get prevMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @memoryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 memory} other{{count} memories}}'**
  String memoryCount(int count);

  /// No description provided for @calendarAnniversary.
  ///
  /// In en, this message translates to:
  /// **'anniversary'**
  String get calendarAnniversary;

  /// No description provided for @calendarMilestone.
  ///
  /// In en, this message translates to:
  /// **'milestone'**
  String get calendarMilestone;

  /// No description provided for @calendarPhotos.
  ///
  /// In en, this message translates to:
  /// **'has photos'**
  String get calendarPhotos;

  /// No description provided for @photoPosition.
  ///
  /// In en, this message translates to:
  /// **'Photo {index} of {total}'**
  String photoPosition(int index, int total);

  /// No description provided for @sharedNote.
  ///
  /// In en, this message translates to:
  /// **'Shared note'**
  String get sharedNote;

  /// No description provided for @photos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get photos;

  /// No description provided for @perspectives.
  ///
  /// In en, this message translates to:
  /// **'Our perspectives'**
  String get perspectives;

  /// No description provided for @perspectivesHint.
  ///
  /// In en, this message translates to:
  /// **'private until both ready'**
  String get perspectivesHint;

  /// No description provided for @capsule.
  ///
  /// In en, this message translates to:
  /// **'Time capsule'**
  String get capsule;

  /// No description provided for @noCapsule.
  ///
  /// In en, this message translates to:
  /// **'No time capsule for this day'**
  String get noCapsule;

  /// No description provided for @noCapsuleSub.
  ///
  /// In en, this message translates to:
  /// **'Create one to hide a note or photo until a future date.'**
  String get noCapsuleSub;

  /// No description provided for @openCapsule.
  ///
  /// In en, this message translates to:
  /// **'Open capsule'**
  String get openCapsule;

  /// No description provided for @opened.
  ///
  /// In en, this message translates to:
  /// **'Opened'**
  String get opened;

  /// No description provided for @ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get ready;

  /// No description provided for @sealed.
  ///
  /// In en, this message translates to:
  /// **'Sealed'**
  String get sealed;

  /// No description provided for @markReady.
  ///
  /// In en, this message translates to:
  /// **'Mark ready'**
  String get markReady;

  /// No description provided for @waitingForPartner.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name} to mark ready...'**
  String waitingForPartner(String name);

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @partner.
  ///
  /// In en, this message translates to:
  /// **'Partner'**
  String get partner;

  /// No description provided for @demoPerspectiveNote.
  ///
  /// In en, this message translates to:
  /// **'I loved how easy today felt. No plans, just us.'**
  String get demoPerspectiveNote;

  /// No description provided for @demoPerspectiveReply.
  ///
  /// In en, this message translates to:
  /// **'Me too. I want to remember this.'**
  String get demoPerspectiveReply;

  /// No description provided for @allReady.
  ///
  /// In en, this message translates to:
  /// **'Both perspectives revealed'**
  String get allReady;

  /// No description provided for @capsuleOpenedToast.
  ///
  /// In en, this message translates to:
  /// **'Time capsule opened'**
  String get capsuleOpenedToast;

  /// No description provided for @visibility.
  ///
  /// In en, this message translates to:
  /// **'Visibility'**
  String get visibility;

  /// No description provided for @visibilityShared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get visibilityShared;

  /// No description provided for @visibilityPrivate.
  ///
  /// In en, this message translates to:
  /// **'Only me'**
  String get visibilityPrivate;

  /// No description provided for @visibilitySealed.
  ///
  /// In en, this message translates to:
  /// **'Sealed'**
  String get visibilitySealed;

  /// No description provided for @visibilitySecret.
  ///
  /// In en, this message translates to:
  /// **'Secret capsule'**
  String get visibilitySecret;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save memory'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photographs'**
  String get addPhoto;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get addNote;

  /// No description provided for @addMilestone.
  ///
  /// In en, this message translates to:
  /// **'Milestone'**
  String get addMilestone;

  /// No description provided for @addTimeCapsule.
  ///
  /// In en, this message translates to:
  /// **'Time capsule'**
  String get addTimeCapsule;

  /// No description provided for @noteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteLabel;

  /// No description provided for @capsuleMessage.
  ///
  /// In en, this message translates to:
  /// **'Capsule message'**
  String get capsuleMessage;

  /// No description provided for @once.
  ///
  /// In en, this message translates to:
  /// **'once'**
  String get once;

  /// No description provided for @anniversaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Anniversary'**
  String get anniversaryLabel;

  /// No description provided for @anniversaryNotSet.
  ///
  /// In en, this message translates to:
  /// **'Set the date'**
  String get anniversaryNotSet;

  /// No description provided for @anniversaryRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get anniversaryRemove;

  /// No description provided for @reminderDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day before} other{{count} days before}}'**
  String reminderDaysBefore(int count);

  /// No description provided for @milestoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Milestone title'**
  String get milestoneTitle;

  /// No description provided for @revealDate.
  ///
  /// In en, this message translates to:
  /// **'Reveal date'**
  String get revealDate;

  /// No description provided for @visibleToPartner.
  ///
  /// In en, this message translates to:
  /// **'Partner can see that a capsule exists'**
  String get visibleToPartner;

  /// No description provided for @photoOptional.
  ///
  /// In en, this message translates to:
  /// **'Photo (optional)'**
  String get photoOptional;

  /// No description provided for @notePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Write a small memory...'**
  String get notePlaceholder;

  /// No description provided for @keepDemoNote.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep the demo note'**
  String get keepDemoNote;

  /// No description provided for @photoSaved.
  ///
  /// In en, this message translates to:
  /// **'A local photo is already saved (choose a file to replace).'**
  String get photoSaved;

  /// No description provided for @photoSmall.
  ///
  /// In en, this message translates to:
  /// **'Small demo photo saved locally.'**
  String get photoSmall;

  /// No description provided for @savedLocally.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device'**
  String get savedLocally;

  /// No description provided for @synced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get synced;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get saving;

  /// No description provided for @quietDay.
  ///
  /// In en, this message translates to:
  /// **'A quiet day'**
  String get quietDay;

  /// No description provided for @noMood.
  ///
  /// In en, this message translates to:
  /// **'No mood yet'**
  String get noMood;

  /// No description provided for @addPlace.
  ///
  /// In en, this message translates to:
  /// **'Add a place'**
  String get addPlace;

  /// No description provided for @emptyDay.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. Add a photograph, a sentence, or leave this day quiet.'**
  String get emptyDay;

  /// No description provided for @photoCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} photo} other{{count} photos}}'**
  String photoCount(int count);

  /// No description provided for @memoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'On this day & memories'**
  String get memoriesTitle;

  /// No description provided for @onThisDay.
  ///
  /// In en, this message translates to:
  /// **'On this day'**
  String get onThisDay;

  /// No description provided for @onThisDayTime.
  ///
  /// In en, this message translates to:
  /// **'Recap time'**
  String get onThisDayTime;

  /// No description provided for @onThisDayTitle.
  ///
  /// In en, this message translates to:
  /// **'The walk that became a tradition'**
  String get onThisDayTitle;

  /// No description provided for @onThisDayBody.
  ///
  /// In en, this message translates to:
  /// **'You grabbed hot chocolate and walked until the streets got quiet. A small day that still feels warm.'**
  String get onThisDayBody;

  /// No description provided for @openMemory.
  ///
  /// In en, this message translates to:
  /// **'Open memory'**
  String get openMemory;

  /// No description provided for @datesTitle.
  ///
  /// In en, this message translates to:
  /// **'Dates & milestones'**
  String get datesTitle;

  /// No description provided for @countdownDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day} other{{count} days}}'**
  String countdownDays(int count);

  /// No description provided for @milestoneKind.
  ///
  /// In en, this message translates to:
  /// **'Milestone'**
  String get milestoneKind;

  /// No description provided for @yearly.
  ///
  /// In en, this message translates to:
  /// **'yearly'**
  String get yearly;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'monthly'**
  String get monthly;

  /// No description provided for @milestoneAnniversary.
  ///
  /// In en, this message translates to:
  /// **'Our anniversary'**
  String get milestoneAnniversary;

  /// No description provided for @milestoneTrip.
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get milestoneTrip;

  /// No description provided for @milestoneFirstDate.
  ///
  /// In en, this message translates to:
  /// **'First date'**
  String get milestoneFirstDate;

  /// No description provided for @milestoneDateNight.
  ///
  /// In en, this message translates to:
  /// **'Date night'**
  String get milestoneDateNight;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Us'**
  String get settingsTitle;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Private, calm, and just for two.'**
  String get settingsSubtitle;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacyTitle;

  /// No description provided for @spaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get spaceTitle;

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get members;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @exportMemories.
  ///
  /// In en, this message translates to:
  /// **'Export memories'**
  String get exportMemories;

  /// No description provided for @demoData.
  ///
  /// In en, this message translates to:
  /// **'Demo data'**
  String get demoData;

  /// No description provided for @yourData.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get yourData;

  /// No description provided for @exportDemo.
  ///
  /// In en, this message translates to:
  /// **'Export ZIP'**
  String get exportDemo;

  /// No description provided for @resetDemo.
  ///
  /// In en, this message translates to:
  /// **'Reset local demo'**
  String get resetDemo;

  /// No description provided for @resetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace all local demo changes with the original seed data? Export first if you want to keep them.'**
  String get resetConfirm;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save export'**
  String get exportFailed;

  /// No description provided for @trashTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trashTitle;

  /// No description provided for @trashSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Deleted items can be restored for 30 days, then are permanently removed.'**
  String get trashSubtitle;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @deleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get deleteForever;

  /// No description provided for @deleteForeverConfirm.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete this item? This cannot be undone.'**
  String get deleteForeverConfirm;

  /// No description provided for @emptyTrash.
  ///
  /// In en, this message translates to:
  /// **'Empty trash'**
  String get emptyTrash;

  /// No description provided for @emptyTrashConfirm.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete every item in Trash? This cannot be undone.'**
  String get emptyTrashConfirm;

  /// No description provided for @trashEmpty.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty.'**
  String get trashEmpty;

  /// No description provided for @exportDone.
  ///
  /// In en, this message translates to:
  /// **'Export saved'**
  String get exportDone;

  /// No description provided for @resetDone.
  ///
  /// In en, this message translates to:
  /// **'Demo data reset'**
  String get resetDone;

  /// No description provided for @savedMoment.
  ///
  /// In en, this message translates to:
  /// **'A saved moment'**
  String get savedMoment;

  /// No description provided for @yourPlace.
  ///
  /// In en, this message translates to:
  /// **'Your place'**
  String get yourPlace;

  /// No description provided for @discreetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hides memory text and photos.'**
  String get discreetSubtitle;

  /// No description provided for @demoMemory.
  ///
  /// In en, this message translates to:
  /// **'Demo memory'**
  String get demoMemory;

  /// No description provided for @milestoneBanner.
  ///
  /// In en, this message translates to:
  /// **'Marked as a special day'**
  String get milestoneBanner;

  /// No description provided for @nextUp.
  ///
  /// In en, this message translates to:
  /// **'Next up'**
  String get nextUp;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Private memory calendar for two.'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'A private calendar of memories for the two of you, and nobody else. Sign in to keep them in your account, or explore on this device without one.'**
  String get welcomeBody;

  /// No description provided for @startExploring.
  ///
  /// In en, this message translates to:
  /// **'Start exploring'**
  String get startExploring;

  /// No description provided for @deleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this memory? It will move to Trash.'**
  String get deleteConfirm;

  /// No description provided for @nothingToDelete.
  ///
  /// In en, this message translates to:
  /// **'No saved demo content to remove'**
  String get nothingToDelete;

  /// No description provided for @noPhotos.
  ///
  /// In en, this message translates to:
  /// **'No photos yet'**
  String get noPhotos;

  /// No description provided for @capsuleHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden until reveal date.'**
  String get capsuleHidden;

  /// No description provided for @capsuleHiddenWithDate.
  ///
  /// In en, this message translates to:
  /// **'Hidden until {date}.'**
  String capsuleHiddenWithDate(String date);

  /// No description provided for @capsuleWaiting.
  ///
  /// In en, this message translates to:
  /// **'A note is waiting for {date}'**
  String capsuleWaiting(String date);

  /// No description provided for @writing.
  ///
  /// In en, this message translates to:
  /// **'Writing'**
  String get writing;

  /// No description provided for @revealed.
  ///
  /// In en, this message translates to:
  /// **'Revealed'**
  String get revealed;

  /// No description provided for @waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get waiting;

  /// No description provided for @writePerspective.
  ///
  /// In en, this message translates to:
  /// **'Write'**
  String get writePerspective;

  /// No description provided for @revealEarly.
  ///
  /// In en, this message translates to:
  /// **'Reveal mine now'**
  String get revealEarly;

  /// No description provided for @partnerReady.
  ///
  /// In en, this message translates to:
  /// **'{name} is ready. It opens when you both are.'**
  String partnerReady(String name);

  /// No description provided for @arrivesWithSync.
  ///
  /// In en, this message translates to:
  /// **'Arrives with the next sync.'**
  String get arrivesWithSync;

  /// No description provided for @capsuleFromDay.
  ///
  /// In en, this message translates to:
  /// **'Open the time capsule from {date}'**
  String capsuleFromDay(String date);

  /// No description provided for @capsuleRevealed.
  ///
  /// In en, this message translates to:
  /// **'Capsule opened.'**
  String get capsuleRevealed;

  /// No description provided for @wifiOnlyUploads.
  ///
  /// In en, this message translates to:
  /// **'Upload photos on Wi-Fi only'**
  String get wifiOnlyUploads;

  /// No description provided for @wifiOnlyUploadsHint.
  ///
  /// In en, this message translates to:
  /// **'Photos wait for Wi-Fi before uploading.'**
  String get wifiOnlyUploadsHint;

  /// No description provided for @photoDescription.
  ///
  /// In en, this message translates to:
  /// **'Photo description'**
  String get photoDescription;

  /// No description provided for @photoDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'What is in this photo?'**
  String get photoDescriptionHint;

  /// No description provided for @addingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Adding photo'**
  String get addingPhoto;

  /// No description provided for @originalsStayOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Originals stay on this device; only a smaller copy is uploaded.'**
  String get originalsStayOnDevice;

  /// No description provided for @exportProgress.
  ///
  /// In en, this message translates to:
  /// **'Photos packed: {done} of {total}'**
  String exportProgress(int done, int total);

  /// No description provided for @lastExport.
  ///
  /// In en, this message translates to:
  /// **'Last export: {date}'**
  String lastExport(String date);

  /// No description provided for @neverExported.
  ///
  /// In en, this message translates to:
  /// **'Not exported yet'**
  String get neverExported;

  /// No description provided for @exportMissingPhotos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} photo could not be included. See manifest.json.} other{{count} photos could not be included. See manifest.json.}}'**
  String exportMissingPhotos(int count);

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save photo'**
  String get saveFailed;

  /// No description provided for @photoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Photo is too large'**
  String get photoTooLarge;

  /// No description provided for @pickRevealDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a reveal date'**
  String get pickRevealDate;

  /// No description provided for @enterMilestoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a milestone title'**
  String get enterMilestoneTitle;

  /// No description provided for @monthStart.
  ///
  /// In en, this message translates to:
  /// **'Demo starts at December 2026'**
  String get monthStart;

  /// No description provided for @monthEnd.
  ///
  /// In en, this message translates to:
  /// **'Demo ends at January 2027'**
  String get monthEnd;

  /// No description provided for @demoCapsuleTitle.
  ///
  /// In en, this message translates to:
  /// **'Time capsule for {date}'**
  String demoCapsuleTitle(String date);

  /// No description provided for @demoSharedNote.
  ///
  /// In en, this message translates to:
  /// **'We took the long way home and talked about everything.'**
  String get demoSharedNote;

  /// No description provided for @moodCalm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get moodCalm;

  /// No description provided for @moodHappy.
  ///
  /// In en, this message translates to:
  /// **'Happy'**
  String get moodHappy;

  /// No description provided for @moodLoved.
  ///
  /// In en, this message translates to:
  /// **'Loved'**
  String get moodLoved;

  /// No description provided for @moodExcited.
  ///
  /// In en, this message translates to:
  /// **'Excited'**
  String get moodExcited;

  /// No description provided for @moodTired.
  ///
  /// In en, this message translates to:
  /// **'Tired'**
  String get moodTired;

  /// No description provided for @moodSad.
  ///
  /// In en, this message translates to:
  /// **'Sad'**
  String get moodSad;

  /// No description provided for @dayDetails.
  ///
  /// In en, this message translates to:
  /// **'Mood and place'**
  String get dayDetails;

  /// No description provided for @locationName.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get locationName;

  /// No description provided for @locationBucharest.
  ///
  /// In en, this message translates to:
  /// **'Bucharest'**
  String get locationBucharest;

  /// No description provided for @capsuleDefaultNote.
  ///
  /// In en, this message translates to:
  /// **'Open this when winter feels long.'**
  String get capsuleDefaultNote;

  /// No description provided for @perspectiveHintShort.
  ///
  /// In en, this message translates to:
  /// **'private until both ready'**
  String get perspectiveHintShort;

  /// No description provided for @startupConfigMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'Backend configuration is missing'**
  String get startupConfigMissingTitle;

  /// No description provided for @startupConfigMissingBody.
  ///
  /// In en, this message translates to:
  /// **'Lovely needs a Supabase URL and anon key to start. Nothing is bundled in the app, so the build has to inject them.'**
  String get startupConfigMissingBody;

  /// No description provided for @startupConfigMissingHint.
  ///
  /// In en, this message translates to:
  /// **'Create env/test.json with the TEST project values, then start the app with:'**
  String get startupConfigMissingHint;

  /// No description provided for @startupConfigMissingCommand.
  ///
  /// In en, this message translates to:
  /// **'flutter run --dart-define-from-file=env/test.json'**
  String get startupConfigMissingCommand;

  /// No description provided for @startupEncryptionUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Secure storage is unavailable'**
  String get startupEncryptionUnavailableTitle;

  /// No description provided for @startupEncryptionUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Lovely could not load the encryption library for its local database, so it did not start to keep your memories protected. Reinstall the app or install the latest version. Your data was not changed.'**
  String get startupEncryptionUnavailableBody;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutEnvironment.
  ///
  /// In en, this message translates to:
  /// **'Environment'**
  String get aboutEnvironment;

  /// No description provided for @environmentTestLabel.
  ///
  /// In en, this message translates to:
  /// **'TEST'**
  String get environmentTestLabel;

  /// No description provided for @environmentProductionLabel.
  ///
  /// In en, this message translates to:
  /// **'PRODUCTION'**
  String get environmentProductionLabel;

  /// No description provided for @environmentMissingLabel.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get environmentMissingLabel;

  /// No description provided for @environmentTestWarning.
  ///
  /// In en, this message translates to:
  /// **'TEST environment'**
  String get environmentTestWarning;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Gentle reminders only. No photos, names or note text.'**
  String get notificationsSubtitle;

  /// No description provided for @notificationCapsuleReady.
  ///
  /// In en, this message translates to:
  /// **'Capsule ready'**
  String get notificationCapsuleReady;

  /// No description provided for @notificationPerspectivesReady.
  ///
  /// In en, this message translates to:
  /// **'Perspectives ready'**
  String get notificationPerspectivesReady;

  /// No description provided for @notificationMilestoneUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Milestone upcoming'**
  String get notificationMilestoneUpcoming;

  /// No description provided for @notificationOnThisDay.
  ///
  /// In en, this message translates to:
  /// **'On this day'**
  String get notificationOnThisDay;

  /// No description provided for @notificationSyncNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Sync needs attention'**
  String get notificationSyncNeedsAttention;

  /// No description provided for @notificationCapsuleReadyBody.
  ///
  /// In en, this message translates to:
  /// **'Something is waiting for you in Lovely'**
  String get notificationCapsuleReadyBody;

  /// No description provided for @notificationPerspectivesReadyBody.
  ///
  /// In en, this message translates to:
  /// **'Both perspectives are ready'**
  String get notificationPerspectivesReadyBody;

  /// No description provided for @notificationPartnerPerspectiveBody.
  ///
  /// In en, this message translates to:
  /// **'Something is waiting for you in Lovely'**
  String get notificationPartnerPerspectiveBody;

  /// No description provided for @notificationMilestoneUpcomingBody.
  ///
  /// In en, this message translates to:
  /// **'A special day is coming up'**
  String get notificationMilestoneUpcomingBody;

  /// No description provided for @notificationOnThisDayBody.
  ///
  /// In en, this message translates to:
  /// **'An earlier memory is here'**
  String get notificationOnThisDayBody;

  /// No description provided for @notificationSyncNeedsAttentionBody.
  ///
  /// In en, this message translates to:
  /// **'Lovely needs your attention to sync'**
  String get notificationSyncNeedsAttentionBody;

  /// No description provided for @quietHours.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get quietHours;

  /// No description provided for @quietHoursFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get quietHoursFrom;

  /// No description provided for @quietHoursTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get quietHoursTo;

  /// No description provided for @quietHoursHint.
  ///
  /// In en, this message translates to:
  /// **'Reminders wait until quiet hours end.'**
  String get quietHoursHint;

  /// No description provided for @notificationPermissionsNeeded.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications and exact alarms to receive gentle reminders.'**
  String get notificationPermissionsNeeded;

  /// No description provided for @notificationPermissionsAction.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get notificationPermissionsAction;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @keyLossWarning.
  ///
  /// In en, this message translates to:
  /// **'Your private key for this device was lost, so the local cache was reset. Memories already sent to the server are still there, but this version of the app cannot download them again yet. Anything not yet sent is gone.'**
  String get keyLossWarning;

  /// No description provided for @pressBackAgainToExit.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit'**
  String get pressBackAgainToExit;

  /// No description provided for @notificationChannelName.
  ///
  /// In en, this message translates to:
  /// **'Gentle reminders'**
  String get notificationChannelName;

  /// No description provided for @notificationChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Discreet reminders from Lovely'**
  String get notificationChannelDescription;

  /// No description provided for @errorCoupleFull.
  ///
  /// In en, this message translates to:
  /// **'This space already has two people.'**
  String get errorCoupleFull;

  /// No description provided for @errorInviteUsed.
  ///
  /// In en, this message translates to:
  /// **'This invite has already been used.'**
  String get errorInviteUsed;

  /// No description provided for @errorInviteExpired.
  ///
  /// In en, this message translates to:
  /// **'This invite has expired. Ask for a new one.'**
  String get errorInviteExpired;

  /// No description provided for @errorInviteInvalid.
  ///
  /// In en, this message translates to:
  /// **'This invite code is not valid.'**
  String get errorInviteInvalid;

  /// No description provided for @errorAlreadyInCouple.
  ///
  /// In en, this message translates to:
  /// **'You are already in a couple space.'**
  String get errorAlreadyInCouple;

  /// No description provided for @errorNotAMember.
  ///
  /// In en, this message translates to:
  /// **'You are not a member of this space.'**
  String get errorNotAMember;

  /// No description provided for @errorNotAuthenticated.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to continue.'**
  String get errorNotAuthenticated;

  /// No description provided for @errorStorageFull.
  ///
  /// In en, this message translates to:
  /// **'Cloud photo storage is full. Photos stay on this device.'**
  String get errorStorageFull;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnknown;

  /// No description provided for @errorPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'The server did not allow this change.'**
  String get errorPermissionDenied;

  /// No description provided for @errorInvalidData.
  ///
  /// In en, this message translates to:
  /// **'The server could not accept this content.'**
  String get errorInvalidData;

  /// No description provided for @errorEntryPurged.
  ///
  /// In en, this message translates to:
  /// **'This memory was permanently deleted elsewhere. Your copy is kept only on this device.'**
  String get errorEntryPurged;

  /// No description provided for @syncSavedOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device'**
  String get syncSavedOnDevice;

  /// No description provided for @syncSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get syncSyncing;

  /// No description provided for @syncSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get syncSynced;

  /// No description provided for @syncNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get syncNeedsAttention;

  /// No description provided for @syncFailedBanner.
  ///
  /// In en, this message translates to:
  /// **'Some changes could not be synced. {reason}'**
  String syncFailedBanner(String reason);

  /// No description provided for @syncRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get syncRetry;

  /// No description provided for @filterDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get filterDates;

  /// No description provided for @filterAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get filterAuthor;

  /// No description provided for @filterAnyAuthor.
  ///
  /// In en, this message translates to:
  /// **'Anyone'**
  String get filterAnyAuthor;

  /// No description provided for @filterVisibility.
  ///
  /// In en, this message translates to:
  /// **'Visibility'**
  String get filterVisibility;

  /// No description provided for @filterAnyVisibility.
  ///
  /// In en, this message translates to:
  /// **'Any visibility'**
  String get filterAnyVisibility;

  /// No description provided for @filterHasPhotos.
  ///
  /// In en, this message translates to:
  /// **'Has photos'**
  String get filterHasPhotos;

  /// No description provided for @filterMilestones.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get filterMilestones;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No memories match your search.'**
  String get noResults;

  /// No description provided for @errorBackendUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync cannot be reached right now.'**
  String get errorBackendUnreachable;

  /// No description provided for @syncPausedBanner.
  ///
  /// In en, this message translates to:
  /// **'Sync is paused until your partner is confirmed. What you write stays on this device.'**
  String get syncPausedBanner;

  /// No description provided for @syncPausedConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm partner'**
  String get syncPausedConfirm;

  /// No description provided for @cloudPausedBanner.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync paused; your memories are safe on this device.'**
  String get cloudPausedBanner;

  /// No description provided for @storageTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storageTitle;

  /// No description provided for @storageOnDevice.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get storageOnDevice;

  /// No description provided for @storageUploaded.
  ///
  /// In en, this message translates to:
  /// **'Uploaded photos (estimate)'**
  String get storageUploaded;

  /// No description provided for @storageOfLimit.
  ///
  /// In en, this message translates to:
  /// **'{used} of {limit}'**
  String storageOfLimit(String used, String limit);

  /// No description provided for @storageMegabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String storageMegabytes(String size);

  /// No description provided for @storageNearLimit.
  ///
  /// In en, this message translates to:
  /// **'Cloud photo storage is almost full.'**
  String get storageNearLimit;

  /// No description provided for @storageFull.
  ///
  /// In en, this message translates to:
  /// **'Cloud photo storage is full.'**
  String get storageFull;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountTitle;

  /// No description provided for @notSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Not signed in. Your memories stay on this device.'**
  String get notSignedIn;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayName;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @sendResetEmail.
  ///
  /// In en, this message translates to:
  /// **'Send reset email'**
  String get sendResetEmail;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @savePassword.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get savePassword;

  /// No description provided for @changeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get changeEmail;

  /// No description provided for @haveCode.
  ///
  /// In en, this message translates to:
  /// **'Enter a code from an email'**
  String get haveCode;

  /// No description provided for @enterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get enterCode;

  /// No description provided for @enterCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Check your email. Open the link on this device, or type the code here.'**
  String get enterCodeHint;

  /// No description provided for @code.
  ///
  /// In en, this message translates to:
  /// **'Code from the email'**
  String get code;

  /// No description provided for @confirmCode.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmCode;

  /// No description provided for @emailChanged.
  ///
  /// In en, this message translates to:
  /// **'Your email was changed.'**
  String get emailChanged;

  /// No description provided for @confirmOtherAddress.
  ///
  /// In en, this message translates to:
  /// **'Code accepted. Now enter the code sent to {email}.'**
  String confirmOtherAddress(String email);

  /// No description provided for @firstAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Memories already on this device belong to the first account that signs in here.'**
  String get firstAccountHint;

  /// No description provided for @backToApp.
  ///
  /// In en, this message translates to:
  /// **'Back to the app'**
  String get backToApp;

  /// No description provided for @coupleSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Couple space'**
  String get coupleSetupTitle;

  /// No description provided for @coupleSetupBody.
  ///
  /// In en, this message translates to:
  /// **'Create your couple space and invite your partner, or join with the code they sent you. Until both of you are connected, your memories stay on this device.'**
  String get coupleSetupBody;

  /// No description provided for @coupleCreate.
  ///
  /// In en, this message translates to:
  /// **'Create our space'**
  String get coupleCreate;

  /// No description provided for @coupleJoin.
  ///
  /// In en, this message translates to:
  /// **'Join with a code'**
  String get coupleJoin;

  /// No description provided for @coupleName.
  ///
  /// In en, this message translates to:
  /// **'Space name (optional)'**
  String get coupleName;

  /// No description provided for @coupleAnniversary.
  ///
  /// In en, this message translates to:
  /// **'Anniversary (optional)'**
  String get coupleAnniversary;

  /// No description provided for @coupleTimezone.
  ///
  /// In en, this message translates to:
  /// **'Timezone'**
  String get coupleTimezone;

  /// No description provided for @inviteCode.
  ///
  /// In en, this message translates to:
  /// **'Invite code or link'**
  String get inviteCode;

  /// No description provided for @inviteShownOnce.
  ///
  /// In en, this message translates to:
  /// **'Send this to your partner. It is shown only now, works once and expires after {hours} hours.'**
  String inviteShownOnce(int hours);

  /// No description provided for @inviteCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get inviteCopy;

  /// No description provided for @inviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Invite copied'**
  String get inviteCopied;

  /// No description provided for @inviteShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get inviteShare;

  /// No description provided for @inviteNew.
  ///
  /// In en, this message translates to:
  /// **'New invite'**
  String get inviteNew;

  /// No description provided for @inviteWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your partner to join. A new invite cancels the previous one.'**
  String get inviteWaiting;

  /// No description provided for @coupleCheck.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get coupleCheck;

  /// No description provided for @coupleConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You are connected with {name}. Is this your partner? Nothing is shared until you confirm.'**
  String coupleConfirmBody(String name);

  /// No description provided for @couplePartner.
  ///
  /// In en, this message translates to:
  /// **'your partner'**
  String get couplePartner;

  /// No description provided for @coupleLocalContent.
  ///
  /// In en, this message translates to:
  /// **'This device already has memories from before pairing.'**
  String get coupleLocalContent;

  /// No description provided for @coupleKeepUpload.
  ///
  /// In en, this message translates to:
  /// **'Confirm and upload them'**
  String get coupleKeepUpload;

  /// No description provided for @coupleKeepLocal.
  ///
  /// In en, this message translates to:
  /// **'Confirm, keep them only on this device'**
  String get coupleKeepLocal;

  /// No description provided for @coupleConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm connection'**
  String get coupleConfirm;

  /// No description provided for @continueForNow.
  ///
  /// In en, this message translates to:
  /// **'Continue for now'**
  String get continueForNow;

  /// No description provided for @signOutUnsynced.
  ///
  /// In en, this message translates to:
  /// **'Some changes on this device are not in your account yet. They stay on this device; signing out does not delete them.'**
  String get signOutUnsynced;

  /// No description provided for @validationEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get validationEmail;

  /// No description provided for @validationRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get validationRequired;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'The email or password is not correct.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email first, using the link or the code we sent.'**
  String get errorEmailNotConfirmed;

  /// No description provided for @errorEmailExists.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get errorEmailExists;

  /// No description provided for @errorWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'That password is too weak. Use a longer one.'**
  String get errorWeakPassword;

  /// No description provided for @errorSamePassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a password different from the old one.'**
  String get errorSamePassword;

  /// No description provided for @errorCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired.'**
  String get errorCodeInvalid;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a while and try again.'**
  String get errorRateLimited;

  /// No description provided for @errorLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'That link is no longer valid. Ask for a new email, or type the code from it.'**
  String get errorLinkInvalid;

  /// No description provided for @errorOtherAccount.
  ///
  /// In en, this message translates to:
  /// **'The memories on this device belong to another account. Sign in with that account.'**
  String get errorOtherAccount;

  /// No description provided for @validationPasswordLength.
  ///
  /// In en, this message translates to:
  /// **'Use at least {count} characters.'**
  String validationPasswordLength(int count);

  /// No description provided for @validationCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the {count}-digit code.'**
  String validationCode(int count);

  /// No description provided for @previousPhoto.
  ///
  /// In en, this message translates to:
  /// **'Previous photo'**
  String get previousPhoto;

  /// No description provided for @nextPhoto.
  ///
  /// In en, this message translates to:
  /// **'Next photo'**
  String get nextPhoto;

  /// No description provided for @useAsHeader.
  ///
  /// In en, this message translates to:
  /// **'Use as header'**
  String get useAsHeader;

  /// No description provided for @headerPhoto.
  ///
  /// In en, this message translates to:
  /// **'Header photo'**
  String get headerPhoto;

  /// No description provided for @errorRevisionConflict.
  ///
  /// In en, this message translates to:
  /// **'This text was changed on another device.'**
  String get errorRevisionConflict;

  /// No description provided for @conflictHeading.
  ///
  /// In en, this message translates to:
  /// **'Your version, not applied'**
  String get conflictHeading;

  /// No description provided for @restoredNotice.
  ///
  /// In en, this message translates to:
  /// **'An item in your trash was restored because it was edited or restored on another device.'**
  String get restoredNotice;

  /// No description provided for @earlierVersion.
  ///
  /// In en, this message translates to:
  /// **'Earlier version'**
  String get earlierVersion;

  /// No description provided for @keepMine.
  ///
  /// In en, this message translates to:
  /// **'Keep mine'**
  String get keepMine;

  /// No description provided for @keepTheirs.
  ///
  /// In en, this message translates to:
  /// **'Keep theirs'**
  String get keepTheirs;

  /// No description provided for @keepBoth.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get keepBoth;

  /// No description provided for @textVersionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Text versions'**
  String get textVersionsTitle;

  /// No description provided for @textVersionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No other versions yet.'**
  String get textVersionsEmpty;

  /// No description provided for @conflictBanner.
  ///
  /// In en, this message translates to:
  /// **'Some changes from another device need your attention.'**
  String get conflictBanner;

  /// No description provided for @conflictReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get conflictReview;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Your profile'**
  String get profileTitle;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get profileName;

  /// No description provided for @profileNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get profileNameRequired;

  /// No description provided for @changeAvatar.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changeAvatar;

  /// No description provided for @avatarFailed.
  ///
  /// In en, this message translates to:
  /// **'That photo could not be used.'**
  String get avatarFailed;

  /// No description provided for @saveDetails.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveDetails;

  /// No description provided for @detailsSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get detailsSaved;

  /// No description provided for @timezoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use a timezone such as Europe/Bucharest.'**
  String get timezoneInvalid;

  /// No description provided for @errorReauthenticationRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password again and retry.'**
  String get errorReauthenticationRequired;

  /// No description provided for @errorNoPartner.
  ///
  /// In en, this message translates to:
  /// **'There is no partner to remove.'**
  String get errorNoPartner;

  /// No description provided for @errorReplacementPending.
  ///
  /// In en, this message translates to:
  /// **'A removal request is already open.'**
  String get errorReplacementPending;

  /// No description provided for @errorReplacementNotReady.
  ///
  /// In en, this message translates to:
  /// **'The waiting period has not ended yet.'**
  String get errorReplacementNotReady;

  /// No description provided for @errorReplacementNotFound.
  ///
  /// In en, this message translates to:
  /// **'There is no open removal request.'**
  String get errorReplacementNotFound;

  /// No description provided for @partnerInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite a new partner'**
  String get partnerInvite;

  /// No description provided for @partnerLost.
  ///
  /// In en, this message translates to:
  /// **'My partner lost access'**
  String get partnerLost;

  /// No description provided for @partnerLostBody.
  ///
  /// In en, this message translates to:
  /// **'If your partner can no longer sign in, you can remove them after a waiting period. They are told in the app and can stop it until you confirm. You never see their private memories, and whoever joins next sees nothing from before joining.'**
  String get partnerLostBody;

  /// No description provided for @partnerLostStart.
  ///
  /// In en, this message translates to:
  /// **'Start the waiting period'**
  String get partnerLostStart;

  /// No description provided for @partnerRemovalPending.
  ///
  /// In en, this message translates to:
  /// **'Removal requested. You can confirm from {ready} until {expires}.'**
  String partnerRemovalPending(String ready, String expires);

  /// No description provided for @partnerRemovalCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel the request'**
  String get partnerRemovalCancel;

  /// No description provided for @partnerRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove partner'**
  String get partnerRemove;

  /// No description provided for @partnerRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Your partner will be removed from the space now. They can come back only with a new invite and will not see earlier memories.'**
  String get partnerRemoveBody;

  /// No description provided for @partnerRemovalWarning.
  ///
  /// In en, this message translates to:
  /// **'Your partner asked to remove you from this space. Unless you stop it, they can do so from {ready}.'**
  String partnerRemovalWarning(String ready);

  /// No description provided for @partnerRemovalKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep me in this space'**
  String get partnerRemovalKeep;

  /// No description provided for @leaveSpace.
  ///
  /// In en, this message translates to:
  /// **'Leave space'**
  String get leaveSpace;

  /// No description provided for @leaveSpaceWarning.
  ///
  /// In en, this message translates to:
  /// **'You will stop syncing with your partner and lose access to the shared space online. Your partner keeps what you have already shared. Memories on this device are kept. Changes not yet synced will not reach your partner. To come back you need a new invite. Export your memories first if you want a copy.'**
  String get leaveSpaceWarning;

  /// No description provided for @exportFirst.
  ///
  /// In en, this message translates to:
  /// **'Export first'**
  String get exportFirst;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountWarning.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account. Your private, sealed and capsule memories, your trash and your photos in the cloud are removed. Memories you shared stay with your partner, with their photos but without your name. If you have no partner in your space, everything online is removed. Memories on this device are kept. This cannot be undone. Export your memories first if you want a copy.'**
  String get deleteAccountWarning;

  /// No description provided for @deleteAccountContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get deleteAccountContinue;

  /// No description provided for @deleteAccountWord.
  ///
  /// In en, this message translates to:
  /// **'DELETE'**
  String get deleteAccountWord;

  /// No description provided for @deleteAccountType.
  ///
  /// In en, this message translates to:
  /// **'Type {word} to confirm'**
  String deleteAccountType(String word);

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get deleteAccountConfirm;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your account was deleted.'**
  String get accountDeleted;

  /// No description provided for @forgetAccount.
  ///
  /// In en, this message translates to:
  /// **'Forget previous account'**
  String get forgetAccount;

  /// No description provided for @forgetAccountWarning.
  ///
  /// In en, this message translates to:
  /// **'Use this only if the previous account was deleted or you no longer want it on this device. Its memories stay on this device and are never uploaded to another account. Anything it had not synced yet stays only here.'**
  String get forgetAccountWarning;

  /// No description provided for @addComment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get addComment;

  /// No description provided for @writeComment.
  ///
  /// In en, this message translates to:
  /// **'Write a comment'**
  String get writeComment;

  /// No description provided for @editComment.
  ///
  /// In en, this message translates to:
  /// **'Edit comment'**
  String get editComment;

  /// No description provided for @deleteComment.
  ///
  /// In en, this message translates to:
  /// **'Delete comment'**
  String get deleteComment;

  /// No description provided for @deleteCommentConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this comment?'**
  String get deleteCommentConfirm;

  /// No description provided for @addHeart.
  ///
  /// In en, this message translates to:
  /// **'Add a heart'**
  String get addHeart;

  /// No description provided for @removeHeart.
  ///
  /// In en, this message translates to:
  /// **'Remove your heart'**
  String get removeHeart;

  /// No description provided for @heartsFrom.
  ///
  /// In en, this message translates to:
  /// **'Hearts from {names}'**
  String heartsFrom(String names);

  /// No description provided for @dateIdeas.
  ///
  /// In en, this message translates to:
  /// **'Date ideas'**
  String get dateIdeas;

  /// No description provided for @addDateIdea.
  ///
  /// In en, this message translates to:
  /// **'Add an idea'**
  String get addDateIdea;

  /// No description provided for @editDateIdea.
  ///
  /// In en, this message translates to:
  /// **'Edit idea'**
  String get editDateIdea;

  /// No description provided for @ideaTitle.
  ///
  /// In en, this message translates to:
  /// **'Idea'**
  String get ideaTitle;

  /// No description provided for @ideaDetails.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get ideaDetails;

  /// No description provided for @noDateIdeas.
  ///
  /// In en, this message translates to:
  /// **'No ideas yet. Add a restaurant, film, trip or activity.'**
  String get noDateIdeas;

  /// No description provided for @pickRandomIdea.
  ///
  /// In en, this message translates to:
  /// **'Pick at random'**
  String get pickRandomIdea;

  /// No description provided for @randomIdeaTitle.
  ///
  /// In en, this message translates to:
  /// **'How about this?'**
  String get randomIdeaTitle;

  /// No description provided for @pickAnother.
  ///
  /// In en, this message translates to:
  /// **'Pick another'**
  String get pickAnother;

  /// No description provided for @planIdea.
  ///
  /// In en, this message translates to:
  /// **'Plan it'**
  String get planIdea;

  /// No description provided for @changeIdeaDate.
  ///
  /// In en, this message translates to:
  /// **'Change date'**
  String get changeIdeaDate;

  /// No description provided for @removePlan.
  ///
  /// In en, this message translates to:
  /// **'Remove from calendar'**
  String get removePlan;

  /// No description provided for @markIdeaDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get markIdeaDone;

  /// No description provided for @markIdeaNotDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as not done'**
  String get markIdeaNotDone;

  /// No description provided for @ideaDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get ideaDone;

  /// No description provided for @deleteIdea.
  ///
  /// In en, this message translates to:
  /// **'Delete idea'**
  String get deleteIdea;

  /// No description provided for @deleteIdeaConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this idea?'**
  String get deleteIdeaConfirm;

  /// No description provided for @plannedIdeas.
  ///
  /// In en, this message translates to:
  /// **'Planned date ideas'**
  String get plannedIdeas;

  /// No description provided for @calendarDateIdea.
  ///
  /// In en, this message translates to:
  /// **'Date idea'**
  String get calendarDateIdea;

  /// No description provided for @plannedFor.
  ///
  /// In en, this message translates to:
  /// **'Planned for {date}'**
  String plannedFor(String date);

  /// No description provided for @leftSpace.
  ///
  /// In en, this message translates to:
  /// **'You left the space.'**
  String get leftSpace;

  /// No description provided for @licences.
  ///
  /// In en, this message translates to:
  /// **'Licences'**
  String get licences;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// No description provided for @restoreImport.
  ///
  /// In en, this message translates to:
  /// **'Restore from export'**
  String get restoreImport;

  /// No description provided for @restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Whose export is this?'**
  String get restoreTitle;

  /// No description provided for @restoreBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing you already have is changed or deleted. Your partner\'s memories stay on this device only and are never uploaded as yours.'**
  String get restoreBody;

  /// No description provided for @restoreMine.
  ///
  /// In en, this message translates to:
  /// **'I made it'**
  String get restoreMine;

  /// No description provided for @restoreOther.
  ///
  /// In en, this message translates to:
  /// **'Someone else did'**
  String get restoreOther;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Restored: {added}. Already here or left out: {skipped}. Missing photos: {photos}.'**
  String restoreDone(int added, int skipped, int photos);

  /// No description provided for @restoreInvalid.
  ///
  /// In en, this message translates to:
  /// **'This file is not a valid Lovely export.'**
  String get restoreInvalid;

  /// No description provided for @restoreTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This file is too large to restore.'**
  String get restoreTooLarge;

  /// No description provided for @restoreNewer.
  ///
  /// In en, this message translates to:
  /// **'This export was made by a newer version of Lovely. Update the app first.'**
  String get restoreNewer;

  /// No description provided for @restoreNotSynced.
  ///
  /// In en, this message translates to:
  /// **'Could not sync with your space, so nothing was restored. Sign in, connect to the internet and try again.'**
  String get restoreNotSynced;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore the export.'**
  String get restoreFailed;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available.'**
  String updateAvailable(String version);

  /// No description provided for @updateRequired.
  ///
  /// In en, this message translates to:
  /// **'Update to version {version} to keep using Varvara & Emi with your shared space.'**
  String updateRequired(String version);

  /// No description provided for @updateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get updateDownload;

  /// No description provided for @updateOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the browser. Download it from {url}'**
  String updateOpenFailed(String url);

  /// No description provided for @journalTitle.
  ///
  /// In en, this message translates to:
  /// **'Private journal'**
  String get journalTitle;

  /// No description provided for @journalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Only you can read these entries until you share one.'**
  String get journalSubtitle;

  /// No description provided for @journalEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get journalEmpty;

  /// No description provided for @journalWrite.
  ///
  /// In en, this message translates to:
  /// **'Write today'**
  String get journalWrite;

  /// No description provided for @editEntry.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editEntry;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @shareWithPartner.
  ///
  /// In en, this message translates to:
  /// **'Share with partner'**
  String get shareWithPartner;

  /// No description provided for @shareConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Share with your partner?'**
  String get shareConfirmTitle;

  /// No description provided for @shareConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your partner will be able to read this entry and see its photos. Making it private again cannot undo what they have already seen.'**
  String get shareConfirmBody;

  /// No description provided for @surpriseHint.
  ///
  /// In en, this message translates to:
  /// **'Surprise: your partner cannot see that it exists until the reveal date.'**
  String get surpriseHint;

  /// No description provided for @entryChangedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'This entry changed in the meantime, so nothing was saved. Open it again.'**
  String get entryChangedElsewhere;

  /// No description provided for @surpriseNeedsFutureDate.
  ///
  /// In en, this message translates to:
  /// **'The reveal date was moved to tomorrow so it stays a surprise. Save again to continue.'**
  String get surpriseNeedsFutureDate;

  /// No description provided for @appLockTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLockTitle;

  /// No description provided for @appLockHint.
  ///
  /// In en, this message translates to:
  /// **'Asks for your fingerprint, face, device PIN or Windows Hello before showing anything.'**
  String get appLockHint;

  /// No description provided for @appLockOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get appLockOff;

  /// No description provided for @appLockImmediately.
  ///
  /// In en, this message translates to:
  /// **'Lock immediately'**
  String get appLockImmediately;

  /// No description provided for @appLockUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Set up a screen lock or Windows Hello on this device first.'**
  String get appLockUnavailable;

  /// No description provided for @appLockLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get appLockLockedTitle;

  /// No description provided for @appLockLockedBody.
  ///
  /// In en, this message translates to:
  /// **'Verify it is you to open your memories.'**
  String get appLockLockedBody;

  /// No description provided for @appLockUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get appLockUnlock;

  /// No description provided for @appLockCannotVerify.
  ///
  /// In en, this message translates to:
  /// **'This device no longer has a screen lock or Windows Hello, so the app lock cannot work.'**
  String get appLockCannotVerify;

  /// No description provided for @appLockContinueWithout.
  ///
  /// In en, this message translates to:
  /// **'Turn off app lock and continue'**
  String get appLockContinueWithout;

  /// No description provided for @appLockUnlockReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock your memories'**
  String get appLockUnlockReason;

  /// No description provided for @appLockChangeReason.
  ///
  /// In en, this message translates to:
  /// **'Confirm it is you to change the app lock'**
  String get appLockChangeReason;

  /// No description provided for @appLockPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify it is you'**
  String get appLockPromptTitle;

  /// No description provided for @appLockPromptHint.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint, face or device PIN'**
  String get appLockPromptHint;

  /// No description provided for @appLockAfterMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Lock after 1 minute} other{Lock after {count} minutes}}'**
  String appLockAfterMinutes(int count);

  /// No description provided for @accentColour.
  ///
  /// In en, this message translates to:
  /// **'Accent colour'**
  String get accentColour;

  /// No description provided for @accentRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get accentRose;

  /// No description provided for @accentOcean.
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get accentOcean;

  /// No description provided for @accentForest.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get accentForest;

  /// No description provided for @accentViolet.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get accentViolet;

  /// No description provided for @homeWidgetSpecialDate.
  ///
  /// In en, this message translates to:
  /// **'A special date'**
  String get homeWidgetSpecialDate;

  /// No description provided for @homeWidgetNoDates.
  ///
  /// In en, this message translates to:
  /// **'No upcoming dates'**
  String get homeWidgetNoDates;

  /// No description provided for @homeWidgetOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the app to refresh'**
  String get homeWidgetOpen;

  /// No description provided for @homeWidgetHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden for privacy'**
  String get homeWidgetHidden;

  /// No description provided for @homeWidgetNoPhotos.
  ///
  /// In en, this message translates to:
  /// **'No photos to show yet'**
  String get homeWidgetNoPhotos;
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
      <String>['en', 'ro'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ro':
      return AppLocalizationsRo();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
