import SwiftUI

struct BotonCompetencia: View {
    @ObservedObject var simulador: SimuladorCompetencia
    var estiloRetro = false
    let abrir: () -> Void
    @Environment(\.retro) private var paleta
    @State private var confirmar = false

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
            Button(accion) { abrir() }
            if let activa = simulador.activa {
                Button("Empezar de cero", role: .destructive) {
                    simulador.descartarActiva(activa.id)
                    abrir()
                }
            }
            Button("Cancelar", role: .cancel) {}
        }
    }
}
