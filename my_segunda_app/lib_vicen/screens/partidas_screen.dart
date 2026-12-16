import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/header.dart';

class PartidasScreen extends StatefulWidget {
  const PartidasScreen({super.key});



  @override
  State<PartidasScreen> createState() => _PartidasScreenState();
}

class _PartidasScreenState extends State<PartidasScreen> {
  final TextEditingController _nombreController = TextEditingController();
  int _jugadores = 4;

  // Lista inicial de partidas creadas
  List<Map<String, dynamic>> _partidas = [
    {
      "nombre": "Partida amistosa en el bar Txoko",
      "jugadores": 2,
      "maxJugadores": 4,
    },
    {
      "nombre": "Mus del jueves por la tarde",
      "jugadores": 3,
      "maxJugadores": 4,
    },
  ];

  // Método para crear una nueva partida
  void _crearPartida() {
    final nombre = _nombreController.text.trim();
    if (nombre.isEmpty) return;

    setState(() {
      _partidas.insert(0, {
        "nombre": nombre,
        "jugadores": 1,
        "maxJugadores": _jugadores,
      });
      _nombreController.clear();
      _jugadores = 4;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ Partida "$nombre" creada correctamente'),
        backgroundColor: AppTheme.primary,
      ),
    );
  }

  // Método para unirse a una partida
  void _unirsePartida(int index) {
    setState(() {
      if (_partidas[index]["jugadores"] < _partidas[index]["maxJugadores"]) {
        _partidas[index]["jugadores"]++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Header(title: "Partidas", showBackButton: true),


              // 🟢 Formulario para crear partida
              Padding(
                padding: const EdgeInsets.all(18.0),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Crear nueva partida",
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _nombreController,
                        decoration: InputDecoration(
                          hintText: "Nombre de la partida",
                          prefixIcon: const Icon(Icons.videogame_asset),
                          filled: true,
                          fillColor: AppTheme.grayLight,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 16,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Text(
                            "Jugadores:",
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 10),
                          DropdownButton<int>(
                            value: _jugadores,
                            onChanged: (val) {
                              setState(() => _jugadores = val ?? 4);
                            },
                            items: [1, 2, 3, 4].map((num) {
                              return DropdownMenuItem<int>(
                                value: num,
                                child: Text("$num"),
                              );
                            }).toList(),
                          ),
                          const Spacer(),
                          ElevatedButton.icon(
                            onPressed: _crearPartida,
                            icon: const Icon(Icons.add),
                            label: const Text("Crear"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accent,
                              foregroundColor: AppTheme.primary,
                              textStyle: const TextStyle(
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w600,
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // 🎮 Lista de partidas creadas
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Text(
                  "Partidas creadas",
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  children: _partidas.map((partida) {
                    final index = _partidas.indexOf(partida);
                    final jugadores = partida["jugadores"];
                    final maxJugadores = partida["maxJugadores"];
                    final completada = jugadores >= maxJugadores;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.groups, color: AppTheme.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  partida["nombre"],
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "$jugadores / $maxJugadores jugadores",
                                  style: const TextStyle(
                                    color: Colors.black54,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed:
                                completada ? null : () => _unirsePartida(index),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: completada
                                  ? Colors.grey.shade300
                                  : AppTheme.accent,
                              foregroundColor: AppTheme.primary,
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 14,
                              ),
                              textStyle: const TextStyle(
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w600,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(completada ? "Completa" : "Unirme"),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }
}
