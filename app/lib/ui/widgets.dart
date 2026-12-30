import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter/services.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/app_state.dart';
import '../data/media/media_providers.dart';
import '../data/models.dart';

const wideLayoutBreakpoint = 900.0;

bool isWideLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= wideLayoutBreakpoint;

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

bool sameEntry(MemoryEntry a, MemoryEntry b) =>
    jsonEncode(a.toJson()) == jsonEncode(b.toJson());

Future<bool> confirmShare(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.shareConfirmTitle),
      content: Text(l10n.shareConfirmBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.share),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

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

class FocusableTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final String? label;
  final bool selected;

  const FocusableTap({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
    this.label,
    this.selected = false,
  });

  @override
  State<FocusableTap> createState() => _FocusableTapState();
}

class _FocusableTapState extends State<FocusableTap> {
  bool _highlighted = false;

  void _activate() => widget.onTap?.call();

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: widget.label,
        selected: widget.selected,
        onTap: widget.onTap,
        child: FocusableActionDetector(
          enabled: widget.onTap != null,
          mouseCursor: SystemMouseCursors.click,
          onShowFocusHighlight: (value) => setState(() => _highlighted = value),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => _activate(),
            ),
            ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
              onInvoke: (_) => _activate(),
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: widget.borderRadius,
                border: _highlighted
                    ? Border.all(
                        color: Theme.of(context).colorScheme.onSurface,
                        width: 3,
                      )
                    : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class CodePointLimit extends TextInputFormatter {
  final int max;

  const CodePointLimit(this.max);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.runes.length <= max) return newValue;
    if (oldValue.text.runes.length == max) return oldValue;
    final text = String.fromCharCodes(newValue.text.runes.take(max));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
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

const _thumbnailSide = 200.0;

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

    final sides = [?width, ?height].where((side) => side.isFinite);
    final side = sides.length == 2 ? sides.reduce(max) : null;
    final small = side != null && side <= _thumbnailSide;
    final decodeWidth = small
        ? (side * MediaQuery.devicePixelRatioOf(context) * 1.5).round()
        : ref.watch(mediaConfigProvider).displayEdge;

    Widget image(Uint8List bytes, [String description = '']) => Image.memory(
      bytes,
      fit: fit,
      width: width,
      height: height,
      cacheWidth: decodeWidth,
      semanticLabel: description.isEmpty ? null : description,
      errorBuilder: (context, error, stack) => _placeholder(),
    );

    final mediaId = data == null ? null : mediaIdOf(data!);
    Widget child;
    if (mediaId != null) {
      final media = ref
          .watch(
            mediaImageProvider((
              mediaId,
              small ? MediaVariant.thumb : MediaVariant.display,
            )),
          )
          .value;
      final bytes = media?.bytes;
      child = bytes == null ? _placeholder() : image(bytes, media!.description);
    } else if (data?.isNotEmpty ?? false) {
      child = image(base64Decode(data!));
    } else if (url?.isNotEmpty ?? false) {
      child = Image.network(
        url!,
        cacheWidth: decodeWidth,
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

class ProfileAvatar extends StatelessWidget {
  final Profile? profile;
  final double radius;

  const ProfileAvatar({super.key, required this.profile, this.radius = 16});

  @override
  Widget build(BuildContext context) {
    final avatar = profile?.avatar;
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundImage: avatar == null
            ? null
            : MemoryImage(base64Decode(avatar)),
        child: avatar == null ? Icon(Icons.person_outline, size: radius) : null,
      ),
    );
  }
}
