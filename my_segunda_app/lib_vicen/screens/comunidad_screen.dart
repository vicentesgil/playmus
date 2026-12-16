import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/header.dart';
import 'chat_detail_screen.dart';

class ComunidadScreen extends StatefulWidget {
  const ComunidadScreen({super.key});

  @override
  State<ComunidadScreen> createState() => _ComunidadScreenState();
}

class _ComunidadScreenState extends State<ComunidadScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
           
            const Header(title: "Comunidad", showBackButton:true),

           
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _tabController,
                indicatorColor: AppTheme.primary,
                labelColor: AppTheme.primary,
                unselectedLabelColor: Colors.grey,
                labelStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                tabs: const [
                  Tab(text: "Amigos"),
                  Tab(text: "Solicitudes"),
                  Tab(text: "Chats"),
                ],
              ),
            ),

           
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildAmigosTab(),
                  _buildSolicitudesTab(),
                  _buildChatsTab(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

 
  Widget _buildAmigosTab() {
    final amigos = [
      {
        "nombre": "Laura Gómez",
        "nivel": "3.2",
        "fiabilidad": "95%",
        "img": "https://randomuser.me/api/portraits/women/55.jpg"
      },
      {
        "nombre": "Carlos Pérez",
        "nivel": "2.9",
        "fiabilidad": "89%",
        "img": "https://randomuser.me/api/portraits/men/60.jpg"
      },
      {
        "nombre": "Marta Ruiz",
        "nivel": "3.5",
        "fiabilidad": "92%",
        "img": "https://randomuser.me/api/portraits/women/52.jpg"
      },
    ];

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: amigos.length,
      itemBuilder: (context, index) {
        final amigo = amigos[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundImage: NetworkImage(amigo["img"]!),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      amigo["nombre"]!,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Nivel ${amigo["nivel"]} • Fiabilidad ${amigo["fiabilidad"]}",
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.star, color: AppTheme.accent, size: 22),
            ],
          ),
        );
      },
    );
  }

 
  Widget _buildSolicitudesTab() {
    final solicitudesRecibidas = [
      {"nombre": "Andrés Molina", "img": "https://randomuser.me/api/portraits/men/70.jpg"},
      {"nombre": "Lucía Campos", "img": "https://randomuser.me/api/portraits/women/64.jpg"},
    ];

    final solicitudesEnviadas = [
      {"nombre": "Raúl Fernández", "img": "https://randomuser.me/api/portraits/men/45.jpg"},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Solicitudes recibidas",
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 10),
          ...solicitudesRecibidas.map((s) => _solicitudItem(s, true)),

          const SizedBox(height: 20),
          const Text(
            "Solicitudes enviadas",
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 10),
          ...solicitudesEnviadas.map((s) => _solicitudItem(s, false)),
        ],
      ),
    );
  }

  Widget _solicitudItem(Map<String, String> s, bool recibida) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(radius: 26, backgroundImage: NetworkImage(s["img"]!)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              s["nombre"]!,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: AppTheme.textDark,
              ),
            ),
          ),
          recibida
              ? Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check_circle, color: AppTheme.primary),
                      onPressed: () {},
                    ),
                    IconButton(
                      icon: const Icon(Icons.cancel, color: Colors.redAccent),
                      onPressed: () {},
                    ),
                  ],
                )
              : const Icon(Icons.hourglass_empty, color: Colors.grey),
        ],
      ),
    );
  }

 
  Widget _buildChatsTab(BuildContext context) {
    final chats = [
      {
        "nombre": "Laura Gómez",
        "ultimoMensaje": "¿Jugamos esta noche?",
        "img": "https://randomuser.me/api/portraits/women/55.jpg"
      },
      {
        "nombre": "Carlos Pérez",
        "ultimoMensaje": "Buena partida ayer 👏",
        "img": "https://randomuser.me/api/portraits/men/60.jpg"
      },
    ];

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: chats.length,
      itemBuilder: (context, index) {
        final chat = chats[index];
        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatDetailScreen(nombre: chat["nombre"]!),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(radius: 26, backgroundImage: NetworkImage(chat["img"]!)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        chat["nombre"]!,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        chat["ultimoMensaje"]!,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chat_bubble_outline, color: AppTheme.primary),
              ],
            ),
          ),
        );
      },
    );
  }
}
