import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../../core/app_error_messages.dart';
import '../../core/auth_config.dart';
import '../../core/auth_redirect.dart';
import '../../data/app_state.dart';
import '../../data/auth/auth_controller.dart';
import '../../data/repositories/auth_repository.dart';
import 'auth_form.dart';

String _codeLocation(AuthCodePurpose purpose, [String email = '']) => Uri(
  path: AuthRoutes.enterCode,
  queryParameters: {'purpose': purpose.name, 'email': email},
).toString();

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final accounts = ref.watch(authRepositoryProvider) != null;
    void explore() {
      ref.read(appDataProvider.notifier).setWelcomeSeen();
      context.go('/');
    }

    return AuthPage(
      title: l10n.welcomeTitle,
      children: [
        Text(l10n.welcomeBody),
        const SizedBox(height: 24),
        if (accounts) ...[
          FilledButton(
            onPressed: () => context.go(AuthRoutes.signIn),
            child: Text(l10n.signIn),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => context.go(AuthRoutes.signUp),
            child: Text(l10n.createAccount),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: explore, child: Text(l10n.startExploring)),
        ] else
          FilledButton(
            autofocus: true,
            onPressed: explore,
            child: Text(l10n.startExploring),
          ),
      ],
    );
  }
}

class _AccountPage extends ConsumerWidget {
  const _AccountPage({
    required this.title,
    required this.children,
    required this.back,
    this.hint,
  });

  final String title;
  final String back;
  final String? hint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notice = ref.watch(authControllerProvider.select((s) => s.notice));
    void leave() {
      ref.read(authControllerProvider.notifier).clearNotice();
      context.go('/');
    }

    return AuthPage(
      title: title,
      onBack: () {
        ref.read(authControllerProvider.notifier).clearNotice();
        context.go(back);
      },
      children: [
        if (hint case final text?) ...[Text(text), const SizedBox(height: 16)],
        if (notice != null) ...[
          AuthErrorText(appErrorMessage(notice, l10n)),
          const SizedBox(height: 12),
        ],
        ...children,
        const SizedBox(height: 8),
        TextButton(onPressed: leave, child: Text(l10n.backToApp)),
      ],
    );
  }
}

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _AccountPage(
      title: l10n.signIn,
      back: '/',
      hint: l10n.firstAccountHint,
      children: [
        AuthForm(
          submitLabel: l10n.signIn,
          onSubmit: () async {
            ref.read(authControllerProvider.notifier).clearNotice();
            await ref
                .read(authRepositoryProvider)!
                .signIn(email: _email.text.trim(), password: _password.text);
          },
          fields: [
            _EmailField(_email),
            TextFormField(
              key: const ValueKey('password'),
              controller: _password,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(labelText: l10n.password),
              validator: requiredValidator(l10n),
            ),
          ],
        ),
        TextButton(
          onPressed: () => context.go(AuthRoutes.forgotPassword),
          child: Text(l10n.forgotPassword),
        ),
        TextButton(
          onPressed: () => context.go(
            _codeLocation(AuthCodePurpose.signUp, _email.text.trim()),
          ),
          child: Text(l10n.haveCode),
        ),
        TextButton(
          onPressed: () => context.go(AuthRoutes.signUp),
          child: Text(l10n.createAccount),
        ),
      ],
    );
  }
}

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider).languageCode;
    return _AccountPage(
      title: l10n.createAccount,
      back: '/',
      hint: l10n.firstAccountHint,
      children: [
        AuthForm(
          submitLabel: l10n.createAccount,
          onSubmit: () async {
            ref.read(authControllerProvider.notifier).clearNotice();
            final email = _email.text.trim();
            final signedIn = await ref
                .read(authRepositoryProvider)!
                .signUp(
                  email: email,
                  password: _password.text,
                  displayName: _name.text.trim(),
                  locale: locale,
                );
            if (!signedIn && context.mounted) {
              context.go(_codeLocation(AuthCodePurpose.signUp, email));
            }
          },
          fields: [
            TextFormField(
              key: const ValueKey('displayName'),
              controller: _name,
              autofillHints: const [AutofillHints.givenName],
              decoration: InputDecoration(labelText: l10n.displayName),
              validator: requiredValidator(l10n),
            ),
            _EmailField(_email),
            _NewPasswordField(_password),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l10n.language),
                for (final code in const ['en', 'ro'])
                  ChoiceChip(
                    label: Text(code.toUpperCase()),
                    selected: locale == code,
                    onSelected: (_) =>
                        ref.read(appDataProvider.notifier).setLocale(code),
                  ),
              ],
            ),
          ],
        ),
        TextButton(
          onPressed: () => context.go(AuthRoutes.signIn),
          child: Text(l10n.signIn),
        ),
      ],
    );
  }
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _AccountPage(
      title: l10n.resetPassword,
      back: AuthRoutes.signIn,
      children: [
        AuthForm(
          submitLabel: l10n.sendResetEmail,
          onSubmit: () async {
            ref.read(authControllerProvider.notifier).clearNotice();
            final email = _email.text.trim();
            await ref.read(authRepositoryProvider)!.sendPasswordReset(email);
            if (context.mounted) {
              context.go(_codeLocation(AuthCodePurpose.recovery, email));
            }
          },
          fields: [_EmailField(_email)],
        ),
        TextButton(
          onPressed: () => context.go(
            _codeLocation(AuthCodePurpose.recovery, _email.text.trim()),
          ),
          child: Text(l10n.haveCode),
        ),
        TextButton(
          onPressed: () => context.go(AuthRoutes.signIn),
          child: Text(l10n.signIn),
        ),
      ],
    );
  }
}

class EnterCodeScreen extends ConsumerStatefulWidget {
  const EnterCodeScreen({super.key, required this.purpose, this.email = ''});

  final AuthCodePurpose purpose;
  final String email;

  @override
  ConsumerState<EnterCodeScreen> createState() => _EnterCodeScreenState();
}

class _EnterCodeScreenState extends ConsumerState<EnterCodeScreen> {
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  String? _nextAddress;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  void _askForOtherCode() {
    final current = ref.read(authControllerProvider).user?.email ?? '';
    final other = _email.text.trim() == current ? widget.email : current;
    setState(() {
      _nextAddress = other;
      _email.text = other;
      _code.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final length = ref.watch(authConfigProvider).codeLength;
    final signedIn = ref.watch(
      authControllerProvider.select((s) => s.signedIn),
    );
    ref.listen(authControllerProvider.select((s) => s.signedIn), (_, signedIn) {
      if (signedIn && widget.purpose == AuthCodePurpose.signUp) {
        context.go('/');
      }
    });
    return _AccountPage(
      title: l10n.enterCode,
      back: signedIn ? '/us' : AuthRoutes.signIn,
      hint: l10n.enterCodeHint,
      children: [
        if (_nextAddress case final address?) ...[
          Text(l10n.confirmOtherAddress(address)),
          const SizedBox(height: 12),
        ],
        AuthForm(
          submitLabel: l10n.confirmCode,
          onSubmit: () async {
            ref.read(authControllerProvider.notifier).clearNotice();
            final completed = await ref
                .read(authRepositoryProvider)!
                .verifyCode(
                  email: _email.text.trim(),
                  code: digitsOnly(_code.text),
                  purpose: widget.purpose,
                );
            if (widget.purpose != AuthCodePurpose.emailChange ||
                !context.mounted) {
              return;
            }
            if (!completed) return _askForOtherCode();
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.emailChanged)));
            context.go('/us');
          },
          fields: [
            _EmailField(_email),
            TextFormField(
              key: const ValueKey('code'),
              controller: _code,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              decoration: InputDecoration(labelText: l10n.code),
              validator: codeValidator(l10n, length),
            ),
          ],
        ),
      ],
    );
  }
}

class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthPage(
      title: l10n.newPassword,
      children: [
        AuthForm(
          submitLabel: l10n.savePassword,
          onSubmit: () async {
            await ref
                .read(authRepositoryProvider)!
                .updatePassword(_password.text);
            await ref.read(authControllerProvider.notifier).finishRecovery();
          },
          fields: [_NewPasswordField(_password)],
        ),
        TextButton(
          onPressed: () =>
              unawaited(ref.read(authControllerProvider.notifier).signOut()),
          child: Text(l10n.signOut),
        ),
      ],
    );
  }
}

class ChangeEmailScreen extends ConsumerStatefulWidget {
  const ChangeEmailScreen({super.key});

  @override
  ConsumerState<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends ConsumerState<ChangeEmailScreen> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _AccountPage(
      title: l10n.changeEmail,
      back: '/us',
      children: [
        AuthForm(
          submitLabel: l10n.changeEmail,
          onSubmit: () async {
            final email = _email.text.trim();
            await ref.read(authRepositoryProvider)!.changeEmail(email);
            if (context.mounted) {
              context.go(_codeLocation(AuthCodePurpose.emailChange, email));
            }
          },
          fields: [_EmailField(_email)],
        ),
      ],
    );
  }
}

class CoupleSetupScreen extends ConsumerWidget {
  const CoupleSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void skip() {
      ref.read(authControllerProvider.notifier).skipCoupleSetup();
      context.go('/');
    }

    return AuthPage(
      title: l10n.coupleSetupTitle,
      onBack: skip,
      children: [
        Text(l10n.coupleSetupBody),
        const SizedBox(height: 24),
        FilledButton(onPressed: skip, child: Text(l10n.continueForNow)),
      ],
    );
  }
}

class _EmailField extends StatelessWidget {
  const _EmailField(this.controller);

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      key: const ValueKey('email'),
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.email],
      decoration: InputDecoration(labelText: l10n.email),
      validator: emailValidator(l10n),
    );
  }
}

class _NewPasswordField extends ConsumerWidget {
  const _NewPasswordField(this.controller);

  final TextEditingController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      key: const ValueKey('newPassword'),
      controller: controller,
      obscureText: true,
      autofillHints: const [AutofillHints.newPassword],
      decoration: InputDecoration(labelText: l10n.password),
      validator: passwordValidator(
        l10n,
        ref.watch(authConfigProvider).minPasswordLength,
      ),
    );
  }
}
