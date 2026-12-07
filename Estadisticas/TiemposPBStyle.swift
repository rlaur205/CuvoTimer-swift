import SwiftUI

struct MetricaConDetalle: View {
    let titulo: LocalizedStringKey
    let tiempo: String
    let disponible: Bool
    var hintDisponible: LocalizedStringKey = "Muestra los tiempos de esta métrica"
    let accion: () -> Void
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        Button(action: accion) {
            HStack(alignment: .center, spacing: 8) {
                MetricaView(titulo: titulo, valor: tiempo)
                if disponible {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(temaApp.texto.opacity(0.65))
                }
            }
            .frame(minHeight: 54)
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
    @Environment(\.temaApp) private var temaApp
    @Environment(\.locale) private var locale
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer: FuenteTimerAjuste = AjustesInicioCronometro.fuenteTimerPredeterminada
    @State private var seleccionado: Tiempo?

    var body: some View {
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
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(temaApp.fondo)
        .sheet(item: $seleccionado) { tiempo in
            TiempoDetalleView(tiempo: tiempo, categoria: tiempo.categoria ?? categoria)
        }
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
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(color.opacity(0.14), in: Capsule())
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
