import 'package:flutter/material.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../../core/app_error.dart';
import '../../core/app_error_messages.dart';

class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    required this.children,
    this.onBack,
  });

  final String title;
  final List<Widget> children;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final back = onBack;
    if (back == null) return _page(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: _page(context),
    );
  }

  Widget _page(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 16),
                ...children,
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class AuthForm extends StatefulWidget {
  const AuthForm({
    super.key,
    required this.fields,
    required this.submitLabel,
    required this.onSubmit,
  });

  final List<Widget> fields;
  final String submitLabel;
  final Future<void> Function() onSubmit;

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  AppErrorCode? _error;

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    AppErrorCode? error;
    try {
      await widget.onSubmit();
    } on AppException catch (failure) {
      error = failure.code;
    } catch (_) {
      error = AppErrorCode.unknown;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = _error;
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final field in widget.fields) ...[
              field,
              const SizedBox(height: 12),
            ],
            if (error != null) ...[
              AuthErrorText(appErrorMessage(error, l10n)),
              const SizedBox(height: 12),
            ],
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(widget.submitLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthErrorText extends StatelessWidget {
  const AuthErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

FormFieldValidator<String> emailValidator(AppLocalizations l10n) =>
    (value) => _emailPattern.hasMatch(value?.trim() ?? '')
    ? null
    : l10n.validationEmail;

FormFieldValidator<String> requiredValidator(AppLocalizations l10n) =>
    (value) => (value?.trim() ?? '').isEmpty ? l10n.validationRequired : null;

FormFieldValidator<String> passwordValidator(
  AppLocalizations l10n,
  int minLength,
) =>
    (value) => (value?.length ?? 0) < minLength
    ? l10n.validationPasswordLength(minLength)
    : null;

FormFieldValidator<String> codeValidator(AppLocalizations l10n, int length) =>
    (value) => RegExp('^\\d{$length}\$').hasMatch(digitsOnly(value ?? ''))
    ? null
    : l10n.validationCode(length);

String digitsOnly(String value) => value.replaceAll(RegExp(r'\s'), '');
