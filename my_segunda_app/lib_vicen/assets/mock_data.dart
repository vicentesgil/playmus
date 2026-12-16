// Datos de ejemplo (equivalentes a los useState de Home.jsx)
final List<Map<String, dynamic>> jugadores = [
  {
    "nombre": "Laura Gómez",
    "img": "https://randomuser.me/api/portraits/women/44.jpg",
    "nivel": "3.1",
    "fiabilidad": "95%",
    "partidos": 21,
  },
  {
    "nombre": "Sergio Ruiz",
    "img": "https://randomuser.me/api/portraits/men/32.jpg",
    "nivel": "2.9",
    "fiabilidad": "90%",
    "partidos": 17,
  },
  {
    "nombre": "Marta Alonso",
    "img": "https://randomuser.me/api/portraits/women/18.jpg",
    "nivel": "3.5",
    "fiabilidad": "97%",
    "partidos": 28,
  },
];

final List<Map<String, dynamic>> partidasCercanas = [
  {
    "nombre": "Mus en Madrid Centro",
    "ubicacion": "Bar Mus Retiro",
    "hora": "18:30h",
    "nivel": "Intermedio",
    "creador": jugadores[0],
    "jugadores": 2,
    "maxJugadores": 4,
  },
  {
    "nombre": "Desafío en Getafe",
    "ubicacion": "Taberna El Triunfo",
    "hora": "20:00h",
    "nivel": "Avanzado",
    "creador": jugadores[1],
    "jugadores": 3,
    "maxJugadores": 4,
  },
  {
    "nombre": "Partida rápida en Usera",
    "ubicacion": "Café El As",
    "hora": "19:00h",
    "nivel": "Principiante",
    "creador": jugadores[2],
    "jugadores": 1,
    "maxJugadores": 4,
  },
  {
    "nombre": "Mus Nocturno",
    "ubicacion": "Pub Los Amigos",
    "hora": "22:00h",
    "nivel": "Libre",
    "creador": jugadores[0],
    "jugadores": 4,
    "maxJugadores": 4,
  },
];
