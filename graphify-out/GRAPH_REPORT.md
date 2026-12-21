# Graph Report - rubik-timer-swift  (2026-12-21)

## Corpus Check
- 206 files · ~220,355 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 30 file(s) not represented in the graph (top: .ttf 11, .jsonc 6, .bin 5)

## Summary
- 4995 nodes · 12818 edges · 205 communities (184 shown, 21 thin omitted)
- Extraction: 83% EXTRACTED · 17% INFERRED · 0% AMBIGUOUS · INFERRED: 2161 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `31ab89ea`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- informe.md
- PlumonEstadisticas
- .promedio
- PlumonSubrayadoForma
- .aplicar
- TemaApp
- Int
- .conectar
- TipoPromedioEstadistico
- InicioProveedorCuenta
- Miniatura
- TarjetaRondaCompetencia
- RubikViewModel
- IconoPuzzle
- DisenoApp
- ViewModifier
- SalasOnlineView
- CuentaViewModel
- GlifoTerminal
- Alinear
- PaletaHorizonte
- .texto
- provider-auth.ts
- avg
- SuperficieCronometro
- Path
- GeneradoresNativos
- Bloques
- TarjetaPlumon
- PlanoCronometro
- Final
- IconoTerminal
- SwiftUI
- ExportarTiemposView
- PaletaDiario
- PlumonPanel
- HorizonteEstilo.swift
- EstadoMarcaPlumon
- RetroContenedor
- HorizonteDetalleTiempo
- accounts.test.mjs
- View
- PaletaTerminal
- CronometroCompetenciaView
- DetalleCompetenciaView
- Item
- index.ts
- .body
- EspecificacionFuente
- .generar
- playerStats
- DiarioContenedor
- Foundation
- PaletaPlano
- Fase
- PlumonContenedor
- PlumonCronometro
- SelloRetro
- Forma
- ContentView
- TicketCronometro
- PaletaRetro
- CuvoTimer · Informe de uso y arquitectura
- TarjetaPromedioClasica
- RetroAjustes
- JugadorRonda
- FuenteScrambleAjuste
- CompetenciaSimulada
- DisenoApp
- PlumonDetalleTiempo
- TemporizadorSeccion
- SesionTimeView
- HorizonteAjustes
- TarjetaHorizonte
- ErrorLectura
- PenalizacionTiempo
- TarjetaCompartirClasica
- Generador4x4
- PaletaSalaClasica
- VarianteHorizonte
- HorizonteCronometro
- DetalleJugadorSalaView
- FilaSesionPlano
- PlumonAjustes
- ConfiguracionCompetenciaView
- CrearCategoriaView
- TarjetaEstadoVacio
- handleAuth
- PaletaPlumon
- ArcadeCronometro
- EstiloBloqueTema
- .fetch
- HorizonteEstadisticas
- GeneradorFto
- CronometroSalaView
- AjustesComponentes.swift
- package.json
- GestionJugadoresSalaView
- Tinta
- ConfiguracionCompetencia
- CronometroSala
- ExportadorTiempos
- AlturaPromediosTerminal
- AnchoPestanaTerminal
- AjustesInicioCronometro
- .cuadricula
- PaletaTicket
- formatoTiempo
- PaletaTorneoOnline
- ArcadeContenedor
- PlumonTrazos.swift
- ErrorLectura
- BarraPlano
- Estado
- RetroEstadisticas
- Codable
- .body
- FuenteTimerAjuste
- PestanaTerminal
- TonoHorizonte
- TerminalContenedor
- CodingKeys
- UIKit
- PerforacionTicket
- ArchivoHistorial
- Identifiable
- String
- rooms.test.mjs
- EstadoPegatinasScramble
- .body
- Panel
- TiempoDetalleView
- VariantePlumon
- LlaveroCuenta
- TamanoScramble
- TrazadoProgresoDiario
- ErrorCuenta
- PaletaArcade
- puntos
- IdiomaAjuste
- TicketContenedor
- EstadisticasCronometroView
- Find Skills
- .formatear
- FTOCore.cpp
- MenuCompetirView
- EstiloTicket.swift
- SquareOneCore.cpp
- .selector
- .font
- TimerState
- PanelOrden
- Pestana
- .seleccionar
- verificar-categoria-salas.mjs
- .compartir
- .init
- AlturaMezclaCronometro
- AjustesFilaValor
- AjustesTarjetaTema
- Panel
- CifrasTarjetaArcade
- PracticaSplitsModelo
- RetroCronometro
- compilerOptions
- AvisoCompetencia
- Tiempo
- Guía de uso
- cambiarPantallaTerminal
- scripts
- PresionBarraTerminal
- RubikAppViewModel.swift
- Modelo
- SimuladorCompetencia
- Estilo
- Estado
- Sendable
- IconoBotonRetro
- ListaTiemposView
- CuvoTimer
- ImagenScrambleView
- ScrambleService
- ErrorSala
- .leer
- TemaSelectorView
- MezclasCiegasCore.cpp
- RecortePNGTicket
- ViewModifier
- EstiloTerminal.swift
- BotonRetro
- .scramble
- .medidaElegida
- .digito
- AjustesAviso
- Conexion
- ScrambleEngineError
- HorizontePaisajeView
- TicketEstadisticas
- .init
- AGENTS.md
- build-3x3-tables.py
- CodingKeys

## God Nodes (most connected - your core abstractions)
1. `Tiempo` - 168 edges
2. `TemaApp` - 142 edges
3. `SalasOnlineViewModel` - 95 edges
4. `RubikViewModel` - 75 edges
5. `CronometroSalaView` - 70 edges
6. `FuenteTimerAjuste` - 63 edges
7. `PaletaArcade` - 61 edges
8. `CompetenciaSimulada` - 61 edges
9. `PaletaHorizonte` - 58 edges
10. `PaletaDiario` - 58 edges

## Surprising Connections (you probably didn't know these)
- `Modelo de datos y persistencia` --references--> `Tiempo`  [INFERRED]
  informe.md → CuvoTimer/ModeloTiempos.swift
- `Arquitectura y recorrido de una resolución` --references--> `RubikViewModel`  [INFERRED]
  informe.md → CuvoTimer/RubikAppViewModel.swift
- `Arquitectura y recorrido de una resolución` --references--> `RetroContenedor`  [INFERRED]
  informe.md → Retro/RetroContenedor.swift
- `.listaDiario` --calls--> `.acento`  [INFERRED]
  Competencias/HistorialCompetenciasView.swift → Horizonte/HorizonteEstilo.swift
- `.totalTiempos` --references--> `RubikViewModel`  [INFERRED]
  Ajustes/Pantallas/ExportarTiemposView.swift → CuvoTimer/RubikAppViewModel.swift

## Import Cycles
- None detected.

## Communities (205 total, 21 thin omitted)

### Community 0 - "informe.md"
Cohesion: 0.08
Nodes (17): Cuentas con Apple y Google, Entorno de prueba para iPhone físico, Inicio de sesión local heredado, Recuperación de cuenta, Salas locales, Documentación de CuvoTimer, Ajustes y diagramas, Competencias simuladas (+9 more)

### Community 1 - "PlumonEstadisticas"
Cohesion: 0.17
Nodes (12): PlumonEstadisticas, ItemPlumon, .promedios, .records, .resumen, .tiempos, VentanaPlumon, .id (+4 more)

### Community 2 - ".promedio"
Cohesion: 0.11
Nodes (25): .marcador, .metricas, .folio, .resumen, DiarioMetrica, .contenidoTerminal, EstiloVisual, MetricaView (+17 more)

### Community 3 - "PlumonSubrayadoForma"
Cohesion: 0.10
Nodes (26): .selectorCategoriaPlumon, .selectorRondasPlumon, .encabezado, .clasificacion, .promediosPlumon, .metricas, .tituloRonda, .instrumento (+18 more)

### Community 4 - ".aplicar"
Cohesion: 0.14
Nodes (18): .intentos, corteEn(), DetalleCompetenciaView, .body, .detalleClasico, .detalleHorizonte, .detallePlumon, .detalleRetro (+10 more)

### Community 5 - "TemaApp"
Cohesion: 0.03
Nodes (65): EnvironmentValues, .temaApp, TemaApp, .acento, arcadeClaro, arcadeOscuro, arena, atardecer (+57 more)

### Community 6 - "Int"
Cohesion: 0.06
Nodes (37): aplicarGirosTernarios(), CuboDiagramaTerminal, DibujoCuboTarjetaTerminal, .body, DibujoCuboTerminal, DibujoFTOTerminal, DibujoMegaminxTerminal, Cara (+29 more)

### Community 7 - ".conectar"
Cohesion: 0.10
Nodes (8): SalasOnlineViewModel, .candidatosAnfitrion, .conexionConfirmada, .puedeIniciarPrimeraRonda, .puedeIniciarSiguienteRonda, .puedeRepetirTorneo, .rutaSalas, SalaGuardada

### Community 8 - "TipoPromedioEstadistico"
Cohesion: 0.12
Nodes (18): DatosPromedioCompartido, .filasMarcadas, ExportadorTextoPromedio, extremosPromedio(), FilaPromedio, .id, FilaTarjetaCompartida, GeneradorImagenPromedio (+10 more)

### Community 9 - "InicioProveedorCuenta"
Cohesion: 0.13
Nodes (3): InicioProveedorCuenta, AuthenticationServices, GoogleSignIn

### Community 10 - "Miniatura"
Cohesion: 0.09
Nodes (18): SelectorDiseno, .columnas, .cuadricula, Miniatura, arcade, clasico, diario, .diseno (+10 more)

### Community 11 - "TarjetaRondaCompetencia"
Cohesion: 0.12
Nodes (16): TarjetaRondaCompetencia, .clasifica, .colorSecundario, .colorTexto, .corte, .editable, .encabezado, .estiloHorizonte (+8 more)

### Community 12 - "RubikViewModel"
Cohesion: 0.09
Nodes (7): .interfazOriginal, Sesion, RubikViewModel, .puedeEditarHistorial, .resultadoCronometro, .scrambleActual, .scrambleListo

### Community 13 - "IconoPuzzle"
Cohesion: 0.06
Nodes (32): .cabecera, .contenidoPlano, IconoPuzzle, .body, .cabecera, .cabecera, .detallePlano, .cabecera (+24 more)

### Community 14 - "DisenoApp"
Cohesion: 0.07
Nodes (35): BotonTarjetaCompetencia, .etiqueta, DistintivoCompetencia, .body, .color, .estiloHorizonte, .estiloRetro, FondoTarjetaCompetencia (+27 more)

### Community 15 - "ViewModifier"
Cohesion: 0.19
Nodes (8): AparicionHojaTerminal, CeldaSelectorTerminal, FondoHojaTerminal, HojaTerminalVisible, PanelAncladoTerminal, SelectorVarianteTerminal, .body, View

### Community 16 - "SalasOnlineView"
Cohesion: 0.11
Nodes (13): PanelSalaClasica, .body, SalasOnlineView, .estiloHorizonte, .estiloPlumon, .estiloRetro, .fondoSelectorSala, .formularioNativo (+5 more)

### Community 17 - "CuentaViewModel"
Cohesion: 0.15
Nodes (11): CuentaViewModel, DesafioProveedor, ProveedorCuenta, apple, google, ServicioCuenta, .baseURL, RespuestaError (+3 more)

### Community 18 - "GlifoTerminal"
Cohesion: 0.05
Nodes (41): AjustesView, .filaCuentaTerminal, .secciones, SeccionAjustes, View, AjustesFilaValor, .body, .body (+33 more)

### Community 19 - "Alinear"
Cohesion: 0.07
Nodes (33): Alinear, canonicas, CANT_SIM, giros_triplet, Posicion, bloques, centros, esquinas (+25 more)

### Community 20 - "PaletaHorizonte"
Cohesion: 0.06
Nodes (33): EnvironmentValues, .horizonte, .body, .body, PaletaHorizonte, .acento, .advertencia, .borde (+25 more)

### Community 21 - ".texto"
Cohesion: 0.11
Nodes (13): AlineacionTiempoCuadricula, CuadriculaTiempos, .body, .columnas, .separacion, FondoTarjetaTiempo, PosicionTiempoCuadricula, .body (+5 more)

### Community 22 - "provider-auth.ts"
Cohesion: 0.16
Nodes (18): fetch(), activeSession(), encoder, fail(), handleProviderAuth(), keys, nowSeconds(), parse() (+10 more)

### Community 23 - "avg"
Cohesion: 0.15
Nodes (16): TiemposPBView, .body, .columnas, .pbMo3, calcularAvg(), calcularMo3(), desviacion(), mejorVentanaPB() (+8 more)

### Community 24 - "SuperficieCronometro"
Cohesion: 0.11
Nodes (13): EtiquetaRecordCronometro, .body, SuperficieCronometro, .area, .body, .estiloEditorial, .gestoInicio, .inspeccionActivada (+5 more)

### Community 25 - "Path"
Cohesion: 0.13
Nodes (5): MitadDiagonalTema, Path, PlumonTrazoMotor, SemillaPlumon, .body

### Community 26 - "GeneradoresNativos"
Cohesion: 0.17
Nodes (7): GeneradoresNativos, EstadoEsquinas, MapaEsquinas, Modelo, Punto, .coordenadas, .opuesto

### Community 27 - "Bloques"
Cohesion: 0.07
Nodes (29): Bloques, distancias, estados, giros, giros_forma, id_forma, ids, libre (+21 more)

### Community 28 - "TarjetaPlumon"
Cohesion: 0.09
Nodes (20): Color, MarcoDetallePlumon, ReglaTarjetaPlumon, TarjetaPlumon, .amarillo, .azul, .body, .cuadricula (+12 more)

### Community 29 - "PlanoCronometro"
Cohesion: 0.17
Nodes (7): DialogoPlano, DigitosPlano, PlanoCronometro, .activo, .body, .p, .tiempos

### Community 30 - "Final"
Cohesion: 0.15
Nodes (10): Esquinas, estados, giros, ids, Final, anillos, distancias, giros (+2 more)

### Community 31 - "IconoTerminal"
Cohesion: 0.06
Nodes (32): .body, Forma, IconoTerminal, ajustesSala, .ancho, arrowUpRight, back, chartBar (+24 more)

### Community 32 - "SwiftUI"
Cohesion: 0.12
Nodes (6): AjustesDesplazables, .body, DatosSeccion, .body, Charts, SwiftUI

### Community 33 - "ExportarTiemposView"
Cohesion: 0.10
Nodes (10): DocumentoExportacion, .readableContentTypes, ExportarTiemposView, .body, .contenidoClasico, .totalTiempos, FormatoExportacion, csTimer (+2 more)

### Community 34 - "PaletaDiario"
Cohesion: 0.04
Nodes (63): .pantalla, DiarioCronometro, .activo, .cabecera, .diagrama, .ornamento, .paleta, .recorteMezcla (+55 more)

### Community 35 - "PlumonPanel"
Cohesion: 0.17
Nodes (6): PlumonNuevaSesion, .body, PlumonSesiones, .body, PlumonPanel, .body

### Community 36 - "HorizonteEstilo.swift"
Cohesion: 0.12
Nodes (21): .body, .body, .body, .body, .encabezado, Color, ConfirmacionHorizonte, .body (+13 more)

### Community 37 - "EstadoMarcaPlumon"
Cohesion: 0.13
Nodes (14): .estadoFinal, .distintivo, EstadoMarcaPlumon, campeon, clasifica, eliminado, enCurso, finalista (+6 more)

### Community 38 - "RetroContenedor"
Cohesion: 0.18
Nodes (9): BarraRetro, .body, PestanaCuvoTimer, .icono, .titulo, RetroContenedor, .barra, .body (+1 more)

### Community 39 - "HorizonteDetalleTiempo"
Cohesion: 0.17
Nodes (9): .body, HorizonteDetalleTiempo, .body, .categoriaActual, .tiempo, HorizonteFilaTiempo, .colorTiempo, HorizonteTiempos (+1 more)

### Community 40 - "accounts.test.mjs"
Cohesion: 0.21
Nodes (4): freePort(), withServer(), freePort(), withServer()

### Community 41 - "View"
Cohesion: 0.15
Nodes (12): CuentaView, .body, .botonCerrarSesion, .contenido, .estiloHorizonte, .estiloPlumon, .estiloRetro, .formularioNombre (+4 more)

### Community 42 - "PaletaTerminal"
Cohesion: 0.10
Nodes (24): PaletaTerminal, .azul, .borde, .cian, .codigo, .divisor, .elevada, .fondo (+16 more)

### Community 43 - "CronometroCompetenciaView"
Cohesion: 0.07
Nodes (20): CronometroCompetenciaView, .body, Carga, .configuracion, .diagramaEditorial, .esFinal, .estiloHorizonte, .estiloPlumon (+12 more)

### Community 44 - "DetalleCompetenciaView"
Cohesion: 0.14
Nodes (15): colorEstado(), colorEstadoHorizonte(), colorEstadoRetro(), estadoTexto(), HistorialCompetenciasView, .body, .estiloRetro, .listaClasica (+7 more)

### Community 45 - "Item"
Cohesion: 0.16
Nodes (8): EntradaPanelEstadisticoTerminal, Item, .id, grafica(), .progreso, .body, TrazoTicket, .animatableData

### Community 46 - "index.ts"
Cohesion: 0.07
Nodes (37): categories, DnfReason, fetch(), hasHistory(), HistoryResult, initialEditableResult(), normalizeCode(), OfflinePlayer (+29 more)

### Community 47 - ".body"
Cohesion: 0.10
Nodes (40): .body, .cabeceraTematica, .pantalla, ArcadePulsador, CabeceraArcade, .body, DialogoArcade, FondoArcade (+32 more)

### Community 48 - "EspecificacionFuente"
Cohesion: 0.16
Nodes (8): EspecificacionFuente, .nombrePostScript, postScript, .postScriptDisponible, sistema, FuenteAjuste, .id, .nombreTerminal

### Community 49 - ".generar"
Cohesion: 0.21
Nodes (6): Generadores6x6y7x7, Cubo, .longitud, seis, siete, Modelo

### Community 50 - "playerStats"
Cohesion: 0.43
Nodes (6): awardRound(), emptyStats(), playerStats(), recordResult(), savePlayerStats(), undoRoundAward()

### Community 51 - "DiarioContenedor"
Cohesion: 0.10
Nodes (12): .transicion, .dockFlotante, BarraDiario, .margenInferior, DesplazamientoDiario, .animatableData, DiarioContenedor, .barra (+4 more)

### Community 52 - "Foundation"
Cohesion: 0.14
Nodes (7): Foundation, EstadoCargaHistorial, cargando, error, listo, pendiente, RespaldoTwistyTimer

### Community 53 - "PaletaPlano"
Cohesion: 0.06
Nodes (33): .body, PaletaPlano, .acento, .amarillo, .borde, .bordeSuave, .cian, .coral (+25 more)

### Community 55 - "PlumonContenedor"
Cohesion: 0.15
Nodes (11): .barraPlumon, BarraPlumon, .body, PestanaCuvoTimer, .iconoPlumon, .idAccesibilidadPlumon, .tituloPlumon, PlumonContenedor (+3 more)

### Community 56 - "PlumonCronometro"
Cohesion: 0.16
Nodes (7): PlumonCronometro, .body, .corriendo, .esRecordPersonalActual, .intentoActivo, .recientes, .tiempos

### Community 57 - "SelloRetro"
Cohesion: 0.20
Nodes (8): .bloqueScramble, .body, RetroListaPromedio, .esAo, .extremos, .body, SelloRetro, .body

### Community 58 - "Forma"
Cohesion: 0.08
Nodes (23): Forma, cima, corte, distancia, fondo, giros, paridad, Giro (+15 more)

### Community 59 - "ContentView"
Cohesion: 0.11
Nodes (14): ContentView, .esquemaActivo, .esquemaManual, .interfazDiseno, .sigueSistema, .temaEfectivo, PestanaCuvoTimer, ajustes (+6 more)

### Community 60 - "TicketCronometro"
Cohesion: 0.15
Nodes (10): DialogoTicket, DigitosTicket, .body, TicketCronometro, .activo, .body, .encabezado, .paleta (+2 more)

### Community 61 - "PaletaRetro"
Cohesion: 0.08
Nodes (28): .acentoSelector, .fondoSelector, TarjetaPromedioRetro, .bannerHero, .bloqueLista, .body, .colorBanner, .fondoFilaNormal (+20 more)

### Community 62 - "CuvoTimer · Informe de uso y arquitectura"
Cohesion: 0.10
Nodes (21): Ajustes, Alcance y limitaciones actuales, Arquitectura y recorrido de una resolución, Categorías disponibles, Competencias simuladas, Compilación y mantenimiento, Comprobación de funcionamiento, Contenido (+13 more)

### Community 63 - "TarjetaPromedioClasica"
Cohesion: 0.09
Nodes (18): .paletaBloques, FilaEditorialPromedio, .body, TarjetaPromedioClasica, .acentoSecundario, .acentoTerciario, .bloqueHero, .bloqueLista (+10 more)

### Community 64 - "RetroAjustes"
Cohesion: 0.15
Nodes (9): InterruptorRetro, RetroAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, .temporizador, .texto (+1 more)

### Community 65 - "JugadorRonda"
Cohesion: 0.13
Nodes (17): AccionModeracionSala, borrar, expulsar, readmitir, ErrorRemoto, EstadoSalaRemoto, JugadorModeracionSala, PaginaHistorialSala (+9 more)

### Community 66 - "FuenteScrambleAjuste"
Cohesion: 0.11
Nodes (19): FuenteScrambleAjuste, avenirCompacta, avenirNext, courierNew, courierNewNegrita, .especificacion, .esPredeterminado, helveticaNeue (+11 more)

### Community 67 - "CompetenciaSimulada"
Cohesion: 0.13
Nodes (15): CompetenciaSimulada, .esValida, .mejorPromedio, .metaUltimoIntento, .resultado, .rondaActual, .rondaListaParaConfirmar, .tiempos (+7 more)

### Community 68 - "DisenoApp"
Cohesion: 0.08
Nodes (23): BotonCuentaStyle, CampoCuentaStyle, View, .accionIlustradaTorneo, .arteTorneoOnline, .fuenteTituloTorneo, DisenoTorneoOnlineKey, EnvironmentValues (+15 more)

### Community 69 - "PlumonDetalleTiempo"
Cohesion: 0.12
Nodes (14): .pantalla, PlumonDetalleTiempo, .categoriaActual, .colorHero, .colorSubrayadoFirma, .esMejor, .tiempo, PlumonFilaTiempo (+6 more)

### Community 70 - "TemporizadorSeccion"
Cohesion: 0.20
Nodes (5): AjustesToggleFila, .body, TemporizadorSeccion, .body, .textoTiempoEspera

### Community 71 - "SesionTimeView"
Cohesion: 0.15
Nodes (6): CategoriasView, SesionTimeView, .body, .contenidoClasico, .seleccionada, .pantalla

### Community 72 - "HorizonteAjustes"
Cohesion: 0.09
Nodes (20): HorizonteAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, Panel, cuenta, exportar (+12 more)

### Community 73 - "TarjetaHorizonte"
Cohesion: 0.13
Nodes (11): TarjetaHorizonte, .ancho, .body, Detalle, scramble, tiempos, .divisor, .paisaje (+3 more)

### Community 74 - "ErrorLectura"
Cohesion: 0.18
Nodes (10): ImportacionTiempos, ImportadorTwistyTimer, ClaveSesion, ErrorLectura, .errorDescription, formato, .mensaje, nombreArchivo (+2 more)

### Community 75 - "PenalizacionTiempo"
Cohesion: 0.08
Nodes (23): DireccionOrden, ascendente, descendente, OrdenSesiones, cantidad, categoria, fecha, OrdenTiempos (+15 more)

### Community 76 - "TarjetaCompartirClasica"
Cohesion: 0.12
Nodes (15): .pieBranding, .firma, FirmaTarjetaCompartida, .body, TarjetaCompartirClasica, .bloqueScramble, .bloqueTiempo, .body (+7 more)

### Community 77 - "Generador4x4"
Cohesion: 0.07
Nodes (29): Azar, Cancelacion, contexto, Cubo4, cuvo_444_generar(), Estado4, Generador4x4, Atajo (+21 more)

### Community 78 - "PaletaSalaClasica"
Cohesion: 0.08
Nodes (26): .textoMezcla, AcentoSalaAmigos, azul, coral, lavanda, menta, oro, .tinta (+18 more)

### Community 79 - "VarianteHorizonte"
Cohesion: 0.20
Nodes (9): .temaSeleccionado, VarianteHorizonte, claro, .colorScheme, .icono, .id, .nombre, oscuro (+1 more)

### Community 80 - "HorizonteCronometro"
Cohesion: 0.18
Nodes (5): HorizonteCronometro, .body, .corriendo, .intentoActivo, .tiempos

### Community 81 - "DetalleJugadorSalaView"
Cohesion: 0.05
Nodes (41): contadorSolves(), ContenedorSalaView, .contenidoSala, .cronometro, .esquemaSala, .estiloHorizonte, .estiloPlumon, .estiloRetro (+33 more)

### Community 82 - "FilaSesionPlano"
Cohesion: 0.20
Nodes (3): .contenidoEditorial, FilaSesionPlano, FilaSesionTicket

### Community 83 - "PlumonAjustes"
Cohesion: 0.13
Nodes (10): PlumonAjustes, .acerca, .apariencia, .body, .cuentaSeccion, .datos, .temporizador, .texto (+2 more)

### Community 84 - "ConfiguracionCompetenciaView"
Cohesion: 0.12
Nodes (17): ConfiguracionCompetenciaView, .campos, .camposPlumon, .error, .estiloHorizonte, .estiloPlumon, .estiloRetro, .formato (+9 more)

### Community 85 - "CrearCategoriaView"
Cohesion: 0.21
Nodes (7): CrearCategoriaView, .body, .contenidoClasico, .puzzle, .textoCrearComo, EventoOption, PuzzleOption

### Community 86 - "TarjetaEstadoVacio"
Cohesion: 0.12
Nodes (9): TarjetaEstadoVacio, .acento, Contenido, estadisticas, .icono, .mensaje, tiempos, .titulo (+1 more)

### Community 87 - "handleAuth"
Cohesion: 0.22
Nodes (15): AuthEnv, body(), failure(), handleAuth(), hmac(), randomCode(), randomToken(), sendCode() (+7 more)

### Community 88 - "PaletaPlumon"
Cohesion: 0.10
Nodes (16): EnvironmentValues, .plumon, PaletaPlumon, .amarillo, .amarilloTexto, .azul, .fondo, .rojo (+8 more)

### Community 89 - "ArcadeCronometro"
Cohesion: 0.15
Nodes (7): ArcadeCronometro, .activo, .body, .esquinas, .paleta, .tiempos, ArcadeDigitos

### Community 90 - "EstiloBloqueTema"
Cohesion: 0.09
Nodes (19): .body, EncabezadoBloqueEstadistico, .body, EstiloBloqueTema, .borde, .gradiente, FondoBloqueEstadistico, .body (+11 more)

### Community 91 - ".fetch"
Cohesion: 0.21
Nodes (6): hashToken(), json(), Room, tokenMatches(), tournamentCompetitors(), tournamentRole()

### Community 92 - "HorizonteEstadisticas"
Cohesion: 0.19
Nodes (11): HorizonteEstadisticas, ItemEditorial, .promedios, .records, .resumen, .tiempos, VentanaHorizonte, .id (+3 more)

### Community 93 - "GeneradorFto"
Cohesion: 0.13
Nodes (17): Estado, aristas, centros_a, centros_b, esquinas, GeneradorFto, a, aristas (+9 more)

### Community 94 - "CronometroSalaView"
Cohesion: 0.07
Nodes (26): CronometroSalaView, .botonSiguienteRonda, .clasificacionTerminal, .encabezado, .esEspectador, .esperaConexionParaIniciar, .esperandoAnfitrion, .estiloEditorial (+18 more)

### Community 95 - "AjustesComponentes.swift"
Cohesion: 0.21
Nodes (10): AjustesDeslizador, .body, AjustesVistaPreviaScramble, .body, AjustesVistaPreviaTimer, .body, View, .filaEspera (+2 more)

### Community 96 - "package.json"
Cohesion: 0.15
Nodes (16): dependencies, jose@^6.3.0, devDependencies, @cloudflare/workers-types@5.20261202.1, typescript@7.0.2, wrangler@4.171.0, ws@8.23.1, name (+8 more)

### Community 97 - "GestionJugadoresSalaView"
Cohesion: 0.07
Nodes (36): AccionesDialogoSala, .body, AjustesSalaView, .accionesInvitacion, .accionesSalidaTematica, .ajustesNativos, .ajustesTematicos, .body (+28 more)

### Community 98 - "Tinta"
Cohesion: 0.19
Nodes (12): TemaTemporalSala, claro, oscuro, personalizado, sistema, Tinta, coral, indigo (+4 more)

### Community 99 - "ConfiguracionCompetencia"
Cohesion: 0.12
Nodes (15): ConfiguracionCompetencia, CodingKeys, categoria, .formato, .nombresRondas, FormatoCompetencia, ao5, .cantidadIntentos (+7 more)

### Community 100 - "CronometroSala"
Cohesion: 0.16
Nodes (5): CronometroSala, .scrambleListo, FuenteSuperficieCronometro, RubikViewModel, .esRecordDelUltimoResultado

### Community 104 - "AjustesInicioCronometro"
Cohesion: 0.08
Nodes (18): AjustesInicioCronometro, .esperaConfigurada, .tamanoTimerConfigurado, .contenido, .mezcla, .textoCompleto, .body, .textoMezcla (+10 more)

### Community 105 - ".cuadricula"
Cohesion: 0.14
Nodes (6): .contenidoSuperior, .recientes, CajaMezclaTerminal, MetricasCronometroTerminal, RecientesTerminal, .body

### Community 106 - "PaletaTicket"
Cohesion: 0.21
Nodes (13): .body, PaletaTicket, .acento, .borde, .fondo, .hero, .secundario, .sombra (+5 more)

### Community 107 - "formatoTiempo"
Cohesion: 0.14
Nodes (14): OrdenLista, .sesionesOrdenadas, convertirAHoras(), EstadoTiempoReciente, mejor, normal, peor, formatoTiempo() (+6 more)

### Community 108 - "PaletaTorneoOnline"
Cohesion: 0.22
Nodes (11): PaletaTorneoOnline, .amarillo, .coral, .diseno, .lavanda, .lima, .menta, .naranja (+3 more)

### Community 109 - "ArcadeContenedor"
Cohesion: 0.18
Nodes (6): ArcadeContenedor, .barra, .body, BarraArcade, .margenInferior, IconoDockArcade

### Community 110 - "PlumonTrazos.swift"
Cohesion: 0.13
Nodes (27): .encabezado, .listaPlumon, .contenido, .progreso, BordePlumonModifier, EnvironmentValues, .escalaPanelAjustes, EscalaPanelAjustesKey (+19 more)

### Community 111 - "ErrorLectura"
Cohesion: 0.16
Nodes (10): ImportadorCSTimer, ErrorLectura, .errorDescription, formato, .mensaje, sesion, Metadatos, Opciones (+2 more)

### Community 112 - "BarraPlano"
Cohesion: 0.14
Nodes (7): BarraPlano, .altura, PlanoContenedor, .body, .pantalla, .transicion, PulsacionIconoBarraPlano

### Community 113 - "Estado"
Cohesion: 0.20
Nodes (5): Generador3x3, Busqueda, Estado, Modelo, Rotacion

### Community 114 - "RetroEstadisticas"
Cohesion: 0.26
Nodes (8): RetroEstadisticas, .progreso, .promedios, .records, .resumen, .tiempos, VentanaRetro, .id

### Community 115 - "Codable"
Cohesion: 0.11
Nodes (19): ModoTorneo, competidor, espectador, Rol, anfitrion, invitado, .sala, HistorialTorneoOnline (+11 more)

### Community 116 - ".body"
Cohesion: 0.33
Nodes (4): RetroNuevaSesion, .body, RetroSesiones, .body

### Community 117 - "FuenteTimerAjuste"
Cohesion: 0.11
Nodes (19): FuenteTimerAjuste, avenirCondensed, avenirNext, avenirNextMedia, dinAlternate, dinCondensed, .especificacion, .esPredeterminado (+11 more)

### Community 118 - "PestanaTerminal"
Cohesion: 0.15
Nodes (16): .contenidoTerminal, .cabeceraTerminal, .contenidoTerminal, .listaTerminal, .cabeceraTerminal, .contenidoTerminal, BotonPestanaTerminal, .body (+8 more)

### Community 119 - "TonoHorizonte"
Cohesion: 0.33
Nodes (6): TonoHorizonte, cielo, coral, dorado, lavanda, teal

### Community 120 - "TerminalContenedor"
Cohesion: 0.08
Nodes (13): Animation, .terminalResorte, .terminalResorteRapido, AnyTransition, .terminalElementoLista, DesplazamientoPestanaTerminal, .animatableData, TerminalContenedor (+5 more)

### Community 121 - "CodingKeys"
Cohesion: 0.15
Nodes (13): CodingKeys, categoria, id, inspeccion, jugadores, jugadoresNoConvocados, numero, revisionModeracion (+5 more)

### Community 123 - "PerforacionTicket"
Cohesion: 0.12
Nodes (17): CoreText, .body, .body, CodigoBarrasTicket, .body, CorteSeccionTicket, .body, FormaBoleto (+9 more)

### Community 125 - "Identifiable"
Cohesion: 0.20
Nodes (9): JugadorRonda, ParticipanteSala, RondaSala, .clasificacion, .jugadoresPorMedia, .jugadoresPorPuntos, SalaOnline, .competidores (+1 more)

### Community 126 - "String"
Cohesion: 0.17
Nodes (5): IntentoVivo, PeticionEstado, PeticionResultado, Registro, Sesion

### Community 127 - "rooms.test.mjs"
Cohesion: 0.15
Nodes (15): assertPurged(), attemptFor(), connect(), correct(), finishTournament(), joinPlayer(), names(), next() (+7 more)

### Community 128 - "EstadoPegatinasScramble"
Cohesion: 0.20
Nodes (3): EstadoPegatinasScramble, Generadores5x5Megaminx, Modelo

### Community 129 - ".body"
Cohesion: 0.33
Nodes (5): .body, EstiloInterruptorSala, InterruptorPlano, InterruptorTerminal, InterruptorTicket

### Community 130 - "Panel"
Cohesion: 0.25
Nodes (8): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar

### Community 131 - "TiempoDetalleView"
Cohesion: 0.27
Nodes (5): .body, TiempoDetalleView, .contenidoClasico, .contenidoTicket, Edicion

### Community 132 - "VariantePlumon"
Cohesion: 0.20
Nodes (8): VariantePlumon, claro, .colorScheme, .icono, .id, .nombre, oscuro, sistema

### Community 134 - "TamanoScramble"
Cohesion: 0.17
Nodes (9): TamanoScramble, grande, .id, mediano, .nombre, pequeno, .tamanoFuente, TextoSeccion (+1 more)

### Community 135 - "TrazadoProgresoDiario"
Cohesion: 0.08
Nodes (17): .pantalla, ArcadeEstadisticas, .body, .resumen, .tiempos, ArcadeMetrica, GraficoArcade, .body (+9 more)

### Community 136 - "ErrorCuenta"
Cohesion: 0.29
Nodes (7): ErrorCuenta, almacenamiento, cancelado, configuracion, .errorDescription, respuesta, servidor

### Community 137 - "PaletaArcade"
Cohesion: 0.06
Nodes (52): .encabezado, .body, .body, BotonRectangularArcade, BrilloArcade, .body, DivisorPelletsArcade, .body (+44 more)

### Community 138 - "puntos"
Cohesion: 0.20
Nodes (8): puntos, GraficoTerminal, .body, Serie, .primero, .rango, .ultimo, .body

### Community 139 - "IdiomaAjuste"
Cohesion: 0.14
Nodes (11): IdiomaAjuste, chinoSimplificado, chinoTradicional, english, espanol, frances, .id, .locale (+3 more)

### Community 140 - "TicketContenedor"
Cohesion: 0.24
Nodes (3): DockTicket, TicketContenedor, .body

### Community 141 - "EstadisticasCronometroView"
Cohesion: 0.38
Nodes (3): EstadisticasCronometroView, .body, .tiempos

### Community 142 - "Find Skills"
Cohesion: 0.14
Nodes (13): Common Skill Categories, Find Skills, How to Help Users Find Skills, Step 1: Understand What They Need, Step 2: Check the Leaderboard First, Step 3: Search for Skills, Step 4: Verify Quality Before Recommending, Step 5: Present Options to the User (+5 more)

### Community 144 - "FTOCore.cpp"
Cohesion: 0.09
Nodes (26): acortar(), aplicar(), Atajo, fin, inicio, pasos, Azar, buscarAtajo() (+18 more)

### Community 145 - "MenuCompetirView"
Cohesion: 0.16
Nodes (10): DisenoApp, MenuCompetirView, .accion, .confirmacionDiario, .confirmacionTerminal, .estiloHorizonte, .estiloPlumon, .estiloRetro (+2 more)

### Community 146 - "EstiloTicket.swift"
Cohesion: 0.13
Nodes (14): BloqueTema, progreso, promedios, records, resumen, Corte, cabecera, esquinas (+6 more)

### Community 147 - "SquareOneCore.cpp"
Cohesion: 0.05
Nodes (50): Pegatina, normal, punto, rotar(), Vector, acortar(), agregar(), aplicar() (+42 more)

### Community 148 - ".selector"
Cohesion: 0.24
Nodes (4): TerminalFuente, media, negrita, seminegrita

### Community 149 - ".font"
Cohesion: 0.09
Nodes (38): .body, .contenidoDiario, .contenidoDiario, .body, .insignia, .contenidoArcade, .contenidoDiario, .contenidoTicket (+30 more)

### Community 150 - "TimerState"
Cohesion: 0.12
Nodes (8): TimerState, .enInspeccion, .estaCorriendo, Fase, inspeccion, reposo, resolucion, .intentoActivo

### Community 151 - "PanelOrden"
Cohesion: 0.12
Nodes (12): PanelOrden, .body, .fondo, Lista, sesiones, tiempos, .opciones, .texto (+4 more)

### Community 152 - "Pestana"
Cohesion: 0.25
Nodes (7): Pestana, ajustes, cronometro, estadisticas, sesiones, tiempos, .titulo

### Community 154 - "verificar-categoria-salas.mjs"
Cohesion: 0.20
Nodes (3): base, rutaSalas, sockets

### Community 155 - ".compartir"
Cohesion: 0.08
Nodes (14): UIImage, LinkPresentation, DatosTiempoCompartido, ElementoImagenCompartida, EstiloTarjetaCompartir, clasico, horizonte, plumon (+6 more)

### Community 157 - "AlturaMezclaCronometro"
Cohesion: 0.16
Nodes (8): .mezcla, AlturaMezclaCronometro, .mezclaVisible, MezclaCronometroDesplazable, .body, .mezcla, .tarjetaScramble, .mezcla

### Community 158 - "AjustesFilaValor"
Cohesion: 0.36
Nodes (6): FuenteSelectorFila, .body, FuenteSelectorTerminal, FuenteSelectorView, .body, .filaFuenteTimer

### Community 159 - "AjustesTarjetaTema"
Cohesion: 0.40
Nodes (3): AjustesTarjetaTema, .body, .superficieMiniatura

### Community 160 - "Panel"
Cohesion: 0.22
Nodes (9): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar (+1 more)

### Community 162 - "PracticaSplitsModelo"
Cohesion: 0.07
Nodes (30): EstadisticasSplitsView, .body, FormularioSesionSplits, .body, nombreFaseSplits(), SesionesSplitsView, .body, textoTiempoSplits() (+22 more)

### Community 163 - "RetroCronometro"
Cohesion: 0.11
Nodes (12): VistaHistorialTiempo, .pantalla, PenalizacionesRetro, .body, RetroDetalleTiempo, .accionesTiempo, .body, .categoriaActual (+4 more)

### Community 164 - "compilerOptions"
Cohesion: 0.20
Nodes (9): compilerOptions, module, moduleResolution, noEmit, skipLibCheck, strict, target, types (+1 more)

### Community 165 - "AvisoCompetencia"
Cohesion: 0.33
Nodes (5): Combine, AvisoCompetencia, activa, guardado, recuperado

### Community 166 - "Tiempo"
Cohesion: 0.08
Nodes (29): .recientes, .cantidadDNF, .mejorTiempo, .peorTiempo, TiemposRecientesCronometro, .fila, .ultimosTiempos, Tiempo (+21 more)

### Community 167 - "Guía de uso"
Cohesion: 0.33
Nodes (6): Cronómetro, Estadísticas, Guía de uso, Inspección y tiempo oculto, Sesiones, Tiempos

### Community 170 - "scripts"
Cohesion: 0.33
Nodes (6): scripts, dev, migrate:local, test, typecheck, verify:rooms

### Community 172 - "RubikAppViewModel.swift"
Cohesion: 0.50
Nodes (3): AvisoHistorialPractica, guardado, recuperado

### Community 174 - "SimuladorCompetencia"
Cohesion: 0.07
Nodes (17): CompetenciasView, .body, .estiloHorizonte, .estiloPlumon, .estiloRetro, .fondo, .mostrarTarjeta, .rondaPendiente (+9 more)

### Community 175 - "Estilo"
Cohesion: 0.50
Nodes (4): Estilo, destructivo, primario, secundario

### Community 176 - "Estado"
Cohesion: 0.33
Nodes (6): Estado, inspeccionando, listo, .orden, resolviendo, terminado

### Community 177 - "Sendable"
Cohesion: 0.12
Nodes (12): FilaArchivoTerminal, ImportarTiemposView, .alturaPanel, .body, .contenidoClasico, .contenidoTerminal, .sesionesNuevas, FuenteImportacion (+4 more)

### Community 178 - "IconoBotonRetro"
Cohesion: 0.10
Nodes (19): .cabeceraSala, .body, .body, AparienciaRetro, CajaRetro, Color, ConfirmacionRetro, EncabezadoRetro (+11 more)

### Community 180 - "ListaTiemposView"
Cohesion: 0.10
Nodes (16): .detalleClasico, ListaTiemposView, .animacionOrden, DetalleSeleccionado, .id, .disenoHistorial, .lista, .listaDiario (+8 more)

### Community 181 - "CuvoTimer"
Cohesion: 0.25
Nodes (3): CuvoTimer, .body, AparienciaDiseno

### Community 182 - "ImagenScrambleView"
Cohesion: 0.08
Nodes (23): BotonCompetencia, CronometroView, .avisoScramble, .body, .diagrama, .diagramaTerminal, .diagramaTerminalDisponible, .tamanoScrambleAjustado (+15 more)

### Community 183 - "ScrambleService"
Cohesion: 0.19
Nodes (6): ScrambleEngine, EstadoScramble, error, listo, preparando, ScrambleService

### Community 184 - "ErrorSala"
Cohesion: 0.12
Nodes (15): ErrorSala, accesoGuardado, codigoInvalido, configuracion, expulsado, formatoTorneoInvalido, intentoEnConflicto, nombreInvalido (+7 more)

### Community 186 - ".leer"
Cohesion: 0.13
Nodes (9): CryptoKit, ErrorExportacion, datosFueraDeRango, .errorDescription, LectorArchivoImportacion, ErrorLectura, demasiadoGrande, .errorDescription (+1 more)

### Community 187 - "TemaSelectorView"
Cohesion: 0.13
Nodes (7): MitadDiagonalHorizonte, TemaSelectorView, .body, .columnas, .detentes, .temaVisible, .selectorTemaClasico

### Community 189 - "MezclasCiegasCore.cpp"
Cohesion: 0.06
Nodes (33): Camino, cubo(), cuvo_bld_ajuste3(), cuvo_bld_formatear(), formatear(), Giro, Giro4, ancho (+25 more)

### Community 193 - "ViewModifier"
Cohesion: 0.11
Nodes (19): .cuerpo, .estadoTorneo, .progresoRonda, .estadisticas, .contenido, .historialTorneos, ClasificacionTorneoOnlineView, ConfigurarTorneoOnlineView (+11 more)

### Community 194 - "EstiloTerminal.swift"
Cohesion: 0.20
Nodes (7): .barraTerminal, BarraTerminal, .body, EnvironmentValues, MovimientoHojaTerminal, PresentadorHojaTerminal, Coordinador

### Community 195 - "BotonRetro"
Cohesion: 0.21
Nodes (20): BotonCuentaEditorial, BotonArcade, .botonSalirTematico, .body, .accionCeder, .body, .controlesRonda, BotonReiniciarCompetencia (+12 more)

### Community 196 - ".scramble"
Cohesion: 0.13
Nodes (15): Puzzle, cincoPorCinco, cincoPorCincoCiegas, cuatroPorCuatro, cuatroPorCuatroCiegas, dosPorDos, fto, megaminx (+7 more)

### Community 198 - ".digito"
Cohesion: 0.24
Nodes (6): HorizonteTipografia, InsigniaPenalizacionHorizonte, .body, .encabezado, .body, .hero

### Community 199 - "AjustesAviso"
Cohesion: 0.29
Nodes (3): AjustesAviso, AjustesInformacionApp, .version

### Community 200 - "Conexion"
Cohesion: 0.17
Nodes (13): EdicionResultadoSala, .masDosAplicado, .milisegundos, Penalizacion, correcto, dnf, masDos, Conexion (+5 more)

### Community 201 - "ScrambleEngineError"
Cohesion: 0.10
Nodes (7): Generador4x4, GeneradorFTO, GeneradorSquareOne, ScrambleEngineError, .errorDescription, generacion, recursosNoEncontrados

### Community 205 - "HorizontePaisajeView"
Cohesion: 0.13
Nodes (14): .fondoPestanaNativa, HorizonteFondoPintura, .body, HorizontePaisajeView, .body, .esOscura, Modo, completo (+6 more)

### Community 206 - "TicketEstadisticas"
Cohesion: 0.17
Nodes (9): .pantalla, GraficoTicket, MetricaTicket, SelloGomaTicket, .body, TicketEstadisticas, .body, .paleta (+1 more)

### Community 227 - "build-3x3-tables.py"
Cohesion: 0.11
Nodes (8): empaquetar(), main(), palabras(), empaquetar(), main(), empaquetar(), main(), palabras()

### Community 243 - "CodingKeys"
Cohesion: 0.06
Nodes (34): ClaveAnterior, edicionTorneo, CodingKeys, edicionResultado, estado, id, mediaEnMilisegundos, milisegundos (+26 more)

## Knowledge Gaps
- **1050 isolated node(s):** `sistema`, `personalizado`, `.estiloRetro`, `.estiloHorizonte`, `.estiloPlumon` (+1045 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1744 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **21 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TemaApp` connect `TemaApp` to `.body`, `PaletaArcade`, `TarjetaRondaCompetencia`, `RubikViewModel`, `IconoPuzzle`, `DisenoApp`, `ViewModifier`, `SalasOnlineView`, `MenuCompetirView`, `GlifoTerminal`, `.font`, `.compartir`, `.init`, `AjustesTarjetaTema`, `PaletaDiario`, `PracticaSplitsModelo`, `PaletaTerminal`, `EspecificacionFuente`, `PaletaPlano`, `TemaSelectorView`, `ContentView`, `TarjetaPromedioClasica`, `RetroAjustes`, `BotonRetro`, `HorizonteAjustes`, `PenalizacionTiempo`, `TarjetaCompartirClasica`, `PaletaSalaClasica`, `DetalleJugadorSalaView`, `PlumonAjustes`, `GestionJugadoresSalaView`, `Tinta`, `.cuadricula`, `PaletaTicket`, `Identifiable`, `String`?**
  _High betweenness centrality (0.099) - this node is a cross-community bridge._
- **Are the 31 inferred relationships involving `Tiempo` (e.g. with `.recientes` and `.body`) actually correct?**
  _`Tiempo` has 31 INFERRED edges - model-reasoned connections that need verification._
- **What connects `sistema`, `personalizado`, `.estiloRetro` to the rest of the system?**
  _1050 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `informe.md` be split into smaller, more focused modules?**
  _Cohesion score 0.08307692307692308 - nodes in this community are weakly interconnected._
- **Why does `SwiftUI` connect `SwiftUI` to `informe.md`, `.promedio`, `TemaApp`, `Int`, `TipoPromedioEstadistico`, `Miniatura`, `IconoPuzzle`, `DisenoApp`, `GlifoTerminal`, `.texto`, `TarjetaPlumon`, `PlanoCronometro`, `IconoTerminal`, `PaletaDiario`, `PlumonPanel`, `HorizonteEstilo.swift`, `EstadoMarcaPlumon`, `RetroContenedor`, `HorizonteDetalleTiempo`, `PaletaTerminal`, `CronometroCompetenciaView`, `DetalleCompetenciaView`, `Item`, `DiarioContenedor`, `PaletaPlano`, `PlumonContenedor`, `ContentView`, `TicketCronometro`, `RetroAjustes`, `DisenoApp`, `PlumonDetalleTiempo`, `TemporizadorSeccion`, `SesionTimeView`, `HorizonteAjustes`, `TarjetaHorizonte`, `PaletaSalaClasica`, `HorizonteCronometro`, `DetalleJugadorSalaView`, `FilaSesionPlano`, `ConfiguracionCompetenciaView`, `CrearCategoriaView`, `TarjetaEstadoVacio`, `PaletaPlumon`, `ArcadeCronometro`, `EstiloBloqueTema`, `AjustesComponentes.swift`, `GestionJugadoresSalaView`, `CronometroSala`, `AjustesInicioCronometro`, `.cuadricula`, `ArcadeContenedor`, `PlumonTrazos.swift`, `BarraPlano`, `.body`, `TerminalContenedor`, `UIKit`, `PerforacionTicket`, `TiempoDetalleView`, `TamanoScramble`, `TrazadoProgresoDiario`, `PaletaArcade`, `puntos`, `IdiomaAjuste`, `TicketContenedor`, `MenuCompetirView`, `PanelOrden`, `.compartir`, `AlturaMezclaCronometro`, `AjustesFilaValor`, `PracticaSplitsModelo`, `RetroCronometro`, `Tiempo`, `RubikAppViewModel.swift`, `SimuladorCompetencia`, `Sendable`, `IconoBotonRetro`, `ListaTiemposView`, `ImagenScrambleView`, `TemaSelectorView`, `RecortePNGTicket`, `ViewModifier`, `EstiloTerminal.swift`, `AjustesAviso`, `TicketEstadisticas`?**
  _High betweenness centrality (0.055) - this node is a cross-community bridge._
- **Are the 33 inferred relationships involving `TemaApp` (e.g. with `.body` and `.body`) actually correct?**
  _`TemaApp` has 33 INFERRED edges - model-reasoned connections that need verification._
- **Should `.promedio` be split into smaller, more focused modules?**
  _Cohesion score 0.10526315789473684 - nodes in this community are weakly interconnected._