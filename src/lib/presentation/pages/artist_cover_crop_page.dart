import 'dart:typed_data';

import 'package:crop_image/crop_image.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/l10n/localizations.dart';

import '../../domain/entities/cover_crop.dart';
import '../state/navigation_store.dart';
import '../theming.dart';

enum ArtistCoverCropMode { landscape, free, none }

/// Lets the user choose the part of a picked image used as an artist cover.
class ArtistCoverCropPage extends StatefulWidget {
  const ArtistCoverCropPage({
    Key? key,
    required this.imageBytes,
    this.onApply,
  }) : super(key: key);

  final Uint8List imageBytes;
  final Future<void> Function(CoverCrop)? onApply;

  @override
  State<ArtistCoverCropPage> createState() => _ArtistCoverCropPageState();
}

class _ArtistCoverCropPageState extends State<ArtistCoverCropPage> {
  static const _landscapeAspectRatio = 3 / 2;

  late final CropController _controller;
  ArtistCoverCropMode _mode = ArtistCoverCropMode.landscape;
  bool _imageReady = false;
  bool _isApplying = false;

  @override
  void initState() {
    super.initState();
    _controller = CropController(aspectRatio: _landscapeAspectRatio);
    _controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted || _imageReady || _mode == ArtistCoverCropMode.none) return;
    if (_controller.getImage() == null) return;
    setState(() => _imageReady = true);
  }

  void _setMode(ArtistCoverCropMode mode) {
    if (_isApplying) return;
    setState(() {
      _mode = mode;
      _imageReady =
          mode == ArtistCoverCropMode.none || _controller.getImage() != null;
      _controller.aspectRatio =
          mode == ArtistCoverCropMode.landscape ? _landscapeAspectRatio : null;
    });
  }

  Future<void> _apply() async {
    if (!_imageReady || _isApplying) return;
    final navStore = GetIt.I<NavigationStore>();
    final crop = _mode == ArtistCoverCropMode.none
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
            key: const ValueKey('ARTIST_COVER_CROP_APPLY'),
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
                child: _mode == ArtistCoverCropMode.none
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
              child: SegmentedButton<ArtistCoverCropMode>(
                segments: [
                  ButtonSegment<ArtistCoverCropMode>(
                    value: ArtistCoverCropMode.landscape,
                    label: Text(l10n.cropLandscape),
                    icon: const Icon(Icons.crop_landscape_rounded),
                  ),
                  ButtonSegment<ArtistCoverCropMode>(
                    value: ArtistCoverCropMode.free,
                    label: Text(l10n.cropFree),
                    icon: const Icon(Icons.crop_free_rounded),
                  ),
                  ButtonSegment<ArtistCoverCropMode>(
                    value: ArtistCoverCropMode.none,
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
