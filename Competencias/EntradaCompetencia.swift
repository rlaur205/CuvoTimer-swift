import SwiftUI

struct BotonCompetencia: View {
    var estiloRetro = false
    let abrir: () -> Void
    @Environment(\.retro) private var paleta

    var body: some View {
        Group {
            if estiloRetro {
                IconoBotonRetro(titulo: "Competir", icono: "trophy", relleno: paleta.coral, accion: abrir)
            } else {
                Button("Competir", systemImage: "trophy", action: abrir)
                    .labelStyle(.iconOnly)
            }
        }
        .accessibilityIdentifier("abrir-competencia")
    }
}

struct MenuCompetirView: View {
    @ObservedObject var simulador: SimuladorCompetencia
    let estiloRetro: Bool
    let abrirSimulador: () -> Void
    @Environment(\.dismiss) private var cerrar
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @State private var mostrarSalas = false
    @State private var confirmarSimulador = false

    private var pregunta: LocalizedStringKey {
        simulador.activa == nil ? "¿Quieres iniciar una competencia simulada?" : "¿Qué hacemos con la competencia en curso?"
    }

    private var accion: LocalizedStringKey {
        simulador.activa == nil ? "Configurar competencia" : "Reanudar"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    opcion("Jugar con amigos", detalle: "Crear o unirse a una sala", icono: "person.2.fill", color: paleta.naranja) {
                        mostrarSalas = true
                    }
                    .accessibilityIdentifier("competir-salas")
                    opcion("Simular torneo", detalle: "Competencia individual", icono: "trophy.fill", color: paleta.lavanda) {
                        confirmarSimulador = true
                    }
                    .accessibilityIdentifier("competir-simulador")
                }
                .padding(20)
                .frame(maxWidth: 580)
                .frame(maxWidth: .infinity)
            }
            .background((estiloRetro ? paleta.fondo : tema.fondo).ignoresSafeArea())
            .foregroundStyle(estiloRetro ? paleta.texto : tema.texto)
            .tint(estiloRetro ? paleta.texto : tema.acento)
            .navigationTitle("Competir")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { cerrar() }
                }
            }
            .navigationDestination(isPresented: $mostrarSalas) {
                SalasOnlineView(estiloRetro: estiloRetro)
            }
            .alert(pregunta, isPresented: $confirmarSimulador) {
                Button(accion) { abrirSimulador() }
                if let activa = simulador.activa {
                    Button("Empezar de cero", role: .destructive) {
                        simulador.descartarActiva(activa.id)
                        abrirSimulador()
                    }
                }
                Button("Cancelar", role: .cancel) {}
            }
        }
        .presentationBackground(estiloRetro ? paleta.fondo : tema.fondo)
    }

    private func opcion(_ titulo: LocalizedStringKey, detalle: LocalizedStringKey, icono: String, color: Color, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            HStack(spacing: 14) {
                Image(systemName: icono)
                    .font(.title3.weight(.semibold))
                    .frame(width: 46, height: 46)
                    .foregroundStyle(estiloRetro ? paleta.tinta : tema.acento)
                    .background(estiloRetro ? color : tema.acento.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(titulo).font(.headline)
                    Text(detalle).font(.subheadline).foregroundStyle(estiloRetro ? paleta.secundario : tema.texto.opacity(0.72))
                }
                Spacer(minLength: 4)
                Image(systemName: estiloRetro ? "arrow.up.right" : "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(estiloRetro ? paleta.texto : tema.texto)
            .background(estiloRetro ? paleta.papel : tema.superficie, in: RoundedRectangle(cornerRadius: estiloRetro ? 12 : 18))
            .overlay {
                RoundedRectangle(cornerRadius: estiloRetro ? 12 : 18)
                    .strokeBorder(estiloRetro ? paleta.linea : tema.texto.opacity(0.08), lineWidth: estiloRetro ? 1.6 : 1)
            }
        }
        .buttonStyle(.plain)
    }
}
