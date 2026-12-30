import 'package:dongtam/data/controller/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

class AnimatedButton extends StatefulWidget {
  final Function()? onPressed;
  final IconData? icon;
  final String label;
  final double? fontSize;
  final dynamic backgroundColor;
  final Color? foregroundColor;

  const AnimatedButton({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
    this.fontSize = 15,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  State<AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<AnimatedButton> {
  bool _isPressed = false;

  Color _resolveColor(dynamic color, Color defaultColor) {
    if (color == null) return defaultColor;
    if (color is Rx<Color>) return color.value;
    if (color is Color) return color;
    return defaultColor;
  }

  Widget _buildButton(Color bgColor) {
    final fgColor = widget.foregroundColor ?? ThemeController.contrastForeground(bgColor);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: _isPressed ? 0.9 : 1), // Khi nhấn, scale giảm xuống 0.9
      duration: const Duration(milliseconds: 200), // Thời gian hiệu ứng
      builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
      child: Listener(
        onPointerDown: (_) => setState(() => _isPressed = true),
        onPointerUp: (_) => setState(() => _isPressed = false),
        onPointerCancel: (_) => setState(() => _isPressed = false),
        child: ElevatedButton.icon(
          onPressed: widget.onPressed,
          icon:
              widget.icon != null
                  ? Icon(widget.icon, color: fgColor)
                  : const SizedBox.shrink(),
          label: Text(
            widget.label,
            style: GoogleFonts.inter(fontSize: widget.fontSize, fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: bgColor,
            foregroundColor: fgColor,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.backgroundColor is Rx<Color>) {
      return Obx(
        () => _buildButton(_resolveColor(widget.backgroundColor, const Color(0xff78D761))),
      );
    }

    // Nếu là Color thường thì build 1 lần thôi
    return _buildButton(_resolveColor(widget.backgroundColor, const Color(0xff78D761)));
  }
}
