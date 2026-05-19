import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';

class GlowingButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool isConnected;
  final bool isConnecting;
  final double size;

  const GlowingButton({
    super.key,
    required this.onTap,
    required this.isConnected,
    this.isConnecting = false,
    this.size = 200,
  });

  @override
  Widget build(BuildContext context) {
    final color = isConnected 
        ? AppColors.neonGreen 
        : (isConnecting ? AppColors.neonCyan : AppColors.neonRed);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        width: size.w,
        height: size.w,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Theme.of(context).scaffoldBackgroundColor,
          boxShadow: [
            BoxShadow(
              color: color.withAlpha(102), // 0.4 * 255 = 102
              blurRadius: isConnecting ? 60.r : (isConnected ? 40.r : 20.r),
              spreadRadius: isConnecting ? 10.r : 5.r,
            ),
            // Inner neu-morphic highlight
            BoxShadow(
              color: Colors.white.withAlpha(13), // 0.05 * 255 = 12.75
              offset: Offset(-5.w, -5.w),
              blurRadius: 10.r,
            ),
            BoxShadow(
              color: Colors.black.withAlpha(51), // 0.2 * 255 = 51
              offset: Offset(5.w, 5.w),
              blurRadius: 10.r,
            ),
          ],
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: isConnecting
                ? CircularProgressIndicator(color: color)
                : Icon(
                    Icons.power_settings_new_rounded,
                    key: ValueKey(isConnected),
                    size: (size * 0.4).w,
                    color: color,
                  ),
          ),
        ),
      ),
    );
  }
}
