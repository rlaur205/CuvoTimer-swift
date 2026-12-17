# Graph Report - rubik-timer-swift  (2026-12-17)

## Corpus Check
- 195 files · ~191,202 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 29 file(s) not represented in the graph (top: .ttf 11, .jsonc 5, .bin 5)

## Summary
- 4429 nodes · 11429 edges · 189 communities (178 shown, 11 thin omitted)
- Extraction: 82% EXTRACTED · 18% INFERRED · 0% AMBIGUOUS · INFERRED: 2037 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `c290f288`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- LlaveroCuenta
- EstiloTerminal.swift
- PlumonCajaForma
- .body
- .body
- TemaApp
- Int
- ServicioCuenta
- CompetenciaSimulada
- RetroDetalleTiempo
- Item
- TarjetaRondaCompetencia
- RubikViewModel
- .texto
- .body
- PaletaPlano
- PlanoCronometro
- SalasOnlineViewModel
- TicketCronometro
- Alinear
- PaletaHorizonte
- TerminalContenedor
- Tinta
- avg
- SuperficieCronometro
- Path
- GeneradoresNativos
- U64
- TarjetaPlumon
- .opcion
- GeneradorFto
- IconoTerminal
- Miniatura
- ExportarTiemposView
- .promedio
- DiarioCronometro
- HorizonteEstilo.swift
- TarjetaRondaCompetencia
- EstadoMarcaPlumon
- PlumonEstadisticas
- rooms.test.mjs
- CronometroView
- .pixel
- CronometroCompetenciaView
- GeneradorFto
- SwiftUI
- index.ts
- .body
- ContentView
- .generar
- TarjetaPromedioClasica
- PenalizacionTiempo
- tiempoCompactoCronometro
- UIImage
- ConfiguracionCompetencia
- EstiloDiario.swift
- ArcadeEstadisticas
- CuentaView.swift
- Forma
- ImportarTiemposView
- View
- CapturadorDiagrama
- Corte
- TarjetaPromedioClasica
- RetroAjustes
- String
- Busqueda
- TrazadoProgresoDiario
- PanelOrden
- DetalleCompetenciaView
- PlanoEstadisticas
- PaletaDiario
- HorizonteAjustes
- Camino
- ErrorLectura
- .font
- Fase
- Generador4x4
- informe.md
- InicioProveedorCuenta
- ExportadorTiempos
- TimerState
- ContenedorSalaView
- PlumonAjustes
- ConfiguracionCompetenciaView
- TarjetaHorizonte
- PlumonCronometro
- PlanoContenedor
- PaletaPlumon
- ErrorCuenta
- Serie
- SesionTimeView
- HorizonteEstadisticas
- CrearCategoriaView
- CronometroSalaView
- TemporizadorSeccion
- .etiqueta
- .body
- SimuladorCompetencia
- AlturaPromediosTerminal
- CuvoTimer · Informe de uso y arquitectura
- ButtonStyle
- FuenteSelectorFila
- VariantePlumon
- .titulo
- FuenteScrambleAjuste
- ContenedorSalaView
- PestanaCuvoTimer
- TicketEstadisticas
- .body
- ErrorLectura
- ImagenScrambleView
- Estado
- RetroEstadisticas
- HistorialCompetenciasView
- CompetenciasView
- FuenteTimerAjuste
- PaletaRetro
- TramaDiario
- Codable
- EstadisticasView
- PaletaTicket
- ArcadeContenedor
- RetroCronometro
- AvisoCompetencia
- HorizonteCronometro
- EstadoPegatinasScramble
- TarjetaCompartirTicket
- MezclaCronometroDesplazable
- buscarAtajo
- PenalizacionTiempo
- AjustesInicioCronometro
- TamanoScramble
- AjustesSalaView
- Forma
- GlifoTerminal
- .font
- BotonCompetencia
- TarjetaCompartirClasica
- Modelo
- Find Skills
- ButtonStyle
- FTOCore.cpp
- Cancelacion
- Tiempo
- Estado
- IdiomaAjuste
- Ruta
- IconoPuzzle
- Tinta
- PanelRetro
- Foundation
- CodingKeys
- .formatear
- Salas locales
- BloqueTema
- PlumonContenedor
- .titulo
- TonoHorizonte
- Guía de uso
- Estilo
- ScrambleEngineError
- compilerOptions
- ArchivoHistorial
- ErrorLectura
- PlumonDetalleTiempo
- HorizonteDetalleTiempo
- MezclasCiegasCore.cpp
- ScrambleService
- ErrorSala
- TemaSelectorView
- DiarioContenedor
- PaletaArcade
- .scramble
- PresentadorHojaTerminal
- RetroEstilo.swift
- Modo
- AGENTS.md
- TicketContenedor
- build-3x3-tables.py
- PaletaTerminal
- .body
- Panel
- CodingKeys
- .detalleHorizonte
- ArcadeCronometro
- AjustesTarjetaTema

## God Nodes (most connected - your core abstractions)
1. `Tiempo` - 166 edges
2. `TemaApp` - 125 edges
3. `RubikViewModel` - 124 edges
4. `DisenoApp` - 68 edges
5. `SalasOnlineViewModel` - 67 edges
6. `FuenteTimerAjuste` - 63 edges
7. `CompetenciaSimulada` - 61 edges
8. `PaletaArcade` - 59 edges
9. `PaletaHorizonte` - 56 edges
10. `PaletaDiario` - 56 edges

## Surprising Connections (you probably didn't know these)
- `Modelo de datos y persistencia` --references--> `Tiempo`  [INFERRED]
  informe.md → CuvoTimer/ModeloTiempos.swift
- `Arquitectura y recorrido de una resolución` --references--> `RetroContenedor`  [INFERRED]
  informe.md → Retro/RetroContenedor.swift
- `Arquitectura y recorrido de una resolución` --references--> `RubikViewModel`  [INFERRED]
  informe.md → CuvoTimer/RubikAppViewModel.swift
- `.body` --calls--> `DialogoTerminal`  [INFERRED]
  Competencias/AjustesSalaView.swift → Terminal/EstiloTerminal.swift
- `.vacioTerminal` --calls--> `VacioTerminal`  [INFERRED]
  ListaTiempos/ListaTiemposView.swift → Terminal/EstiloTerminal.swift

## Import Cycles
- None detected.

## Communities (189 total, 11 thin omitted)

### Community 1 - "EstiloTerminal.swift"
Cohesion: 0.09
Nodes (26): .cabeceraTerminal, .contenidoTerminal, EstiloInterruptorSala, .cabeceraTerminal, .barraTerminal, InterruptorPlano, AnchoPestanaTerminal, AparicionHojaTerminal (+18 more)

### Community 2 - "PlumonCajaForma"
Cohesion: 0.09
Nodes (39): .body, .scramble, BordeRasgadoDiario, .contenido, .body, .progreso, .body, .body (+31 more)

### Community 3 - ".body"
Cohesion: 0.36
Nodes (3): VistaHistorialTiempo, .cabeceraTerminal, .body

### Community 4 - ".body"
Cohesion: 0.27
Nodes (3): PlumonNuevaSesion, PlumonSesiones, .body

### Community 5 - "TemaApp"
Cohesion: 0.03
Nodes (67): Color, .textoContraste, EnvironmentValues, .temaApp, TemaApp, .acento, arcadeClaro, arcadeOscuro (+59 more)

### Community 6 - "Int"
Cohesion: 0.10
Nodes (30): aplicarGirosTernarios(), CuboDiagramaTerminal, DibujoCuboTarjetaTerminal, .body, DibujoCuboTerminal, DibujoFTOTerminal, DibujoMegaminxTerminal, Cara (+22 more)

### Community 7 - "ServicioCuenta"
Cohesion: 0.15
Nodes (12): CuentaViewModel, DesafioProveedor, ProveedorCuenta, apple, google, ServicioCuenta, .baseURL, RespuestaError (+4 more)

### Community 8 - "CompetenciaSimulada"
Cohesion: 0.13
Nodes (15): CompetenciaSimulada, .esValida, .mejorPromedio, .metaUltimoIntento, .resultado, .rondaActual, .rondaListaParaConfirmar, .tiempos (+7 more)

### Community 9 - "RetroDetalleTiempo"
Cohesion: 0.14
Nodes (11): .pantalla, BotonRetro, PenalizacionesRetro, .body, RetroDetalleTiempo, .accionesTiempo, .body, .categoriaActual (+3 more)

### Community 10 - "Item"
Cohesion: 0.19
Nodes (7): EntradaPanelEstadisticoTerminal, Item, .id, .body, TrazoTicket, .animatableData, .body

### Community 11 - "TarjetaRondaCompetencia"
Cohesion: 0.10
Nodes (20): nombreRondaCompetencia(), TarjetaRondaCompetencia, .clasifica, .colorTexto, .editable, .encabezado, .estiloHorizonte, .estiloPlumon (+12 more)

### Community 12 - "RubikViewModel"
Cohesion: 0.09
Nodes (11): .body, .esRecordDelUltimoResultado, sesiones, AvisoHistorialPractica, guardado, recuperado, RubikViewModel, .puedeEditarHistorial (+3 more)

### Community 13 - ".texto"
Cohesion: 0.08
Nodes (22): tintaPenalizacionArcade(), CuadriculaTiempos, .body, .columnas, .separacion, ListaTiemposView, .animacionOrden, DetalleSeleccionado (+14 more)

### Community 14 - ".body"
Cohesion: 0.11
Nodes (7): ImagenDiagramaCompartido, DiagramaTarjetaPlumon, cubo, imagen, DibujoDiagramaPlumon, .body, UIKit

### Community 15 - "PaletaPlano"
Cohesion: 0.09
Nodes (25): colorPlano(), .body, PaletaPlano, .acento, .amarillo, .borde, .bordeSuave, .capas (+17 more)

### Community 16 - "PlanoCronometro"
Cohesion: 0.13
Nodes (9): DialogoPlano, DigitosPlano, PlanoCronometro, .activo, .body, .encabezado, .p, .textoMezcla (+1 more)

### Community 17 - "SalasOnlineViewModel"
Cohesion: 0.12
Nodes (9): .estadisticas, ParticipanteSala, SalaOnline, SalasOnlineViewModel, .candidatosAnfitrion, Conexion, PeticionSiguienteRonda, .puedeIniciarSiguienteRonda (+1 more)

### Community 18 - "TicketCronometro"
Cohesion: 0.12
Nodes (11): DialogoTicket, DigitosTicket, .body, TicketCronometro, .activo, .body, .encabezado, .paleta (+3 more)

### Community 19 - "Alinear"
Cohesion: 0.06
Nodes (36): Alinear, canonicas, CANT_SIM, giros_triplet, Posicion, bloques, centros, esquinas (+28 more)

### Community 20 - "PaletaHorizonte"
Cohesion: 0.05
Nodes (44): .body, FondoTarjetaCompetencia, .body, .body, .body, EnvironmentValues, .horizonte, .body (+36 more)

### Community 21 - "TerminalContenedor"
Cohesion: 0.09
Nodes (12): Animation, .terminalResorte, .terminalResorteRapido, AnyTransition, .terminalElementoLista, DesplazamientoPestanaTerminal, .animatableData, TerminalContenedor (+4 more)

### Community 22 - "Tinta"
Cohesion: 0.15
Nodes (15): .body, .body, .body, .body, Tinta, amarillo, azul, cian (+7 more)

### Community 23 - "avg"
Cohesion: 0.16
Nodes (16): TiemposPBView, .body, .columnas, .pbMo3, calcularAvg(), calcularMo3(), desviacion(), mejorVentanaPB() (+8 more)

### Community 24 - "SuperficieCronometro"
Cohesion: 0.09
Nodes (17): .contenido, .textoCompleto, EtiquetaRecordCronometro, .body, FuenteSuperficieCronometro, SuperficieCronometro, .area, .body (+9 more)

### Community 25 - "Path"
Cohesion: 0.15
Nodes (5): MitadDiagonalTema, Path, PlumonTrazoMotor, SemillaPlumon, .body

### Community 26 - "GeneradoresNativos"
Cohesion: 0.16
Nodes (7): GeneradoresNativos, EstadoEsquinas, MapaEsquinas, Modelo, Punto, .coordenadas, .opuesto

### Community 27 - "U64"
Cohesion: 0.08
Nodes (26): Bloques, distancias, estados, giros, giros_forma, id_forma, ids, libre (+18 more)

### Community 28 - "TarjetaPlumon"
Cohesion: 0.08
Nodes (22): Color, MarcoDetallePlumon, ReglaTarjetaPlumon, TarjetaPlumon, .amarillo, .azul, .body, .cuadricula (+14 more)

### Community 29 - ".opcion"
Cohesion: 0.16
Nodes (9): IconoSalaDiario, .body, MenuCompetirView, .accion, .confirmacionTerminal, .estiloHorizonte, .estiloPlumon, .estiloRetro (+1 more)

### Community 30 - "GeneradorFto"
Cohesion: 0.16
Nodes (10): Esquinas, estados, giros, ids, Final, anillos, distancias, giros (+2 more)

### Community 31 - "IconoTerminal"
Cohesion: 0.05
Nodes (32): .body, Forma, IconoTerminal, ajustesSala, .ancho, arrowUpRight, back, chartBar (+24 more)

### Community 32 - "Miniatura"
Cohesion: 0.08
Nodes (20): SelectorDiseno, .body, .columnas, .cuadricula, Miniatura, arcade, clasico, diario (+12 more)

### Community 33 - "ExportarTiemposView"
Cohesion: 0.08
Nodes (14): DocumentoExportacion, .readableContentTypes, ExportarTiemposView, .body, .contenidoClasico, .contenidoDiario, .totalTiempos, FilaArchivoTerminal (+6 more)

### Community 34 - ".promedio"
Cohesion: 0.14
Nodes (21): .marcador, .resumen, .metricas, .folio, .resumen, .contenidoTerminal, EstiloVisual, MetricaView (+13 more)

### Community 35 - "DiarioCronometro"
Cohesion: 0.13
Nodes (11): DiarioCronometro, .activo, .body, .diagrama, .paleta, .recorteMezcla, .reglaOrnamento, .textoMezcla (+3 more)

### Community 36 - "HorizonteEstilo.swift"
Cohesion: 0.19
Nodes (16): .body, .body, BotonHorizonte, ConfirmacionHorizonte, .body, HorizonteEncabezado, HorizontePanel, .body (+8 more)

### Community 37 - "TarjetaRondaCompetencia"
Cohesion: 0.06
Nodes (39): BotonTarjetaCompetencia, .etiqueta, DistintivoCompetencia, .body, .color, .estiloHorizonte, .estiloRetro, MetricaCompetencia (+31 more)

### Community 38 - "EstadoMarcaPlumon"
Cohesion: 0.14
Nodes (13): .estadoFinal, EstadoMarcaPlumon, campeon, clasifica, eliminado, enCurso, finalista, noClasifica (+5 more)

### Community 39 - "PlumonEstadisticas"
Cohesion: 0.19
Nodes (11): PlumonEstadisticas, ItemPlumon, .promedios, .records, .resumen, .tiempos, VentanaPlumon, .id (+3 more)

### Community 40 - "rooms.test.mjs"
Cohesion: 0.07
Nodes (25): dependencies, jose@^6.3.0, devDependencies, @cloudflare/workers-types@5.20261202.1, typescript@7.0.2, wrangler@4.171.0, ws@8.23.1, name (+17 more)

### Community 41 - "CronometroView"
Cohesion: 0.22
Nodes (5): CronometroView, .avisoScramble, .diagramaTerminalDisponible, .mezcla, .tituloSesion

### Community 42 - ".pixel"
Cohesion: 0.10
Nodes (20): .encabezado, .body, BotonArcade, BrilloArcade, .body, .body, DivisorPelletsArcade, .body (+12 more)

### Community 43 - "CronometroCompetenciaView"
Cohesion: 0.09
Nodes (17): CronometroCompetenciaView, .body, Carga, .configuracion, .esFinal, .estiloHorizonte, .estiloPlumon, .estiloRetro (+9 more)

### Community 44 - "GeneradorFto"
Cohesion: 0.13
Nodes (17): Estado, aristas, centros_a, centros_b, esquinas, GeneradorFto, a, aristas (+9 more)

### Community 45 - "SwiftUI"
Cohesion: 0.09
Nodes (7): Charts, EstadisticasCronometroView, .body, .tiempos, FondoTarjetaTiempo, SwiftUI, InterruptorTicket

### Community 46 - "index.ts"
Cohesion: 0.05
Nodes (56): fetch(), AuthEnv, body(), failure(), handleAuth(), hmac(), randomCode(), randomToken() (+48 more)

### Community 47 - ".body"
Cohesion: 0.17
Nodes (29): .body, .body, ArcadePulsador, CabeceraArcade, .body, DialogoArcade, FondoArcade, .body (+21 more)

### Community 48 - "ContentView"
Cohesion: 0.11
Nodes (9): ContentView, .esquemaActivo, .esquemaManual, .sigueSistema, .temaEfectivo, CuvoTimer, .body, AparienciaDiseno (+1 more)

### Community 49 - ".generar"
Cohesion: 0.19
Nodes (6): Generadores6x6y7x7, Cubo, .longitud, seis, siete, Modelo

### Community 50 - "TarjetaPromedioClasica"
Cohesion: 0.14
Nodes (13): TarjetaPromedioClasica, .bloqueHero, .bloqueLista, .body, .bordeTarjeta, .cabecera, .colorAdvertencia, .colorMejor (+5 more)

### Community 51 - "PenalizacionTiempo"
Cohesion: 0.12
Nodes (15): DireccionOrden, ascendente, descendente, OrdenLista, OrdenSesiones, cantidad, categoria, fecha (+7 more)

### Community 52 - "tiempoCompactoCronometro"
Cohesion: 0.07
Nodes (23): .recientes, .contenidoSuperior, .recientes, TiemposRecientesCronometro, .fila, .ultimosTiempos, .recientes, convertirAHoras() (+15 more)

### Community 53 - "UIImage"
Cohesion: 0.08
Nodes (14): UIImage, LinkPresentation, DatosTiempoCompartido, ElementoImagenCompartida, EstiloTarjetaCompartir, clasico, horizonte, plumon (+6 more)

### Community 54 - "ConfiguracionCompetencia"
Cohesion: 0.13
Nodes (12): ConfiguracionCompetencia, .formato, .nombresRondas, FormatoCompetencia, ao5, .cantidadIntentos, mo3, PromedioCompetencia (+4 more)

### Community 55 - "EstiloDiario.swift"
Cohesion: 0.15
Nodes (15): .body, .contenidoDiario, SelloArcade, .contenidoDiario, BotonDiario, .body, DialogoDiario, .body (+7 more)

### Community 56 - "ArcadeEstadisticas"
Cohesion: 0.13
Nodes (11): .pantalla, ArcadeEstadisticas, .body, .tiempos, ArcadeMetrica, GraficoArcade, .body, PulsacionMetricaArcade (+3 more)

### Community 57 - "CuentaView.swift"
Cohesion: 0.25
Nodes (4): BotonCuentaEditorial, BotonCuentaStyle, CampoCuentaStyle, View

### Community 58 - "Forma"
Cohesion: 0.13
Nodes (13): Lector, actual, fin, Modelo, aristas, cercanos, esquinas, formas (+5 more)

### Community 59 - "ImportarTiemposView"
Cohesion: 0.10
Nodes (14): ImportarTiemposView, .alturaPanel, .body, .contenidoClasico, .sesionesNuevas, CryptoKit, FuenteImportacion, csTimer (+6 more)

### Community 60 - "View"
Cohesion: 0.18
Nodes (10): CuentaView, .botonCerrarSesion, .contenido, .estiloHorizonte, .estiloPlumon, .estiloRetro, .formularioNombre, .inicioSesion (+2 more)

### Community 61 - "CapturadorDiagrama"
Cohesion: 0.21
Nodes (6): CapturadorDiagrama, Estado, cargando, error, listo, .body

### Community 62 - "Corte"
Cohesion: 0.16
Nodes (13): .body, FormaBoleto, Corte, cabecera, esquinas, exportacion, lateral, recibo (+5 more)

### Community 63 - "TarjetaPromedioClasica"
Cohesion: 0.09
Nodes (26): FilasTarjetaDiario, DatosPromedioCompartido, .filasMarcadas, ExportadorTextoPromedio, extremosPromedio(), FilaPromedio, .id, FilaTarjetaCompartida (+18 more)

### Community 64 - "RetroAjustes"
Cohesion: 0.16
Nodes (9): InterruptorRetro, RetroAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, .temporizador, .texto (+1 more)

### Community 65 - "String"
Cohesion: 0.18
Nodes (11): ErrorRemoto, EstadoSalaRemoto, PaginaHistorialSala, ParticipanteRemoto, ResultadoHistorialSala, .id, RondaIniciada, SalaCreada (+3 more)

### Community 66 - "Busqueda"
Cohesion: 0.17
Nodes (10): Busqueda, camino, giroFinal, ordenCuadrado, segundaFase, rango(), resuelto(), Rotaciones (+2 more)

### Community 67 - "TrazadoProgresoDiario"
Cohesion: 0.39
Nodes (3): TrazadoProgresoDiario, .animatableData, .body

### Community 68 - "PanelOrden"
Cohesion: 0.18
Nodes (8): PanelOrden, .body, .fondo, Lista, sesiones, tiempos, .opciones, .texto

### Community 69 - "DetalleCompetenciaView"
Cohesion: 0.20
Nodes (14): corteEn(), DetalleCompetenciaView, .body, .detalleClasico, .detalleHorizonte, .detallePlumon, .detalleRetro, .fechaTexto (+6 more)

### Community 70 - "PlanoEstadisticas"
Cohesion: 0.12
Nodes (13): grafica(), .progreso, GraficoPlano, .body, MetricaPlano, PlanoEstadisticas, .categoria, .p (+5 more)

### Community 71 - "PaletaDiario"
Cohesion: 0.20
Nodes (13): .ornamento, .body, PaletaDiario, .borde, .fondo, .regla, .secundario, .superficie (+5 more)

### Community 72 - "HorizonteAjustes"
Cohesion: 0.10
Nodes (18): HorizonteAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, Panel, cuenta, exportar (+10 more)

### Community 73 - "Camino"
Cohesion: 0.13
Nodes (14): Camino, Atajo, ajuste, camino, cierre, fin, inicio, Reductor (+6 more)

### Community 74 - "ErrorLectura"
Cohesion: 0.17
Nodes (10): ImportadorTwistyTimer, ClaveSesion, ErrorLectura, .errorDescription, formato, .mensaje, nombreArchivo, LectorRespaldo (+2 more)

### Community 75 - ".font"
Cohesion: 0.10
Nodes (19): .contenidoTerminal, .body, EncabezadoHojaAjustesTerminal, .body, .body, .contenidoTerminal, .contenidoTerminal, .pantallaTerminal (+11 more)

### Community 77 - "Generador4x4"
Cohesion: 0.09
Nodes (23): Azar, Cancelacion, contexto, Cubo4, cuvo_444_generar(), Estado4, Generador4x4, cierres (+15 more)

### Community 78 - "informe.md"
Cohesion: 0.12
Nodes (11): Documentación de CuvoTimer, Ajustes y diagramas, Competencias simuladas, Compilar en Xcode, Funciones, Galería, Historial, estadísticas y sesiones, Primeros pasos (+3 more)

### Community 79 - "InicioProveedorCuenta"
Cohesion: 0.08
Nodes (5): InicioProveedorCuenta, AuthenticationServices, AparienciaSistemaSala, LectorAparienciaSistema, GoogleSignIn

### Community 81 - "TimerState"
Cohesion: 0.10
Nodes (8): TimerState, .enInspeccion, .estaCorriendo, Fase, inspeccion, reposo, resolucion, .intentoActivo

### Community 82 - "ContenedorSalaView"
Cohesion: 0.10
Nodes (21): contadorSolves(), DetalleJugadorSalaView, .bloqueMetricasPlumon, .body, .categoriaActual, .estiloHorizonte, .estiloPlumon, .estiloRetro (+13 more)

### Community 83 - "PlumonAjustes"
Cohesion: 0.11
Nodes (17): PlumonAjustes, .acerca, .apariencia, .body, .cuentaSeccion, .datos, Panel, cuenta (+9 more)

### Community 84 - "ConfiguracionCompetenciaView"
Cohesion: 0.11
Nodes (17): ConfiguracionCompetenciaView, .campos, .error, .estiloHorizonte, .estiloPlumon, .estiloRetro, .formato, .iniciarBoton (+9 more)

### Community 85 - "TarjetaHorizonte"
Cohesion: 0.15
Nodes (11): TarjetaHorizonte, .ancho, .body, Detalle, scramble, tiempos, .divisor, .paisaje (+3 more)

### Community 86 - "PlumonCronometro"
Cohesion: 0.18
Nodes (7): PlumonCronometro, .body, .corriendo, .esRecordPersonalActual, .intentoActivo, .recientes, .tiempos

### Community 87 - "PlanoContenedor"
Cohesion: 0.14
Nodes (9): .interfazOriginal, BarraPlano, .body, PlanoContenedor, .body, .pantalla, .transicion, PulsacionIconoBarraPlano (+1 more)

### Community 88 - "PaletaPlumon"
Cohesion: 0.11
Nodes (15): EnvironmentValues, .plumon, PaletaPlumon, .amarillo, .amarilloTexto, .azul, .fondo, .rojo (+7 more)

### Community 89 - "ErrorCuenta"
Cohesion: 0.29
Nodes (7): ErrorCuenta, almacenamiento, cancelado, configuracion, .errorDescription, respuesta, servidor

### Community 90 - "Serie"
Cohesion: 0.22
Nodes (7): puntos, GraficoTerminal, .body, Serie, .primero, .rango, .ultimo

### Community 91 - "SesionTimeView"
Cohesion: 0.10
Nodes (8): CategoriasView, SesionTimeView, .contenidoClasico, .contenidoEditorial, .seleccionada, FilaSesionPlano, FilaSesionTicket, .body

### Community 92 - "HorizonteEstadisticas"
Cohesion: 0.26
Nodes (8): HorizonteEstadisticas, ItemEditorial, .promedios, .records, .resumen, .tiempos, VentanaHorizonte, .id

### Community 93 - "CrearCategoriaView"
Cohesion: 0.21
Nodes (7): CrearCategoriaView, .body, .contenidoClasico, .puzzle, .textoCrearComo, EventoOption, PuzzleOption

### Community 94 - "CronometroSalaView"
Cohesion: 0.09
Nodes (24): CronometroSala, .scrambleListo, CronometroSalaView, .botonSiguienteRonda, .clasificacionArcade, .clasificacionTerminal, .controlesRonda, .estiloEditorial (+16 more)

### Community 95 - "TemporizadorSeccion"
Cohesion: 0.08
Nodes (17): AjustesDeslizador, .body, AjustesToggleFila, .body, AjustesVistaPreviaScramble, .body, AjustesVistaPreviaTimer, .body (+9 more)

### Community 96 - ".etiqueta"
Cohesion: 0.11
Nodes (32): .ajustesClasicos, .camposPlumon, .selectorCategoriaPlumon, .selectorRondasPlumon, .encabezado, .clasificacion, .encabezado, .topPuntos (+24 more)

### Community 97 - ".body"
Cohesion: 0.16
Nodes (10): .pantalla, DiarioEstadisticas, .body, .paleta, .tiempos, DiarioMetrica, EntradaDiario, GraficoProgresoDiario (+2 more)

### Community 98 - "SimuladorCompetencia"
Cohesion: 0.11
Nodes (8): .body, ArchivoCompetencias, SimuladorCompetencia, .activa, .guardando, .historial, .resultadoCronometro, .scrambleListo

### Community 100 - "CuvoTimer · Informe de uso y arquitectura"
Cohesion: 0.10
Nodes (21): Ajustes, Alcance y limitaciones actuales, Arquitectura y recorrido de una resolución, Categorías disponibles, Competencias simuladas, Compilación y mantenimiento, Comprobación de funcionamiento, Contenido (+13 more)

### Community 101 - "ButtonStyle"
Cohesion: 0.11
Nodes (16): IconoSalaArcade, CederAnfitrionSalaView, .body, AccionSalaPlano, CampoSala, IconoSalaPlano, invitacionSala(), SalasOnlineView (+8 more)

### Community 102 - "FuenteSelectorFila"
Cohesion: 0.36
Nodes (6): FuenteSelectorFila, .body, FuenteSelectorTerminal, FuenteSelectorView, .body, .filaFuenteTimer

### Community 103 - "VariantePlumon"
Cohesion: 0.11
Nodes (12): PaletaHorizonteKey, Color, PaletaPlumonKey, VariantePlumon, claro, .colorScheme, .icono, .id (+4 more)

### Community 104 - ".titulo"
Cohesion: 0.19
Nodes (12): .contenidoTicket, BotonTicket, CodigoBarrasTicket, .body, CorteSeccionTicket, .body, IconoSalaTicket, PerforacionTicket (+4 more)

### Community 105 - "FuenteScrambleAjuste"
Cohesion: 0.11
Nodes (19): FuenteScrambleAjuste, avenirCompacta, avenirNext, courierNew, courierNewNegrita, .especificacion, .esPredeterminado, helveticaNeue (+11 more)

### Community 106 - "ContenedorSalaView"
Cohesion: 0.12
Nodes (15): ContenedorSalaView, .barraRetro, .cronometro, .esquemaSala, .estiloHorizonte, .estiloPlumon, .estiloRetro, .horizonteSala (+7 more)

### Community 107 - "PestanaCuvoTimer"
Cohesion: 0.11
Nodes (14): PestanaCuvoTimer, ajustes, cronometro, estadisticas, tiempos, .iconoPlumon, .idAccesibilidadPlumon, .tituloPlumon (+6 more)

### Community 108 - "TicketEstadisticas"
Cohesion: 0.17
Nodes (10): .pantalla, GraficoTicket, MetricaTicket, SelloGomaTicket, .body, TicketEstadisticas, .body, .paleta (+2 more)

### Community 109 - ".body"
Cohesion: 0.20
Nodes (7): tintaPenalizacionDiario(), PanelTarjetaDiario, TarjetaCompartirDiario, .body, .etiqueta, .body, .contenidoDiario

### Community 111 - "ErrorLectura"
Cohesion: 0.15
Nodes (10): ImportadorCSTimer, ErrorLectura, .errorDescription, formato, .mensaje, sesion, Metadatos, Opciones (+2 more)

### Community 112 - "ImagenScrambleView"
Cohesion: 0.27
Nodes (8): .diagramaEditorial, .diagrama, .diagramaTerminal, DiagramaSegunSolicitud, ImagenScrambleView, .body, .colorBordeDiagrama, SolicitudDiagrama

### Community 113 - "Estado"
Cohesion: 0.21
Nodes (5): Generador3x3, Busqueda, Estado, Modelo, Rotacion

### Community 114 - "RetroEstadisticas"
Cohesion: 0.29
Nodes (7): RetroEstadisticas, .promedios, .records, .resumen, .tiempos, VentanaRetro, .id

### Community 115 - "HistorialCompetenciasView"
Cohesion: 0.12
Nodes (19): colorEstado(), colorEstadoHorizonte(), colorEstadoRetro(), DialogoHistorialTerminal, .body, estadoTexto(), HistorialCompetenciasView, .body (+11 more)

### Community 116 - "CompetenciasView"
Cohesion: 0.14
Nodes (9): CompetenciasView, .estiloHorizonte, .estiloPlumon, .estiloRetro, .fondo, .mostrarTarjeta, .rondaPendiente, .tarjeta (+1 more)

### Community 117 - "FuenteTimerAjuste"
Cohesion: 0.11
Nodes (19): FuenteTimerAjuste, avenirCondensed, avenirNext, avenirNextMedia, dinAlternate, dinCondensed, .especificacion, .esPredeterminado (+11 more)

### Community 118 - "PaletaRetro"
Cohesion: 0.09
Nodes (23): .pieBranding, .firma, LogoCuvoTimerSlot, .body, .pieBranding, TarjetaCompartirRetro, .bannerTiempo, .body (+15 more)

### Community 119 - "TramaDiario"
Cohesion: 0.15
Nodes (6): .contenidoDiario, AzarPapelDiario, .body, .body, TramaDiario, .body

### Community 120 - "Codable"
Cohesion: 0.18
Nodes (11): Estado, inspeccionando, listo, .orden, resolviendo, terminado, Rol, anfitrion (+3 more)

### Community 121 - "EstadisticasView"
Cohesion: 0.09
Nodes (19): .body, EncabezadoBloqueEstadistico, .body, EstiloBloqueTema, .borde, .gradiente, FondoBloqueEstadistico, .body (+11 more)

### Community 122 - "PaletaTicket"
Cohesion: 0.14
Nodes (22): .body, .body, PaletaTicket, .acento, .borde, .fondo, .hero, .secundario (+14 more)

### Community 124 - "ArcadeContenedor"
Cohesion: 0.21
Nodes (4): ArcadeContenedor, .barra, .body, IconoDockArcade

### Community 125 - "RetroCronometro"
Cohesion: 0.25
Nodes (6): RetroCronometro, .body, .corriendo, .intentoActivo, .textoScramble, .tiempos

### Community 126 - "AvisoCompetencia"
Cohesion: 0.50
Nodes (4): AvisoCompetencia, activa, guardado, recuperado

### Community 127 - "HorizonteCronometro"
Cohesion: 0.18
Nodes (6): HorizonteCronometro, .body, .corriendo, .intentoActivo, .textoScramble, .tiempos

### Community 128 - "EstadoPegatinasScramble"
Cohesion: 0.20
Nodes (3): EstadoPegatinasScramble, Generadores5x5Megaminx, Modelo

### Community 129 - "TarjetaCompartirTicket"
Cohesion: 0.20
Nodes (5): RecortePNGTicket, TarjetaCompartirTicket, .body, .cabecera, .insignia

### Community 130 - "MezclaCronometroDesplazable"
Cohesion: 0.18
Nodes (7): .mezcla, AlturaMezclaCronometro, .mezclaVisible, MezclaCronometroDesplazable, .body, .tarjetaScramble, .mezcla

### Community 131 - "buscarAtajo"
Cohesion: 0.31
Nodes (10): acortar(), agregar(), Atajo, fin, inicio, reemplazo, buscarAtajo(), Camino (+2 more)

### Community 132 - "PenalizacionTiempo"
Cohesion: 0.14
Nodes (7): PenalizacionTiempo, dnf, .id, masDos, ninguna, .titulo, Sesion

### Community 133 - "AjustesInicioCronometro"
Cohesion: 0.15
Nodes (15): AjustesInicioCronometro, .esperaConfigurada, .tamanoTimerConfigurado, .superficie, .instrumento, .tamanoScrambleAjustado, .temporizador, .instrumento (+7 more)

### Community 134 - "TamanoScramble"
Cohesion: 0.10
Nodes (18): AjustesAviso, AjustesInformacionApp, .version, EspecificacionFuente, .nombrePostScript, postScript, .postScriptDisponible, sistema (+10 more)

### Community 135 - "AjustesSalaView"
Cohesion: 0.10
Nodes (18): AjustesSalaView, .body, .estiloHorizonte, .estiloPlumon, .estiloRetro, .texto, ConfirmacionSalidaSalaDiario, .body (+10 more)

### Community 136 - "Forma"
Cohesion: 0.20
Nodes (10): Forma, cima, corte, distancia, fondo, giros, paridad, Giro (+2 more)

### Community 137 - "GlifoTerminal"
Cohesion: 0.09
Nodes (24): .secciones, SeccionAjustes, AjustesFilaValor, .body, IdiomaSelectorPlano, IdiomaSelectorTerminal, IdiomaSelectorView, .body (+16 more)

### Community 138 - ".font"
Cohesion: 0.22
Nodes (6): .cabecera, FuenteDiario, cursiva, negrita, regular, .body

### Community 139 - "BotonCompetencia"
Cohesion: 0.22
Nodes (6): BotonCompetencia, .body, BotonReiniciarCompetencia, .confirmacionDiario, .body, .encabezado

### Community 140 - "TarjetaCompartirClasica"
Cohesion: 0.12
Nodes (16): .paletaBloques, .acentoSecundario, .acentoTerciario, TarjetaCompartirClasica, .acentoSecundario, .acentoTerciario, .bloqueScramble, .bloqueTiempo (+8 more)

### Community 142 - "Find Skills"
Cohesion: 0.14
Nodes (13): Common Skill Categories, Find Skills, How to Help Users Find Skills, Step 1: Understand What They Need, Step 2: Check the Leaderboard First, Step 3: Search for Skills, Step 4: Verify Quality Before Recommending, Step 5: Present Options to the User (+5 more)

### Community 143 - "ButtonStyle"
Cohesion: 0.39
Nodes (3): BotonRectangularArcade, AccionRondaPlano, EstiloAccionRonda

### Community 144 - "FTOCore.cpp"
Cohesion: 0.08
Nodes (26): acortar(), aplicar(), Atajo, fin, inicio, pasos, Azar, buscarAtajo() (+18 more)

### Community 145 - "Cancelacion"
Cohesion: 0.40
Nodes (4): Cancelacion, cancelado, contexto, visitas

### Community 146 - "Tiempo"
Cohesion: 0.06
Nodes (41): .cantidadDNF, .mejorTiempo, .peorTiempo, Tiempo, .esDNFDeInspeccion, .penalizacion, .segundosValidos, TiemposActualesView (+33 more)

### Community 147 - "Estado"
Cohesion: 0.17
Nodes (18): aplicar(), Azar, cortable(), cuvo_sq1_generar(), demasiadoFacil(), Estado, cima, fondo (+10 more)

### Community 148 - "IdiomaAjuste"
Cohesion: 0.10
Nodes (14): AjustesView, .filaCuentaTerminal, View, IdiomaAjuste, chinoSimplificado, chinoTradicional, english, espanol (+6 more)

### Community 149 - "Ruta"
Cohesion: 0.67
Nodes (3): Ruta, longitud, pasos

### Community 150 - "IconoPuzzle"
Cohesion: 0.25
Nodes (4): IconoPuzzle, .body, .cabecera, .cabecera

### Community 151 - "Tinta"
Cohesion: 0.25
Nodes (8): Tinta, bermellon, ciruela, cobalto, esmeralda, ocre, petroleo, terracota

### Community 152 - "PanelRetro"
Cohesion: 0.18
Nodes (10): .body, .encabezado, ConfirmacionRetro, .body, IconoBotonRetro, .body, PanelRetro, .body (+2 more)

### Community 154 - "CodingKeys"
Cohesion: 0.29
Nodes (7): CodingKeys, categoria, fecha, id, penalizacionGuardada, scramble, tiempo

### Community 156 - "Salas locales"
Cohesion: 0.33
Nodes (5): Cuentas con Apple y Google, Entorno de prueba para iPhone físico, Inicio de sesión local heredado, Recuperación de cuenta, Salas locales

### Community 157 - "BloqueTema"
Cohesion: 0.33
Nodes (5): BloqueTema, progreso, promedios, records, resumen

### Community 158 - "PlumonContenedor"
Cohesion: 0.19
Nodes (7): .barraPlumon, CirculoPestanaPlumon, .body, PlumonContenedor, .barraPlumon, .body, .paleta

### Community 159 - ".titulo"
Cohesion: 0.09
Nodes (24): .body, .contenidoPlano, .body, CoreText, .contenidoPlano, BotonPlano, .body, ChaflanPlano (+16 more)

### Community 160 - "TonoHorizonte"
Cohesion: 0.12
Nodes (16): HorizonteListaPromedio, .body, .encabezado, .esAo, .valorPromedio, HorizonteEtiquetaSeccion, .body, HorizonteFranjaHorizonte (+8 more)

### Community 161 - "Guía de uso"
Cohesion: 0.33
Nodes (6): Cronómetro, Estadísticas, Guía de uso, Inspección y tiempo oculto, Sesiones, Tiempos

### Community 162 - "Estilo"
Cohesion: 0.50
Nodes (4): Estilo, destructivo, primario, secundario

### Community 163 - "ScrambleEngineError"
Cohesion: 0.13
Nodes (15): Puzzle, cincoPorCinco, cincoPorCincoCiegas, cuatroPorCuatro, cuatroPorCuatroCiegas, dosPorDos, fto, megaminx (+7 more)

### Community 164 - "compilerOptions"
Cohesion: 0.20
Nodes (9): compilerOptions, module, moduleResolution, noEmit, skipLibCheck, strict, target, types (+1 more)

### Community 169 - "ArchivoHistorial"
Cohesion: 0.18
Nodes (6): ArchivoHistorial, EstadoCargaHistorial, cargando, error, listo, pendiente

### Community 170 - "ErrorLectura"
Cohesion: 0.22
Nodes (7): ErrorExportacion, datosFueraDeRango, .errorDescription, ErrorLectura, demasiadoGrande, .errorDescription, .mensaje

### Community 172 - "PlumonDetalleTiempo"
Cohesion: 0.11
Nodes (14): .pantalla, .body, PlumonDetalleTiempo, .body, .categoriaActual, .colorHero, .colorSubrayadoFirma, .esMejor (+6 more)

### Community 174 - "HorizonteDetalleTiempo"
Cohesion: 0.17
Nodes (8): .body, HorizonteDetalleTiempo, .body, .categoriaActual, .tiempo, HorizonteFilaTiempo, .colorTiempo, HorizonteTiempos

### Community 175 - "MezclasCiegasCore.cpp"
Cohesion: 0.05
Nodes (30): cubo(), cuvo_bld_ajuste3(), cuvo_bld_formatear(), formatear(), Giro, Giro4, ancho, capa (+22 more)

### Community 183 - "ScrambleService"
Cohesion: 0.16
Nodes (7): .menuCategoriasTerminal, ScrambleEngine, EstadoScramble, error, listo, preparando, ScrambleService

### Community 184 - "ErrorSala"
Cohesion: 0.25
Nodes (7): ErrorSala, codigoInvalido, configuracion, nombreInvalido, respuesta, rondaCerrada, salaNoEncontrada

### Community 187 - "TemaSelectorView"
Cohesion: 0.09
Nodes (19): MitadDiagonalHorizonte, TemaSelectorView, .acentoSelector, .body, .columnas, .detentes, .fondoSelector, .temaSeleccionado (+11 more)

### Community 190 - "DiarioContenedor"
Cohesion: 0.15
Nodes (8): .transicion, DesplazamientoDiario, .animatableData, DiarioContenedor, .barra, .body, .transicion, PestanaDiarioBoton

### Community 192 - "PaletaArcade"
Cohesion: 0.13
Nodes (18): PaletaArcade, .acento, .borde, .fondo, .profunda, .secundario, .sombra, .superficie (+10 more)

### Community 196 - ".scramble"
Cohesion: 0.10
Nodes (7): Generador4x4, GeneradorFTO, GeneradorSquareOne, ScrambleEngineError, .errorDescription, generacion, recursosNoEncontrados

### Community 199 - "RetroEstilo.swift"
Cohesion: 0.13
Nodes (14): .bloqueScramble, .body, AparienciaRetro, CajaRetro, Color, EncabezadoRetro, .body, .textoTitulo (+6 more)

### Community 201 - "Modo"
Cohesion: 0.17
Nodes (7): Color, Modo, completo, encabezado, miniatura, sutil, SuperficieHorizonteModifier

### Community 223 - "TicketContenedor"
Cohesion: 0.15
Nodes (8): .barraEditorial, .interfazDiseno, HorizonteContenedor, .paleta, DockTicket, TicketContenedor, .body, .transicion

### Community 227 - "build-3x3-tables.py"
Cohesion: 0.11
Nodes (8): empaquetar(), main(), palabras(), empaquetar(), main(), empaquetar(), main(), palabras()

### Community 230 - "PaletaTerminal"
Cohesion: 0.07
Nodes (34): .barraTerminal, TiempoDetalleView, .body, .contenidoArcade, .contenidoClasico, .contenidoTerminal, .contenidoTicket, Edicion (+26 more)

### Community 236 - ".body"
Cohesion: 0.33
Nodes (4): RetroNuevaSesion, .body, RetroSesiones, .body

### Community 242 - "Panel"
Cohesion: 0.25
Nodes (8): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar

### Community 243 - "CodingKeys"
Cohesion: 0.06
Nodes (30): CodingKeys, categoria, CodingKeys, estado, id, mediaEnMilisegundos, milisegundos, nombre (+22 more)

### Community 246 - ".detalleHorizonte"
Cohesion: 0.28
Nodes (3): HorizonteNuevaSesion, .body, HorizonteSesiones

### Community 247 - "ArcadeCronometro"
Cohesion: 0.11
Nodes (9): ArcadeCronometro, .activo, .body, .esquinas, .paleta, .textoMezcla, .tiempos, ArcadeDigitos (+1 more)

### Community 249 - "AjustesTarjetaTema"
Cohesion: 0.40
Nodes (3): AjustesTarjetaTema, .body, .superficieMiniatura

## Knowledge Gaps
- **941 isolated node(s):** `.consulta`, `.id`, `.animatableData`, `.estiloHorizonte`, `.estiloPlumon` (+936 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1537 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **11 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TemaApp` connect `TemaApp` to `EstiloTerminal.swift`, `AjustesSalaView`, `GlifoTerminal`, `BotonCompetencia`, `TarjetaCompartirClasica`, `PaletaPlano`, `PaletaHorizonte`, `GeneradoresNativos`, `.opcion`, `TarjetaRondaCompetencia`, `.pixel`, `ContentView`, `TarjetaPromedioClasica`, `PenalizacionTiempo`, `tiempoCompactoCronometro`, `UIImage`, `TemaSelectorView`, `PaletaArcade`, `String`, `RetroAjustes`, `PaletaDiario`, `HorizonteAjustes`, `.font`, `PlumonAjustes`, `PlanoContenedor`, `CronometroSalaView`, `PaletaTerminal`, `ContenedorSalaView`, `PaletaRetro`, `AjustesTarjetaTema`, `PaletaTicket`?**
  _High betweenness centrality (0.086) - this node is a cross-community bridge._
- **Are the 31 inferred relationships involving `Tiempo` (e.g. with `.recientes` and `.body`) actually correct?**
  _`Tiempo` has 31 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.consulta`, `.id`, `.animatableData` to the rest of the system?**
  _941 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `EstiloTerminal.swift` be split into smaller, more focused modules?**
  _Cohesion score 0.0859538784067086 - nodes in this community are weakly interconnected._
- **Why does `GlifoTerminal` connect `GlifoTerminal` to `EstiloTerminal.swift`, `AjustesSalaView`, `IdiomaAjuste`, `Tinta`, `.opcion`, `.titulo`, `Miniatura`, `ExportarTiemposView`, `.promedio`, `IconoTerminal`, `.pixel`, `.body`, `PenalizacionTiempo`, `ImportarTiemposView`, `View`, `DiarioContenedor`, `Corte`, `String`, `.font`, `ContenedorSalaView`, `PlanoContenedor`, `ButtonStyle`, `PaletaTerminal`, `.body`, `HistorialCompetenciasView`, `TramaDiario`, `PaletaTicket`, `ArcadeContenedor`?**
  _High betweenness centrality (0.069) - this node is a cross-community bridge._
- **Are the 26 inferred relationships involving `TemaApp` (e.g. with `.body` and `.body`) actually correct?**
  _`TemaApp` has 26 INFERRED edges - model-reasoned connections that need verification._
- **Should `PlumonCajaForma` be split into smaller, more focused modules?**
  _Cohesion score 0.0904283447911158 - nodes in this community are weakly interconnected._