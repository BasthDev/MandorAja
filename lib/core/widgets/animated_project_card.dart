import 'package:flutter/material.dart';
import '../../models/project_model.dart';
import '../theme/app_theme.dart';

class AnimatedProjectCard extends StatefulWidget {
  const AnimatedProjectCard({
    super.key,
    required this.project,
    this.onTap,
  });

  final ProjectModel project;
  final VoidCallback? onTap;

  @override
  State<AnimatedProjectCard> createState() => _AnimatedProjectCardState();
}

class _AnimatedProjectCardState extends State<AnimatedProjectCard> {
  bool _pressed = false;

  (String, Color) _statusBadge(ProjectStatus status) {
    return switch (status) {
      ProjectStatus.pendingSurvey => ('Menunggu Survei', Colors.orange.shade700),
      ProjectStatus.negotiating => ('Negosiasi RAB', Colors.blue.shade700),
      ProjectStatus.awaitingDp => ('Menunggu DP', Colors.purple.shade700),
      ProjectStatus.inProgress => ('Sedang Berjalan', Colors.teal.shade700),
      ProjectStatus.completed => ('Selesai', Colors.green.shade700),
      ProjectStatus.cancelled => ('Dibatalkan', Colors.red.shade700),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (label, color) = _statusBadge(widget.project.status);
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: (_pressed && !disableAnim) ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEAECEF)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.project.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.category_outlined, size: 14, color: Colors.black54),
                  const SizedBox(width: 6),
                  Text(
                    widget.project.category,
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 14, color: Colors.black54),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.project.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: Colors.black54),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
