# Graph Report - rubik-timer-swift  (2026-12-18)

## Corpus Check
- 197 files · ~197,899 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 30 file(s) not represented in the graph (top: .ttf 11, .jsonc 6, .bin 5)

## Summary
- 4529 nodes · 11660 edges · 211 communities (183 shown, 28 thin omitted)
- Extraction: 82% EXTRACTED · 18% INFERRED · 0% AMBIGUOUS · INFERRED: 2047 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `ac1f50f2`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- informe.md
- PlumonEstadisticas
- .body
- ImportarTiemposView
- puntos
- TemaApp
- Int
- View
- Tiempo
- EstiloTerminal.swift
- MezclasCiegasCore.cpp
- HorizonteDetalleTiempo
- RubikViewModel
- TimerAreaView
- PlumonTrazos.swift
- PaletaPlano
- FilaSesionPlano
- TipoPromedioEstadistico
- .font
- Alinear
- PaletaHorizonte
- ServicioCuenta
- provider-auth.ts
- avg
- SuperficieCronometro
- Path
- GeneradoresNativos
- Bloques
- TarjetaPlumon
- .opcion
- GeneradorFto
- IconoTerminal
- TarjetaPromedioClasica
- ExportarTiemposView
- EstadoMarcaPlumon
- EstadoCargaHistorial
- HorizonteEstilo.swift
- TarjetaResumenCompetencia
- PanelOrden
- ListaTiemposView
- rooms.test.mjs
- ScrambleEngineError
- PaletaArcade
- CronometroCompetenciaView
- TimerState
- CuentaView.swift
- index.ts
- .titulo
- RetroEstilo.swift
- .generar
- HistorialCompetenciasView
- DiarioContenedor
- .titulo
- AjustesView
- SwiftUI
- PaletaDiario
- AnchoPestanaTerminal
- EstiloDiario.swift
- Forma
- CuadriculaTiempos
- PaletaTicket
- ImagenScrambleView
- Miniatura
- TarjetaPromedioRetro
- RetroAjustes
- Identifiable
- ArcadeCronometro
- CompetenciaSimulada
- Codable
- PlanoCronometro
- FormatoCompetencia
- ErrorCuenta
- HorizonteAjustes
- TarjetaHorizonte
- ErrorLectura
- AlturaPromediosTerminal
- TrazadoProgresoDiario
- Generador4x4
- CuvoTimer · Informe de uso y arquitectura
- Item
- HorizonteCronometro
- TamanoScramble
- LlaveroCuenta
- PlumonAjustes
- ConfiguracionCompetenciaView
- String
- PlumonCronometro
- handleAuth
- PaletaPlumon
- TiempoDetalleView
- AjustesTarjetaTema
- Room
- HorizonteEstadisticas
- CrearCategoriaView
- CronometroSalaView
- TemporizadorSeccion
- .etiqueta
- ArcadeContenedor
- RetroDetalleTiempo
- ViewModifier
- LectorAparienciaSistema
- ExportadorTiempos
- FuenteSelectorFila
- IconoBotonRetro
- TicketCronometro
- FuenteScrambleAjuste
- .esperaValida
- PestanaCuvoTimer
- PlanoEstadisticas
- ViewModifier
- ErrorLectura
- PlanoContenedor
- Estado
- RetroEstadisticas
- TamanoScramble
- DiarioCronometro
- FuenteTimerAjuste
- PaletaRetro
- DisenoApp
- TerminalContenedor
- tiempoCompactoCronometro
- InicioProveedorCuenta
- SalasOnlineView
- CronometroView
- .body
- SalasOnlineViewModel
- DetalleCompetenciaView
- EstadoPegatinasScramble
- CompetenciasView
- GeneradorFto
- TarjetaCompartirPlano
- Corte
- ImagenDiagramaCompartido
- UIKit
- AjustesSalaView
- View
- IdiomaAjuste
- ImagenScrambleView
- EstiloTerminal.swift
- TarjetaCompartirClasica
- DiagramaTarjetaPlumon
- Find Skills
- ReglaTarjetaPlumon
- FTOCore.cpp
- AjustesSalaView.swift
- .promedio
- SquareOneCore.cpp
- .clasificacionArcade
- .font
- Panel
- PlumonContenedor
- TarjetaCompartirTerminal
- AjustesView
- .texto
- CodingKeys
- ArchivoCompetencias
- Fase
- AjustesInicioCronometro
- TonoHorizonte
- ArchivoHistorial
- ErrorLectura
- compilerOptions
- InterruptorTerminal
- FuenteSuperficieCronometro
- CronometroSala
- EstadisticasView
- ContentView
- IconoPuzzle
- TicketContenedor
- PlumonDetalleTiempo
- ContentView
- SimuladorCompetencia
- TerminalFuente
- .mezcla
- Panel
- ButtonStyle
- TicketEstadisticas
- Panel
- Tinta
- ScrambleService
- ErrorSala
- .arco
- Salas locales
- VarianteHorizonte
- FormaBoleto
- PlumonTrazoMotor
- AvisoCompetencia
- .grano
- Guía de uso
- Modo
- Galería
- Animation
- .scramble
- Generación de scrambles y diagramas
- Compilación y mantenimiento
- AGENTS.md
- build-3x3-tables.py
- PaletaTerminal
- CodingKeys

## God Nodes (most connected - your core abstractions)
1. `Tiempo` - 166 edges
2. `TemaApp` - 125 edges
3. `RubikViewModel` - 119 edges
4. `SalasOnlineViewModel` - 79 edges
5. `DisenoApp` - 68 edges
6. `FuenteTimerAjuste` - 63 edges
7. `CompetenciaSimulada` - 61 edges
8. `PaletaArcade` - 59 edges
9. `CronometroSalaView` - 59 edges
10. `PaletaDiario` - 58 edges

## Surprising Connections (you probably didn't know these)
- `Modelo de datos y persistencia` --references--> `Tiempo`  [INFERRED]
  informe.md → CuvoTimer/ModeloTiempos.swift
- `Arquitectura y recorrido de una resolución` --references--> `RubikViewModel`  [INFERRED]
  informe.md → CuvoTimer/RubikAppViewModel.swift
- `.fondoTarjeta` --references--> `TemaApp`  [INFERRED]
  ListaTiempos/TarjetaCompartirTiempo.swift → Ajustes/TemaApp.swift
- `.bordeTarjeta` --references--> `TemaApp`  [INFERRED]
  ListaTiempos/TarjetaCompartirTiempo.swift → Ajustes/TemaApp.swift
- `.bloqueScramble` --references--> `TemaApp`  [INFERRED]
  ListaTiempos/TarjetaCompartirTiempo.swift → Ajustes/TemaApp.swift

## Import Cycles
- None detected.

## Communities (211 total, 28 thin omitted)

### Community 0 - "informe.md"
Cohesion: 0.20
Nodes (6): Documentación de CuvoTimer, Compilar en Xcode, Funciones, Primeros pasos, Tablas de los generadores locales, Avisos de fuentes incluidas

### Community 1 - "PlumonEstadisticas"
Cohesion: 0.19
Nodes (11): PlumonEstadisticas, ItemPlumon, .promedios, .records, .resumen, .tiempos, VentanaPlumon, .id (+3 more)

### Community 2 - ".body"
Cohesion: 0.43
Nodes (5): .body, InterruptorArcade, EstiloInterruptorSala, InterruptorDiario, InterruptorPlano

### Community 3 - "ImportarTiemposView"
Cohesion: 0.12
Nodes (13): ImportarTiemposView, .alturaPanel, .body, .contenidoClasico, .sesionesNuevas, CryptoKit, FuenteImportacion, csTimer (+5 more)

### Community 4 - "puntos"
Cohesion: 0.22
Nodes (7): puntos, GraficoTerminal, .body, Serie, .primero, .rango, .ultimo

### Community 5 - "TemaApp"
Cohesion: 0.03
Nodes (66): Color, .textoContraste, EnvironmentValues, .temaApp, TemaApp, arcadeClaro, arcadeOscuro, arena (+58 more)

### Community 6 - "Int"
Cohesion: 0.10
Nodes (30): aplicarGirosTernarios(), CuboDiagramaTerminal, DibujoCuboTarjetaTerminal, .body, DibujoCuboTerminal, DibujoFTOTerminal, DibujoMegaminxTerminal, Cara (+22 more)

### Community 7 - "View"
Cohesion: 0.14
Nodes (12): CuentaView, .body, .botonCerrarSesion, .contenido, .estiloHorizonte, .estiloPlumon, .estiloRetro, .formularioNombre (+4 more)

### Community 8 - "Tiempo"
Cohesion: 0.07
Nodes (33): DireccionOrden, ascendente, descendente, OrdenLista, OrdenSesiones, cantidad, categoria, fecha (+25 more)

### Community 9 - "EstiloTerminal.swift"
Cohesion: 0.19
Nodes (17): .contenidoTerminal, .contenidoTerminal, BotonPestanaTerminal, BotonTerminal, .body, cambiarPantallaTerminal(), CeldaSelectorTerminal, .body (+9 more)

### Community 10 - "MezclasCiegasCore.cpp"
Cohesion: 0.06
Nodes (33): Camino, cubo(), cuvo_bld_ajuste3(), cuvo_bld_formatear(), formatear(), Giro, Giro4, ancho (+25 more)

### Community 11 - "HorizonteDetalleTiempo"
Cohesion: 0.10
Nodes (14): .body, HorizonteTipografia, InsigniaPenalizacionHorizonte, .body, HorizonteDetalleTiempo, .body, .categoriaActual, .encabezado (+6 more)

### Community 12 - "RubikViewModel"
Cohesion: 0.07
Nodes (11): .totalTiempos, .body, sesiones, AvisoHistorialPractica, guardado, recuperado, RubikViewModel, .puedeEditarHistorial (+3 more)

### Community 13 - "TimerAreaView"
Cohesion: 0.27
Nodes (4): EtiquetaRecordCronometro, .body, TimerAreaView, .body

### Community 14 - "PlumonTrazos.swift"
Cohesion: 0.12
Nodes (27): .body, .scramble, .contenido, .progreso, .body, BordePlumonModifier, BotonPlumon, EnvironmentValues (+19 more)

### Community 15 - "PaletaPlano"
Cohesion: 0.05
Nodes (49): .body, IdiomaSelectorPlano, .body, .contenidoDiario, .aparienciaPlano, .contenidoPlano, BotonDiario, .detallePlano (+41 more)

### Community 16 - "FilaSesionPlano"
Cohesion: 0.10
Nodes (11): .contenidoEditorial, .body, FilaSesionPlano, FilaTiempoPlano, .body, FilaSesionTicket, .body, FilaTiempoTicket (+3 more)

### Community 17 - "TipoPromedioEstadistico"
Cohesion: 0.10
Nodes (18): TiemposActualesView, .body, .columnas, calcularMo3Estadistico(), DetalleTiemposSheet, .body, .detalleArcade, .detalleDiario (+10 more)

### Community 18 - ".font"
Cohesion: 0.08
Nodes (23): EncabezadoHojaAjustesTerminal, .body, IdiomaSelectorTerminal, .body, .aparienciaTerminal, .body, EtiquetaArcade, .body (+15 more)

### Community 19 - "Alinear"
Cohesion: 0.07
Nodes (33): Alinear, canonicas, CANT_SIM, giros_triplet, Posicion, bloques, centros, esquinas (+25 more)

### Community 20 - "PaletaHorizonte"
Cohesion: 0.06
Nodes (36): EnvironmentValues, .horizonte, .body, HorizonteFondoPintura, .body, .body, .paletaActiva, .body (+28 more)

### Community 21 - "ServicioCuenta"
Cohesion: 0.14
Nodes (11): CuentaViewModel, DesafioProveedor, ProveedorCuenta, apple, google, ServicioCuenta, .baseURL, RespuestaError (+3 more)

### Community 22 - "provider-auth.ts"
Cohesion: 0.16
Nodes (18): fetch(), activeSession(), encoder, fail(), handleProviderAuth(), keys, nowSeconds(), parse() (+10 more)

### Community 23 - "avg"
Cohesion: 0.12
Nodes (21): TiemposPBView, .body, .columnas, .pbMo3, avg(), calcularAvg(), calcularMo3(), desviacion() (+13 more)

### Community 24 - "SuperficieCronometro"
Cohesion: 0.15
Nodes (9): SuperficieCronometro, .area, .body, .estiloEditorial, .gestoInicio, .inspeccionActivada, .lecturaCronometro, .puedeIniciar (+1 more)

### Community 25 - "Path"
Cohesion: 0.30
Nodes (3): Path, SemillaPlumon, .body

### Community 26 - "GeneradoresNativos"
Cohesion: 0.17
Nodes (7): GeneradoresNativos, EstadoEsquinas, MapaEsquinas, Modelo, Punto, .coordenadas, .opuesto

### Community 27 - "Bloques"
Cohesion: 0.07
Nodes (29): Bloques, distancias, estados, giros, giros_forma, id_forma, ids, libre (+21 more)

### Community 28 - "TarjetaPlumon"
Cohesion: 0.11
Nodes (19): TarjetaPlumon, .amarillo, .azul, .body, .cuadricula, .cuboPie, Detalle, scramble (+11 more)

### Community 29 - ".opcion"
Cohesion: 0.14
Nodes (11): BotonReiniciarCompetencia, IconoSalaDiario, .body, MenuCompetirView, .accion, .confirmacionDiario, .confirmacionTerminal, .estiloHorizonte (+3 more)

### Community 30 - "GeneradorFto"
Cohesion: 0.15
Nodes (10): Esquinas, estados, giros, ids, Final, anillos, distancias, giros (+2 more)

### Community 31 - "IconoTerminal"
Cohesion: 0.06
Nodes (31): .body, Forma, IconoTerminal, ajustesSala, .ancho, arrowUpRight, back, chartBar (+23 more)

### Community 32 - "TarjetaPromedioClasica"
Cohesion: 0.11
Nodes (17): .paletaBloques, TarjetaPromedioClasica, .acentoSecundario, .acentoTerciario, .bloqueHero, .bloqueLista, .body, .bordeTarjeta (+9 more)

### Community 33 - "ExportarTiemposView"
Cohesion: 0.11
Nodes (10): DocumentoExportacion, .readableContentTypes, ExportarTiemposView, .body, .contenidoClasico, .contenidoDiario, .contenidoTerminal, FilaArchivoTerminal (+2 more)

### Community 34 - "EstadoMarcaPlumon"
Cohesion: 0.13
Nodes (14): .estadoFinal, .distintivo, EstadoMarcaPlumon, campeon, clasifica, eliminado, enCurso, finalista (+6 more)

### Community 35 - "EstadoCargaHistorial"
Cohesion: 0.33
Nodes (5): EstadoCargaHistorial, cargando, error, listo, pendiente

### Community 36 - "HorizonteEstilo.swift"
Cohesion: 0.13
Nodes (20): .body, .body, .body, Color, ConfirmacionHorizonte, .body, HorizonteEncabezado, HorizonteEtiquetaSeccion (+12 more)

### Community 37 - "TarjetaResumenCompetencia"
Cohesion: 0.05
Nodes (48): BotonTarjetaCompetencia, .etiqueta, DistintivoCompetencia, .body, .color, .estiloHorizonte, .estiloRetro, FondoTarjetaCompetencia (+40 more)

### Community 38 - "PanelOrden"
Cohesion: 0.20
Nodes (8): PanelOrden, .body, .fondo, Lista, sesiones, tiempos, .opciones, .texto

### Community 39 - "ListaTiemposView"
Cohesion: 0.13
Nodes (14): .detalleClasico, ListaTiemposView, .animacionOrden, DetalleSeleccionado, .id, .lista, .listaDiario, .listaTerminal (+6 more)

### Community 40 - "rooms.test.mjs"
Cohesion: 0.05
Nodes (29): dependencies, jose@^6.3.0, devDependencies, @cloudflare/workers-types@5.20261202.1, typescript@7.0.2, wrangler@4.171.0, ws@8.23.1, name (+21 more)

### Community 41 - "ScrambleEngineError"
Cohesion: 0.09
Nodes (8): GeneradorCiegas, GeneradorPyraminx, Modelo, GeneradorSquareOne, ScrambleEngineError, .errorDescription, generacion, recursosNoEncontrados

### Community 42 - "PaletaArcade"
Cohesion: 0.06
Nodes (48): .pantalla, .body, ArcadeEstadisticas, .body, .resumen, .tiempos, ArcadeMetrica, .body (+40 more)

### Community 43 - "CronometroCompetenciaView"
Cohesion: 0.10
Nodes (18): CronometroCompetenciaView, Carga, .configuracion, .diagramaEditorial, .esFinal, .estiloHorizonte, .estiloPlumon, .estiloRetro (+10 more)

### Community 44 - "TimerState"
Cohesion: 0.19
Nodes (8): TimerState, .enInspeccion, .estaCorriendo, Fase, inspeccion, reposo, resolucion, .intentoActivo

### Community 45 - "CuentaView.swift"
Cohesion: 0.25
Nodes (4): BotonCuentaEditorial, BotonCuentaStyle, CampoCuentaStyle, View

### Community 46 - "index.ts"
Cohesion: 0.10
Nodes (28): awardRound(), categories, DnfReason, emptyStats(), Env, fetch(), hasHistory(), hashToken() (+20 more)

### Community 47 - ".titulo"
Cohesion: 0.17
Nodes (31): .body, .pantalla, ArcadePulsador, CabeceraArcade, .body, DialogoArcade, FondoArcade, .body (+23 more)

### Community 48 - "RetroEstilo.swift"
Cohesion: 0.12
Nodes (15): .bloqueScramble, .body, AparienciaRetro, CajaRetro, Color, EncabezadoRetro, .body, .textoTitulo (+7 more)

### Community 49 - ".generar"
Cohesion: 0.21
Nodes (6): Generadores6x6y7x7, Cubo, .longitud, seis, siete, Modelo

### Community 50 - "HistorialCompetenciasView"
Cohesion: 0.13
Nodes (16): colorEstado(), colorEstadoHorizonte(), colorEstadoRetro(), estadoTexto(), HistorialCompetenciasView, .body, .estiloRetro, .listaClasica (+8 more)

### Community 51 - "DiarioContenedor"
Cohesion: 0.13
Nodes (9): .transicion, DesplazamientoDiario, .animatableData, DiarioContenedor, .barra, .body, .pantalla, .transicion (+1 more)

### Community 52 - ".titulo"
Cohesion: 0.23
Nodes (13): .aparienciaTicket, .contenidoTicket, .contenidoTicket, BotonTicket, CorteSeccionTicket, .body, PerforacionTicket, .body (+5 more)

### Community 53 - "AjustesView"
Cohesion: 0.14
Nodes (7): .secciones, SeccionAjustes, View, AcercaDeSeccion, .body, DatosSeccion, .body

### Community 54 - "SwiftUI"
Cohesion: 0.07
Nodes (21): Charts, .body, BloqueTema, progreso, promedios, records, resumen, EncabezadoBloqueEstadistico (+13 more)

### Community 55 - "PaletaDiario"
Cohesion: 0.14
Nodes (20): .acento, .body, .body, PaletaDiario, .borde, .fondo, .regla, .secundario (+12 more)

### Community 57 - "EstiloDiario.swift"
Cohesion: 0.12
Nodes (16): .body, .cabecera, .textoMezcla, .body, DialogoDiario, .body, FuenteDiario, cursiva (+8 more)

### Community 58 - "Forma"
Cohesion: 0.08
Nodes (23): Forma, cima, corte, distancia, fondo, giros, paridad, Giro (+15 more)

### Community 59 - "CuadriculaTiempos"
Cohesion: 0.11
Nodes (9): .body, CuadriculaTiempos, .body, .columnas, .separacion, FondoTarjetaTiempo, VistaHistorialTiempo, .cabeceraDiario (+1 more)

### Community 60 - "PaletaTicket"
Cohesion: 0.14
Nodes (22): .body, .body, PaletaTicket, .acento, .borde, .fondo, .hero, .secundario (+14 more)

### Community 61 - "ImagenScrambleView"
Cohesion: 0.21
Nodes (6): CapturadorDiagrama, Estado, cargando, error, listo, .body

### Community 62 - "Miniatura"
Cohesion: 0.09
Nodes (18): SelectorDiseno, .columnas, .cuadricula, Miniatura, arcade, clasico, diario, .diseno (+10 more)

### Community 63 - "TarjetaPromedioRetro"
Cohesion: 0.09
Nodes (25): DatosPromedioCompartido, .filasMarcadas, FilaPromedio, .id, GeneradorImagenPromedio, ModoCompartirPromedio, imagen, texto (+17 more)

### Community 64 - "RetroAjustes"
Cohesion: 0.14
Nodes (11): InterruptorRetro, RetroAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, .temporizador, .texto (+3 more)

### Community 65 - "Identifiable"
Cohesion: 0.14
Nodes (19): ErrorRemoto, EstadoSalaRemoto, JugadorRonda, PaginaHistorialSala, ParticipanteRemoto, ParticipanteSala, ResultadoHistorialSala, .explicacionDNF (+11 more)

### Community 66 - "ArcadeCronometro"
Cohesion: 0.11
Nodes (10): ArcadeCronometro, .activo, .body, .encabezado, .esquinas, .marcador, .paleta, .textoMezcla (+2 more)

### Community 67 - "CompetenciaSimulada"
Cohesion: 0.09
Nodes (22): CompetenciaSimulada, .cantidadDNF, .esValida, .mejorPromedio, .mejorTiempo, .metaUltimoIntento, .peorTiempo, .resultado (+14 more)

### Community 68 - "Codable"
Cohesion: 0.14
Nodes (14): Estado, inspeccionando, listo, .orden, resolviendo, terminado, Rol, anfitrion (+6 more)

### Community 69 - "PlanoCronometro"
Cohesion: 0.12
Nodes (10): DialogoPlano, DigitosPlano, .body, PlanoCronometro, .activo, .body, .encabezado, .p (+2 more)

### Community 70 - "FormatoCompetencia"
Cohesion: 0.14
Nodes (11): FormatoCompetencia, ao5, .cantidadIntentos, mo3, PromedioCompetencia, .centesimas, dnf, pendiente (+3 more)

### Community 71 - "ErrorCuenta"
Cohesion: 0.29
Nodes (7): ErrorCuenta, almacenamiento, cancelado, configuracion, .errorDescription, respuesta, servidor

### Community 72 - "HorizonteAjustes"
Cohesion: 0.15
Nodes (11): HorizonteAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, .temporizador, .texto, HorizonteSeccion (+3 more)

### Community 73 - "TarjetaHorizonte"
Cohesion: 0.08
Nodes (18): CifrasTarjetaArcade, .body, FilasPNGArcade, FilasTarjetaDiario, .body, FilaTarjetaCompartida, .body, TarjetaHorizonte (+10 more)

### Community 74 - "ErrorLectura"
Cohesion: 0.19
Nodes (9): ImportadorTwistyTimer, ClaveSesion, ErrorLectura, .errorDescription, formato, .mensaje, nombreArchivo, LectorRespaldo (+1 more)

### Community 76 - "TrazadoProgresoDiario"
Cohesion: 0.23
Nodes (6): GraficoProgresoDiario, .body, DatosGraficoDiario, TrazadoProgresoDiario, .animatableData, .body

### Community 77 - "Generador4x4"
Cohesion: 0.07
Nodes (29): Azar, Cancelacion, contexto, Cubo4, cuvo_444_generar(), Estado4, Generador4x4, Atajo (+21 more)

### Community 78 - "CuvoTimer · Informe de uso y arquitectura"
Cohesion: 0.18
Nodes (11): Ajustes, Alcance y limitaciones actuales, Competencias simuladas, Contenido, Cuenta y salas privadas, CuvoTimer · Informe de uso y arquitectura, Diseños Clásico y Retro, Formato de una resolución individual (+3 more)

### Community 79 - "Item"
Cohesion: 0.17
Nodes (8): EntradaPanelEstadisticoTerminal, Item, .id, GraficoTicket, .body, TrazoTicket, .animatableData, .body

### Community 80 - "HorizonteCronometro"
Cohesion: 0.18
Nodes (7): HorizonteCronometro, .body, .corriendo, .intentoActivo, .recientes, .resumen, .tiempos

### Community 81 - "TamanoScramble"
Cohesion: 0.16
Nodes (8): EspecificacionFuente, .nombrePostScript, postScript, .postScriptDisponible, sistema, FuenteAjuste, .id, .nombreTerminal

### Community 82 - "LlaveroCuenta"
Cohesion: 0.25
Nodes (3): LlaveroCuenta, .consulta, IntentoVivo

### Community 83 - "PlumonAjustes"
Cohesion: 0.11
Nodes (11): PlumonAjustes, .acerca, .apariencia, .body, .cuentaSeccion, .datos, .temporizador, .texto (+3 more)

### Community 84 - "ConfiguracionCompetenciaView"
Cohesion: 0.11
Nodes (17): ConfiguracionCompetenciaView, .campos, .error, .estiloHorizonte, .estiloPlumon, .estiloRetro, .formato, .iniciarBoton (+9 more)

### Community 85 - "String"
Cohesion: 0.17
Nodes (3): PeticionEstado, PeticionResultado, PeticionSiguienteRonda

### Community 86 - "PlumonCronometro"
Cohesion: 0.16
Nodes (7): PlumonCronometro, .body, .corriendo, .esRecordPersonalActual, .intentoActivo, .recientes, .tiempos

### Community 87 - "handleAuth"
Cohesion: 0.24
Nodes (14): AuthEnv, body(), failure(), handleAuth(), hmac(), randomCode(), randomToken(), sendCode() (+6 more)

### Community 88 - "PaletaPlumon"
Cohesion: 0.06
Nodes (27): PaletaHorizonteKey, Color, EnvironmentValues, .plumon, PaletaPlumon, .amarillo, .amarilloTexto, .azul (+19 more)

### Community 89 - "TiempoDetalleView"
Cohesion: 0.31
Nodes (5): TiempoDetalleView, .body, .contenidoClasico, .contenidoPlano, Edicion

### Community 90 - "AjustesTarjetaTema"
Cohesion: 0.25
Nodes (4): AjustesTarjetaTema, .body, .superficieMiniatura, MitadDiagonalTema

### Community 92 - "HorizonteEstadisticas"
Cohesion: 0.20
Nodes (11): HorizonteEstadisticas, ItemEditorial, .promedios, .records, .resumen, .tiempos, VentanaHorizonte, .id (+3 more)

### Community 93 - "CrearCategoriaView"
Cohesion: 0.19
Nodes (7): CrearCategoriaView, .body, .contenidoClasico, .puzzle, .textoCrearComo, EventoOption, PuzzleOption

### Community 94 - "CronometroSalaView"
Cohesion: 0.08
Nodes (23): CronometroSalaView, .controlesRonda, .esEspectador, .esperaConexionParaIniciar, .esperandoAnfitrion, .estiloEditorial, .estiloHorizonte, .estiloPlumon (+15 more)

### Community 95 - "TemporizadorSeccion"
Cohesion: 0.10
Nodes (17): AjustesDeslizador, .body, AjustesFilaValor, .body, AjustesToggleFila, .body, AjustesVistaPreviaScramble, .body (+9 more)

### Community 96 - ".etiqueta"
Cohesion: 0.11
Nodes (32): .ajustesClasicos, .camposPlumon, .selectorCategoriaPlumon, .selectorRondasPlumon, .encabezado, .clasificacion, .encabezado, .encabezado (+24 more)

### Community 97 - "ArcadeContenedor"
Cohesion: 0.20
Nodes (5): ArcadeContenedor, .body, .interfazDiseno, HorizonteContenedor, .paleta

### Community 98 - "RetroDetalleTiempo"
Cohesion: 0.15
Nodes (12): .pantalla, PenalizacionesRetro, RetroDetalleTiempo, .body, .categoriaActual, .encabezado, .tiempo, RetroFilaTiempo (+4 more)

### Community 99 - "ViewModifier"
Cohesion: 0.15
Nodes (6): .contenidoSuperior, .recientes, CajaMezclaTerminal, MetricasCronometroTerminal, .body, RecientesTerminal

### Community 101 - "ExportadorTiempos"
Cohesion: 0.18
Nodes (6): .tiemposOmitidosTwisty, ExportadorTiempos, FormatoExportacion, csTimer, csv, twistyTimer

### Community 102 - "FuenteSelectorFila"
Cohesion: 0.31
Nodes (7): FuenteSelectorFila, .body, FuenteSelectorTerminal, .body, FuenteSelectorView, .body, .filaFuenteTimer

### Community 103 - "IconoBotonRetro"
Cohesion: 0.16
Nodes (13): .body, .body, .body, .body, ConfirmacionRetro, .body, IconoBotonRetro, PanelRetro (+5 more)

### Community 104 - "TicketCronometro"
Cohesion: 0.14
Nodes (12): DialogoTicket, DigitosTicket, .body, TicketCronometro, .activo, .body, .encabezado, .paleta (+4 more)

### Community 105 - "FuenteScrambleAjuste"
Cohesion: 0.11
Nodes (19): FuenteScrambleAjuste, avenirCompacta, avenirNext, courierNew, courierNewNegrita, .especificacion, .esPredeterminado, helveticaNeue (+11 more)

### Community 106 - ".esperaValida"
Cohesion: 0.25
Nodes (5): .esperaConfigurada, .tamanoTimerConfigurado, .contenido, .textoCompleto, .instrumento

### Community 107 - "PestanaCuvoTimer"
Cohesion: 0.10
Nodes (16): PestanaCuvoTimer, ajustes, cronometro, estadisticas, tiempos, Arquitectura y recorrido de una resolución, Mapa del código, .iconoPlumon (+8 more)

### Community 108 - "PlanoEstadisticas"
Cohesion: 0.12
Nodes (13): mediaTotal(), .pantalla, GraficoPlano, .body, MetricaPlano, PlanoEstadisticas, .categoria, .p (+5 more)

### Community 109 - "ViewModifier"
Cohesion: 0.22
Nodes (5): AparicionHojaTerminal, FondoHojaTerminal, HojaTerminalVisible, PanelAncladoTerminal, View

### Community 111 - "ErrorLectura"
Cohesion: 0.16
Nodes (10): ImportadorCSTimer, ErrorLectura, .errorDescription, formato, .mensaje, sesion, Metadatos, Opciones (+2 more)

### Community 112 - "PlanoContenedor"
Cohesion: 0.19
Nodes (6): BarraPlano, .body, PlanoContenedor, .body, .transicion, PulsacionIconoBarraPlano

### Community 113 - "Estado"
Cohesion: 0.21
Nodes (5): Generador3x3, Busqueda, Estado, Modelo, Rotacion

### Community 114 - "RetroEstadisticas"
Cohesion: 0.18
Nodes (12): RetroEstadisticas, .progreso, .promedios, .records, .resumen, .tiempos, VentanaRetro, .id (+4 more)

### Community 115 - "TamanoScramble"
Cohesion: 0.17
Nodes (9): TamanoScramble, grande, .id, mediano, .nombre, pequeno, .tamanoFuente, TextoSeccion (+1 more)

### Community 116 - "DiarioCronometro"
Cohesion: 0.13
Nodes (12): BordeRasgadoDiario, DiarioCronometro, .activo, .diagrama, .folio, .ornamento, .paleta, .recorteMezcla (+4 more)

### Community 117 - "FuenteTimerAjuste"
Cohesion: 0.11
Nodes (19): FuenteTimerAjuste, avenirCondensed, avenirNext, avenirNextMedia, dinAlternate, dinCondensed, .especificacion, .esPredeterminado (+11 more)

### Community 118 - "PaletaRetro"
Cohesion: 0.12
Nodes (17): TarjetaCompartirRetro, .bannerTiempo, .body, .cabecera, .colorBanner, .fondoCajaScramble, .fondoHalftone, .lineaPunteada (+9 more)

### Community 119 - "DisenoApp"
Cohesion: 0.14
Nodes (15): CampoSala, TarjetaSala, View, DisenoApp, arcade, clasico, diario, horizonte (+7 more)

### Community 120 - "TerminalContenedor"
Cohesion: 0.12
Nodes (10): AnyTransition, .terminalElementoLista, DesplazamientoPestanaTerminal, .animatableData, TerminalContenedor, .barra, .body, .intentoActivo (+2 more)

### Community 121 - "tiempoCompactoCronometro"
Cohesion: 0.07
Nodes (27): .recientes, EstadisticasCronometroView, .body, .metricas, .tiempos, TiemposRecientesCronometro, .fila, .ultimosTiempos (+19 more)

### Community 123 - "SalasOnlineView"
Cohesion: 0.13
Nodes (10): AccionSalaPlano, IconoSalaPlano, invitacionSala(), SalasOnlineView, .campoNombre, .entradaTerminal, .estiloHorizonte, .estiloPlumon (+2 more)

### Community 124 - "CronometroView"
Cohesion: 0.14
Nodes (12): .mezcla, AlturaMezclaCronometro, CronometroView, .avisoScramble, .diagramaTerminalDisponible, .mezcla, .mezclaVisible, .tituloSesion (+4 more)

### Community 125 - ".body"
Cohesion: 0.28
Nodes (3): HorizonteNuevaSesion, .body, HorizonteSesiones

### Community 126 - "SalasOnlineViewModel"
Cohesion: 0.14
Nodes (8): SalasOnlineViewModel, .candidatosAnfitrion, Conexion, .conexionConfirmada, .puedeIniciarPrimeraRonda, .puedeIniciarSiguienteRonda, .sala, SalaGuardada

### Community 127 - "DetalleCompetenciaView"
Cohesion: 0.19
Nodes (13): corteEn(), DetalleCompetenciaView, .body, .detalleClasico, .detalleHorizonte, .detalleRetro, .fechaTexto, DialogoHistorialTerminal (+5 more)

### Community 128 - "EstadoPegatinasScramble"
Cohesion: 0.18
Nodes (3): EstadoPegatinasScramble, Generadores5x5Megaminx, Modelo

### Community 129 - "CompetenciasView"
Cohesion: 0.20
Nodes (8): CompetenciasView, .estiloHorizonte, .estiloPlumon, .estiloRetro, .fondo, .mostrarTarjeta, .rondaPendiente, .tarjeta

### Community 130 - "GeneradorFto"
Cohesion: 0.13
Nodes (17): Estado, aristas, centros_a, centros_b, esquinas, GeneradorFto, a, aristas (+9 more)

### Community 131 - "TarjetaCompartirPlano"
Cohesion: 0.22
Nodes (4): .body, CotaCompartirPlano, .body, TarjetaCompartirPlano

### Community 132 - "Corte"
Cohesion: 0.11
Nodes (17): BotonIconoTicket, .body, .body, FormaBoleto, Corte, cabecera, esquinas, exportacion (+9 more)

### Community 134 - "UIKit"
Cohesion: 0.29
Nodes (3): AuthenticationServices, GoogleSignIn, UIKit

### Community 135 - "AjustesSalaView"
Cohesion: 0.14
Nodes (12): AjustesSalaView, .body, .estiloHorizonte, .estiloPlumon, .estiloRetro, .texto, TemaTemporalSala, claro (+4 more)

### Community 136 - "View"
Cohesion: 0.06
Nodes (41): contadorSolves(), ContenedorSalaView, .barraDiarioArcade, .barraEditorial, .barraRetro, .cronometro, .esquemaSala, .estadisticas (+33 more)

### Community 137 - "IdiomaAjuste"
Cohesion: 0.09
Nodes (19): IdiomaAjuste, chinoSimplificado, chinoTradicional, english, espanol, frances, .id, .locale (+11 more)

### Community 138 - "ImagenScrambleView"
Cohesion: 0.21
Nodes (11): BotonCompetencia, .body, .diagrama, .diagramaTerminal, DiagramaSegunSolicitud, ImagenScrambleView, .body, .colorBordeDiagrama (+3 more)

### Community 140 - "TarjetaCompartirClasica"
Cohesion: 0.10
Nodes (20): .pieBranding, .firma, .firmaPromedio, FirmaTarjetaIndividual, .body, LogoCuvoTimerSlot, .body, TarjetaCompartirClasica (+12 more)

### Community 141 - "DiagramaTarjetaPlumon"
Cohesion: 0.20
Nodes (5): DiagramaTarjetaPlumon, cubo, imagen, DibujoDiagramaPlumon, .body

### Community 142 - "Find Skills"
Cohesion: 0.14
Nodes (13): Common Skill Categories, Find Skills, How to Help Users Find Skills, Step 1: Understand What They Need, Step 2: Check the Leaderboard First, Step 3: Search for Skills, Step 4: Verify Quality Before Recommending, Step 5: Present Options to the User (+5 more)

### Community 143 - "ReglaTarjetaPlumon"
Cohesion: 0.21
Nodes (4): Color, MarcoDetallePlumon, ReglaTarjetaPlumon, .pie

### Community 144 - "FTOCore.cpp"
Cohesion: 0.09
Nodes (26): acortar(), aplicar(), Atajo, fin, inicio, pasos, Azar, buscarAtajo() (+18 more)

### Community 145 - "AjustesSalaView.swift"
Cohesion: 0.18
Nodes (8): CederAnfitrionSalaView, .body, ConfirmacionSalidaSalaDiario, .body, ConfirmacionSalidaSalaTerminal, .body, TarjetaAjustesSala, View

### Community 146 - ".promedio"
Cohesion: 0.08
Nodes (18): DiarioEstadisticas, .paleta, .resumen, .tiempos, DiarioMetrica, EstiloVisual, MetricaView, .body (+10 more)

### Community 147 - "SquareOneCore.cpp"
Cohesion: 0.05
Nodes (50): Pegatina, normal, punto, rotar(), Vector, acortar(), agregar(), aplicar() (+42 more)

### Community 148 - ".clasificacionArcade"
Cohesion: 0.26
Nodes (4): .clasificacionArcade, .clasificacionTerminal, .filasPendientesDiario, .topPuntos

### Community 149 - ".font"
Cohesion: 0.17
Nodes (10): .contenidoDiario, .contenidoDiario, .body, EncabezadoSeccionDiario, .body, tintaPenalizacionDiario(), TramaDiario, .body (+2 more)

### Community 151 - "Panel"
Cohesion: 0.25
Nodes (8): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar

### Community 152 - "PlumonContenedor"
Cohesion: 0.19
Nodes (7): .barraPlumon, CirculoPestanaPlumon, .body, PlumonContenedor, .barraPlumon, .body, .paleta

### Community 153 - "TarjetaCompartirTerminal"
Cohesion: 0.16
Nodes (8): FilasTarjetaTerminal, .body, ScrambleTarjetaTerminal, .body, .dibujo, TarjetaCompartirTerminal, .body, .cabecera

### Community 154 - "AjustesView"
Cohesion: 0.18
Nodes (6): AjustesView, .filaCuentaTerminal, CategoriasView, .cabeceraTerminal, .interfazOriginal, .pantalla

### Community 155 - ".texto"
Cohesion: 0.10
Nodes (8): UIImage, LinkPresentation, DatosTiempoCompartido, ElementoImagenCompartida, GeneradorImagenTiempo, PresentadorCompartir, TarjetaCompartirTiempoView, .datos

### Community 156 - "CodingKeys"
Cohesion: 0.15
Nodes (13): CodingKeys, estado, id, mediaEnMilisegundos, milisegundos, nombre, penalizacionInspeccionMasDos, resultadosRecientes (+5 more)

### Community 159 - "AjustesInicioCronometro"
Cohesion: 0.17
Nodes (8): AjustesAviso, AjustesInformacionApp, .version, AjustesInicioCronometro, View, .tamanoScrambleAjustado, .textoScramble, .textoScramble

### Community 160 - "TonoHorizonte"
Cohesion: 0.20
Nodes (8): .body, .body, TonoHorizonte, cielo, coral, dorado, lavanda, teal

### Community 163 - "ErrorLectura"
Cohesion: 0.15
Nodes (8): ErrorExportacion, datosFueraDeRango, .errorDescription, LectorArchivoImportacion, ErrorLectura, demasiadoGrande, .errorDescription, .mensaje

### Community 164 - "compilerOptions"
Cohesion: 0.20
Nodes (9): compilerOptions, module, moduleResolution, noEmit, skipLibCheck, strict, target, types (+1 more)

### Community 166 - "FuenteSuperficieCronometro"
Cohesion: 0.40
Nodes (3): FuenteSuperficieCronometro, RubikViewModel, .esRecordDelUltimoResultado

### Community 167 - "CronometroSala"
Cohesion: 0.18
Nodes (4): CronometroSala, .scrambleListo, .body, .botonSiguienteRonda

### Community 168 - "EstadisticasView"
Cohesion: 0.20
Nodes (8): EstadisticasView, .actual, .contenidoTerminal, .estiloProgreso, .estiloPromedios, .estiloRecords, .estiloResumen, .vacioTerminal

### Community 169 - "ContentView"
Cohesion: 0.20
Nodes (5): ContentView, .esquemaActivo, .esquemaManual, .sigueSistema, .temaEfectivo

### Community 170 - "IconoPuzzle"
Cohesion: 0.14
Nodes (8): IconoPuzzle, .body, SesionTimeView, .body, .contenidoClasico, .seleccionada, .cabecera, .cabecera

### Community 171 - "TicketContenedor"
Cohesion: 0.24
Nodes (5): DockTicket, TicketContenedor, .body, .pantalla, .transicion

### Community 172 - "PlumonDetalleTiempo"
Cohesion: 0.07
Nodes (27): .listaPlumon, .pantalla, .body, .body, PlumonNuevaSesion, PlumonSesiones, .body, PlumonDetalleTiempo (+19 more)

### Community 173 - "ContentView"
Cohesion: 0.20
Nodes (4): CuvoTimer, .body, AparienciaDiseno, SwiftData

### Community 174 - "SimuladorCompetencia"
Cohesion: 0.11
Nodes (6): SimuladorCompetencia, .activa, .guardando, .historial, .resultadoCronometro, .scrambleListo

### Community 175 - "TerminalFuente"
Cohesion: 0.50
Nodes (4): TerminalFuente, media, negrita, seminegrita

### Community 177 - "Panel"
Cohesion: 0.22
Nodes (9): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar (+1 more)

### Community 178 - "ButtonStyle"
Cohesion: 0.09
Nodes (24): .barra, IconoDockArcade, BotonArcade, BotonRectangularArcade, BrilloArcade, .body, DivisorPelletsArcade, .body (+16 more)

### Community 179 - "TicketEstadisticas"
Cohesion: 0.24
Nodes (6): .body, MetricaTicket, TicketEstadisticas, .paleta, .pase, .tiempos

### Community 181 - "Panel"
Cohesion: 0.22
Nodes (9): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar (+1 more)

### Community 182 - "Tinta"
Cohesion: 0.25
Nodes (8): Tinta, bermellon, ciruela, cobalto, esmeralda, ocre, petroleo, terracota

### Community 183 - "ScrambleService"
Cohesion: 0.10
Nodes (9): .menuCategoriasTerminal, Foundation, RespaldoTwistyTimer, ScrambleEngine, EstadoScramble, error, listo, preparando (+1 more)

### Community 184 - "ErrorSala"
Cohesion: 0.17
Nodes (10): ErrorSala, codigoInvalido, configuracion, intentoEnConflicto, nombreInvalido, respuesta, rondaCerrada, salaCaducada (+2 more)

### Community 186 - "Salas locales"
Cohesion: 0.33
Nodes (5): Cuentas con Apple y Google, Entorno de prueba para iPhone físico, Inicio de sesión local heredado, Recuperación de cuenta, Salas locales

### Community 187 - "VarianteHorizonte"
Cohesion: 0.09
Nodes (19): MitadDiagonalHorizonte, TemaSelectorView, .acentoSelector, .body, .columnas, .detentes, .fondoSelector, .temaSeleccionado (+11 more)

### Community 188 - "FormaBoleto"
Cohesion: 0.19
Nodes (7): CodigoBarrasTicket, .body, FormaPNGTicket, RecortePNGTicket, TarjetaCompartirTicket, .body, .insignia

### Community 190 - "AvisoCompetencia"
Cohesion: 0.33
Nodes (5): Combine, AvisoCompetencia, activa, guardado, recuperado

### Community 192 - "Guía de uso"
Cohesion: 0.33
Nodes (6): Cronómetro, Estadísticas, Guía de uso, Inspección y tiempo oculto, Sesiones, Tiempos

### Community 193 - "Modo"
Cohesion: 0.40
Nodes (5): Modo, completo, encabezado, miniatura, sutil

### Community 194 - "Galería"
Cohesion: 0.40
Nodes (5): Ajustes y diagramas, Competencias simuladas, Galería, Historial, estadísticas y sesiones, Salas online y cuenta

### Community 195 - "Animation"
Cohesion: 0.40
Nodes (3): Animation, .terminalResorte, .terminalResorteRapido

### Community 196 - ".scramble"
Cohesion: 0.08
Nodes (17): Generador4x4, GeneradorFTO, Puzzle, cincoPorCinco, cincoPorCincoCiegas, cuatroPorCuatro, cuatroPorCuatroCiegas, dosPorDos (+9 more)

### Community 197 - "Generación de scrambles y diagramas"
Cohesion: 0.50
Nodes (4): Categorías disponibles, Diagramas 2D, Generación de scrambles y diagramas, Motor local

### Community 198 - "Compilación y mantenimiento"
Cohesion: 0.50
Nodes (4): Compilación y mantenimiento, Comprobación de funcionamiento, Ejecutar la app, Regenerar las tablas de generación

### Community 227 - "build-3x3-tables.py"
Cohesion: 0.11
Nodes (8): empaquetar(), main(), palabras(), empaquetar(), main(), empaquetar(), main(), palabras()

### Community 230 - "PaletaTerminal"
Cohesion: 0.13
Nodes (21): .barraTerminal, BarraTerminal, .body, PaletaTerminal, .azul, .borde, .cian, .codigo (+13 more)

### Community 243 - "CodingKeys"
Cohesion: 0.09
Nodes (21): CodingKeys, categoria, CodingKeys, resultados, siguienteAntesDe, version, CodingKeys, categoria (+13 more)

## Knowledge Gaps
- **965 isolated node(s):** `LinkPresentation`, `clasico`, `retro`, `horizonte`, `plumon` (+960 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1585 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **28 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TemaApp` connect `TemaApp` to `AjustesSalaView`, `Tiempo`, `IdiomaAjuste`, `View`, `TarjetaCompartirClasica`, `PaletaPlano`, `.font`, `AjustesView`, `.opcion`, `TarjetaPromedioClasica`, `TarjetaResumenCompetencia`, `InterruptorTerminal`, `ContentView`, `PaletaArcade`, `ButtonStyle`, `PaletaDiario`, `VarianteHorizonte`, `PaletaTicket`, `TarjetaPromedioRetro`, `RetroAjustes`, `Identifiable`, `HorizonteAjustes`, `TamanoScramble`, `PlumonAjustes`, `String`, `AjustesTarjetaTema`, `ViewModifier`, `PaletaTerminal`, `ViewModifier`?**
  _High betweenness centrality (0.087) - this node is a cross-community bridge._
- **Are the 31 inferred relationships involving `Tiempo` (e.g. with `.recientes` and `.body`) actually correct?**
  _`Tiempo` has 31 INFERRED edges - model-reasoned connections that need verification._
- **What connects `LinkPresentation`, `clasico`, `retro` to the rest of the system?**
  _965 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `ImportarTiemposView` be split into smaller, more focused modules?**
  _Cohesion score 0.1225071225071225 - nodes in this community are weakly interconnected._
- **Why does `Tiempo` connect `Tiempo` to `PlumonEstadisticas`, `ImportarTiemposView`, `puntos`, `View`, `HorizonteDetalleTiempo`, `RubikViewModel`, `TarjetaCompartirClasica`, `PlumonTrazos.swift`, `PaletaPlano`, `FilaSesionPlano`, `TipoPromedioEstadistico`, `.promedio`, `.font`, `.font`, `avg`, `.texto`, `HorizonteEstilo.swift`, `TarjetaResumenCompetencia`, `CronometroSala`, `EstadisticasView`, `ListaTiemposView`, `PaletaArcade`, `CronometroCompetenciaView`, `PlumonDetalleTiempo`, `SimuladorCompetencia`, `TicketEstadisticas`, `SwiftUI`, `CuadriculaTiempos`, `TarjetaPromedioRetro`, `Identifiable`, `ArcadeCronometro`, `CompetenciaSimulada`, `Codable`, `PlanoCronometro`, `FormatoCompetencia`, `TrazadoProgresoDiario`, `CuvoTimer · Informe de uso y arquitectura`, `Item`, `HorizonteCronometro`, `PlumonCronometro`, `TiempoDetalleView`, `HorizonteEstadisticas`, `.etiqueta`, `RetroDetalleTiempo`, `ViewModifier`, `IconoBotonRetro`, `TicketCronometro`, `PlanoEstadisticas`, `RetroEstadisticas`, `DiarioCronometro`, `PaletaRetro`, `tiempoCompactoCronometro`, `DetalleCompetenciaView`?**
  _High betweenness centrality (0.078) - this node is a cross-community bridge._
- **Are the 26 inferred relationships involving `TemaApp` (e.g. with `.body` and `.body`) actually correct?**
  _`TemaApp` has 26 INFERRED edges - model-reasoned connections that need verification._
- **Should `TemaApp` be split into smaller, more focused modules?**
  _Cohesion score 0.02882882882882883 - nodes in this community are weakly interconnected._