import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, this.photoUrl, required this.name, this.radius = 40});

  final String? photoUrl;
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.brandGradient),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.surfaceHigh,
        foregroundImage: photoUrl == null ? null : NetworkImage(photoUrl!),
        child: Text(initial,
            style: TextStyle(fontSize: radius * 0.8, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
    );
  }
}
