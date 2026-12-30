import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get_it/get_it.dart';

import '../../domain/entities/artist.dart';
import '../../domain/entities/shuffle_mode.dart';
import '../state/navigation_store.dart';
import '../theming.dart';
import '../utils.dart' as utils;
import 'play_shuffle_button.dart';

const _artistCoverAlignment = Alignment(0.0, -0.33);

class ArtistHeader extends StatelessWidget {
  const ArtistHeader({
    Key? key,
    required this.artist,
    required this.info,
    required this.onPlay,
    this.onViewCover,
  }) : super(key: key);

  final Artist artist;
  final String info;
  final VoidCallback onPlay;
  final VoidCallback? onViewCover;

  @override
  Widget build(BuildContext context) {
    final navStore = GetIt.I<NavigationStore>();

    final imageHeight = MediaQuery.sizeOf(context).width / 2;
    final headerHeight = imageHeight + 48.0;
    final appBarColor = artist.color == null
        ? Theme.of(context).primaryColor
        : utils.bgColor(artist.color);
    final topPadding = MediaQuery.of(context).padding.top;
    return SliverAppBar(
      pinned: true,
      expandedHeight: headerHeight,
      backgroundColor: appBarColor,
      iconTheme: const IconThemeData(
        color: Colors.white,
      ),
      leading: IconButton(
        icon: const Icon(Icons.chevron_left_rounded),
        onPressed: () => navStore.pop(context),
      ),
      actions: [
        if (onViewCover != null)
          IconButton(
            icon: const Icon(Icons.zoom_in_rounded),
            onPressed: onViewCover,
          ),
      ],
      flexibleSpace: Builder(
        builder: (context) {
          final settings = context
              .dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
          final collapseProgress =
              settings == null || settings.maxExtent == settings.minExtent
                  ? 0.0
                  : ((settings.maxExtent - settings.currentExtent) /
                          (settings.maxExtent - settings.minExtent))
                      .clamp(0.0, 1.0);
          final compact = collapseProgress >= 1.0;
          final infoFade = ((collapseProgress - 0.2) / 0.3).clamp(0.0, 1.0);
          final buttonOffset = 64.0 * collapseProgress;

          return Stack(
            fit: StackFit.expand,
            children: [
              FlexibleSpaceBar(
                centerTitle: true,
                titlePadding: EdgeInsets.only(
                  left: 48.0,
                  right: 48.0,
                  top: topPadding,
                  bottom: 48.0 * (1.0 - collapseProgress),
                ),
                title: SizedBox.expand(
                  child: Align(
                    alignment: Alignment(0.0, 1.0 - collapseProgress),
                    child: Text(
                      artist.name,
                      style: TextStyle.lerp(
                        Theme.of(context).textTheme.displaySmall,
                        Theme.of(context).textTheme.titleLarge,
                        collapseProgress,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: compact ? 1 : 3,
                      overflow: compact ? TextOverflow.ellipsis : null,
                    ),
                  ),
                ),
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: Theme.of(context).scaffoldBackgroundColor,
                    ),
                    Positioned(
                      top: 0.0,
                      left: 0.0,
                      right: 0.0,
                      height: imageHeight + topPadding,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (artist.coverPath != null)
                            Positioned.fill(
                              child: ArtistCover(
                                image: utils.getArtistImage(artist.coverPath),
                                topPadding: topPadding,
                              ),
                            ),
                          Positioned(
                            top: 0.0,
                            left: 0.0,
                            right: 0.0,
                            height: 72.0,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Theme.of(context)
                                        .scaffoldBackgroundColor
                                        .withAlpha(200),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Theme.of(context).scaffoldBackgroundColor,
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: HORIZONTAL_PADDING,
                bottom: 4.0 - buttonOffset,
                child: PlayShuffleButton(
                  size: 56,
                  shuffleMode: ShuffleMode.plus,
                  onPressed: onPlay,
                ),
              ),
              Positioned(
                left: 80.0,
                right: 80.0,
                bottom: 24.0,
                child: Opacity(
                  opacity: 1.0 - infoFade,
                  child: Text(
                    info,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class ArtistCover extends StatefulWidget {
  const ArtistCover({
    super.key,
    required this.image,
    required this.topPadding,
  });

  final ImageProvider image;
  final double topPadding;

  @override
  State<ArtistCover> createState() => _ArtistCoverState();
}

class _ArtistCoverState extends State<ArtistCover> {
  ImageInfo? _imageInfo;
  ImageStream? _imageStream;
  late final ImageStreamListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = ImageStreamListener(_handleImageFrame);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveImage();
  }

  @override
  void didUpdateWidget(covariant ArtistCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.image != oldWidget.image) {
      _resolveImage();
    }
  }

  void _resolveImage() {
    final stream = widget.image.resolve(
      createLocalImageConfiguration(context),
    );
    if (stream.key == _imageStream?.key) return;

    _imageStream?.removeListener(_listener);
    _replaceImage(null);
    _imageStream = stream;
    _imageStream!.addListener(_listener);
  }

  void _handleImageFrame(ImageInfo imageInfo, bool synchronousCall) {
    if (!mounted) {
      imageInfo.dispose();
      return;
    }
    _replaceImage(imageInfo);
    setState(() {});
  }

  void _replaceImage(ImageInfo? imageInfo) {
    final oldImageInfo = _imageInfo;
    _imageInfo = imageInfo;
    if (oldImageInfo != null) {
      SchedulerBinding.instance.addPostFrameCallback(
        (_) => oldImageInfo.dispose(),
      );
    }
  }

  @override
  void dispose() {
    _imageStream?.removeListener(_listener);
    _replaceImage(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ArtistCoverPainter(
        imageInfo: _imageInfo,
        topPadding: widget.topPadding,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _ArtistCoverPainter extends CustomPainter {
  const _ArtistCoverPainter({
    required this.imageInfo,
    required this.topPadding,
  });

  final ImageInfo? imageInfo;
  final double topPadding;

  @override
  void paint(Canvas canvas, Size size) {
    final image = imageInfo?.image;
    if (image == null || size.isEmpty || size.height <= topPadding) return;

    final scale = imageInfo!.scale;
    final inputSize = Size(image.width.toDouble(), image.height.toDouble());
    final visibleRect = Rect.fromLTWH(
      0.0,
      topPadding,
      size.width,
      size.height - topPadding,
    );
    final fittedSizes = applyBoxFit(
      BoxFit.cover,
      inputSize / scale,
      visibleRect.size,
    );
    final sourceSize = fittedSizes.source * scale;
    final destinationSize = fittedSizes.destination;
    final halfWidthDelta = (visibleRect.width - destinationSize.width) / 2.0;
    final halfHeightDelta = (visibleRect.height - destinationSize.height) / 2.0;
    final destination = Rect.fromLTWH(
      visibleRect.left +
          halfWidthDelta +
          _artistCoverAlignment.x * halfWidthDelta,
      visibleRect.top +
          halfHeightDelta +
          _artistCoverAlignment.y * halfHeightDelta,
      destinationSize.width,
      destinationSize.height,
    );
    final sourceRect = _artistCoverAlignment.inscribe(
      sourceSize,
      Offset.zero & inputSize,
    );
    if (sourceRect.height <= 0.0 || destination.height <= 0.0) return;

    final paint = Paint()..filterQuality = FilterQuality.medium;
    final logicalPixelsPerImagePixel = destination.height / sourceRect.height;
    final hiddenHeight = sourceRect.top * logicalPixelsPerImagePixel;
    final drawnHiddenHeight = math.min(hiddenHeight, visibleRect.top);

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    if (drawnHiddenHeight > 0.0) {
      final sourceStart =
          sourceRect.top - drawnHiddenHeight / logicalPixelsPerImagePixel;
      canvas.drawImageRect(
        image,
        Rect.fromLTRB(
          sourceRect.left,
          sourceStart,
          sourceRect.right,
          sourceRect.top,
        ),
        Rect.fromLTRB(
          destination.left,
          visibleRect.top - drawnHiddenHeight,
          destination.right,
          visibleRect.top,
        ),
        paint,
      );
    }

    canvas.drawImageRect(image, sourceRect, destination, paint);

    final gapBottom = visibleRect.top - drawnHiddenHeight;
    if (gapBottom > 0.0) {
      final edgeY = sourceRect.top > 0.0 ? 0.0 : sourceRect.top;
      final edgeHeight = math.min(1.0, sourceRect.height);
      canvas.drawImageRect(
        image,
        Rect.fromLTRB(
          sourceRect.left,
          edgeY,
          sourceRect.right,
          edgeY + edgeHeight,
        ),
        Rect.fromLTRB(
          destination.left,
          0.0,
          destination.right,
          gapBottom,
        ),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ArtistCoverPainter oldDelegate) {
    return oldDelegate.imageInfo != imageInfo ||
        oldDelegate.topPadding != topPadding;
  }
}
