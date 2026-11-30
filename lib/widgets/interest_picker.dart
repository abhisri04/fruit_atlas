import 'package:flutter/material.dart';

import '../services/user_profile_service.dart';
import '../theme/app_colors.dart';

/// Tiles for "What are you into?": an icon, a name and what's inside, so
/// people pick with confidence. Used by the welcome and by the edit sheet.
class InterestPicker extends StatelessWidget {
  final Set<String> selected;

  /// Called with the interest tapped; the owner adds or removes it.
  final ValueChanged<String> onToggle;

  /// White-on-colour, for the welcome's gradient.
  final bool onDark;
  const InterestPicker({
    super.key,
    required this.selected,
    required this.onToggle,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 10.0;
      final width = (constraints.maxWidth - gap) / 2;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final interest in Interests.all)
            SizedBox(
              width: width,
              child: _InterestTile(
                interest: interest,
                selected: selected.contains(interest.id),
                onDark: onDark,
                onTap: () => onToggle(interest.id),
              ),
            ),
        ],
      );
    },
  );
}

class _InterestTile extends StatelessWidget {
  final Interest interest;
  final bool selected;
  final bool onDark;
  final VoidCallback onTap;
  const _InterestTile({
    required this.interest,
    required this.selected,
    required this.onDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final background = selected
        ? (onDark ? Colors.white : AppColors.primary.withValues(alpha: .1))
        : (onDark ? Colors.white.withValues(alpha: .12) : AppColors.surface);
    final border = selected
        ? (onDark ? AppColors.gold : AppColors.primary)
        : (onDark ? Colors.white.withValues(alpha: .25) : AppColors.outline);
    final title = selected
        ? AppColors.ink
        : (onDark ? Colors.white : AppColors.ink);
    final body = selected
        ? AppColors.muted
        : (onDark ? Colors.white.withValues(alpha: .75) : AppColors.muted);
    final icon = selected
        ? AppColors.primary
        : (onDark ? AppColors.gold : AppColors.primary);
    return Semantics(
      button: true,
      selected: selected,
      label: '${interest.label}. ${interest.blurb}',
      excludeSemantics: true,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: ValueKey('interest-${interest.id}'),
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            constraints: const BoxConstraints(minHeight: 96),
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border, width: selected ? 2 : 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(interest.icon, color: icon, size: 24),
                    const Spacer(),
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 160),
                      opacity: selected ? 1 : 0,
                      child: const Icon(
                        Icons.check_circle,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  interest.label,
                  maxLines: 2,
                  style: TextStyle(
                    color: title,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  interest.blurb,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: body, fontSize: 12, height: 1.25),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lets someone change what they're into, any time. Returns true if saved.
Future<bool> showInterestSheet(BuildContext context) async {
  final current = (await UserProfileService.picked()).toSet();
  if (!context.mounted) return false;
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _InterestSheet(initial: current),
  );
  return saved ?? false;
}

class _InterestSheet extends StatefulWidget {
  final Set<String> initial;
  const _InterestSheet({required this.initial});

  @override
  State<_InterestSheet> createState() => _InterestSheetState();
}

class _InterestSheetState extends State<_InterestSheet> {
  late final picked = {...widget.initial};

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: .85,
    maxChildSize: .95,
    builder: (context, controller) => Column(
      children: [
        Expanded(
          child: ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            children: [
              const Text(
                'What are you into?',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              const Text(
                'We\'ll show these first. Everything else is still in '
                'Explore.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              InterestPicker(
                selected: picked,
                onToggle: (id) =>
                    setState(() => picked.remove(id) || picked.add(id)),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: FilledButton(
              key: const ValueKey('interests-save'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: () async {
                // In the order picked: the first one leads on Home.
                await UserProfileService.setInterests(picked.toList());
                if (context.mounted) Navigator.pop(context, true);
              },
              child: Text(
                picked.isEmpty ? 'Save' : 'Save (${picked.length} picked)',
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
