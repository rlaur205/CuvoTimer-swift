import SwiftUI

struct TextoSeccion: View {
    @Binding var mostrarScramble: Bool
    @Binding var tamanoScramble: TamanoScramble
    @Binding var fuenteScramble: FuenteScrambleAjuste
    var muestraFuenteScramble = true
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        SeccionAjustes(titulo: "TEXTO", acento: temaApp.paletaTerminal.purpura, tintaDiario: .ciruela) {
            AjustesToggleFila(titulo: "Mostrar scramble", estaActivo: $mostrarScramble)
                .filaAjustes(temaApp)

            if muestraFuenteScramble {
                FuenteSelectorFila(
                    titulo: "Fuente del scramble",
                    ejemplo: "R U2 F′",
                    pesoPredeterminado: .medium,
                    identificador: "fuente-scramble",
                    seleccion: $fuenteScramble
                )
                .filaAjustes(temaApp)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Tamaño del scramble")

                AjustesDeslizador(value: indiceTamano, range: 0...2, step: 1)
                    .tint(temaApp.acento)
                    .accessibilityLabel("Tamaño del scramble")
                    .accessibilityValue(LocalizedStringKey(tamanoScramble.nombre))

                HStack {
                    ForEach(TamanoScramble.allCases) { tamano in
                        Text(LocalizedStringKey(tamano.nombre))
                            .font(.caption)
                            .fontWeight(tamano == tamanoScramble ? .semibold : .regular)
                            .foregroundStyle(tamano == tamanoScramble ? colorEtiquetaActiva : temaApp.texto.opacity(0.65))
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
                .accessibilityHidden(true)
                .animarMovimiento(.seleccion, valor: tamanoScramble)

                AjustesVistaPreviaScramble(tamano: tamanoScramble, fuente: fuenteScramble)
            }
            .padding(.vertical, 4)
            .filaAjustes(temaApp)
        }
    }

    private var colorEtiquetaActiva: Color {
        if temaApp == .arcadeClaro { return temaApp.texto }
        return temaApp.acento
    }

    /// Traduce el slider continuo a los tres tamaños disponibles.
    private var indiceTamano: Binding<Double> {
        Binding(
            get: {
                Double(TamanoScramble.allCases.firstIndex(of: tamanoScramble) ?? 1)
            },
            set: { nuevoValor in
                let indice = Int(nuevoValor.rounded())
                let limitado = min(max(indice, 0), TamanoScramble.allCases.count - 1)
                tamanoScramble = TamanoScramble.allCases[limitado]
            }
        )
    }
}

#Preview {
    NavigationStack {
        List {
            TextoSeccion(
                mostrarScramble: .constant(AjustesInicioCronometro.mostrarScramblePredeterminado),
                tamanoScramble: .constant(AjustesInicioCronometro.tamanoScramblePredeterminado),
                fuenteScramble: .constant(AjustesInicioCronometro.fuenteScramblePredeterminada)
            )
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Ajustes")
    }
}
