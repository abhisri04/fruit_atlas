import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/app_branding.dart';
import '../../theme/app_colors.dart';
import '../../services/analytics.dart';

/// The privacy promise in plain words, with the full policy's address.
class PrivacyPage extends StatelessWidget {
  static const policyUrl =
      'https://abhisri04.github.io/fruit_atlas/privacy.html';

  const PrivacyPage({super.key});

  static const _points = [
    (
      Icons.person_off_outlined,
      'No account needed',
      'Use everything without signing in. Then your record stays on this '
          'device.',
    ),
    (
      Icons.cloud_done_outlined,
      'Signing in backs up your jar',
      'Optional, for adults. Your record (not your photos) is copied to the '
          'cloud so it survives a new phone.',
    ),
    (
      Icons.insights_outlined,
      'Usage only if you allow it',
      'We count how the app is used, like which collections are popular and '
          'your rough country (from your connection), only after you tap '
          'Allow. We never ask for your location, photos or contacts.',
    ),
    (
      Icons.block_outlined,
      'Never sold, no ads',
      "We don't sell data or show ads, and your record is never visible to "
          'others unless you share it.',
    ),
    (
      Icons.delete_outline,
      'Delete any time',
      "Delete your account and its backup from My Life. Clear the app's data "
          "to remove what's on this phone.",
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Privacy')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(
          '${AppBranding.appName} and your data',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 16),
        for (final (icon, title, body) in _points)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: AppColors.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        body,
                        style: const TextStyle(
                          color: AppColors.muted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (Analytics.available)
          ValueListenableBuilder<bool?>(
            valueListenable: Analytics.consent,
            builder: (context, allowed, _) => SwitchListTile(
              key: const ValueKey('privacy-analytics-switch'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Help improve TriJar'),
              subtitle: const Text(
                'Count how the app is used. Never your notes or photos.',
              ),
              value: allowed == true,
              onChanged: (on) => Analytics.setConsent(on),
            ),
          ),
        const SizedBox(height: 8),
        const Text(
          'Full privacy policy',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const SelectableText(
          policyUrl,
          style: TextStyle(color: AppColors.primary),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey('privacy-copy-link'),
            onPressed: () async {
              await Clipboard.setData(const ClipboardData(text: policyUrl));
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(const SnackBar(content: Text('Link copied')));
              }
            },
            icon: const Icon(Icons.link, size: 18),
            label: const Text('Copy link'),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Questions? trijar.app@gmail.com',
          style: TextStyle(color: AppColors.muted),
        ),
      ],
    ),
  );
}
