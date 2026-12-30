import SwiftUI

struct MetricaConDetalle: View {
    let titulo: LocalizedStringKey
    let tiempo: String
    let disponible: Bool
    var hintDisponible: LocalizedStringKey = "Muestra los tiempos de esta métrica"
    var esRecord = false
    var tintaDiario: PaletaDiario.Tinta = .cobalto
    var indiceTabla = 0
    var capaPlano = 0
    let accion: () -> Void
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        Group {
            if temaApp.esPlano {
                let p = temaApp.paletaPlano
                Button(action: accion) {
                    MetricaPlano(titulo: titulo, valor: tiempo, color: p.capas[capaPlano % p.capas.count],
                                 record: esRecord, enlace: disponible)
                }
                .buttonStyle(PulsacionPlano(escala: esRecord ? 0.96 : 0.97))
                .disabled(!disponible)
            } else if temaApp.esTicket {
                let tintas = PaletaTicket.Tinta.allCases
                Button(action: accion) {
                    MetricaTicket(titulo: titulo, valor: tiempo, tinta: tintas[indiceTabla % tintas.count],
                                  record: esRecord, enlace: disponible, indiceRecibo: indiceTabla)
                }
                .buttonStyle(PulsacionTicket())
            } else if temaApp.esArcade {
                Button(action: accion) {
                    let tintas = ArcadeMetrica.tintas
                    let indice = indiceTabla + (esRecord ? 2 : 0)
                    ArcadeMetrica(titulo: titulo, valor: tiempo, tinta: tintas[indice % tintas.count],
                                  enlace: disponible, record: esRecord)
                }
                .buttonStyle(PulsacionMetricaArcade())
            } else {
                botonBase
            }
        }
        .disabled(!disponible)
        .accessibilityHint(disponible ? hintDisponible : "Aún no hay suficientes tiempos")
    }

    private var botonBase: some View {
        Button(action: accion) {
            if temaApp.esDiario {
                DiarioMetrica(titulo: titulo, valor: tiempo, tinta: esRecord ? .ocre : tintaDiario, enlace: disponible)
            } else {
                HStack(alignment: .center, spacing: 8) {
                    MetricaView(titulo: titulo, valor: tiempo,
                                color: temaApp.esTerminal && esRecord && disponible ? temaApp.paletaTerminal.verde : nil,
                                enlaceTerminal: disponible,
                                acentoTerminal: esRecord ? temaApp.paletaTerminal.oro : nil)
                    if disponible && !temaApp.esTerminal {
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(temaApp.texto.opacity(0.65))
                    }
                }
                .frame(minHeight: temaApp.esTerminal ? nil : 54)
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(PulsacionPlana())
    }
}

enum TipoPromedioEstadistico: Identifiable, Equatable {
    case mo3
    case ao(Int)

    var id: String { titulo }

    var titulo: String {
        switch self {
        case .mo3: "Mo3"
        case .ao(let cantidad): "Ao\(cantidad)"
        }
    }

    var modoCompartir: ModoCompartirPromedio? {
        switch self {
        case .mo3, .ao(5): .imagen
        case .ao(12), .ao(25), .ao(50), .ao(100): .texto
        case .ao: nil
        }
    }
}

struct SeleccionPromedio: Identifiable {
    let promedio: TipoPromedioEstadistico
    let tiempos: [Tiempo]
    let resultado: ResultadoPromedio
    let esRecord: Bool

    var extremos: (mejor: Tiempo?, peor: Tiempo?)? {
        guard case .ao = promedio else { return nil }
        return extremosAo(tiempos: tiempos)
    }

    var id: String { "\(esRecord ? "pb" : "act")-\(promedio.id)" }
}

struct CabeceraHojaPromedio<Compartir: View, Titulo: View, Cerrar: View>: View {
    var extremos: (mejor: Tiempo?, peor: Tiempo?)? = nil
    var diseno: DisenoApp = .clasico
    @ViewBuilder let compartir: () -> Compartir
    @ViewBuilder let titulo: () -> Titulo
    @ViewBuilder let cerrar: () -> Cerrar

    var body: some View {
        HStack(spacing: 8) {
            ZStack(alignment: .leading) {
                Color.clear.frame(width: 50, height: 0)
                compartir()
            }
            .frame(width: 50, alignment: .leading)
            titulo()
                .multilineTextAlignment(extremos == nil ? .center : .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, alignment: extremos == nil ? .center : .leading)
                .accessibilityAddTraits(.isHeader)
            if let extremos {
                InsigniaExtremoPromedio(tiempo: extremos.mejor, esMejor: true, diseno: diseno)
                InsigniaExtremoPromedio(tiempo: extremos.peor, esMejor: false, diseno: diseno)
            }
            cerrar().frame(width: 50, alignment: .trailing)
        }
        .frame(minHeight: 44)
    }
}

struct HojaPromedioAjustada<Cabecera: View, Contenido: View, Fondo: View>: View {
    var margenHorizontal: CGFloat = 16
    var radio: CGFloat? = nil
    @ViewBuilder let cabecera: () -> Cabecera
    @ViewBuilder let contenido: () -> Contenido
    @ViewBuilder let fondo: () -> Fondo
    @Environment(\.temaApp) private var tema
    @Environment(\.cerrarHojaSuperpuesta) private var cerrar
    @Environment(\.hojaSuperpuestaVisible) private var visible
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @GestureState(
        resetTransaction: Transaction(animation: .spring(response: 0.3, dampingFraction: 0.85))
    ) private var arrastre: CGFloat = 0
    @State private var desplazamientoAlCerrar: CGFloat?
    @State private var altoCabecera: CGFloat = 0
    @State private var altoContenido: CGFloat = 0

    private var altura: CGFloat {
        (altoCabecera + altoContenido).rounded(.up)
    }

    var body: some View {
        GeometryReader { espacio in
            let terminal = tema.esTerminal
            let margen: CGFloat = terminal ? 0 : 8
            let pieContenido = max(16, espacio.safeAreaInsets.bottom - margen + 6)
            let alturaDisponible = espacio.size.height + espacio.safeAreaInsets.bottom - margen
            let alturaPanel = altoContenido > 0 ? altura : alturaDisponible
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.32)
                    .ignoresSafeArea()
                    .onTapGesture { cerrar?() }
                    .accessibilityHidden(true)
                    .opacity(visible ? 1 : 0)

                VStack(spacing: 0) {
                    cabeceraConTirador
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { altoCabecera = $0 }

                    ScrollView {
                        contenido()
                            .environment(\.filasEnPromedio, true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, margenHorizontal)
                            .padding(.bottom, pieContenido)
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { altoContenido = $0 }
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .accessibilityIdentifier("detalle-tiempos-estadisticas")
                }
                    .frame(height: min(max(0, alturaDisponible), alturaPanel))
                    .frame(maxWidth: terminal ? .infinity : 640)
                    .background { fondo() }
                    .clipShape(RoundedRectangle(cornerRadius: terminal ? 0 : radio ?? 26))
                    .padding(.horizontal, margen)
                    .padding(.bottom, margen)
                    .offset(y: visible ? desplazamientoAlCerrar ?? posicion(arrastre) : alturaDisponible + margen + 20)
                    .opacity(visible || !reducirMovimiento ? 1 : 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .ignoresSafeArea(edges: .bottom)
        }
    }

    private var cabeceraConTirador: some View {
        VStack(spacing: 0) {
            tirador
            cabecera()
                .padding(.horizontal, margenHorizontal)
                .padding(.bottom, 12)
        }
        .contentShape(Rectangle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 6, coordinateSpace: .global)
                .updating($arrastre) { gesto, estado, transaccion in
                    transaccion.animation = nil
                    estado = gesto.translation.height
                }
                .onEnded { gesto in
                    let vertical = gesto.translation.height
                    if vertical >= 36, vertical > abs(gesto.translation.width) {
                        desplazamientoAlCerrar = posicion(vertical)
                        cerrar?()
                    }
                }
        )
    }

    private func posicion(_ distancia: CGFloat) -> CGFloat {
        // El pequeño recorrido elástico indica que la hoja ya alcanzó su altura de apertura.
        distancia >= 0 ? distancia : max(-12, distancia * 0.2)
    }

    private var tirador: some View {
        Group {
            if tema.esTicket {
                PerforacionTicket(color: tema.linea)
                    .frame(width: 38)
            } else {
                let angular = tema.esTerminal || tema.esArcade || tema.esPlano
                let tinta = tema.esArcade ? tema.paletaArcade.tinta(.amarillo)
                    : tema.esPlano ? tema.paletaPlano.cian : tema.linea
                RoundedRectangle(cornerRadius: angular ? 0 : 2)
                    .fill(tinta)
                    .frame(width: tema.esTerminal ? 40 : 38, height: 4)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 24)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tirador de la hoja")
        .accessibilityHint("Cierra el detalle del promedio")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { cerrar?() }
    }
}

struct DetalleTiemposSheet: View {
    let seleccion: SeleccionPromedio
    let categoria: String

    private var promedio: TipoPromedioEstadistico { seleccion.promedio }
    private var tiempos: [Tiempo] { seleccion.tiempos }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.cerrarHojaSuperpuesta) private var cerrarSuperpuesta
    @Environment(\.temaApp) private var temaApp
    @Environment(\.locale) private var locale
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer: FuenteTimerAjuste = AjustesInicioCronometro.fuenteTimerPredeterminada
    @State private var seleccionado: Tiempo?

    var body: some View {
        HojaPromedioAjustada(radio: radio) {
            cabecera
        } contenido: {
            filas
        } fondo: {
            fondo
        }
        .foregroundStyle(temaApp.texto)
        .accessibilityAction(.escape, cerrar)
        .hojaTerminal(item: $seleccionado, tema: temaApp) { tiempo in
            TiempoDetalleView(tiempo: tiempo, categoria: tiempo.categoria ?? categoria)
        }
    }

    private var radio: CGFloat? {
        if temaApp.esPlano { return 8 }
        if temaApp.esTicket { return 16 }
        if temaApp.esArcade { return 0 }
        if temaApp.esDiario { return 12 }
        return nil
    }

    @ViewBuilder
    private var fondo: some View {
        if temaApp.esPlano { FondoPlano(paleta: temaApp.paletaPlano) }
        else if temaApp.esTicket { FondoTicket(paleta: temaApp.paletaTicket) }
        else if temaApp.esArcade { FondoArcade(paleta: temaApp.paletaArcade) }
        else if temaApp.esDiario { FondoPapelDiario(paleta: temaApp.paletaDiario) }
        else { temaApp.fondo }
    }

    private var cabecera: some View {
        CabeceraHojaPromedio(extremos: seleccion.extremos) {
            if promedio.modoCompartir != nil {
                herramienta("Compartir promedio", icono: "square.and.arrow.up", accion: compartir)
                    .accessibilityIdentifier("compartir-promedio")
            }
        } titulo: {
            titulo
        } cerrar: {
            herramienta("Listo", icono: "checkmark", esCierre: true, accion: cerrar)
                .accessibilityIdentifier("cerrar-promedio")
        }
    }

    @ViewBuilder
    private var titulo: some View {
        let nombre = Text(verbatim: promedio.titulo)
        if temaApp.esPlano {
            nombre.font(FuentePlano.titulo(26)).foregroundStyle(temaApp.paletaPlano.cian)
        } else if temaApp.esTicket {
            nombre.font(FuenteTicket.titulo(27)).tracking(1)
        } else if temaApp.esArcade {
            EtiquetaArcade(titulo: nombre, tinta: .amarillo, tamano: 24)
        } else if temaApp.esDiario {
            nombre.font(FuenteDiario.negrita.font(26, relativa: .title2))
        } else if temaApp.esTerminal {
            nombre.font(TerminalFuente.negrita.font(24)).foregroundStyle(temaApp.paletaTerminal.azul)
        } else {
            nombre.font(.title2.weight(.semibold))
        }
    }

    @ViewBuilder
    private func herramienta(_ etiqueta: LocalizedStringKey, icono: String, esCierre: Bool = false,
                             accion: @escaping () -> Void) -> some View {
        if temaApp.esPlano {
            HerramientaPlano(titulo: etiqueta, icono: icono, color: esCierre ? temaApp.paletaPlano.esmeralda : nil, accion: accion)
        } else if temaApp.esTicket {
            BotonIconoTicket(titulo: etiqueta, icono: icono, tinta: esCierre ? .teal : .indigo, accion: accion)
        } else if temaApp.esArcade {
            ArcadePulsador(titulo: etiqueta, icono: icono, tinta: esCierre ? .verde : .cian, accion: accion)
        } else if temaApp.esDiario {
            SelloDiario(titulo: etiqueta, icono: icono, tinta: esCierre ? .esmeralda : .cobalto, accion: accion)
        } else if temaApp.esTerminal {
            BotonTerminal(etiqueta, icono: icono, color: esCierre ? temaApp.paletaTerminal.verde : nil, accion: accion)
                .panelTerminal(temaApp.paletaTerminal, fondo: temaApp.paletaTerminal.elevada)
        } else {
            BotonCabeceraClasica(titulo: etiqueta, icono: icono, accion: accion)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .fondoControlesCabecera()
        }
    }

    private var filas: some View {
        let agrupar = !temaApp.esPlano && !temaApp.esTicket && !temaApp.esArcade && !temaApp.esDiario && !temaApp.esTerminal
        let ultima = tiempos.first?.id
        return LazyVStack(spacing: agrupar ? 0 : 10) {
            ForEach(tiempos.reversed()) { tiempo in
                if agrupar {
                    fila(tiempo)
                        .padding(.horizontal, 14)
                    if tiempo.id != ultima {
                        temaApp.linea.frame(height: 0.5).padding(.leading, 14)
                    }
                } else if temaApp.esTerminal {
                    fila(tiempo)
                        .padding(.horizontal, 12)
                        .panelTerminal(temaApp.paletaTerminal)
                } else {
                    fila(tiempo)
                }
            }
        }
        .background(agrupar ? temaApp.superficie : .clear, in: RoundedRectangle(cornerRadius: 13))
    }

    private func fila(_ tiempo: Tiempo) -> some View {
        TiempoRowView(tiempo: tiempo, mostrarScramble: true) { seleccionado = tiempo }
    }

    private func cerrar() {
        if let cerrarSuperpuesta { cerrarSuperpuesta() }
        else { dismiss() }
    }

    private func compartir() {
        guard let modo = promedio.modoCompartir else { return }
        switch modo {
        case .imagen:
            guard let imagen = GeneradorImagenPromedio.renderizar(
                seleccion: seleccion,
                categoria: categoria,
                estilo: .clasico(temaApp),
                fuenteTimer: fuenteTimer,
                locale: locale
            ) else { return }
            let valor = EstiloVisual.promedio(seleccion.resultado)
            let titulo = "\(promedio.titulo) \(valor) · \(categoria) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo, comoPNG: temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano)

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


private struct InsigniaExtremoPromedio: View {
    let tiempo: Tiempo?
    let esMejor: Bool
    let diseno: DisenoApp

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    private var tinta: Color {
        if diseno == .retro { return esMejor ? Color(red: 0.08, green: 0.39, blue: 0.25) : Color(red: 0.56, green: 0.12, blue: 0.20) }
        if diseno == .horizonte { return esMejor ? horizonte.positivo : horizonte.peligro }
        if diseno == .plumon { return esMejor ? plumon.verde : plumon.rojo }
        if tema.esTerminal { return esMejor ? tema.paletaTerminal.verde : tema.paletaTerminal.rojo }
        if tema.esTicket { return tema.paletaTicket.tinta(esMejor ? .teal : .coral) }
        if tema.esDiario { return tema.paletaDiario.acento(esMejor ? .esmeralda : .bermellon) }
        if tema.esArcade { return tema.paletaArcade.tinta(esMejor ? .verde : .rojo) }
        if tema.esPlano { return esMejor ? tema.paletaPlano.esmeralda : tema.paletaPlano.coral }
        return esMejor ? EstiloVisual.mejor : EstiloVisual.peligro
    }

    private var fuente: Font {
        if tema.esTerminal || tema.esTicket { return TerminalFuente.negrita.font(12, relativa: .caption) }
        if tema.esDiario { return FuenteDiario.negrita.font(13, relativa: .caption) }
        if tema.esPlano { return FuentePlano.titulo(13) }
        if tema.esArcade { return FuenteArcade.pixel(11) }
        if diseno == .horizonte { return HorizonteTipografia.cifra(.caption, peso: .bold) }
        if diseno == .retro { return .system(.caption, design: .monospaced, weight: .heavy) }
        if diseno == .plumon { return .system(.caption, design: .rounded, weight: .bold) }
        return .caption.weight(.semibold)
    }

    var body: some View {
        let texto = tiempo?.texto(largo: false, formato: .compacto) ?? "—"
        let valor = Text(texto)
            .font(fuente).monospacedDigit().foregroundStyle(tinta)
            .lineLimit(1).minimumScaleFactor(0.5)
            .padding(.horizontal, 6).padding(.vertical, 4)
        return Group {
            if diseno == .retro {
                valor.cajaRetro(esMejor ? retro.menta : retro.coral, relieve: true, radio: 6, desplazamiento: 1)
            } else if diseno == .horizonte {
                valor.superficieHorizonte(radio: 5, relleno: tinta.opacity(0.14))
            } else if diseno == .plumon {
                valor.marcoPlumon(color: tinta, semilla: esMejor ? 519 : 523, grosor: 1.6, radio: 6)
            } else if tema.esArcade {
                valor.marcoArcade(tema.paletaArcade, fondo: tema.paletaArcade.suave(esMejor ? .verde : .rojo),
                                  borde: tinta, paso: 2.8, escalones: false, grosor: 1.2)
            } else if tema.esTicket {
                valor.marcoTicket(tema.paletaTicket, corte: .esquinas, fondo: tema.paletaTicket.suave(esMejor ? .teal : .coral),
                                  borde: tinta, mordida: 2.5, sombra: false)
            } else if tema.esDiario {
                valor.recorteDiario(tema.paletaDiario, tinta: esMejor ? .esmeralda : .bermellon, radio: 3, doble: true, sombra: 1)
            } else if tema.esPlano {
                valor.placaPlano(tema.paletaPlano, fondo: tema.paletaPlano.suave(tinta), borde: tinta, corte: 5)
            } else if tema.esTerminal {
                valor.background(tinta.opacity(0.13)).overlay { Rectangle().strokeBorder(tinta.opacity(0.55)) }
            } else {
                valor.background(tinta.opacity(0.14), in: Capsule())
            }
        }
        .frame(maxWidth: 62)
        .accessibilityLabel(esMejor ? "Mejor tiempo" : "Peor tiempo")
        .accessibilityValue(texto)
    }
}
