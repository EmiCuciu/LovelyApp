import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../data/app_state.dart';
import 'widgets.dart';

const _pageTurn = Duration(milliseconds: 250);

Future<void> showPhotoViewer(BuildContext context, String day, int index) =>
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: PhotoViewer(day: day, initialIndex: index),
      ),
    );

class PhotoViewer extends ConsumerStatefulWidget {
  final String day;
  final int initialIndex;

  const PhotoViewer({super.key, required this.day, required this.initialIndex});

  @override
  ConsumerState<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends ConsumerState<PhotoViewer> {
  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _previous() => _turn(-1);

  void _next() => _turn(1);

  void _turn(int delta) {
    final page = _pages.page!.round() + delta;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(page, duration: _pageTurn, curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final photos = ref.watch(dayPhotosProvider(widget.day));
    final cover = ref.watch(dayCoverProvider(widget.day));
    final index = _index < photos.length ? _index : photos.length - 1;
    final current = index < 0 ? null : photos[index];
    final isCover = current == cover;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): _previous,
        const SingleActivator(LogicalKeyboardKey.arrowRight): _next,
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).pop(),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            leading: const CloseButton(),
            title: current == null
                ? null
                : Text('${index + 1} / ${photos.length}'),
          ),
          body: Row(
            children: [
              IconButton(
                tooltip: l10n.previousPhoto,
                onPressed: index > 0 ? _previous : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  onPageChanged: (page) => setState(() => _index = page),
                  itemCount: photos.length,
                  itemBuilder: (context, page) => Semantics(
                    container: true,
                    image: true,
                    label: l10n.photoPosition(page + 1, photos.length),
                    child: MemoryPhoto(
                      data: photos[page].data,
                      url: photos[page].url,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.contain,
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.nextPhoto,
                onPressed: index < photos.length - 1 ? _next : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          bottomNavigationBar: current == null
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Center(
                      heightFactor: 1,
                      child: FilledButton.icon(
                        onPressed: isCover
                            ? null
                            : () => ref
                                  .read(appDataProvider.notifier)
                                  .setDayCover(
                                    widget.day,
                                    (current.data ?? current.url)!,
                                  ),
                        icon: Icon(
                          isCover ? Icons.check : Icons.image_outlined,
                        ),
                        label: Text(
                          isCover ? l10n.headerPhoto : l10n.useAsHeader,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
