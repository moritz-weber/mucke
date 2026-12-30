import 'dart:typed_data';

import 'package:crop_image/crop_image.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/l10n/localizations.dart';

import '../../domain/entities/cover_crop.dart';
import '../state/navigation_store.dart';
import '../theming.dart';

enum CoverCropMode { square, free, original }

/// Lets the user choose the part of a picked image used as an album cover.
class AlbumCoverCropPage extends StatefulWidget {
  const AlbumCoverCropPage({Key? key, required this.imageBytes})
      : super(key: key);

  final Uint8List imageBytes;

  @override
  State<AlbumCoverCropPage> createState() => _AlbumCoverCropPageState();
}

class _AlbumCoverCropPageState extends State<AlbumCoverCropPage> {
  late final CropController _controller;
  CoverCropMode _mode = CoverCropMode.square;
  bool _imageReady = false;

  @override
  void initState() {
    super.initState();
    _controller = CropController(aspectRatio: 1.0);
    _controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted || _imageReady || _controller.getImage() == null) return;
    setState(() => _imageReady = true);
  }

  void _setMode(CoverCropMode mode) {
    setState(() {
      _mode = mode;
      _controller.aspectRatio = mode == CoverCropMode.square ? 1.0 : null;
    });
  }

  void _apply() {
    if (!_imageReady) return;
    final navStore = GetIt.I<NavigationStore>();
    final crop = _mode == CoverCropMode.original
        ? CoverCrop.full
        : CoverCrop.fromRect(_controller.crop);
    _imageReady = false;
    navStore.pop<CoverCrop>(context, crop);
  }

  @override
  Widget build(BuildContext context) {
    final navStore = GetIt.I<NavigationStore>();
    final l10n = L10n.of(context)!;

    return Scaffold(
      backgroundColor: DARK1,
      appBar: AppBar(
        title: Text(l10n.customizeCover, style: TEXT_HEADER),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: l10n.cancel,
          onPressed: () => navStore.pop(context),
        ),
        actions: [
          IconButton(
            key: const ValueKey('ALBUM_COVER_CROP_APPLY'),
            icon: const Icon(Icons.check_rounded),
            tooltip: l10n.finish,
            onPressed: _imageReady ? _apply : null,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(HORIZONTAL_PADDING),
              child: CropImage(
                controller: _controller,
                image: Image(image: MemoryImage(widget.imageBytes)),
                minimumImageSize: 32.0,
                touchSize: 48.0,
                paddingSize: 8.0,
                alwaysMove: true,
                scrimColor: DARK1.withValues(alpha: 0.65),
                gridColor: Colors.white70,
                gridCornerColor: Colors.white,
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                HORIZONTAL_PADDING,
                0,
                HORIZONTAL_PADDING,
                HORIZONTAL_PADDING,
              ),
              child: SegmentedButton<CoverCropMode>(
                segments: [
                  ButtonSegment<CoverCropMode>(
                    value: CoverCropMode.square,
                    label: Text(l10n.cropSquare),
                    icon: const Icon(Icons.crop_square_rounded),
                  ),
                  ButtonSegment<CoverCropMode>(
                    value: CoverCropMode.free,
                    label: Text(l10n.cropFree),
                    icon: const Icon(Icons.crop_free_rounded),
                  ),
                  ButtonSegment<CoverCropMode>(
                    value: CoverCropMode.original,
                    label: Text(l10n.cropOriginal),
                    icon: const Icon(Icons.image_rounded),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (selection) => _setMode(selection.first),
                selectedIcon: const Icon(Icons.check_rounded),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
