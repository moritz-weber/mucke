import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/l10n/localizations.dart';

import '../state/navigation_store.dart';
import '../theming.dart';

class CoverPage extends StatefulWidget {
  const CoverPage({
    Key? key,
    required this.title,
    required this.image,
    required this.customCover,
    this.subtitle,
    this.onEditCover,
    this.onResetCover,
    this.onLoad,
    this.editKey = const ValueKey('ALBUM_COVER_EDIT'),
    this.resetKey = const ValueKey('ALBUM_COVER_RESET'),
  }) : super(key: key);

  final String title;
  final String? subtitle;
  final ImageProvider image;
  final bool customCover;
  final Future<void> Function()? onEditCover;
  final Future<void> Function()? onResetCover;
  final Future<void> Function()? onLoad;
  final Key editKey;
  final Key resetKey;

  @override
  State<CoverPage> createState() => _CoverPageState();
}

class _CoverPageState extends State<CoverPage> {
  static const List<Shadow> _shadows = [
    Shadow(color: DARK1, blurRadius: 16.0),
  ];

  bool _isBusy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    final onLoad = widget.onLoad;
    if (onLoad != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _run(onLoad);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final NavigationStore navStore = GetIt.I<NavigationStore>();

    return Scaffold(
      backgroundColor: DARK1,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0.0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [DARK1, DARK1.withValues(alpha: 0.0)],
            ),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, shadows: _shadows),
          onPressed: () => navStore.pop(context),
        ),
        actions: [
          if (widget.onResetCover != null && widget.customCover)
            IconButton(
              key: widget.resetKey,
              icon: const Icon(Icons.restart_alt_rounded, shadows: _shadows),
              tooltip: L10n.of(context)!.resetCover,
              onPressed: _isBusy ? null : () => _run(widget.onResetCover!),
            ),
          if (widget.onEditCover != null)
            IconButton(
              key: widget.editKey,
              icon: const Icon(Icons.insert_photo_rounded, shadows: _shadows),
              tooltip: L10n.of(context)!.customizeCover,
              onPressed: _isBusy ? null : () => _run(widget.onEditCover!),
            ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            minScale: 1.0,
            maxScale: 4.0,
            child: SizedBox.expand(
              child: Image(
                image: widget.image,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.only(
                  top: 64.0,
                  left: HORIZONTAL_PADDING,
                  right: HORIZONTAL_PADDING,
                  bottom: HORIZONTAL_PADDING,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [DARK1.withValues(alpha: 0.0), DARK1],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.title,
                        style: TEXT_HEADER.copyWith(shadows: _shadows),
                        textAlign: TextAlign.center,
                      ),
                      if (widget.subtitle != null) ...[
                        const SizedBox(height: 4.0),
                        Text(
                          widget.subtitle!,
                          style: TEXT_SUBTITLE.copyWith(shadows: _shadows),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_isBusy)
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                  color: DARK1.withValues(alpha: 0.4),
                  child: const Center(
                    child: SizedBox(
                      width: 48.0,
                      height: 48.0,
                      child: CircularProgressIndicator(strokeWidth: 4.0),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
