import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CustomIconButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const CustomIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  State<CustomIconButton> createState() => _CustomIconButtonState();
}

class _CustomIconButtonState extends State<CustomIconButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _isHovered
                ? AppTheme.accent.withOpacity(0.15)
                : Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: _isHovered
                    ? AppTheme.primary.withOpacity(0.25)
                    : Colors.black.withOpacity(0.05),
                blurRadius: _isHovered ? 10 : 5,
                offset: const Offset(0, 3),
              ),
            ],
            border: Border.all(
              color: _isHovered
                  ? AppTheme.primary.withOpacity(0.6)
                  : Colors.transparent,
              width: 1.3,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                size: 30,
                color: _isHovered ? AppTheme.primary : Colors.black87,
              ),
              const SizedBox(height: 8),
              Text(
                widget.label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: _isHovered ? AppTheme.primary : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
