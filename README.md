<h1 align="center">CuvoTimer</h1>

<p align="center"><strong>Cronómetro de speedcubing para iPhone</strong></p>

<p align="center">
  Entrena por sesión, consulta tus estadísticas y practica con amigos en salas privadas.
  Elige entre los diseños Clásico y Retro en Ajustes.
</p>

<p align="center">
  <a href="#galería">Galería</a> · <a href="#funciones">Funciones</a> · <a href="#primeros-pasos">Primeros pasos</a> · <a href="#compilar-en-xcode">Xcode</a> · <a href="informe.md">Informe técnico</a>
</p>

<p align="center">
  <img src="Capturas/Documentacion/cronometro.png" width="210" alt="Cronómetro Clásico claro con cinco tiempos recientes">
  <img src="Capturas/Documentacion/retro-cronometro.png" width="210" alt="Cronómetro Retro claro con tarjetas redondeadas, scramble y resumen de la sesión">
  <img src="Capturas/Documentacion/retro-oculto.png" width="210" alt="Cronómetro Retro oscuro con scramble y tiempos recientes">
</p>
<p align="center"><sub>Clásico · Retro claro · Retro oscuro</sub></p>

## Galería

### Salas online y cuenta

<p align="center">
  <img src="Capturas/Documentacion/sala-clasico.png" width="195" alt="Cronómetro online Clásico con clasificación, puntos y scramble">
  <img src="Capturas/Documentacion/sala-retro.png" width="195" alt="Cronómetro online en estilo Retro">
  <img src="Capturas/Documentacion/cuenta-clasico.png" width="195" alt="Pantalla de acceso a la cuenta">
</p>

### Historial, estadísticas y sesiones

<p align="center">
  <img src="Capturas/Documentacion/tiempos.png" width="192" alt="Historial Clásico con tiempos, fechas, scrambles y penalizaciones">
  <img src="Capturas/Documentacion/estadisticas.png" width="192" alt="Estadísticas Clásicas con resumen y promedios actuales">
  <img src="Capturas/Documentacion/sesiones.png" width="192" alt="Sesiones Clásicas con la práctica de 3×3 seleccionada">
</p>

<p align="center">
  <img src="Capturas/Documentacion/retro-tiempos.png" width="192" alt="Historial Retro con tiempos y una resolución DNF">
  <img src="Capturas/Documentacion/retro-estadisticas.png" width="192" alt="Estadísticas Retro con tarjetas para el resumen y los promedios">
  <img src="Capturas/Documentacion/retro-sesiones.png" width="192" alt="Sesiones Retro con iconos de puzzle y número de resoluciones">
</p>

### Competencias simuladas

<p align="center">
  <img src="Capturas/Documentacion/competencia-configuracion.png" width="185" alt="Configuración de categoría y rondas de una competencia simulada">
  <img src="Capturas/Documentacion/competencia-cronometro.png" width="185" alt="Cronómetro de una final simulada con su meta">
  <img src="Capturas/Documentacion/competencia-ronda.png" width="185" alt="Resultado y penalizaciones de una ronda simulada">
  <img src="Capturas/Documentacion/competencia-resultado.png" width="185" alt="Resumen final de una competencia simulada">
  <img src="Capturas/Documentacion/competencia-historial.png" width="185" alt="Historial de competencias simuladas">
</p>

### Ajustes y diagramas

<p align="center">
  <img src="Capturas/Documentacion/tema-clasico.png" width="192" alt="Selector de temas de la app en Clásico">
  <img src="Capturas/Documentacion/ajustes.png" width="192" alt="Tarjetas ilustradas para elegir entre Clásico y Retro desde Ajustes">
  <img src="Capturas/Documentacion/retro-ajustes.png" width="192" alt="Ajustes Retro claro con el selector de diseño y la configuración del scramble">
</p>

<details>
<summary>Ver diagramas y detalles de tiempos</summary>

<p align="center">
  <img src="Capturas/Documentacion/retro-detalle.png" width="188" alt="Detalle Retro de un tiempo con diagrama y selector de penalización">
</p>

</details>

<details>
<summary>Ver desglose de Mo3 y creación de sesiones</summary>

<p align="center">
  <img src="Capturas/Documentacion/retro-promedio.png" width="185" alt="Desglose en Retro de las tres resoluciones que componen Mo3">
</p>

<p align="center">
  <img src="Capturas/Documentacion/retro-nueva-sesion.png" width="185" alt="Formulario Retro de creación de sesiones con el selector de eventos">
</p>

</details>

<sub>Capturas de simuladores iPhone con datos de demostración.</sub>

## Funciones

| Función | Qué puedes hacer |
| --- | --- |
| **Cronómetro** | Inicia por toque o con una pulsación configurable de 0.3 a 1.5 s. Los dígitos cambian de color cuando puedes soltar para empezar. |
| **Inspección** | Inicia una cuenta ascendente con un toque y mantén pulsado para empezar la resolución. La app aplica **+2** a partir de 15 s y registra **DNF** al llegar a 17 s. Puedes activar avisos visuales a los 8 y 12 s. |
| **Tiempo oculto** | Muestra `...` durante la resolución. La cuenta de inspección y el resultado final siguen visibles. |
| **Scrambles y diagramas** | Genera scrambles y diagramas 2D nativos en el dispositivo para 15 categorías. Consulta el diagrama desde el cronómetro o el detalle de una resolución. |
| **Scramble oculto** | Lleva los cinco tiempos recientes arriba y abre el texto del scramble junto al diagrama desde el botón del cubo. |
| **Historial y penalizaciones** | Ordena por fecha o duración y aplica **+2** o **DNF**. Cada resolución conserva el valor original, la fecha y el scramble. |
| **Estadísticas** | Consulta Mo3, Ao5 a Ao1000, récords, desviación y progreso. Abre un promedio para ver sus resoluciones. |
| **Sesiones** | Separa tus prácticas e historiales por sesión. Puedes crear sesiones con el mismo nombre y puzzle y ordenarlas por fecha, categoría o cantidad. |
| **Competencias** | Simula de una a cuatro rondas con una meta por ronda, inspección, penalizaciones y un historial separado de las sesiones. |
| **Salas privadas** | Comparte un código, resuelve el mismo scramble y sigue puntos, medias y estadísticas de los participantes. Las rondas de práctica no tienen límite. |
| **Cuenta** | Inicia sesión con Google, elige un nombre público y edita tu perfil. La integración de Apple está pendiente de configuración y prueba real. |
| **Compartir** | Comparte imágenes de un tiempo o de un promedio desde su detalle. |
| **Importación y exportación** | Importa respaldos de csTimer, archivos CubeTime en formato JSON de csTimer y sesiones de Twisty Timer. Exporta el historial como csTimer, CSV o respaldo de Twisty Timer. |
| **Diseños y tipografías** | Elige entre 27 temas en Clásico o las variantes clara y oscura de Retro. Ambos diseños permiten seguir la apariencia del sistema. Ajusta el tamaño por separado y elige entre 15 fuentes para cada uno. |

## Primeros pasos

1. Abre **Sesiones** y elige una existente o crea una con **+**.
2. Lee el scramble en **Cronómetro**. El botón del cubo abre el diagrama.
3. Mantén pulsado hasta que cambie el color, suelta para empezar y toca para detener. También puedes configurar el inicio por toque. Si activas la inspección, el primer toque inicia la cuenta y el siguiente toque o pulsación inicia la resolución, según el ajuste elegido.
4. En **Tiempos**, toca una fila para abrir sus detalles y cambiar la penalización.
5. Toca el trofeo del cronómetro para abrir **Competir** y elegir una sala privada o una competencia simulada.
6. En **Ajustes → Apariencia → Diseño de la app**, toca la tarjeta **Clásico** o **Retro**. Ambos diseños usan tus mismas sesiones y tiempos.

## Compilar en Xcode

Usa Xcode con Swift 6 y el SDK de iOS 26 o posterior. El destino mínimo del proyecto es **iOS 17.4**. El framework incluido requiere un simulador ARM64 en Mac con Apple Silicon o un iPhone físico.

```bash
git clone https://github.com/rlaur205/CuvoTimer-swift.git
cd CuvoTimer-swift
open CuvoTimer.xcodeproj
```

Selecciona **CuvoTimer**, elige un iPhone y ejecuta con **⌘R**. Xcode resuelve la dependencia de Google Sign-In con Swift Package Manager. Para un dispositivo físico, configura la firma del target en Xcode.

Las salas y las cuentas usan servicios separados de Cloudflare. La configuración Debug para iPhone físico apunta a entornos de prueba. Google se ha probado en un iPhone físico y las salas entre dos iPhone. El bloqueo de categoría al crear la sala está implementado y probado localmente, pendiente de publicar en el servicio de salas. La cuenta todavía no controla el acceso a salas y las suscripciones no están implementadas. El inicio con Apple necesita configuración y verificación antes de estar disponible. Consulta [Backend/README.md](Backend/README.md) para preparar los servicios y ejecutar sus pruebas.

El [informe de CuvoTimer](informe.md) documenta el uso, los cálculos, la persistencia y el mantenimiento. Las dependencias del motor y del visor figuran en los [avisos de terceros](THIRD-PARTY-NOTICES.md).
