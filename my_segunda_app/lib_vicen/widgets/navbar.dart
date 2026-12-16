import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class Navbar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;

  const Navbar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  State<Navbar> createState() => _NavbarState();
}

class _NavbarState extends State<Navbar> {
  int? _hoveredIndex;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 6,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 65,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(3, (index) {
              IconData icon;
              String label;

              switch (index) {
                case 0:
                  icon = Icons.home_rounded;
                  label = 'Inicio';
                  break;
                case 1:
                  icon = Icons.groups_rounded;
                  label = 'Comunidad';
                  break;
                case 2:
                  icon = Icons.person_rounded;
                  label = 'Perfil';
                  break;
                default:
                  icon = Icons.help;
                  label = 'Otro';
              }

              final bool isSelected = widget.currentIndex == index;
              final bool isHovered = _hoveredIndex == index;

              return MouseRegion(
                cursor: SystemMouseCursors.click,
                onEnter: (_) => setState(() => _hoveredIndex = index),
                onExit: (_) => setState(() => _hoveredIndex = null),
                child: GestureDetector(
                  onTap: () => widget.onTap(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primary.withOpacity(0.08)
                          : (isHovered
                              ? AppTheme.accent.withOpacity(0.05)
                              : Colors.transparent),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icon,
                          size: isSelected ? 28 : 25,
                          color: isSelected
                              ? AppTheme.primary
                              : (isHovered
                                  ? AppTheme.accent
                                  : Colors.black54),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          label,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? AppTheme.primary
                                : (isHovered
                                    ? AppTheme.accent
                                    : Colors.black54),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
