import SwiftUI

struct TemporizadorSeccion: View {
    @Binding var inspeccionActivada: Bool
    @Binding var ocultarTiempo: Bool
    @Binding var tamanoTimer: Double
    @Binding var fuenteTimer: FuenteTimerAjuste
    @Binding var mantenerParaIniciar: Bool
    @Binding var tiempoEspera: Double
    var muestraFuenteTimer = true
    var muestraVibracion = true
    private var vibracion = PreferenciasVibracionCronometro()
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        SeccionAjustes(titulo: "TEMPORIZADOR", acento: temaApp.paletaTerminal.verde, tintaDiario: .cobalto) {
            filaTamano
                .filaAjustes(temaApp)

            if muestraFuenteTimer {
                filaFuenteTimer
                    .filaAjustes(temaApp)
            }

            AjustesToggleFila(
                titulo: "Inspección de 15 s",
                estaActivo: $inspeccionActivada
            )
            .filaAjustes(temaApp)


            AjustesToggleFila(titulo: "Ocultar tiempo en curso", estaActivo: $ocultarTiempo)
                .filaAjustes(temaApp)

            AjustesToggleFila(
                titulo: "Mantener para iniciar",
                estaActivo: $mantenerParaIniciar
            )
            .filaAjustes(temaApp)

            filaEspera
                .filaAjustes(temaApp)

            if muestraVibracion {
                AjustesToggleFila(titulo: "Vibración", estaActivo: vibracion.interruptorVibracion)
                    .filaAjustes(temaApp)
                AjustesToggleFila(titulo: "Avisos de inspección", estaActivo: vibracion.$avisosInspeccion)
                    .filaAjustes(temaApp)
            }
        }
    }

    // MARK: - Tamaño y vista previa

    private var filaTamano: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text("Tamaño del timer")
                Spacer(minLength: 8)
                Text("\(Int(tamanoTimer)) pt")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(temaApp.texto.opacity(0.65))
            }

            AjustesDeslizador(value: $tamanoTimer, range: AjustesInicioCronometro.rangoTamanoTimer, step: 1)
                .tint(temaApp.acento)
                .accessibilityLabel("Tamaño del timer")
                .accessibilityValue("\(Int(tamanoTimer)) puntos")

            AjustesVistaPreviaTimer(tamano: tamanoTimer, fuente: fuenteTimer)
        }
        .padding(.vertical, 4)
    }

    private var filaFuenteTimer: some View {
        FuenteSelectorFila(
            titulo: "Fuente del timer",
            ejemplo: AjustesInicioCronometro.ejemploTemporizador,
            pesoPredeterminado: .semibold,
            identificador: "fuente-timer",
            seleccion: $fuenteTimer
        )
    }

    // MARK: - Tiempo de espera

    private var filaEspera: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text("Tiempo de espera")
                Spacer(minLength: 8)
                Text(textoTiempoEspera)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(temaApp.texto.opacity(0.65))
            }

            AjustesDeslizador(value: $tiempoEspera, range: AjustesInicioCronometro.rangoEspera, step: 0.1)
                .tint(temaApp.acento)
                .disabled(!mantenerParaIniciar)
                .accessibilityLabel("Tiempo de espera")
                .accessibilityValue(textoTiempoEspera)
        }
        .opacity(mantenerParaIniciar ? 1 : 0.45)
        .animarMovimiento(.seleccion, valor: mantenerParaIniciar)
        .padding(.vertical, 4)
    }

    private var textoTiempoEspera: String {
        tiempoEspera.formatted(.number.precision(.fractionLength(1))) + " s"
    }

}

#Preview {
    NavigationStack {
        List {
            TemporizadorSeccion(
                inspeccionActivada: .constant(false),
                ocultarTiempo: .constant(false),
                tamanoTimer: .constant(AjustesInicioCronometro.tamanoTimerPredeterminado),
                fuenteTimer: .constant(AjustesInicioCronometro.fuenteTimerPredeterminada),
                mantenerParaIniciar: .constant(AjustesInicioCronometro.mantenerPredeterminado),
                tiempoEspera: .constant(AjustesInicioCronometro.esperaPredeterminada)
            )
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Ajustes")
    }
}
