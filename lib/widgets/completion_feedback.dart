import 'dart:async';

import 'package:flutter/material.dart';

import '../models/achievement.dart';
import '../models/celebration_event.dart';
import '../services/celebration_service.dart';
import '../theme/app_colors.dart';

/// Called only after a successful user-initiated completion write.
void showCompletionFeedback(
  BuildContext context, {
  required int before,
  required int after,
  int total = 0,
  String? challengeId,
}) {
  if (after <= before) return;
  final unlocked = Achievement.forChallenge(challengeId ?? '')
      .where((a) => a.threshold > before && a.threshold <= after);
  final complete = total > 0 && before < total && after >= total;
  if (complete) {
    unawaited(
      CelebrationService.instance.emitOnce(
        CelebrationEvent(
          id: 'collection:${challengeId ?? 'generic'}:$total',
          kind: CelebrationKind.collectionComplete,
          intensity: CelebrationIntensity.large,
          title: 'Collection complete',
          message: 'Every experience in this journey is complete.',
        ),
      ),
    );
  } else if (unlocked.isNotEmpty) {
    final achievement = unlocked.last;
    unawaited(
      CelebrationService.instance.emitOnce(
        CelebrationEvent(
          id: 'achievement:${achievement.id}',
          kind: CelebrationKind.achievement,
          intensity: CelebrationIntensity.large,
          title: 'Achievement unlocked',
          message: achievement.title,
          xp: 25,
        ),
      ),
    );
  }
  if (!complete && unlocked.isEmpty) {
    // The everyday moment: a marble flies into your jar (RewardFeedbackHost).
    // If the record already announced this tick, the host shows it once.
    CelebrationService.instance.emit(
      CelebrationEvent(
        id: 'tick:${challengeId ?? 'item'}:${DateTime.now().microsecondsSinceEpoch}',
        kind: CelebrationKind.canonicalCompletion,
        intensity: CelebrationIntensity.small,
        title: 'Added to your jar',
        message: 'Added to your jar',
      ),
    );
    return;
  }
  final text = complete
      ? 'Collection complete. Every experience counts.'
      : 'Achievement unlocked: ${unlocked.last.title}';
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.primary,
      duration: const Duration(seconds: 3),
      content: Row(
        children: [
          const Icon(Icons.emoji_events_outlined, color: Colors.white),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    ),
  );
}
