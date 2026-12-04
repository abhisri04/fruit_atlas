import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/log_photo_service.dart';
import '../theme/app_colors.dart';

/// Picks a photo from the gallery, small enough to keep on the device.
Future<Uint8List?> pickLogPhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1200,
    maxHeight: 1200,
    imageQuality: 70,
  );
  return file?.readAsBytes();
}

/// "Add a photo (optional)" for something you logged, or the photo itself
/// with change and remove.
class LogPhotoTile extends StatefulWidget {
  final String reference;
  final Future<Uint8List?> Function() pick;

  /// A single row with a small thumbnail, for tight spaces.
  final bool compact;
  const LogPhotoTile({
    super.key,
    required this.reference,
    this.pick = pickLogPhoto,
    this.compact = false,
  });

  @override
  State<LogPhotoTile> createState() => _LogPhotoTileState();
}

class _LogPhotoTileState extends State<LogPhotoTile> {
  Uint8List? photo;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(LogPhotoTile old) {
    super.didUpdateWidget(old);
    if (old.reference != widget.reference) _load();
  }

  Future<void> _load() async {
    final p = await LogPhotoService.photo(widget.reference);
    if (mounted) setState(() => photo = p);
  }

  Future<void> _choose() async {
    try {
      final bytes = await widget.pick();
      if (bytes == null) return;
      await LogPhotoService.setPhoto(widget.reference, bytes);
      if (mounted) setState(() => photo = bytes);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't save that photo. Try again.")),
        );
      }
    }
  }

  Future<void> _remove() async {
    await LogPhotoService.remove(widget.reference);
    if (mounted) setState(() => photo = null);
  }

  @override
  Widget build(BuildContext context) {
    final p = photo;
    if (p == null) {
      return Material(
        type: MaterialType.transparency,
        child: ListTile(
          key: const ValueKey('log-photo-add'),
          dense: true,
          leading: const Icon(Icons.add_a_photo_outlined),
          title: const Text('Add a photo (optional)'),
          // Testers asked whether photos are posted somewhere. They aren't.
          subtitle: const Text('Stays on your phone, just for you'),
          onTap: _choose,
        ),
      );
    }
    if (widget.compact) {
      return Material(
        type: MaterialType.transparency,
        child: ListTile(
          key: const ValueKey('log-photo-compact'),
          dense: true,
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              p,
              key: const ValueKey('log-photo'),
              width: 40,
              height: 40,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const Icon(Icons.image_outlined),
            ),
          ),
          title: const Text('Your photo'),
          subtitle: const Text('Tap to change'),
          onTap: _choose,
          trailing: IconButton(
            key: const ValueKey('log-photo-remove'),
            tooltip: 'Remove photo',
            onPressed: _remove,
            icon: const Icon(Icons.delete_outline),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              p,
              key: const ValueKey('log-photo'),
              height: 200,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => Container(
                height: 120,
                color: AppColors.surface,
                alignment: Alignment.center,
                child: const Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                key: const ValueKey('log-photo-change'),
                onPressed: _choose,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Change'),
              ),
              TextButton.icon(
                key: const ValueKey('log-photo-remove'),
                onPressed: _remove,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Remove'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
