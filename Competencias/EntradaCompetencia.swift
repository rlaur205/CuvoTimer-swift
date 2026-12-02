import SwiftUI

struct BotonCompetencia: View {
    @ObservedObject var simulador: SimuladorCompetencia
    var estiloRetro = false
    @Environment(\.retro) private var paleta
    @State private var confirmar = false
    @State private var mostrar = false

    private var pregunta: LocalizedStringKey {
        simulador.activa == nil ? "¿Quieres iniciar una competencia simulada?" : "¿Qué hacemos con la competencia en curso?"
    }

    private var accion: LocalizedStringKey {
        simulador.activa == nil ? "Configurar competencia" : "Reanudar"
    }

    var body: some View {
        Group {
            if estiloRetro {
                IconoBotonRetro(titulo: "Competencia", icono: "trophy", relleno: paleta.coral) {
                    confirmar = true
                }
            } else {
                Button("Competencia", systemImage: "trophy") {
                    confirmar = true
                }
                .labelStyle(.iconOnly)
            }
        }
        .accessibilityIdentifier("abrir-competencia")
        .alert(pregunta, isPresented: $confirmar) {
            Button(accion) { mostrar = true }
            if let activa = simulador.activa {
                Button("Empezar de cero", role: .destructive) {
                    simulador.descartarActiva(activa.id)
                    mostrar = true
                }
            }
            Button("Cancelar", role: .cancel) {}
        }
        .fullScreenCover(isPresented: $mostrar) {
            CompetenciasView(simulador: simulador, estiloRetro: estiloRetro)
        }
    }
}
