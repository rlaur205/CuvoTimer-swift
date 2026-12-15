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
Web Worker para generar mezclas sin conexión. Los generadores de 2×2 y Skewb
están en Swift, en `Funciones/Scramble/GeneradoresNativos.swift`.

[cubing.js v0.66.1](https://github.com/cubing/cubing.js/tree/v0.66.1) se distribuye
bajo MPL 2.0. Los [avisos de terceros](../THIRD-PARTY-NOTICES.md) indican dónde
consultar su código fuente y las licencias incluidas en CuvoTimer.
