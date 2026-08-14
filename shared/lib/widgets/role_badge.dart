import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class RoleBadge extends StatelessWidget {
  final String role;
  final String name;

  const RoleBadge({
    super.key,
    required this.role,
    required this.name,
  });

  @override
  Widget build(BuildContext context) {
    final isTrainer = role.toLowerCase() == 'trainer';
    final bgColor = isTrainer ? AppColors.trainerBadgeBg : AppColors.memberBadgeBg;
    final textColor = isTrainer ? AppColors.trainerBadgeText : AppColors.memberBadgeText;
    final labelRole = isTrainer ? 'Trainer' : 'Member';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: textColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: textColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$labelRole • $name',
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
