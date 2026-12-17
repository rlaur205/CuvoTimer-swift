# Empaquetar el motor y el visor

Desde este directorio, con Node.js 22.3 o posterior:

```bash
npm ci
npm run build
```

El script guarda los módulos de generación en `CuvoTimer/ScrambleEngine/motor/`
y el visor 2D en `CuvoTimer/ScrambleEngine/viewer.js`. Xcode incluye esos archivos
en la app, junto con las páginas HTML y las licencias.

Swift sirve estos recursos en la dirección local `127.0.0.1`. El motor usa un
Web Worker para generar mezclas sin conexión. Los generadores de 2×2, 3×3,
3×3 OH, 3×3 BLD, 4×4, 4×4 BLD, 5×5, 5×5 BLD, 6×6, 7×7, Megaminx, Pyraminx,
Skewb y Square-1
usan código nativo.

El generador nativo de 3×3 lee `CuvoTimer/ScrambleEngine/tablas-3x3.bin`.
Para regenerar ese recurso a partir del prototipo Python original de CuvoTimer:

```bash
python3 -B build-3x3-tables.py /ruta/a/scramble_3x3v2.py
```

Las tablas de pegatinas de 5×5 y Megaminx son compartidas con Android.
Para regenerarlas desde los prototipos Python originales:

```bash
python3 -B build-5x5-megaminx-tables.py /ruta/al/directorio/generador
```

Los prototipos originales de 6×6 y 7×7 se empaquetan en `tablas-6x6-7x7.bin`,
el mismo recurso que usa Android:

```bash
python3 -B build-6x6-7x7-tables.py /ruta/al/directorio/generador
```

Las tablas de distancias exactas de Pyraminx también se comparten con Android:

```bash
python3 -B build-pyraminx-tables.py /ruta/a/scramble_pyra.py
```

Square-1 v3 usa el mismo núcleo C++ en iOS y Android. Para regenerar las tablas
a partir de los prototipos de CuvoTimer:

```bash
python3 -B build-square1-tables.py /ruta/al/directorio/generador
```

Al actualizar Square-1, copia `Funciones/Scramble/SquareOneCore.{cpp,h}` a
`androidApp/src/main/cpp/` y `tablas-square1.bin` a
`androidApp/src/main/assets/native-scrambles/` del proyecto Android.

3×3 BLD y 5×5 BLD reutilizan las tablas de los eventos base. El núcleo compartido
`Funciones/Scramble/MezclasCiegasCore.{cpp,h}` orienta el cubo entre 24 posiciones
y reduce tramos de hasta seis giros. Copia esos dos archivos a
`androidApp/src/main/cpp/` al actualizar el núcleo.

4×4 v3 y 4×4 BLD v2 también comparten ese núcleo. Los prototipos Python
`scramble_4x4v3.py` y `scramble_4x4bldv2.py` describen el perfil de giros de
práctica. El núcleo aplica la orientación final en BLD y calcula sus tablas de
movimientos al cargar el modelo.

[cubing.js v0.66.1](https://github.com/cubing/cubing.js/tree/v0.66.1) se distribuye
bajo MPL 2.0. Los [avisos de terceros](../THIRD-PARTY-NOTICES.md) indican dónde
consultar su código fuente y las licencias incluidas en CuvoTimer.
