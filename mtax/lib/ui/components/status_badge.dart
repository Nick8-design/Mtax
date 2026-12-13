import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final bool compact;
  final bool isPendingSync;

  const StatusBadge({
    super.key,
    required this.status,
    this.compact = false,
    this.isPendingSync = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isPendingSync) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 12,
          vertical: compact ? 4 : 6,
        ),
        decoration: BoxDecoration(
          color: Colors.amber.shade50,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.amber.shade700, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off,
              size: compact ? 14 : 16,
              color: Colors.amber.shade900,
            ),
            const SizedBox(width: 4),
            Text(
              compact ? 'Pending Sync' : 'Offline Draft (Pending Sync)',
              style: TextStyle(
                color: Colors.amber.shade900,
                fontWeight: FontWeight.w700,
                fontSize: compact ? 12 : 13,
              ),
            ),
          ],
        ),
      );
    }

    final isSubmitted = status.toLowerCase() == 'submitted';

    final bgColor = isSubmitted
        ? AppTheme.accentTeal.withAlpha(30)
        : AppTheme.accentAmber.withAlpha(35);

    final fgColor = isSubmitted
        ? const Color(0xFF047857)
        : const Color(0xFFC2410C);

    final borderColor = isSubmitted
        ? const Color(0xFF10B981)
        : const Color(0xFFF97316);

    final icon = isSubmitted ? Icons.lock_outline : Icons.edit_note;
    final label = isSubmitted ? 'Submitted' : 'Draft';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: compact ? 14 : 16,
            color: fgColor,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: fgColor,
              fontWeight: FontWeight.w700,
              fontSize: compact ? 12 : 13,
            ),
          ),
        ],
      ),
    );
  }
}
