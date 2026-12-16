# PlayMus - MVP Flutter + Firebase

PlayMus es un MVP para organizar partidas de mus en el que los jugadores pueden crear y apuntarse a partidas, gestionar su comunidad y chatear con otros usuarios. El frontend esta construido en Flutter y persiste los datos en Firebase (Auth, Firestore y Storage).

## Estructura del repositorio

- `my_segunda_app/`: aplicacion Flutter principal.
- `backend/`: prototipo de API en Dart que se mantiene como referencia. El cliente actual utiliza Firebase directamente, por lo que no es necesario levantar este servicio para ejecutar la app.
- `tools/`: scripts auxiliares (por ejemplo, para importar codigos postales).

## Funcionalidades clave

- Registro e inicio de sesion con email/contrasena y Google Sign-In.
- Perfil de jugador con foto, datos de contacto y localizacion.
- Comunidad en tiempo real: amigos, solicitudes, bloqueos y ranking se sincronizan automaticamente gracias a `watchCommunity()`.
- Gestion de partidas con refresco automatico, filtrado de partidas caducadas (>1h sin completar) y confirmacion de resultados.
- Chat: mensajes directos entre jugadores y chat dentro de cada partida con nombres y avatares visibles.
- Subida de imagenes a Firebase Storage con degradado cuando la red devuelve errores (por ejemplo, 429).

## Requisitos previos

- Flutter 3.19 o superior.
- Dart SDK 3.x (incluido en Flutter).
- Firebase CLI (opcional, para desplegar reglas o utilizar emuladores).
- Cuenta de Firebase con proyecto configurado para iOS/Android/Web.

## Configuracion inicial

1. **Dependencias Flutter**
   ```bash
   cd my_segunda_app
   flutter pub get
   ```

2. **Firebase**
   - Ejecuta `flutterfire configure` o anade manualmente los archivos `google-services.json`, `GoogleService-Info.plist` y `firebase_options.dart` (este ultimo ya esta versionado con valores de ejemplo, actualizalo si tu proyecto cambia de id).
   - Revisa las reglas en `firestore.rules` y `storage.rules`. Puedes desplegarlas con:
     ```bash
     firebase deploy --only firestore:rules,storage:rules
     ```
   - Si prefieres usar emuladores, habilitalos con `firebase emulators:start` y actualiza `ApiClient.baseUrl` en caso de que cambies los endpoints.

3. **Configurar endpoints del cliente**
   - `my_segunda_app/lib/services/api_client.dart` contiene la logica principal contra Firestore y Firebase Auth.
   - Para peticiones HTTP directas (`get`, `post`, etc.) no es necesario levantar ningun backend.

## Ejecutar la app

```bash
cd my_segunda_app
flutter run
```

- En emuladores o dispositivos fisicos puede ser necesario configurar reglas de red (por ejemplo, usar `10.0.2.2` para acceder a servicios locales).
- Utiliza `flutter analyze` y `flutter test` para validar cambios antes de subirlos.

## Scripts utiles

### Carga de codigos postales (Firestore)

La aplicacion utiliza la coleccion `locations` de Firestore para sugerir zonas de juego.

1. Descarga un CSV con las columnas `codigo_postal`, `localidad` y `provincia` y guardalo como `my_segunda_app/tools/data/spain_postal_codes.csv`.
2. Instala dependencias del script:
   ```bash
   cd my_segunda_app
   npm install firebase-admin csv-parser
   ```
3. Exporta la credencial de Firebase (cuenta de servicio):
   ```powershell
   $env:GOOGLE_APPLICATION_CREDENTIALS="C:\ruta\a\serviceAccount.json"
   ```
   o en bash:
   ```bash
   export GOOGLE_APPLICATION_CREDENTIALS="/ruta/a/serviceAccount.json"
   ```
4. Ejecuta el seeder:
   ```bash
   node tools/seed_postal_codes.js
   ```

Los documentos generados siguen la forma `{code, name, names[], province, keywords[]}` y permiten buscar por codigo o por nombre desde la app.

## Notas y buenas practicas

- Las partidas se refrescan automaticamente mediante streams (`watchMatches`) y se ocultan si llevan mas de una hora sin confirmacion completa.
- La comunidad se sincroniza en tiempo real; no es necesario forzar recargas tras aceptar/denegar solicitudes.
- Las imagenes usan `errorBuilder` para mostrar iconos o iniciales cuando el proveedor devuelve un error HTTP (p. ej. 429 de Google Photos).
- Antes de desplegar a produccion, revisa limites de seguridad (rate limit, tamanos de ficheros, limpieza de chats) y considera mover la logica a Cloud Functions o un backend dedicado si necesitas reglas complejas.

## Firebase configuration

`firebase_options.dart`, `google-services.json` and the local database are not included. Run `flutterfire configure` with your own Firebase project before building the app.
