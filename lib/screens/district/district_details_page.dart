import 'package:flutter/material.dart';

import '../../models/district.dart';
import '../../services/progress_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/completion_feedback.dart';
import '../../widgets/metadata_chip.dart';

class DistrictDetailsPage extends StatefulWidget {
  final District district;

  const DistrictDetailsPage({super.key, required this.district});

  @override
  State<DistrictDetailsPage> createState() => _DistrictDetailsPageState();
}

class _DistrictDetailsPageState extends State<DistrictDetailsPage> {
  bool isCompleted = false;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadCompletion();
  }

  Future<void> loadCompletion() async {
    final completedIds = await ProgressService.getCompletedDistrictIds();
    if (!mounted) return;
    setState(() {
      isCompleted = completedIds.contains(widget.district.id);
      isLoading = false;
    });
  }

  Future<void> toggleCompletion() async {
    final completed = await ProgressService.toggleDistrict(widget.district.id);
    if (!mounted) return;
    setState(() => isCompleted = completed);
    if (completed) showCompletionFeedback(context, before: 0, after: 1);
  }

  @override
  Widget build(BuildContext context) {
    final district = widget.district;
    final accent = AppColors.categoryAccent('travel_exploration');
    final title = Theme.of(context).textTheme.titleLarge;
    return Scaffold(
      appBar: AppBar(title: Text(district.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Container(
            key: const ValueKey('district-hero'),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_city_outlined, size: 36, color: accent),
                const SizedBox(height: 10),
                Text(
                  district.name,
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                MetadataChip(label: 'District · ${district.stateName}'),
                const SizedBox(height: 14),
                Text(
                  district.description,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: CheckboxListTile(
              key: const ValueKey('district-explored'),
              value: isCompleted,
              onChanged: isLoading ? null : (_) => toggleCompletion(),
              title: Text(isCompleted ? 'Explored' : 'Mark as explored'),
              subtitle: const Text("Tick it once you've been there."),
            ),
          ),
          if (district.famousFor.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text('Famous for', style: title),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in district.famousFor)
                  MetadataChip(label: item),
              ],
            ),
          ],
          if (district.explore.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text('Things to explore', style: title),
            const SizedBox(height: 4),
            for (final item in district.explore)
              ListTile(
                contentPadding: EdgeInsets.zero,
                minVerticalPadding: 6,
                leading: Icon(Icons.explore_outlined, color: accent),
                title: Text(item),
              ),
          ],
          if (district.trivia case final trivia?) ...[
            const SizedBox(height: 18),
            Container(
              key: const ValueKey('district-trivia'),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.warm,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb_outline, color: AppColors.orange),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Did you know?',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          trivia,
                          style: const TextStyle(
                            height: 1.45,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
