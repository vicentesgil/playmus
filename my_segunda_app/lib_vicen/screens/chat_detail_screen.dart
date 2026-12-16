import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/header.dart';

class ChatDetailScreen extends StatelessWidget {
  final String nombre;

  const ChatDetailScreen({super.key, required this.nombre});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Column(
        children: [
          Header(title: nombre, showBackButton: true),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                Align(
                  alignment: Alignment.centerLeft,
                  child: _ChatBubble(
                    text: "¡Hola! ¿Jugamos hoy?",
                    isMine: false,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: _ChatBubble(
                    text: "Claro, a las 20:00?",
                    isMine: true,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            color: Colors.white,
            child: Row(
              children: [
                const Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: "Escribe un mensaje...",
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: AppTheme.primary),
                  onPressed: () {
                    // TODO: enviar mensaje real
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final String text;
  final bool isMine;

  const _ChatBubble({required this.text, required this.isMine});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isMine ? AppTheme.primary.withOpacity(0.9) : Colors.grey[300],
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(14),
          topRight: const Radius.circular(14),
          bottomLeft: Radius.circular(isMine ? 14 : 0),
          bottomRight: Radius.circular(isMine ? 0 : 14),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isMine ? Colors.white : Colors.black87,
          fontFamily: 'Poppins',
        ),
      ),
    );
  }
}
