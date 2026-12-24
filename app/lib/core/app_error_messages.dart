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
      AppErrorCode.backendUnreachable => l10n.errorBackendUnreachable,
      AppErrorCode.storageFull => l10n.errorStorageFull,
      AppErrorCode.unknown => l10n.errorUnknown,
    };
