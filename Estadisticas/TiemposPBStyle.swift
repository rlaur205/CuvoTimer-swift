import SwiftUI

struct MetricaConDetalle: View {
    let titulo: LocalizedStringKey
    let tiempo: String
    let disponible: Bool
    var hintDisponible: LocalizedStringKey = "Muestra los tiempos de esta métrica"
    var esRecord = false
    var tintaDiario: PaletaDiario.Tinta = .cobalto
    var tintaArcade: PaletaArcade.Tinta = .cian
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
                let paleta: PaletaTicket.Tinta = switch tintaArcade {
                case .amarillo, .verde: .coral
                case .magenta: esRecord ? .teal : .oro
                case .naranja: .oro
                case .azul: .indigo
                default: .violeta
                }
                Button(action: accion) {
                    MetricaTicket(titulo: titulo, valor: tiempo, tinta: paleta, record: esRecord, enlace: disponible)
                }
                .buttonStyle(PulsacionTicket())
            } else if temaApp.esArcade {
                Button(action: accion) {
                    ArcadeMetrica(titulo: titulo, valor: tiempo, tinta: tintaArcade, enlace: disponible, record: esRecord)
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

    var id: String { "\(esRecord ? "pb" : "act")-\(promedio.id)" }
}

struct DetalleTiemposSheet: View {
    let seleccion: SeleccionPromedio
    let categoria: String

    private var promedio: TipoPromedioEstadistico { seleccion.promedio }
    private var tiempos: [Tiempo] { seleccion.tiempos }
    private var esRecord: Bool { seleccion.esRecord }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.cerrarHojaTerminal) private var cerrarTerminal
    @Environment(\.temaApp) private var temaApp
    @Environment(\.locale) private var locale
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer: FuenteTimerAjuste = AjustesInicioCronometro.fuenteTimerPredeterminada
    @State private var seleccionado: Tiempo?
    @State private var alturaTerminal: CGFloat = 0

    var body: some View {
        Group {
            if temaApp.esPlano { detallePlano }
            else if temaApp.esArcade || temaApp.esTicket { detalleArcade }
            else if temaApp.esDiario { detalleDiario }
            else if temaApp.esTerminal { detalleTerminal } else { detalleClasico }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(temaApp.esArcade ? .hidden : .visible)
        .presentationCornerRadius(temaApp.esPlano ? 8 : temaApp.esTicket ? 16 : temaApp.esArcade ? 0 : nil)
        .presentationBackground(temaApp.fondo)
        .fondoHojaTerminal(temaApp, altura: alturaTerminal, fraccionInicial: 0.49)
        .hojaTerminal(item: $seleccionado, tema: temaApp) { tiempo in
            TiempoDetalleView(tiempo: tiempo, categoria: tiempo.categoria ?? categoria)
        }
    }

    private var detallePlano: some View {
        let p = temaApp.paletaPlano
        let extremos = extremosAo(tiempos: tiempos)
        return PantallaConCabeceraDesplazable {
            VStack(spacing: 12) {
                if promedio.modoCompartir != nil {
                    Button("Compartir promedio", action: compartir)
                        .font(FuentePlano.titulo(14)).foregroundStyle(p.acento)
                        .frame(minHeight: 42).frame(maxWidth: .infinity, alignment: .trailing)
                        .accessibilityIdentifier("compartir-promedio")
                }
                HStack {
                    Text(promedio.titulo.uppercased()).font(FuentePlano.titulo(24)).tracking(0.6)
                        .accessibilityAddTraits(.isHeader)
                    if let mejor = extremos.mejor { EtiquetaPlano(titulo: mejor.texto(largo: false, formato: .compacto), color: p.esmeralda) }
                    if let peor = extremos.peor { EtiquetaPlano(titulo: peor.texto(largo: false, formato: .compacto), color: p.coral) }
                    Spacer(minLength: 5)
                    Button("Listo") { dismiss() }
                        .font(FuentePlano.titulo(14)).foregroundStyle(p.acento)
                }
            }
        } contenido: {
            LazyVStack(spacing: 12) {
                ForEach(Array(tiempos.reversed())) { tiempo in
                    Button { seleccionado = tiempo } label: { FilaTiempoPlano(tiempo: tiempo) }
                        .buttonStyle(PulsacionPlano(escala: 0.975))
                }
            }
            .padding(.vertical, 4)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(p.fondo)
    }

    private var detalleArcade: some View {
        let paleta = temaApp.paletaArcade
        let ticket = temaApp.paletaTicket
        let acento = temaApp.esTicket ? ticket.acento : paleta.acento
        let extremos = extremosAo(tiempos: tiempos)
        return PantallaConCabeceraDesplazable {
            VStack(spacing: 12) {
                if temaApp.esArcade { TiradorArcade(tinta: .amarillo) }
                VStack(spacing: 12) {
                    if promedio.modoCompartir != nil {
                        Button("Compartir promedio", action: compartir)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(acento)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .buttonStyle(.plain)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .accessibilityIdentifier("compartir-promedio")
                    }
                    HStack(spacing: 8) {
                        Text(temaApp.esTicket ? promedio.titulo.uppercased() : promedio.titulo)
                            .font(temaApp.esTicket ? FuenteTicket.titulo(22) : .system(size: 22, weight: .bold))
                            .accessibilityAddTraits(.isHeader)
                        if case .ao = promedio {
                            if let mejor = extremos.mejor { insignia("Mejor tiempo", tiempo: mejor, color: temaApp.esTicket ? ticket.tinta(.teal) : paleta.tinta(.verde)) }
                            if let peor = extremos.peor { insignia("Peor tiempo", tiempo: peor, color: temaApp.esTicket ? ticket.acento : paleta.tinta(.rojo)) }
                        }
                        Spacer()
                        Button("Listo") { dismiss() }
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(acento)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        } contenido: {
            LazyVStack(spacing: 12) {
                ForEach(tiempos.reversed()) { tiempo in
                    if temaApp.esTicket {
                        Button { seleccionado = tiempo } label: { FilaTiempoTicket(tiempo: tiempo) }
                            .buttonStyle(.plain)
                    } else {
                        filaDetalleArcade(tiempo, paleta: paleta)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 20)
        }
        .accessibilityIdentifier("detalle-tiempos-estadisticas")
        .foregroundStyle(temaApp.texto)
        .background(temaApp.fondo)
    }

    private func filaDetalleArcade(_ tiempo: Tiempo, paleta: PaletaArcade) -> some View {
        let tinta = tintaPenalizacionArcade(tiempo.penalizacion)
        let ticket = temaApp.paletaTicket
        let color = temaApp.esTicket ? tintaPenalizacionTicket(tiempo.penalizacion).map(ticket.tinta) ?? ticket.texto : tinta.map(paleta.tinta) ?? paleta.texto
        let secundario = temaApp.esTicket ? ticket.secundario : paleta.secundario
        let forma = RoundedRectangle(cornerRadius: 14)
        return Button { seleccionado = tiempo } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(tiempo.texto(largo: true))
                        .font(.system(size: 29, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(color)
                        .lineLimit(1).minimumScaleFactor(0.65)
                    Spacer(minLength: 0)
                    Text(tiempo.fecha, format: .dateTime.day(.twoDigits).month(.twoDigits).year(.twoDigits).hour().minute())
                        .font(.system(size: 12, weight: .semibold))
                        .multilineTextAlignment(.trailing)
                }
                if !tiempo.scramble.isEmpty {
                    Text(tiempo.scramble).font(TerminalFuente.media.font(13)).lineLimit(2)
                }
            }
            .foregroundStyle(secundario)
            .padding(.horizontal, 13)
            .padding(.vertical, 21)
            .background(temaApp.superficie, in: forma)
            .overlay { forma.strokeBorder(temaApp.linea.opacity(0.55)).allowsHitTesting(false) }
        }
        .buttonStyle(PulsacionMetricaArcade(escala: 0.975))
    }

    private var detalleDiario: some View {
        let paleta = temaApp.paletaDiario
        return PantallaConCabeceraDesplazable {
            VStack(spacing: 0) {
                CabeceraDiario(titulo: LocalizedStringKey(promedio.titulo)) {
                    if promedio.modoCompartir != nil {
                        SelloDiario(titulo: "Compartir promedio", icono: "square.and.arrow.up", tinta: .cobalto, accion: compartir)
                            .accessibilityIdentifier("compartir-promedio")
                    }
                    SelloDiario(titulo: "Listo", icono: "xmark", tinta: .bermellon) { dismiss() }
                }
                if case .ao = promedio {
                    HStack(spacing: 8) {
                        let extremos = extremosAo(tiempos: tiempos)
                        if let mejor = extremos.mejor { insignia("Mejor tiempo", tiempo: mejor, color: paleta.acento(.esmeralda)) }
                        if let peor = extremos.peor { insignia("Peor tiempo", tiempo: peor, color: paleta.acento(.bermellon)) }
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                }
            }
        } contenido: {
            LazyVStack(spacing: 10) {
                ForEach(tiempos.reversed()) { tiempo in
                    TiempoRowView(tiempo: tiempo) { seleccionado = tiempo }
                }
            }
            .padding(16)
        }
        .accessibilityIdentifier("detalle-tiempos-estadisticas")
        .foregroundStyle(paleta.texto)
        .background { FondoPapelDiario(paleta: paleta).ignoresSafeArea() }
    }

    private var detalleClasico: some View {
        NavigationStack {
            List {
                HStack(spacing: 8) {
                    if promedio.modoCompartir != nil {
                        BotonCabeceraClasica(titulo: "Compartir promedio", icono: "square.and.arrow.up", accion: compartir)
                            .accessibilityIdentifier("compartir-promedio")
                    }
                    Spacer(minLength: 0)
                    if case .ao = promedio {
                        encabezadoAo
                    } else {
                        Text(promedio.titulo).font(.headline).accessibilityAddTraits(.isHeader)
                    }
                    Spacer(minLength: 0)
                    BotonCabeceraClasica(titulo: "Listo", icono: "checkmark") { dismiss() }
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .filaCabeceraDesplazable()
                Section {
                    ForEach(tiempos.reversed()) { tiempo in
                        TiempoRowView(tiempo: tiempo) { seleccionado = tiempo }
                            .listRowBackground(temaApp.superficie)
                            .listRowSeparatorTint(temaApp.linea)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .accessibilityIdentifier("detalle-tiempos-estadisticas")
            .id(temaApp)
            .scrollContentBackground(.hidden)
            .background(temaApp.fondo)
            .foregroundStyle(temaApp.texto)
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var detalleTerminal: some View {
        let paleta = temaApp.paletaTerminal
        return ScrollView {
            VStack(spacing: 0) {
                TiradorTerminal()
                VStack(spacing: 12) {
                    if promedio.modoCompartir != nil {
                        Button("Compartir promedio", action: compartir)
                            .font(TerminalFuente.negrita.font(14))
                            .foregroundStyle(paleta.azul)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 40)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("compartir-promedio")
                    }
                    HStack(spacing: 8) {
                        Text(verbatim: promedio.titulo.uppercased())
                            .font(TerminalFuente.negrita.font(20))
                            .foregroundStyle(paleta.azul)
                            .accessibilityAddTraits(.isHeader)
                        if case .ao = promedio {
                            let extremos = extremosAo(tiempos: tiempos)
                            if let mejor = extremos.mejor { insignia("Mejor tiempo", tiempo: mejor, color: paleta.verde) }
                            if let peor = extremos.peor { insignia("Peor tiempo", tiempo: peor, color: paleta.rojo) }
                        }
                        Spacer(minLength: 0)
                        Button("Listo", action: cerrarTerminal)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(paleta.azul)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 40)
                            .buttonStyle(.plain)
                    }
                    LazyVStack(spacing: 12) {
                        ForEach(tiempos.reversed()) { tiempo in
                            Button { seleccionado = tiempo } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack {
                                        Text(tiempo.texto(largo: true))
                                            .font(.system(size: 29, weight: .bold, design: .rounded))
                                            .foregroundStyle(tiempo.penalizacion == .dnf ? paleta.rojo : tiempo.penalizacion == .masDos ? paleta.oro : paleta.texto)
                                        Spacer()
                                        Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                                            .font(.caption)
                                            .foregroundStyle(paleta.secundario)
                                    }
                                    Text(tiempo.scramble)
                                        .font(.system(.footnote, design: .monospaced))
                                        .foregroundStyle(paleta.secundario)
                                        .lineLimit(2)
                                }
                                .padding(.horizontal, 13)
                                .padding(.vertical, 21)
                                .background(paleta.superficie, in: RoundedRectangle(cornerRadius: 14))
                                .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(paleta.borde.opacity(0.55), lineWidth: 1) }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            }
            .background(paleta.superficie)
            .accessibilityIdentifier("detalle-tiempos-estadisticas")
            .onGeometryChange(for: CGFloat.self) { $0.size.height.rounded(.up) } action: { alturaTerminal = $0 }
        }
        .background(paleta.superficie)
    }

    private var encabezadoAo: some View {
        let extremos = extremosAo(tiempos: tiempos)

        return HStack(spacing: 6) {
            Text(promedio.titulo)
                .font(.headline)
                .foregroundStyle(temaApp.texto)
                .accessibilityAddTraits(.isHeader)
            insignia("Peor tiempo", tiempo: extremos.peor, color: EstiloVisual.peligro)
            insignia("Mejor tiempo", tiempo: extremos.mejor, color: EstiloVisual.mejor)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.65)
    }

    private func insignia(_ titulo: String, tiempo: Tiempo?, color: Color) -> some View {
        Text(tiempo?.texto(largo: false, formato: .compacto) ?? "—")
            .font(temaApp.esTerminal ? TerminalFuente.negrita.cifras(12) : .caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(color)
            .padding(.horizontal, temaApp.esTerminal ? 8 : 6)
            .padding(.vertical, 4)
            .background {
                if temaApp.esTerminal {
                    Rectangle().fill(color.opacity(0.16))
                } else {
                    Capsule().fill(color.opacity(0.14))
                }
            }
            .overlay {
                if temaApp.esTerminal { Rectangle().strokeBorder(color.opacity(0.42), lineWidth: 1) }
            }
            .accessibilityLabel("\(Text(LocalizedStringKey(titulo))), \(tiempo.map { Text($0.texto(largo: true)) } ?? Text("sin tiempo válido"))")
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
