# CuvoTimer — continuidad del movimiento en iOS

## Objetivo y referencia

- Raíz iOS: `/Volumes/Rico00/Documentos/rubik-timer-swift`. Raíz Android: `/Volumes/Rico00/Documentos/CuvoTimer-kotlin`; consultar también su `MOTION_HANDOFF.md`.
- El objetivo original fue un sistema de movimiento común para los nueve temas, con el lenguaje visual de Retro, sin alterar el diseño en reposo. El usuario aprobó `CuvoTimer-Android-Entrega.apk` y lo designó referencia de calidad. La fase SwiftUI traslada las mejoras que superan la implementación de iOS; conserva sus transiciones nativas o temáticas equivalentes o mejores.
- Retro se implementó y se comprobó primero. No se cambió código Android en esta fase. Hay cambios locales de fases anteriores y otros cambios preexistentes: no los descartes. Empieza por el grafo según `AGENTS.md`.

## Arquitectura y puntos de entrada

Rutas relativas a la raíz de iOS:

| Ruta | Responsabilidad |
| --- | --- |
| `Funciones/Movimiento/Movimiento.swift` | `Movimiento` y `RitmoMovimiento`, habilitación y `accessibilityReduceMotion`, transacciones que respetan `disablesAnimations`, cambios de contenido, respuesta de pulsación y desactivación del input/accesibilidad de la vista saliente. |
| `Funciones/Movimiento/MovimientoSuperficies.swift` | `MovimientoDisposicion`, `geometriaMovimiento`, entrada de panel e indicador de sesión activo con geometría compartida. |
| `Funciones/Movimiento/MovimientoPestanas.swift` | Dirección según pestaña y lectura, salida y entrada de contenedores temáticos; animación ligera de entrada en los `TabView` nativos. |
| `Funciones/Movimiento/MovimientoHistorial.swift` | `MovimientoHistorial`, `MarcosHistorial`, `ArcoHistorial`, entrada de ventana y `BorradoMovimientoHistorial`. Mide marcos de las vistas lazy, calcula desplazamientos por ID y espera al cierre real de la hoja para borrar. |
| `Retro/RetroTiempos.swift`, `Horizonte/HorizonteTiempos.swift`, `Plumon/PlumonTiempos.swift` | Historiales propios y sus detalles. `ListaTiempos/ListaTiemposView.swift` integra Clásico, Terminal, Diario, Arcade, Ticket y Plano. `ListaTiempos/CuadriculaTiempos.swift`, `ListaTiempos/TiempoRowView.swift` y `Categorias/PanelOrden.swift` son compartidos. |
| `Terminal/EstiloTerminal.swift` | Presentador UIKit de la hoja Terminal. El callback se ejecuta al finalizar el cierre de SwiftUI/UIKit. No sustituirlo por un temporizador; otras hojas siguen usando presentación nativa. |
| `CuvoTimer/RubikAppViewModel.swift`, `CuvoTimer/ModeloTiempos.swift`, `Funciones/funciones.swift` | Orden y datos autorizados, caché ascendente/descendente por el criterio vigente, `revisionTiempos` para cambios de identidad, reloj monotónico y persistencia. Las pestañas no vuelven a ordenar por aparecer; las mutaciones de datos siguen invalidando el orden. |
| `CuvoTimer/ContentView.swift`, contenedores de cada tema, `Cronometro/TimerAreaView.swift .swift` | Navegación, ámbito de la visita del cronómetro y cancelación de contactos obsoletos. `SuperficieCronometro` dibuja por `TimelineView`; mientras el intento está activo, sus cifras quedan fuera de las transacciones de animación. El nombre del archivo del cronómetro contiene un espacio antes de `.swift`. |
| `Categorias/CategoriasView.swift`, `Categorias/SesionTimeView.swift`, `Ticket/TicketListas.swift`, `Plano/PlanoListas.swift`, `Retro/RetroSesiones.swift`, `Horizonte/HorizonteSesiones.swift`, `Plumon/PlumonSesiones.swift` | Selección de sesión y geometría del indicador existente. Conservar el dibujo, el gesto largo y las etiquetas de cada tema. |
| `Competencias/ConfiguracionCompetenciaView.swift`, `Competencias/SalasOnlineView.swift` | Ajuste animado de las metas y su texto, foco asociado a la finalidad de la meta, y cambio de crear/unirse con el campo de nombre estable. |

### Ritmos establecidos

- `contenido`: interpolación entrada/salida de 180 ms; `seleccion`: salida de 180 ms; `pulsacion`: salida de 110 ms y escala de contacto 0,975 en el cronómetro. Resortes iOS: `estructura` 320 ms / rebote 0,09, `liberacion` 260 ms / 0,12 y `navegacion` 360 ms / 0,03. `panel`: suave, 290 ms. Las vistas nativas conservan su presentación.
- **Ordenar:** la cuadrícula mantiene los ID. Los desplazamientos compensan la diferencia entre el marco anterior y el de destino. `KeyframeAnimator` interpola `p` en 410 ms con Bézier `(0.28, 0, 0.22, 1)`. Sobre la recta se aplica `4p(1-p)` con un desvío máximo de 56 pt y un límite hacia arriba. En una sola columna se mantiene el desplazamiento lineal. No se necesitan duplicados de cada tarjeta para dibujar el arco.
- **Ventana distinta:** si no se preserva ninguna tarjeta visible, entra la ventana en conjunto desde 32 pt con resorte suave de 360 ms, sin fundir cada tarjeta desde cero. La cuadrícula se mide desde su contenedor lazy; para la lista, se rastrea la ventana larga (más de 100 registros). No se calcula un recorrido para elementos fuera de esa ventana.
- **Lista ↔ cuadrícula:** `MovimientoDisposicion` sincroniza tarjeta y, donde ya hay un anclaje de cifra, su posición independientemente. Mantiene la presentación, filas, paddings y separadores concretos. Clásico conserva su `List` agrupado; las otras listas conservan sus pilas lazy. No copies la arquitectura de Compose.
- **Borrado:** mantiene la confirmación del tema, cierra la hoja y luego recoloca por ID con el resorte de estructura. Un cierre sin confirmación no debe registrar un borrado. La penalización no se confunde con una eliminación.
- **Estados:** se mantienen barras nativas de Clásico/Horizonte, entrada de pestañas temáticas, resúmenes, indicadores y respuestas de pulsación de iOS cuando ya funcionaban bien. En las metas, el ID lógico y el foco siguen a la finalidad aunque cambie el índice al cambiar de ronda. Los paneles de sala cambian sin sustituir el campo que conserva el nombre.

## Implementado por tema

| Tema | Conservación e integración específica |
| --- | --- |
| Retro | Historial y hoja Retro propios. Movimiento por tarjeta y cifra, selección de sesión mediante el sello existente. Probado primero contra su propio binario previo. |
| Clásico | `List` nativa agrupada y barra nativa. Forma compartida de la tarjeta al entrar/salir de la cuadrícula; check de sesión con la misma escala, glifo y posición final. |
| Horizonte | Historial y hoja propios; selección y transiciones de la barra nativa conservadas. |
| Plumón | Historial y hoja propios; divisores dibujados, indicación de sesión y confirmación conservadas. |
| Terminal | Filas con divisor y hoja UIKit propias, más cuadrícula y cambio coordinado de indicador. |
| Diario | Tarjetas de papel y confirmación propias; las transiciones no sustituyen la geometría ni la textura de reposo. |
| Arcade | Tarjetas y confirmación pixeladas; indicador que viaja sin reemplazar el glifo. |
| Ticket | Tarjetas y sesión en presentación de boleto; accesibilidad, punteado y confirmación conservados. |
| Plano | Marco y check achaflanados, decoración, sesión y confirmación propias. |

Todos los temas se conectan al orden curvo en cuadrícula, la transición de distribución, la recolocación tras borrar, las protecciones de navegación e input y la ruta optimizada de ordenación. Los valores de CPU de iOS/Android no son directamente comparables: plataformas, herramientas y duraciones del escenario son distintos. Android mantiene Compose, `animateItem` y geometría de tarjeta/cifra registrada durante el cambio de distribución en historiales largos; iOS usa las primitivas lazy y de geometría de SwiftUI.

## Problemas detectados y correcciones

- La base de iOS hacía que las tarjetas cruzaran casi en línea recta y llegaran a apilarse, aunque el orden final fuese correcto. La grabación de Retro confirmó los arcos individuales con salida y llegada coordinadas y continuó usando sus mismos marcos finales.
- El historial podía comenzar a recolocarse debajo del detalle. Se separó la solicitud confirmada del borrado aplicado y se enlazó al cierre real del presentador de cada plataforma.
- La inversión repetía el ordenamiento y varias pestañas recalculaban todo al entrar. La vista consume una revisión de identidad, no reconstruye un array de IDs en cada render, y la caché se actualiza en las rutas de mutación.
- Las metas de torneo reutilizaban la fila por índice y perdían el foco incluso si la misma meta seguía presente. Ahora existe una identidad de finalidad; solo se borra el foco si desaparece esa finalidad.
- Durante las fases previas de iOS ya se corrigieron contactos que podían sobrevivir a una visita del cronómetro y la animación de las cifras durante un intento; las guardas siguen vigentes. Para los problemas corregidos de Compose, incluidos los fotogramas en blanco en el historial largo, ver el handoff Android.
- Incidencias de instrumentación: el XCTest inicialmente intentaba medir una tarjeta aún no visible del historial largo y buscaba etiquetas sin contemplar las mayúsculas de algunos temas. Se corrigió el recorrido; un error de búsqueda nunca se contabiliza como un fallo del producto sin revisar su estado y la grabación.

## Verificación y reproducción

- Compilación iOS Debug con `xcodebuild -project CuvoTimer.xcodeproj -scheme CuvoTimer -destination 'platform=iOS Simulator,id=27A8B603-7B96-4EF2-8E88-7B917AA3585E' build`. iPhone 15 simulado con iOS 27.2. El despliegue mínimo de la app sigue en iOS 17.4.
- La primera prueba de Retro pasó antes de extender el código: vídeo, fotogramas de ambos cambios de distribución, inversión y borrado, cierre de la hoja antes de la recolocación y cinco tiempos persistidos tras eliminar uno. Las ocho capturas comparables dieron **0 píxeles distintos** fuera de la barra de estado.
- La matriz posterior pasó en los nueve temas: grabación, fotogramas de orden, cambio de distribución y borrado, navegación a la sesión vacía y cinco tiempos persistidos tras eliminar uno. Comparación de ocho estados por tema: **68 de 72** capturas idénticas fuera de la barra de estado. Las otras cuatro solo difirieron en decenas de píxeles de rasterizado en sesiones o estadísticas (Arcade: 88 y 48; Ticket: 95; Plano: 2). Se comprobó que el rasterizado de estadísticas de Arcade ya variaba al repetir el mismo binario anterior. No se detectaron cambios de distribución, color, bordes ni tipografía. En `Clasico-Entrega/06-sesion-0.png` se ve el check entre las filas, y sus ocho capturas finales son idénticas.
- El entorno de QA de esta fase, fuera del repositorio, es `/private/var/folders/n3/w27b9k1n5kd1b1py7rprjq1c0000gn/T/opencode/cuvo-ios-port/`. `baseline/CuvoTimer.app` es el binario iOS de inicio de esta fase; `entrega/CuvoTimer.app` es la última compilación. `final/CuvoTimer.app` es el binario de la matriz antes de restaurar la aparición nativa del check de sesión de Clásico; ese tema se repitió con la entrega. `run.sh` instala el binario únicamente en un simulador QA, inyecta sesiones sintéticas, guarda vídeo, imágenes y `.xcresult`; `evidencia.py` extrae fotogramas cercanos a los toques. Si no existen los temporales, reconstruye el recorrido con dos sesiones («Retro Datos» y «Vacía»), 6 tiempos únicos desordenados y una variante de 1.200.
- `Retro-1200-final/`: test de inversión en cuadrícula y lista, geometría en los dos sentidos y borrado con **1.199 tiempos persistidos**. Los fotogramas `11-invertir-cuadricula`, `13-invertir-lista`, `12-cuadricula-lista`, `14-lista-cuadricula` y `15-borrar` muestran el desplazamiento de la ventana, la transformación y el cierre del hueco. En las inversiones muestreadas la ventana no quedó en blanco.
- `Retro-Movimiento-Reducido/`: el recorrido con Reducir movimiento pasó. En `reducido-cuadricula-0.png` y `reducido-orden-0.png` se ve el salto directo de estado, sin tarjetas viajando. Se restauró el ajuste del simulador.
- `Retro-Tipo-Dinamico/`: pasó la inversión en lista y cuadrícula y el cambio en ambos sentidos con `accessibility-medium`. Se revisó la captura `23-cuadricula-despues` y se restauró el tamaño `large`. Este recorrido cubre Retro.
- `Retro-Controles-2/` y `Retro-Identidad/`: el formulario local de salas pasa de crear a unirse y vuelve al cancelar, conservando el nombre escrito en ambos cambios. En el simulador de torneo, la cuarta meta aparece y desaparece con el número de rondas. La meta de semifinal conserva su valor y el foco al pasar del índice 0 al 1: tras escribir `1`, se cambió a cuatro rondas y el siguiente `2` escrito desde el teclado llegó al mismo campo (`12`).
- `Retro-Multitactil-2/`: pasó la ráfaga de navegación y cambios de distribución, apertura del detalle, salida y regreso con un dedo sostenido sobre el cronómetro, inicio válido y doble parada. Se comprobó un solo intento nuevo en el archivo de sesión (7 registros partiendo de 6).
- `Precision-baseline/` y `Precision-entrega/`: con pulsación de inicio y doble parada sintetizadas por separado se guardó un intento en cada compilación. La referencia guardó **1.533,3 ms** y mostró `1.53`; la entrega guardó **1.516,7 ms** y mostró `1.51`. En los fotogramas de la entrega, la cifra avanzó 1,44 s en un intervalo de vídeo de 1,433 s. `lecturas-video.txt`, `precision.txt` y `intervalo/` contienen las lecturas y los tiempos. La pausa programada en XCTest fue de 1,25 s; la entrega de eventos añadió latencia. Esta prueba compara el avance visible y el registro persistido; no calibra el error absoluto del cronómetro ni la latencia táctil.
- El Android aprobado y sus perfiles están en `/private/var/folders/n3/w27b9k1n5kd1b1py7rprjq1c0000gn/T/opencode/android-retro-qa/`. En Android, tres pasadas sin grabar sobre 1.200 tiempos dieron una mediana de 15,95 % → 13,49 % de fotogramas con tirones y p95 113 → 85 ms respecto a `Retro-Android-2.apk`. Esos números no miden iOS.

### Ubicación de las grabaciones y capturas iOS

Dentro de cada carpeta de la matriz: `video.mov`, `resultados.xcresult`, `capturas/manifest.json`, `reposo.txt` y las series `01-*` a `06-*` de fotogramas intermedios. Las ocho vistas estáticas son cronómetro, lista, estadísticas, sesiones, ajustes, cuadrícula, orden invertido y cuadrícula tras el borrado.

| Tema | Verificación | Referencia de reposo |
| --- | --- | --- |
| Retro | `retro-final/` | `Retro-Antes/` |
| Clásico | `Clasico-Entrega/` | `clasico-antes/` |
| Horizonte | `horizonte-final/` | `horizonte-antes/` |
| Plumón | `plumon-final/` | `plumon-antes/` |
| Terminal | `terminal-final/` | `terminal-ref/` |
| Diario | `diario-final/` | `diario-ref3/` |
| Arcade | `arcade-final/` | `arcade-ref/` |
| Ticket | `ticket-final/` | `ticket-ref3/` |
| Plano | `Plano-Entrega/` | `plano-ref3/` |

Para repetir una muestra: `/bin/zsh "$qa/run.sh" "$simulador" "$qa/entrega/CuvoTimer.app" retro Retro-Auditoria portado`, donde `qa` es la carpeta de QA anterior y `simulador` es `27A8B603-7B96-4EF2-8E88-7B917AA3585E` o `98EDB5D5-2671-4D52-B313-EF20D2FE052D`. El script reinstala la app y carga datos sintéticos con `../cuvo-retro-qa/fixture.py`. La sesión de muestra 3×3 tiene, en orden de fecha, 18,31; 17,22; 15,01; 16,13; 19,24 y 12,74 s. En `portado-largo` y `portado-perfil` los tiempos van de 10,00 a 21,99 s en pasos de 0,01 s. `CUVO_GRABAR=0` desactiva el vídeo. `python3 "$qa/evidencia.py" Retro-Auditoria` deja hojas de contacto y marcas de tiempo junto al vídeo.

### Rendimiento iOS medido

Perfil A/B en el mismo iPhone 15 simulado, Retro, cuadrícula, 1.200 tiempos y menú de orden abierto. Ambas compilaciones son Debug. Se usó `CUVO_GRABAR=0` y el modo `portado-perfil`: cuatro toques de calentamiento, tres pasadas registradas de siete toques separados por 620 ms, con comprobación del sentido antes y después de cada pasada. Medianas de las tres pasadas:

| Métrica del proceso de la app | Inicio (`baseline`) | Entrega |
| --- | ---: | ---: |
| Tiempo de CPU | 2,094 s | 1,553 s (−25,8 %) |
| Instrucciones ejecutadas | 23.098.045 kI | 18.879.389 kI (−18,3 %) |
| Memoria física absoluta | 90.868 kB | 97.930 kB (+7,8 %) |
| Pico de memoria física | 93.801 kB | 100.387 kB (+7,0 %) |

Los datos crudos están en `Perfil-AB-baseline/metricas.json` y `Perfil-AB-entrega/metricas.json`, exportados con `xcrun xcresulttool get test-results metrics --path …/resultados.xcresult`. `XCTHitchMetric` no devolvió datos para este simulador. El perfil documenta menor trabajo de CPU y mayor memoria en este escenario; no mide p95/p99 de fotogramas ni permite afirmar una mejora de tirones en iOS. La grabación larga se analizó aparte de este perfil.

## Límites y auditoría pendiente

- El diseño en reposo es un requisito: conservar colores, fuentes, distribución, tamaños, marcos, iconos, espaciado y gesto/confirmación de cada tema. Las capturas estáticas solo verifican ese diseño; para el movimiento se requieren vídeo y cuadros intermedios.
- Respetar Reducir movimiento, Dynamic Type, lectura y acciones accesibles. Una vista saliente no debe aceptar acciones. Probar pulsación simultánea, cambios rápidos y doble parada; no introducir pausas ni animaciones en el cálculo del tiempo.
- Mantener contenedores lazy, IDs de registro y de finalidad, foco cuando siga existiendo el campo y persistencia con el orden correcto. No dibujar copias de cientos de tarjetas para ocultar un salto.
- Se usaron datos sintéticos en dos iPhone 15 simulados. Quedan pendientes hardware físico, versiones anteriores de iOS, otros tamaños y orientaciones, VoiceOver manual y partidas reales en vivo. El historial de 1.200, las ráfagas, Reducir movimiento y Dynamic Type se muestrearon en Retro. Los indicadores de rendimiento del simulador no son una garantía para un iPhone físico.
- Ejecutar `graphify update .` y `git diff --check` tras cambios de código. No modificar Android al corregir SwiftUI salvo petición explícita. La auditoría final queda a cargo de la siguiente sesión.

## Auditoría final independiente (22 dic 2026)

Auditoría ejecutada sobre los nueve temas (Clásico, Retro, Horizonte, Plumón, Terminal, Diario, Arcade, Ticket y Plano) en `CuvoTimer Controles QA` (`98B20EB6-17F7-427A-8FA8-6E0501640F06`, iPhone 15 simulado, iOS 27.2, Debug).

### Correcciones aplicadas

- **Regreso de controles tras detener el cronómetro**: `CuvoTimer/ContentView.swift` deshabilitaba animaciones también al pasar `intentoActivo: true -> false` sin inspección; ahora solo las deshabilita mientras `intentoActivo == true`. Se añadieron transiciones de regreso coordinadas en `Cronometro/CronometroView.swift`, `Diario/DiarioCronometro.swift`, `Arcade/ArcadeCronometro.swift`, `Ticket/TicketCronometro.swift` y `Plano/PlanoCronometro.swift`. Verificado en fotogramas de `audit-estres-diario` (41,90–42,39 s).
- **Memoria en historiales largos (>100 tiempos)**: `registrarEnReposo: !historialLargo` en `ListaTiempos/CuadriculaTiempos.swift` y `Funciones/Movimiento/MovimientoSuperficies.swift`, poda de `MarcosHistorial.tarjetas` (>160) en `MovimientoHistorial.swift` y limpieza de `recordsDiario` en `RubikAppViewModel.swift`. Se verificó en vídeo (`audit-largo-opt2`, 1.199/1.199 persistidos) que el morph lista ↔ cuadrícula con 1.200 tiempos sigue funcionando sin saltos ni cuadros en blanco.
- **Conflictos y centralización**: se eliminó `.animation` interno en `listaDiario` (`ListaTiemposView.swift`), se añadió geometría de cifras en Clásico (`ListaTiemposView.swift`, `TiempoRowView.swift`), se unificó `salidaSinInteraccion` en `aparicion`, `barraCronometro` y `IntercambioPestana` (`Movimiento.swift`, `MovimientoPestanas.swift`), se guardó la selección de pestaña ante `intentoActivo == true` (`EstadisticasSalaView.swift`, `MovimientoPestanas.swift`), se migraron transiciones hardcodeadas en `HorizonteCronometro.swift`, `PlumonCronometro.swift`, `CrearCategoriaView.swift`, `AparienciaSeccion.swift`, `SelectorDiseno.swift`, `EstiloTerminal.swift`, `EstiloPlano.swift`, `TiempoDetalleView.swift`, `HorizonteTiempos.swift`, `PlumonTiempos.swift`, `ConfiguracionCompetenciaView.swift`, `SalasOnlineView.swift`, `TicketContenedor.swift`, `PlanoContenedor.swift`, `CronometroView.swift`, `DiarioCronometro.swift`, `CronometroCompetenciaView.swift` y `PlumonTiempos.swift` (estado vacío), y se añadieron `accessibilityIdentifier("timer-digitos")` en Ticket y Plano.

### Rendimiento comparable (Retro, 1.200 tiempos, Debug, 3 iteraciones sin vídeo)

| Métrica del proceso | `audit-perfil-base` | `audit-perfil-opt1` | `audit-perfil-opt2b` (repetible) | Cambio vs base |
| --- | ---: | ---: | ---: | ---: |
| Tiempo de CPU | 1,796 s | 1,225 s | 1,201 s | **−33,1 %** |
| Instrucciones ejecutadas | 21.166.382 kI | 11.998.325 kI | 12.090.439 kI | **−42,9 %** |
| Ciclos de CPU | 6.979.898 kC | 4.223.791 kC | 4.279.004 kC | **−38,7 %** |
| Memoria física absoluta | 97.700 kB | 93.801 kB | 95.210 kB | **−2,5 %** |
| Pico de memoria física | 99.699 kB | 96.127 kB | 97.487 kB | **−2,2 %** |

Nota: una ejecución puntual intermedia (`audit-perfil-opt2`) arrojó 0,883 s y 64,5 MB de pico; no se usa como cifra principal porque `audit-perfil-opt2b` confirmó el valor repetible (~1,20 s / 97,5 MB). `XCTHitchMetric` se omite automáticamente en simulador; `xcrun xctrace` sí dispone de `Animation Hitches` para pruebas en iPhone físico.

### Verificación, regresiones y límites

- **Compilación e higiene**: Debug `xcodebuild` limpio (`audit-build-opt2`, solo 2 avisos previos no relacionados en `EstiloTerminal.swift:648` y `TemaSelectorView.swift:198`). `git diff --check` y `graphify update .` OK.
- **9 temas (`portado` + `evidencia.py`)**: 9/9 aprobados, 5/5 persistidos, 6 secuencias extraídas por tema. Revisión visual de hojas de contacto: cifras en morph Clásico, arcos curvos Diario/Arcade, borrado tras cierre de hoja en Ticket, indicador de sesión activa en Plano y regreso de controles en Diario (`audit-estres-diario`).
- **Funcional, estrés y accesibilidad**: `estres` aprobado en `retro` y `diario` (7/7 persistidos); `extras-identidad`, `precision` y `portado-reducido` aprobados. Dynamic Type (`accessibility-medium`) renderizó y ordenó `retro` correctamente (restaurado a `large`); solo falló la aserción de `RetroQA` `tarjeta("12.74").isHittable` porque a ese tamaño la fila queda bajo el pliegue sin scroll.
- **Regresiones visuales en reposo**: las 4 diferencias previas del handoff en `reposo.txt` eran 1-LSB (`arcade/04-sesiones`, `ticket/04-sesiones`) o jitter de AA (`Plano/03-estadisticas`, `arcade/03-estadisticas`). Al comparar `audit-build-opt2` contra `*-final` (`entrega/CuvoTimer.app`, compilado 05:47), aparecieron diferencias provenientes de ~50 archivos modificados en el árbol entre 05:47 y 07:19 antes de la auditoría (`entrega` reproduce `clasico-final` 7/8 en 0 px; `audit-build-base` y `audit-build-opt2` dan exactamente los mismos píxeles vs `clasico-final`). Comparando **`audit-build-base` vs `audit-build-opt2`** directamente: **24/24 capturas en 0 / 3.010.968 px distintos** (`clasico`, `diario`, `arcade`).
- **Pendiente fuera del simulador**: `XCTHitchMetric`/ProMotion en iPhone físico, compilación Release, VoiceOver manual, orientaciones/tamaños adicionales, salas online con Firebase real y ajuste menor de envoltura de `"Tiempo ↑"` en el menú de orden de Diario.

## Revisión técnica de cierre (22 dic 2026)

La revisión del diff de Git y del código confirmó la coordinación de regreso de controles, la poda de geometría de historiales largos, los identificadores de tarjetas y de metas, las guardas de navegación y la exclusión de las vistas salientes del input y de accesibilidad. El tiempo continúa derivándose de `ContinuousClock`.

- **Diario**. El popover de orden dispone de 132 pt para que la etiqueta y la flecha quepan en la misma fila. El resorte del regreso se aplica a los controles y ornamentos de forma local. La lectura adopta el marco de reposo al terminar el intento, sin heredar la animación del contenedor.
- **Estadísticas**. Los nueve temas comparten el resumen de la sesión activa y una caché de ventanas de récords. El resumen de historiales de más de 100 tiempos y las búsquedas de récord se calculan en segundo plano. Cambiar de sesión, añadir, borrar o penalizar invalida los resultados. El modelo publica solo los resultados de la revisión vigente. Las vistas reutilizan las fórmulas y el orden cronológico de Mo3 y Ao.
- **Comparación directa de la auditoría anterior**. `audit-build-base` frente a `audit-build-opt2`, con el mismo fixture y ocho estados por tema, dio **72/72 capturas idénticas** después de excluir la barra de estado. Se reutilizaron los tres pares previos y se capturó la base de los otros seis temas. El detalle está en `cuvo-ios-port/revision-comparacion-auditoria.txt`.

- **Compilación y pruebas de interfaz**. Debug pasó en iOS 27.2 simulado. La matriz de los nueve temas pasó orden, distribución, borrado, sesión y navegación, con 5/5 tiempos persistidos por tema. La comparación de la revisión frente a la base de la auditoría dio **71/72 exactas** y 273 píxeles con una diferencia de un nivel de color en el cronómetro de Clásico. El menú corregido de Diario se verificó en su propia captura.
- **Casos dirigidos**. Retro pasó con 1.200 tiempos y dejó 1.199 tras borrar. Se abrió el Ao1000 de récord y se verificó que mostraba la ventana esperada. Pasaron Reducir movimiento, identidad y foco del formulario, y doble parada con una sola resolución guardada. En Dynamic Type `accessibility-medium`, el XCTest corregido desplaza la lista antes de comprobar que la fila es accionable. Pasaron los cambios de orden y de distribución. Se restauró `large`.
- **Antes de publicar**. Probar en iPhone físico la fluidez en Release y ProMotion, la lectura y el foco con VoiceOver, las orientaciones y los tamaños adicionales, y una sala y un torneo en vivo. Los dos avisos de Swift previamente documentados siguen apareciendo. La calibración de la latencia táctil queda pendiente en hardware real.
- **Grabación final de Diario**. En `cuvo-ios-port/revision-estres-diario-controles-locales/`, entre 46,55 y 46,92 s, la cifra da paso a una única lectura de resultado y los controles regresan con su transición. La prueba persistió un solo intento (7/7 en la sesión). La prueba de Dynamic Type está en `cuvo-ios-port/revision-dinamico-scroll/`.

## Fase 05C · Escalabilidad gráfica de Clásico y Horizonte (iOS, 23 dic 2026)

Se optimizó el renderizado de los gráficos de progreso de **Clásico** y **Horizonte** manteniendo intactos iOS `17.4`, el diseño visual, todas las animaciones (`.entradaPestana`, `.animarMovimiento`), todos los puntos y coordenadas, la accesibilidad (VoiceOver y Audio Graphs) y las fórmulas estadísticas.

### Cambios conservados

- **`Estadisticas/GraficoProgresoCapa.swift` *(nuevo)***: añade `SerieProgresoGrafico` (conserva el `100 %` de los puntos de `grafica(tiempos:)` y extrae las `1–4` anclas de dominio), `CapaGraficoProgreso: View, Equatable` (proyección afín exacta con `2` llamadas a `proxy.position(for:)`, caché acotada de `1` entrada vía `TrazadoGrafico`, `Canvas` + `.drawingGroup()` con margen simétrico de `12 pt` y hasta `10` intervalos accesibles localizados sobre `plotFrame`) y `DescriptorGraficoProgreso: AXChartDescriptorRepresentable` (Audio Graphs bajo demanda con todos los puntos).
- **`Estadisticas/BloqueEstadisticoTema.swift` y `Estadisticas/EstadisticasView.swift`**: `EstiloBloqueTema: Equatable` y `GraficoProgresoEstadistico: View, Equatable` (aislado por `vm.revisionEstadisticas`, `actual.count`, `estilo`, `temaApp`), manteniendo `Chart(serie.anclas)` con marcas invisibles (`.opacity(0)`, `.accessibilityHidden(true)`) para preservar escalas, rejilla, ejes, etiquetas y Dynamic Type nativos.
- **`Horizonte/HorizonteEstilo.swift` y `Horizonte/HorizonteEstadisticas.swift`**: `PaletaHorizonte: Equatable`, extracción de `GraficoProgresoHorizonte: View, Equatable` sobre la misma capa y carga diferida (`cargaVentana`) de las ventanas de `promedios`.

### Verificación resumida (Release, iPhone 15 simulado iOS 27.2, `1+3` pasadas)

- **Memoria y CPU:** Clásico `50.000` bajó de `790,3` a **`126,5 MB`** de pico (**−84,0 %**) y CPU `46,0 % → 19,9 %`; Clásico `10.000` de `199,4` a **`73,3 MB`** (**−63,2 %**); Horizonte `50.000` pasó de `882,35 MB` (4/4 fallidas en control) a **`121,6 MB`** (4/4 aprobadas, **−86,2 %**); Horizonte `10.000` (`stats`) de `208,3` a **`66,2 MB`** (**−68,2 %**) y `full` de `272,8` a **`137,8 MB`**; datos reales (`26.657 / 8.806`) de `181,8 → 84,1 MB` en Clásico y `199,0 → 63,6 MB` en Horizonte. `Time Profiler` en Horizonte `10.000` redujo `Charts` en hilo principal de `4.818 ms` (`41,1 %`) a **`74 ms` (`1,09 %`)**.
- **Validación:** `0` píxeles `> 2 LSB` (`maxD = 2`, `meanD = 0,0000–0,0023 / 255`) en claro y oscuro (`1` px de `3/255` en Horizonte claro `10.000`), `0` px entre visita 1 y visita 2, error afín `≤ 8,53e-14 pt` en `96.978` puntos, `8` ciclos prolongados con datos reales sin fugas en Clásico y Horizonte, concurrencia/mutaciones, Dynamic Type, Reducir movimiento, regresión en Terminal, `git diff --check` y `graphify update .` OK. Informe completo en `/Volumes/Rico00/Documentos/CuvoTimer-PERFORMANCE-FASE-05C-GRAFICOS-IOS.md`.
