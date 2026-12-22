import 'dart:convert';

import 'package:flutter/material.dart' hide Visibility;
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/app_state.dart';
import '../data/models.dart';

String dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

DateTime parseDay(String day) =>
    DateTime.tryParse(day) ?? DateTime(2026, 12, 12);

String formatDay(String day, String locale) {
  final date = parseDay(day);
  return DateFormat.yMMMd(locale).format(date);
}

String formatLongDay(String day, String locale) {
  final date = parseDay(day);
  return DateFormat('EEEE, d MMMM', locale).format(date);
}

String visibilityLabel(Visibility value, AppLocalizations l10n) =>
    switch (value) {
      Visibility.shared => l10n.visibilityShared,
      Visibility.private => l10n.visibilityPrivate,
      Visibility.sealed => l10n.visibilitySealed,
      Visibility.secretCapsule => l10n.visibilitySecret,
    };

String localizedEntryText(String text, String? key, AppLocalizations l10n) {
  if (key == null) return text;
  return switch (key) {
    'demoSharedNote' => l10n.demoSharedNote,
    'capsuleDefaultNote' => l10n.capsuleDefaultNote,
    'demoPerspectiveNote' || 'alexNote' => l10n.demoPerspectiveNote,
    'demoPerspectiveReply' || 'miaNote' => l10n.demoPerspectiveReply,
    _ => text,
  };
}

String localizedTitle(String text, String? key, AppLocalizations l10n) {
  if (key == null) return text;
  return switch (key) {
    'milestoneAnniversary' => l10n.milestoneAnniversary,
    'milestoneTrip' => l10n.milestoneTrip,
    'milestoneFirstDate' => l10n.milestoneFirstDate,
    'milestoneDateNight' => l10n.milestoneDateNight,
    _ => text,
  };
}

class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outline),
      ),
      child: child,
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const SectionTitle(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (trailing != null) Flexible(child: trailing!),
      ],
    );
  }
}

class SensitiveText extends ConsumerWidget {
  final String text;
  final TextStyle? style;
  final int maxLines;

  const SensitiveText(this.text, {super.key, this.style, this.maxLines = 4});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discreet = ref.watch(appDataProvider).discreet;
    if (discreet && text.trim().isNotEmpty) {
      return Text(
        '•••••••• •••••••• ••••••••',
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
    return Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class MemoryPhoto extends ConsumerWidget {
  final String? data;
  final String? url;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final BoxFit fit;

  const MemoryPhoto({
    super.key,
    this.data,
    this.url,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(appDataProvider).discreet) {
      return ClipRRect(
        borderRadius: borderRadius,
        child: Container(
          width: width,
          height: height,
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: const Icon(Icons.hide_image_outlined),
        ),
      );
    }

    Widget child;
    if (data?.isNotEmpty ?? false) {
      child = Image.memory(
        base64Decode(data!),
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (context, error, stack) => _placeholder(),
      );
    } else if (url?.isNotEmpty ?? false) {
      child = Image.network(
        url!,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (context, error, stack) => _placeholder(),
      );
    } else {
      child = _placeholder();
    }
    return ClipRRect(borderRadius: borderRadius, child: child);
  }

  Widget _placeholder() => Container(
    width: width,
    height: height,
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFFD8C4C8), Color(0xFFA88990)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  final String text;
  final IconData icon;

  const EmptyState(
    this.text, {
    super.key,
    this.icon = Icons.auto_stories_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Icon(icon, size: 34, color: scheme.outline),
          const SizedBox(height: 10),
          Text(
            text,
            style: TextStyle(color: scheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class WelcomeOverlay extends ConsumerWidget {
  const WelcomeOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tagline.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.welcomeTitle,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.welcomeBody,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 22),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () =>
                        ref.read(appDataProvider.notifier).setWelcomeSeen(),
                    child: Text(l10n.startExploring),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
