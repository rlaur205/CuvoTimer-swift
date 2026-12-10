import SwiftUI

struct BotonCompetencia: View {
    var diseno: DisenoApp = .clasico
    let abrir: () -> Void
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte

    var body: some View {
        Group {
            switch diseno {
            case .retro:
                IconoBotonRetro(titulo: "Competir", icono: "trophy", relleno: paleta.coral, accion: abrir)
            case .horizonte:
                IconoBotonHorizonte(titulo: "Competir", icono: "trophy", colorAcento: horizonte.dorado, accion: abrir)
            case .clasico:
                Button("Competir", systemImage: "trophy", action: abrir)
                    .labelStyle(.iconOnly)
            }
        }
        .accessibilityIdentifier("abrir-competencia")
    }
}

struct MenuCompetirView: View {
    @ObservedObject var simulador: SimuladorCompetencia
    let diseno: DisenoApp
    let abrirSimulador: () -> Void
    private var estiloRetro: Bool { diseno == .retro }
    @Environment(\.dismiss) private var cerrar
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @State private var mostrarSalas = false
    @State private var confirmarSimulador = false
    private var estiloHorizonte: Bool { diseno == .horizonte }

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
            .background {
                if estiloHorizonte {
                    HorizontePaisajeView(modo: .sutil(altura: 120))
                } else {
                    (estiloRetro ? paleta.fondo : tema.fondo).ignoresSafeArea()
                }
            }
            .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : tema.texto))
            .tint(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.acento : tema.acento))
            .navigationTitle("Competir")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { cerrar() }
                }
            }
            .navigationDestination(isPresented: $mostrarSalas) {
                SalasOnlineView(diseno: diseno)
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
        .presentationBackground(estiloRetro ? paleta.fondo : (estiloHorizonte ? horizonte.fondo : tema.fondo))
    }

    private func opcion(_ titulo: LocalizedStringKey, detalle: LocalizedStringKey, icono: String, color: Color, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            HStack(spacing: 14) {
                Image(systemName: icono)
                    .font(.title3.weight(.semibold))
                    .frame(width: 46, height: 46)
                    .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.acento : tema.acento))
                    .background(estiloRetro ? color : (estiloHorizonte ? horizonte.acento.opacity(0.14) : tema.acento.opacity(0.12)), in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(titulo)
                        .font(estiloHorizonte ? HorizonteTipografia.titulo(.headline, peso: .bold) : .headline)
                    Text(detalle).font(.subheadline).foregroundStyle(estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : tema.texto.opacity(0.72)))
                }
                Spacer(minLength: 4)
                Image(systemName: estiloRetro ? "arrow.up.right" : "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(estiloHorizonte ? horizonte.terciario : .primary)
                    .accessibilityHidden(true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : tema.texto))
            .background(estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.superficie : tema.superficie), in: RoundedRectangle(cornerRadius: estiloRetro ? 12 : 18))
            .overlay {
                RoundedRectangle(cornerRadius: estiloRetro ? 12 : 18)
                    .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : tema.texto.opacity(0.08)), lineWidth: estiloRetro ? 1.6 : 1)
            }
        }
        .buttonStyle(.plain)
    }
}
