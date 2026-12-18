# Graph Report - rubik-timer-swift  (2026-12-17)

## Corpus Check
- 196 files · ~197,048 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 29 file(s) not represented in the graph (top: .ttf 11, .jsonc 5, .bin 5)

## Summary
- 4505 nodes · 11623 edges · 189 communities (170 shown, 19 thin omitted)
- Extraction: 82% EXTRACTED · 18% INFERRED · 0% AMBIGUOUS · INFERRED: 2057 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `a76b6610`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- informe.md
- ViewModifier
- .titulo
- .body
- puntos
- TemaApp
- Int
- CuentaViewModel
- CaseIterable
- RetroDetalleTiempo
- Modelo
- HorizonteDetalleTiempo
- RubikViewModel
- ListaTiemposView
- View
- PaletaPlano
- PlanoCronometro
- Bloques
- PlumonDetalleTiempo
- Alinear
- PaletaHorizonte
- TerminalContenedor
- provider-auth.ts
- avg
- SuperficieCronometro
- Path
- GeneradoresNativos
- CuentaViewModel
- TarjetaPlumon
- .opcion
- GeneradorFto
- IconoTerminal
- SelectorDiseno
- ExportarTiemposView
- EstadoMarcaPlumon
- Foundation
- HorizonteEstilo.swift
- TarjetaResumenCompetencia
- HorizonteSesiones
- PlumonEstadisticas
- rooms.test.mjs
- ScrambleEngineError
- PaletaArcade
- CronometroCompetenciaView
- TimerState
- SalasOnlineView
- index.ts
- .titulo
- RetroEstilo.swift
- .generar
- TarjetaPromedioClasica
- DiarioContenedor
- DisenoApp
- GlifoTerminal
- SwiftUI
- AjustesInicioCronometro
- BotonTerminal
- CompetenciaSimulada
- Forma
- PenalizacionTiempo
- PaletaTicket
- ImagenScrambleView
- Miniatura
- .promedio
- RetroAjustes
- Identifiable
- String
- .promedio
- Codable
- HistorialCompetenciasView
- GlifoTerminal
- .font
- HorizonteAjustes
- TarjetaHorizonte
- ErrorLectura
- AlturaPromediosTerminal
- TrazadoProgresoDiario
- Generador4x4
- CuvoTimer · Informe de uso y arquitectura
- EstadisticasView
- Giro4
- TamanoScramble
- ContenedorSalaView
- PlumonAjustes
- ConfiguracionCompetenciaView
- CronometroSala
- PlumonCronometro
- handleAuth
- PaletaPlumon
- InicioProveedorCuenta
- PlumonContenedor
- Room
- HorizonteEstadisticas
- CrearCategoriaView
- CronometroSalaView
- TemporizadorSeccion
- .etiqueta
- TicketContenedor
- SimuladorCompetencia
- ViewModifier
- UIKit
- ExportadorTiempos
- FuenteSelectorFila
- TamanoScramble
- TicketCronometro
- FuenteScrambleAjuste
- TemaApp.swift
- PestanaCuvoTimer
- PlanoEstadisticas
- .font
- ErrorLectura
- PlanoContenedor
- Estado
- RetroEstadisticas
- Fase
- .body
- FuenteTimerAjuste
- PaletaRetro
- SesionTimeView
- .body
- tiempoCompactoCronometro
- Color
- .placeSubviews
- LectorAparienciaSistema
- RetroCronometro
- SalasOnlineViewModel
- tiempoCompactoCronometro
- EstadoPegatinasScramble
- CompetenciasView
- AjustesView
- ArcadeContenedor
- Corte
- DocumentoExportacion
- .body
- AjustesSalaView
- ErrorLectura
- GlifoTerminal
- LogoCuvoTimerSlot
- InterruptorTerminal
- TarjetaCompartirClasica
- ErrorCuenta
- Find Skills
- AjustesTarjetaTema
- FTOCore.cpp
- BotonPestanaTerminal
- TipoPromedioEstadistico
- SquareOneCore.cpp
- CuentaView.swift
- UIImage
- AlturaMezclaCronometro
- Panel
- .body
- Sendable
- VariantePlumon
- .titulo
- PanelOrden
- IconoPuzzle
- Salas locales
- .grano
- TonoHorizonte
- Guía de uso
- Modo
- Galería
- compilerOptions
- .textoMezcla
- Generación de scrambles y diagramas
- Compilación y mantenimiento
- Panel
- ArchivoHistorial
- FilaSesionPlano
- Tiempo
- PlumonSubrayadoForma
- ContentView
- .cifras
- .resultado
- Penalizaciones y cálculos
- Estilo
- ScrambleService
- ErrorSala
- VarianteHorizonte
- .scramble
- PresentadorHojaTerminal
- AGENTS.md
- build-3x3-tables.py
- PaletaTerminal
- CodingKeys
- ArcadeCronometro

## God Nodes (most connected - your core abstractions)
1. `Tiempo` - 166 edges
2. `TemaApp` - 125 edges
3. `RubikViewModel` - 119 edges
4. `SalasOnlineViewModel` - 87 edges
5. `DisenoApp` - 68 edges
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
- `.primero` --calls--> `puntos`  [INFERRED]
  Terminal/GraficoTerminal.swift → Competencias/SalasOnlineModelo.swift
- `.ultimo` --calls--> `puntos`  [INFERRED]
  Terminal/GraficoTerminal.swift → Competencias/SalasOnlineModelo.swift

## Import Cycles
- None detected.

## Communities (189 total, 19 thin omitted)

### Community 0 - "informe.md"
Cohesion: 0.18
Nodes (6): Documentación de CuvoTimer, Compilar en Xcode, Funciones, Primeros pasos, Tablas de los generadores locales, Avisos de fuentes incluidas

### Community 1 - "ViewModifier"
Cohesion: 0.15
Nodes (6): FondoTarjetaTiempo, AparicionHojaTerminal, FondoHojaTerminal, HojaTerminalVisible, PanelAncladoTerminal, View

### Community 2 - ".titulo"
Cohesion: 0.09
Nodes (24): IdiomaSelectorPlano, .body, .aparienciaPlano, .contenidoPlano, .body, .contenidoPlano, BotonPlano, .body (+16 more)

### Community 3 - ".body"
Cohesion: 0.14
Nodes (10): .pantalla, ArcadeEstadisticas, .resumen, .tiempos, ArcadeMetrica, GraficoArcade, .body, PulsacionMetricaArcade (+2 more)

### Community 4 - "puntos"
Cohesion: 0.10
Nodes (15): Item, .id, grafica(), .progreso, GraficoTerminal, .body, Serie, .primero (+7 more)

### Community 5 - "TemaApp"
Cohesion: 0.03
Nodes (62): TemaApp, .acento, arcadeClaro, arcadeOscuro, arena, atardecer, aurora, azulNoche (+54 more)

### Community 6 - "Int"
Cohesion: 0.09
Nodes (31): aplicarGirosTernarios(), CuboDiagramaTerminal, DibujoCuboTarjetaTerminal, .body, DibujoCuboTerminal, DibujoFTOTerminal, DibujoMegaminxTerminal, Cara (+23 more)

### Community 7 - "CuentaViewModel"
Cohesion: 0.19
Nodes (9): DesafioProveedor, ProveedorCuenta, apple, google, ServicioCuenta, .baseURL, RespuestaError, RespuestaUsuario (+1 more)

### Community 8 - "CaseIterable"
Cohesion: 0.12
Nodes (15): DireccionOrden, ascendente, descendente, OrdenLista, OrdenSesiones, cantidad, categoria, fecha (+7 more)

### Community 9 - "RetroDetalleTiempo"
Cohesion: 0.12
Nodes (16): .body, BotonRetro, .body, PenalizacionesRetro, .body, RetroDetalleTiempo, .accionesTiempo, .body (+8 more)

### Community 10 - "Modelo"
Cohesion: 0.08
Nodes (27): Camino, cubo(), cuvo_bld_ajuste3(), cuvo_bld_formatear(), formatear(), Giro, Modelo, cantidad (+19 more)

### Community 11 - "HorizonteDetalleTiempo"
Cohesion: 0.13
Nodes (11): .body, InsigniaPenalizacionHorizonte, .body, HorizonteDetalleTiempo, .categoriaActual, .encabezado, .tiempo, HorizonteFilaTiempo (+3 more)

### Community 12 - "RubikViewModel"
Cohesion: 0.09
Nodes (11): .body, sesiones, AvisoHistorialPractica, guardado, recuperado, RubikViewModel, .puedeEditarHistorial, .resultadoCronometro (+3 more)

### Community 13 - "ListaTiemposView"
Cohesion: 0.10
Nodes (16): CategoriasView, .cabeceraTerminal, .interfazOriginal, ListaTiemposView, .animacionOrden, DetalleSeleccionado, .id, .lista (+8 more)

### Community 14 - "View"
Cohesion: 0.21
Nodes (9): CuentaView, .botonCerrarSesion, .contenido, .estiloHorizonte, .estiloPlumon, .estiloRetro, .formularioNombre, .inicioSesion (+1 more)

### Community 15 - "PaletaPlano"
Cohesion: 0.12
Nodes (21): PaletaPlano, .acento, .amarillo, .borde, .bordeSuave, .cian, .coral, .esmeralda (+13 more)

### Community 16 - "PlanoCronometro"
Cohesion: 0.13
Nodes (9): DigitosPlano, .body, PlanoCronometro, .activo, .body, .p, .resumen, .textoMezcla (+1 more)

### Community 17 - "Bloques"
Cohesion: 0.08
Nodes (20): Bloques, distancias, estados, giros, giros_forma, id_forma, ids, libre (+12 more)

### Community 18 - "PlumonDetalleTiempo"
Cohesion: 0.07
Nodes (30): .pantalla, .body, .body, PlumonSesiones, .body, PlumonDetalleTiempo, .categoriaActual, .colorHero (+22 more)

### Community 19 - "Alinear"
Cohesion: 0.07
Nodes (33): Alinear, canonicas, CANT_SIM, giros_triplet, Posicion, bloques, centros, esquinas (+25 more)

### Community 20 - "PaletaHorizonte"
Cohesion: 0.06
Nodes (38): EnvironmentValues, .horizonte, HorizonteFondoPintura, .body, HorizontePaisajeView, .body, .esOscura, .paletaActiva (+30 more)

### Community 21 - "TerminalContenedor"
Cohesion: 0.09
Nodes (13): Animation, .terminalResorte, .terminalResorteRapido, AnyTransition, .terminalElementoLista, DesplazamientoPestanaTerminal, .animatableData, TerminalContenedor (+5 more)

### Community 22 - "provider-auth.ts"
Cohesion: 0.16
Nodes (18): fetch(), activeSession(), encoder, fail(), handleProviderAuth(), keys, nowSeconds(), parse() (+10 more)

### Community 23 - "avg"
Cohesion: 0.13
Nodes (21): .folio, TiemposPBView, .body, .columnas, .pbMo3, avg(), calcularAvg(), calcularMo3() (+13 more)

### Community 24 - "SuperficieCronometro"
Cohesion: 0.10
Nodes (14): FuenteSuperficieCronometro, RubikViewModel, .esRecordDelUltimoResultado, SuperficieCronometro, .area, .body, .estiloEditorial, .gestoInicio (+6 more)

### Community 25 - "Path"
Cohesion: 0.15
Nodes (5): Path, puntos, PlumonTrazoMotor, SemillaPlumon, .body

### Community 26 - "GeneradoresNativos"
Cohesion: 0.17
Nodes (7): GeneradoresNativos, EstadoEsquinas, MapaEsquinas, Modelo, Punto, .coordenadas, .opuesto

### Community 27 - "CuentaViewModel"
Cohesion: 0.18
Nodes (5): CuentaViewModel, SesionCuenta, UsuarioCuvo, Combine, Security

### Community 28 - "TarjetaPlumon"
Cohesion: 0.08
Nodes (22): Color, MarcoDetallePlumon, ReglaTarjetaPlumon, TarjetaPlumon, .amarillo, .azul, .body, .cuadricula (+14 more)

### Community 29 - ".opcion"
Cohesion: 0.14
Nodes (11): BotonReiniciarCompetencia, IconoSalaDiario, .body, MenuCompetirView, .accion, .confirmacionDiario, .confirmacionTerminal, .estiloHorizonte (+3 more)

### Community 30 - "GeneradorFto"
Cohesion: 0.09
Nodes (22): Esquinas, estados, giros, ids, Final, anillos, distancias, giros (+14 more)

### Community 31 - "IconoTerminal"
Cohesion: 0.06
Nodes (30): IconoTerminal, ajustesSala, .ancho, arrowUpRight, back, chartBar, check, chevronRight (+22 more)

### Community 32 - "SelectorDiseno"
Cohesion: 0.19
Nodes (5): SelectorDiseno, .body, .columnas, .cuadricula, TarjetaDisenoButtonStyle

### Community 33 - "ExportarTiemposView"
Cohesion: 0.12
Nodes (11): ExportarTiemposView, .body, .contenidoClasico, .totalTiempos, FilaArchivoTerminal, .body, FormatoExportacion, csTimer (+3 more)

### Community 34 - "EstadoMarcaPlumon"
Cohesion: 0.10
Nodes (18): ResultadoCompetencia, campeon, eliminado, finalista, .estadoFinal, .distintivo, EstadoMarcaPlumon, campeon (+10 more)

### Community 35 - "Foundation"
Cohesion: 0.11
Nodes (4): Foundation, RespaldoTwistyTimer, GeneradorPyraminx, Modelo

### Community 36 - "HorizonteEstilo.swift"
Cohesion: 0.13
Nodes (22): .body, .body, .body, .encabezado, BotonHorizonte, Color, ConfirmacionHorizonte, .body (+14 more)

### Community 37 - "TarjetaResumenCompetencia"
Cohesion: 0.05
Nodes (50): BotonTarjetaCompetencia, .etiqueta, DistintivoCompetencia, .body, .color, .estiloHorizonte, .estiloRetro, FondoTarjetaCompetencia (+42 more)

### Community 38 - "HorizonteSesiones"
Cohesion: 0.28
Nodes (3): HorizonteNuevaSesion, .body, HorizonteSesiones

### Community 39 - "PlumonEstadisticas"
Cohesion: 0.18
Nodes (12): PlumonEstadisticas, ItemPlumon, .promedios, .records, .resumen, .tiempos, VentanaPlumon, .id (+4 more)

### Community 40 - "rooms.test.mjs"
Cohesion: 0.05
Nodes (29): dependencies, jose@^6.3.0, devDependencies, @cloudflare/workers-types@5.20261202.1, typescript@7.0.2, wrangler@4.171.0, ws@8.23.1, name (+21 more)

### Community 41 - "ScrambleEngineError"
Cohesion: 0.11
Nodes (7): Generador4x4, GeneradorCiegas, GeneradorSquareOne, ScrambleEngineError, .errorDescription, generacion, recursosNoEncontrados

### Community 42 - "PaletaArcade"
Cohesion: 0.06
Nodes (56): .contenidoDiario, .contenidoTerminal, .contenidoDiario, .encabezado, .body, .body, .body, .body (+48 more)

### Community 43 - "CronometroCompetenciaView"
Cohesion: 0.09
Nodes (18): CronometroCompetenciaView, .body, Carga, .configuracion, .diagramaEditorial, .esFinal, .estiloHorizonte, .estiloPlumon (+10 more)

### Community 44 - "TimerState"
Cohesion: 0.12
Nodes (8): TimerState, .enInspeccion, .estaCorriendo, Fase, inspeccion, reposo, resolucion, .intentoActivo

### Community 45 - "SalasOnlineView"
Cohesion: 0.11
Nodes (15): IconoSalaArcade, AccionSalaPlano, IconoSalaPlano, invitacionSala(), SalasOnlineView, .campoNombre, .entrada, .entradaTerminal (+7 more)

### Community 46 - "index.ts"
Cohesion: 0.10
Nodes (28): awardRound(), categories, DnfReason, emptyStats(), Env, fetch(), hasHistory(), hashToken() (+20 more)

### Community 47 - ".titulo"
Cohesion: 0.11
Nodes (38): .body, .body, ArcadePulsador, CabeceraArcade, .body, DialogoArcade, FondoArcade, .body (+30 more)

### Community 48 - "RetroEstilo.swift"
Cohesion: 0.10
Nodes (20): .bloqueScramble, .body, .body, AparienciaRetro, CajaRetro, Color, ConfirmacionRetro, .body (+12 more)

### Community 49 - ".generar"
Cohesion: 0.21
Nodes (6): Generadores6x6y7x7, Cubo, .longitud, seis, siete, Modelo

### Community 50 - "TarjetaPromedioClasica"
Cohesion: 0.16
Nodes (12): TarjetaPromedioClasica, .bloqueHero, .bloqueLista, .body, .bordeTarjeta, .cabecera, .colorAdvertencia, .colorMejor (+4 more)

### Community 51 - "DiarioContenedor"
Cohesion: 0.15
Nodes (8): .transicion, DesplazamientoDiario, .animatableData, DiarioContenedor, .barra, .body, .transicion, PestanaDiarioBoton

### Community 52 - "DisenoApp"
Cohesion: 0.14
Nodes (15): CampoSala, TarjetaSala, View, DisenoApp, arcade, clasico, diario, horizonte (+7 more)

### Community 53 - "GlifoTerminal"
Cohesion: 0.14
Nodes (10): EncabezadoHojaAjustesTerminal, .body, IdiomaSelectorTerminal, .body, .aparienciaTerminal, .body, .body, GlifoTerminal (+2 more)

### Community 54 - "SwiftUI"
Cohesion: 0.08
Nodes (19): Charts, EstadisticasCronometroView, .body, .metricas, .tiempos, .body, EncabezadoBloqueEstadistico, .body (+11 more)

### Community 55 - "AjustesInicioCronometro"
Cohesion: 0.25
Nodes (9): AjustesInicioCronometro, .contenidoTerminal, .superficie, .instrumento, .contenido, EtiquetaRecordCronometro, .body, .instrumento (+1 more)

### Community 56 - "BotonTerminal"
Cohesion: 0.20
Nodes (15): .contenidoTerminal, BotonPestanaTerminal, BotonTerminal, .body, CeldaSelectorTerminal, .body, DialogoTerminal, .body (+7 more)

### Community 57 - "CompetenciaSimulada"
Cohesion: 0.07
Nodes (30): .fechaTexto, CompetenciaSimulada, .esValida, .mejorPromedio, .metaUltimoIntento, .resultado, .rondaActual, .rondaListaParaConfirmar (+22 more)

### Community 58 - "Forma"
Cohesion: 0.08
Nodes (23): Forma, cima, corte, distancia, fondo, giros, paridad, Giro (+15 more)

### Community 59 - "PenalizacionTiempo"
Cohesion: 0.10
Nodes (14): PenalizacionTiempo, dnf, .id, masDos, ninguna, .titulo, Sesion, CodingKeys (+6 more)

### Community 60 - "PaletaTicket"
Cohesion: 0.06
Nodes (46): .contenidoTicket, .body, BotonTicket, CodigoBarrasTicket, .body, CorteSeccionTicket, .body, .body (+38 more)

### Community 61 - "ImagenScrambleView"
Cohesion: 0.11
Nodes (16): BotonCompetencia, .body, CapturadorDiagrama, Estado, cargando, error, listo, DiagramaSegunSolicitud (+8 more)

### Community 62 - "Miniatura"
Cohesion: 0.12
Nodes (14): Miniatura, arcade, clasico, diario, .diseno, horizonte, .id, .nombre (+6 more)

### Community 63 - ".promedio"
Cohesion: 0.17
Nodes (12): DatosPromedioCompartido, .filasMarcadas, ExportadorTextoPromedio, extremosPromedio(), FilaPromedio, .id, FilaTarjetaCompartida, GeneradorImagenPromedio (+4 more)

### Community 64 - "RetroAjustes"
Cohesion: 0.16
Nodes (9): InterruptorRetro, RetroAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, .temporizador, .texto (+1 more)

### Community 65 - "Identifiable"
Cohesion: 0.10
Nodes (21): ErrorRemoto, EstadoSalaRemoto, PaginaHistorialSala, ParticipanteRemoto, ParticipanteSala, ResultadoHistorialSala, CodingKeys, categoria (+13 more)

### Community 66 - "String"
Cohesion: 0.13
Nodes (6): IntentoVivo, PeticionEstado, PeticionResultado, PeticionSiguienteRonda, Registro, Sesion

### Community 67 - ".promedio"
Cohesion: 0.18
Nodes (6): EstiloVisual, MetricaView, .body, .metricaClasica, .metricaTerminal, View

### Community 68 - "Codable"
Cohesion: 0.15
Nodes (14): Estado, inspeccionando, listo, .orden, resolviendo, terminado, Rol, anfitrion (+6 more)

### Community 69 - "HistorialCompetenciasView"
Cohesion: 0.11
Nodes (26): colorEstado(), colorEstadoHorizonte(), colorEstadoRetro(), corteEn(), DetalleCompetenciaView, .body, .detalleClasico, .detalleHorizonte (+18 more)

### Community 70 - "GlifoTerminal"
Cohesion: 0.10
Nodes (18): .secciones, SeccionAjustes, AjustesFilaValor, .body, IdiomaSelectorView, .body, AcercaDeSeccion, .body (+10 more)

### Community 71 - ".font"
Cohesion: 0.05
Nodes (55): .contenidoDiario, .contenidoDiario, CoreText, DiarioCronometro, .activo, .body, .cabecera, .diagrama (+47 more)

### Community 72 - "HorizonteAjustes"
Cohesion: 0.15
Nodes (11): HorizonteAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, .temporizador, .texto, HorizonteSeccion (+3 more)

### Community 73 - "TarjetaHorizonte"
Cohesion: 0.13
Nodes (12): TarjetaHorizonte, .ancho, .body, Detalle, scramble, tiempos, .divisor, .hero (+4 more)

### Community 74 - "ErrorLectura"
Cohesion: 0.18
Nodes (10): ImportacionTiempos, ImportadorTwistyTimer, ClaveSesion, ErrorLectura, .errorDescription, formato, .mensaje, nombreArchivo (+2 more)

### Community 76 - "TrazadoProgresoDiario"
Cohesion: 0.14
Nodes (11): .pantalla, DiarioEstadisticas, .paleta, .tiempos, EntradaDiario, GraficoProgresoDiario, .body, DatosGraficoDiario (+3 more)

### Community 77 - "Generador4x4"
Cohesion: 0.07
Nodes (29): Azar, Cancelacion, contexto, Cubo4, cuvo_444_generar(), Estado4, Generador4x4, Atajo (+21 more)

### Community 78 - "CuvoTimer · Informe de uso y arquitectura"
Cohesion: 0.20
Nodes (10): Ajustes, Alcance y limitaciones actuales, Arquitectura y recorrido de una resolución, Competencias simuladas, Contenido, Cuenta y salas privadas, CuvoTimer · Informe de uso y arquitectura, Diseños Clásico y Retro (+2 more)

### Community 79 - "EstadisticasView"
Cohesion: 0.14
Nodes (9): EntradaPanelEstadisticoTerminal, EstadisticasView, .actual, .contenidoTerminal, .estiloProgreso, .estiloPromedios, .estiloRecords, .estiloResumen (+1 more)

### Community 80 - "Giro4"
Cohesion: 0.33
Nodes (6): Giro4, ancho, capa, codigo, eje, firma

### Community 81 - "TamanoScramble"
Cohesion: 0.13
Nodes (11): AjustesAviso, AjustesInformacionApp, .version, EspecificacionFuente, .nombrePostScript, postScript, .postScriptDisponible, sistema (+3 more)

### Community 82 - "ContenedorSalaView"
Cohesion: 0.06
Nodes (39): contadorSolves(), ContenedorSalaView, .barraDiarioArcade, .barraEditorial, .barraRetro, .cronometro, .esquemaSala, .estadisticas (+31 more)

### Community 83 - "PlumonAjustes"
Cohesion: 0.09
Nodes (19): PlumonAjustes, .acerca, .apariencia, .body, .cuentaSeccion, .datos, Panel, cuenta (+11 more)

### Community 84 - "ConfiguracionCompetenciaView"
Cohesion: 0.11
Nodes (17): ConfiguracionCompetenciaView, .campos, .error, .estiloHorizonte, .estiloPlumon, .estiloRetro, .formato, .iniciarBoton (+9 more)

### Community 86 - "PlumonCronometro"
Cohesion: 0.16
Nodes (8): PlumonCronometro, .body, .corriendo, .esRecordPersonalActual, .intentoActivo, .recientes, .textoScramble, .tiempos

### Community 87 - "handleAuth"
Cohesion: 0.24
Nodes (14): AuthEnv, body(), failure(), handleAuth(), hmac(), randomCode(), randomToken(), sendCode() (+6 more)

### Community 88 - "PaletaPlumon"
Cohesion: 0.12
Nodes (13): PaletaPlumon, .amarillo, .amarilloTexto, .azul, .fondo, .rojo, .secundario, .superficie (+5 more)

### Community 89 - "InicioProveedorCuenta"
Cohesion: 0.15
Nodes (3): InicioProveedorCuenta, AuthenticationServices, GoogleSignIn

### Community 90 - "PlumonContenedor"
Cohesion: 0.19
Nodes (7): .barraPlumon, CirculoPestanaPlumon, .body, PlumonContenedor, .barraPlumon, .body, .paleta

### Community 92 - "HorizonteEstadisticas"
Cohesion: 0.19
Nodes (11): HorizonteEstadisticas, ItemEditorial, .progreso, .promedios, .records, .resumen, .tiempos, VentanaHorizonte (+3 more)

### Community 93 - "CrearCategoriaView"
Cohesion: 0.21
Nodes (7): CrearCategoriaView, .body, .contenidoClasico, .puzzle, .textoCrearComo, EventoOption, PuzzleOption

### Community 94 - "CronometroSalaView"
Cohesion: 0.08
Nodes (31): CronometroSalaView, .body, .botonSiguienteRonda, .clasificacionArcade, .clasificacionTerminal, .esEspectador, .esperaConexionParaIniciar, .esperandoAnfitrion (+23 more)

### Community 95 - "TemporizadorSeccion"
Cohesion: 0.10
Nodes (15): AjustesDeslizador, .body, AjustesToggleFila, .body, AjustesVistaPreviaScramble, .body, AjustesVistaPreviaTimer, .body (+7 more)

### Community 96 - ".etiqueta"
Cohesion: 0.12
Nodes (24): .ajustesClasicos, .camposPlumon, .selectorCategoriaPlumon, .selectorRondasPlumon, .encabezado, .intentosPlumon, .clasificacion, .encabezado (+16 more)

### Community 97 - "TicketContenedor"
Cohesion: 0.16
Nodes (7): .interfazDiseno, HorizonteContenedor, .paleta, DockTicket, TicketContenedor, .body, .transicion

### Community 98 - "SimuladorCompetencia"
Cohesion: 0.08
Nodes (12): .body, ArchivoCompetencias, AvisoCompetencia, activa, guardado, recuperado, SimuladorCompetencia, .activa (+4 more)

### Community 99 - "ViewModifier"
Cohesion: 0.15
Nodes (6): .contenidoSuperior, .recientes, CajaMezclaTerminal, MetricasCronometroTerminal, .body, RecientesTerminal

### Community 100 - "UIKit"
Cohesion: 0.11
Nodes (8): ImagenDiagramaCompartido, .diagramaConColor, DiagramaTarjetaPlumon, cubo, imagen, DibujoDiagramaPlumon, .body, UIKit

### Community 102 - "FuenteSelectorFila"
Cohesion: 0.31
Nodes (7): FuenteSelectorFila, .body, FuenteSelectorTerminal, .body, FuenteSelectorView, .body, .filaFuenteTimer

### Community 103 - "TamanoScramble"
Cohesion: 0.17
Nodes (9): TamanoScramble, grande, .id, mediano, .nombre, pequeno, .tamanoFuente, TextoSeccion (+1 more)

### Community 104 - "TicketCronometro"
Cohesion: 0.12
Nodes (11): DialogoTicket, DigitosTicket, .body, TicketCronometro, .activo, .body, .encabezado, .paleta (+3 more)

### Community 105 - "FuenteScrambleAjuste"
Cohesion: 0.11
Nodes (19): FuenteScrambleAjuste, avenirCompacta, avenirNext, courierNew, courierNewNegrita, .especificacion, .esPredeterminado, helveticaNeue (+11 more)

### Community 106 - "TemaApp.swift"
Cohesion: 0.17
Nodes (8): Color, .textoContraste, EnvironmentValues, .temaApp, TemaAppKey, PaletaHorizonteKey, PaletaPlumonKey, PaletaRetroKey

### Community 107 - "PestanaCuvoTimer"
Cohesion: 0.11
Nodes (14): PestanaCuvoTimer, ajustes, cronometro, estadisticas, tiempos, .iconoPlumon, .idAccesibilidadPlumon, .tituloPlumon (+6 more)

### Community 108 - "PlanoEstadisticas"
Cohesion: 0.12
Nodes (13): .pantalla, GraficoPlano, .body, MetricaPlano, .body, PlanoEstadisticas, .categoria, .p (+5 more)

### Community 109 - ".font"
Cohesion: 0.09
Nodes (23): tintaPenalizacionArcade(), .cabeceraTerminal, tintaPenalizacionDiario(), .body, CuadriculaTiempos, .body, .columnas, .separacion (+15 more)

### Community 111 - "ErrorLectura"
Cohesion: 0.15
Nodes (10): ImportadorCSTimer, ErrorLectura, .errorDescription, formato, .mensaje, sesion, Metadatos, Opciones (+2 more)

### Community 112 - "PlanoContenedor"
Cohesion: 0.19
Nodes (6): BarraPlano, .body, PlanoContenedor, .body, .transicion, PulsacionIconoBarraPlano

### Community 113 - "Estado"
Cohesion: 0.21
Nodes (5): Generador3x3, Busqueda, Estado, Modelo, Rotacion

### Community 114 - "RetroEstadisticas"
Cohesion: 0.19
Nodes (10): RetroEstadisticas, .promedios, .records, .resumen, .tiempos, VentanaRetro, .id, RetroListaPromedio (+2 more)

### Community 117 - "FuenteTimerAjuste"
Cohesion: 0.11
Nodes (19): FuenteTimerAjuste, avenirCondensed, avenirNext, avenirNextMedia, dinAlternate, dinCondensed, .especificacion, .esPredeterminado (+11 more)

### Community 118 - "PaletaRetro"
Cohesion: 0.08
Nodes (28): TarjetaPromedioRetro, .bannerHero, .bloqueLista, .body, .cabecera, .colorBanner, .fondoFilaNormal, .fondoHalftone (+20 more)

### Community 119 - "SesionTimeView"
Cohesion: 0.17
Nodes (5): SesionTimeView, .contenidoClasico, .contenidoEditorial, .seleccionada, FilaSesionTicket

### Community 120 - ".body"
Cohesion: 0.33
Nodes (4): RetroNuevaSesion, .body, RetroSesiones, .body

### Community 121 - "tiempoCompactoCronometro"
Cohesion: 0.18
Nodes (14): .recientes, convertirAHoras(), EstadoTiempoReciente, estadoTiempoReciente(), mejor, normal, peor, formatoTiempo() (+6 more)

### Community 122 - "Color"
Cohesion: 0.18
Nodes (5): ChaflanPlano, colorPlano(), .body, .capas, .body

### Community 125 - "RetroCronometro"
Cohesion: 0.20
Nodes (8): .pantalla, RetroCronometro, .body, .corriendo, .intentoActivo, .textoScramble, .tiempos, .body

### Community 126 - "SalasOnlineViewModel"
Cohesion: 0.11
Nodes (10): LlaveroCuenta, .consulta, .controlesRonda, SalasOnlineViewModel, Conexion, .conexionConfirmada, .puedeIniciarPrimeraRonda, .puedeIniciarSiguienteRonda (+2 more)

### Community 127 - "tiempoCompactoCronometro"
Cohesion: 0.16
Nodes (8): HorizonteCronometro, .body, .corriendo, .intentoActivo, .recientes, .resumen, .textoScramble, .tiempos

### Community 128 - "EstadoPegatinasScramble"
Cohesion: 0.20
Nodes (3): EstadoPegatinasScramble, Generadores5x5Megaminx, Modelo

### Community 129 - "CompetenciasView"
Cohesion: 0.20
Nodes (8): CompetenciasView, .estiloHorizonte, .estiloPlumon, .estiloRetro, .fondo, .mostrarTarjeta, .rondaPendiente, .tarjeta

### Community 130 - "AjustesView"
Cohesion: 0.22
Nodes (5): AjustesView, .esperaConfigurada, .filaCuentaTerminal, .tamanoTimerConfigurado, View

### Community 131 - "ArcadeContenedor"
Cohesion: 0.21
Nodes (4): ArcadeContenedor, .barra, .body, IconoDockArcade

### Community 132 - "Corte"
Cohesion: 0.13
Nodes (14): BloqueTema, progreso, promedios, records, resumen, Corte, cabecera, esquinas (+6 more)

### Community 135 - "AjustesSalaView"
Cohesion: 0.09
Nodes (20): AjustesSalaView, .body, .estiloHorizonte, .estiloPlumon, .estiloRetro, .texto, CederAnfitrionSalaView, .body (+12 more)

### Community 136 - "ErrorLectura"
Cohesion: 0.13
Nodes (9): CryptoKit, ErrorExportacion, datosFueraDeRango, .errorDescription, LectorArchivoImportacion, ErrorLectura, demasiadoGrande, .errorDescription (+1 more)

### Community 137 - "GlifoTerminal"
Cohesion: 0.14
Nodes (11): IdiomaAjuste, chinoSimplificado, chinoTradicional, english, espanol, frances, .id, .locale (+3 more)

### Community 138 - "LogoCuvoTimerSlot"
Cohesion: 0.38
Nodes (5): .pieBranding, .firma, LogoCuvoTimerSlot, .body, .pieBranding

### Community 140 - "TarjetaCompartirClasica"
Cohesion: 0.12
Nodes (16): .paletaBloques, .acentoSecundario, .acentoTerciario, TarjetaCompartirClasica, .acentoSecundario, .acentoTerciario, .bloqueScramble, .bloqueTiempo (+8 more)

### Community 141 - "ErrorCuenta"
Cohesion: 0.29
Nodes (7): ErrorCuenta, almacenamiento, cancelado, configuracion, .errorDescription, respuesta, servidor

### Community 142 - "Find Skills"
Cohesion: 0.14
Nodes (13): Common Skill Categories, Find Skills, How to Help Users Find Skills, Step 1: Understand What They Need, Step 2: Check the Leaderboard First, Step 3: Search for Skills, Step 4: Verify Quality Before Recommending, Step 5: Present Options to the User (+5 more)

### Community 143 - "AjustesTarjetaTema"
Cohesion: 0.25
Nodes (4): AjustesTarjetaTema, .body, .superficieMiniatura, MitadDiagonalTema

### Community 144 - "FTOCore.cpp"
Cohesion: 0.07
Nodes (38): acortar(), aplicar(), Atajo, fin, inicio, pasos, Azar, buscarAtajo() (+30 more)

### Community 145 - "BotonPestanaTerminal"
Cohesion: 0.50
Nodes (3): .barraTerminal, BarraTerminal, .body

### Community 146 - "TipoPromedioEstadistico"
Cohesion: 0.09
Nodes (17): .resumen, DiarioMetrica, ModoCompartirPromedio, imagen, texto, TiemposActualesView, .body, .columnas (+9 more)

### Community 147 - "SquareOneCore.cpp"
Cohesion: 0.05
Nodes (50): Pegatina, normal, punto, rotar(), Vector, acortar(), agregar(), aplicar() (+42 more)

### Community 148 - "CuentaView.swift"
Cohesion: 0.25
Nodes (4): BotonCuentaEditorial, BotonCuentaStyle, CampoCuentaStyle, View

### Community 149 - "UIImage"
Cohesion: 0.08
Nodes (13): UIImage, LinkPresentation, DatosTiempoCompartido, ElementoImagenCompartida, EstiloTarjetaCompartir, clasico, horizonte, plumon (+5 more)

### Community 150 - "AlturaMezclaCronometro"
Cohesion: 0.08
Nodes (17): .mezcla, AlturaMezclaCronometro, CronometroView, .avisoScramble, .body, .diagrama, .diagramaTerminal, .diagramaTerminalDisponible (+9 more)

### Community 151 - "Panel"
Cohesion: 0.25
Nodes (8): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar

### Community 152 - ".body"
Cohesion: 0.25
Nodes (5): .body, EstiloInterruptorSala, InterruptorDiario, InterruptorPlano, InterruptorTicket

### Community 153 - "Sendable"
Cohesion: 0.15
Nodes (10): ImportarTiemposView, .alturaPanel, .body, .contenidoClasico, .contenidoTerminal, .sesionesNuevas, FuenteImportacion, csTimer (+2 more)

### Community 154 - "VariantePlumon"
Cohesion: 0.12
Nodes (11): Color, EnvironmentValues, .plumon, VariantePlumon, claro, .colorScheme, .icono, .id (+3 more)

### Community 155 - ".titulo"
Cohesion: 0.38
Nodes (3): .body, HorizonteTipografia, .body

### Community 156 - "PanelOrden"
Cohesion: 0.20
Nodes (8): PanelOrden, .body, .fondo, Lista, sesiones, tiempos, .opciones, .texto

### Community 157 - "IconoPuzzle"
Cohesion: 0.14
Nodes (13): BotonArcade, .contenidoArcade, IconoPuzzle, .body, .contenidoArcade, .rondasArcade, AccionRondaPlano, EstiloAccionRonda (+5 more)

### Community 158 - "Salas locales"
Cohesion: 0.33
Nodes (5): Cuentas con Apple y Google, Entorno de prueba para iPhone físico, Inicio de sesión local heredado, Recuperación de cuenta, Salas locales

### Community 160 - "TonoHorizonte"
Cohesion: 0.20
Nodes (8): .body, .body, TonoHorizonte, cielo, coral, dorado, lavanda, teal

### Community 161 - "Guía de uso"
Cohesion: 0.33
Nodes (6): Cronómetro, Estadísticas, Guía de uso, Inspección y tiempo oculto, Sesiones, Tiempos

### Community 162 - "Modo"
Cohesion: 0.40
Nodes (5): Modo, completo, encabezado, miniatura, sutil

### Community 163 - "Galería"
Cohesion: 0.40
Nodes (5): Ajustes y diagramas, Competencias simuladas, Galería, Historial, estadísticas y sesiones, Salas online y cuenta

### Community 164 - "compilerOptions"
Cohesion: 0.20
Nodes (9): compilerOptions, module, moduleResolution, noEmit, skipLibCheck, strict, target, types (+1 more)

### Community 166 - "Generación de scrambles y diagramas"
Cohesion: 0.50
Nodes (4): Categorías disponibles, Diagramas 2D, Generación de scrambles y diagramas, Motor local

### Community 167 - "Compilación y mantenimiento"
Cohesion: 0.50
Nodes (4): Compilación y mantenimiento, Comprobación de funcionamiento, Ejecutar la app, Regenerar las tablas de generación

### Community 168 - "Panel"
Cohesion: 0.22
Nodes (9): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar (+1 more)

### Community 169 - "ArchivoHistorial"
Cohesion: 0.18
Nodes (6): ArchivoHistorial, EstadoCargaHistorial, cargando, error, listo, pendiente

### Community 171 - "Tiempo"
Cohesion: 0.09
Nodes (28): .cantidadDNF, .mejorTiempo, .peorTiempo, TiemposRecientesCronometro, .fila, .ultimosTiempos, Tiempo, .esDNFDeInspeccion (+20 more)

### Community 172 - "PlumonSubrayadoForma"
Cohesion: 0.11
Nodes (27): .body, .scramble, BordeRasgadoDiario, .contenido, .progreso, .encabezado, .body, BordePlumonModifier (+19 more)

### Community 173 - "ContentView"
Cohesion: 0.10
Nodes (10): ContentView, .body, .esquemaActivo, .esquemaManual, .sigueSistema, .temaEfectivo, CuvoTimer, .body (+2 more)

### Community 174 - ".cifras"
Cohesion: 0.50
Nodes (4): TerminalFuente, media, negrita, seminegrita

### Community 176 - "Penalizaciones y cálculos"
Cohesion: 0.67
Nodes (3): Formato de una resolución individual, Fórmulas y casos límite, Penalizaciones y cálculos

### Community 178 - "Estilo"
Cohesion: 0.50
Nodes (4): Estilo, destructivo, primario, secundario

### Community 183 - "ScrambleService"
Cohesion: 0.22
Nodes (5): EstadoScramble, error, listo, preparando, ScrambleService

### Community 184 - "ErrorSala"
Cohesion: 0.17
Nodes (10): ErrorSala, codigoInvalido, configuracion, intentoEnConflicto, nombreInvalido, respuesta, rondaCerrada, salaCaducada (+2 more)

### Community 187 - "VarianteHorizonte"
Cohesion: 0.09
Nodes (19): MitadDiagonalHorizonte, TemaSelectorView, .acentoSelector, .body, .columnas, .detentes, .fondoSelector, .temaSeleccionado (+11 more)

### Community 196 - ".scramble"
Cohesion: 0.09
Nodes (16): GeneradorFTO, Puzzle, cincoPorCinco, cincoPorCincoCiegas, cuatroPorCuatro, cuatroPorCuatroCiegas, dosPorDos, fto (+8 more)

### Community 227 - "build-3x3-tables.py"
Cohesion: 0.09
Nodes (10): Giro, Giros, empaquetar(), main(), palabras(), empaquetar(), main(), empaquetar() (+2 more)

### Community 230 - "PaletaTerminal"
Cohesion: 0.10
Nodes (26): .body, PaletaTerminal, .azul, .borde, .cian, .codigo, .divisor, .elevada (+18 more)

### Community 243 - "CodingKeys"
Cohesion: 0.07
Nodes (28): CodingKeys, categoria, CodingKeys, estado, id, mediaEnMilisegundos, milisegundos, nombre (+20 more)

### Community 247 - "ArcadeCronometro"
Cohesion: 0.15
Nodes (8): ArcadeCronometro, .activo, .body, .esquinas, .marcador, .paleta, .tiempos, ArcadeDigitos

## Knowledge Gaps
- **961 isolated node(s):** `.scrambleListo`, `.estiloRetro`, `.estiloHorizonte`, `.estiloPlumon`, `.rondaActual` (+956 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1575 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **19 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TemaApp` connect `TemaApp` to `ViewModifier`, `AjustesSalaView`, `CaseIterable`, `LogoCuvoTimerSlot`, `InterruptorTerminal`, `TarjetaCompartirClasica`, `ListaTiemposView`, `AjustesTarjetaTema`, `PaletaPlano`, `UIImage`, `GeneradoresNativos`, `.opcion`, `TarjetaResumenCompetencia`, `PaletaArcade`, `ContentView`, `TarjetaPromedioClasica`, `VarianteHorizonte`, `PaletaTicket`, `RetroAjustes`, `String`, `GlifoTerminal`, `.font`, `HorizonteAjustes`, `ContenedorSalaView`, `PlumonAjustes`, `CronometroSalaView`, `ViewModifier`, `PaletaTerminal`, `TemaApp.swift`?**
  _High betweenness centrality (0.099) - this node is a cross-community bridge._
- **Are the 31 inferred relationships involving `Tiempo` (e.g. with `.recientes` and `.body`) actually correct?**
  _`Tiempo` has 31 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.scrambleListo`, `.estiloRetro`, `.estiloHorizonte` to the rest of the system?**
  _961 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `.titulo` be split into smaller, more focused modules?**
  _Cohesion score 0.09302325581395349 - nodes in this community are weakly interconnected._
- **Why does `DisenoApp` connect `DisenoApp` to `CompetenciasView`, `AjustesView`, `ViewModifier`, `AjustesSalaView`, `CaseIterable`, `View`, `CuentaView.swift`, `avg`, `Sendable`, `GeneradoresNativos`, `PanelOrden`, `.opcion`, `IconoPuzzle`, `SelectorDiseno`, `ExportarTiemposView`, `HorizonteEstilo.swift`, `TarjetaResumenCompetencia`, `CronometroCompetenciaView`, `SalasOnlineView`, `ContentView`, `VarianteHorizonte`, `ImagenScrambleView`, `Miniatura`, `RetroAjustes`, `String`, `HistorialCompetenciasView`, `GlifoTerminal`, `HorizonteAjustes`, `ContenedorSalaView`, `PlumonAjustes`, `ConfiguracionCompetenciaView`, `CronometroSalaView`, `.font`?**
  _High betweenness centrality (0.070) - this node is a cross-community bridge._
- **Are the 26 inferred relationships involving `TemaApp` (e.g. with `.body` and `.body`) actually correct?**
  _`TemaApp` has 26 INFERRED edges - model-reasoned connections that need verification._
- **Should `.body` be split into smaller, more focused modules?**
  _Cohesion score 0.14210526315789473 - nodes in this community are weakly interconnected._