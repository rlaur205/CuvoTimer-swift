# Graph Report - rubik-timer-swift  (2026-12-19)

## Corpus Check
- 198 files · ~196,611 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 30 file(s) not represented in the graph (top: .ttf 11, .jsonc 6, .bin 5)

## Summary
- 4602 nodes · 11765 edges · 208 communities (183 shown, 25 thin omitted)
- Extraction: 83% EXTRACTED · 17% INFERRED · 0% AMBIGUOUS · INFERRED: 2033 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `88007dc7`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- informe.md
- PlumonEstadisticas
- PaletaTerminal
- ImportarTiemposView
- String
- TemaApp
- Int
- CuentaView
- CronometroSala
- Item
- Modelo
- HorizonteDetalleTiempo
- RubikViewModel
- TarjetaRondaCompetencia
- PlumonTrazos.swift
- PaletaPlano
- TamanoScramble
- CaseIterable
- PanelOrden
- Alinear
- PaletaHorizonte
- AjustesView
- provider-auth.ts
- avg
- SuperficieCronometro
- Path
- GeneradoresNativos
- Bloques
- TarjetaPlumon
- Bloques
- Final
- IconoTerminal
- TarjetaPromedioClasica
- ExportarTiemposView
- EstadoMarcaPlumon
- PlumonContenedor
- HorizonteEstilo.swift
- DisenoApp
- DisenoApp
- .body
- rooms.test.mjs
- .scramble
- ImagenScrambleView
- CronometroCompetenciaView
- AjustesSalaView
- PaletaArcade
- index.ts
- .body
- RetroEstilo.swift
- .generar
- .body
- DiarioContenedor
- Foundation
- SalasOnlineView
- EstadisticasView
- Miniatura
- PlumonDetalleTiempo
- colorPlano
- Forma
- Corte
- TicketCronometro
- DetalleCompetenciaView
- RetroContenedor
- .body
- RetroAjustes
- RondaSala
- ArcadeCronometro
- GeneradorFto
- CoordenadasColor
- .texto
- Sendable
- ViewModifier
- HorizonteAjustes
- TarjetaHorizonte
- ErrorLectura
- IdiomaAjuste
- Ruta
- Generador4x4
- CuvoTimer · Informe de uso y arquitectura
- UIKit
- HorizonteCronometro
- FuenteScrambleAjuste
- PlanoCronometro
- PlumonAjustes
- ConfiguracionCompetenciaView
- Codable
- View
- handleAuth
- PaletaPlumon
- EstiloTerminal.swift
- TarjetaCompartirArcade
- Room
- HorizonteEstadisticas
- CrearCategoriaView
- CronometroSalaView
- TemporizadorSeccion
- PlumonSubrayadoForma
- CompetenciasView
- RetroDetalleTiempo
- ViewModifier
- Busqueda
- ExportadorTiempos
- EstiloPlano.swift
- .body
- U32
- ErrorLectura
- EstadisticasCronometroView
- EstadisticasView
- PlanoEstadisticas
- ArcadeContenedor
- VariantePlumon
- ErrorLectura
- BarraPlano
- Estado
- RetroEstadisticas
- View
- TarjetaCompartirClasica
- FuenteTimerAjuste
- PaletaRetro
- .body
- TerminalContenedor
- EspecificacionFuente
- UIKit
- SalasOnlineView.swift
- AjustesInicioCronometro
- Fase
- SalasOnlineViewModel
- TimerAreaView
- EstadoPegatinasScramble
- .presentar
- MetricaView
- TarjetaCompartirPlano
- PaletaTicket
- BotonRetro
- ContentView
- Panel
- ContenedorSalaView
- CuvoTimer
- AlturaPromediosTerminal
- EstiloTerminal.swift
- TicketContenedor
- RetroCronometro
- Find Skills
- TiempoDetalleView
- FTOCore.cpp
- IconoBotonRetro
- ConfiguracionCompetencia
- SquareOneCore.cpp
- TrazadoProgresoDiario
- .titulo
- TimerState
- CodingKeys
- Pegatina
- Tiempo
- Tinta
- .texto
- FuenteAjuste
- IconoBotonPlumon
- FuenteSelectorFila
- AjustesTarjetaTema
- IconoPuzzle
- CodingKeys
- ArchivoHistorial
- FuenteSuperficieCronometro
- compilerOptions
- puntos
- .arco
- Panel
- CirculoPestanaPlumon
- GlifoTerminal
- .placeSubviews
- PaletaDiario
- EncabezadoHojaAjustesTerminal
- SimuladorCompetencia
- Salas locales
- BloqueTema
- Guía de uso
- Serie
- SwiftUI
- HorizonteEstilo.swift
- Estado
- .init
- ScrambleService
- ErrorSala
- Galería
- Cancelacion
- VarianteHorizonte
- RecortePNGTicket
- PresionBarraTerminal
- Animation
- .init
- RubikAppViewModel.swift
- Generación de scrambles y diagramas
- Compilación y mantenimiento
- .scramble
- Penalizaciones y cálculos
- Ruta
- AGENTS.md
- build-3x3-tables.py
- CodingKeys

## God Nodes (most connected - your core abstractions)
1. `Tiempo` - 166 edges
2. `TemaApp` - 131 edges
3. `RubikViewModel` - 111 edges
4. `SalasOnlineViewModel` - 78 edges
5. `DisenoApp` - 67 edges
6. `FuenteTimerAjuste` - 63 edges
7. `CronometroSalaView` - 61 edges
8. `CompetenciaSimulada` - 61 edges
9. `PaletaArcade` - 60 edges
10. `PaletaHorizonte` - 57 edges

## Surprising Connections (you probably didn't know these)
- `Modelo de datos y persistencia` --references--> `Tiempo`  [INFERRED]
  informe.md → CuvoTimer/ModeloTiempos.swift
- `Arquitectura y recorrido de una resolución` --references--> `RubikViewModel`  [INFERRED]
  informe.md → CuvoTimer/RubikAppViewModel.swift
- `Arquitectura y recorrido de una resolución` --references--> `RetroContenedor`  [INFERRED]
  informe.md → Retro/RetroContenedor.swift
- `.ajustesTematicos` --calls--> `CabeceraPlano`  [INFERRED]
  Competencias/AjustesSalaView.swift → Plano/EstiloPlano.swift
- `.totalTiempos` --references--> `RubikViewModel`  [INFERRED]
  Ajustes/Pantallas/ExportarTiemposView.swift → CuvoTimer/RubikAppViewModel.swift

## Import Cycles
- None detected.

## Communities (208 total, 25 thin omitted)

### Community 0 - "informe.md"
Cohesion: 0.20
Nodes (6): Documentación de CuvoTimer, Compilar en Xcode, Funciones, Primeros pasos, Tablas de los generadores locales, Avisos de fuentes incluidas

### Community 1 - "PlumonEstadisticas"
Cohesion: 0.18
Nodes (12): PlumonEstadisticas, ItemPlumon, .progreso, .promedios, .records, .resumen, .tiempos, VentanaPlumon (+4 more)

### Community 2 - "PaletaTerminal"
Cohesion: 0.10
Nodes (24): PaletaTerminal, .azul, .borde, .cian, .codigo, .divisor, .elevada, .fondo (+16 more)

### Community 3 - "ImportarTiemposView"
Cohesion: 0.16
Nodes (10): ImportarTiemposView, .alturaPanel, .body, .contenidoClasico, .contenidoTerminal, .sesionesNuevas, FuenteImportacion, csTimer (+2 more)

### Community 5 - "TemaApp"
Cohesion: 0.03
Nodes (66): EnvironmentValues, .temaApp, TemaApp, .acento, arcadeClaro, arcadeOscuro, arena, atardecer (+58 more)

### Community 6 - "Int"
Cohesion: 0.09
Nodes (31): aplicarGirosTernarios(), CuboDiagramaTerminal, DibujoCuboTarjetaTerminal, .body, DibujoCuboTerminal, DibujoFTOTerminal, DibujoMegaminxTerminal, Cara (+23 more)

### Community 7 - "CuentaView"
Cohesion: 0.05
Nodes (34): BotonCuentaEditorial, CuentaView, .body, .botonCerrarSesion, .contenido, .estiloHorizonte, .estiloPlumon, .estiloRetro (+26 more)

### Community 8 - "CronometroSala"
Cohesion: 0.15
Nodes (4): CronometroSala, .scrambleListo, .body, .botonSiguienteRonda

### Community 9 - "Item"
Cohesion: 0.12
Nodes (15): Item, .id, .pantalla, GraficoTicket, .body, MetricaTicket, SelloGomaTicket, .body (+7 more)

### Community 10 - "Modelo"
Cohesion: 0.07
Nodes (27): Camino, cubo(), cuvo_bld_ajuste3(), cuvo_bld_formatear(), formatear(), Atajo, ajuste, camino (+19 more)

### Community 11 - "HorizonteDetalleTiempo"
Cohesion: 0.15
Nodes (10): .body, HorizonteTipografia, InsigniaPenalizacionHorizonte, .body, HorizonteDetalleTiempo, .body, .categoriaActual, .encabezado (+2 more)

### Community 12 - "RubikViewModel"
Cohesion: 0.08
Nodes (8): .body, RubikViewModel, .puedeEditarHistorial, .resultadoCronometro, .scrambleActual, .scrambleListo, .body, .accionesTiempo

### Community 13 - "TarjetaRondaCompetencia"
Cohesion: 0.11
Nodes (18): nombreRondaCompetencia(), TarjetaRondaCompetencia, .colorSecundario, .colorTexto, .editable, .encabezado, .estiloHorizonte, .estiloPlumon (+10 more)

### Community 14 - "PlumonTrazos.swift"
Cohesion: 0.15
Nodes (20): .scramble, BordeRasgadoDiario, BordePlumonModifier, BotonPlumon, EnvironmentValues, .escalaPanelAjustes, EscalaPanelAjustesKey, MarcoPlumonModifier (+12 more)

### Community 15 - "PaletaPlano"
Cohesion: 0.19
Nodes (18): PaletaPlano, .acento, .amarillo, .borde, .bordeSuave, .cian, .coral, .esmeralda (+10 more)

### Community 16 - "TamanoScramble"
Cohesion: 0.14
Nodes (9): TamanoScramble, grande, .id, mediano, .nombre, pequeno, .tamanoFuente, TextoSeccion (+1 more)

### Community 17 - "CaseIterable"
Cohesion: 0.09
Nodes (20): DireccionOrden, ascendente, descendente, OrdenLista, OrdenSesiones, cantidad, categoria, fecha (+12 more)

### Community 18 - "PanelOrden"
Cohesion: 0.13
Nodes (11): PanelOrden, .body, .fondo, Lista, sesiones, tiempos, .opciones, .texto (+3 more)

### Community 19 - "Alinear"
Cohesion: 0.10
Nodes (20): Alinear, canonicas, CANT_SIM, giros_triplet, Posicion, bloques, centros, esquinas (+12 more)

### Community 20 - "PaletaHorizonte"
Cohesion: 0.06
Nodes (36): .fondoPestanaNativa, HorizonteFondoPintura, .body, HorizontePaisajeView, .body, .esOscura, .paletaActiva, .body (+28 more)

### Community 21 - "AjustesView"
Cohesion: 0.10
Nodes (16): CategoriasView, .interfazOriginal, ListaTiemposView, .animacionOrden, DetalleSeleccionado, .id, .lista, .listaDiario (+8 more)

### Community 22 - "provider-auth.ts"
Cohesion: 0.16
Nodes (18): fetch(), activeSession(), encoder, fail(), handleProviderAuth(), keys, nowSeconds(), parse() (+10 more)

### Community 23 - "avg"
Cohesion: 0.12
Nodes (23): .folio, TiemposPBView, .body, .columnas, .pbMo3, avg(), calcularAvg(), calcularMo3() (+15 more)

### Community 24 - "SuperficieCronometro"
Cohesion: 0.15
Nodes (9): SuperficieCronometro, .area, .body, .estiloEditorial, .gestoInicio, .inspeccionActivada, .lecturaCronometro, .puedeIniciar (+1 more)

### Community 25 - "Path"
Cohesion: 0.31
Nodes (3): Path, SemillaPlumon, .body

### Community 26 - "GeneradoresNativos"
Cohesion: 0.16
Nodes (7): GeneradoresNativos, EstadoEsquinas, MapaEsquinas, Modelo, Punto, .coordenadas, .opuesto

### Community 27 - "Bloques"
Cohesion: 0.14
Nodes (13): canonico(), clave_reduccion(), Distancias, forma(), HashHexagonos, Hexagonos, aristas, centros (+5 more)

### Community 28 - "TarjetaPlumon"
Cohesion: 0.05
Nodes (26): ImagenDiagramaCompartido, DiagramaTarjetaPlumon, cubo, imagen, DibujoDiagramaPlumon, .body, Color, MarcoDetallePlumon (+18 more)

### Community 29 - "Bloques"
Cohesion: 0.11
Nodes (13): Bloques, distancias, estados, giros, giros_forma, id_forma, ids, libre (+5 more)

### Community 30 - "Final"
Cohesion: 0.18
Nodes (10): Esquinas, estados, giros, ids, Final, anillos, distancias, giros (+2 more)

### Community 31 - "IconoTerminal"
Cohesion: 0.06
Nodes (31): .body, Forma, IconoTerminal, ajustesSala, .ancho, arrowUpRight, back, chartBar (+23 more)

### Community 32 - "TarjetaPromedioClasica"
Cohesion: 0.12
Nodes (16): .paletaBloques, TarjetaPromedioClasica, .acentoSecundario, .acentoTerciario, .bloqueHero, .bloqueLista, .body, .bordeTarjeta (+8 more)

### Community 33 - "ExportarTiemposView"
Cohesion: 0.09
Nodes (13): DocumentoExportacion, .readableContentTypes, ExportarTiemposView, .body, .contenidoClasico, .tiemposOmitidosTwisty, .totalTiempos, FilaArchivoTerminal (+5 more)

### Community 34 - "EstadoMarcaPlumon"
Cohesion: 0.14
Nodes (13): .distintivo, EstadoMarcaPlumon, campeon, clasifica, eliminado, enCurso, finalista, noClasifica (+5 more)

### Community 35 - "PlumonContenedor"
Cohesion: 0.16
Nodes (10): .barraPlumon, BarraPlumon, PestanaCuvoTimer, .iconoPlumon, .idAccesibilidadPlumon, .tituloPlumon, PlumonContenedor, .barraPlumon (+2 more)

### Community 36 - "HorizonteEstilo.swift"
Cohesion: 0.09
Nodes (19): .body, .encabezado, .body, ConfirmacionHorizonte, .body, HorizonteEncabezado, .body, HorizontePanel (+11 more)

### Community 37 - "DisenoApp"
Cohesion: 0.07
Nodes (34): BotonTarjetaCompetencia, .etiqueta, DistintivoCompetencia, .body, .color, .estiloHorizonte, .estiloRetro, FondoTarjetaCompetencia (+26 more)

### Community 38 - "DisenoApp"
Cohesion: 0.11
Nodes (16): BotonCuentaStyle, CampoCuentaStyle, View, TarjetaSala, DisenoApp, arcade, clasico, diario (+8 more)

### Community 39 - ".body"
Cohesion: 0.10
Nodes (21): PulsacionMetricaArcade, .contenidoTicket, .detalleArcade, .body, .body, .body, .body, CodigoBarrasTicket (+13 more)

### Community 40 - "rooms.test.mjs"
Cohesion: 0.05
Nodes (29): dependencies, jose@^6.3.0, devDependencies, @cloudflare/workers-types@5.20261202.1, typescript@7.0.2, wrangler@4.171.0, ws@8.23.1, name (+21 more)

### Community 41 - ".scramble"
Cohesion: 0.09
Nodes (8): GeneradorCiegas, GeneradorPyraminx, Modelo, GeneradorSquareOne, ScrambleEngineError, .errorDescription, generacion, recursosNoEncontrados

### Community 42 - "ImagenScrambleView"
Cohesion: 0.13
Nodes (14): .diagrama, .diagramaTerminal, CapturadorDiagrama, Estado, cargando, error, listo, DiagramaSegunSolicitud (+6 more)

### Community 43 - "CronometroCompetenciaView"
Cohesion: 0.09
Nodes (19): CronometroCompetenciaView, .body, Carga, .configuracion, .diagramaEditorial, .esFinal, .estiloHorizonte, .estiloPlumon (+11 more)

### Community 44 - "AjustesSalaView"
Cohesion: 0.07
Nodes (28): .body, InterruptorArcade, AjustesSalaView, .ajustesTematicos, .body, .estiloHorizonte, .estiloPlumon, .estiloRetro (+20 more)

### Community 45 - "PaletaArcade"
Cohesion: 0.19
Nodes (11): PaletaArcade, .acento, .borde, .fondo, .profunda, .secundario, .sombra, .superficie (+3 more)

### Community 46 - "index.ts"
Cohesion: 0.10
Nodes (28): awardRound(), categories, DnfReason, emptyStats(), Env, fetch(), hasHistory(), hashToken() (+20 more)

### Community 47 - ".body"
Cohesion: 0.08
Nodes (56): .body, .pantalla, .encabezado, .body, ArcadePulsador, .body, BotonRectangularArcade, BrilloArcade (+48 more)

### Community 48 - "RetroEstilo.swift"
Cohesion: 0.09
Nodes (21): .bloqueScramble, .body, .body, AparienciaRetro, CajaRetro, Color, ConfirmacionRetro, .body (+13 more)

### Community 49 - ".generar"
Cohesion: 0.21
Nodes (6): Generadores6x6y7x7, Cubo, .longitud, seis, siete, Modelo

### Community 50 - ".body"
Cohesion: 0.16
Nodes (11): .pantalla, ArcadeEstadisticas, .resumen, .tiempos, ArcadeMetrica, GraficoArcade, .body, TrazoArcade (+3 more)

### Community 51 - "DiarioContenedor"
Cohesion: 0.10
Nodes (13): .transicion, BarraDiario, .body, .margenInferior, DesplazamientoDiario, .animatableData, DiarioContenedor, .barra (+5 more)

### Community 52 - "Foundation"
Cohesion: 0.14
Nodes (7): Foundation, EstadoCargaHistorial, cargando, error, listo, pendiente, RespaldoTwistyTimer

### Community 53 - "SalasOnlineView"
Cohesion: 0.06
Nodes (26): .accionesInvitacion, .ajustesNativos, CederAnfitrionSalaView, .body, IconoSalaDiario, .body, BotonSalaClasica, GrupoAccionesSalaClasica (+18 more)

### Community 54 - "EstadisticasView"
Cohesion: 0.13
Nodes (10): EntradaPanelEstadisticoTerminal, EstadisticasView, .actual, .body, .contenidoTerminal, .estiloProgreso, .estiloPromedios, .estiloRecords (+2 more)

### Community 55 - "Miniatura"
Cohesion: 0.09
Nodes (19): SelectorDiseno, .columnas, .cuadricula, Miniatura, arcade, clasico, diario, .diseno (+11 more)

### Community 56 - "PlumonDetalleTiempo"
Cohesion: 0.12
Nodes (12): .pantalla, PlumonDetalleTiempo, .categoriaActual, .colorHero, .colorSubrayadoFirma, .esMejor, .tiempo, PlumonFilaTiempo (+4 more)

### Community 58 - "Forma"
Cohesion: 0.08
Nodes (23): Forma, cima, corte, distancia, fondo, giros, paridad, Giro (+15 more)

### Community 59 - "Corte"
Cohesion: 0.18
Nodes (11): FormaBoleto, Corte, cabecera, esquinas, exportacion, lateral, recibo, rifa (+3 more)

### Community 60 - "TicketCronometro"
Cohesion: 0.15
Nodes (11): DialogoTicket, DigitosTicket, .body, TicketCronometro, .activo, .body, .encabezado, .paleta (+3 more)

### Community 61 - "DetalleCompetenciaView"
Cohesion: 0.13
Nodes (19): .nombres, colorEstado(), colorEstadoHorizonte(), colorEstadoRetro(), corteEn(), DetalleCompetenciaView, .body, .detalleClasico (+11 more)

### Community 62 - "RetroContenedor"
Cohesion: 0.20
Nodes (8): BarraRetro, PestanaCuvoTimer, .icono, .titulo, RetroContenedor, .barra, .body, .paleta

### Community 63 - ".body"
Cohesion: 0.09
Nodes (26): FilasPNGArcade, FilasTarjetaDiario, DatosPromedioCompartido, .filasMarcadas, ExportadorTextoPromedio, extremosPromedio(), FilaEditorialPromedio, .body (+18 more)

### Community 64 - "RetroAjustes"
Cohesion: 0.15
Nodes (9): InterruptorRetro, RetroAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, .temporizador, .texto (+1 more)

### Community 65 - "RondaSala"
Cohesion: 0.14
Nodes (21): ErrorRemoto, EstadoSalaRemoto, JugadorRonda, PaginaHistorialSala, ParticipanteRemoto, ParticipanteSala, ResultadoHistorialSala, .explicacionDNF (+13 more)

### Community 66 - "ArcadeCronometro"
Cohesion: 0.12
Nodes (10): ArcadeCronometro, .activo, .body, .esquinas, .marcador, .paleta, .textoMezcla, .tiempos (+2 more)

### Community 67 - "GeneradorFto"
Cohesion: 0.11
Nodes (19): Cancelacion, contexto, Estado, aristas, centros_a, centros_b, esquinas, GeneradorFto (+11 more)

### Community 68 - "CoordenadasColor"
Cohesion: 0.20
Nodes (9): CoordenadasColor, colores_del_par, giros_pares, giros_simples, indices, mascaras_id, pares, mascaras() (+1 more)

### Community 69 - ".texto"
Cohesion: 0.16
Nodes (7): CuadriculaTiempos, .body, .columnas, .separacion, FondoTarjetaTiempo, .body, InsigniaPenalizacionPlumon

### Community 70 - "Sendable"
Cohesion: 0.21
Nodes (5): CryptoKit, ImportacionTiempos, Registro, Sesion, LectorArchivoImportacion

### Community 71 - "ViewModifier"
Cohesion: 0.20
Nodes (7): AparicionHojaTerminal, CeldaSelectorTerminal, .body, FondoHojaTerminal, HojaTerminalVisible, PanelAncladoTerminal, View

### Community 72 - "HorizonteAjustes"
Cohesion: 0.16
Nodes (10): HorizonteAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, .temporizador, .texto, HorizonteSeccion (+2 more)

### Community 73 - "TarjetaHorizonte"
Cohesion: 0.14
Nodes (11): TarjetaHorizonte, .ancho, .body, Detalle, scramble, tiempos, .divisor, .paisaje (+3 more)

### Community 74 - "ErrorLectura"
Cohesion: 0.19
Nodes (9): ImportadorTwistyTimer, ClaveSesion, ErrorLectura, .errorDescription, formato, .mensaje, nombreArchivo, LectorRespaldo (+1 more)

### Community 75 - "IdiomaAjuste"
Cohesion: 0.14
Nodes (11): IdiomaAjuste, chinoSimplificado, chinoTradicional, english, espanol, frances, .id, .locale (+3 more)

### Community 76 - "Ruta"
Cohesion: 0.14
Nodes (12): Giro, Giro4, ancho, capa, codigo, eje, firma, Ruta (+4 more)

### Community 77 - "Generador4x4"
Cohesion: 0.09
Nodes (23): Azar, Cancelacion, contexto, Cubo4, cuvo_444_generar(), Estado4, Generador4x4, cierres (+15 more)

### Community 78 - "CuvoTimer · Informe de uso y arquitectura"
Cohesion: 0.20
Nodes (10): Ajustes, Alcance y limitaciones actuales, Arquitectura y recorrido de una resolución, Competencias simuladas, Contenido, Cuenta y salas privadas, CuvoTimer · Informe de uso y arquitectura, Diseños Clásico y Retro (+2 more)

### Community 79 - "UIKit"
Cohesion: 0.40
Nodes (3): AuthenticationServices, GoogleSignIn, UIKit

### Community 80 - "HorizonteCronometro"
Cohesion: 0.11
Nodes (12): .body, HorizonteCronometro, .body, .corriendo, .intentoActivo, .recientes, .resumen, .tiempos (+4 more)

### Community 81 - "FuenteScrambleAjuste"
Cohesion: 0.11
Nodes (19): FuenteScrambleAjuste, avenirCompacta, avenirNext, courierNew, courierNewNegrita, .especificacion, .esPredeterminado, helveticaNeue (+11 more)

### Community 82 - "PlanoCronometro"
Cohesion: 0.17
Nodes (8): DialogoPlano, DigitosPlano, PlanoCronometro, .activo, .body, .encabezado, .p, .tiempos

### Community 83 - "PlumonAjustes"
Cohesion: 0.09
Nodes (19): PlumonAjustes, .acerca, .apariencia, .cuentaSeccion, .datos, Panel, cuenta, exportar (+11 more)

### Community 84 - "ConfiguracionCompetenciaView"
Cohesion: 0.11
Nodes (15): ConfiguracionCompetenciaView, .campos, .error, .estiloHorizonte, .estiloPlumon, .estiloRetro, .formato, .iniciarBoton (+7 more)

### Community 85 - "Codable"
Cohesion: 0.22
Nodes (9): Rol, anfitrion, invitado, MotivoDNF, inspeccion, interrumpido, PeticionResultado, ResultadoGuardado (+1 more)

### Community 86 - "View"
Cohesion: 0.14
Nodes (9): formatoTiempo(), PlumonCronometro, .body, .corriendo, .esRecordPersonalActual, .instrumento, .intentoActivo, .recientes (+1 more)

### Community 87 - "handleAuth"
Cohesion: 0.24
Nodes (14): AuthEnv, body(), failure(), handleAuth(), hmac(), randomCode(), randomToken(), sendCode() (+6 more)

### Community 88 - "PaletaPlumon"
Cohesion: 0.10
Nodes (16): EnvironmentValues, .plumon, PaletaPlumon, .amarillo, .amarilloTexto, .azul, .fondo, .rojo (+8 more)

### Community 89 - "EstiloTerminal.swift"
Cohesion: 0.15
Nodes (17): .contenidoTerminal, .cabeceraTerminal, .contenidoTerminal, .listaTerminal, .barraTerminal, .contenidoTerminal, BotonPestanaTerminal, .body (+9 more)

### Community 90 - "TarjetaCompartirArcade"
Cohesion: 0.15
Nodes (7): CifrasTarjetaArcade, .body, PanelPNGArcade, .body, TarjetaCompartirArcade, .fondo, .insignia

### Community 92 - "HorizonteEstadisticas"
Cohesion: 0.20
Nodes (11): HorizonteEstadisticas, ItemEditorial, .promedios, .records, .resumen, .tiempos, VentanaHorizonte, .id (+3 more)

### Community 93 - "CrearCategoriaView"
Cohesion: 0.21
Nodes (7): CrearCategoriaView, .body, .contenidoClasico, .puzzle, .textoCrearComo, EventoOption, PuzzleOption

### Community 94 - "CronometroSalaView"
Cohesion: 0.08
Nodes (25): CronometroSalaView, .clasificacionTerminal, .encabezado, .esEspectador, .esperaConexionParaIniciar, .esperandoAnfitrion, .estiloEditorial, .estiloHorizonte (+17 more)

### Community 95 - "TemporizadorSeccion"
Cohesion: 0.10
Nodes (15): AjustesDeslizador, .body, AjustesToggleFila, .body, AjustesVistaPreviaScramble, .body, AjustesVistaPreviaTimer, .body (+7 more)

### Community 96 - "PlumonSubrayadoForma"
Cohesion: 0.12
Nodes (29): .camposPlumon, .selectorCategoriaPlumon, .selectorRondasPlumon, .encabezado, .clasificacion, .encabezado, .lista, .detallePlumon (+21 more)

### Community 97 - "CompetenciasView"
Cohesion: 0.15
Nodes (9): CompetenciasView, .estiloHorizonte, .estiloPlumon, .estiloRetro, .fondo, .mostrarTarjeta, .rondaPendiente, .tarjeta (+1 more)

### Community 98 - "RetroDetalleTiempo"
Cohesion: 0.15
Nodes (13): .pantalla, .body, PenalizacionesRetro, .body, RetroDetalleTiempo, .categoriaActual, .encabezado, .tiempo (+5 more)

### Community 99 - "ViewModifier"
Cohesion: 0.16
Nodes (4): .contenidoSuperior, CajaMezclaTerminal, MetricasCronometroTerminal, .body

### Community 100 - "Busqueda"
Cohesion: 0.19
Nodes (9): Busqueda, camino, giroFinal, ordenCuadrado, segundaFase, rango(), Rotaciones, cantidad (+1 more)

### Community 102 - "EstiloPlano.swift"
Cohesion: 0.06
Nodes (25): .contenidoPlano, .numeroRonda, CoreText, .detallePlano, ChaflanPlano, CotaPlano, .body, EntradaPlano (+17 more)

### Community 103 - ".body"
Cohesion: 0.33
Nodes (4): RetroNuevaSesion, .body, RetroSesiones, .body

### Community 104 - "U32"
Cohesion: 0.23
Nodes (7): CaminoCorto, bits, largo, conjugar(), inversa(), recolorear(), U32

### Community 105 - "ErrorLectura"
Cohesion: 0.22
Nodes (7): ErrorExportacion, datosFueraDeRango, .errorDescription, ErrorLectura, demasiadoGrande, .errorDescription, .mensaje

### Community 106 - "EstadisticasCronometroView"
Cohesion: 0.36
Nodes (4): EstadisticasCronometroView, .body, .metricas, .tiempos

### Community 107 - "EstadisticasView"
Cohesion: 0.08
Nodes (22): ModoCompartirPromedio, imagen, texto, TiemposActualesView, .body, .columnas, calcularMo3Estadistico(), DetalleTiemposSheet (+14 more)

### Community 108 - "PlanoEstadisticas"
Cohesion: 0.14
Nodes (11): GraficoPlano, .body, MetricaPlano, PlanoEstadisticas, .categoria, .p, .resumen, .tiempos (+3 more)

### Community 109 - "ArcadeContenedor"
Cohesion: 0.17
Nodes (7): ArcadeContenedor, .barra, .body, BarraArcade, .body, .margenInferior, IconoDockArcade

### Community 110 - "VariantePlumon"
Cohesion: 0.20
Nodes (8): VariantePlumon, claro, .colorScheme, .icono, .id, .nombre, oscuro, sistema

### Community 111 - "ErrorLectura"
Cohesion: 0.16
Nodes (10): ImportadorCSTimer, ErrorLectura, .errorDescription, formato, .mensaje, sesion, Metadatos, Opciones (+2 more)

### Community 112 - "BarraPlano"
Cohesion: 0.15
Nodes (7): .dockFlotante, BarraPlano, .body, PlanoContenedor, .body, .pantalla, PulsacionIconoBarraPlano

### Community 113 - "Estado"
Cohesion: 0.21
Nodes (5): Generador3x3, Busqueda, Estado, Modelo, Rotacion

### Community 114 - "RetroEstadisticas"
Cohesion: 0.18
Nodes (10): RetroEstadisticas, .promedios, .records, .resumen, .tiempos, VentanaRetro, .id, RetroListaPromedio (+2 more)

### Community 115 - "View"
Cohesion: 0.11
Nodes (9): estadoTexto(), HistorialCompetenciasView, .body, .estiloRetro, .listaClasica, .listaHorizonte, .listaPlumon, .listaRetro (+1 more)

### Community 116 - "TarjetaCompartirClasica"
Cohesion: 0.12
Nodes (15): .pieBranding, .firma, FirmaTarjetaCompartida, .body, TarjetaCompartirClasica, .bloqueScramble, .bloqueTiempo, .body (+7 more)

### Community 117 - "FuenteTimerAjuste"
Cohesion: 0.11
Nodes (19): FuenteTimerAjuste, avenirCondensed, avenirNext, avenirNextMedia, dinAlternate, dinCondensed, .especificacion, .esPredeterminado (+11 more)

### Community 118 - "PaletaRetro"
Cohesion: 0.12
Nodes (18): .acentoSelector, TarjetaCompartirRetro, .bannerTiempo, .body, .colorBanner, .fondoCajaScramble, .fondoHalftone, .lineaPunteada (+10 more)

### Community 119 - ".body"
Cohesion: 0.22
Nodes (9): HorizonteEtiquetaSeccion, .body, .body, TonoHorizonte, cielo, coral, dorado, lavanda (+1 more)

### Community 120 - "TerminalContenedor"
Cohesion: 0.09
Nodes (13): .barraTerminal, BarraTerminal, .body, AnyTransition, .terminalElementoLista, DesplazamientoPestanaTerminal, .animatableData, TerminalContenedor (+5 more)

### Community 121 - "EspecificacionFuente"
Cohesion: 0.27
Nodes (5): EspecificacionFuente, .nombrePostScript, postScript, .postScriptDisponible, sistema

### Community 123 - "SalasOnlineView.swift"
Cohesion: 0.18
Nodes (10): PaletaSalaClasica, .borde, .campo, .fondo, .oscura, .panel, .peligro, .realce (+2 more)

### Community 124 - "AjustesInicioCronometro"
Cohesion: 0.07
Nodes (20): AjustesInicioCronometro, .mezcla, AlturaMezclaCronometro, CronometroView, .avisoScramble, .contenido, .diagramaTerminalDisponible, .mezcla (+12 more)

### Community 126 - "SalasOnlineViewModel"
Cohesion: 0.13
Nodes (7): SalasOnlineViewModel, Conexion, .conexionConfirmada, .puedeIniciarPrimeraRonda, .puedeIniciarSiguienteRonda, .sala, SalaGuardada

### Community 127 - "TimerAreaView"
Cohesion: 0.24
Nodes (5): EtiquetaRecordCronometro, .body, TimerAreaView, .body, .instrumento

### Community 128 - "EstadoPegatinasScramble"
Cohesion: 0.20
Nodes (3): EstadoPegatinasScramble, Generadores5x5Megaminx, Modelo

### Community 130 - "MetricaView"
Cohesion: 0.11
Nodes (12): .pantalla, DiarioEstadisticas, .paleta, .resumen, .tiempos, DiarioMetrica, EstiloVisual, MetricaView (+4 more)

### Community 131 - "TarjetaCompartirPlano"
Cohesion: 0.22
Nodes (3): CotaCompartirPlano, .body, TarjetaCompartirPlano

### Community 132 - "PaletaTicket"
Cohesion: 0.14
Nodes (22): .body, .body, PaletaTicket, .acento, .borde, .fondo, .hero, .secundario (+14 more)

### Community 133 - "BotonRetro"
Cohesion: 0.19
Nodes (16): BotonArcade, .accionCeder, .body, .controlesRonda, .controlOrden, AccionSalaPlano, .body, BotonDiario (+8 more)

### Community 134 - "ContentView"
Cohesion: 0.09
Nodes (14): ContentView, .esquemaActivo, .esquemaManual, .interfazDiseno, .sigueSistema, .temaEfectivo, PestanaCuvoTimer, ajustes (+6 more)

### Community 135 - "Panel"
Cohesion: 0.22
Nodes (9): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar (+1 more)

### Community 136 - "ContenedorSalaView"
Cohesion: 0.06
Nodes (41): contadorSolves(), ContenedorSalaView, .contenidoSala, .cronometro, .esquemaSala, .estadisticas, .estiloHorizonte, .estiloPlumon (+33 more)

### Community 137 - "CuvoTimer"
Cohesion: 0.20
Nodes (4): CuvoTimer, .body, AparienciaDiseno, SwiftData

### Community 139 - "EstiloTerminal.swift"
Cohesion: 0.20
Nodes (8): EnvironmentValues, MovimientoHojaTerminal, PresentadorHojaTerminal, Coordinador, TerminalFuente, media, negrita, seminegrita

### Community 140 - "TicketContenedor"
Cohesion: 0.24
Nodes (3): DockTicket, TicketContenedor, .body

### Community 141 - "RetroCronometro"
Cohesion: 0.29
Nodes (5): RetroCronometro, .body, .corriendo, .intentoActivo, .tiempos

### Community 142 - "Find Skills"
Cohesion: 0.14
Nodes (13): Common Skill Categories, Find Skills, How to Help Users Find Skills, Step 1: Understand What They Need, Step 2: Check the Leaderboard First, Step 3: Search for Skills, Step 4: Verify Quality Before Recommending, Step 5: Present Options to the User (+5 more)

### Community 143 - "TiempoDetalleView"
Cohesion: 0.27
Nodes (7): TiempoDetalleView, .body, .contenidoClasico, .contenidoDiario, .contenidoPlano, .contenidoTicket, Edicion

### Community 144 - "FTOCore.cpp"
Cohesion: 0.10
Nodes (22): acortar(), aplicar(), Atajo, fin, inicio, pasos, Azar, buscarAtajo() (+14 more)

### Community 145 - "IconoBotonRetro"
Cohesion: 0.25
Nodes (7): BotonCompetencia, .body, .cabeceraSala, .body, .encabezado, IconoBotonRetro, .body

### Community 146 - "ConfiguracionCompetencia"
Cohesion: 0.07
Nodes (30): CompetenciaSimulada, .esValida, .mejorPromedio, .metaUltimoIntento, .resultado, .rondaActual, .rondaListaParaConfirmar, .tiempos (+22 more)

### Community 147 - "SquareOneCore.cpp"
Cohesion: 0.09
Nodes (29): acortar(), agregar(), aplicar(), Atajo, fin, inicio, reemplazo, Azar (+21 more)

### Community 148 - "TrazadoProgresoDiario"
Cohesion: 0.33
Nodes (3): TrazadoProgresoDiario, .animatableData, .body

### Community 149 - ".titulo"
Cohesion: 0.07
Nodes (35): .tamanoTimerConfigurado, .body, .contenidoDiario, .contenidoDiario, .body, .contenidoTerminal, .ajustesDesplazables, .fuenteTituloAjuste (+27 more)

### Community 150 - "TimerState"
Cohesion: 0.17
Nodes (8): TimerState, .enInspeccion, .estaCorriendo, Fase, inspeccion, reposo, resolucion, .intentoActivo

### Community 151 - "CodingKeys"
Cohesion: 0.29
Nodes (7): CodingKeys, categoria, fecha, id, penalizacionGuardada, scramble, tiempo

### Community 152 - "Pegatina"
Cohesion: 0.18
Nodes (7): Giro, Giros, Pegatina, normal, punto, rotar(), Vector

### Community 153 - "Tiempo"
Cohesion: 0.10
Nodes (27): .recientes, .cantidadDNF, .mejorTiempo, .peorTiempo, .recientes, TiemposRecientesCronometro, .fila, .ultimosTiempos (+19 more)

### Community 154 - "Tinta"
Cohesion: 0.14
Nodes (16): .body, .body, .body, .body, FormaArcade, .body, Tinta, amarillo (+8 more)

### Community 155 - ".texto"
Cohesion: 0.11
Nodes (13): UIImage, LinkPresentation, DatosTiempoCompartido, ElementoImagenCompartida, EstiloTarjetaCompartir, clasico, horizonte, plumon (+5 more)

### Community 156 - "FuenteAjuste"
Cohesion: 0.25
Nodes (6): AjustesAviso, AjustesInformacionApp, .version, FuenteAjuste, .id, .nombreTerminal

### Community 157 - "IconoBotonPlumon"
Cohesion: 0.12
Nodes (19): .body, .body, .body, PlumonNuevaSesion, .body, PlumonSesiones, .body, .body (+11 more)

### Community 158 - "FuenteSelectorFila"
Cohesion: 0.36
Nodes (6): FuenteSelectorFila, .body, FuenteSelectorTerminal, FuenteSelectorView, .body, .filaFuenteTimer

### Community 159 - "AjustesTarjetaTema"
Cohesion: 0.25
Nodes (4): AjustesTarjetaTema, .body, .superficieMiniatura, MitadDiagonalTema

### Community 160 - "IconoPuzzle"
Cohesion: 0.08
Nodes (24): .cabecera, .contenidoDiario, IconoPuzzle, .body, SesionTimeView, .contenidoArcade, .contenidoClasico, .contenidoDiario (+16 more)

### Community 161 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, categoria, id, inspeccion, jugadores, jugadoresNoConvocados, numero, scramble (+1 more)

### Community 163 - "FuenteSuperficieCronometro"
Cohesion: 0.28
Nodes (3): FuenteSuperficieCronometro, RubikViewModel, .esRecordDelUltimoResultado

### Community 164 - "compilerOptions"
Cohesion: 0.20
Nodes (9): compilerOptions, module, moduleResolution, noEmit, skipLibCheck, strict, target, types (+1 more)

### Community 167 - "Panel"
Cohesion: 0.25
Nodes (8): Panel, cuenta, exportar, fuenteScramble, fuenteTimer, .id, idioma, importar

### Community 169 - "CirculoPestanaPlumon"
Cohesion: 0.27
Nodes (5): .body, CirculoPestanaPlumon, .body, .body, .body

### Community 170 - "GlifoTerminal"
Cohesion: 0.08
Nodes (29): AjustesView, .esperaConfigurada, .filaCuentaTerminal, .secciones, SeccionAjustes, View, AjustesFilaValor, .body (+21 more)

### Community 172 - "PaletaDiario"
Cohesion: 0.04
Nodes (55): DiarioCronometro, .activo, .cabecera, .diagrama, .ornamento, .paleta, .recorteMezcla, .reglaOrnamento (+47 more)

### Community 173 - "EncabezadoHojaAjustesTerminal"
Cohesion: 0.33
Nodes (3): .body, EncabezadoHojaAjustesTerminal, .body

### Community 174 - "SimuladorCompetencia"
Cohesion: 0.08
Nodes (13): Combine, .body, ArchivoCompetencias, AvisoCompetencia, activa, guardado, recuperado, SimuladorCompetencia (+5 more)

### Community 175 - "Salas locales"
Cohesion: 0.33
Nodes (5): Cuentas con Apple y Google, Entorno de prueba para iPhone físico, Inicio de sesión local heredado, Recuperación de cuenta, Salas locales

### Community 176 - "BloqueTema"
Cohesion: 0.33
Nodes (5): BloqueTema, progreso, promedios, records, resumen

### Community 177 - "Guía de uso"
Cohesion: 0.33
Nodes (6): Cronómetro, Estadísticas, Guía de uso, Inspección y tiempo oculto, Sesiones, Tiempos

### Community 178 - "Serie"
Cohesion: 0.21
Nodes (6): GraficoTerminal, .body, Serie, .primero, .rango, .ultimo

### Community 179 - "SwiftUI"
Cohesion: 0.08
Nodes (17): DatosSeccion, .body, Charts, .body, EncabezadoBloqueEstadistico, .body, EstiloBloqueTema, .borde (+9 more)

### Community 180 - "HorizonteEstilo.swift"
Cohesion: 0.13
Nodes (14): Color, EnvironmentValues, .horizonte, HorizonteFranjaHorizonte, .body, Modo, completo, encabezado (+6 more)

### Community 181 - "Estado"
Cohesion: 0.33
Nodes (6): Estado, inspeccionando, listo, .orden, resolviendo, terminado

### Community 183 - "ScrambleService"
Cohesion: 0.16
Nodes (7): .menuCategoriasTerminal, ScrambleEngine, EstadoScramble, error, listo, preparando, ScrambleService

### Community 184 - "ErrorSala"
Cohesion: 0.17
Nodes (10): ErrorSala, codigoInvalido, configuracion, intentoEnConflicto, nombreInvalido, respuesta, rondaCerrada, salaCaducada (+2 more)

### Community 185 - "Galería"
Cohesion: 0.40
Nodes (5): Ajustes y diagramas, Competencias simuladas, Galería, Historial, estadísticas y sesiones, Salas online y cuenta

### Community 186 - "Cancelacion"
Cohesion: 0.40
Nodes (4): Cancelacion, cancelado, contexto, visitas

### Community 187 - "VarianteHorizonte"
Cohesion: 0.09
Nodes (18): MitadDiagonalHorizonte, TemaSelectorView, .body, .columnas, .detentes, .fondoSelector, .temaSeleccionado, .temaVisible (+10 more)

### Community 190 - "Animation"
Cohesion: 0.40
Nodes (3): Animation, .terminalResorte, .terminalResorteRapido

### Community 192 - "RubikAppViewModel.swift"
Cohesion: 0.50
Nodes (3): AvisoHistorialPractica, guardado, recuperado

### Community 193 - "Generación de scrambles y diagramas"
Cohesion: 0.50
Nodes (4): Categorías disponibles, Diagramas 2D, Generación de scrambles y diagramas, Motor local

### Community 194 - "Compilación y mantenimiento"
Cohesion: 0.50
Nodes (4): Compilación y mantenimiento, Comprobación de funcionamiento, Ejecutar la app, Regenerar las tablas de generación

### Community 196 - ".scramble"
Cohesion: 0.08
Nodes (17): Generador4x4, GeneradorFTO, Puzzle, cincoPorCinco, cincoPorCincoCiegas, cuatroPorCuatro, cuatroPorCuatroCiegas, dosPorDos (+9 more)

### Community 197 - "Penalizaciones y cálculos"
Cohesion: 0.67
Nodes (3): Formato de una resolución individual, Fórmulas y casos límite, Penalizaciones y cálculos

### Community 200 - "Ruta"
Cohesion: 0.67
Nodes (3): Ruta, longitud, pasos

### Community 227 - "build-3x3-tables.py"
Cohesion: 0.11
Nodes (8): empaquetar(), main(), palabras(), empaquetar(), main(), empaquetar(), main(), palabras()

### Community 243 - "CodingKeys"
Cohesion: 0.08
Nodes (25): CodingKeys, categoria, CodingKeys, estado, id, mediaEnMilisegundos, milisegundos, nombre (+17 more)

## Knowledge Gaps
- **975 isolated node(s):** `sistema`, `personalizado`, `.estiloRetro`, `.estiloHorizonte`, `.estiloPlumon` (+970 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1607 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **25 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TemaApp` connect `TemaApp` to `PaletaTerminal`, `String`, `PaletaTicket`, `ContentView`, `ContenedorSalaView`, `TarjetaRondaCompetencia`, `PaletaPlano`, `CaseIterable`, `.titulo`, `AjustesView`, `GeneradoresNativos`, `.texto`, `AjustesTarjetaTema`, `TarjetaPromedioClasica`, `IconoPuzzle`, `DisenoApp`, `GlifoTerminal`, `PaletaDiario`, `PaletaArcade`, `AjustesSalaView`, `.body`, `SalasOnlineView`, `VarianteHorizonte`, `.init`, `RetroAjustes`, `RondaSala`, `ViewModifier`, `HorizonteAjustes`, `PlumonAjustes`, `ViewModifier`, `TarjetaCompartirClasica`, `SalasOnlineView.swift`?**
  _High betweenness centrality (0.090) - this node is a cross-community bridge._
- **Are the 31 inferred relationships involving `Tiempo` (e.g. with `.recientes` and `.body`) actually correct?**
  _`Tiempo` has 31 INFERRED edges - model-reasoned connections that need verification._
- **What connects `sistema`, `personalizado`, `.estiloRetro` to the rest of the system?**
  _975 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `PaletaTerminal` be split into smaller, more focused modules?**
  _Cohesion score 0.09803921568627451 - nodes in this community are weakly interconnected._
- **Why does `Tiempo` connect `Tiempo` to `PlumonEstadisticas`, `MetricaView`, `CronometroSala`, `ContenedorSalaView`, `Item`, `HorizonteDetalleTiempo`, `RubikViewModel`, `TarjetaRondaCompetencia`, `RetroCronometro`, `TiempoDetalleView`, `CaseIterable`, `ConfiguracionCompetencia`, `.titulo`, `AjustesView`, `CodingKeys`, `avg`, `.texto`, `IconoBotonPlumon`, `DisenoApp`, `.body`, `CronometroCompetenciaView`, `PaletaDiario`, `SimuladorCompetencia`, `.body`, `.body`, `SwiftUI`, `Serie`, `EstadisticasView`, `PlumonDetalleTiempo`, `TicketCronometro`, `DetalleCompetenciaView`, `.body`, `RondaSala`, `ArcadeCronometro`, `.texto`, `Sendable`, `CuvoTimer · Informe de uso y arquitectura`, `HorizonteCronometro`, `PlanoCronometro`, `Codable`, `View`, `HorizonteEstadisticas`, `PlumonSubrayadoForma`, `RetroDetalleTiempo`, `ViewModifier`, `EstiloPlano.swift`, `EstadisticasCronometroView`, `EstadisticasView`, `PlanoEstadisticas`, `RetroEstadisticas`, `TarjetaCompartirClasica`, `PaletaRetro`?**
  _High betweenness centrality (0.079) - this node is a cross-community bridge._
- **Are the 28 inferred relationships involving `TemaApp` (e.g. with `.body` and `.body`) actually correct?**
  _`TemaApp` has 28 INFERRED edges - model-reasoned connections that need verification._
- **Should `String` be split into smaller, more focused modules?**
  _Cohesion score 0.14 - nodes in this community are weakly interconnected._