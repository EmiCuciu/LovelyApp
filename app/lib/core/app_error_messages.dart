import '../l10n/app_localizations.dart';
import 'app_error.dart';

/// The localised, user-facing text for [code].
String appErrorMessage(AppErrorCode code, AppLocalizations l10n) =>
    switch (code) {
      AppErrorCode.coupleFull => l10n.errorCoupleFull,
      AppErrorCode.inviteUsed => l10n.errorInviteUsed,
      AppErrorCode.inviteExpired => l10n.errorInviteExpired,
      AppErrorCode.inviteInvalid => l10n.errorInviteInvalid,
      AppErrorCode.alreadyInCouple => l10n.errorAlreadyInCouple,
      AppErrorCode.notAMember => l10n.errorNotAMember,
      AppErrorCode.notAuthenticated => l10n.errorNotAuthenticated,
      AppErrorCode.permissionDenied => l10n.errorPermissionDenied,
      AppErrorCode.invalidData => l10n.errorInvalidData,
      AppErrorCode.entryPurged => l10n.errorEntryPurged,
      AppErrorCode.revisionConflict => l10n.errorRevisionConflict,
      AppErrorCode.backendUnreachable => l10n.errorBackendUnreachable,
      AppErrorCode.storageFull => l10n.errorStorageFull,
      AppErrorCode.invalidCredentials => l10n.errorInvalidCredentials,
      AppErrorCode.emailNotConfirmed => l10n.errorEmailNotConfirmed,
      AppErrorCode.emailExists => l10n.errorEmailExists,
      AppErrorCode.weakPassword => l10n.errorWeakPassword,
      AppErrorCode.samePassword => l10n.errorSamePassword,
      AppErrorCode.codeInvalid => l10n.errorCodeInvalid,
      AppErrorCode.rateLimited => l10n.errorRateLimited,
      AppErrorCode.reauthenticationRequired =>
        l10n.errorReauthenticationRequired,
      AppErrorCode.noPartner => l10n.errorNoPartner,
      AppErrorCode.replacementPending => l10n.errorReplacementPending,
      AppErrorCode.replacementNotReady => l10n.errorReplacementNotReady,
      AppErrorCode.replacementNotFound => l10n.errorReplacementNotFound,
      AppErrorCode.linkInvalid => l10n.errorLinkInvalid,
      AppErrorCode.otherAccount => l10n.errorOtherAccount,
      AppErrorCode.unknown => l10n.errorUnknown,
    };
