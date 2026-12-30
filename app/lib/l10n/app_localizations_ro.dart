// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Romanian Moldavian Moldovan (`ro`).
class AppLocalizationsRo extends AppLocalizations {
  AppLocalizationsRo([String locale = 'ro']) : super(locale);

  @override
  String get appTitle => 'Lovely';

  @override
  String get tagline => 'Zilele noastre, povestea noastră';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navMemories => 'Amintiri';

  @override
  String get navDates => 'Date';

  @override
  String get navUs => 'Noi';

  @override
  String get addMemory => 'Adaugă amintire';

  @override
  String get today => 'Azi';

  @override
  String get searchHint => 'Caută amintiri...';

  @override
  String get discreet => 'Discret';

  @override
  String get discreetPreviewHint =>
      'Ascunde previzualizarea aplicației din lista de aplicații recente și estompează fereastra când pierde focusul. Capturile de ecran sunt blocate și pe Android.';

  @override
  String get discreetOn => 'Discret activ';

  @override
  String get monthHintDec => 'O lună liniștită, plină de lucruri mici.';

  @override
  String get monthHintJan => 'O lună nouă. Adaugă prima amintire.';

  @override
  String get prevMonth => 'Luna anterioară';

  @override
  String get nextMonth => 'Luna următoare';

  @override
  String memoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de amintiri',
      few: '$count amintiri',
      one: 'o amintire',
    );
    return '$_temp0';
  }

  @override
  String get calendarAnniversary => 'aniversare';

  @override
  String get calendarMilestone => 'moment important';

  @override
  String get calendarPhotos => 'are fotografii';

  @override
  String photoPosition(int index, int total) {
    return 'Fotografia $index din $total';
  }

  @override
  String get sharedNote => 'Notă partajată';

  @override
  String get photos => 'Fotografii';

  @override
  String get perspectives => 'Perspectivele noastre';

  @override
  String get perspectivesHint => 'private până când ambele sunt gata';

  @override
  String get capsule => 'Capsulă temporală';

  @override
  String get noCapsule => 'Nicio capsulă pentru această zi';

  @override
  String get noCapsuleSub =>
      'Creează una pentru a ascunde o notă sau o fotografie până într-o dată viitoare.';

  @override
  String get openCapsule => 'Deschide capsula';

  @override
  String get opened => 'Deschisă';

  @override
  String get ready => 'Gata';

  @override
  String get sealed => 'Sigilat';

  @override
  String get markReady => 'Marchează gata';

  @override
  String waitingForPartner(String name) {
    return 'Aștept ca $name să marcheze gata…';
  }

  @override
  String get you => 'Tu';

  @override
  String get partner => 'Partener';

  @override
  String get demoPerspectiveNote =>
      'Mă bucur că am avut această zi. Fără planuri, doar noi.';

  @override
  String get demoPerspectiveReply => 'Și eu. Vreau să-mi amintesc.';

  @override
  String get allReady => 'Ambele perspective dezvăluite';

  @override
  String get capsuleOpenedToast => 'Capsulă deschisă';

  @override
  String get visibility => 'Vizibilitate';

  @override
  String get visibilityShared => 'Partajat';

  @override
  String get visibilityPrivate => 'Doar eu';

  @override
  String get visibilitySealed => 'Sigilat';

  @override
  String get visibilitySecret => 'Capsulă secretă';

  @override
  String get save => 'Salvează amintirea';

  @override
  String get cancel => 'Anulează';

  @override
  String get delete => 'Șterge';

  @override
  String get addPhoto => 'Fotografii';

  @override
  String get removePhoto => 'Elimină fotografia';

  @override
  String get addNote => 'Notă';

  @override
  String get addMilestone => 'Eveniment';

  @override
  String get addTimeCapsule => 'Capsulă temporală';

  @override
  String get noteLabel => 'Notă';

  @override
  String get capsuleMessage => 'Mesaj pentru capsulă';

  @override
  String get once => 'o singură dată';

  @override
  String get anniversaryLabel => 'Aniversare';

  @override
  String get anniversaryNotSet => 'Alege data';

  @override
  String get anniversaryRemove => 'Elimină';

  @override
  String reminderDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cu $count de zile înainte',
      few: 'Cu $count zile înainte',
      one: 'Cu 1 zi înainte',
    );
    return '$_temp0';
  }

  @override
  String get milestoneTitle => 'Titlul evenimentului';

  @override
  String get revealDate => 'Data dezvăluirii';

  @override
  String get visibleToPartner => 'Partenerul vede că există o capsulă';

  @override
  String get photoOptional => 'Fotografie (opțional)';

  @override
  String get notePlaceholder => 'Scrie o amintire mică...';

  @override
  String get keepDemoNote => 'Lasă gol ca să păstrezi nota demo';

  @override
  String get photoSaved =>
      'O fotografie locală este deja salvată (alegi fișierul ca să o înlocuiești).';

  @override
  String get photoSmall => 'Fotografie demo mică, salvată local.';

  @override
  String get savedLocally => 'Salvat pe acest dispozitiv';

  @override
  String get synced => 'Sincronizat';

  @override
  String get saving => 'Se salvează...';

  @override
  String get quietDay => 'O zi liniștită';

  @override
  String get noMood => 'Fără stare';

  @override
  String get addPlace => 'Adaugă un loc';

  @override
  String get emptyDay =>
      'Nimic aici încă. Adaugă o fotografie, o propoziție sau lasă ziua tăcută.';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de fotografii',
      few: '$count fotografii',
      one: '$count fotografie',
    );
    return '$_temp0';
  }

  @override
  String get memoriesTitle => 'În această zi și amintiri';

  @override
  String get onThisDay => 'În această zi';

  @override
  String get onThisDayTime => 'Ora rezumatului';

  @override
  String get onThisDayTitle => 'Plimbarea care a devenit tradiție';

  @override
  String get onThisDayBody =>
      'Ai luat ciocolată caldă și ați mers până s-au liniștit străzile. O zi mică, dar încă caldă.';

  @override
  String get openMemory => 'Deschide amintirea';

  @override
  String get datesTitle => 'Date și evenimente';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de zile',
      few: '$count zile',
      one: '$count zi',
    );
    return '$_temp0';
  }

  @override
  String get milestoneKind => 'Eveniment';

  @override
  String get yearly => 'anual';

  @override
  String get monthly => 'lunar';

  @override
  String get milestoneAnniversary => 'Aniversarea noastră';

  @override
  String get milestoneTrip => 'Călătorie';

  @override
  String get milestoneFirstDate => 'Prima întâlnire';

  @override
  String get milestoneDateNight => 'Seară împreună';

  @override
  String get settingsTitle => 'Noi';

  @override
  String get settingsSubtitle => 'Privat, calm, doar pentru doi.';

  @override
  String get privacyTitle => 'Confidențialitate';

  @override
  String get spaceTitle => 'Spațiu';

  @override
  String get members => 'Membri';

  @override
  String get language => 'Limbă';

  @override
  String get appearance => 'Aspect';

  @override
  String get light => 'Luminos';

  @override
  String get dark => 'Întunecat';

  @override
  String get exportMemories => 'Exportă amintirile';

  @override
  String get demoData => 'Date demo';

  @override
  String get yourData => 'Datele tale';

  @override
  String get exportDemo => 'Exportă ZIP';

  @override
  String get resetDemo => 'Resetează demo';

  @override
  String get resetConfirm =>
      'Înlocuiești toate modificările locale cu datele demo inițiale? Exportă întâi dacă vrei să le păstrezi.';

  @override
  String get exportFailed => 'Exportul nu a putut fi salvat';

  @override
  String get trashTitle => 'Coș';

  @override
  String get trashSubtitle =>
      'Elementele șterse pot fi restaurate 30 de zile, apoi sunt eliminate definitiv.';

  @override
  String get restore => 'Restaurează';

  @override
  String get deleteForever => 'Șterge definitiv';

  @override
  String get deleteForeverConfirm =>
      'Ștergi definitiv acest element? Acțiunea nu poate fi anulată.';

  @override
  String get emptyTrash => 'Golește coșul';

  @override
  String get emptyTrashConfirm =>
      'Ștergi definitiv toate elementele din Coș? Acțiunea nu poate fi anulată.';

  @override
  String get trashEmpty => 'Coșul este gol.';

  @override
  String get exportDone => 'Exportul a fost salvat';

  @override
  String get resetDone => 'Datele demo au fost resetate';

  @override
  String get savedMoment => 'Un moment salvat';

  @override
  String get yourPlace => 'Locul tău';

  @override
  String get discreetSubtitle => 'Ascunde textul și fotografiile amintirilor.';

  @override
  String get demoMemory => 'Amintire demo';

  @override
  String get milestoneBanner => 'Marcat ca zi specială';

  @override
  String get nextUp => 'Urmează';

  @override
  String get welcomeTitle => 'Calendar privat de amintiri pentru doi.';

  @override
  String get welcomeBody =>
      'Un calendar privat de amintiri pentru voi doi și nimeni altcineva. Conectează-te ca să le păstrezi în cont sau explorează pe acest dispozitiv fără cont.';

  @override
  String get startExploring => 'Începe explorarea';

  @override
  String get deleteConfirm => 'Ștergi această amintire? Va merge în Coș.';

  @override
  String get nothingToDelete => 'Niciun conținut demo salvat de șters';

  @override
  String get noPhotos => 'Nicio fotografie încă';

  @override
  String get capsuleHidden => 'Ascunsă până la data dezvăluirii.';

  @override
  String capsuleHiddenWithDate(String date) {
    return 'Ascunsă până la $date.';
  }

  @override
  String capsuleWaiting(String date) {
    return 'O notă așteaptă pentru $date';
  }

  @override
  String get writing => 'Se scrie';

  @override
  String get revealed => 'Dezvăluit';

  @override
  String get waiting => 'În așteptare';

  @override
  String get writePerspective => 'Scrie';

  @override
  String get revealEarly => 'Dezvăluie acum ce am scris';

  @override
  String partnerReady(String name) {
    return '$name a terminat. Se deschide când sunteți gata amândoi.';
  }

  @override
  String get arrivesWithSync => 'Ajunge la următoarea sincronizare.';

  @override
  String capsuleFromDay(String date) {
    return 'Deschide capsula timpului din $date';
  }

  @override
  String get capsuleRevealed => 'Capsula a fost deschisă.';

  @override
  String get wifiOnlyUploads => 'Încarcă fotografiile doar pe Wi-Fi';

  @override
  String get wifiOnlyUploadsHint =>
      'Fotografiile așteaptă o rețea Wi-Fi înainte de încărcare.';

  @override
  String get photoDescription => 'Descrierea fotografiei';

  @override
  String get photoDescriptionHint => 'Ce se vede în fotografie?';

  @override
  String get addingPhoto => 'Se adaugă fotografia';

  @override
  String get originalsStayOnDevice =>
      'Originalele rămân pe acest dispozitiv; se încarcă doar o copie mai mică.';

  @override
  String exportProgress(int done, int total) {
    return 'Fotografii adăugate: $done din $total';
  }

  @override
  String lastExport(String date) {
    return 'Ultimul export: $date';
  }

  @override
  String get neverExported => 'Încă niciun export';

  @override
  String exportMissingPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de fotografii nu au putut fi incluse. Vezi manifest.json.',
      few: '$count fotografii nu au putut fi incluse. Vezi manifest.json.',
      one: '$count fotografie nu a putut fi inclusă. Vezi manifest.json.',
    );
    return '$_temp0';
  }

  @override
  String get saveFailed => 'Fotografia nu a putut fi salvată';

  @override
  String get photoTooLarge => 'Fotografia este prea mare';

  @override
  String get pickRevealDate => 'Alege o dată de dezvăluire';

  @override
  String get enterMilestoneTitle => 'Adaugă un titlu evenimentului';

  @override
  String get monthStart => 'Demo începe la decembrie 2026';

  @override
  String get monthEnd => 'Demo se termină la ianuarie 2027';

  @override
  String demoCapsuleTitle(String date) {
    return 'Capsulă pentru $date';
  }

  @override
  String get demoSharedNote =>
      'Am mers pe drumul cel lung și am vorbit despre tot.';

  @override
  String get moodCalm => 'Calm';

  @override
  String get moodHappy => 'Bucurie';

  @override
  String get moodLoved => 'Iubire';

  @override
  String get moodExcited => 'Entuziasm';

  @override
  String get moodTired => 'Oboseală';

  @override
  String get moodSad => 'Tristețe';

  @override
  String get dayDetails => 'Stare și loc';

  @override
  String get locationName => 'Loc';

  @override
  String get locationBucharest => 'București';

  @override
  String get capsuleDefaultNote => 'Deschide când iarna pare lungă.';

  @override
  String get perspectiveHintShort => 'private până când ambele sunt gata';

  @override
  String get startupConfigMissingTitle => 'Lipsește configurarea backendului';

  @override
  String get startupConfigMissingBody =>
      'Lovely are nevoie de URL-ul Supabase și de cheia anon pentru a porni. Nimic nu este inclus în aplicație, așa că buildul trebuie să le injecteze.';

  @override
  String get startupConfigMissingHint =>
      'Creează env/test.json cu valorile proiectului TEST, apoi pornește aplicația cu:';

  @override
  String get startupConfigMissingCommand =>
      'flutter run --dart-define-from-file=env/test.json';

  @override
  String get startupEncryptionUnavailableTitle =>
      'Stocarea securizată nu este disponibilă';

  @override
  String get startupEncryptionUnavailableBody =>
      'Lovely nu a putut încărca biblioteca de criptare pentru baza de date locală, așa că nu a pornit, pentru a-ți păstra amintirile protejate. Reinstalează aplicația sau instalează ultima versiune. Datele tale nu au fost modificate.';

  @override
  String get aboutTitle => 'Despre';

  @override
  String get aboutEnvironment => 'Mediu';

  @override
  String get environmentTestLabel => 'TEST';

  @override
  String get environmentProductionLabel => 'PRODUCȚIE';

  @override
  String get environmentMissingLabel => 'Neconfigurat';

  @override
  String get environmentTestWarning => 'Mediu TEST';

  @override
  String get notificationsTitle => 'Notificări';

  @override
  String get notificationsSubtitle =>
      'Doar mementouri blânde. Fără fotografii, nume sau text de notițe.';

  @override
  String get notificationCapsuleReady => 'Capsulă gata';

  @override
  String get notificationPerspectivesReady => 'Perspective gata';

  @override
  String get notificationMilestoneUpcoming => 'Eveniment viitor';

  @override
  String get notificationOnThisDay => 'În această zi';

  @override
  String get notificationSyncNeedsAttention => 'Sincronizare necesită atenție';

  @override
  String get notificationCapsuleReadyBody => 'Ceva te așteaptă în Lovely';

  @override
  String get notificationPerspectivesReadyBody =>
      'Ambele perspective sunt gata';

  @override
  String get notificationPartnerPerspectiveBody => 'Ceva te așteaptă în Lovely';

  @override
  String get notificationMilestoneUpcomingBody => 'O zi specială se apropie';

  @override
  String get notificationOnThisDayBody => 'O amintire mai veche este aici';

  @override
  String get notificationSyncNeedsAttentionBody =>
      'Lovely are nevoie de atenția ta pentru sincronizare';

  @override
  String get quietHours => 'Ore liniștite';

  @override
  String get quietHoursFrom => 'De la';

  @override
  String get quietHoursTo => 'Până la';

  @override
  String get quietHoursHint =>
      'Mementourile așteaptă până se termină orele liniștite.';

  @override
  String get notificationPermissionsNeeded =>
      'Permite notificările și alarmele exacte pentru a primi mementouri blânde.';

  @override
  String get notificationPermissionsAction => 'Permite notificări';

  @override
  String get dismiss => 'Închide';

  @override
  String get keyLossWarning =>
      'Cheia privată de pe acest dispozitiv s-a pierdut, așa că memoria locală a fost resetată. Amintirile deja trimise pe server sunt încă acolo, dar această versiune a aplicației nu le poate descărca din nou deocamdată. Tot ce nu a fost trimis s-a pierdut.';

  @override
  String get pressBackAgainToExit => 'Apasă din nou înapoi pentru a ieși';

  @override
  String get notificationChannelName => 'Mementouri blânde';

  @override
  String get notificationChannelDescription =>
      'Mementouri discrete de la Lovely';

  @override
  String get errorCoupleFull => 'Acest spațiu are deja două persoane.';

  @override
  String get errorInviteUsed => 'Această invitație a fost deja folosită.';

  @override
  String get errorInviteExpired =>
      'Această invitație a expirat. Cere una nouă.';

  @override
  String get errorInviteInvalid => 'Codul de invitație nu este valid.';

  @override
  String get errorAlreadyInCouple => 'Ești deja într-un spațiu de cuplu.';

  @override
  String get errorNotAMember => 'Nu ești membru al acestui spațiu.';

  @override
  String get errorNotAuthenticated => 'Autentifică-te pentru a continua.';

  @override
  String get errorStorageFull =>
      'Spațiul pentru fotografii din cloud este plin. Fotografiile rămân pe acest dispozitiv.';

  @override
  String get errorUnknown => 'Ceva nu a mers bine. Încearcă din nou.';

  @override
  String get errorPermissionDenied =>
      'Serverul nu a permis această modificare.';

  @override
  String get errorInvalidData => 'Serverul nu a putut accepta acest conținut.';

  @override
  String get errorEntryPurged =>
      'Această amintire a fost ștearsă definitiv de pe alt dispozitiv. Copia ta rămâne doar pe acest dispozitiv.';

  @override
  String get syncSavedOnDevice => 'Salvat pe acest dispozitiv';

  @override
  String get syncSyncing => 'Se sincronizează';

  @override
  String get syncSynced => 'Sincronizat';

  @override
  String get syncNeedsAttention => 'Necesită atenție';

  @override
  String syncFailedBanner(String reason) {
    return 'Unele modificări nu au putut fi sincronizate. $reason';
  }

  @override
  String get syncRetry => 'Încearcă din nou';

  @override
  String get filterDates => 'Perioadă';

  @override
  String get filterAuthor => 'Autor';

  @override
  String get filterAnyAuthor => 'Oricine';

  @override
  String get filterVisibility => 'Vizibilitate';

  @override
  String get filterAnyVisibility => 'Orice vizibilitate';

  @override
  String get filterHasPhotos => 'Cu fotografii';

  @override
  String get filterMilestones => 'Momente importante';

  @override
  String get clearFilters => 'Șterge filtrele';

  @override
  String get noResults => 'Nicio amintire nu se potrivește căutării.';

  @override
  String get errorBackendUnreachable =>
      'Sincronizarea în cloud nu poate fi contactată acum.';

  @override
  String get syncPausedBanner =>
      'Sincronizarea este în pauză până când partenerul este confirmat. Ce scrii rămâne pe acest dispozitiv.';

  @override
  String get syncPausedConfirm => 'Confirmă partenerul';

  @override
  String get cloudPausedBanner =>
      'Sincronizarea în cloud este în pauză; amintirile tale sunt în siguranță pe acest dispozitiv.';

  @override
  String get storageTitle => 'Spațiu de stocare';

  @override
  String get storageOnDevice => 'Pe acest dispozitiv';

  @override
  String get storageUploaded => 'Fotografii încărcate (estimare)';

  @override
  String storageOfLimit(String used, String limit) {
    return '$used din $limit';
  }

  @override
  String storageMegabytes(String size) {
    return '$size MB';
  }

  @override
  String get storageNearLimit =>
      'Spațiul pentru fotografii din cloud este aproape plin.';

  @override
  String get storageFull => 'Spațiul pentru fotografii din cloud este plin.';

  @override
  String get signIn => 'Conectare';

  @override
  String get signOut => 'Deconectare';

  @override
  String get createAccount => 'Creează cont';

  @override
  String get accountTitle => 'Cont';

  @override
  String get notSignedIn =>
      'Nu ești conectat. Amintirile rămân pe acest dispozitiv.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Parolă';

  @override
  String get displayName => 'Nume afișat';

  @override
  String get forgotPassword => 'Ai uitat parola?';

  @override
  String get resetPassword => 'Resetare parolă';

  @override
  String get sendResetEmail => 'Trimite emailul de resetare';

  @override
  String get newPassword => 'Parolă nouă';

  @override
  String get savePassword => 'Salvează parola';

  @override
  String get changeEmail => 'Schimbă emailul';

  @override
  String get haveCode => 'Introdu un cod primit pe email';

  @override
  String get enterCode => 'Introdu codul';

  @override
  String get enterCodeHint =>
      'Verifică emailul. Deschide linkul pe acest dispozitiv sau scrie codul aici.';

  @override
  String get code => 'Codul din email';

  @override
  String get confirmCode => 'Confirmă';

  @override
  String get emailChanged => 'Emailul a fost schimbat.';

  @override
  String confirmOtherAddress(String email) {
    return 'Cod acceptat. Acum introdu codul trimis la $email.';
  }

  @override
  String get firstAccountHint =>
      'Amintirile de pe acest dispozitiv aparțin primului cont care se conectează aici.';

  @override
  String get backToApp => 'Înapoi la aplicație';

  @override
  String get coupleSetupTitle => 'Spațiul cuplului';

  @override
  String get coupleSetupBody =>
      'Creează spațiul vostru de cuplu și invită-ți partenerul sau intră cu codul primit. Până nu sunteți conectați amândoi, amintirile rămân pe acest dispozitiv.';

  @override
  String get coupleCreate => 'Creează spațiul nostru';

  @override
  String get coupleJoin => 'Intră cu un cod';

  @override
  String get coupleName => 'Numele spațiului (opțional)';

  @override
  String get coupleAnniversary => 'Aniversare (opțional)';

  @override
  String get coupleTimezone => 'Fus orar';

  @override
  String get inviteCode => 'Cod sau link de invitație';

  @override
  String inviteShownOnce(int hours) {
    return 'Trimite-l partenerului. Este afișat doar acum, funcționează o singură dată și expiră după $hours de ore.';
  }

  @override
  String get inviteCopy => 'Copiază';

  @override
  String get inviteCopied => 'Invitație copiată';

  @override
  String get inviteShare => 'Distribuie';

  @override
  String get inviteNew => 'Invitație nouă';

  @override
  String get inviteWaiting =>
      'Așteptăm să intre partenerul. O invitație nouă o anulează pe cea anterioară.';

  @override
  String get coupleCheck => 'Verifică din nou';

  @override
  String coupleConfirmBody(String name) {
    return 'Ești conectat cu $name. Este partenerul tău? Nimic nu se partajează până nu confirmi.';
  }

  @override
  String get couplePartner => 'partenerul tău';

  @override
  String get coupleLocalContent =>
      'Pe acest dispozitiv există deja amintiri de dinainte de conectare.';

  @override
  String get coupleKeepUpload => 'Confirmă și încarcă-le';

  @override
  String get coupleKeepLocal =>
      'Confirmă, păstrează-le doar pe acest dispozitiv';

  @override
  String get coupleConfirm => 'Confirmă conectarea';

  @override
  String get continueForNow => 'Continuă deocamdată';

  @override
  String get signOutUnsynced =>
      'Unele modificări de pe acest dispozitiv nu sunt încă în contul tău. Rămân pe acest dispozitiv; deconectarea nu le șterge.';

  @override
  String get validationEmail => 'Introdu o adresă de email validă.';

  @override
  String get validationRequired => 'Acest câmp este obligatoriu.';

  @override
  String get errorInvalidCredentials => 'Emailul sau parola nu sunt corecte.';

  @override
  String get errorEmailNotConfirmed =>
      'Confirmă mai întâi emailul, cu linkul sau codul trimis.';

  @override
  String get errorEmailExists => 'Există deja un cont cu acest email.';

  @override
  String get errorWeakPassword =>
      'Parola este prea slabă. Folosește una mai lungă.';

  @override
  String get errorSamePassword => 'Alege o parolă diferită de cea veche.';

  @override
  String get errorCodeInvalid => 'Codul este greșit sau a expirat.';

  @override
  String get errorRateLimited =>
      'Prea multe încercări. Așteaptă puțin și încearcă din nou.';

  @override
  String get errorLinkInvalid =>
      'Linkul nu mai este valabil. Cere un email nou sau scrie codul din el.';

  @override
  String get errorOtherAccount =>
      'Amintirile de pe acest dispozitiv aparțin altui cont. Conectează-te cu acel cont.';

  @override
  String validationPasswordLength(int count) {
    return 'Folosește cel puțin $count caractere.';
  }

  @override
  String validationCode(int count) {
    return 'Introdu codul de $count cifre.';
  }

  @override
  String get previousPhoto => 'Fotografia anterioară';

  @override
  String get nextPhoto => 'Fotografia următoare';

  @override
  String get useAsHeader => 'Folosește ca imagine principală';

  @override
  String get headerPhoto => 'Imagine principală';

  @override
  String get errorRevisionConflict =>
      'Textul a fost modificat pe alt dispozitiv.';

  @override
  String get conflictHeading => 'Versiunea ta, neaplicată';

  @override
  String get restoredNotice =>
      'Un element din coșul tău a fost restaurat pentru că a fost modificat sau restaurat pe alt dispozitiv.';

  @override
  String get earlierVersion => 'Versiune anterioară';

  @override
  String get keepMine => 'Păstrează a mea';

  @override
  String get keepTheirs => 'Păstrează cealaltă';

  @override
  String get keepBoth => 'Păstrează ambele';

  @override
  String get textVersionsTitle => 'Versiuni ale textului';

  @override
  String get textVersionsEmpty => 'Nu există încă alte versiuni.';

  @override
  String get conflictBanner =>
      'Unele modificări de pe alt dispozitiv au nevoie de atenția ta.';

  @override
  String get conflictReview => 'Vezi';

  @override
  String get profileTitle => 'Profilul tău';

  @override
  String get profileName => 'Nume afișat';

  @override
  String get profileNameRequired => 'Introdu un nume.';

  @override
  String get changeAvatar => 'Schimbă fotografia';

  @override
  String get avatarFailed => 'Fotografia nu a putut fi folosită.';

  @override
  String get saveDetails => 'Salvează';

  @override
  String get detailsSaved => 'Salvat.';

  @override
  String get timezoneInvalid =>
      'Folosește un fus orar precum Europe/Bucharest.';

  @override
  String get errorReauthenticationRequired =>
      'Introdu din nou parola și reîncearcă.';

  @override
  String get errorNoPartner => 'Nu există un partener de eliminat.';

  @override
  String get errorReplacementPending => 'Există deja o cerere de eliminare.';

  @override
  String get errorReplacementNotReady =>
      'Perioada de așteptare nu s-a încheiat încă.';

  @override
  String get errorReplacementNotFound =>
      'Nu există nicio cerere de eliminare deschisă.';

  @override
  String get partnerInvite => 'Invită un partener nou';

  @override
  String get partnerLost => 'Partenerul meu nu mai are acces';

  @override
  String get partnerLostBody =>
      'Dacă partenerul tău nu se mai poate conecta, îl poți elimina după o perioadă de așteptare. Este anunțat în aplicație și poate opri eliminarea până confirmi. Nu vei vedea niciodată amintirile lui private, iar cine se alătură apoi nu vede nimic de dinainte.';

  @override
  String get partnerLostStart => 'Începe perioada de așteptare';

  @override
  String partnerRemovalPending(String ready, String expires) {
    return 'Eliminare cerută. Poți confirma de la $ready până la $expires.';
  }

  @override
  String get partnerRemovalCancel => 'Anulează cererea';

  @override
  String get partnerRemove => 'Elimină partenerul';

  @override
  String get partnerRemoveBody =>
      'Partenerul va fi eliminat acum din spațiu. Poate reveni doar cu o invitație nouă și nu va vedea amintirile anterioare.';

  @override
  String partnerRemovalWarning(String ready) {
    return 'Partenerul a cerut să te elimine din acest spațiu. Dacă nu oprești cererea, o poate face de la $ready.';
  }

  @override
  String get partnerRemovalKeep => 'Rămân în spațiu';

  @override
  String get leaveSpace => 'Părăsește spațiul';

  @override
  String get leaveSpaceWarning =>
      'Nu te vei mai sincroniza cu partenerul și pierzi accesul online la spațiul comun. Partenerul păstrează ce ai partajat deja. Amintirile de pe acest dispozitiv rămân. Modificările nesincronizate nu vor ajunge la partener. Ca să revii ai nevoie de o invitație nouă. Exportă întâi amintirile dacă vrei o copie.';

  @override
  String get exportFirst => 'Exportă întâi';

  @override
  String get deleteAccount => 'Șterge contul';

  @override
  String get deleteAccountWarning =>
      'Contul tău se șterge definitiv. Amintirile tale private, sigilate și capsulele, coșul tău și fotografiile tale din cloud sunt eliminate. Amintirile partajate rămân la partener, cu fotografiile lor, dar fără numele tău. Dacă nu ai un partener în spațiu, tot ce e online se șterge. Amintirile de pe acest dispozitiv rămân. Acțiunea nu poate fi anulată. Exportă întâi amintirile dacă vrei o copie.';

  @override
  String get deleteAccountContinue => 'Continuă';

  @override
  String get deleteAccountWord => 'ȘTERGE';

  @override
  String deleteAccountType(String word) {
    return 'Scrie $word pentru confirmare';
  }

  @override
  String get deleteAccountConfirm => 'Șterge definitiv';

  @override
  String get accountDeleted => 'Contul tău a fost șters.';

  @override
  String get forgetAccount => 'Uită contul anterior';

  @override
  String get forgetAccountWarning =>
      'Folosește doar dacă contul anterior a fost șters sau nu îl mai vrei pe acest dispozitiv. Amintirile lui rămân pe dispozitiv și nu sunt încărcate niciodată în alt cont. Ce nu s-a sincronizat rămâne doar aici.';

  @override
  String get addComment => 'Comentează';

  @override
  String get writeComment => 'Scrie un comentariu';

  @override
  String get editComment => 'Editează comentariul';

  @override
  String get deleteComment => 'Șterge comentariul';

  @override
  String get deleteCommentConfirm => 'Ștergi acest comentariu?';

  @override
  String get addHeart => 'Adaugă o inimă';

  @override
  String get removeHeart => 'Retrage inima ta';

  @override
  String heartsFrom(String names) {
    return 'Inimi de la $names';
  }

  @override
  String get dateIdeas => 'Idei de întâlniri';

  @override
  String get addDateIdea => 'Adaugă o idee';

  @override
  String get editDateIdea => 'Editează ideea';

  @override
  String get ideaTitle => 'Idee';

  @override
  String get ideaDetails => 'Detalii (opțional)';

  @override
  String get noDateIdeas =>
      'Nicio idee încă. Adaugă un restaurant, un film, o excursie sau o activitate.';

  @override
  String get pickRandomIdea => 'Alege la întâmplare';

  @override
  String get randomIdeaTitle => 'Ce zici de asta?';

  @override
  String get pickAnother => 'Alege alta';

  @override
  String get planIdea => 'Planifică';

  @override
  String get changeIdeaDate => 'Schimbă data';

  @override
  String get removePlan => 'Scoate din calendar';

  @override
  String get markIdeaDone => 'Marchează ca făcută';

  @override
  String get markIdeaNotDone => 'Marchează ca nefăcută';

  @override
  String get ideaDone => 'Făcută';

  @override
  String get deleteIdea => 'Șterge ideea';

  @override
  String get deleteIdeaConfirm => 'Ștergi această idee?';

  @override
  String get plannedIdeas => 'Idei planificate';

  @override
  String get calendarDateIdea => 'Idee de întâlnire';

  @override
  String plannedFor(String date) {
    return 'Planificată pentru $date';
  }

  @override
  String get leftSpace => 'Ai părăsit spațiul.';

  @override
  String get licences => 'Licențe';

  @override
  String aboutVersion(String version) {
    return 'Versiunea $version';
  }

  @override
  String get restoreImport => 'Restaurează din export';

  @override
  String get restoreTitle => 'Al cui este exportul?';

  @override
  String get restoreBody =>
      'Nimic din ce ai deja nu se modifică și nu se șterge. Amintirile partenerului rămân doar pe acest dispozitiv și nu sunt încărcate niciodată ca ale tale.';

  @override
  String get restoreMine => 'Eu l-am făcut';

  @override
  String get restoreOther => 'Altcineva';

  @override
  String restoreDone(int added, int skipped, int photos) {
    return 'Restaurate: $added. Existente deja sau omise: $skipped. Fotografii lipsă: $photos.';
  }

  @override
  String get restoreInvalid => 'Fișierul nu este un export Lovely valid.';

  @override
  String get restoreTooLarge => 'Fișierul este prea mare pentru restaurare.';

  @override
  String get restoreNewer =>
      'Exportul a fost creat cu o versiune mai nouă de Lovely. Actualizează mai întâi aplicația.';

  @override
  String get restoreNotSynced =>
      'Sincronizarea cu spațiul vostru nu a reușit, așa că nu s-a restaurat nimic. Autentifică-te, conectează-te la internet și încearcă din nou.';

  @override
  String get restoreFailed => 'Exportul nu a putut fi restaurat.';

  @override
  String updateAvailable(String version) {
    return 'Versiunea $version este disponibilă.';
  }

  @override
  String updateRequired(String version) {
    return 'Actualizează la versiunea $version ca să folosești în continuare Varvara & Emi cu spațiul vostru comun.';
  }

  @override
  String get updateDownload => 'Descarcă';

  @override
  String updateOpenFailed(String url) {
    return 'Nu am putut deschide browserul. Descarcă de la $url';
  }

  @override
  String get journalTitle => 'Jurnal privat';

  @override
  String get journalSubtitle =>
      'Doar tu poți citi aceste însemnări până când partajezi una.';

  @override
  String get journalEmpty => 'Nimic aici deocamdată.';

  @override
  String get journalWrite => 'Scrie azi';

  @override
  String get editEntry => 'Editează';

  @override
  String get share => 'Partajează';

  @override
  String get shareWithPartner => 'Partajează cu partenerul';

  @override
  String get shareConfirmTitle => 'Partajezi cu partenerul?';

  @override
  String get shareConfirmBody =>
      'Partenerul va putea citi această însemnare și va vedea fotografiile ei. Dacă o faci din nou privată, nu poți anula ce a văzut deja.';

  @override
  String get surpriseHint =>
      'Surpriză: partenerul nu vede că există până la data dezvăluirii.';

  @override
  String get entryChangedElsewhere =>
      'Însemnarea s-a schimbat între timp, așa că nu s-a salvat nimic. Deschide-o din nou.';

  @override
  String get surpriseNeedsFutureDate =>
      'Data dezvăluirii a fost mutată pe mâine, ca să rămână surpriză. Salvează din nou pentru a continua.';

  @override
  String get appLockTitle => 'Blocarea aplicației';

  @override
  String get appLockHint =>
      'Cere amprenta, fața, codul PIN al dispozitivului sau Windows Hello înainte de a afișa ceva.';

  @override
  String get appLockOff => 'Dezactivată';

  @override
  String get appLockImmediately => 'Blochează imediat';

  @override
  String get appLockUnavailable =>
      'Configurează mai întâi blocarea ecranului sau Windows Hello pe acest dispozitiv.';

  @override
  String get appLockLockedTitle => 'Blocat';

  @override
  String get appLockLockedBody =>
      'Confirmă identitatea pentru a-ți deschide amintirile.';

  @override
  String get appLockUnlock => 'Deblochează';

  @override
  String get appLockCannotVerify =>
      'Dispozitivul nu mai are blocare de ecran sau Windows Hello, așa că blocarea aplicației nu poate funcționa.';

  @override
  String get appLockContinueWithout => 'Dezactivează blocarea și continuă';

  @override
  String get appLockUnlockReason => 'Deblochează amintirile';

  @override
  String get appLockChangeReason =>
      'Confirmă identitatea pentru a schimba blocarea aplicației';

  @override
  String get appLockPromptTitle => 'Confirmă identitatea';

  @override
  String get appLockPromptHint => 'Amprentă, față sau codul PIN';

  @override
  String appLockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Blochează după $count de minute',
      few: 'Blochează după $count minute',
      one: 'Blochează după 1 minut',
    );
    return '$_temp0';
  }

  @override
  String get accentColour => 'Culoare de accent';

  @override
  String get accentRose => 'Trandafiriu';

  @override
  String get accentOcean => 'Ocean';

  @override
  String get accentForest => 'Pădure';

  @override
  String get accentViolet => 'Violet';

  @override
  String get homeWidgetSpecialDate => 'O zi specială';

  @override
  String get homeWidgetNoDates => 'Nicio dată în curând';

  @override
  String get homeWidgetOpen => 'Deschide aplicația pentru actualizare';

  @override
  String get homeWidgetHidden => 'Ascuns pentru confidențialitate';

  @override
  String get homeWidgetNoPhotos => 'Încă nu există fotografii de afișat';
}
