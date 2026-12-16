import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/header.dart';
import '../widgets/icon_button.dart';
import 'partidas_screen.dart';
import 'torneos_screen.dart';
import 'pantalla_mapa_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // 🌈 Header superior con menú ☰
            const Header(title: "PlayMus"),

            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 🧩 Texto superior
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 22),
                        child: Text(
                          "¿Qué te apetece jugar hoy, Vicente?",
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            color: AppTheme.textDark,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 🕹️ Iconos principales
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: CustomIconButton(
                                icon: Icons.emoji_events,
                                label: "Torneos",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const TorneosScreen()),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: CustomIconButton(
                                icon: Icons.sports_esports,
                                label: "Partidas",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const PartidasScreen()),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: CustomIconButton(
                                icon: Icons.map,
                                label: "Mapa",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const PantallaMapaScreen()),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 28),

                      // 🧩 Secciones scroll
                      _buildSection(
                        "Tus partidas",
                        [
                          _PartidaCard(
                            titulo: "PlayMus League – Ronda 3",
                            descripcion: "Ganaste contra @Carlos (3-1)",
                          ),
                          _PartidaCard(
                            titulo: "Mus nocturno",
                            descripcion: "Pendiente con @Marta",
                          ),
                        ],
                      ),
                      _buildSection(
                        "Sugeridos para ti",
                        [
                          _SugeridoCard(
                            nombre: "Laura",
                            img:
                                "https://randomuser.me/api/portraits/women/44.jpg",
                          ),
                          _SugeridoCard(
                            nombre: "Sergio",
                            img:
                                "https://randomuser.me/api/portraits/men/32.jpg",
                          ),
                        ],
                      ),
                      _buildSection(
                        "Partidas cerca de ti",
                        [
                          _PartidaCercanaCard(
                            titulo: "Mus en Madrid Centro",
                            lugar: "Bar Mus Retiro",
                            jugadores: 2,
                            maxJugadores: 4,
                          ),
                          _PartidaCercanaCard(
                            titulo: "Desafío Chamberí",
                            lugar: "Taberna Mus Club",
                            jugadores: 3,
                            maxJugadores: 4,
                          ),
                        ],
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🔹 Método auxiliar para crear secciones con scroll horizontal
  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: AppTheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 130,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            children: children
                .map(
                  (w) => Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: w,
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 22),
      ],
    );
  }
}

// 🃏 Card de partida
class _PartidaCard extends StatelessWidget {
  final String titulo;
  final String descripcion;

  const _PartidaCard({
    required this.titulo,
    required this.descripcion,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            descripcion,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }
}

// 👥 Card de sugerido
class _SugeridoCard extends StatelessWidget {
  final String nombre;
  final String img;

  const _SugeridoCard({
    required this.nombre,
    required this.img,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(16)),
            child: Image.network(
              img,
              height: 80,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            nombre,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

// 📍 Card de partida cercana
class _PartidaCercanaCard extends StatelessWidget {
  final String titulo;
  final String lugar;
  final int jugadores;
  final int maxJugadores;

  const _PartidaCercanaCard({
    required this.titulo,
    required this.lugar,
    required this.jugadores,
    required this.maxJugadores,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            lugar,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.people, size: 16, color: AppTheme.primary),
              const SizedBox(width: 4),
              Text(
                "$jugadores/$maxJugadores jugadores",
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
