import 'package:flutter/material.dart';
import '../core/constants/colors.dart';

class RiskBadge extends StatelessWidget {
  final String level;
  final int? score;
  final bool isCompact;

  const RiskBadge({
    super.key,
    required this.level,
    this.score,
    this.isCompact = false,
  });

  Color get color {
    final l = level.toLowerCase();
    if (l == 'critical' || l == 'phishing') {
      return AppColors.dangerRed;
    } else if (l == 'high') {
      return const Color(0xFFFF5252);
    } else if (l == 'medium' || l == 'suspicious') {
      return AppColors.warningAmber;
    }
    return AppColors.safeGreen;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 8 : 14,
        vertical: isCompact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: isCompact ? 6 : 8,
            height: isCompact ? 6 : 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: isCompact ? 4 : 6),
          Flexible(
            child: Text(
              score != null ? "${level.toUpperCase()} ($score%)" : level.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: isCompact ? 10 : 13,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
