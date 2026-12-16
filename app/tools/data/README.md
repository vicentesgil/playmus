## Datos de códigos postales

Este directorio debe contener un archivo `spain_postal_codes.csv` con la
información de códigos postales españoles. El script
`tools/seed_postal_codes.js` lo usa para cargar los datos en Firestore.

### Formato esperado

- Delimitado por `;` o `,`.
- Cabeceras recomendadas:
  - `codigo_postal`
  - `localidad`
  - `provincia`

Ejemplo:

```
codigo_postal;localidad;provincia
28001;Madrid;Madrid
08001;Barcelona;Barcelona
```

Puedes obtener un CSV público desde el [Instituto Geográfico Nacional](https://centrodedescargas.cnig.es/CentroDescargas/catalogo.do?Serie=CAANE) u otras fuentes abiertas.

Una vez descargado, guarda el archivo como:

```
my_segunda_app/tools/data/spain_postal_codes.csv
```

y ejecuta:

```bash
npm install firebase-admin csv-parser
export GOOGLE_APPLICATION_CREDENTIALS=/ruta/a/serviceAccount.json
node tools/seed_postal_codes.js
```
