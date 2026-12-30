import SwiftUI

struct CronometroTematicoSplits: View {
    let diseno: DisenoApp
    @ObservedObject var modelo: PracticaSplitsModelo
    let ajustes: AjustesCronometroTematico
    let botonSalir: BotonSalidaTematicaSplits
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.temaApp) private var tema
    @State private var mostrarFasesCompletas = false

    var body: some View {
        Group {
            if modelo.sesion != nil {
                let salida = modelo.timerState.intentoActivo ? nil : AnyView(botonSalir.disabled(modelo.guardando))
                let indicador = AnyView(fases)
                switch diseno {
                case .retro:
                    RetroCronometro(vm: modelo, abrirCompetencia: nil, ajustes: ajustes,
                                    salida: salida, fases: indicador)
                case .plumon:
                    PlumonCronometro(vm: modelo, abrirCompetencia: nil, ajustes: ajustes, salida: salida, fases: indicador)
                case .diario:
                    DiarioCronometro(vm: modelo, abrirCompetencia: nil, ajustes: ajustes, salida: salida, fases: indicador)
                case .ticket:
                    TicketCronometro(vm: modelo, abrirCompetencia: nil, ajustes: ajustes, salida: salida, fases: indicador)
                case .arcade:
                    ArcadeCronometro(vm: modelo, abrirCompetencia: nil, ajustes: ajustes, salida: salida, fases: indicador)
                case .plano:
                    PlanoCronometro(vm: modelo, abrirCompetencia: nil, ajustes: ajustes, salida: salida, fases: indicador)
                case .clasico, .terminal:
                    cronometroCompartido(salida: salida, fases: indicador)
                default:
                    HorizonteCronometro(vm: modelo, abrirCompetencia: nil, ajustes: ajustes,
                                         salida: salida, fases: indicador)
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "stopwatch").font(.system(size: 38)).accessibilityHidden(true)
                    Text("Crea una sesión y elige las fases que quieres cronometrar.")
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(diseno == .retro ? retro.secundario : diseno == .horizonte ? horizonte.secundario : tema.texto.opacity(0.7))
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background {
                    if diseno == .horizonte { HorizontePaisajeView(modo: .completo(atenuado: false)) }
                }
            }
        }
        .toolbar(modelo.timerState.intentoActivo ? .hidden : .visible, for: .tabBar)
        .task(id: modelo.resultadoCronometro?.id) {
            mostrarFasesCompletas = modelo.resultadoCronometro != nil
                && modelo.sesion?.intentos.last?.parciales.count == modelo.sesion?.fases.count
            if mostrarFasesCompletas {
                try? await Task.sleep(for: .milliseconds(350))
                if !Task.isCancelled { mostrarFasesCompletas = false }
            }
        }
    }

    private func cronometroCompartido(salida: AnyView?, fases: AnyView) -> some View {
        let reintentar: (() -> Void)? = modelo.cambiosSinGuardar && !modelo.guardando ? { modelo.guardar() } : nil
        return CronometroView(vm: modelo, abrirCompetencia: nil, ajustes: ajustes, salida: salida,
                              fases: fases, reintentarGuardado: reintentar)
    }

    @ViewBuilder private var fases: some View {
        if let sesion = modelo.sesion,
           modelo.timerState.estaCorriendo || (!modelo.timerState.intentoActivo && mostrarFasesCompletas) {
            let completas = modelo.timerState.estaCorriendo ? modelo.parciales.count : sesion.fases.count
            IndicadorFasesSplits(cantidad: sesion.fases.count, completas: completas, tamano: 24.75, espacio: 7,
                                etiqueta: Text("\(completas) de \(sesion.fases.count) fases completadas"),
                                proporcionBorde: 0.09,
                                tinta: diseno == .retro ? retro.texto : diseno == .horizonte ? horizonte.texto : diseno == .plumon ? plumon.tinta : tema.texto)
                .frame(height: 33)
                .offset(y: -85.5)
        } else if !modelo.timerState.intentoActivo,
                  let intento = modelo.sesion?.intentos.last,
                  intento.id == modelo.resultadoCronometro?.id {
            TablaParcialesSplits(parciales: intento.desglose, formato: .cronometro)
                .allowsHitTesting(false)
                .visualEffect { tabla, geometria in
                    tabla.offset(y: -max(85.5, geometria.size.height + 8))
                }
        }
    }
}

struct BotonSalidaTematicaSplits: View {
    let diseno: DisenoApp
    let salir: () -> Void
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.temaApp) private var tema

    var body: some View {
        Group {
            switch diseno {
            case .clasico:
                BotonCabeceraClasica(titulo: "Salir de la práctica por splits", icono: "chevron.left", accion: salir)
            case .retro:
                IconoBotonRetro(titulo: "Salir de la práctica por splits", icono: "chevron.left", relleno: retro.amarillo, accion: salir)
            case .plumon:
                IconoBotonPlumon(titulo: "Salir de la práctica por splits", icono: "chevron.left",
                                 colorAcento: plumon.tinta, semilla: 31, accion: salir)
            case .diario, .ticket, .arcade, .plano, .terminal:
                let estilo: EstiloBarraCronometro = switch diseno {
                case .diario: .diario
                case .ticket: .ticket
                case .arcade: .arcade
                case .plano: .plano
                default: .terminal
                }
                AccionBarraCronometro(titulo: "Salir de la práctica por splits", icono: "chevron.left", estilo: estilo,
                                      colores: estilo.paleta(oscura: tema.colorScheme == .dark).competir, accion: salir)
            default:
                IconoBotonHorizonte(titulo: "Salir de la práctica por splits", icono: "chevron.left", colorAcento: horizonte.dorado, accion: salir)
            }
        }
        .accessibilityIdentifier("splits-salir")
    }
}

@MainActor
protocol FuenteEstadisticasTematicas: FuenteDetalleTiempoTematico {
    var resumenEstadistico: ResumenEstadisticasPractica { get }
    var recordsEstadisticos: [Int: ResultadoPB] { get }
    var revisionEstadisticas: Int { get }
    func cargarRecordsEstadisticos() async
}

extension RubikViewModel: FuenteEstadisticasTematicas {}

struct EstadisticasCompartidasSplits: View {
    let diseno: DisenoApp
    @ObservedObject var modelo: PracticaSplitsModelo
    @Environment(\.temaApp) private var tema

    var body: some View {
        switch diseno {
        case .plumon: PlumonEstadisticas(vm: modelo, antesDeProgreso: AnyView(porFase))
        case .diario: DiarioEstadisticas(vm: modelo, antesDeProgreso: AnyView(porFase))
        case .arcade: ArcadeEstadisticas(vm: modelo, antesDeProgreso: AnyView(porFase))
        case .plano: PlanoEstadisticas(vm: modelo, antesDeProgreso: AnyView(porFase))
        default: TicketEstadisticas(vm: modelo, antesDeProgreso: AnyView(porFase))
        }
    }

    @ViewBuilder private var porFase: some View {
        if let sesion = modelo.sesion, !sesion.intentosComparables.isEmpty {
            switch diseno {
            case .plumon:
                PlumonSeccion(titulo: "Por fase", semilla: 473) { ResultadosPorFaseSplits(sesion: sesion) }
            case .diario:
                VStack(spacing: 12) {
                    EncabezadoSeccionDiario(titulo: "Por fase", tinta: .cobalto, mostrarReglaInferior: false)
                    ResultadosPorFaseSplits(sesion: sesion).padding(14).recorteDiario(tema.paletaDiario)
                }
            case .arcade:
                VStack(spacing: 12) {
                    SelloArcade(titulo: "Por fase", tinta: .cian)
                    ResultadosPorFaseSplits(sesion: sesion).padding(14)
                        .marcoArcade(tema.paletaArcade, doble: true)
                }
            case .plano:
                VStack(spacing: 10) {
                    CotaPlano(titulo: "Por fase", fondoSolido: true)
                    ResultadosPorFaseSplits(sesion: sesion).padding(14).placaPlano(tema.paletaPlano, corte: 11)
                }
            default:
                VStack(spacing: 12) {
                    CorteSeccionTicket(titulo: "Por fase", tinta: .teal)
                    ResultadosPorFaseSplits(sesion: sesion).padding(14).marcoTicket(tema.paletaTicket)
                }
            }
        }
    }
}

struct TiemposTematicosSplits: View {
    let diseno: DisenoApp
    @ObservedObject var modelo: PracticaSplitsModelo
    @AppStorage("splits.mostrarTiemposEnCuadricula") private var cuadricula = false
    @State private var seleccionado: Tiempo?

    var body: some View {
        let tiempos = Array((modelo.sesion?.tiempos ?? []).reversed())
        Group {
            if diseno == .retro {
                RetroContenidoTiempos(tiempos: tiempos, mostrarCuadricula: $cuadricula,
                                      abrir: { seleccionado = $0 }, ordenar: {}, borrar: {})
            } else {
                HorizonteContenidoTiempos(tiempos: tiempos, mostrarCuadricula: $cuadricula,
                                          abrir: { seleccionado = $0 }, ordenar: {}, borrar: {})
            }
        }
        .animarMovimiento(.estructura, valor: tiempos.map(\.id))
        .sheet(item: $seleccionado) { tiempo in
            if diseno == .retro {
                RetroDetalleTiempo(vm: modelo, original: tiempo, soloLectura: true, mostrarAccionesSinEdicion: true)
            } else {
                HorizonteDetalleTiempo(vm: modelo, original: tiempo, soloLectura: true, mostrarAccionesSinEdicion: true)
            }
        }
    }
}

struct EstadisticasTematicasSplits: View {
    let diseno: DisenoApp
    @ObservedObject var modelo: PracticaSplitsModelo
    @Environment(\.retro) private var retro
    @State private var seleccionado: SeleccionPromedio?

    var body: some View {
        let sesion = modelo.sesionActual
        Group {
            if diseno == .retro {
                RetroContenidoEstadisticas(tiempos: sesion.tiempos, categoria: sesion.categoria,
                                            resumenTiempos: modelo.resumenEstadistico, mejores: modelo.recordsEstadisticos,
                                            antesDeProgreso: AnyView(porFase), abrirPromedio: { seleccionado = $0 })
            } else {
                HorizonteContenidoEstadisticas(tiempos: sesion.tiempos, categoria: sesion.categoria,
                                                resumenTiempos: modelo.resumenEstadistico, mejores: modelo.recordsEstadisticos,
                                                revision: modelo.revisionEstadisticas, antesDeProgreso: AnyView(porFase),
                                                abrirPromedio: { seleccionado = $0 })
            }
        }
        .hojaPromedio(item: $seleccionado) { seleccion in
            if diseno == .retro {
                RetroListaPromedioSplits(vm: modelo, seleccion: seleccion)
            } else {
                HorizonteListaPromedioSplits(vm: modelo, seleccion: seleccion)
            }
        }
        .task(id: modelo.revisionEstadisticas) { await modelo.cargarRecordsEstadisticos() }
    }

    @ViewBuilder private var porFase: some View {
        if let sesion = modelo.sesion, !sesion.intentosComparables.isEmpty {
            if diseno == .retro {
                SeccionRetro(titulo: "Por fase", color: retro.coral, tituloDestacado: true) { ResultadosPorFaseSplits(sesion: sesion) }
            } else {
                HorizonteSeccion(titulo: "Por fase", tono: .lavanda) { ResultadosPorFaseSplits(sesion: sesion) }
            }
        }
    }

}

struct ResultadosPorFaseSplits: View {
    let sesion: SesionSplits
    @Environment(\.disenoParcialesSplits) private var diseno
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.plumon) private var plumon

    var body: some View {
        let comparables = sesion.intentosComparables
        if !comparables.isEmpty {
            let porFase = sesion.fases.indices.map { indice in comparables.map { $0.parciales[indice] } }
            VStack(alignment: .leading, spacing: 16) {
                bloque(mejor: false, parciales: sesion.fases.indices.map { indice in
                    let tiempos = porFase[indice]
                    return ParcialIntentoSplits(nombre: sesion.fases[indice],
                                                segundos: tiempos.reduce(0, +) / Double(tiempos.count))
                })
                bloque(mejor: true, parciales: sesion.fases.indices.compactMap { indice in
                    porFase[indice].min().map { ParcialIntentoSplits(nombre: sesion.fases[indice], segundos: $0) }
                })
            }
        }
    }

    private func bloque(mejor: Bool, parciales: [ParcialIntentoSplits]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            encabezado(mejor: mejor)
                .accessibilityAddTraits(.isHeader)
            TablaParcialesSplits(parciales: parciales, formato: .ficha)
        }
    }

    @ViewBuilder private func encabezado(mejor: Bool) -> some View {
        let titulo: LocalizedStringKey = mejor ? "Mejor" : "Promedio"
        switch diseno {
        case .clasico:
            EncabezadoBloqueEstadistico(titulo: titulo, sistema: mejor ? "trophy.fill" : "chart.line.uptrend.xyaxis",
                                        estilo: tema.estilo(mejor ? .records : .promedios))
        case .retro:
            SelloRetro(texto: Text(titulo), color: mejor ? retro.menta : retro.lavanda,
                       destacado: true, relieve: true)
                .textCase(.uppercase)
        case .horizonte:
            HorizonteEtiquetaSeccion(escalaTexto: 1.25, titulo: titulo, tono: mejor ? .teal : .lavanda)
        case .plumon:
            VStack(alignment: .leading, spacing: 1) {
                Text(titulo)
                    .font(PlumonTipografia.etiqueta(.headline, peso: .bold))
                    .foregroundStyle(plumon.tinta)
                PlumonSubrayadoForma(semilla: mejor ? 182 : 169)
                    .fill(mejor ? plumon.verde : plumon.azul)
                    .frame(width: mejor ? 43 : 72, height: 5)
                    .accessibilityHidden(true)
            }
        case .diario:
            EncabezadoSeccionDiario(titulo: titulo, tinta: mejor ? .esmeralda : .cobalto, mostrarReglas: false)
        case .arcade:
            SelloArcade(titulo: titulo, tinta: mejor ? .verde : .cian)
        case .ticket:
            CorteSeccionTicket(titulo: titulo, tinta: mejor ? .teal : .indigo)
        case .plano:
            CotaPlano(titulo: titulo, color: mejor ? tema.paletaPlano.esmeralda : tema.paletaPlano.cian, fondoSolido: true)
        case .terminal:
            let paleta = tema.paletaTerminal
            HStack(spacing: 8) {
                Rectangle()
                    .fill(mejor ? paleta.verde : paleta.azul)
                    .frame(width: 3, height: 14)
                    .accessibilityHidden(true)
                Text(titulo)
                    .textCase(.uppercase)
                    .font(TerminalFuente.negrita.font(12, relativa: .caption))
                    .tracking(1)
                    .foregroundStyle(paleta.texto)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(paleta.elevada)
        }
    }
}


private struct RetroListaPromedioSplits: View {
    let vm: PracticaSplitsModelo
    let seleccion: SeleccionPromedio

    private var promedio: TipoPromedioEstadistico { seleccion.promedio }
    private var tiempos: [Tiempo] { seleccion.tiempos }
    @Environment(\.retro) private var paleta
    @Environment(\.locale) private var locale
    @Environment(\.cerrarHojaTerminal) private var cerrar
    @State private var seleccionado: Tiempo?


    var body: some View {
        HojaPromedioAjustada(margenHorizontal: 17) {
            CabeceraHojaPromedio(extremos: seleccion.extremos, diseno: .retro) {
                if promedio.modoCompartir != nil {
                    IconoBotonRetro(
                        titulo: "Compartir promedio",
                        icono: "square.and.arrow.up",
                        relleno: paleta.menta,
                        accion: compartir
                    )
                    .accessibilityIdentifier("compartir-promedio")
                }
            } titulo: {
                Text(verbatim: promedio.titulo)
                    .font(.title2.weight(.black))
            } cerrar: {
                IconoBotonRetro(titulo: "Listo", icono: "checkmark", relleno: paleta.amarillo) { cerrar() }
                    .accessibilityIdentifier("cerrar-promedio")
            }
        } contenido: {
            LazyVStack(alignment: .leading, spacing: 17) {
                ForEach(tiempos.reversed()) { tiempo in
                    RetroFilaTiempo(tiempo: tiempo) { seleccionado = tiempo }
                }
            }
        } fondo: {
            paleta.fondo
        }
        .foregroundStyle(paleta.texto)
        .entradaPanelMovimiento()
        .accessibilityAction(.escape) { cerrar() }
        .sheet(item: $seleccionado) { tiempo in
            RetroDetalleTiempo(vm: vm, original: tiempo, soloLectura: true)
        }
    }

    private func compartir() {
        guard let modo = promedio.modoCompartir else { return }
        switch modo {
        case .imagen:
            guard let imagen = GeneradorImagenPromedio.renderizar(
                seleccion: seleccion,
                categoria: vm.sesionActual.categoria,
                estilo: .retro(paleta),
                locale: locale
            ) else { return }
            let valor = EstiloVisual.promedio(seleccion.resultado)
            let titulo = "\(promedio.titulo) \(valor) · \(vm.sesionActual.categoria) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo)

        case .texto:
            guard case .ao(let cantidad) = promedio else { return }
            let texto = ExportadorTextoPromedio.generar(
                cantidad: cantidad,
                tiempos: tiempos,
                resultado: seleccion.resultado
            )
            PresentadorCompartir.compartir(texto: texto)
        }
    }

}

private struct HorizonteListaPromedioSplits: View {
    let vm: PracticaSplitsModelo
    let seleccion: SeleccionPromedio

    private var promedio: TipoPromedioEstadistico { seleccion.promedio }
    private var tiempos: [Tiempo] { seleccion.tiempos }
    private var esRecord: Bool { seleccion.esRecord }

    @Environment(\.horizonte) private var paleta
    @Environment(\.locale) private var locale
    @Environment(\.cerrarHojaTerminal) private var cerrar
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @State private var seleccionado: Tiempo?


    var body: some View {
        HojaPromedioAjustada(margenHorizontal: 18) {
            CabeceraHojaPromedio(extremos: seleccion.extremos, diseno: .horizonte) {
                if promedio.modoCompartir != nil {
                    IconoBotonHorizonte(titulo: "Compartir promedio", icono: "square.and.arrow.up", destacado: true, accion: compartir)
                        .accessibilityIdentifier("compartir-promedio")
                }
            } titulo: {
                Text(LocalizedStringKey(esRecord ? "Récord · \(promedio.titulo)" : promedio.titulo))
                    .font(HorizonteTipografia.titulo(.title2, peso: .bold))
                    .foregroundStyle(paleta.texto)
            } cerrar: {
                IconoBotonHorizonte(titulo: "Listo", icono: "checkmark", accion: { cerrar() })
                    .accessibilityIdentifier("cerrar-promedio")
            }
        } contenido: {
            Group {
                if tiempos.count <= 12 {
                    VStack(spacing: 0) { filasPromedio }
                } else {
                    LazyVStack(spacing: 0) { filasPromedio }
                }
            }
            .superficieHorizonte(radio: 10)
        } fondo: {
            HorizonteFondoPintura(paleta: paleta, opacidadTextura: paleta.opacidadTexturaHoja)
        }
        .foregroundStyle(paleta.texto)
        .tint(paleta.acento)
        .entradaPanelMovimiento()
        .accessibilityAction(.escape) { cerrar() }
        .sheet(item: $seleccionado) { tiempo in
            HorizonteDetalleTiempo(vm: vm, original: tiempo, soloLectura: true)
        }
    }

    private var filasPromedio: some View {
        let invertidos = Array(tiempos.reversed())
        return ForEach(Array(invertidos.enumerated()), id: \.element.id) { idx, tiempo in
            if idx > 0 {
                HorizonteSeparador()
            }
            filaSolve(tiempo)
        }
    }

    private func filaSolve(_ tiempo: Tiempo) -> some View {
        let colorTiempo: Color = switch tiempo.penalizacion {
        case .ninguna: paleta.texto
        case .masDos: paleta.advertencia
        case .dnf: paleta.peligro
        }

        return Button {
            seleccionado = tiempo
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(tiempo.texto(largo: true))
                        .font(HorizonteTipografia.cifra(.title, peso: .bold))
                        .monospacedDigit()
                        .foregroundStyle(colorTiempo)
                        .lineLimit(1)
                        .layoutPriority(1)

                    InsigniaPenalizacionHorizonte(penalizacion: tiempo.penalizacion)

                    Spacer(minLength: 4)

                    FechaFilaTiempo(fecha: tiempo.fecha)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(paleta.terciario)
                        .multilineTextAlignment(.trailing)

                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(paleta.terciario)
                        .accessibilityHidden(true)
                }

                ParcialesTiempoSplits(tiempo: tiempo, formato: .lista)
                if !tiempo.scramble.isEmpty {
                    Text(tiempo.scramble)
                        .font(.caption2.monospaced())
                        .foregroundStyle(paleta.secundario)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Abre los detalles del tiempo")
        .accessibilityIdentifier("horizonte-fila-promedio-tiempo")
    }

    private func compartir() {
        guard let modo = promedio.modoCompartir else { return }
        switch modo {
        case .imagen:
            guard let imagen = GeneradorImagenPromedio.renderizar(
                seleccion: seleccion,
                categoria: vm.sesionActual.categoria,
                estilo: .horizonte(paleta),
                fuenteTimer: fuenteTimer,
                locale: locale
            ) else { return }
            let valor = EstiloVisual.promedio(seleccion.resultado)
            let titulo = "\(promedio.titulo) \(valor) · \(vm.sesionActual.categoria) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo)

        case .texto:
            guard case .ao(let cantidad) = promedio else { return }
            let texto = ExportadorTextoPromedio.generar(
                cantidad: cantidad,
                tiempos: tiempos,
                resultado: seleccion.resultado
            )
            PresentadorCompartir.compartir(texto: texto)
        }
    }
}
