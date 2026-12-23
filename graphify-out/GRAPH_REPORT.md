# Graph Report - rubik-timer-swift  (2026-12-22)

## Corpus Check
- 213 files · ~229,683 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 30 file(s) not represented in the graph (top: .ttf 11, .jsonc 6, .bin 5)

## Summary
- 5251 nodes · 13568 edges · 203 communities (192 shown, 11 thin omitted)
- Extraction: 82% EXTRACTED · 18% INFERRED · 0% AMBIGUOUS · INFERRED: 2429 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `c8bfaaa0`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- informe.md
- PlumonEstadisticas
- PantallaConCabeceraDesplazable
- MovimientoHistorial
- CronometroView
- TemaApp
- Int
- SalasOnlineViewModel
- TarjetaPromedioRetro
- GeneradorFto
- Miniatura
- PlumonTrazos.swift
- RubikViewModel
- EstiloTicket.swift
- TarjetaRondaCompetencia
- PaletaTerminal
- SalasOnlineView
- ServicioCuenta
- FormatoCompetencia
- Alinear
- PaletaHorizonte
- TarjetaPromedioClasica
- provider-auth.ts
- ResultadoPromedio
- SuperficieCronometro
- GlifoTerminal
- GeneradoresNativos
- U64
- TarjetaPlumon
- Path
- GeneradorFto
- IconoTerminal
- Identifiable
- Item
- MezclasCiegasCore.cpp
- Tiempo
- HorizonteEstilo.swift
- EstadoMarcaPlumon
- String
- HorizonteDetalleTiempo
- accounts.test.mjs
- .font
- IconoPuzzle
- CronometroCompetenciaView
- FilaTiempoTicket
- CompetenciasView
- index.ts
- CabeceraDiario
- EspecificacionFuente
- .generar
- playerStats
- View
- DiarioCronometro
- UIKit
- Fase
- View
- PlumonCronometro
- Camino
- Forma
- PlanoCronometro
- TicketCronometro
- CronometroSala
- CuvoTimer · Informe de uso y arquitectura
- ArcadeCronometro
- RetroAjustes
- BotonCabeceraClasica
- FuenteScrambleAjuste
- CompetenciaSimulada
- RespuestaMovimiento
- PlumonDetalleTiempo
- TrazoTicket
- ListaTiemposView
- HorizonteAjustes
- TarjetaHorizonte
- ErrorLectura
- VarianteHorizonte
- TarjetaCompartirClasica
- Generador4x4
- ArchivoHistorial
- EstiloDiario.swift
- HorizonteCronometro
- ContenedorSalaView
- CodingKeys
- PlumonCajaForma
- ConfiguracionCompetenciaView
- CrearCategoriaView
- BotonRetro
- handleAuth
- PaletaPlumon
- CuvoTimer — continuidad del movimiento en iOS
- SwiftUI
- .fetch
- .texto
- BarraDiario
- CronometroSalaView
- AjustesComponentes.swift
- package.json
- BotonDialogoSala
- FormaBoleto
- PaletaDiario
- PaletaRetro
- ExportadorTiempos
- CategoriasView
- InicioProveedorCuenta
- EdicionResultadoSala
- formatoTiempo
- IdiomaAjuste
- ModeloTiempos.swift
- GeometriaMovimiento
- ArcadeContenedor
- PlumonSubrayadoForma
- ErrorLectura
- Bloques
- Estado
- RetroEstadisticas
- Identifiable
- .transicion
- FuenteTimerAjuste
- DisenoApp
- HorizonteEtiquetaSeccion
- ImportacionTiempos
- PaletaArcade
- AjustesComponentes.swift
- PestanaCuvoTimer
- .medidaElegida
- TimerState
- Foundation
- rooms.test.mjs
- EstadoPegatinasScramble
- BarraPlano
- TerminalContenedor
- DiarioEstadisticas
- CodingKeys
- Item
- FuenteSuperficieCronometro
- PaletaPlano
- LectorAparienciaSistema
- CoordenadasColor
- GraficoTerminal
- ContentView
- PulsacionPlana
- .accion
- Find Skills
- CuvoTimer
- FTOCore.cpp
- MenuCompetirView
- Ruta
- .body
- .promedio
- TicketEstadisticas
- HorizonteEstadisticas
- PanelOrden
- RetroContenedor
- .cuadricula
- verificar-categoria-salas.mjs
- .compartir
- FuenteSelectorFila
- .aplicar
- .texto
- SquareOneCore.cpp
- TarjetaCompartirTicket
- VariantePlumon
- PracticaSplitsModelo
- RetroCronometro
- compilerOptions
- PaletaTicket
- .grano
- TarjetaEstadoVacio
- CompetenciaSimulada
- scripts
- CuentaView.swift
- Cancelacion
- ScrambleEngineError
- SimuladorCompetencia
- Panel
- TrazadoGrafico
- Sendable
- IconoBotonRetro
- Animation
- RetroCronometro
- HorizonteSesiones
- ExportarTiemposView
- ScrambleService
- ErrorSala
- GlifoTerminal
- ErrorLectura
- TemaSelectorView
- Estilo
- .digito
- TamanoScramble
- AjustesInicioCronometro
- ViewModifier
- PresentadorHojaTerminal
- AjustesDesplazables
- .scramble
- AnchoPestanaTerminal
- .body
- RitmoMovimiento
- CGFloat
- AGENTS.md
- .body
- build-3x3-tables.py

## God Nodes (most connected - your core abstractions)
1. `Tiempo` - 170 edges
2. `TemaApp` - 141 edges
3. `SalasOnlineViewModel` - 95 edges
4. `Movimiento` - 77 edges
5. `CronometroSalaView` - 70 edges
6. `FuenteTimerAjuste` - 63 edges
7. `CompetenciaSimulada` - 62 edges
8. `RubikViewModel` - 61 edges
9. `PaletaArcade` - 61 edges
10. `PaletaDiario` - 58 edges

## Surprising Connections (you probably didn't know these)
- `Modelo de datos y persistencia` --references--> `Tiempo`  [INFERRED]
  informe.md → CuvoTimer/ModeloTiempos.swift
- `Correcciones aplicadas` --references--> `IntercambioPestana`  [INFERRED]
  MOTION_HANDOFF.md → Funciones/Movimiento/MovimientoPestanas.swift
- `Arquitectura y recorrido de una resolución` --references--> `RubikViewModel`  [INFERRED]
  informe.md → CuvoTimer/RubikAppViewModel.swift
- `Arquitectura y recorrido de una resolución` --references--> `RetroContenedor`  [INFERRED]
  informe.md → Retro/RetroContenedor.swift
- `Arquitectura y puntos de entrada` --references--> `RitmoMovimiento`  [INFERRED]
  MOTION_HANDOFF.md → Funciones/Movimiento/Movimiento.swift

## Import Cycles
- None detected.

## Communities (203 total, 11 thin omitted)

### Community 0 - "informe.md"
Cohesion: 0.08
Nodes (19): Cuentas con Apple y Google, Entorno de prueba para iPhone físico, Inicio de sesión local heredado, Recuperación de cuenta, Salas locales, AvisoHistorialPractica, guardado, recuperado (+11 more)

### Community 1 - "PlumonEstadisticas"
Cohesion: 0.10
Nodes (22): PlumonEstadisticas, GraficoPlumon, .body, CapaGraficoPlumon, .body, ClaveCapa, GeometriaCapa, SeriePlumon (+14 more)

### Community 2 - "PantallaConCabeceraDesplazable"
Cohesion: 0.13
Nodes (17): DetalleTiemposSheet, .body, .detalleDiario, .detalleTerminal, .encabezadoAo, .esRecord, .promedio, .tiempos (+9 more)

### Community 3 - "MovimientoHistorial"
Cohesion: 0.17
Nodes (7): ArcoHistorial, ArcoTarjetaHistorial, EntradaVentanaHistorial, MarcosHistorial, OrdenMovimientoHistorial, TarjetaGeometriaHistorial, View

### Community 4 - "CronometroView"
Cohesion: 0.07
Nodes (18): .mezcla, AlturaMezclaCronometro, CronometroView, .avisoScramble, .barraClasica, .barraTerminal, .body, .diagrama (+10 more)

### Community 5 - "TemaApp"
Cohesion: 0.03
Nodes (68): Color, .textoContraste, EnvironmentValues, .temaApp, TemaApp, .acento, arcadeClaro, arcadeOscuro (+60 more)

### Community 6 - "Int"
Cohesion: 0.06
Nodes (42): aplicarGirosTernarios(), CuboDiagramaTerminal, DibujoCuboTarjetaTerminal, .body, DibujoCuboTerminal, DibujoFTOTerminal, DibujoMegaminxTerminal, Cara (+34 more)

### Community 7 - "SalasOnlineViewModel"
Cohesion: 0.11
Nodes (11): LlaveroCuenta, .consulta, SalasOnlineViewModel, Conexion, .conexionConfirmada, IntentoVivo, .puedeIniciarPrimeraRonda, .puedeIniciarSiguienteRonda (+3 more)

### Community 8 - "TarjetaPromedioRetro"
Cohesion: 0.09
Nodes (26): FilasTarjetaDiario, DatosPromedioCompartido, .filasMarcadas, extremosPromedio(), FilaEditorialPromedio, .body, FilaPromedio, .id (+18 more)

### Community 9 - "GeneradorFto"
Cohesion: 0.11
Nodes (19): Cancelacion, contexto, Estado, aristas, centros_a, centros_b, esquinas, GeneradorFto (+11 more)

### Community 10 - "Miniatura"
Cohesion: 0.09
Nodes (18): SelectorDiseno, .columnas, .cuadricula, Miniatura, arcade, clasico, diario, .diseno (+10 more)

### Community 11 - "PlumonTrazos.swift"
Cohesion: 0.08
Nodes (27): .listaPlumon, .encabezado, .body, .body, PlumonNuevaSesion, PlumonSesiones, .body, .body (+19 more)

### Community 12 - "RubikViewModel"
Cohesion: 0.09
Nodes (6): RubikViewModel, .puedeEditarHistorial, .resultadoCronometro, .scrambleActual, .scrambleListo, .sesionActual

### Community 13 - "EstiloTicket.swift"
Cohesion: 0.19
Nodes (10): CoreText, .body, FormaBoleto, FormaBoletoBordeInterior, FormaBoletoFranja, FuenteTicket, IconoSalaTicket, .body (+2 more)

### Community 14 - "TarjetaRondaCompetencia"
Cohesion: 0.05
Nodes (48): BotonTarjetaCompetencia, .etiqueta, DistintivoCompetencia, .body, .color, .estiloHorizonte, .estiloRetro, FondoTarjetaCompetencia (+40 more)

### Community 15 - "PaletaTerminal"
Cohesion: 0.15
Nodes (20): BarraTerminal, .body, PaletaTerminal, .azul, .borde, .cian, .codigo, .divisor (+12 more)

### Community 16 - "SalasOnlineView"
Cohesion: 0.06
Nodes (29): .ajustesNativos, BotonSalaClasica, EnvironmentValues, GrupoAccionesSalaClasica, .body, IconoSalaPlano, invitacionSala(), PaletaSalaClasica (+21 more)

### Community 17 - "ServicioCuenta"
Cohesion: 0.11
Nodes (19): CuentaViewModel, DesafioProveedor, ErrorCuenta, almacenamiento, cancelado, configuracion, .errorDescription, respuesta (+11 more)

### Community 18 - "FormatoCompetencia"
Cohesion: 0.15
Nodes (11): FormatoCompetencia, ao5, .cantidadIntentos, mo3, PromedioCompetencia, .centesimas, dnf, pendiente (+3 more)

### Community 19 - "Alinear"
Cohesion: 0.09
Nodes (24): Alinear, canonicas, CANT_SIM, giros_triplet, Posicion, bloques, centros, esquinas (+16 more)

### Community 20 - "PaletaHorizonte"
Cohesion: 0.06
Nodes (38): .fondoPestanaNativa, .body, HorizonteFondoPintura, .body, HorizontePaisajeView, .body, .esOscura, .paletaActiva (+30 more)

### Community 21 - "TarjetaPromedioClasica"
Cohesion: 0.12
Nodes (16): .paletaBloques, TarjetaPromedioClasica, .acentoSecundario, .acentoTerciario, .bloqueHero, .bloqueLista, .body, .bordeTarjeta (+8 more)

### Community 22 - "provider-auth.ts"
Cohesion: 0.16
Nodes (18): fetch(), activeSession(), encoder, fail(), handleProviderAuth(), keys, nowSeconds(), parse() (+10 more)

### Community 23 - "ResultadoPromedio"
Cohesion: 0.10
Nodes (28): .marcador, .metricas, .folio, ExportadorTextoPromedio, GeneradorImagenPromedio, TiemposBasicosView, .body, avg() (+20 more)

### Community 24 - "SuperficieCronometro"
Cohesion: 0.10
Nodes (14): EtiquetaRecordCronometro, .body, SuperficieCronometro, .area, .body, .estiloEditorial, .gestoInicio, .inspeccionActivada (+6 more)

### Community 25 - "GlifoTerminal"
Cohesion: 0.08
Nodes (21): SeccionAjustes, View, AjustesFilaValor, .body, IdiomaSelectorView, .body, AcercaDeSeccion, .body (+13 more)

### Community 26 - "GeneradoresNativos"
Cohesion: 0.16
Nodes (7): GeneradoresNativos, EstadoEsquinas, MapaEsquinas, Modelo, Punto, .coordenadas, .opuesto

### Community 27 - "U64"
Cohesion: 0.13
Nodes (15): CaminoCorto, bits, largo, clave_reduccion(), Distancias, forma(), HashHexagonos, Hexagonos (+7 more)

### Community 28 - "TarjetaPlumon"
Cohesion: 0.09
Nodes (20): Color, MarcoDetallePlumon, ReglaTarjetaPlumon, TarjetaPlumon, .amarillo, .azul, .body, .cuadricula (+12 more)

### Community 29 - "Path"
Cohesion: 0.12
Nodes (11): Path, BordePlumonModifier, MarcoPlumonModifier, PlumonCurvaGraficaForma, PlumonDivisorTrazoForma, PlumonMarcoSeccionForma, PlumonPuntoTinta, PlumonTacheForma (+3 more)

### Community 30 - "GeneradorFto"
Cohesion: 0.15
Nodes (10): Esquinas, estados, giros, ids, Final, anillos, distancias, giros (+2 more)

### Community 31 - "IconoTerminal"
Cohesion: 0.06
Nodes (32): .body, Forma, IconoTerminal, ajustesSala, .ancho, arrowUpRight, back, chartBar (+24 more)

### Community 32 - "Identifiable"
Cohesion: 0.12
Nodes (17): AccionModeracionSala, borrar, expulsar, readmitir, ErrorRemoto, EstadoSalaRemoto, JugadorModeracionSala, PaginaHistorialSala (+9 more)

### Community 33 - "Item"
Cohesion: 0.14
Nodes (11): GraficoArcade, .body, TrazoArcade, Geometria, Item, .id, grafica(), .progreso (+3 more)

### Community 34 - "MezclasCiegasCore.cpp"
Cohesion: 0.07
Nodes (18): cubo(), cuvo_bld_ajuste3(), cuvo_bld_formatear(), formatear(), Modelo, cantidad, Hash, identidad (+10 more)

### Community 35 - "Tiempo"
Cohesion: 0.07
Nodes (31): .body, .recientes, ArcadeDigitos, .cantidadDNF, .mejorTiempo, .peorTiempo, .recientes, TiemposRecientesCronometro (+23 more)

### Community 36 - "HorizonteEstilo.swift"
Cohesion: 0.11
Nodes (21): .body, .body, .body, .encabezado, ConfirmacionHorizonte, .body, EnvironmentValues, .horizonte (+13 more)

### Community 37 - "EstadoMarcaPlumon"
Cohesion: 0.10
Nodes (17): ResultadoCompetencia, campeon, eliminado, finalista, .distintivo, EstadoMarcaPlumon, campeon, clasifica (+9 more)

### Community 38 - "String"
Cohesion: 0.11
Nodes (13): ParticipanteSala, ModoTorneo, competidor, espectador, Rol, anfitrion, invitado, SalaOnline (+5 more)

### Community 39 - "HorizonteDetalleTiempo"
Cohesion: 0.10
Nodes (11): HorizonteContenedor, .body, .paleta, HorizonteDetalleTiempo, .body, .categoriaActual, .tiempo, HorizonteFilaTiempo (+3 more)

### Community 40 - "accounts.test.mjs"
Cohesion: 0.21
Nodes (4): freePort(), withServer(), freePort(), withServer()

### Community 41 - ".font"
Cohesion: 0.12
Nodes (25): .body, .contenidoDiario, .cabeceraImportacionTematica, .body, .fuenteTituloAjuste, .fuente, .fuenteTitulo, .pantallaTerminal (+17 more)

### Community 42 - "IconoPuzzle"
Cohesion: 0.09
Nodes (23): .cabecera, .contenidoDiario, .contenidoTicket, IconoPuzzle, .body, SesionTimeView, .contenidoArcade, .contenidoClasico (+15 more)

### Community 43 - "CronometroCompetenciaView"
Cohesion: 0.07
Nodes (19): CronometroCompetenciaView, .body, Carga, .configuracion, .diagramaEditorial, .esFinal, .estiloHorizonte, .estiloPlumon (+11 more)

### Community 44 - "FilaTiempoTicket"
Cohesion: 0.06
Nodes (16): .secciones, .body, .contenidoEditorial, PulsacionPlana, .body, .body, FilaSesionPlano, .body (+8 more)

### Community 45 - "CompetenciasView"
Cohesion: 0.13
Nodes (10): CompetenciasView, .estiloHorizonte, .estiloPlumon, .estiloRetro, .fondo, .mostrarTarjeta, .pantalla, .rondaPendiente (+2 more)

### Community 46 - "index.ts"
Cohesion: 0.07
Nodes (37): categories, DnfReason, fetch(), hasHistory(), HistoryResult, initialEditableResult(), normalizeCode(), OfflinePlayer (+29 more)

### Community 47 - "CabeceraDiario"
Cohesion: 0.15
Nodes (29): .cabeceraTematica, .pantalla, ArcadePulsador, CabeceraArcade, .body, DialogoArcade, FuenteArcade, .cabeceraTematica (+21 more)

### Community 48 - "EspecificacionFuente"
Cohesion: 0.17
Nodes (8): EspecificacionFuente, .nombrePostScript, postScript, .postScriptDisponible, sistema, FuenteAjuste, .id, .nombreTerminal

### Community 49 - ".generar"
Cohesion: 0.21
Nodes (6): Generadores6x6y7x7, Cubo, .longitud, seis, siete, Modelo

### Community 50 - "playerStats"
Cohesion: 0.43
Nodes (6): awardRound(), emptyStats(), playerStats(), recordResult(), savePlayerStats(), undoRoundAward()

### Community 51 - "View"
Cohesion: 0.11
Nodes (25): .contenidoTerminal, AparicionHojaTerminal, BotonPestanaTerminal, .body, BotonTerminal, .body, CeldaSelectorTerminal, .body (+17 more)

### Community 52 - "DiarioCronometro"
Cohesion: 0.11
Nodes (11): DiarioCronometro, .activo, .diagrama, .ornamento, .paleta, .recorteMezcla, .reglaOrnamento, .textoMezcla (+3 more)

### Community 53 - "UIKit"
Cohesion: 0.11
Nodes (7): ImagenDiagramaCompartido, DiagramaTarjetaPlumon, cubo, imagen, DibujoDiagramaPlumon, .body, UIKit

### Community 55 - "View"
Cohesion: 0.13
Nodes (11): CuentaView, .body, .botonCerrarSesion, .contenido, .estiloHorizonte, .estiloPlumon, .estiloRetro, .formularioNombre (+3 more)

### Community 56 - "PlumonCronometro"
Cohesion: 0.16
Nodes (6): PlumonCronometro, .body, .corriendo, .intentoActivo, .recientes, .tiempos

### Community 57 - "Camino"
Cohesion: 0.13
Nodes (14): Camino, Atajo, ajuste, camino, cierre, fin, inicio, Reductor (+6 more)

### Community 58 - "Forma"
Cohesion: 0.08
Nodes (23): Forma, cima, corte, distancia, fondo, giros, paridad, Giro (+15 more)

### Community 59 - "PlanoCronometro"
Cohesion: 0.11
Nodes (10): DialogoPlano, DigitosPlano, .body, PlanoCronometro, .activo, .body, .encabezado, .p (+2 more)

### Community 60 - "TicketCronometro"
Cohesion: 0.11
Nodes (15): PerforacionTicket, .body, DialogoTicket, .body, DigitosTicket, .body, TicketCronometro, .activo (+7 more)

### Community 61 - "CronometroSala"
Cohesion: 0.18
Nodes (4): CronometroSala, .scrambleListo, .body, .botonSiguienteRonda

### Community 62 - "CuvoTimer · Informe de uso y arquitectura"
Cohesion: 0.07
Nodes (27): Ajustes, Alcance y limitaciones actuales, Arquitectura y recorrido de una resolución, Categorías disponibles, Competencias simuladas, Compilación y mantenimiento, Comprobación de funcionamiento, Contenido (+19 more)

### Community 63 - "ArcadeCronometro"
Cohesion: 0.10
Nodes (10): .pantalla, ArcadeCronometro, .activo, .encabezado, .esquinas, .paleta, .textoMezcla, .tiempos (+2 more)

### Community 64 - "RetroAjustes"
Cohesion: 0.15
Nodes (9): InterruptorRetro, RetroAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, .temporizador, .texto (+1 more)

### Community 65 - "BotonCabeceraClasica"
Cohesion: 0.12
Nodes (10): .cabeceraDesplazable, .cabecera, BotonCabeceraClasica, .body, CabeceraClasicaDesplazable, .body, .botones, CabeceraNativaDesplazable (+2 more)

### Community 66 - "FuenteScrambleAjuste"
Cohesion: 0.11
Nodes (19): FuenteScrambleAjuste, avenirCompacta, avenirNext, courierNew, courierNewNegrita, .especificacion, .esPredeterminado, helveticaNeue (+11 more)

### Community 67 - "CompetenciaSimulada"
Cohesion: 0.10
Nodes (22): .fechaTexto, CompetenciaSimulada, .esValida, .mejorPromedio, .metaUltimoIntento, .resultado, .rondaActual, .rondaListaParaConfirmar (+14 more)

### Community 68 - "RespuestaMovimiento"
Cohesion: 0.14
Nodes (7): AtenuacionPulsacion, RespuestaMovimiento, .aparicion, .barraCronometro, .elemento, .salidaSinInteraccion, SalidaSinInteraccion

### Community 69 - "PlumonDetalleTiempo"
Cohesion: 0.13
Nodes (10): .pantalla, PlumonDetalleTiempo, .categoriaActual, .colorHero, .colorSubrayadoFirma, .esMejor, .tiempo, PlumonFilaTiempo (+2 more)

### Community 70 - "TrazoTicket"
Cohesion: 0.33
Nodes (4): TrazoTicket, .body, ClaveDatos, Geometria

### Community 71 - "ListaTiemposView"
Cohesion: 0.17
Nodes (8): ListaTiemposView, .animacionOrden, DetalleSeleccionado, .id, .disenoHistorial, .lista, .listaDiario, .listaTerminal

### Community 72 - "HorizonteAjustes"
Cohesion: 0.09
Nodes (20): HorizonteAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, Panel, cuenta, exportar (+12 more)

### Community 73 - "TarjetaHorizonte"
Cohesion: 0.14
Nodes (11): TarjetaHorizonte, .ancho, .body, Detalle, scramble, tiempos, .divisor, .paisaje (+3 more)

### Community 74 - "ErrorLectura"
Cohesion: 0.19
Nodes (9): ImportadorTwistyTimer, ClaveSesion, ErrorLectura, .errorDescription, formato, .mensaje, nombreArchivo, LectorRespaldo (+1 more)

### Community 75 - "VarianteHorizonte"
Cohesion: 0.12
Nodes (11): AjustesView, .filaCuentaTerminal, .temaSeleccionado, VarianteHorizonte, claro, .colorScheme, .icono, .id (+3 more)

### Community 76 - "TarjetaCompartirClasica"
Cohesion: 0.12
Nodes (16): .pieBranding, .pieTalon, .firma, FirmaTarjetaCompartida, .body, TarjetaCompartirClasica, .bloqueScramble, .bloqueTiempo (+8 more)

### Community 77 - "Generador4x4"
Cohesion: 0.09
Nodes (23): Azar, Cancelacion, contexto, Cubo4, cuvo_444_generar(), Estado4, Generador4x4, cierres (+15 more)

### Community 79 - "EstiloDiario.swift"
Cohesion: 0.17
Nodes (9): .body, DialogoDiario, EncabezadoSeccionDiario, FuenteDiario, cursiva, negrita, regular, PulsacionSelloDiario (+1 more)

### Community 80 - "HorizonteCronometro"
Cohesion: 0.17
Nodes (6): HorizonteCronometro, .body, .corriendo, .intentoActivo, .textoScramble, .tiempos

### Community 81 - "ContenedorSalaView"
Cohesion: 0.05
Nodes (41): .cuerpo, ContenedorSalaView, .ajustes, .barraTerminal, .contenidoSala, .cronometro, .esquemaSala, .estadisticas (+33 more)

### Community 82 - "CodingKeys"
Cohesion: 0.15
Nodes (13): CodingKeys, categoria, id, inspeccion, jugadores, jugadoresNoConvocados, numero, revisionModeracion (+5 more)

### Community 83 - "PlumonCajaForma"
Cohesion: 0.10
Nodes (20): PlumonAjustes, .acerca, .apariencia, .body, .cuentaSeccion, .datos, Panel, cuenta (+12 more)

### Community 84 - "ConfiguracionCompetenciaView"
Cohesion: 0.11
Nodes (16): ConfiguracionCompetenciaView, .campos, .error, .estiloHorizonte, .estiloPlumon, .estiloRetro, .formato, .iniciarBoton (+8 more)

### Community 85 - "CrearCategoriaView"
Cohesion: 0.18
Nodes (7): CrearCategoriaView, .body, .contenidoClasico, .puzzle, .textoCrearComo, EventoOption, PuzzleOption

### Community 86 - "BotonRetro"
Cohesion: 0.25
Nodes (16): BotonArcade, .botonSalirTematico, .body, .accionCeder, .body, .controlesRonda, BotonReiniciarCompetencia, AccionSalaPlano (+8 more)

### Community 87 - "handleAuth"
Cohesion: 0.22
Nodes (15): AuthEnv, body(), failure(), handleAuth(), hmac(), randomCode(), randomToken(), sendCode() (+7 more)

### Community 88 - "PaletaPlumon"
Cohesion: 0.09
Nodes (17): Color, EnvironmentValues, .plumon, PaletaPlumon, .amarillo, .amarilloTexto, .azul, .fondo (+9 more)

### Community 89 - "CuvoTimer — continuidad del movimiento en iOS"
Cohesion: 0.14
Nodes (13): Auditoría final independiente (22 dic 2026), Correcciones aplicadas, CuvoTimer — continuidad del movimiento en iOS, Implementado por tema, Límites y auditoría pendiente, Objetivo y referencia, Problemas detectados y correcciones, Rendimiento comparable (Retro, 1.200 tiempos, Debug, 3 iteraciones sin vídeo) (+5 more)

### Community 90 - "SwiftUI"
Cohesion: 0.05
Nodes (27): Charts, .body, EncabezadoBloqueEstadistico, .body, EstiloBloqueTema, .borde, .gradiente, FondoBloqueEstadistico (+19 more)

### Community 91 - ".fetch"
Cohesion: 0.21
Nodes (6): hashToken(), json(), Room, tokenMatches(), tournamentCompetitors(), tournamentRole()

### Community 92 - ".texto"
Cohesion: 0.14
Nodes (17): PenalizacionTiempo, dnf, .id, masDos, ninguna, .titulo, ImagenScrambleView, .colorBordeDiagrama (+9 more)

### Community 93 - "BarraDiario"
Cohesion: 0.15
Nodes (8): BarraDiario, .body, .margenInferior, DiarioContenedor, .barra, .body, .pantalla, PestanaDiarioBoton

### Community 94 - "CronometroSalaView"
Cohesion: 0.07
Nodes (25): CronometroSalaView, .clasificacionTerminal, .encabezado, .esEspectador, .esperaConexionParaIniciar, .esperandoAnfitrion, .estiloEditorial, .estiloHorizonte (+17 more)

### Community 95 - "AjustesComponentes.swift"
Cohesion: 0.11
Nodes (12): AjustesDeslizador, .body, AjustesToggleFila, .body, AjustesVistaPreviaTimer, .body, View, TemporizadorSeccion (+4 more)

### Community 96 - "package.json"
Cohesion: 0.15
Nodes (16): dependencies, jose@^6.3.0, devDependencies, @cloudflare/workers-types@5.20261202.1, typescript@7.0.2, wrangler@4.171.0, ws@8.23.1, name (+8 more)

### Community 97 - "BotonDialogoSala"
Cohesion: 0.07
Nodes (35): AccionesDialogoSala, .body, AjustesSalaView, .accionesInvitacion, .accionesSalidaTematica, .ajustesTematicos, .body, .estiloHorizonte (+27 more)

### Community 98 - "FormaBoleto"
Cohesion: 0.09
Nodes (21): BloqueTema, progreso, promedios, records, resumen, Corte, cabecera, esquinas (+13 more)

### Community 99 - "PaletaDiario"
Cohesion: 0.08
Nodes (39): .cabecera, .body, .body, GraficoProgresoDiario, .body, DatosGraficoDiario, .body, .body (+31 more)

### Community 100 - "PaletaRetro"
Cohesion: 0.12
Nodes (17): .acentoSelector, .fondoSelector, TarjetaCompartirRetro, .bannerTiempo, .body, .colorBanner, .fondoCajaScramble, .fondoHalftone (+9 more)

### Community 102 - "CategoriasView"
Cohesion: 0.18
Nodes (4): CategoriasView, .cabeceraTerminal, .navegacionNativa, .interfazOriginal

### Community 103 - "InicioProveedorCuenta"
Cohesion: 0.15
Nodes (3): InicioProveedorCuenta, AuthenticationServices, GoogleSignIn

### Community 104 - "EdicionResultadoSala"
Cohesion: 0.15
Nodes (12): EdicionResultadoSala, .masDosAplicado, .milisegundos, Penalizacion, correcto, dnf, masDos, MotivoDNF (+4 more)

### Community 105 - "formatoTiempo"
Cohesion: 0.16
Nodes (12): convertirAHoras(), EstadoTiempoReciente, mejor, normal, peor, formatoTiempo(), FormatoVisualTiempo, compacto (+4 more)

### Community 106 - "IdiomaAjuste"
Cohesion: 0.14
Nodes (11): IdiomaAjuste, chinoSimplificado, chinoTradicional, english, espanol, frances, .id, .locale (+3 more)

### Community 107 - "ModeloTiempos.swift"
Cohesion: 0.16
Nodes (10): DireccionOrden, ascendente, descendente, OrdenLista, OrdenSesiones, cantidad, categoria, fecha (+2 more)

### Community 108 - "GeometriaMovimiento"
Cohesion: 0.13
Nodes (5): GeometriaMovimiento, IndicadorSesionMovimiento, View, AnyTransition, .terminalElementoLista

### Community 109 - "ArcadeContenedor"
Cohesion: 0.19
Nodes (7): ArcadeContenedor, .barra, .body, BarraArcade, .body, .margenInferior, IconoDockArcade

### Community 110 - "PlumonSubrayadoForma"
Cohesion: 0.09
Nodes (30): .camposPlumon, .selectorCategoriaPlumon, .selectorRondasPlumon, .encabezado, .clasificacion, .bloqueMetricasPlumon, .promediosPlumon, .metricas (+22 more)

### Community 111 - "ErrorLectura"
Cohesion: 0.15
Nodes (10): ImportadorCSTimer, ErrorLectura, .errorDescription, formato, .mensaje, sesion, Metadatos, Opciones (+2 more)

### Community 112 - "Bloques"
Cohesion: 0.11
Nodes (13): Bloques, distancias, estados, giros, giros_forma, id_forma, ids, libre (+5 more)

### Community 113 - "Estado"
Cohesion: 0.21
Nodes (5): Generador3x3, Busqueda, Estado, Modelo, Rotacion

### Community 114 - "RetroEstadisticas"
Cohesion: 0.17
Nodes (10): RetroEstadisticas, .promedios, .records, .resumen, .tiempos, RetroListaPromedio, .esAo, .extremos (+2 more)

### Community 115 - "Identifiable"
Cohesion: 0.11
Nodes (24): JugadorRonda, Estado, inspeccionando, listo, .orden, resolviendo, terminado, RondaSala (+16 more)

### Community 116 - ".transicion"
Cohesion: 0.31
Nodes (4): RetroNuevaSesion, .body, RetroSesiones, .body

### Community 117 - "FuenteTimerAjuste"
Cohesion: 0.09
Nodes (21): FuenteTimerAjuste, avenirCondensed, avenirNext, avenirNextMedia, dinAlternate, dinCondensed, .especificacion, .esPredeterminado (+13 more)

### Community 118 - "DisenoApp"
Cohesion: 0.09
Nodes (21): AcentoSalaAmigos, azul, coral, lavanda, menta, oro, .tinta, .usaAcentosAmigosPropios (+13 more)

### Community 119 - "HorizonteEtiquetaSeccion"
Cohesion: 0.22
Nodes (9): HorizonteEtiquetaSeccion, .body, .body, TonoHorizonte, cielo, coral, dorado, lavanda (+1 more)

### Community 120 - "ImportacionTiempos"
Cohesion: 0.19
Nodes (6): .sesionesNuevas, CryptoKit, ImportacionTiempos, Registro, Sesion, LectorArchivoImportacion

### Community 121 - "PaletaArcade"
Cohesion: 0.06
Nodes (54): .body, .body, .resumen, .body, .body, BotonRectangularArcade, BrilloArcade, .body (+46 more)

### Community 122 - "AjustesComponentes.swift"
Cohesion: 0.25
Nodes (4): AjustesTarjetaTema, .body, .superficieMiniatura, MitadDiagonalTema

### Community 123 - "PestanaCuvoTimer"
Cohesion: 0.09
Nodes (21): .opciones, .barraPlumon, PestanaCuvoTimer, ajustes, cronometro, estadisticas, sesiones, tiempos (+13 more)

### Community 125 - "TimerState"
Cohesion: 0.16
Nodes (8): TimerState, .enInspeccion, .estaCorriendo, Fase, inspeccion, reposo, resolucion, .intentoActivo

### Community 126 - "Foundation"
Cohesion: 0.15
Nodes (7): Foundation, EstadoCargaHistorial, cargando, error, listo, pendiente, RespaldoTwistyTimer

### Community 127 - "rooms.test.mjs"
Cohesion: 0.15
Nodes (15): assertPurged(), attemptFor(), connect(), correct(), finishTournament(), joinPlayer(), names(), next() (+7 more)

### Community 128 - "EstadoPegatinasScramble"
Cohesion: 0.20
Nodes (3): EstadoPegatinasScramble, Generadores5x5Megaminx, Modelo

### Community 129 - "BarraPlano"
Cohesion: 0.10
Nodes (11): .dockFlotante, .interfazDiseno, BarraPlano, .body, PlanoContenedor, .body, PulsacionIconoBarraPlano, DockTicket (+3 more)

### Community 130 - "TerminalContenedor"
Cohesion: 0.20
Nodes (5): TerminalContenedor, .barra, .body, .intentoActivo, .pantalla

### Community 131 - "DiarioEstadisticas"
Cohesion: 0.22
Nodes (6): DiarioEstadisticas, .paleta, .resumen, .tiempos, DiarioMetrica, .botonBase

### Community 132 - "CodingKeys"
Cohesion: 0.06
Nodes (34): ClaveAnterior, edicionTorneo, CodingKeys, edicionResultado, estado, id, mediaEnMilisegundos, milisegundos (+26 more)

### Community 133 - "Item"
Cohesion: 0.23
Nodes (4): TrazadoProgresoDiario, .body, Datos, Geometria

### Community 134 - "FuenteSuperficieCronometro"
Cohesion: 0.29
Nodes (3): FuenteSuperficieCronometro, RubikViewModel, .esRecordDelUltimoResultado

### Community 135 - "PaletaPlano"
Cohesion: 0.05
Nodes (42): .contenidoPlano, .numeroRonda, .detallePlano, ChaflanPlano, colorPlano(), CotaPlano, .body, EtiquetaPlano (+34 more)

### Community 137 - "CoordenadasColor"
Cohesion: 0.20
Nodes (9): CoordenadasColor, colores_del_par, giros_pares, giros_simples, indices, mascaras_id, pares, mascaras() (+1 more)

### Community 138 - "GraficoTerminal"
Cohesion: 0.16
Nodes (9): puntos, GraficoTerminal, .body, DatosTrazado, Geometria, Serie, .primero, .rango (+1 more)

### Community 139 - "ContentView"
Cohesion: 0.15
Nodes (7): ContentView, .esquemaActivo, .esquemaManual, .pestana, .sigueSistema, .temaEfectivo, EnvironmentValues

### Community 140 - "PulsacionPlana"
Cohesion: 0.38
Nodes (3): EstadisticasCronometroView, .body, .tiempos

### Community 141 - ".accion"
Cohesion: 0.36
Nodes (3): VistaHistorialTiempo, .cabeceraDiario, .cabeceraTerminal

### Community 142 - "Find Skills"
Cohesion: 0.14
Nodes (13): Common Skill Categories, Find Skills, How to Help Users Find Skills, Step 1: Understand What They Need, Step 2: Check the Leaderboard First, Step 3: Search for Skills, Step 4: Verify Quality Before Recommending, Step 5: Present Options to the User (+5 more)

### Community 143 - "CuvoTimer"
Cohesion: 0.20
Nodes (4): CuvoTimer, .body, AparienciaDiseno, SwiftData

### Community 144 - "FTOCore.cpp"
Cohesion: 0.11
Nodes (23): acortar(), aplicar(), Atajo, fin, inicio, pasos, Azar, buscarAtajo() (+15 more)

### Community 145 - "MenuCompetirView"
Cohesion: 0.09
Nodes (15): BotonCompetencia, DisenoApp, IconoSalaDiario, .body, MenuCompetirView, .accion, .confirmacionDiario, .confirmacionTerminal (+7 more)

### Community 146 - "Ruta"
Cohesion: 0.14
Nodes (12): Giro, Giro4, ancho, capa, codigo, eje, firma, Ruta (+4 more)

### Community 147 - ".body"
Cohesion: 0.20
Nodes (6): .body, InterruptorArcade, InterruptorDiario, InterruptorPlano, InterruptorTerminal, InterruptorTicket

### Community 148 - ".promedio"
Cohesion: 0.08
Nodes (14): ArcadeMetrica, PulsacionMetricaArcade, EstiloVisual, MetricaView, .body, .metricaClasica, .metricaTerminal, View (+6 more)

### Community 149 - "TicketEstadisticas"
Cohesion: 0.11
Nodes (16): CodigoBarrasTicket, .body, CorteSeccionTicket, .body, .pantalla, FondoMetricaRecordTicket, GraficoTicket, .body (+8 more)

### Community 150 - "HorizonteEstadisticas"
Cohesion: 0.16
Nodes (12): HorizonteEstadisticas, ItemEditorial, .promedios, .records, .resumen, .tiempos, HorizonteListaPromedio, .esAo (+4 more)

### Community 151 - "PanelOrden"
Cohesion: 0.14
Nodes (11): PanelOrden, .body, .fondo, Lista, sesiones, tiempos, .texto, View (+3 more)

### Community 152 - "RetroContenedor"
Cohesion: 0.21
Nodes (6): BarraRetro, .body, RetroContenedor, .barra, .body, .paleta

### Community 153 - ".cuadricula"
Cohesion: 0.10
Nodes (4): .contenidoSuperior, AlturaPromediosTerminal, .animatableData, CajaMezclaTerminal

### Community 154 - "verificar-categoria-salas.mjs"
Cohesion: 0.20
Nodes (3): base, rutaSalas, sockets

### Community 155 - ".compartir"
Cohesion: 0.08
Nodes (14): UIImage, LinkPresentation, DatosTiempoCompartido, ElementoImagenCompartida, EstiloTarjetaCompartir, clasico, horizonte, plumon (+6 more)

### Community 156 - "FuenteSelectorFila"
Cohesion: 0.36
Nodes (6): FuenteSelectorFila, .body, FuenteSelectorTerminal, FuenteSelectorView, .body, .filaFuenteTimer

### Community 157 - ".aplicar"
Cohesion: 0.24
Nodes (6): .intentos, .body, .marcasPlumon, .textoMeta, .textoPromedio, textoPromedioCompetencia()

### Community 158 - ".texto"
Cohesion: 0.07
Nodes (19): tintaPenalizacionDiario(), .detalleClasico, AlineacionTiempoCuadricula, CuadriculaTiempos, .body, .columnas, .separacion, FondoTarjetaTiempo (+11 more)

### Community 159 - "SquareOneCore.cpp"
Cohesion: 0.08
Nodes (41): acortar(), agregar(), aplicar(), Atajo, fin, inicio, reemplazo, Azar (+33 more)

### Community 160 - "TarjetaCompartirTicket"
Cohesion: 0.21
Nodes (4): FormaPNGTicket, RecortePNGTicket, TarjetaCompartirTicket, .body

### Community 161 - "VariantePlumon"
Cohesion: 0.13
Nodes (12): PestanaSala, ajustes, cronometro, estadisticas, VariantePlumon, claro, .colorScheme, .icono (+4 more)

### Community 162 - "PracticaSplitsModelo"
Cohesion: 0.06
Nodes (39): DetalleIntentoSplits, .body, EstadisticasSplitsView, .body, FormularioSesionSplits, .body, nombreFaseSplits(), SesionesSplitsView (+31 more)

### Community 163 - "RetroCronometro"
Cohesion: 0.14
Nodes (12): .body, PenalizacionesRetro, .body, RetroDetalleTiempo, .accionesTiempo, .body, .categoriaActual, .encabezado (+4 more)

### Community 164 - "compilerOptions"
Cohesion: 0.20
Nodes (9): compilerOptions, module, moduleResolution, noEmit, skipLibCheck, strict, target, types (+1 more)

### Community 165 - "PaletaTicket"
Cohesion: 0.14
Nodes (22): .body, PaletaTicket, .acento, .borde, .fondo, .hero, .secundario, .sombra (+14 more)

### Community 167 - "TarjetaEstadoVacio"
Cohesion: 0.13
Nodes (9): TarjetaEstadoVacio, .acento, .body, Contenido, estadisticas, .icono, .mensaje, .titulo (+1 more)

### Community 169 - "CompetenciaSimulada"
Cohesion: 0.11
Nodes (25): colorEstado(), colorEstadoHorizonte(), colorEstadoRetro(), corteEn(), DetalleCompetenciaView, .body, .detalleClasico, .detalleHorizonte (+17 more)

### Community 170 - "scripts"
Cohesion: 0.33
Nodes (6): scripts, dev, migrate:local, test, typecheck, verify:rooms

### Community 171 - "CuentaView.swift"
Cohesion: 0.25
Nodes (4): BotonCuentaEditorial, BotonCuentaStyle, CampoCuentaStyle, View

### Community 172 - "Cancelacion"
Cohesion: 0.40
Nodes (4): Cancelacion, cancelado, contexto, visitas

### Community 173 - "ScrambleEngineError"
Cohesion: 0.09
Nodes (8): GeneradorCiegas, GeneradorPyraminx, Modelo, GeneradorSquareOne, ScrambleEngineError, .errorDescription, generacion, recursosNoEncontrados

### Community 174 - "SimuladorCompetencia"
Cohesion: 0.08
Nodes (13): Combine, .body, ArchivoCompetencias, AvisoCompetencia, activa, guardado, recuperado, SimuladorCompetencia (+5 more)

### Community 175 - "Panel"
Cohesion: 0.25
Nodes (8): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar

### Community 176 - "TrazadoGrafico"
Cohesion: 0.53
Nodes (3): TrazadoGrafico, .body, Cache

### Community 177 - "Sendable"
Cohesion: 0.14
Nodes (9): ImportarTiemposView, .alturaPanel, .body, .contenidoClasico, .contenidoTerminal, FuenteImportacion, csTimer, cubeTime (+1 more)

### Community 178 - "IconoBotonRetro"
Cohesion: 0.08
Nodes (27): .cabeceraSala, .bloqueScramble, .body, .body, .body, AparienciaRetro, CajaRetro, Color (+19 more)

### Community 179 - "Animation"
Cohesion: 0.33
Nodes (3): Animation, .terminalResorte, .terminalResorteRapido

### Community 180 - "RetroCronometro"
Cohesion: 0.13
Nodes (11): .esperaConfigurada, .tamanoTimerConfigurado, .contenido, .textoCompleto, .instrumento, RetroCronometro, .corriendo, .intentoActivo (+3 more)

### Community 181 - "HorizonteSesiones"
Cohesion: 0.27
Nodes (4): HorizonteNuevaSesion, .body, HorizonteSesiones, .body

### Community 182 - "ExportarTiemposView"
Cohesion: 0.08
Nodes (14): DocumentoExportacion, .readableContentTypes, ExportarTiemposView, .body, .contenidoClasico, .contenidoTerminal, .totalTiempos, FilaArchivoTerminal (+6 more)

### Community 183 - "ScrambleService"
Cohesion: 0.16
Nodes (7): .menuCategoriasTerminal, ScrambleEngine, EstadoScramble, error, listo, preparando, ScrambleService

### Community 184 - "ErrorSala"
Cohesion: 0.12
Nodes (15): ErrorSala, accesoGuardado, codigoInvalido, configuracion, expulsado, formatoTorneoInvalido, intentoEnConflicto, nombreInvalido (+7 more)

### Community 185 - "GlifoTerminal"
Cohesion: 0.12
Nodes (15): .body, EncabezadoHojaAjustesTerminal, .body, IdiomaSelectorPlano, .body, IdiomaSelectorTerminal, .body, .aparienciaTerminal (+7 more)

### Community 186 - "ErrorLectura"
Cohesion: 0.22
Nodes (7): ErrorExportacion, datosFueraDeRango, .errorDescription, ErrorLectura, demasiadoGrande, .errorDescription, .mensaje

### Community 187 - "TemaSelectorView"
Cohesion: 0.13
Nodes (7): MitadDiagonalHorizonte, TemaSelectorView, .body, .columnas, .detentes, .temaVisible, .selectorTemaClasico

### Community 188 - "Estilo"
Cohesion: 0.50
Nodes (4): Estilo, destructivo, primario, secundario

### Community 189 - ".digito"
Cohesion: 0.22
Nodes (6): .body, HorizonteFranjaHorizonte, .body, HorizonteTipografia, .encabezado, .hero

### Community 191 - "TamanoScramble"
Cohesion: 0.14
Nodes (12): TamanoScramble, grande, .id, mediano, .nombre, pequeno, .tamanoFuente, AjustesVistaPreviaScramble (+4 more)

### Community 192 - "AjustesInicioCronometro"
Cohesion: 0.25
Nodes (6): AjustesAviso, AjustesInformacionApp, .version, AjustesInicioCronometro, .tamanoScrambleAjustado, .textoScramble

### Community 193 - "ViewModifier"
Cohesion: 0.07
Nodes (37): .estadoTorneo, .progresoRonda, .historialTorneos, ClasificacionTorneoOnlineView, .body, ConfigurarTorneoOnlineView, .body, DatoTematicoTorneo (+29 more)

### Community 196 - ".scramble"
Cohesion: 0.08
Nodes (17): Generador4x4, GeneradorFTO, Puzzle, cincoPorCinco, cincoPorCincoCiegas, cuatroPorCuatro, cuatroPorCuatroCiegas, dosPorDos (+9 more)

### Community 200 - ".body"
Cohesion: 0.27
Nodes (15): .body, .contenidoDiario, FondoArcade, .body, .body, .body, .listaDiario, .body (+7 more)

### Community 202 - "RitmoMovimiento"
Cohesion: 0.10
Nodes (22): AnimarMovimiento, EnvironmentValues, .movimientoHabilitado, Movimiento, .activo, RitmoMovimiento, .animacion, contenido (+14 more)

### Community 210 - "CGFloat"
Cohesion: 0.19
Nodes (7): Color, Modo, completo, encabezado, miniatura, sutil, SuperficieHorizonteModifier

### Community 215 - ".body"
Cohesion: 0.15
Nodes (11): BorradoMovimientoHistorial, MovimientoHistorial, .marcosActivos, MovimientoDisposicion, .propiedades, .marcosLista, Arquitectura y puntos de entrada, Ritmos establecidos (+3 more)

### Community 227 - "build-3x3-tables.py"
Cohesion: 0.09
Nodes (10): Giro, Giros, empaquetar(), main(), palabras(), empaquetar(), main(), empaquetar() (+2 more)

## Knowledge Gaps
- **1079 isolated node(s):** `.tiempos`, `.tieneDetalle`, `.promedio`, `.tiempos`, `.esRecord` (+1074 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1826 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **11 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TemaApp` connect `TemaApp` to `PaletaPlano`, `ContentView`, `TarjetaRondaCompetencia`, `PaletaTerminal`, `SalasOnlineView`, `MenuCompetirView`, `.body`, `PaletaHorizonte`, `TarjetaPromedioClasica`, `GlifoTerminal`, `GeneradoresNativos`, `.compartir`, `.cuadricula`, `VariantePlumon`, `PracticaSplitsModelo`, `PaletaTicket`, `String`, `.font`, `IconoPuzzle`, `View`, `TemaSelectorView`, `RetroAjustes`, `HorizonteAjustes`, `TarjetaCompartirClasica`, `ContenedorSalaView`, `PlumonCajaForma`, `BotonRetro`, `BotonDialogoSala`, `PaletaDiario`, `CategoriasView`, `Identifiable`, `PaletaArcade`, `AjustesComponentes.swift`?**
  _High betweenness centrality (0.121) - this node is a cross-community bridge._
- **Are the 35 inferred relationships involving `Tiempo` (e.g. with `.recientes` and `.body`) actually correct?**
  _`Tiempo` has 35 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.tiempos`, `.tieneDetalle`, `.promedio` to the rest of the system?**
  _1079 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `informe.md` be split into smaller, more focused modules?**
  _Cohesion score 0.07977207977207977 - nodes in this community are weakly interconnected._
- **Why does `SwiftUI` connect `SwiftUI` to `informe.md`, `PantallaConCabeceraDesplazable`, `MovimientoHistorial`, `CronometroView`, `TemaApp`, `Int`, `TarjetaPromedioRetro`, `Miniatura`, `PlumonTrazos.swift`, `EstiloTicket.swift`, `TarjetaRondaCompetencia`, `SalasOnlineView`, `GlifoTerminal`, `TarjetaPlumon`, `Tiempo`, `HorizonteEstilo.swift`, `EstadoMarcaPlumon`, `HorizonteDetalleTiempo`, `IconoPuzzle`, `CronometroCompetenciaView`, `FilaTiempoTicket`, `CompetenciasView`, `View`, `DiarioCronometro`, `UIKit`, `PlumonCronometro`, `PlanoCronometro`, `TicketCronometro`, `RetroAjustes`, `BotonCabeceraClasica`, `PlumonDetalleTiempo`, `ListaTiemposView`, `HorizonteAjustes`, `EstiloDiario.swift`, `HorizonteCronometro`, `ContenedorSalaView`, `ConfiguracionCompetenciaView`, `CrearCategoriaView`, `PaletaPlumon`, `BarraDiario`, `AjustesComponentes.swift`, `BotonDialogoSala`, `PaletaDiario`, `CategoriasView`, `IdiomaAjuste`, `GeometriaMovimiento`, `ArcadeContenedor`, `.transicion`, `PaletaArcade`, `PestanaCuvoTimer`, `.medidaElegida`, `BarraPlano`, `DiarioEstadisticas`, `FuenteSuperficieCronometro`, `PaletaPlano`, `LectorAparienciaSistema`, `GraficoTerminal`, `ContentView`, `CuvoTimer`, `MenuCompetirView`, `.promedio`, `TicketEstadisticas`, `PanelOrden`, `RetroContenedor`, `.cuadricula`, `.compartir`, `FuenteSelectorFila`, `.texto`, `TarjetaCompartirTicket`, `PracticaSplitsModelo`, `RetroCronometro`, `TarjetaEstadoVacio`, `CompetenciaSimulada`, `CuentaView.swift`, `TrazadoGrafico`, `IconoBotonRetro`, `Animation`, `RetroCronometro`, `HorizonteSesiones`, `ExportarTiemposView`, `GlifoTerminal`, `TemaSelectorView`, `TamanoScramble`, `AjustesInicioCronometro`, `ViewModifier`, `AjustesDesplazables`, `RitmoMovimiento`?**
  _High betweenness centrality (0.089) - this node is a cross-community bridge._
- **Are the 33 inferred relationships involving `TemaApp` (e.g. with `.body` and `.body`) actually correct?**
  _`TemaApp` has 33 INFERRED edges - model-reasoned connections that need verification._
- **Should `PlumonEstadisticas` be split into smaller, more focused modules?**
  _Cohesion score 0.09872241579558652 - nodes in this community are weakly interconnected._