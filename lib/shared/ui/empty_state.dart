// C-18 Empty state
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String? text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: c.muted,
              shape: BoxShape.circle,
              border: Border.all(color: c.borderStrong, width: 1.5),
            ),
            child: Icon(icon, size: 24, color: c.mutedForeground),
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppText.subheading.copyWith(fontSize: 15, color: c.foreground),
          ),
          if (text != null) ...[
            const SizedBox(height: AppSpace.s2),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Text(
                text!,
                textAlign: TextAlign.center,
                style: AppText.bodySm.copyWith(color: c.mutedForeground),
              ),
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s3),
            Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: actions),
          ],
        ],
      ),
    );
  }
}
