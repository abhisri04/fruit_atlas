import 'package:flutter/material.dart';

import '../services/photo_credits.dart';
import '../theme/app_colors.dart';

/// "Photo: Jane Doe · CC BY-SA 4.0" under a bundled photo, when it has one.
class PhotoCreditLine extends StatefulWidget {
  final String itemId;
  const PhotoCreditLine({super.key, required this.itemId});

  @override
  State<PhotoCreditLine> createState() => _PhotoCreditLineState();
}

class _PhotoCreditLineState extends State<PhotoCreditLine> {
  PhotoCredit? credit;

  @override
  void initState() {
    super.initState();
    PhotoCredits.forItem(widget.itemId).then((c) {
      if (mounted && c != null) setState(() => credit = c);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = credit;
    if (c == null) return const SizedBox.shrink();
    return Padding(
      key: ValueKey('photo-credit-${widget.itemId}'),
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        'Photo: ${c.line}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: AppColors.muted, fontSize: 11),
      ),
    );
  }
}
