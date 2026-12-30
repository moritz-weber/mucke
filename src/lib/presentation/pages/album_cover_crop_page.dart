import 'dart:typed_data';

import 'package:crop_image/crop_image.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/l10n/localizations.dart';

import '../../domain/entities/cover_crop.dart';
import '../state/navigation_store.dart';
import '../theming.dart';

enum CoverCropMode { square, free, none }

/// Lets the user choose the part of a picked image used as an album cover.
class AlbumCoverCropPage extends StatefulWidget {
  const AlbumCoverCropPage({
    Key? key,
    required this.imageBytes,
    this.onApply,
  }) : super(key: key);

  final Uint8List imageBytes;
  final Future<void> Function(CoverCrop)? onApply;

  @override
  State<AlbumCoverCropPage> createState() => _AlbumCoverCropPageState();
}

class _AlbumCoverCropPageState extends State<AlbumCoverCropPage> {
  late final CropController _controller;
  CoverCropMode _mode = CoverCropMode.square;
  bool _imageReady = false;
  bool _isApplying = false;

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
    if (!mounted || _imageReady || _mode == CoverCropMode.none) return;
    if (_controller.getImage() == null) return;
    setState(() => _imageReady = true);
  }

  void _setMode(CoverCropMode mode) {
    if (_isApplying) return;
    setState(() {
      _mode = mode;
      _imageReady =
          mode == CoverCropMode.none || _controller.getImage() != null;
      _controller.aspectRatio = mode == CoverCropMode.square ? 1.0 : null;
    });
  }

  Future<void> _apply() async {
    if (!_imageReady || _isApplying) return;
    final navStore = GetIt.I<NavigationStore>();
    final crop = _mode == CoverCropMode.none
        ? CoverCrop.full
        : CoverCrop.fromRect(_controller.crop);
    final onApply = widget.onApply;
    if (onApply == null) {
      navStore.pop<CoverCrop>(context, crop);
      return;
    }

    setState(() => _isApplying = true);
    try {
      await onApply(crop);
      if (!mounted) return;
      navStore.pop<CoverCrop>(context, crop);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(L10n.of(context)!.errorSetCover),
          duration: const Duration(seconds: 5),
          showCloseIcon: true,
        ),
      );
    } finally {
      if (mounted) setState(() => _isApplying = false);
    }
  }

  Widget _buildImagePreview() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Image(
        image: MemoryImage(widget.imageBytes),
        fit: BoxFit.contain,
      ),
    );
  }

  Widget _buildCropEditor() {
    return CropImage(
      controller: _controller,
      image: Image(image: MemoryImage(widget.imageBytes)),
      minimumImageSize: 32.0,
      touchSize: 48.0,
      paddingSize: 8.0,
      alwaysMove: true,
      scrimColor: DARK1.withValues(alpha: 0.65),
      gridColor: Colors.white70,
      gridCornerColor: Colors.white,
    );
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
          onPressed: _isApplying ? null : () => navStore.pop(context),
        ),
        actions: [
          IconButton(
            key: const ValueKey('ALBUM_COVER_CROP_APPLY'),
            icon: _isApplying
                ? const SizedBox(
                    width: 20.0,
                    height: 20.0,
                    child: CircularProgressIndicator(strokeWidth: 2.0),
                  )
                : const Icon(Icons.check_rounded),
            tooltip: l10n.finish,
            onPressed: _imageReady && !_isApplying ? _apply : null,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(HORIZONTAL_PADDING),
              child: IgnorePointer(
                ignoring: _isApplying,
                child: _mode == CoverCropMode.none
                    ? _buildImagePreview()
                    : _buildCropEditor(),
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
                    value: CoverCropMode.none,
                    label: Text(l10n.cropNone),
                    icon: const Icon(Icons.image_rounded),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: _isApplying
                    ? null
                    : (selection) => _setMode(selection.first),
                selectedIcon: const Icon(Icons.check_rounded),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
