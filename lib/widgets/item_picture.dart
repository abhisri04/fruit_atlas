import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/item_photos.dart';
import '../services/log_photo_service.dart';
import '../theme/app_colors.dart';

/// The picture for one item: your own photo when you have logged one,
/// otherwise a bundled photo (if the item has one), otherwise [fallback].
///
/// As a small tile it fills a [size] square. As a [hero] it shows a wide
/// picture at the top of a detail page, and falls back to [fallback] alone.
class ItemPicture extends StatefulWidget {
  /// The log photo reference, e.g. "bird:bird_peacock".
  final String reference;

  /// The item id to look up a bundled photo for (see [ItemPhotos]).
  final String? photoId;
  final Widget fallback;
  final double size;
  final bool hero;

  const ItemPicture({
    super.key,
    required this.reference,
    required this.fallback,
    this.photoId,
    this.size = 40,
  }) : hero = false;

  const ItemPicture.hero({
    super.key,
    required this.reference,
    required this.fallback,
    this.photoId,
  }) : hero = true,
       size = 72;

  @override
  State<ItemPicture> createState() => _ItemPictureState();
}

class _ItemPictureState extends State<ItemPicture> {
  Uint8List? mine;
  ItemPhoto? bundled;

  @override
  void initState() {
    super.initState();
    mine = LogPhotoService.cached(widget.reference);
    LogPhotoService.changes.addListener(_load);
    _load();
    _loadBundled();
  }

  @override
  void didUpdateWidget(ItemPicture old) {
    super.didUpdateWidget(old);
    if (old.reference != widget.reference) {
      mine = LogPhotoService.cached(widget.reference);
      _load();
    }
    if (old.photoId != widget.photoId) _loadBundled();
  }

  Future<void> _loadBundled() async {
    final id = widget.photoId;
    if (id == null) {
      bundled = null;
      return;
    }
    bundled = ItemPhotos.cached(id);
    if (bundled != null) return;
    final p = await ItemPhotos.photo(id);
    if (mounted && id == widget.photoId && p != null) {
      setState(() => bundled = p);
    }
  }

  @override
  void dispose() {
    LogPhotoService.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final reference = widget.reference;
    final p = await LogPhotoService.photo(reference);
    if (mounted && reference == widget.reference && p != mine) {
      setState(() => mine = p);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ImageProvider? image = mine != null
        ? MemoryImage(mine!)
        : bundled != null
        ? AssetImage(bundled!.image)
        : null;
    if (image == null) return widget.fallback;
    final picture = Image(
      image: image,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => widget.fallback,
    );
    if (!widget.hero) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(widget.size / 3),
        child: SizedBox.square(dimension: widget.size, child: picture),
      );
    }
    final credit = mine == null ? bundled?.credit : null;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: AspectRatio(aspectRatio: 4 / 3, child: picture),
        ),
        if (mine != null)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Your photo',
              style: TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          )
        else if (credit != null && credit.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Photo: $credit',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ),
      ],
    );
  }
}
