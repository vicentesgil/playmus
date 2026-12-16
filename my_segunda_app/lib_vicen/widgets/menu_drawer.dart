import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class MenuDrawerOverlay extends StatelessWidget {
  final Offset position;
  final VoidCallback onClose;

  const MenuDrawerOverlay({
    super.key,
    required this.position,
    required this.onClose,
  });

  void _navigate(BuildContext context, String route) {
    Navigator.pushNamedAndRemoveUntil(context, route, (r) => false);
    onClose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onClose,
      behavior: HitTestBehavior.translucent,
      child: Stack(
        children: [
          Positioned(
            top: position.dy + 70,
            right: 20,
            child: Material(
              color: Colors.transparent,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 200),
                offset: const Offset(0, 0),
                child: AnimatedOpacity(
                  opacity: 1,
                  duration: const Duration(milliseconds: 250),
                  child: Container(
                    width: 210,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _menuItem(context, "Inicio", route: '/'),
                        _menuItem(context, "Comunidad", route: '/comunidad'),
                        _menuItem(context, "Perfil", route: '/perfil'),
                        _menuItem(context, "Partidas", route: '/partidas'),
                        _menuItem(context, "Torneos", route: '/torneos'),
                        _menuItem(context, "Mapa", route: '/mapa'),
                        const Divider(),
                        _menuItem(context, "Configuración"),
                        _menuItem(context, "Cerrar sesión", isRed: true),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuItem(BuildContext context, String text,
      {String? route, bool isRed = false}) {
    return InkWell(
      onTap: () {
        if (route != null) {
          _navigate(context, route);
        } else if (text == "Cerrar sesión") {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Sesión cerrada")),
          );
          onClose();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Opción '$text' próximamente")),
          );
          onClose();
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            color: isRed ? Colors.redAccent : Colors.black87,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
