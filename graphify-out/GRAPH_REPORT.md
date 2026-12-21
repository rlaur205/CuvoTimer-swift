# Graph Report - rubik-timer-swift  (2026-12-21)

## Corpus Check
- 204 files · ~219,659 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 30 file(s) not represented in the graph (top: .ttf 11, .jsonc 6, .bin 5)

## Summary
- 4951 nodes · 12765 edges · 204 communities (186 shown, 18 thin omitted)
- Extraction: 83% EXTRACTED · 17% INFERRED · 0% AMBIGUOUS · INFERRED: 2162 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `70d0d9bd`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- informe.md
- PlumonEstadisticas
- .promedio
- .texto
- ImagenScrambleView
- TemaApp
- Int
- .conectar
- TipoPromedioEstadistico
- UIKit
- InicioProveedorCuenta
- IconoBotonPlumon
- RubikViewModel
- TipoPromedioEstadistico
- DisenoApp
- EstiloTerminal.swift
- SalasOnlineView
- CuentaViewModel
- GlifoTerminal
- Alinear
- PaletaHorizonte
- .font
- provider-auth.ts
- avg
- SuperficieCronometro
- Path
- GeneradoresNativos
- Bloques
- TarjetaPlumon
- DiarioCronometro
- Final
- IconoTerminal
- ConfiguracionCompetencia
- ExportarTiemposView
- .font
- PlumonContenedor
- HorizonteEstilo.swift
- EstadoMarcaPlumon
- IconoBotonRetro
- HorizonteDetalleTiempo
- accounts.test.mjs
- View
- PaletaTerminal
- CronometroCompetenciaView
- DetalleCompetenciaView
- DetalleCompetenciaView
- index.ts
- .body
- EspecificacionFuente
- .generar
- playerStats
- DiarioContenedor
- Item
- PaletaPlano
- FormatoCompetencia
- Miniatura
- PlumonCronometro
- EstiloDiario.swift
- Forma
- ContentView
- TicketCronometro
- PaletaRetro
- CuvoTimer · Informe de uso y arquitectura
- TarjetaPromedioClasica
- RetroAjustes
- Int
- FuenteScrambleAjuste
- CompetenciaSimulada
- DisenoApp
- PlumonDetalleTiempo
- PaletaSalaClasica
- IconoPuzzle
- HorizonteAjustes
- TarjetaHorizonte
- ErrorLectura
- CaseIterable
- TarjetaCompartirClasica
- Generador4x4
- Tinta
- PlanoEstadisticas
- HorizonteCronometro
- EstadisticasSalaView
- PlanoCronometro
- PlumonAjustes
- ConfiguracionCompetenciaView
- CrearCategoriaView
- TicketEstadisticas
- handleAuth
- PaletaPlumon
- ArchivoHistorial
- SwiftUI
- .fetch
- HorizonteEstadisticas
- GeneradorFto
- CronometroSalaView
- AjustesComponentes.swift
- package.json
- GestionJugadoresSalaView
- PaletaTicket
- AjustesInicioCronometro
- CronometroSala
- ExportadorTiempos
- ContenedorSalaView
- PaletaTorneoOnline
- .cuadricula
- PanelOrden
- CodingKeys
- .aplicar
- ArcadeContenedor
- PlumonTrazos.swift
- ErrorLectura
- BarraPlano
- Estado
- RetroEstadisticas
- Codable
- Fase
- FuenteTimerAjuste
- AjustesView
- .body
- TerminalContenedor
- ArcadeCronometro
- UIKit
- Tinta
- .makeBody
- AjustesTarjetaTema
- DetalleJugadorSalaView
- rooms.test.mjs
- EstadoPegatinasScramble
- View
- FuenteAjuste
- CompetenciasView
- VariantePlumon
- AjustesInicioCronometro
- TamanoScramble
- CuadriculaTiempos
- ErrorCuenta
- PaletaArcade
- Serie
- PaletaDiario
- TicketContenedor
- HorizontePaisajeView
- Find Skills
- Panel
- FTOCore.cpp
- .opcion
- EstiloTicket.swift
- SquareOneCore.cpp
- Int
- .titulo
- TimerState
- .body
- Pestana
- SelloRetro
- verificar-categoria-salas.mjs
- .compartir
- PerforacionTicket
- DesplazamientoPestanaTerminal
- AjustesFilaValor
- .body
- Panel
- AnyTransition
- PracticaSplitsModelo
- RetroFilaTiempo
- compilerOptions
- .grano
- Tiempo
- .formatear
- .body
- scripts
- DesplazamientoDiario
- BotonRetro
- .init
- SimuladorCompetencia
- AlturaPromediosTerminal
- CirculoPestanaPlumon
- Sendable
- PanelRetro
- Panel
- Estilo
- .migrarSiEsNecesario
- .mezcla
- ScrambleService
- ErrorSala
- SalasOnlineViewModel
- ErrorLectura
- TemaSelectorView
- .body
- Modelo
- RecortePNGTicket
- ViewModifier
- PresentadorHojaTerminal
- .scramble
- MotivoDNF
- ScrambleEngineError
- Estado
- AGENTS.md
- build-3x3-tables.py
- CodingKeys

## God Nodes (most connected - your core abstractions)
1. `Tiempo` - 168 edges
2. `TemaApp` - 142 edges
3. `SalasOnlineViewModel` - 95 edges
4. `RubikViewModel` - 89 edges
5. `CronometroSalaView` - 70 edges
6. `FuenteTimerAjuste` - 63 edges
7. `PaletaArcade` - 61 edges
8. `CompetenciaSimulada` - 61 edges
9. `PaletaDiario` - 58 edges
10. `PaletaHorizonte` - 57 edges

## Surprising Connections (you probably didn't know these)
- `Modelo de datos y persistencia` --references--> `Tiempo`  [INFERRED]
  informe.md → CuvoTimer/ModeloTiempos.swift
- `Arquitectura y recorrido de una resolución` --references--> `RubikViewModel`  [INFERRED]
  informe.md → CuvoTimer/RubikAppViewModel.swift
- `.ajustesTematicos` --calls--> `CabeceraPlano`  [INFERRED]
  Competencias/AjustesSalaView.swift → Plano/EstiloPlano.swift
- `.body` --calls--> `GlifoTerminal`  [INFERRED]
  Competencias/EntradaCompetencia.swift → Terminal/IconosTerminal.swift
- `.textoSecundario` --references--> `TemaApp`  [INFERRED]
  Competencias/SalasOnlineView.swift → Ajustes/TemaApp.swift

## Import Cycles
- None detected.

## Communities (204 total, 18 thin omitted)

### Community 0 - "informe.md"
Cohesion: 0.08
Nodes (19): Cuentas con Apple y Google, Entorno de prueba para iPhone físico, Inicio de sesión local heredado, Recuperación de cuenta, Salas locales, AvisoHistorialPractica, guardado, recuperado (+11 more)

### Community 1 - "PlumonEstadisticas"
Cohesion: 0.18
Nodes (10): PlumonEstadisticas, ItemPlumon, .records, .resumen, .tiempos, VentanaPlumon, .id, PlumonListaPromedio (+2 more)

### Community 2 - ".promedio"
Cohesion: 0.11
Nodes (26): .marcador, .resumen, .metricas, .folio, .resumen, .contenidoTerminal, EstiloVisual, MetricaView (+18 more)

### Community 3 - ".texto"
Cohesion: 0.10
Nodes (23): .camposPlumon, .selectorCategoriaPlumon, .selectorRondasPlumon, .lista, .formularioTematico, .promediosPlumon, .metricas, .tituloRonda (+15 more)

### Community 4 - "ImagenScrambleView"
Cohesion: 0.10
Nodes (17): .diagramaEditorial, CapturadorDiagrama, Estado, cargando, error, listo, DiagramaSegunSolicitud, .body (+9 more)

### Community 5 - "TemaApp"
Cohesion: 0.03
Nodes (64): EnvironmentValues, .temaApp, TemaApp, .acento, arcadeClaro, arcadeOscuro, arena, atardecer (+56 more)

### Community 6 - "Int"
Cohesion: 0.06
Nodes (37): aplicarGirosTernarios(), CuboDiagramaTerminal, DibujoCuboTarjetaTerminal, .body, DibujoCuboTerminal, DibujoFTOTerminal, DibujoMegaminxTerminal, Cara (+29 more)

### Community 7 - ".conectar"
Cohesion: 0.11
Nodes (6): LlaveroCuenta, .consulta, Conexion, ResultadoGuardado, ResultadoPendiente, SalaGuardada

### Community 8 - "TipoPromedioEstadistico"
Cohesion: 0.11
Nodes (24): FilasPNGArcade, FilasTarjetaDiario, DatosPromedioCompartido, .filasMarcadas, ExportadorTextoPromedio, FilaPromedio, .id, FilaTarjetaCompartida (+16 more)

### Community 9 - "UIKit"
Cohesion: 0.33
Nodes (3): PanelTarjetaDiario, .body, UIKit

### Community 10 - "InicioProveedorCuenta"
Cohesion: 0.13
Nodes (3): InicioProveedorCuenta, AuthenticationServices, GoogleSignIn

### Community 11 - "IconoBotonPlumon"
Cohesion: 0.12
Nodes (13): .encabezado, PlumonNuevaSesion, .body, PlumonSesiones, .body, IconoBotonPlumon, .body, PlumonConfirmacion (+5 more)

### Community 12 - "RubikViewModel"
Cohesion: 0.10
Nodes (7): Sesion, RubikViewModel, .puedeEditarHistorial, .resultadoCronometro, .scrambleActual, .scrambleListo, .accionesTiempo

### Community 13 - "TipoPromedioEstadistico"
Cohesion: 0.14
Nodes (14): DetalleTiemposSheet, .detalleArcade, .detalleDiario, .detallePlano, .detalleTerminal, .encabezadoAo, MetricaConDetalle, .botonBase (+6 more)

### Community 14 - "DisenoApp"
Cohesion: 0.05
Nodes (50): BotonTarjetaCompetencia, .etiqueta, DistintivoCompetencia, .body, .color, .estiloHorizonte, .estiloRetro, FondoTarjetaCompetencia (+42 more)

### Community 15 - "EstiloTerminal.swift"
Cohesion: 0.07
Nodes (32): .contenidoTerminal, .contenidoTerminal, .listaTerminal, .barraTerminal, .vacioTerminal, AnchoPestanaTerminal, AparicionHojaTerminal, BotonPestanaTerminal (+24 more)

### Community 16 - "SalasOnlineView"
Cohesion: 0.10
Nodes (11): PanelSalaClasica, .body, SalasOnlineView, .estiloHorizonte, .estiloPlumon, .estiloRetro, .fondoSelectorSala, .formularioNativo (+3 more)

### Community 17 - "CuentaViewModel"
Cohesion: 0.14
Nodes (13): CuentaViewModel, DesafioProveedor, ProveedorCuenta, apple, google, ServicioCuenta, .baseURL, RespuestaError (+5 more)

### Community 18 - "GlifoTerminal"
Cohesion: 0.04
Nodes (47): .secciones, SeccionAjustes, AjustesFilaValor, .body, IdiomaAjuste, chinoSimplificado, chinoTradicional, english (+39 more)

### Community 19 - "Alinear"
Cohesion: 0.07
Nodes (33): Alinear, canonicas, CANT_SIM, giros_triplet, Posicion, bloques, centros, esquinas (+25 more)

### Community 20 - "PaletaHorizonte"
Cohesion: 0.05
Nodes (38): EnvironmentValues, .horizonte, .body, HorizonteFondoPintura, .body, .body, .body, .body (+30 more)

### Community 21 - ".font"
Cohesion: 0.05
Nodes (53): tintaPenalizacionArcade(), .contenidoPlano, .contenidoEditorial, .contenidoTerminal, .pantallaTerminal, .numeroRonda, .body, PenalizacionTiempo (+45 more)

### Community 22 - "provider-auth.ts"
Cohesion: 0.16
Nodes (18): fetch(), activeSession(), encoder, fail(), handleProviderAuth(), keys, nowSeconds(), parse() (+10 more)

### Community 23 - "avg"
Cohesion: 0.13
Nodes (18): TiemposPBView, .body, .columnas, .pbMo3, calcularAvg(), calcularMo3(), desviacion(), mejorTiempo() (+10 more)

### Community 24 - "SuperficieCronometro"
Cohesion: 0.09
Nodes (16): EtiquetaRecordCronometro, .body, RubikViewModel, .esRecordDelUltimoResultado, SuperficieCronometro, .area, .body, .estiloEditorial (+8 more)

### Community 25 - "Path"
Cohesion: 0.14
Nodes (7): MitadDiagonalTema, Path, puntos, PlumonTrazoMotor, SemillaPlumon, .body, .body

### Community 26 - "GeneradoresNativos"
Cohesion: 0.17
Nodes (7): GeneradoresNativos, EstadoEsquinas, MapaEsquinas, Modelo, Punto, .coordenadas, .opuesto

### Community 27 - "Bloques"
Cohesion: 0.07
Nodes (29): Bloques, distancias, estados, giros, giros_forma, id_forma, ids, libre (+21 more)

### Community 28 - "TarjetaPlumon"
Cohesion: 0.09
Nodes (20): Color, MarcoDetallePlumon, ReglaTarjetaPlumon, TarjetaPlumon, .amarillo, .azul, .body, .cuadricula (+12 more)

### Community 29 - "DiarioCronometro"
Cohesion: 0.12
Nodes (11): DiarioCronometro, .activo, .body, .diagrama, .ornamento, .paleta, .reglaOrnamento, .textoMezcla (+3 more)

### Community 30 - "Final"
Cohesion: 0.15
Nodes (10): Esquinas, estados, giros, ids, Final, anillos, distancias, giros (+2 more)

### Community 31 - "IconoTerminal"
Cohesion: 0.05
Nodes (30): IconoTerminal, ajustesSala, .ancho, arrowUpRight, back, chartBar, check, chevronRight (+22 more)

### Community 32 - "ConfiguracionCompetencia"
Cohesion: 0.18
Nodes (8): ConfiguracionCompetencia, CodingKeys, categoria, .formato, .nombresRondas, .body, .marcasPlumon, .textoMeta

### Community 33 - "ExportarTiemposView"
Cohesion: 0.09
Nodes (13): DocumentoExportacion, .readableContentTypes, ExportarTiemposView, .body, .contenidoClasico, .totalTiempos, FilaArchivoTerminal, .body (+5 more)

### Community 34 - ".font"
Cohesion: 0.16
Nodes (14): .contenidoDiario, .cabecera, .recorteMezcla, .body, .body, RegistroDiario, .body, .body (+6 more)

### Community 35 - "PlumonContenedor"
Cohesion: 0.16
Nodes (10): .barraPlumon, BarraPlumon, PestanaCuvoTimer, .iconoPlumon, .idAccesibilidadPlumon, .tituloPlumon, PlumonContenedor, .barraPlumon (+2 more)

### Community 36 - "HorizonteEstilo.swift"
Cohesion: 0.15
Nodes (14): .body, .body, Color, ConfirmacionHorizonte, .body, HorizonteEncabezado, HorizontePanel, HorizontePantalla (+6 more)

### Community 37 - "EstadoMarcaPlumon"
Cohesion: 0.14
Nodes (13): .distintivo, EstadoMarcaPlumon, campeon, clasifica, eliminado, enCurso, finalista, noClasifica (+5 more)

### Community 38 - "IconoBotonRetro"
Cohesion: 0.13
Nodes (17): .cabeceraSala, .body, .body, .body, AparienciaRetro, ConfirmacionRetro, EncabezadoRetro, .body (+9 more)

### Community 39 - "HorizonteDetalleTiempo"
Cohesion: 0.16
Nodes (8): .body, HorizonteDetalleTiempo, .body, .categoriaActual, .tiempo, HorizonteFilaTiempo, .colorTiempo, HorizonteTiempos

### Community 40 - "accounts.test.mjs"
Cohesion: 0.21
Nodes (4): freePort(), withServer(), freePort(), withServer()

### Community 41 - "View"
Cohesion: 0.17
Nodes (12): BotonCuentaEditorial, CuentaView, .body, .botonCerrarSesion, .contenido, .estiloHorizonte, .estiloPlumon, .estiloRetro (+4 more)

### Community 42 - "PaletaTerminal"
Cohesion: 0.08
Nodes (27): .barraTerminal, BarraTerminal, .body, PaletaTerminal, .azul, .borde, .cian, .codigo (+19 more)

### Community 43 - "CronometroCompetenciaView"
Cohesion: 0.10
Nodes (18): CronometroCompetenciaView, .body, Carga, .configuracion, .encabezado, .esFinal, .estiloHorizonte, .estiloPlumon (+10 more)

### Community 44 - "DetalleCompetenciaView"
Cohesion: 0.14
Nodes (15): colorEstado(), colorEstadoHorizonte(), colorEstadoRetro(), estadoTexto(), HistorialCompetenciasView, .body, .estiloRetro, .listaClasica (+7 more)

### Community 45 - "DetalleCompetenciaView"
Cohesion: 0.19
Nodes (15): corteEn(), DetalleCompetenciaView, .body, .detalleClasico, .detalleHorizonte, .detallePlumon, .detalleRetro, .fechaTexto (+7 more)

### Community 46 - "index.ts"
Cohesion: 0.07
Nodes (37): categories, DnfReason, fetch(), hasHistory(), HistoryResult, initialEditableResult(), normalizeCode(), OfflinePlayer (+29 more)

### Community 47 - ".body"
Cohesion: 0.13
Nodes (34): .body, .pantalla, ArcadePulsador, CabeceraArcade, .body, FondoArcade, .body, .cabeceraAjustes (+26 more)

### Community 48 - "EspecificacionFuente"
Cohesion: 0.27
Nodes (5): EspecificacionFuente, .nombrePostScript, postScript, .postScriptDisponible, sistema

### Community 49 - ".generar"
Cohesion: 0.19
Nodes (6): Generadores6x6y7x7, Cubo, .longitud, seis, siete, Modelo

### Community 50 - "playerStats"
Cohesion: 0.43
Nodes (6): awardRound(), emptyStats(), playerStats(), recordResult(), savePlayerStats(), undoRoundAward()

### Community 51 - "DiarioContenedor"
Cohesion: 0.15
Nodes (8): BarraDiario, .body, .margenInferior, DiarioContenedor, .barra, .body, .transicion, PestanaDiarioBoton

### Community 52 - "Item"
Cohesion: 0.09
Nodes (15): .pantalla, ArcadeEstadisticas, .tiempos, ArcadeMetrica, GraficoArcade, .body, PulsacionMetricaArcade, TrazoArcade (+7 more)

### Community 53 - "PaletaPlano"
Cohesion: 0.08
Nodes (25): colorPlano(), .body, PaletaPlano, .acento, .amarillo, .borde, .bordeSuave, .capas (+17 more)

### Community 54 - "FormatoCompetencia"
Cohesion: 0.13
Nodes (14): FormatoCompetencia, ao5, .cantidadIntentos, mo3, MetaUltimoIntento, asegurada, inalcanzable, tiempo (+6 more)

### Community 55 - "Miniatura"
Cohesion: 0.09
Nodes (19): SelectorDiseno, .body, .columnas, .cuadricula, Miniatura, arcade, clasico, diario (+11 more)

### Community 56 - "PlumonCronometro"
Cohesion: 0.15
Nodes (7): PlumonCronometro, .body, .corriendo, .esRecordPersonalActual, .intentoActivo, .textoScramble, .tiempos

### Community 57 - "EstiloDiario.swift"
Cohesion: 0.16
Nodes (11): .body, .contenidoDiario, EncabezadoSeccionDiario, .body, FuenteDiario, cursiva, negrita, regular (+3 more)

### Community 58 - "Forma"
Cohesion: 0.08
Nodes (23): Forma, cima, corte, distancia, fondo, giros, paridad, Giro (+15 more)

### Community 59 - "ContentView"
Cohesion: 0.08
Nodes (17): ContentView, .esquemaActivo, .esquemaManual, .interfazDiseno, .sigueSistema, .temaEfectivo, PestanaCuvoTimer, ajustes (+9 more)

### Community 60 - "TicketCronometro"
Cohesion: 0.13
Nodes (12): DialogoTicket, .body, DigitosTicket, .body, TicketCronometro, .activo, .body, .encabezado (+4 more)

### Community 61 - "PaletaRetro"
Cohesion: 0.11
Nodes (19): .acentoSelector, .fondoSelector, TarjetaCompartirRetro, .bannerTiempo, .body, .colorBanner, .fondoCajaScramble, .fondoHalftone (+11 more)

### Community 62 - "CuvoTimer · Informe de uso y arquitectura"
Cohesion: 0.06
Nodes (35): Ajustes, Alcance y limitaciones actuales, Arquitectura y recorrido de una resolución, Categorías disponibles, Competencias simuladas, Compilación y mantenimiento, Comprobación de funcionamiento, Contenido (+27 more)

### Community 63 - "TarjetaPromedioClasica"
Cohesion: 0.12
Nodes (13): FilaEditorialPromedio, .body, TarjetaPromedioClasica, .bloqueHero, .bloqueLista, .body, .bordeTarjeta, .colorAdvertencia (+5 more)

### Community 64 - "RetroAjustes"
Cohesion: 0.15
Nodes (9): InterruptorRetro, RetroAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, .temporizador, .texto (+1 more)

### Community 65 - "Int"
Cohesion: 0.11
Nodes (24): AccionModeracionSala, borrar, expulsar, readmitir, ErrorRemoto, EstadoSalaRemoto, JugadorModeracionSala, JugadorRonda (+16 more)

### Community 66 - "FuenteScrambleAjuste"
Cohesion: 0.11
Nodes (19): FuenteScrambleAjuste, avenirCompacta, avenirNext, courierNew, courierNewNegrita, .especificacion, .esPredeterminado, helveticaNeue (+11 more)

### Community 67 - "CompetenciaSimulada"
Cohesion: 0.14
Nodes (15): CompetenciaSimulada, .cantidadDNF, .esValida, .mejorPromedio, .mejorTiempo, .metaUltimoIntento, .peorTiempo, .resultado (+7 more)

### Community 68 - "DisenoApp"
Cohesion: 0.13
Nodes (14): CampoCuentaStyle, View, DisenoApp, arcade, clasico, diario, horizonte, .id (+6 more)

### Community 69 - "PlumonDetalleTiempo"
Cohesion: 0.09
Nodes (21): .listaPlumon, .pantalla, .body, PlumonDetalleTiempo, .body, .categoriaActual, .colorHero, .colorSubrayadoFirma (+13 more)

### Community 70 - "PaletaSalaClasica"
Cohesion: 0.08
Nodes (24): AcentoSalaAmigos, azul, coral, lavanda, menta, oro, BotonSalaClasica, DisenoApp (+16 more)

### Community 71 - "IconoPuzzle"
Cohesion: 0.09
Nodes (20): .cabecera, IconoPuzzle, .body, SesionTimeView, .body, .contenidoArcade, .contenidoClasico, .seleccionada (+12 more)

### Community 72 - "HorizonteAjustes"
Cohesion: 0.16
Nodes (11): HorizonteAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, .temporizador, .texto, HorizonteSeccion (+3 more)

### Community 73 - "TarjetaHorizonte"
Cohesion: 0.14
Nodes (11): TarjetaHorizonte, .ancho, .body, Detalle, scramble, tiempos, .divisor, .paisaje (+3 more)

### Community 74 - "ErrorLectura"
Cohesion: 0.17
Nodes (10): ImportadorTwistyTimer, ClaveSesion, ErrorLectura, .errorDescription, formato, .mensaje, nombreArchivo, LectorRespaldo (+2 more)

### Community 75 - "CaseIterable"
Cohesion: 0.11
Nodes (17): DireccionOrden, ascendente, descendente, OrdenLista, OrdenSesiones, cantidad, categoria, fecha (+9 more)

### Community 76 - "TarjetaCompartirClasica"
Cohesion: 0.11
Nodes (15): .pieBranding, .firma, FirmaTarjetaCompartida, .body, TarjetaCompartirClasica, .bloqueScramble, .bloqueTiempo, .body (+7 more)

### Community 77 - "Generador4x4"
Cohesion: 0.07
Nodes (29): Azar, Cancelacion, contexto, Cubo4, cuvo_444_generar(), Estado4, Generador4x4, Atajo (+21 more)

### Community 78 - "Tinta"
Cohesion: 0.16
Nodes (12): .recientes, Tinta, bermellon, ciruela, cobalto, esmeralda, ocre, petroleo (+4 more)

### Community 79 - "PlanoEstadisticas"
Cohesion: 0.14
Nodes (10): GraficoPlano, .body, MetricaPlano, PlanoEstadisticas, .categoria, .p, .tiempos, ReveladoPlano (+2 more)

### Community 80 - "HorizonteCronometro"
Cohesion: 0.17
Nodes (6): HorizonteCronometro, .body, .corriendo, .intentoActivo, .textoScramble, .tiempos

### Community 81 - "EstadisticasSalaView"
Cohesion: 0.13
Nodes (14): .estadisticas, .metricasPrincipales, EstadisticasSalaView, .body, .controlAlcance, .controlOrden, .estiloHorizonte, .estiloPlumon (+6 more)

### Community 82 - "PlanoCronometro"
Cohesion: 0.15
Nodes (9): DialogoPlano, .body, DigitosPlano, PlanoCronometro, .activo, .body, .encabezado, .p (+1 more)

### Community 83 - "PlumonAjustes"
Cohesion: 0.12
Nodes (11): .entrada, PlumonAjustes, .acerca, .apariencia, .body, .cuentaSeccion, .datos, .temporizador (+3 more)

### Community 84 - "ConfiguracionCompetenciaView"
Cohesion: 0.11
Nodes (16): ConfiguracionCompetenciaView, .campos, .error, .estiloHorizonte, .estiloPlumon, .estiloRetro, .formato, .iniciarBoton (+8 more)

### Community 85 - "CrearCategoriaView"
Cohesion: 0.19
Nodes (7): CrearCategoriaView, .body, .contenidoClasico, .puzzle, .textoCrearComo, EventoOption, PuzzleOption

### Community 86 - "TicketEstadisticas"
Cohesion: 0.14
Nodes (12): .contenidoTicket, GraficoTicket, .body, MetricaTicket, SelloGomaTicket, .body, TicketEstadisticas, .body (+4 more)

### Community 87 - "handleAuth"
Cohesion: 0.22
Nodes (15): AuthEnv, body(), failure(), handleAuth(), hmac(), randomCode(), randomToken(), sendCode() (+7 more)

### Community 88 - "PaletaPlumon"
Cohesion: 0.09
Nodes (17): Color, EnvironmentValues, .plumon, PaletaPlumon, .amarillo, .amarilloTexto, .azul, .fondo (+9 more)

### Community 89 - "ArchivoHistorial"
Cohesion: 0.18
Nodes (6): ArchivoHistorial, EstadoCargaHistorial, cargando, error, listo, pendiente

### Community 90 - "SwiftUI"
Cohesion: 0.06
Nodes (24): Charts, .body, EncabezadoBloqueEstadistico, .body, EstiloBloqueTema, .borde, .gradiente, FondoBloqueEstadistico (+16 more)

### Community 91 - ".fetch"
Cohesion: 0.21
Nodes (6): hashToken(), json(), Room, tokenMatches(), tournamentCompetitors(), tournamentRole()

### Community 92 - "HorizonteEstadisticas"
Cohesion: 0.15
Nodes (14): HorizonteEstadisticas, ItemEditorial, .promedios, .records, .resumen, .tiempos, VentanaHorizonte, .id (+6 more)

### Community 93 - "GeneradorFto"
Cohesion: 0.13
Nodes (17): Estado, aristas, centros_a, centros_b, esquinas, GeneradorFto, a, aristas (+9 more)

### Community 94 - "CronometroSalaView"
Cohesion: 0.08
Nodes (26): CronometroSalaView, .clasificacion, .clasificacionTerminal, .encabezado, .esEspectador, .esperaConexionParaIniciar, .esperandoAnfitrion, .estiloEditorial (+18 more)

### Community 95 - "AjustesComponentes.swift"
Cohesion: 0.10
Nodes (15): AjustesDeslizador, .body, AjustesToggleFila, .body, AjustesVistaPreviaScramble, .body, AjustesVistaPreviaTimer, .body (+7 more)

### Community 96 - "package.json"
Cohesion: 0.15
Nodes (16): dependencies, jose@^6.3.0, devDependencies, @cloudflare/workers-types@5.20261202.1, typescript@7.0.2, wrangler@4.171.0, ws@8.23.1, name (+8 more)

### Community 97 - "GestionJugadoresSalaView"
Cohesion: 0.07
Nodes (37): AccionesDialogoSala, .body, AjustesSalaView, .accionesInvitacion, .accionesSalidaTematica, .ajustesDesplazables, .ajustesNativos, .ajustesTematicos (+29 more)

### Community 98 - "PaletaTicket"
Cohesion: 0.20
Nodes (14): .body, PaletaTicket, .acento, .borde, .fondo, .hero, .secundario, .sombra (+6 more)

### Community 99 - "AjustesInicioCronometro"
Cohesion: 0.11
Nodes (12): .esperaConfigurada, .body, .contenido, .textoCompleto, .instrumento, HorizonteTipografia, .hero, RetroCronometro (+4 more)

### Community 100 - "CronometroSala"
Cohesion: 0.11
Nodes (5): CronometroSala, .scrambleListo, .body, .botonSiguienteRonda, FuenteSuperficieCronometro

### Community 102 - "ContenedorSalaView"
Cohesion: 0.11
Nodes (16): ContenedorSalaView, .contenidoSala, .cronometro, .esquemaSala, .estiloHorizonte, .estiloPlumon, .estiloRetro, .horizonteSala (+8 more)

### Community 104 - "PaletaTorneoOnline"
Cohesion: 0.22
Nodes (11): PaletaTorneoOnline, .amarillo, .coral, .diseno, .lavanda, .lima, .menta, .naranja (+3 more)

### Community 105 - ".cuadricula"
Cohesion: 0.16
Nodes (3): .contenidoSuperior, CajaMezclaTerminal, MetricasCronometroTerminal

### Community 106 - "PanelOrden"
Cohesion: 0.20
Nodes (8): PanelOrden, .body, .fondo, Lista, sesiones, tiempos, .opciones, .texto

### Community 107 - "CodingKeys"
Cohesion: 0.13
Nodes (15): CodingKeys, edicionResultado, estado, id, mediaEnMilisegundos, milisegundos, nombre, penalizacionInspeccionMasDos (+7 more)

### Community 108 - ".aplicar"
Cohesion: 0.10
Nodes (13): EstadisticasCronometroView, .body, .tiempos, convertirAHoras(), EstadoTiempoReciente, mejor, normal, peor (+5 more)

### Community 109 - "ArcadeContenedor"
Cohesion: 0.17
Nodes (7): ArcadeContenedor, .barra, .body, BarraArcade, .body, .margenInferior, IconoDockArcade

### Community 110 - "PlumonTrazos.swift"
Cohesion: 0.16
Nodes (23): .scramble, BordeRasgadoDiario, .contenido, .progreso, BordePlumonModifier, BotonPlumon, EnvironmentValues, .escalaPanelAjustes (+15 more)

### Community 111 - "ErrorLectura"
Cohesion: 0.16
Nodes (10): ImportadorCSTimer, ErrorLectura, .errorDescription, formato, .mensaje, sesion, Metadatos, Opciones (+2 more)

### Community 112 - "BarraPlano"
Cohesion: 0.15
Nodes (6): .dockFlotante, BarraPlano, .body, PlanoContenedor, .pantalla, PulsacionIconoBarraPlano

### Community 113 - "Estado"
Cohesion: 0.21
Nodes (5): Generador3x3, Busqueda, Estado, Modelo, Rotacion

### Community 114 - "RetroEstadisticas"
Cohesion: 0.18
Nodes (10): RetroEstadisticas, .promedios, .records, .resumen, .tiempos, VentanaRetro, .id, RetroListaPromedio (+2 more)

### Community 115 - "Codable"
Cohesion: 0.09
Nodes (25): EdicionResultadoSala, .masDosAplicado, .milisegundos, Penalizacion, correcto, dnf, masDos, ModoTorneo (+17 more)

### Community 117 - "FuenteTimerAjuste"
Cohesion: 0.11
Nodes (19): FuenteTimerAjuste, avenirCondensed, avenirNext, avenirNextMedia, dinAlternate, dinCondensed, .especificacion, .esPredeterminado (+11 more)

### Community 118 - "AjustesView"
Cohesion: 0.09
Nodes (15): AjustesView, .filaCuentaTerminal, .tamanoTimerConfigurado, View, CategoriasView, .cabeceraTerminal, .interfazOriginal, ListaTiemposView (+7 more)

### Community 119 - ".body"
Cohesion: 0.20
Nodes (10): .encabezado, HorizonteEtiquetaSeccion, .body, .body, TonoHorizonte, cielo, coral, dorado (+2 more)

### Community 120 - "TerminalContenedor"
Cohesion: 0.20
Nodes (5): TerminalContenedor, .barra, .body, .intentoActivo, .transicionBarra

### Community 121 - "ArcadeCronometro"
Cohesion: 0.14
Nodes (7): ArcadeCronometro, .activo, .esquinas, .paleta, .tiempos, ArcadeDigitos, .body

### Community 123 - "Tinta"
Cohesion: 0.17
Nodes (13): TemaTemporalSala, claro, oscuro, personalizado, sistema, .body, Tinta, coral (+5 more)

### Community 124 - ".makeBody"
Cohesion: 0.32
Nodes (3): EstiloInterruptorSala, InterruptorPlano, InterruptorTicket

### Community 125 - "AjustesTarjetaTema"
Cohesion: 0.20
Nodes (8): AjustesTarjetaTema, .body, .superficieMiniatura, .paletaBloques, .acentoSecundario, .acentoTerciario, .acentoSecundario, .acentoTerciario

### Community 126 - "DetalleJugadorSalaView"
Cohesion: 0.19
Nodes (9): DetalleJugadorSalaView, .bloqueMetricasPlumon, .categoriaActual, .estiloHorizonte, .estiloPlumon, .estiloRetro, .texto, .tiemposCategoria (+1 more)

### Community 127 - "rooms.test.mjs"
Cohesion: 0.15
Nodes (15): assertPurged(), attemptFor(), connect(), correct(), finishTournament(), joinPlayer(), names(), next() (+7 more)

### Community 128 - "EstadoPegatinasScramble"
Cohesion: 0.20
Nodes (3): EstadoPegatinasScramble, Generadores5x5Megaminx, Modelo

### Community 130 - "FuenteAjuste"
Cohesion: 0.25
Nodes (6): AjustesAviso, AjustesInformacionApp, .version, FuenteAjuste, .id, .nombreTerminal

### Community 131 - "CompetenciasView"
Cohesion: 0.20
Nodes (8): CompetenciasView, .estiloHorizonte, .estiloPlumon, .estiloRetro, .fondo, .mostrarTarjeta, .rondaPendiente, .tarjeta

### Community 132 - "VariantePlumon"
Cohesion: 0.20
Nodes (8): VariantePlumon, claro, .colorScheme, .icono, .id, .nombre, oscuro, sistema

### Community 133 - "AjustesInicioCronometro"
Cohesion: 0.08
Nodes (17): AjustesInicioCronometro, .mezcla, AlturaMezclaCronometro, CronometroView, .avisoScramble, .diagrama, .diagramaTerminal, .diagramaTerminalDisponible (+9 more)

### Community 134 - "TamanoScramble"
Cohesion: 0.14
Nodes (9): TamanoScramble, grande, .id, mediano, .nombre, pequeno, .tamanoFuente, TextoSeccion (+1 more)

### Community 135 - "CuadriculaTiempos"
Cohesion: 0.13
Nodes (7): CuadriculaTiempos, .columnas, .separacion, FondoTarjetaTiempo, VistaHistorialTiempo, .cabeceraTerminal, .body

### Community 136 - "ErrorCuenta"
Cohesion: 0.29
Nodes (7): ErrorCuenta, almacenamiento, cancelado, configuracion, .errorDescription, respuesta, servidor

### Community 137 - "PaletaArcade"
Cohesion: 0.05
Nodes (58): .encabezado, .textoMezcla, .body, .body, .body, .body, BotonRectangularArcade, BrilloArcade (+50 more)

### Community 138 - "Serie"
Cohesion: 0.21
Nodes (6): GraficoTerminal, .body, Serie, .primero, .rango, .ultimo

### Community 139 - "PaletaDiario"
Cohesion: 0.24
Nodes (9): .body, PaletaDiario, .borde, .fondo, .regla, .secundario, .superficie, .tema (+1 more)

### Community 140 - "TicketContenedor"
Cohesion: 0.20
Nodes (5): DockTicket, TicketContenedor, .body, .pantalla, .transicion

### Community 141 - "HorizontePaisajeView"
Cohesion: 0.20
Nodes (10): .fondoPestanaNativa, HorizontePaisajeView, .esOscura, Modo, completo, encabezado, miniatura, sutil (+2 more)

### Community 142 - "Find Skills"
Cohesion: 0.14
Nodes (13): Common Skill Categories, Find Skills, How to Help Users Find Skills, Step 1: Understand What They Need, Step 2: Check the Leaderboard First, Step 3: Search for Skills, Step 4: Verify Quality Before Recommending, Step 5: Present Options to the User (+5 more)

### Community 143 - "Panel"
Cohesion: 0.22
Nodes (9): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar (+1 more)

### Community 144 - "FTOCore.cpp"
Cohesion: 0.09
Nodes (26): acortar(), aplicar(), Atajo, fin, inicio, pasos, Azar, buscarAtajo() (+18 more)

### Community 145 - ".opcion"
Cohesion: 0.10
Nodes (17): BotonCompetencia, .body, DisenoApp, IconoSalaDiario, .body, MenuCompetirView, .accion, .confirmacionDiario (+9 more)

### Community 146 - "EstiloTicket.swift"
Cohesion: 0.13
Nodes (14): BloqueTema, progreso, promedios, records, resumen, Corte, cabecera, esquinas (+6 more)

### Community 147 - "SquareOneCore.cpp"
Cohesion: 0.05
Nodes (50): Pegatina, normal, punto, rotar(), Vector, acortar(), agregar(), aplicar() (+42 more)

### Community 148 - "Int"
Cohesion: 0.31
Nodes (3): contadorSolves(), TarjetaEstadisticasSala, View

### Community 149 - ".titulo"
Cohesion: 0.15
Nodes (20): .contenidoDiario, .contenidoDiario, TiradorArcade, .body, .contenidoArcade, .fuenteTituloAjuste, .fuente, .fuenteTitulo (+12 more)

### Community 150 - "TimerState"
Cohesion: 0.14
Nodes (8): TimerState, .enInspeccion, .estaCorriendo, Fase, inspeccion, reposo, resolucion, .intentoActivo

### Community 151 - ".body"
Cohesion: 0.25
Nodes (6): .pantalla, RetroNuevaSesion, .body, RetroSesiones, .body, RetroTiempos

### Community 152 - "Pestana"
Cohesion: 0.25
Nodes (7): Pestana, ajustes, cronometro, estadisticas, sesiones, tiempos, .titulo

### Community 153 - "SelloRetro"
Cohesion: 0.18
Nodes (6): .bloqueScramble, CajaRetro, Color, .body, SelloRetro, .body

### Community 154 - "verificar-categoria-salas.mjs"
Cohesion: 0.20
Nodes (3): base, rutaSalas, sockets

### Community 155 - ".compartir"
Cohesion: 0.09
Nodes (14): UIImage, LinkPresentation, DatosTiempoCompartido, ElementoImagenCompartida, EstiloTarjetaCompartir, clasico, horizonte, plumon (+6 more)

### Community 156 - "PerforacionTicket"
Cohesion: 0.16
Nodes (14): .contenidoTicket, .body, CodigoBarrasTicket, .body, CorteSeccionTicket, .body, FormaBoleto, FuenteTicket (+6 more)

### Community 157 - "DesplazamientoPestanaTerminal"
Cohesion: 0.25
Nodes (3): DesplazamientoPestanaTerminal, .animatableData, .transicionPantalla

### Community 158 - "AjustesFilaValor"
Cohesion: 0.31
Nodes (7): FuenteSelectorFila, .body, FuenteSelectorTerminal, .body, FuenteSelectorView, .body, .filaFuenteTimer

### Community 159 - ".body"
Cohesion: 0.28
Nodes (3): HorizonteNuevaSesion, .body, HorizonteSesiones

### Community 160 - "Panel"
Cohesion: 0.25
Nodes (8): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar

### Community 161 - "AnyTransition"
Cohesion: 0.25
Nodes (5): Animation, .terminalResorte, .terminalResorteRapido, AnyTransition, .terminalElementoLista

### Community 162 - "PracticaSplitsModelo"
Cohesion: 0.07
Nodes (30): EstadisticasSplitsView, .body, FormularioSesionSplits, .body, nombreFaseSplits(), SesionesSplitsView, .body, textoTiempoSplits() (+22 more)

### Community 163 - "RetroFilaTiempo"
Cohesion: 0.29
Nodes (6): .body, PenalizacionesRetro, .body, RetroFilaTiempo, .body, .tarjeta

### Community 164 - "compilerOptions"
Cohesion: 0.20
Nodes (9): compilerOptions, module, moduleResolution, noEmit, skipLibCheck, strict, target, types (+1 more)

### Community 166 - "Tiempo"
Cohesion: 0.09
Nodes (24): .recientes, .recientes, TiemposRecientesCronometro, .fila, .ultimosTiempos, Tiempo, CodingKeys, categoria (+16 more)

### Community 169 - ".body"
Cohesion: 0.33
Nodes (5): .pantalla, DiarioEstadisticas, .body, .paleta, .tiempos

### Community 170 - "scripts"
Cohesion: 0.33
Nodes (6): scripts, dev, migrate:local, test, typecheck, verify:rooms

### Community 171 - "DesplazamientoDiario"
Cohesion: 0.29
Nodes (4): .transicion, DesplazamientoDiario, .animatableData, .transicion

### Community 172 - "BotonRetro"
Cohesion: 0.20
Nodes (17): BotonCuentaStyle, BotonArcade, .botonSalirTematico, .body, .accionCeder, .body, .controlesRonda, BotonReiniciarCompetencia (+9 more)

### Community 174 - "SimuladorCompetencia"
Cohesion: 0.09
Nodes (13): .body, ArchivoCompetencias, AvisoCompetencia, activa, guardado, recuperado, SimuladorCompetencia, .activa (+5 more)

### Community 175 - "AlturaPromediosTerminal"
Cohesion: 0.15
Nodes (3): AjusteScrambleSala, AlturaPromediosTerminal, .animatableData

### Community 177 - "Sendable"
Cohesion: 0.10
Nodes (15): ImportarTiemposView, .alturaPanel, .body, .contenidoClasico, .contenidoTerminal, .sesionesNuevas, CryptoKit, FuenteImportacion (+7 more)

### Community 179 - "Panel"
Cohesion: 0.22
Nodes (9): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar (+1 more)

### Community 180 - "Estilo"
Cohesion: 0.50
Nodes (4): Estilo, destructivo, primario, secundario

### Community 183 - "ScrambleService"
Cohesion: 0.11
Nodes (8): .menuCategoriasTerminal, Foundation, ScrambleEngine, EstadoScramble, error, listo, preparando, ScrambleService

### Community 184 - "ErrorSala"
Cohesion: 0.12
Nodes (15): ErrorSala, accesoGuardado, codigoInvalido, configuracion, expulsado, formatoTorneoInvalido, intentoEnConflicto, nombreInvalido (+7 more)

### Community 185 - "SalasOnlineViewModel"
Cohesion: 0.09
Nodes (13): ParticipanteSala, SalaOnline, .competidores, SalasOnlineViewModel, .candidatosAnfitrion, .conexionConfirmada, IntentoVivo, PeticionEstado (+5 more)

### Community 186 - "ErrorLectura"
Cohesion: 0.22
Nodes (7): ErrorExportacion, datosFueraDeRango, .errorDescription, ErrorLectura, demasiadoGrande, .errorDescription, .mensaje

### Community 187 - "TemaSelectorView"
Cohesion: 0.09
Nodes (16): MitadDiagonalHorizonte, TemaSelectorView, .body, .columnas, .detentes, .temaSeleccionado, .temaVisible, .selectorTemaClasico (+8 more)

### Community 188 - ".body"
Cohesion: 0.16
Nodes (8): DiarioMetrica, .body, GraficoProgresoDiario, .body, DatosGraficoDiario, TrazadoProgresoDiario, .animatableData, .body

### Community 189 - "Modelo"
Cohesion: 0.06
Nodes (33): Camino, cubo(), cuvo_bld_ajuste3(), cuvo_bld_formatear(), formatear(), Giro, Giro4, ancho (+25 more)

### Community 190 - "RecortePNGTicket"
Cohesion: 0.19
Nodes (5): FormaPNGTicket, RecortePNGTicket, TarjetaCompartirTicket, .body, .insignia

### Community 193 - "ViewModifier"
Cohesion: 0.10
Nodes (23): .estadoTorneo, .progresoRonda, .historialTorneos, ClasificacionTorneoOnlineView, .body, ConfigurarTorneoOnlineView, .body, DatoTematicoTorneo (+15 more)

### Community 194 - "PresentadorHojaTerminal"
Cohesion: 0.36
Nodes (3): MovimientoHojaTerminal, PresentadorHojaTerminal, Coordinador

### Community 196 - ".scramble"
Cohesion: 0.09
Nodes (16): GeneradorFTO, Puzzle, cincoPorCinco, cincoPorCincoCiegas, cuatroPorCuatro, cuatroPorCuatroCiegas, dosPorDos, fto (+8 more)

### Community 200 - "MotivoDNF"
Cohesion: 0.67
Nodes (3): MotivoDNF, inspeccion, interrumpido

### Community 201 - "ScrambleEngineError"
Cohesion: 0.08
Nodes (8): Generador4x4, GeneradorPyraminx, Modelo, GeneradorSquareOne, ScrambleEngineError, .errorDescription, generacion, recursosNoEncontrados

### Community 204 - "Estado"
Cohesion: 0.33
Nodes (6): Estado, inspeccionando, listo, .orden, resolviendo, terminado

### Community 227 - "build-3x3-tables.py"
Cohesion: 0.11
Nodes (8): empaquetar(), main(), palabras(), empaquetar(), main(), empaquetar(), main(), palabras()

### Community 243 - "CodingKeys"
Cohesion: 0.06
Nodes (32): ClaveAnterior, edicionTorneo, CodingKeys, resultados, siguienteAntesDe, version, CodingKeys, categoria (+24 more)

## Knowledge Gaps
- **1042 isolated node(s):** `sistema`, `personalizado`, `.estiloRetro`, `.estiloHorizonte`, `.estiloPlumon` (+1037 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1719 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **18 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Tiempo` connect `Tiempo` to `PlumonEstadisticas`, `.promedio`, `.texto`, `ImagenScrambleView`, `CuadriculaTiempos`, `TipoPromedioEstadistico`, `Serie`, `RubikViewModel`, `TipoPromedioEstadistico`, `DisenoApp`, `.font`, `avg`, `.body`, `.compartir`, `DiarioCronometro`, `ConfiguracionCompetencia`, `PracticaSplitsModelo`, `RetroFilaTiempo`, `HorizonteDetalleTiempo`, `.body`, `CronometroCompetenciaView`, `DetalleCompetenciaView`, `SimuladorCompetencia`, `Sendable`, `Item`, `FormatoCompetencia`, `PlumonCronometro`, `.body`, `PaletaRetro`, `CuvoTimer · Informe de uso y arquitectura`, `TicketCronometro`, `CompetenciaSimulada`, `PlumonDetalleTiempo`, `CaseIterable`, `TarjetaCompartirClasica`, `Tinta`, `PlanoEstadisticas`, `HorizonteCronometro`, `PlanoCronometro`, `TicketEstadisticas`, `SwiftUI`, `HorizonteEstadisticas`, `AjustesInicioCronometro`, `CronometroSala`, `.cuadricula`, `.aplicar`, `RetroEstadisticas`, `Codable`, `AjustesView`, `ArcadeCronometro`, `DetalleJugadorSalaView`?**
  _High betweenness centrality (0.074) - this node is a cross-community bridge._
- **Are the 31 inferred relationships involving `Tiempo` (e.g. with `.recientes` and `.body`) actually correct?**
  _`Tiempo` has 31 INFERRED edges - model-reasoned connections that need verification._
- **What connects `sistema`, `personalizado`, `.estiloRetro` to the rest of the system?**
  _1042 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `informe.md` be split into smaller, more focused modules?**
  _Cohesion score 0.07671957671957672 - nodes in this community are weakly interconnected._
- **Why does `TemaApp` connect `TemaApp` to `PaletaArcade`, `PaletaDiario`, `DisenoApp`, `EstiloTerminal.swift`, `SalasOnlineView`, `.opcion`, `GlifoTerminal`, `.titulo`, `GeneradoresNativos`, `.compartir`, `PracticaSplitsModelo`, `PaletaTerminal`, `BotonRetro`, `.init`, `PaletaPlano`, `SalasOnlineViewModel`, `TemaSelectorView`, `ContentView`, `TarjetaPromedioClasica`, `RetroAjustes`, `PaletaSalaClasica`, `IconoPuzzle`, `HorizonteAjustes`, `CaseIterable`, `TarjetaCompartirClasica`, `PlumonAjustes`, `GestionJugadoresSalaView`, `PaletaTicket`, `ContenedorSalaView`, `.cuadricula`, `Codable`, `AjustesView`, `Tinta`, `AjustesTarjetaTema`?**
  _High betweenness centrality (0.069) - this node is a cross-community bridge._
- **Are the 33 inferred relationships involving `TemaApp` (e.g. with `.body` and `.body`) actually correct?**
  _`TemaApp` has 33 INFERRED edges - model-reasoned connections that need verification._
- **Should `.promedio` be split into smaller, more focused modules?**
  _Cohesion score 0.10569105691056911 - nodes in this community are weakly interconnected._