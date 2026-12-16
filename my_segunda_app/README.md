# PlayMus

Aplicación Flutter para la gestión social de partidas de mus.

## Requisitos previos

- Flutter 3.19+
- Dart 3.0+
- Firebase CLI configurado para el proyecto
- Node.js (para scripts de utilidades en `tools/`)

## Configuración del proyecto

1. Instala dependencias de Flutter:
   ```bash
   flutter pub get
   ```
2. Instala dependencias del backend:
   ```bash
   cd backend
   dart pub get
   cd ..
   ```
3. Configura Firebase según tus credenciales (Google Services, etc.).

## Sembrar códigos postales en Firestore

Para cargar todos los códigos postales posibles de España en la colección `locations` de Firestore:

1. Instala la dependencia necesaria:
   ```bash
   npm install firebase-admin
   ```
2. Exporta la variable con tu servicio de cuenta de Firebase:
   ```bash
   export GOOGLE_APPLICATION_CREDENTIALS=/ruta/a/tu/serviceAccount.json
   ```
   En Windows PowerShell:
   ```powershell
   $env:GOOGLE_APPLICATION_CREDENTIALS="C:\ruta\a\serviceAccount.json"
   ```
3. Ejecuta el script:
   ```bash
   node tools/seed_postal_codes.js
   ```
   El script creará los ~52 000 códigos y los almacenará en la colección `locations`, con el campo `code` como ID y contenido del documento.

## Ejecutar la app

```bash
flutter run
```

## Backend (opcional)

El backend en `backend/` es un servidor Shelf + SQLite. Para ejecutarlo durante el desarrollo:

```bash
dart run bin/server.dart
```

## Scripts útiles

- `tools/seed_postal_codes.js`: genera y carga los códigos postales en Firestore.

## Notas

- El repositorio de ubicaciones (`LocationRepository`) consulta Firestore. Si la colección `locations` está vacía, no habrá sugerencias de ubicación hasta que se ejecute el script de siembra.
- Ajusta los permisos de Firestore según tus reglas de seguridad antes de ejecutar el script en producción.
