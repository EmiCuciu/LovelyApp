// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Lovely';

  @override
  String get tagline => 'Our days, our story';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navMemories => 'Memories';

  @override
  String get navDates => 'Dates';

  @override
  String get navUs => 'Us';

  @override
  String get addMemory => 'Add memory';

  @override
  String get today => 'Today';

  @override
  String get searchHint => 'Search memories...';

  @override
  String get discreet => 'Discreet';

  @override
  String get discreetPreviewHint =>
      'Hides the app preview in the app switcher and blurs the window when it loses focus. Screenshots are also blocked on Android.';

  @override
  String get discreetOn => 'Discreet on';

  @override
  String get monthHintDec => 'A quiet month, full of little things.';

  @override
  String get monthHintJan => 'A fresh month. Add your first memory.';

  @override
  String get prevMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String memoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memories',
      one: '1 memory',
    );
    return '$_temp0';
  }

  @override
  String get calendarAnniversary => 'anniversary';

  @override
  String get calendarMilestone => 'milestone';

  @override
  String get calendarPhotos => 'has photos';

  @override
  String photoPosition(int index, int total) {
    return 'Photo $index of $total';
  }

  @override
  String get sharedNote => 'Shared note';

  @override
  String get photos => 'Photos';

  @override
  String get perspectives => 'Our perspectives';

  @override
  String get perspectivesHint => 'private until both ready';

  @override
  String get capsule => 'Time capsule';

  @override
  String get noCapsule => 'No time capsule for this day';

  @override
  String get noCapsuleSub =>
      'Create one to hide a note or photo until a future date.';

  @override
  String get openCapsule => 'Open capsule';

  @override
  String get opened => 'Opened';

  @override
  String get ready => 'Ready';

  @override
  String get sealed => 'Sealed';

  @override
  String get markReady => 'Mark ready';

  @override
  String waitingForPartner(String name) {
    return 'Waiting for $name to mark ready...';
  }

  @override
  String get you => 'You';

  @override
  String get partner => 'Partner';

  @override
  String get demoPerspectiveNote =>
      'I loved how easy today felt. No plans, just us.';

  @override
  String get demoPerspectiveReply => 'Me too. I want to remember this.';

  @override
  String get allReady => 'Both perspectives revealed';

  @override
  String get capsuleOpenedToast => 'Time capsule opened';

  @override
  String get visibility => 'Visibility';

  @override
  String get visibilityShared => 'Shared';

  @override
  String get visibilityPrivate => 'Only me';

  @override
  String get visibilitySealed => 'Sealed';

  @override
  String get visibilitySecret => 'Secret capsule';

  @override
  String get save => 'Save memory';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get addPhoto => 'Photographs';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get addNote => 'Note';

  @override
  String get addMilestone => 'Milestone';

  @override
  String get addTimeCapsule => 'Time capsule';

  @override
  String get noteLabel => 'Note';

  @override
  String get capsuleMessage => 'Capsule message';

  @override
  String get once => 'once';

  @override
  String get anniversaryLabel => 'Anniversary';

  @override
  String get anniversaryNotSet => 'Set the date';

  @override
  String get anniversaryRemove => 'Remove';

  @override
  String reminderDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before',
      one: '1 day before',
    );
    return '$_temp0';
  }

  @override
  String get milestoneTitle => 'Milestone title';

  @override
  String get revealDate => 'Reveal date';

  @override
  String get visibleToPartner => 'Partner can see that a capsule exists';

  @override
  String get photoOptional => 'Photo (optional)';

  @override
  String get notePlaceholder => 'Write a small memory...';

  @override
  String get keepDemoNote => 'Leave empty to keep the demo note';

  @override
  String get photoSaved =>
      'A local photo is already saved (choose a file to replace).';

  @override
  String get photoSmall => 'Small demo photo saved locally.';

  @override
  String get savedLocally => 'Saved on this device';

  @override
  String get synced => 'Synced';

  @override
  String get saving => 'Saving...';

  @override
  String get quietDay => 'A quiet day';

  @override
  String get noMood => 'No mood yet';

  @override
  String get addPlace => 'Add a place';

  @override
  String get emptyDay =>
      'Nothing here yet. Add a photograph, a sentence, or leave this day quiet.';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '$count photo',
    );
    return '$_temp0';
  }

  @override
  String get memoriesTitle => 'On this day & memories';

  @override
  String get onThisDay => 'On this day';

  @override
  String get onThisDayTime => 'Recap time';

  @override
  String get onThisDayTitle => 'The walk that became a tradition';

  @override
  String get onThisDayBody =>
      'You grabbed hot chocolate and walked until the streets got quiet. A small day that still feels warm.';

  @override
  String get openMemory => 'Open memory';

  @override
  String get datesTitle => 'Dates & milestones';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String get milestoneKind => 'Milestone';

  @override
  String get yearly => 'yearly';

  @override
  String get monthly => 'monthly';

  @override
  String get milestoneAnniversary => 'Our anniversary';

  @override
  String get milestoneTrip => 'Trip';

  @override
  String get milestoneFirstDate => 'First date';

  @override
  String get milestoneDateNight => 'Date night';

  @override
  String get settingsTitle => 'Us';

  @override
  String get settingsSubtitle => 'Private, calm, and just for two.';

  @override
  String get privacyTitle => 'Privacy';

  @override
  String get spaceTitle => 'Space';

  @override
  String get members => 'Members';

  @override
  String get language => 'Language';

  @override
  String get appearance => 'Appearance';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get exportMemories => 'Export memories';

  @override
  String get demoData => 'Demo data';

  @override
  String get yourData => 'Your data';

  @override
  String get exportDemo => 'Export ZIP';

  @override
  String get resetDemo => 'Reset local demo';

  @override
  String get resetConfirm =>
      'Replace all local demo changes with the original seed data? Export first if you want to keep them.';

  @override
  String get exportFailed => 'Could not save export';

  @override
  String get trashTitle => 'Trash';

  @override
  String get trashSubtitle =>
      'Deleted items can be restored for 30 days, then are permanently removed.';

  @override
  String get restore => 'Restore';

  @override
  String get deleteForever => 'Delete forever';

  @override
  String get deleteForeverConfirm =>
      'Permanently delete this item? This cannot be undone.';

  @override
  String get emptyTrash => 'Empty trash';

  @override
  String get emptyTrashConfirm =>
      'Permanently delete every item in Trash? This cannot be undone.';

  @override
  String get trashEmpty => 'Trash is empty.';

  @override
  String get exportDone => 'Export saved';

  @override
  String get resetDone => 'Demo data reset';

  @override
  String get savedMoment => 'A saved moment';

  @override
  String get yourPlace => 'Your place';

  @override
  String get discreetSubtitle => 'Hides memory text and photos.';

  @override
  String get demoMemory => 'Demo memory';

  @override
  String get milestoneBanner => 'Marked as a special day';

  @override
  String get nextUp => 'Next up';

  @override
  String get welcomeTitle => 'Private memory calendar for two.';

  @override
  String get welcomeBody =>
      'A private calendar of memories for the two of you, and nobody else. Sign in to keep them in your account, or explore on this device without one.';

  @override
  String get startExploring => 'Start exploring';

  @override
  String get deleteConfirm => 'Delete this memory? It will move to Trash.';

  @override
  String get nothingToDelete => 'No saved demo content to remove';

  @override
  String get noPhotos => 'No photos yet';

  @override
  String get capsuleHidden => 'Hidden until reveal date.';

  @override
  String capsuleHiddenWithDate(String date) {
    return 'Hidden until $date.';
  }

  @override
  String capsuleWaiting(String date) {
    return 'A note is waiting for $date';
  }

  @override
  String get writing => 'Writing';

  @override
  String get revealed => 'Revealed';

  @override
  String get waiting => 'Waiting';

  @override
  String get writePerspective => 'Write';

  @override
  String get revealEarly => 'Reveal mine now';

  @override
  String partnerReady(String name) {
    return '$name is ready. It opens when you both are.';
  }

  @override
  String get arrivesWithSync => 'Arrives with the next sync.';

  @override
  String capsuleFromDay(String date) {
    return 'Open the time capsule from $date';
  }

  @override
  String get capsuleRevealed => 'Capsule opened.';

  @override
  String get wifiOnlyUploads => 'Upload photos on Wi-Fi only';

  @override
  String get wifiOnlyUploadsHint => 'Photos wait for Wi-Fi before uploading.';

  @override
  String get photoDescription => 'Photo description';

  @override
  String get photoDescriptionHint => 'What is in this photo?';

  @override
  String get addingPhoto => 'Adding photo';

  @override
  String get originalsStayOnDevice =>
      'Originals stay on this device; only a smaller copy is uploaded.';

  @override
  String exportProgress(int done, int total) {
    return 'Photos packed: $done of $total';
  }

  @override
  String lastExport(String date) {
    return 'Last export: $date';
  }

  @override
  String get neverExported => 'Not exported yet';

  @override
  String exportMissingPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos could not be included. See manifest.json.',
      one: '$count photo could not be included. See manifest.json.',
    );
    return '$_temp0';
  }

  @override
  String get saveFailed => 'Could not save photo';

  @override
  String get photoTooLarge => 'Photo is too large';

  @override
  String get pickRevealDate => 'Pick a reveal date';

  @override
  String get enterMilestoneTitle => 'Add a milestone title';

  @override
  String get monthStart => 'Demo starts at December 2026';

  @override
  String get monthEnd => 'Demo ends at January 2027';

  @override
  String demoCapsuleTitle(String date) {
    return 'Time capsule for $date';
  }

  @override
  String get demoSharedNote =>
      'We took the long way home and talked about everything.';

  @override
  String get moodCalm => 'Calm';

  @override
  String get moodHappy => 'Happy';

  @override
  String get moodLoved => 'Loved';

  @override
  String get moodExcited => 'Excited';

  @override
  String get moodTired => 'Tired';

  @override
  String get moodSad => 'Sad';

  @override
  String get dayDetails => 'Mood and place';

  @override
  String get locationName => 'Place';

  @override
  String get locationBucharest => 'Bucharest';

  @override
  String get capsuleDefaultNote => 'Open this when winter feels long.';

  @override
  String get perspectiveHintShort => 'private until both ready';

  @override
  String get startupConfigMissingTitle => 'Backend configuration is missing';

  @override
  String get startupConfigMissingBody =>
      'Lovely needs a Supabase URL and anon key to start. Nothing is bundled in the app, so the build has to inject them.';

  @override
  String get startupConfigMissingHint =>
      'Create env/test.json with the TEST project values, then start the app with:';

  @override
  String get startupConfigMissingCommand =>
      'flutter run --dart-define-from-file=env/test.json';

  @override
  String get startupEncryptionUnavailableTitle =>
      'Secure storage is unavailable';

  @override
  String get startupEncryptionUnavailableBody =>
      'Lovely could not load the encryption library for its local database, so it did not start to keep your memories protected. Reinstall the app or install the latest version. Your data was not changed.';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutEnvironment => 'Environment';

  @override
  String get environmentTestLabel => 'TEST';

  @override
  String get environmentProductionLabel => 'PRODUCTION';

  @override
  String get environmentMissingLabel => 'Not configured';

  @override
  String get environmentTestWarning => 'TEST environment';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsSubtitle =>
      'Gentle reminders only. No photos, names or note text.';

  @override
  String get notificationCapsuleReady => 'Capsule ready';

  @override
  String get notificationPerspectivesReady => 'Perspectives ready';

  @override
  String get notificationMilestoneUpcoming => 'Milestone upcoming';

  @override
  String get notificationOnThisDay => 'On this day';

  @override
  String get notificationSyncNeedsAttention => 'Sync needs attention';

  @override
  String get notificationCapsuleReadyBody =>
      'Something is waiting for you in Lovely';

  @override
  String get notificationPerspectivesReadyBody => 'Both perspectives are ready';

  @override
  String get notificationPartnerPerspectiveBody =>
      'Something is waiting for you in Lovely';

  @override
  String get notificationMilestoneUpcomingBody => 'A special day is coming up';

  @override
  String get notificationOnThisDayBody => 'An earlier memory is here';

  @override
  String get notificationSyncNeedsAttentionBody =>
      'Lovely needs your attention to sync';

  @override
  String get quietHours => 'Quiet hours';

  @override
  String get quietHoursFrom => 'From';

  @override
  String get quietHoursTo => 'To';

  @override
  String get quietHoursHint => 'Reminders wait until quiet hours end.';

  @override
  String get notificationPermissionsNeeded =>
      'Allow notifications and exact alarms to receive gentle reminders.';

  @override
  String get notificationPermissionsAction => 'Allow notifications';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get keyLossWarning =>
      'Your private key for this device was lost, so the local cache was reset. Memories already sent to the server are still there, but this version of the app cannot download them again yet. Anything not yet sent is gone.';

  @override
  String get pressBackAgainToExit => 'Press back again to exit';

  @override
  String get notificationChannelName => 'Gentle reminders';

  @override
  String get notificationChannelDescription => 'Discreet reminders from Lovely';

  @override
  String get errorCoupleFull => 'This space already has two people.';

  @override
  String get errorInviteUsed => 'This invite has already been used.';

  @override
  String get errorInviteExpired =>
      'This invite has expired. Ask for a new one.';

  @override
  String get errorInviteInvalid => 'This invite code is not valid.';

  @override
  String get errorAlreadyInCouple => 'You are already in a couple space.';

  @override
  String get errorNotAMember => 'You are not a member of this space.';

  @override
  String get errorNotAuthenticated => 'Please sign in to continue.';

  @override
  String get errorStorageFull =>
      'Cloud photo storage is full. Photos stay on this device.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String get errorPermissionDenied => 'The server did not allow this change.';

  @override
  String get errorInvalidData => 'The server could not accept this content.';

  @override
  String get errorEntryPurged =>
      'This memory was permanently deleted elsewhere. Your copy is kept only on this device.';

  @override
  String get syncSavedOnDevice => 'Saved on this device';

  @override
  String get syncSyncing => 'Syncing';

  @override
  String get syncSynced => 'Synced';

  @override
  String get syncNeedsAttention => 'Needs attention';

  @override
  String syncFailedBanner(String reason) {
    return 'Some changes could not be synced. $reason';
  }

  @override
  String get syncRetry => 'Try again';

  @override
  String get filterDates => 'Dates';

  @override
  String get filterAuthor => 'Author';

  @override
  String get filterAnyAuthor => 'Anyone';

  @override
  String get filterVisibility => 'Visibility';

  @override
  String get filterAnyVisibility => 'Any visibility';

  @override
  String get filterHasPhotos => 'Has photos';

  @override
  String get filterMilestones => 'Milestones';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get noResults => 'No memories match your search.';

  @override
  String get errorBackendUnreachable =>
      'Cloud sync cannot be reached right now.';

  @override
  String get syncPausedBanner =>
      'Sync is paused until your partner is confirmed. What you write stays on this device.';

  @override
  String get syncPausedConfirm => 'Confirm partner';

  @override
  String get cloudPausedBanner =>
      'Cloud sync paused; your memories are safe on this device.';

  @override
  String get storageTitle => 'Storage';

  @override
  String get storageOnDevice => 'On this device';

  @override
  String get storageUploaded => 'Uploaded photos (estimate)';

  @override
  String storageOfLimit(String used, String limit) {
    return '$used of $limit';
  }

  @override
  String storageMegabytes(String size) {
    return '$size MB';
  }

  @override
  String get storageNearLimit => 'Cloud photo storage is almost full.';

  @override
  String get storageFull => 'Cloud photo storage is full.';

  @override
  String get signIn => 'Sign in';

  @override
  String get signOut => 'Sign out';

  @override
  String get createAccount => 'Create account';

  @override
  String get accountTitle => 'Account';

  @override
  String get notSignedIn => 'Not signed in. Your memories stay on this device.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get displayName => 'Display name';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get sendResetEmail => 'Send reset email';

  @override
  String get newPassword => 'New password';

  @override
  String get savePassword => 'Save password';

  @override
  String get changeEmail => 'Change email';

  @override
  String get haveCode => 'Enter a code from an email';

  @override
  String get enterCode => 'Enter the code';

  @override
  String get enterCodeHint =>
      'Check your email. Open the link on this device, or type the code here.';

  @override
  String get code => 'Code from the email';

  @override
  String get confirmCode => 'Confirm';

  @override
  String get emailChanged => 'Your email was changed.';

  @override
  String confirmOtherAddress(String email) {
    return 'Code accepted. Now enter the code sent to $email.';
  }

  @override
  String get firstAccountHint =>
      'Memories already on this device belong to the first account that signs in here.';

  @override
  String get backToApp => 'Back to the app';

  @override
  String get coupleSetupTitle => 'Couple space';

  @override
  String get coupleSetupBody =>
      'Create your couple space and invite your partner, or join with the code they sent you. Until both of you are connected, your memories stay on this device.';

  @override
  String get coupleCreate => 'Create our space';

  @override
  String get coupleJoin => 'Join with a code';

  @override
  String get coupleName => 'Space name (optional)';

  @override
  String get coupleAnniversary => 'Anniversary (optional)';

  @override
  String get coupleTimezone => 'Timezone';

  @override
  String get inviteCode => 'Invite code or link';

  @override
  String inviteShownOnce(int hours) {
    return 'Send this to your partner. It is shown only now, works once and expires after $hours hours.';
  }

  @override
  String get inviteCopy => 'Copy';

  @override
  String get inviteCopied => 'Invite copied';

  @override
  String get inviteShare => 'Share';

  @override
  String get inviteNew => 'New invite';

  @override
  String get inviteWaiting =>
      'Waiting for your partner to join. A new invite cancels the previous one.';

  @override
  String get coupleCheck => 'Check again';

  @override
  String coupleConfirmBody(String name) {
    return 'You are connected with $name. Is this your partner? Nothing is shared until you confirm.';
  }

  @override
  String get couplePartner => 'your partner';

  @override
  String get coupleLocalContent =>
      'This device already has memories from before pairing.';

  @override
  String get coupleKeepUpload => 'Confirm and upload them';

  @override
  String get coupleKeepLocal => 'Confirm, keep them only on this device';

  @override
  String get coupleConfirm => 'Confirm connection';

  @override
  String get continueForNow => 'Continue for now';

  @override
  String get signOutUnsynced =>
      'Some changes on this device are not in your account yet. They stay on this device; signing out does not delete them.';

  @override
  String get validationEmail => 'Enter a valid email address.';

  @override
  String get validationRequired => 'This field is required.';

  @override
  String get errorInvalidCredentials => 'The email or password is not correct.';

  @override
  String get errorEmailNotConfirmed =>
      'Confirm your email first, using the link or the code we sent.';

  @override
  String get errorEmailExists => 'An account with this email already exists.';

  @override
  String get errorWeakPassword =>
      'That password is too weak. Use a longer one.';

  @override
  String get errorSamePassword =>
      'Choose a password different from the old one.';

  @override
  String get errorCodeInvalid => 'That code is wrong or has expired.';

  @override
  String get errorRateLimited =>
      'Too many attempts. Wait a while and try again.';

  @override
  String get errorLinkInvalid =>
      'That link is no longer valid. Ask for a new email, or type the code from it.';

  @override
  String get errorOtherAccount =>
      'The memories on this device belong to another account. Sign in with that account.';

  @override
  String validationPasswordLength(int count) {
    return 'Use at least $count characters.';
  }

  @override
  String validationCode(int count) {
    return 'Enter the $count-digit code.';
  }

  @override
  String get previousPhoto => 'Previous photo';

  @override
  String get nextPhoto => 'Next photo';

  @override
  String get useAsHeader => 'Use as header';

  @override
  String get headerPhoto => 'Header photo';

  @override
  String get errorRevisionConflict =>
      'This text was changed on another device.';

  @override
  String get conflictHeading => 'Your version, not applied';

  @override
  String get restoredNotice =>
      'An item in your trash was restored because it was edited or restored on another device.';

  @override
  String get earlierVersion => 'Earlier version';

  @override
  String get keepMine => 'Keep mine';

  @override
  String get keepTheirs => 'Keep theirs';

  @override
  String get keepBoth => 'Keep both';

  @override
  String get textVersionsTitle => 'Text versions';

  @override
  String get textVersionsEmpty => 'No other versions yet.';

  @override
  String get conflictBanner =>
      'Some changes from another device need your attention.';

  @override
  String get conflictReview => 'Review';

  @override
  String get profileTitle => 'Your profile';

  @override
  String get profileName => 'Display name';

  @override
  String get profileNameRequired => 'Enter a name.';

  @override
  String get changeAvatar => 'Change photo';

  @override
  String get avatarFailed => 'That photo could not be used.';

  @override
  String get saveDetails => 'Save';

  @override
  String get detailsSaved => 'Saved.';

  @override
  String get timezoneInvalid => 'Use a timezone such as Europe/Bucharest.';

  @override
  String get errorReauthenticationRequired =>
      'Enter your password again and retry.';

  @override
  String get errorNoPartner => 'There is no partner to remove.';

  @override
  String get errorReplacementPending => 'A removal request is already open.';

  @override
  String get errorReplacementNotReady =>
      'The waiting period has not ended yet.';

  @override
  String get errorReplacementNotFound => 'There is no open removal request.';

  @override
  String get partnerInvite => 'Invite a new partner';

  @override
  String get partnerLost => 'My partner lost access';

  @override
  String get partnerLostBody =>
      'If your partner can no longer sign in, you can remove them after a waiting period. They are told in the app and can stop it until you confirm. You never see their private memories, and whoever joins next sees nothing from before joining.';

  @override
  String get partnerLostStart => 'Start the waiting period';

  @override
  String partnerRemovalPending(String ready, String expires) {
    return 'Removal requested. You can confirm from $ready until $expires.';
  }

  @override
  String get partnerRemovalCancel => 'Cancel the request';

  @override
  String get partnerRemove => 'Remove partner';

  @override
  String get partnerRemoveBody =>
      'Your partner will be removed from the space now. They can come back only with a new invite and will not see earlier memories.';

  @override
  String partnerRemovalWarning(String ready) {
    return 'Your partner asked to remove you from this space. Unless you stop it, they can do so from $ready.';
  }

  @override
  String get partnerRemovalKeep => 'Keep me in this space';

  @override
  String get leaveSpace => 'Leave space';

  @override
  String get leaveSpaceWarning =>
      'You will stop syncing with your partner and lose access to the shared space online. Your partner keeps what you have already shared. Memories on this device are kept. Changes not yet synced will not reach your partner. To come back you need a new invite. Export your memories first if you want a copy.';

  @override
  String get exportFirst => 'Export first';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountWarning =>
      'This permanently deletes your account. Your private, sealed and capsule memories, your trash and your photos in the cloud are removed. Memories you shared stay with your partner, with their photos but without your name. If you have no partner in your space, everything online is removed. Memories on this device are kept. This cannot be undone. Export your memories first if you want a copy.';

  @override
  String get deleteAccountContinue => 'Continue';

  @override
  String get deleteAccountWord => 'DELETE';

  @override
  String deleteAccountType(String word) {
    return 'Type $word to confirm';
  }

  @override
  String get deleteAccountConfirm => 'Delete forever';

  @override
  String get accountDeleted => 'Your account was deleted.';

  @override
  String get forgetAccount => 'Forget previous account';

  @override
  String get forgetAccountWarning =>
      'Use this only if the previous account was deleted or you no longer want it on this device. Its memories stay on this device and are never uploaded to another account. Anything it had not synced yet stays only here.';

  @override
  String get addComment => 'Comment';

  @override
  String get writeComment => 'Write a comment';

  @override
  String get editComment => 'Edit comment';

  @override
  String get deleteComment => 'Delete comment';

  @override
  String get deleteCommentConfirm => 'Delete this comment?';

  @override
  String get addHeart => 'Add a heart';

  @override
  String get removeHeart => 'Remove your heart';

  @override
  String heartsFrom(String names) {
    return 'Hearts from $names';
  }

  @override
  String get dateIdeas => 'Date ideas';

  @override
  String get addDateIdea => 'Add an idea';

  @override
  String get editDateIdea => 'Edit idea';

  @override
  String get ideaTitle => 'Idea';

  @override
  String get ideaDetails => 'Details (optional)';

  @override
  String get noDateIdeas =>
      'No ideas yet. Add a restaurant, film, trip or activity.';

  @override
  String get pickRandomIdea => 'Pick at random';

  @override
  String get randomIdeaTitle => 'How about this?';

  @override
  String get pickAnother => 'Pick another';

  @override
  String get planIdea => 'Plan it';

  @override
  String get changeIdeaDate => 'Change date';

  @override
  String get removePlan => 'Remove from calendar';

  @override
  String get markIdeaDone => 'Mark as done';

  @override
  String get markIdeaNotDone => 'Mark as not done';

  @override
  String get ideaDone => 'Done';

  @override
  String get deleteIdea => 'Delete idea';

  @override
  String get deleteIdeaConfirm => 'Delete this idea?';

  @override
  String get plannedIdeas => 'Planned date ideas';

  @override
  String get calendarDateIdea => 'Date idea';

  @override
  String plannedFor(String date) {
    return 'Planned for $date';
  }

  @override
  String get leftSpace => 'You left the space.';

  @override
  String get licences => 'Licences';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get restoreImport => 'Restore from export';

  @override
  String get restoreTitle => 'Whose export is this?';

  @override
  String get restoreBody =>
      'Nothing you already have is changed or deleted. Your partner\'s memories stay on this device only and are never uploaded as yours.';

  @override
  String get restoreMine => 'I made it';

  @override
  String get restoreOther => 'Someone else did';

  @override
  String restoreDone(int added, int skipped, int photos) {
    return 'Restored: $added. Already here or left out: $skipped. Missing photos: $photos.';
  }

  @override
  String get restoreInvalid => 'This file is not a valid Lovely export.';

  @override
  String get restoreTooLarge => 'This file is too large to restore.';

  @override
  String get restoreNewer =>
      'This export was made by a newer version of Lovely. Update the app first.';

  @override
  String get restoreNotSynced =>
      'Could not sync with your space, so nothing was restored. Sign in, connect to the internet and try again.';

  @override
  String get restoreFailed => 'Could not restore the export.';

  @override
  String updateAvailable(String version) {
    return 'Version $version is available.';
  }

  @override
  String updateRequired(String version) {
    return 'Update to version $version to keep using Varvara & Emi with your shared space.';
  }

  @override
  String get updateDownload => 'Download';

  @override
  String updateOpenFailed(String url) {
    return 'Could not open the browser. Download it from $url';
  }

  @override
  String get journalTitle => 'Private journal';

  @override
  String get journalSubtitle =>
      'Only you can read these entries until you share one.';

  @override
  String get journalEmpty => 'Nothing here yet.';

  @override
  String get journalWrite => 'Write today';

  @override
  String get editEntry => 'Edit';

  @override
  String get share => 'Share';

  @override
  String get shareWithPartner => 'Share with partner';

  @override
  String get shareConfirmTitle => 'Share with your partner?';

  @override
  String get shareConfirmBody =>
      'Your partner will be able to read this entry and see its photos. Making it private again cannot undo what they have already seen.';

  @override
  String get surpriseHint =>
      'Surprise: your partner cannot see that it exists until the reveal date.';

  @override
  String get entryChangedElsewhere =>
      'This entry changed in the meantime, so nothing was saved. Open it again.';

  @override
  String get surpriseNeedsFutureDate =>
      'The reveal date was moved to tomorrow so it stays a surprise. Save again to continue.';

  @override
  String get appLockTitle => 'App lock';

  @override
  String get appLockHint =>
      'Asks for your fingerprint, face, device PIN or Windows Hello before showing anything.';

  @override
  String get appLockOff => 'Off';

  @override
  String get appLockImmediately => 'Lock immediately';

  @override
  String get appLockUnavailable =>
      'Set up a screen lock or Windows Hello on this device first.';

  @override
  String get appLockLockedTitle => 'Locked';

  @override
  String get appLockLockedBody => 'Verify it is you to open your memories.';

  @override
  String get appLockUnlock => 'Unlock';

  @override
  String get appLockCannotVerify =>
      'This device no longer has a screen lock or Windows Hello, so the app lock cannot work.';

  @override
  String get appLockContinueWithout => 'Turn off app lock and continue';

  @override
  String get appLockUnlockReason => 'Unlock your memories';

  @override
  String get appLockChangeReason => 'Confirm it is you to change the app lock';

  @override
  String get appLockPromptTitle => 'Verify it is you';

  @override
  String get appLockPromptHint => 'Fingerprint, face or device PIN';

  @override
  String appLockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lock after $count minutes',
      one: 'Lock after 1 minute',
    );
    return '$_temp0';
  }

  @override
  String get accentColour => 'Accent colour';

  @override
  String get accentRose => 'Rose';

  @override
  String get accentOcean => 'Ocean';

  @override
  String get accentForest => 'Forest';

  @override
  String get accentViolet => 'Violet';

  @override
  String get homeWidgetSpecialDate => 'A special date';

  @override
  String get homeWidgetNoDates => 'No upcoming dates';

  @override
  String get homeWidgetOpen => 'Open the app to refresh';

  @override
  String get homeWidgetHidden => 'Hidden for privacy';

  @override
  String get homeWidgetNoPhotos => 'No photos to show yet';
}
