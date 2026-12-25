import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../../core/app_error.dart';
import '../../core/app_error_messages.dart';
import '../../core/auth_config.dart';
import '../../core/device.dart';
import '../../core/invite_links.dart';
import '../../data/auth/auth_controller.dart';
import '../../data/remote/supabase_couple_repository.dart';
import '../../data/repositories/sync_remote.dart';
import '../../data/sync/sync_providers.dart';
import 'auth_form.dart';

class CoupleSetupScreen extends ConsumerStatefulWidget {
  const CoupleSetupScreen({super.key});

  @override
  ConsumerState<CoupleSetupScreen> createState() => _CoupleSetupScreenState();
}

class _CoupleSetupScreenState extends ConsumerState<CoupleSetupScreen> {
  final _name = TextEditingController();
  final _timezone = TextEditingController();
  final _code = TextEditingController();
  DateTime? _anniversary;
  String? _invite;

  @override
  void initState() {
    super.initState();
    _code.text = ref.read(pendingInviteProvider) ?? '';
    unawaited(
      ref.read(deviceTimezoneProvider.future).then((timezone) {
        if (mounted && _timezone.text.isEmpty) _timezone.text = timezone ?? '';
      }),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _timezone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _leave() {
    ref.read(pendingInviteProvider.notifier).clear();
    ref.read(authControllerProvider.notifier).skipCoupleSetup();
    context.go('/');
  }

  Future<void> _newInvite() async {
    final coupleId = await ref.read(authControllerProvider.notifier).coupleId();
    if (coupleId == null) throw const AppException(AppErrorCode.notAMember);
    final code = await ref
        .read(coupleRepositoryProvider)
        .createInvite(coupleId);
    if (mounted) setState(() => _invite = code);
  }

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(authControllerProvider.notifier);
    final remote = ref.read(syncRemoteProvider);
    final userId = ref.read(authControllerProvider).user?.id;
    final name = _name.text.trim();
    final timezone = _timezone.text.trim();
    final anniversary = _anniversary?.toIso8601String().substring(0, 10);
    final coupleId = await ref
        .read(coupleRepositoryProvider)
        .createCouple(
          name: name.isEmpty ? null : name,
          timezone: timezone.isEmpty ? null : timezone,
        );
    await controller.coupleJoined(coupleId);
    try {
      await _newInvite();
      if (anniversary != null && userId != null) {
        await remote?.push(
          CoupleUpsert(coupleId, anniversaryDate: anniversary),
          SyncSession(userId: userId, coupleId: coupleId),
        );
      }
    } on AppException catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(appErrorMessage(error.code, l10n))),
      );
    }
  }

  Future<void> _join() async {
    final controller = ref.read(authControllerProvider.notifier);
    final pending = ref.read(pendingInviteProvider.notifier);
    final code = ref.read(authConfigProvider).inviteCode(_code.text);
    if (code == null) throw const AppException(AppErrorCode.inviteInvalid);
    final coupleId = await ref
        .read(coupleRepositoryProvider)
        .acceptInvite(code);
    pending.clear();
    await controller.coupleJoined(coupleId);
  }

  Future<void> _pickAnniversary() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _anniversary ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) setState(() => _anniversary = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final couple = ref.watch(authControllerProvider.select((s) => s.couple));
    ref.listen(pendingInviteProvider, (_, code) {
      if (code != null) _code.text = code;
    });
    return AuthPage(
      title: l10n.coupleSetupTitle,
      onBack: _leave,
      children: [
        if (couple == CoupleLink.pending)
          _PendingCouple(invite: _invite, onNewInvite: _newInvite)
        else if (couple != CoupleLink.member) ...[
          Text(l10n.coupleSetupBody),
          const SizedBox(height: 24),
          AuthForm(
            submitLabel: l10n.coupleJoin,
            onSubmit: _join,
            fields: [
              TextFormField(
                key: const ValueKey('inviteCode'),
                controller: _code,
                decoration: InputDecoration(labelText: l10n.inviteCode),
                validator: (value) =>
                    ref.read(authConfigProvider).inviteCode(value ?? '') == null
                    ? l10n.errorInviteInvalid
                    : null,
              ),
            ],
          ),
          const Divider(height: 48),
          AuthForm(
            submitLabel: l10n.coupleCreate,
            onSubmit: _create,
            fields: [
              TextFormField(
                key: const ValueKey('coupleName'),
                controller: _name,
                decoration: InputDecoration(labelText: l10n.coupleName),
              ),
              TextFormField(
                key: const ValueKey('timezone'),
                controller: _timezone,
                decoration: InputDecoration(labelText: l10n.coupleTimezone),
              ),
              OutlinedButton.icon(
                onPressed: _pickAnniversary,
                icon: const Icon(Icons.favorite_border),
                label: Text(
                  _anniversary == null
                      ? l10n.coupleAnniversary
                      : MaterialLocalizations.of(
                          context,
                        ).formatMediumDate(_anniversary!),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        TextButton(onPressed: _leave, child: Text(l10n.continueForNow)),
      ],
    );
  }
}

class _PendingCouple extends ConsumerStatefulWidget {
  const _PendingCouple({required this.invite, required this.onNewInvite});

  final String? invite;
  final Future<void> Function() onNewInvite;

  @override
  ConsumerState<_PendingCouple> createState() => _PendingCoupleState();
}

class _PendingCoupleState extends ConsumerState<_PendingCouple> {
  bool _loading = true;
  String? _partner;
  bool _hasLocalContent = false;
  AppErrorCode? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final controller = ref.read(authControllerProvider.notifier);
    final repository = ref.read(coupleRepositoryProvider);
    setState(() {
      _loading = true;
      _error = null;
    });
    String? partner;
    var hasLocalContent = false;
    AppErrorCode? error;
    try {
      final coupleId = await controller.coupleId();
      if (coupleId != null) {
        partner = await repository.partnerName(coupleId);
      }
      hasLocalContent = await controller.hasLocalContent();
    } on AppException catch (failure) {
      error = failure.code;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _partner = partner;
      _hasLocalContent = hasLocalContent;
      _error = error;
    });
  }

  Future<void> _confirm({required bool uploadLocal}) async {
    final router = GoRouter.of(context);
    await ref
        .read(authControllerProvider.notifier)
        .confirmCouple(uploadLocal: uploadLocal);
    router.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_loading) return const Center(child: CircularProgressIndicator());
    final partner = _partner;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error case final error?) ...[
          AuthErrorText(appErrorMessage(error, l10n)),
          TextButton(onPressed: _load, child: Text(l10n.coupleCheck)),
        ] else if (partner == null)
          ..._waiting(l10n)
        else ...[
          Text(
            l10n.coupleConfirmBody(
              partner.isEmpty ? l10n.couplePartner : partner,
            ),
          ),
          const SizedBox(height: 16),
          if (_hasLocalContent) ...[
            Text(l10n.coupleLocalContent),
            const SizedBox(height: 12),
            AuthForm(
              fields: const [],
              submitLabel: l10n.coupleKeepUpload,
              onSubmit: () => _confirm(uploadLocal: true),
            ),
            const SizedBox(height: 8),
            AuthForm(
              fields: const [],
              submitLabel: l10n.coupleKeepLocal,
              onSubmit: () => _confirm(uploadLocal: false),
            ),
          ] else
            AuthForm(
              fields: const [],
              submitLabel: l10n.coupleConfirm,
              onSubmit: () => _confirm(uploadLocal: true),
            ),
        ],
      ],
    );
  }

  List<Widget> _waiting(AppLocalizations l10n) {
    final config = ref.watch(authConfigProvider);
    final share = ref.watch(textShareProvider);
    return [
      if (widget.invite case final code?) ...[
        Text(l10n.inviteShownOnce(config.inviteLifetime.inHours)),
        const SizedBox(height: 12),
        SelectableText(code),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(ClipboardData(text: code));
                messenger.showSnackBar(
                  SnackBar(content: Text(l10n.inviteCopied)),
                );
              },
              icon: const Icon(Icons.copy),
              label: Text(l10n.inviteCopy),
            ),
            if (share != null)
              OutlinedButton.icon(
                onPressed: () =>
                    unawaited(share('$code\n${config.inviteLink(code)}')),
                icon: const Icon(Icons.share),
                label: Text(l10n.inviteShare),
              ),
          ],
        ),
        const SizedBox(height: 16),
      ],
      Text(l10n.inviteWaiting),
      const SizedBox(height: 16),
      AuthForm(
        fields: const [],
        submitLabel: l10n.inviteNew,
        onSubmit: widget.onNewInvite,
      ),
      TextButton(onPressed: _load, child: Text(l10n.coupleCheck)),
    ];
  }
}
