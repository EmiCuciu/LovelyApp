import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../core/app_error.dart';
import '../core/app_error_messages.dart';
import '../core/date_logic.dart';
import '../data/app_state.dart';
import '../data/auth/auth_controller.dart';
import '../data/media/photo_processor.dart';
import 'widgets.dart';

final avatarPickerProvider = Provider<Future<Uint8List?> Function()>(
  (ref) => () async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return null;
    final photo = await const PhotoProcessor().process(
      await file.readAsBytes(),
    );
    return photo.thumb;
  },
);

final appVersionProvider = FutureProvider<String>((ref) async {
  final pubspec = await rootBundle.loadString('pubspec.yaml');
  final line = RegExp(r'^version:\s*(\S+)', multiLine: true);
  return line.firstMatch(pubspec)?.group(1) ?? '';
});

void registerFontLicenses() => LicenseRegistry.addLicense(() async* {
  for (final family in const ['Lora', 'Manrope']) {
    yield LicenseEntryWithLineBreaks([
      family,
    ], await rootBundle.loadString('fonts/$family-OFL.txt'));
  }
});

void _showMessage(ScaffoldMessengerState messenger, String message) =>
    messenger.showSnackBar(SnackBar(content: Text(message)));

class ProfileCard extends ConsumerStatefulWidget {
  const ProfileCard({super.key});

  @override
  ConsumerState<ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends ConsumerState<ProfileCard> {
  final _form = GlobalKey<FormState>();
  String _name = '';

  Future<void> _changeAvatar() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await ref.read(avatarPickerProvider)();
      if (bytes == null || !mounted) return;
      ref
          .read(appDataProvider.notifier)
          .saveProfile(avatar: base64Encode(bytes));
    } catch (_) {
      _showMessage(messenger, l10n.avatarFailed);
    }
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    ref.read(appDataProvider.notifier).saveProfile(displayName: _name);
    _showMessage(
      ScaffoldMessenger.of(context),
      AppLocalizations.of(context).detailsSaved,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(currentProfileProvider);
    final avatar = profile?.avatar;
    final name = profile?.displayName ?? '';
    return SoftCard(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(l10n.profileTitle),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundImage: avatar == null
                      ? null
                      : MemoryImage(base64Decode(avatar)),
                  child: avatar == null
                      ? const Icon(Icons.person_outline)
                      : null,
                ),
                TextButton(
                  onPressed: _changeAvatar,
                  child: Text(l10n.changeAvatar),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: ValueKey('displayName:$name'),
              initialValue: name,
              decoration: InputDecoration(labelText: l10n.profileName),
              onSaved: (value) => _name = value!.trim(),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? l10n.profileNameRequired
                  : null,
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('saveProfile'),
              onPressed: _save,
              child: Text(l10n.saveDetails),
            ),
          ],
        ),
      ),
    );
  }
}

class CoupleDetailsForm extends ConsumerStatefulWidget {
  const CoupleDetailsForm({super.key});

  @override
  ConsumerState<CoupleDetailsForm> createState() => _CoupleDetailsFormState();
}

class _CoupleDetailsFormState extends ConsumerState<CoupleDetailsForm> {
  final _form = GlobalKey<FormState>();
  String _name = '';
  String _timezone = '';

  void _save() {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    final current = ref.read(appDataProvider).coupleName;
    ref
        .read(appDataProvider.notifier)
        .setCoupleDetails(
          name: _name.isEmpty && current == null ? null : _name,
          timezone: coupleLocation(_timezone) == null ? null : _timezone,
        );
    _showMessage(
      ScaffoldMessenger.of(context),
      AppLocalizations.of(context).detailsSaved,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = ref.watch(
      appDataProvider.select((data) => data.coupleName ?? ''),
    );
    final stored = ref.watch(
      appDataProvider.select((data) => data.coupleTimezone),
    );
    final timezone = coupleLocation(stored) == null ? '' : stored!;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            key: ValueKey('coupleName:$name'),
            initialValue: name,
            decoration: InputDecoration(labelText: l10n.coupleName),
            onSaved: (value) => _name = value!.trim(),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: ValueKey('coupleTimezone:$timezone'),
            initialValue: timezone,
            decoration: InputDecoration(labelText: l10n.coupleTimezone),
            onSaved: (value) => _timezone = value!.trim(),
            validator: (value) {
              final entered = (value ?? '').trim();
              return entered.isEmpty || coupleLocation(entered) != null
                  ? null
                  : l10n.timezoneInvalid;
            },
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('saveCouple'),
            onPressed: _save,
            child: Text(l10n.saveDetails),
          ),
        ],
      ),
    );
  }
}

enum _LeaveChoice { export, leave }

class LeaveSpaceButton extends ConsumerWidget {
  const LeaveSpaceButton({super.key, required this.onExport});

  final Future<void> Function() onExport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authRepositoryProvider) == null) {
      return const SizedBox.shrink();
    }
    final status = ref.watch(authControllerProvider);
    final inSpace =
        status.couple == CoupleLink.member ||
        status.couple == CoupleLink.pending;
    if (!status.signedIn || !inSpace) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: OutlinedButton.icon(
        onPressed: () => _confirm(context, ref),
        icon: const Icon(Icons.exit_to_app),
        label: Text(l10n.leaveSpace),
      ),
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(authControllerProvider.notifier);
    final choice = await showDialog<_LeaveChoice>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.leaveSpace),
        content: SingleChildScrollView(child: Text(l10n.leaveSpaceWarning)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(_LeaveChoice.export),
            child: Text(l10n.exportFirst),
          ),
          FilledButton(
            key: const ValueKey('confirmLeave'),
            onPressed: () =>
                Navigator.of(dialogContext).pop(_LeaveChoice.leave),
            child: Text(l10n.leaveSpace),
          ),
        ],
      ),
    );
    if (choice == _LeaveChoice.export) return onExport();
    if (choice != _LeaveChoice.leave) return;
    try {
      await controller.leaveCouple();
      _showMessage(messenger, l10n.leftSpace);
    } on AppException catch (error) {
      _showMessage(messenger, appErrorMessage(error.code, l10n));
    }
  }
}

class AboutDetails extends ConsumerWidget {
  const AboutDetails({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final version = ref.watch(appVersionProvider).value ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Text(l10n.aboutVersion(version)),
        TextButton(
          onPressed: () =>
              showLicensePage(context: context, applicationVersion: version),
          child: Text(l10n.licences),
        ),
      ],
    );
  }
}
