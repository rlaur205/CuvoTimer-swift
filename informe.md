# CuvoTimer · Informe de uso y arquitectura

CuvoTimer es un cronómetro de speedcubing para iPhone. Cada sesión reúne las resoluciones de una categoría, sus scrambles y sus estadísticas. La app genera los scrambles, dibuja los diagramas y guarda el historial en el dispositivo. También incorpora cuentas y salas privadas de práctica online.

Las capturas se tomaron en simuladores de iPhone con datos de demostración.

Muestran **Clásico** claro y **Retro** en sus variantes clara y oscura.

## Contenido

- [Diseños Clásico y Retro](#diseños-clásico-y-retro)
- [Guía de uso](#guía-de-uso)
- [Cuenta y salas privadas](#cuenta-y-salas-privadas)
- [Competencias simuladas](#competencias-simuladas)
- [Penalizaciones y cálculos](#penalizaciones-y-cálculos)
- [Ajustes](#ajustes)
- [Arquitectura y recorrido de una resolución](#arquitectura-y-recorrido-de-una-resolución)
- [Modelo de datos y persistencia](#modelo-de-datos-y-persistencia)
- [Generación de scrambles y diagramas](#generación-de-scrambles-y-diagramas)
- [Compilación y mantenimiento](#compilación-y-mantenimiento)
- [Alcance y limitaciones actuales](#alcance-y-limitaciones-actuales)

## Diseños Clásico y Retro

Elige el diseño en **Ajustes → Apariencia → Diseño de la app**. Cada tarjeta muestra una ilustración abstracta del estilo y marca el diseño activo. Al cambiar, permaneces en Ajustes y sigues usando las mismas sesiones, tiempos y preferencias del cronómetro.

| Diseño | Apariencia y navegación |
| --- | --- |
| **Clásico** | Barra de pestañas nativa de iOS, superficies suaves y 27 temas personalizables. |
| **Retro** | Tarjetas con bordes marcados, esquinas redondeadas y sombras sólidas. La barra inferior usa un indicador deslizante y la transición de pantalla respeta **Reducir movimiento**. La variante oscura usa negro puro de fondo y gris oscuro en las superficies. |

Elige **Sistema** en **Tema de la app** para seguir la apariencia del iPhone en ambos diseños. Clásico también ofrece 27 paletas manuales y Retro permite elegir **Claro** u **Oscuro**. La app conserva la selección manual de cada diseño al alternar entre ellos.

<p align="center">
  <img src="Capturas/Documentacion/ajustes.png" width="195" alt="Selector de diseño en Ajustes de Clásico">
  <img src="Capturas/Documentacion/retro-ajustes.png" width="195" alt="Selector de diseño en Ajustes de Retro">
  <img src="Capturas/Documentacion/retro-oculto.png" width="195" alt="Retro oscuro con scramble y tiempos recientes">
</p>

## Guía de uso

### Cronómetro

<p align="center">
  <img src="Capturas/Documentacion/cronometro.png" width="195" alt="Cronómetro Clásico con tiempos recientes y resumen de la sesión">
  <img src="Capturas/Documentacion/retro-cronometro.png" width="195" alt="Cronómetro Retro con panel táctil, scramble y resumen">
</p>

1. Selecciona una sesión. Su nombre aparece en la barra superior y su categoría determina el scramble.
2. Lee la secuencia de movimientos. El botón del cubo abre el diagrama del estado que debe tener el puzzle después de aplicar el scramble.
3. Con **Mantener para iniciar** activado, pulsa el área central hasta que los dígitos adopten el color de listo. Entonces suelta para empezar. Una pulsación breve deja el cronómetro en reposo. Si desactivas ese ajuste, un toque inicia la medición.
4. Toca de nuevo para detener el cronómetro. La resolución válida se guarda con el scramble aplicado y se prepara el siguiente.
   Si el scramble se está preparando, espera a que esté listo para iniciar. Si la generación falla, toca **Reintentar**.
5. Para cambiar la penalización de una resolución, abre **Tiempos** y toca la fila correspondiente.

Con el scramble visible, se muestran hasta cinco tiempos recientes debajo del cronómetro. Al tocar el bloque de resumen puedes ver los promedios rápidos **Mo3**, **Ao5**, **Ao12** y **Ao50**. Durante la inspección y la resolución se ocultan el scramble, los controles de navegación y los indicadores de sesión. La papelera del cronómetro pide confirmación para eliminar el último tiempo.

Con **Mostrar scramble** desactivado, los últimos cinco tiempos aparecen arriba. En Clásico se agrupan en una burbuja y en Retro cada uno conserva su recuadro. El botón del cubo abre el texto completo junto con el diagrama.

#### Inspección y tiempo oculto

Activa **Inspección de 15 s** en Ajustes. Con el scramble listo, toca el cronómetro para ver la cuenta ascendente desde 0. Con **Mantener para iniciar** activado, mantén pulsado durante el **Tiempo de espera** y suelta al ver el color de listo. Si está desactivado, toca otra vez para comenzar inmediatamente.

| Cuándo comienza la resolución | Resultado |
| --- | --- |
| Antes de 15 s | La resolución comienza sin penalización automática. |
| Desde 15 s y antes de 17 s | La pantalla de inspección indica `15 +2` y suma dos segundos al tiempo final. |
| Al llegar a 17 s sin iniciar | Termina la inspección, registra **DNF** con el scramble actual y prepara el siguiente. El registro lleva `0.00` como duración original porque la resolución no empezó. Puedes eliminar el registro desde Tiempos. |

Los **avisos visuales a los 8 y 12 s** son opcionales en la práctica y vienen desactivados.

**Ocultar tiempo en curso** muestra `...` durante la resolución. Al detenerla ves el resultado final. La inspección siempre muestra su cuenta. Ambas opciones se guardan de forma independiente y vienen desactivadas.

### Tiempos

<p align="center">
  <img src="Capturas/Documentacion/tiempos.png" width="195" alt="Historial Clásico con tiempos y scrambles">
  <img src="Capturas/Documentacion/retro-tiempos.png" width="195" alt="Historial Retro con colores por penalización">
  <img src="Capturas/Documentacion/retro-detalle.png" width="195" alt="Detalle Retro de un tiempo de 16.25 con diagrama 2D">
</p>

La lista muestra el resultado, la fecha y hora (`dd/MM/aa HH:mm`) y hasta dos líneas del scramble de cada resolución de la sesión activa. Empieza por los registros más recientes. El botón de orden permite elegir fecha o tiempo. Vuelve a tocar el criterio activo para invertir la dirección. El orden por tiempo usa el valor con **+2** aplicado y trata el **DNF** como peor que cualquier tiempo válido. La lista conserva el orden al registrar, borrar o penalizar y al volver a la pestaña.

Toca una fila para ver el tiempo, la fecha, el scramble completo y el diagrama. En el selector inferior, **DNF** invalida la resolución, **+2** suma dos segundos y el icono de verificación quita la penalización. Puedes borrar la resolución desde el mismo panel. Si era el resultado que mostraba el cronómetro, este vuelve a `0.00`. La papelera de la barra superior pide confirmación para vaciar el historial de la sesión activa. Desde el detalle puedes compartir una imagen del tiempo.

### Estadísticas

<p align="center">
  <img src="Capturas/Documentacion/estadisticas.png" width="195" alt="Estadísticas Clásicas con 18 resoluciones y promedios actuales">
  <img src="Capturas/Documentacion/retro-estadisticas.png" width="195" alt="Resumen y promedios actuales en Retro">
  <img src="Capturas/Documentacion/retro-promedio.png" width="195" alt="Desglose de las tres resoluciones que componen Mo3">
</p>

| Bloque | Qué muestra |
| --- | --- |
| **Resumen** | Número total de resoluciones, media de tiempos válidos, mejor tiempo y peor tiempo válido. |
| **Promedios actuales** | Último tiempo en formato corto, Mo3 y Ao5, Ao12, Ao25, Ao50, Ao100, Ao200, Ao500 y Ao1000. Cada promedio disponible con flecha abre el detalle de sus resoluciones. |
| **Récords personales** | Mejor ventana histórica de cada tamaño y desviación de los tiempos válidos. Las filas con flecha abren sus resoluciones. |
| **Progreso** | Gráfica de tiempos válidos en orden cronológico con Swift Charts. El eje horizontal conserva el número original de resolución, incluso si un DNF deja un hueco. |

Los detalles de los promedios presentan todas las resoluciones de la ventana de más reciente a más antigua, incluidas las que se descartan del cálculo. Cada una conserva su formato largo y su penalización. Los cambios de sesión, penalización o historial se reflejan en los resúmenes y promedios. Los detalles permiten compartir una imagen del promedio.

### Sesiones

<p align="center">
  <img src="Capturas/Documentacion/sesiones.png" width="195" alt="Lista de sesiones en Clásico con iconos de cada puzzle">
  <img src="Capturas/Documentacion/retro-sesiones.png" width="195" alt="Lista de sesiones en Retro con su número de resoluciones">
  <img src="Capturas/Documentacion/retro-nueva-sesion.png" width="195" alt="Formulario Retro para crear una sesión y elegir el evento">
</p>

Toca una fila para activarla. La marca de verificación en Clásico y la etiqueta **ACTIVA** en Retro identifican la sesión elegida. Para agregar una, toca **+**, escribe un nombre de hasta diez caracteres y elige el puzzle. En los puzzles con variantes puedes elegir el evento correspondiente. Los espacios en los extremos del nombre se quitan al guardar. Cada fila usa el icono de su puzzle. El botón de orden permite elegir fecha, categoría o cantidad de resoluciones e invertir la dirección. Las sesiones tienen un identificador propio, así que el historial permanece separado aunque coincidan el nombre y la categoría.

Mantén pulsada una fila para acceder a la opción de eliminar. La app mantiene al menos una sesión y elige una disponible si eliminas la activa.

## Cuenta y salas privadas

<p align="center">
  <img src="Capturas/Documentacion/cuenta-clasico.png" width="190" alt="Acceso a cuenta en Clásico">
  <img src="Capturas/Documentacion/cuenta-retro.png" width="190" alt="Acceso a cuenta en Retro">
  <img src="Capturas/Documentacion/sala-clasico.png" width="190" alt="Cronómetro de sala en Clásico">
  <img src="Capturas/Documentacion/sala-retro.png" width="190" alt="Cronómetro de sala en Retro">
</p>

En **Ajustes → Cuenta** puedes iniciar sesión con Google y elegir un nombre público. La app conserva la sesión de manera segura y permite editar el nombre, cerrar sesión y vincular otro proveedor. La identidad se verifica en un servicio de cuentas de Cloudflare Workers con D1. La vinculación es explícita y las cuentas no se unen por coincidencia de correo. Google se ha probado en un iPhone físico. Apple está implementado en la interfaz y el servidor, pero necesita configuración y prueba real.

Desde **Competir → Jugar con amigos**, el anfitrión crea una sala, comparte el código y empieza cuando los participantes estén listos. También se puede entrar como invitado con un nombre. Todos reciben el mismo scramble y ven los estados y tiempos en directo. La clasificación muestra el top cinco por puntos junto a la tabla ordenada por media. Cada ronda ganada otorga un punto al mejor tiempo válido, los empates a la centésima dan un punto a cada ganador y una ronda solo con DNF no da puntos.

Las rondas de práctica son ilimitadas. Si alguien no terminó, el anfitrión puede cancelar el avance o confirmar la siguiente ronda, registrando DNF para quien quedó pendiente. Una persona que entra con una ronda en curso espera a la siguiente. En **Estadísticas** se consultan las últimas cinco resoluciones, el historial, la media, Mo3 y Ao5 cuando existen datos suficientes. En **Ajustes** cada participante puede usar el tema del cronómetro o seleccionar Claro, Oscuro y Sistema para la sala. Clásico también permite elegir entre los demás temas de la app, mientras Retro conserva sus propias paletas. El cambio dura hasta salir de la sala y cada jugador controla la visibilidad de su scramble. El anfitrión activa o desactiva la inspección para la siguiente ronda. Con inspección, se suma +2 a partir de los 15 s y se registra DNF a los 17 s. La práctica online mantiene sus resultados separados de las sesiones locales.

La app elige la categoría antes de crear una sala y el backend actualizado la fija durante todas sus rondas. Esta actualización está probada localmente y pendiente de despliegue en el servicio de salas, por lo que el servidor de pruebas publicado todavía no garantiza ese bloqueo. Las salas existentes pueden contener categorías anteriores distintas. La identidad de cuenta no restringe todavía el acceso de invitados a las salas.

## Competencias simuladas

<p align="center">
  <img src="Capturas/Documentacion/competencia-configuracion.png" width="185" alt="Configuración de categoría y rondas de una competencia simulada">
  <img src="Capturas/Documentacion/competencia-cronometro.png" width="185" alt="Cronómetro de una final simulada con su meta">
  <img src="Capturas/Documentacion/competencia-ronda.png" width="185" alt="Resultado y penalizaciones de una ronda simulada">
  <img src="Capturas/Documentacion/competencia-resultado.png" width="185" alt="Resumen final de una competencia simulada">
  <img src="Capturas/Documentacion/competencia-historial.png" width="185" alt="Historial de competencias simuladas">
</p>

Toca el trofeo en Cronómetro y elige **Simular torneo** para configurar una competencia o reanudar la que quedó en curso. Elige una categoría sin variante a ciegas, de una a cuatro rondas y una meta positiva para cada ronda, con hasta dos decimales. Se aceptan segundos o minutos y segundos. Para avanzar, el promedio debe ser **estrictamente menor** que la meta. Igualarla no basta. En la final, cumplirla da el resultado de campeón. De lo contrario, el resultado es finalista. Una ronda anterior sin clasificación termina en eliminación.

Cada ronda usa **Ao5**, salvo 6×6 y 7×7, que usan **Mo3**. En Ao5 se descartan el mejor y el peor intento. En Mo3 cuentan los tres. Los promedios se calculan en centésimas y se redondean a la centésima más cercana. Un DNF invalida Mo3. En Ao5 se descarta como peor y dos DNF invalidan el promedio. Antes del último intento se indica el tiempo necesario, si la meta ya está asegurada o si es inalcanzable.

La inspección y los avisos visuales a los 8 y 12 s están activos en este modo. A los 15 s se aplica +2 y a los 17 s se registra DNF. Tras completar los intentos, puedes revisar sus penalizaciones antes de confirmar la ronda. El resumen reúne el resultado y las marcas. El historial permite consultar, repetir o eliminar competencias. Puedes pausar y reanudar una competencia o empezar de cero.

La competencia activa y el historial se guardan localmente en `Application Support/CuvoTimer/competencias.json`, separados de las sesiones de práctica. Los intentos de competencia no se añaden al historial de sesiones ni a su exportación. Al salir se cancela cualquier intento en curso. El progreso guardado se puede reanudar.

## Penalizaciones y cálculos

### Formato de una resolución individual

| Penalización | Tiempo original | Valor para estadísticas | Formato corto | Formato largo |
| --- | --- | --- | --- | --- |
| Ninguna | 14.23 s | 14.23 s | `14.23` | `14.23` |
| +2 | 14.23 s | 16.23 s | `16.23+` | `16.23(+2)` |
| DNF | 14.23 s | Sin valor numérico | `DNF` | `14.23(DNF)` |

El formato corto se usa en el cronómetro, sus tiempos recientes y la fila **Último**. El largo aparece en Tiempos y en los desgloses de promedios. Las centésimas del resultado se obtienen truncando la fracción de segundo. El cálculo trabaja con el valor numérico completo. Cambiar o quitar la penalización conserva el tiempo original, la fecha, el identificador y el scramble.

### Fórmulas y casos límite

| Métrica | Regla |
| --- | --- |
| **Solves** | Cuenta todas las resoluciones, incluso DNF. |
| **Media** | Suma los tiempos válidos y divide por su cantidad. Incluye los dos segundos de cada +2 y omite DNF. |
| **Mejor y peor tiempo** | Mínimo y máximo de los tiempos válidos con su penalización +2 si corresponde. Omite DNF en ambos extremos. |
| **Mo3** | Media aritmética de las tres resoluciones más recientes. Basta un DNF para que el resultado sea DNF. |
| **AoN sin DNF** | De las últimas N resoluciones descarta exactamente una mejor y una peor. Divide la suma restante entre N − 2. |
| **AoN con un DNF** | Descarta el DNF como peor y el tiempo válido más bajo como mejor. Divide la suma restante entre N − 2. |
| **AoN con dos o más DNF** | Devuelve DNF en cuanto encuentra el segundo. |
| **Desviación** | Desviación estándar muestral de los tiempos válidos. Divide la suma de diferencias cuadráticas respecto de la media entre la cantidad de válidos menos uno, y toma la raíz cuadrada. Requiere al menos dos tiempos válidos. |

Un promedio sin suficientes resoluciones aparece como `—`. Un promedio inválido se muestra como `DNF`. Los promedios numéricos se muestran sin signo `+`.

Por ejemplo, en una ventana de cinco con `12.00`, `13.00`, `14.00`, `DNF` y `18.00(+2)`, el Ao5 descarta 12.00 y el DNF. La media de 13.00, 14.00 y 18.00 es `15.00`. El Mo3 de esa misma secuencia es `DNF`, mientras que el peor tiempo individual válido es `18.00(+2)`.

Para un récord personal (PB), la app recorre todas las ventanas consecutivas del tamaño solicitado. Escoge el menor resultado numérico y, si hay empate, conserva la primera ventana cronológica. Si todas las ventanas son DNF, conserva la primera como detalle de ese DNF. Un AoN cuesta O(N) y buscar su PB para M resoluciones cuesta O((M − N + 1) × N). Los cálculos están en [funcionesEstadisticas.swift](Funciones/funcionesEstadisticas.swift).

## Ajustes

| Sección | Control | Comportamiento |
| --- | --- | --- |
| **Apariencia** | Diseño de la app | Cambia entre Clásico y Retro con dos tarjetas ilustradas. |
| **Apariencia** | Tema de la app | **Sistema** sigue la apariencia del iPhone y viene seleccionado. También puedes elegir una de 27 paletas en Clásico o **Claro** u **Oscuro** en Retro. |
| **Texto** | Mostrar scramble | Viene desactivado. Los tiempos recientes aparecen arriba y la secuencia se puede consultar desde el botón del cubo. |
| **Texto** | Fuente del scramble | Selector con 15 opciones y vista previa. Predeterminado usa los caracteres monoespaciados del sistema. |
| **Texto** | Tamaño del scramble | Pequeño, Mediano o Grande. Sus bases son 15, 19 y 24 pt, y se reducen para puzzles con scrambles largos. Predeterminado es Mediano. |
| **Temporizador** | Fuente del timer | Selector independiente con 15 opciones y vista previa. Predeterminado usa la fuente redondeada del sistema en Clásico y monoespaciada en Retro. |
| **Temporizador** | Tamaño del timer | De 40 a 100 pt, en pasos de 1 pt. Predeterminado es 70 pt. |
| **Temporizador** | Inspección de 15 s | Activa la cuenta ascendente, el +2 y el DNF automáticos. |
| **Temporizador** | Avisos visuales a los 8 y 12 s | Cambia el color de la cuenta en esos segundos de inspección. Viene desactivado. |
| **Temporizador** | Ocultar tiempo en curso | Sustituye el tiempo de la resolución por `...` hasta detenerla. |
| **Temporizador** | Mantener para iniciar | Activa la pulsación prolongada para iniciar, con inspección o sin ella. Al desactivarlo, la resolución comienza con un toque. |
| **Temporizador** | Tiempo de espera | De 0.3 a 1.5 s, en pasos de 0.1 s. Predeterminado es 0.5 s. |
| **Temporizador** | Color al estar listo | Verde, azul, amarillo, naranja o morado. Predeterminado es amarillo, con un tono distinto según el modo claro u oscuro. |
| **Acerca de** | Restablecer ajustes | Restaura las preferencias de texto y temporizador y los controles de vista previa. Conserva las sesiones y el tema. |

En Clásico, la cuadrícula empieza con **Sistema** y las paletas claras **Claro**, **Titanio**, **Arena**, **Glaciar**, **Lavanda**, **Sakura**, **Menta**, **Limón**, **Melocotón**, **Salvia** y **Jacinto**. Debajo aparecen las oscuras **Oscuro**, **Carbón**, **Noche**, **Océano**, **Bosque**, **Neón**, **Cósmico**, **Aurora**, **Cereza**, **Eclipse**, **Atardecer**, **Volcán**, **Cobalto**, **Pizarra**, **Oliva** y **Terracota**. Cada paleta define fondos, texto, acento y colores de contraste para controles como **Crear sesión**. Las fuentes con nombre usan variantes disponibles en iOS y recurren a una fuente del sistema si la variante solicitada falta. El catálogo y sus valores están en [TemaApp.swift](Ajustes/TemaApp.swift) y [AjustesModelo.swift](Ajustes/AjustesModelo.swift).

<details>
<summary>Fuentes disponibles en cada selector</summary>

- **Timer.** Predeterminado, San Francisco, SF Ligera, SF Redondeada fina, SF Mono, New York, DIN Alternate, DIN Condensed, Avenir Next, Avenir Next Media, Avenir Condensada, Futura, Helvetica Neue, Helvetica Fina y Menlo.
- **Scramble.** Predeterminado, SF Mono Regular, SF Mono Media, SF Mono Seminegrita, Menlo, Menlo Negrita, Courier New, Courier New Negrita, Typewriter, Typewriter Compacta, San Francisco, SF Redondeada, Avenir Next, Avenir Compacta y Helvetica Neue.

</details>

**Idioma** conserva su selección durante la ejecución. **Importar tiempos** admite respaldos de csTimer, archivos CubeTime en formato JSON de csTimer y archivos de una sesión de Twisty Timer. Twisty Timer guarda el puzzle y la sesión en el nombre del archivo y exporta los +2 incluidos en el tiempo final. **Exportar tiempos** guarda el historial de sesiones en formato csTimer JSON, CSV para hoja de cálculo o respaldo de Twisty Timer. El formato Twisty Timer omite puzzles incompatibles y muestra cuántos tiempos se omiten. La pantalla de licencias en Ajustes es provisional y el inventario está en [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

## Arquitectura y recorrido de una resolución

```mermaid
flowchart LR
    A["Pulsación o toque"] --> B["TimerAreaView"]
    B --> C["RubikViewModel"]
    G["ScrambleService y TNoodle"] --> C
    C --> D["Sesión activa y resoluciones"]
    D --> E["UserDefaults"]
    D --> F["Vistas Clásicas y Retro"]
    H["Ajustes y UserDefaults"] --> B
    D --> I["Visor local del scramble"]
```

1. [CuvoTimer.swift](CuvoTimer/CuvoTimer.swift) abre [ContentView.swift](CuvoTimer/ContentView.swift) en un `WindowGroup`. La raíz crea una instancia de `RubikViewModel` con `@StateObject`, elige entre la barra de pestañas nativa de Clásico y `RetroContenedor`. Mantiene el mismo modelo y la pestaña seleccionada al cambiar de diseño.
2. [SuperficieCronometro](Cronometro/TimerAreaView.swift%20.swift) comparte los gestos entre ambos diseños. Lleva el estado visual de listo con `@GestureState` y bloquea el inicio mientras el scramble no está disponible. El modelo controla las fases de reposo, inspección y resolución. Usa un reloj continuo para inspección y resolución y una tarea cancelable para el vencimiento de la inspección. Durante la medición, `TimelineView` actualiza los dígitos con el tiempo transcurrido. La vista desactiva el apagado automático de la pantalla mientras está presente.
3. Al detener, [RubikViewModel](CuvoTimer/RubikAppViewModel.swift) mide la duración definitiva, descarta intentos inferiores a 0.01 s y requiere un scramble listo antes de registrar su tiempo y categoría. Agrega la resolución a la sesión, guarda el historial, actualiza las listas y solicita el siguiente scramble.
4. Al modificar una penalización, el modelo localiza la resolución por UUID dentro de la sesión activa y guarda el cambio. Las vistas observan el mismo `ObservableObject` de `@MainActor` y vuelven a obtener sus métricas a partir de los datos publicados.
5. Los controles funcionales de Ajustes se enlazan con `@AppStorage`. Los controles provisionales viven en un `AjustesEstado` observable, con enlazado local mediante `@Bindable`.

### Mapa del código

| Ruta | Responsabilidad |
| --- | --- |
| [CuvoTimer/](CuvoTimer/) | Entrada de la app, navegación, estado compartido, modelos, assets y recursos del visor. |
| [Competencias/](Competencias/) | Competencias simuladas y cliente de salas online, cronómetro, clasificación, estadísticas y ajustes. |
| [Backend/](Backend/) | Workers de cuentas y salas, persistencia D1 y Durable Objects, migraciones y pruebas. |
| [Retro/](Retro/) | Interfaz Retro, navegación animada y componentes visuales de sus cinco pestañas. |
| [Cronometro/](Cronometro/) | Medición, gestos, panel de scramble, resultados recientes y promedios rápidos. |
| [ListaTiempos/](ListaTiempos/) | Ordenamiento y presentación del historial, detalle, penalización y eliminación. |
| [Estadisticas/](Estadisticas/) | Resumen, promedios actuales, récords y gráfica de progreso. |
| [Categorias/](Categorias/) | Creación y selección de sesiones e iconos de los puzzles. |
| [Ajustes/](Ajustes/) | Preferencias, temas, fuentes, cuenta y vistas previas. |
| [Funciones/](Funciones/) | Formatos, cálculos estadísticos y servicios de scramble. |
| [Frameworks/](Frameworks/) | Framework nativo TNoodle para iOS y simulador. |
| [ScrambleEngineBuild/](ScrambleEngineBuild/) | Fuente JavaScript y comando de empaquetado del visor. |

## Modelo de datos y persistencia

[ModeloTiempos.swift](CuvoTimer/ModeloTiempos.swift) define `Sesion` como clase codificable con UUID, nombre, categoría y un arreglo de resoluciones. `Tiempo` es una estructura codificable con UUID, segundos originales, fecha, scramble y categoría opcional. La penalización se serializa de forma opcional con la clave `penalizacion`. Se escribe `masDos` o `dnf` cuando corresponde. Un registro antiguo sin dicha clave se interpreta como sin penalización y el diagrama usa la categoría de su sesión si falta en la resolución.

| Claves de `UserDefaults` | Datos |
| --- | --- |
| `savedSesiones` | Arreglo de sesiones codificado como JSON en un valor `Data`, con fechas ISO 8601. |
| `sesionSeleccionadaID` | UUID de la sesión activa. Si falta, se intenta migrar la selección anterior desde `categoriaSeleccionada` y `nombreSeleccionada`. |
| `temaApp`, `temaDelSistema` | Tema personalizado de Clásico y preferencia de seguir la apariencia del sistema. |
| `modoRetro`, `modoRetroOscuro` | Diseño activo y variante manual de Retro. |
| `inspeccion15s`, `avisosVisualesInspeccion`, `ocultarTiempoEnCurso` | Inspección previa y visibilidad del tiempo durante la resolución. |
| `mantenerParaIniciar`, `tiempoEspera`, `colorListo` | Modo de inicio, duración de la pulsación y señal visual. |
| `mostrarScramble`, `tamanoScramble`, `fuenteScramble` | Visibilidad, tamaño y tipografía del scramble. |
| `tamanoTimer`, `fuenteTimer` | Tamaño y tipografía de los dígitos del cronómetro. |

Los cambios de historial operan sobre la sesión activa por UUID. Las listas de Tiempos y Sesiones mantienen su criterio y dirección de orden durante la ejecución.

Las sesiones iniciales son `Standard` (3×3), `Standard2` (2×2), `Standard4` (4×4), `Standard3` (5×5) y `Standard6` (5×5). Se usan cuando falta el historial guardado o falla su decodificación. El historial de práctica individual se almacena en el contenedor local de la app. La sesión de cuenta se guarda en Keychain y los resultados de salas se mantienen en el servidor de salas. Los cambios de penalización, el registro y la eliminación de resoluciones actualizan el historial persistido.

## Generación de scrambles y diagramas

### Categorías disponibles

| Puzzle | Eventos |
| --- | --- |
| 2×2 | 2×2 |
| 3×3 | 3×3, una mano (OH), a ciegas (BLD) |
| 4×4 | 4×4, a ciegas (BLD) |
| 5×5 | 5×5, a ciegas (BLD) |
| 6×6 | 6×6 |
| 7×7 | 7×7 |
| Pyraminx | Pyraminx |
| Megaminx | Megaminx |
| Skewb | Skewb |
| Square-1 | Square-1 |

### Motor local

- [ScrambleService](Funciones/Scramble/ScrambleService.swift) mantiene en memoria una cola de hasta cinco scrambles por categoría. Realiza un calentamiento inicial de 2×2 y precarga la categoría activa. Al consumir un scramble, repone la cola en segundo plano y avisa al modelo cuando llega el primer resultado de una cola vacía o falla la generación.
- [TNoodleScrambler](Funciones/Scramble/TNoodleScrambler.swift) traduce cada categoría a un índice de TNoodle y llama a la biblioteca nativa. Cada llamada crea, usa y libera un aislamiento de GraalVM. Un bloqueo serializa las invocaciones. OH reutiliza 3×3, 3×3 BLD usa el generador sin inspección y las variantes BLD de 4×4 y 5×5 reutilizan su generador base.
- [IconoPuzzle](Categorias/IconoPuzzle.swift) dibuja los iconos 2D de sesión mediante `Canvas`. Son siluetas fijas del tipo de puzzle. El visor, en cambio, dibuja el estado que produce un scramble concreto.

### Visor y recuperación de diagramas

[ImagenScrambleView](Funciones/Scramble/ImagenScrambleView.swift) usa un `WKWebView` sin desplazamiento. [ScrambleEngine](Funciones/Scramble/ScrambleEngine.swift) arranca y reutiliza un servidor HTTP que sirve el paquete de recursos en una dirección local `127.0.0.1` y un puerto dinámico. Así WebKit puede cargar los módulos JavaScript empaquetados mediante HTTP local. [viewer.html](CuvoTimer/ScrambleEngine/viewer.html) recibe el identificador del puzzle y la secuencia desde Swift y configura el `TwistyPlayer` 2D de cubing.js.

El estado pasa de carga a listo cuando JavaScript valida la secuencia y obtiene el patrón y los recursos 2D. Si la navegación falla, WebKit termina su proceso o se supera el límite de carga, aparece **Reintentar** y se crea una vista nueva. Un fallo de navegación también invalida el puerto local que falló. El detalle de un tiempo reconstruye el diagrama a partir de la categoría y el texto del scramble almacenados con la resolución. El historial conserva la información necesaria para volver a dibujarlo sin almacenar imágenes por separado ni solicitar recursos a un servidor externo.

## Compilación y mantenimiento

### Ejecutar la app

Abre [CuvoTimer.xcodeproj](CuvoTimer.xcodeproj) con Xcode compatible con Swift 6 y el SDK de iOS 26 o posterior. Selecciona el esquema **CuvoTimer** y un iPhone con iOS 17.4 o posterior. El framework incluido tiene variantes ARM64 para dispositivo y simulador. En Mac con Apple Silicon puedes compilar para el simulador desde la terminal.

```bash
xcodebuild -project CuvoTimer.xcodeproj -scheme CuvoTimer \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=YES CODE_SIGNING_ALLOWED=NO build
```

Para ejecutar en un iPhone físico, configura el equipo de firma y, si hace falta, un identificador propio en el target. Xcode usa los recursos del visor y el framework incluidos en el repositorio y resuelve Google Sign-In mediante Swift Package Manager. Los identificadores y las URL de cuentas y salas se configuran para el entorno de prueba correspondiente.

### Regenerar el visor

El siguiente comando corresponde al mantenimiento de JavaScript. Requiere Node.js y npm y vuelve a generar el paquete que incorpora Xcode.

```bash
cd ScrambleEngineBuild
npm install
./build.sh
```

La fuente del visor está en [ScrambleEngineBuild/src/viewer.js](ScrambleEngineBuild/src/viewer.js) y la página contenedora está en [CuvoTimer/ScrambleEngine/viewer.html](CuvoTimer/ScrambleEngine/viewer.html). El manifiesto fija cubing.js en 0.66.1 y usa esbuild para empacar los módulos. [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) documenta TNoodle, cubing.js y la herramienta usada para preparar la variante de simulador.

### Comprobación de funcionamiento

El proyecto contiene el target de la app. Las capturas del informe se obtuvieron en simuladores de iPhone con datos de demostración. Para comprobar el flujo completo después de cambiar el código, verifica que una pulsación corta quede en reposo, que un solve nuevo abra otro scramble, que sus detalles reproduzcan el anterior, que alternar +2 y DNF actualice las métricas y que reabrir la app conserve la sesión y sus tiempos.

## Alcance y limitaciones actuales

- Los tiempos y ajustes de práctica individual se conservan en el dispositivo. Las salas y cuentas utilizan servicios online de prueba.
- El inicio con Apple, los pagos y los límites de dispositivos y salas por cuenta siguen pendientes. La categoría fija necesita publicarse en el servicio de salas de prueba.
- La protección del historial ante un fallo de decodificación está pendiente. Si ocurre, el modelo carga sesiones iniciales y una escritura posterior puede reemplazar los datos ilegibles.
- El criterio de orden de Tiempos y Sesiones se conserva durante la ejecución. Al volver a abrir la app, se inicia por fecha.
- El recorte de AoN elimina una resolución por extremo también en ventanas grandes como Ao100 y Ao1000. El mismo criterio se aplica a sus récords personales.
