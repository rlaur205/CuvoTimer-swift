import SwiftUI

struct MetricaConDetalle: View {
    let titulo: LocalizedStringKey
    let tiempo: String
    let disponible: Bool
    var hintDisponible: LocalizedStringKey = "Muestra los tiempos de esta métrica"
    var esRecord = false
    let accion: () -> Void
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        Button(action: accion) {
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
        .buttonStyle(.plain)
        .disabled(!disponible)
        .accessibilityHint(disponible ? hintDisponible : "Aún no hay suficientes tiempos")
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

    func calcularResultado(tiempos: [Tiempo]) -> ResultadoPromedio {
        switch self {
        case .mo3: calcularMo3Estadistico(tiempos)
        case .ao(let cantidad): avg(tiempos: tiempos, cantidad: cantidad)
        }
    }
}

private func calcularMo3Estadistico(_ tiempos: [Tiempo]) -> ResultadoPromedio {
    mo3(tiempos: tiempos)
}

struct DetalleTiemposSheet: View {
    let promedio: TipoPromedioEstadistico
    let categoria: String
    let tiempos: [Tiempo]
    var esRecord: Bool = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.cerrarHojaTerminal) private var cerrarTerminal
    @Environment(\.temaApp) private var temaApp
    @Environment(\.locale) private var locale
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer: FuenteTimerAjuste = AjustesInicioCronometro.fuenteTimerPredeterminada
    @State private var seleccionado: Tiempo?
    @State private var alturaTerminal: CGFloat = 0

    var body: some View {
        Group {
            if temaApp.esTerminal { detalleTerminal } else { detalleClasico }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(temaApp.fondo)
        .fondoHojaTerminal(temaApp, altura: alturaTerminal, fraccionInicial: 0.49)
        .hojaTerminal(item: $seleccionado, tema: temaApp) { tiempo in
            TiempoDetalleView(tiempo: tiempo, categoria: tiempo.categoria ?? categoria)
        }
    }

    private var detalleClasico: some View {
        NavigationStack {
            List {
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
            .navigationTitle(promedio.titulo)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(temaApp.fondo, for: .navigationBar)
            .toolbarColorScheme(temaApp.colorScheme, for: .navigationBar)
            .toolbar {
                if promedio.modoCompartir != nil {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: compartir) {
                            Image(systemName: "square.and.arrow.up")
                        }
                        .accessibilityLabel("Compartir promedio")
                        .accessibilityIdentifier("compartir-promedio")
                    }
                }
                if case .ao = promedio {
                    ToolbarItem(placement: .principal) {
                        encabezadoAo
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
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
        Text(tiempo?.texto(largo: false) ?? "—")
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
                promedio: promedio,
                tiempos: tiempos,
                categoria: categoria,
                esRecord: esRecord,
                estilo: .clasico(temaApp),
                fuenteTimer: fuenteTimer,
                locale: locale
            ) else { return }
            let valor = EstiloVisual.promedio(promedio.calcularResultado(tiempos: tiempos))
            let titulo = "\(promedio.titulo) \(valor) · \(categoria) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo)

        case .texto:
            guard case .ao(let cantidad) = promedio else { return }
            let texto = ExportadorTextoPromedio.generar(
                cantidad: cantidad,
                tiempos: tiempos,
                resultado: promedio.calcularResultado(tiempos: tiempos)
            )
            PresentadorCompartir.compartir(texto: texto)
        }
    }
}
