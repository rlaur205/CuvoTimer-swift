import SwiftUI

struct BotonCompetencia: View {
    var diseno: DisenoApp = .clasico
    let abrir: () -> Void
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    var body: some View {
        Group {
            switch diseno {
            case .retro:
                IconoBotonRetro(titulo: "Competir", icono: "trophy", relleno: paleta.coral, accion: abrir)
            case .horizonte:
                IconoBotonHorizonte(titulo: "Competir", icono: "trophy", colorAcento: horizonte.dorado, accion: abrir)
            case .plumon:
                IconoBotonPlumon(titulo: "Competir", icono: "trophy", colorAcento: plumon.tinta, semilla: 19, accion: abrir)
            case .clasico, .terminal:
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
    @Environment(\.plumon) private var plumon
    @State private var mostrarSalas = false
    @State private var confirmarSimulador = false
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }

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
                    opcion("Jugar con amigos", detalle: "Crear o unirse a una sala", icono: "person.2.fill", color: paleta.naranja, semilla: 1011, destacadoPlumon: false) {
                        mostrarSalas = true
                    }
                    .accessibilityIdentifier("competir-salas")
                    opcion("Simular torneo", detalle: "Competencia individual", icono: "trophy.fill", color: paleta.lavanda, semilla: 1021, destacadoPlumon: true) {
                        if simulador.cargaHistorial == .listo && (diseno != .terminal || simulador.activa != nil) {
                            confirmarSimulador = true
                        } else {
                            abrirSimulador()
                        }
                    }
                    .accessibilityIdentifier("competir-simulador")
                    .disabled(simulador.guardando)
                }
                .padding(diseno == .terminal ? 16 : 20)
                .frame(maxWidth: 580)
                .frame(maxWidth: .infinity)
            }
            .background {
                if estiloHorizonte {
                    HorizontePaisajeView(modo: .sutil(altura: 120))
                } else if estiloPlumon {
                    plumon.fondo.ignoresSafeArea()
                } else {
                    (estiloRetro ? paleta.fondo : tema.fondo).ignoresSafeArea()
                }
            }
            .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto)))
            .tint(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? plumon.azul : tema.acento)))
            .navigationTitle("Competir")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(diseno == .terminal ? .hidden : .automatic, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                if diseno == .terminal {
                    PestanaTerminal(titulo: Text("Competir")) {
                        Button("Cerrar") { cerrar() }
                            .font(TerminalFuente.media.font(12))
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .buttonStyle(.plain)
                            .foregroundStyle(tema.acento)
                    }
                }
            }
            .toolbarBackground(estiloPlumon ? plumon.fondo : .clear, for: .navigationBar)
            .toolbarColorScheme(estiloPlumon ? (plumon.oscura ? .dark : .light) : nil, for: .navigationBar)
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
                        Task {
                            await simulador.descartarActiva(activa.id)
                            abrirSimulador()
                        }
                    }
                }
                Button("Cancelar", role: .cancel) {}
            }
        }
        .presentationBackground(estiloRetro ? paleta.fondo : (estiloHorizonte ? horizonte.fondo : (estiloPlumon ? plumon.fondo : tema.fondo)))
    }

    private func opcion(_ titulo: LocalizedStringKey, detalle: LocalizedStringKey, icono: String, color: Color, semilla: Int = 1011, destacadoPlumon: Bool = false, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            HStack(spacing: 14) {
                Group {
                    if diseno == .terminal {
                        GlifoTerminal(sistema: icono, tamano: 20)
                    } else {
                        Image(systemName: icono).font(.title3.weight(.semibold))
                    }
                }
                    .frame(width: diseno == .terminal ? 42 : 46, height: diseno == .terminal ? 42 : 46)
                    .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? plumon.azul : tema.acento)))
                    .background(diseno == .terminal ? tema.fondo : estiloRetro ? color : (estiloHorizonte ? horizonte.acento.opacity(0.14) : (estiloPlumon ? plumon.fondo : tema.acento.opacity(0.12))), in: RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : 12))
                    .overlay {
                        if diseno == .terminal {
                            Rectangle().strokeBorder(tema.linea, lineWidth: 1)
                        } else if estiloPlumon {
                            PlumonCajaForma(semilla: semilla &+ 3, grosor: 2.5, radio: 12, irregularidad: 1.8)
                                .fill(plumon.azul)
                                .allowsHitTesting(false)
                        }
                    }
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(titulo)
                            .font(diseno == .terminal ? TerminalFuente.negrita.font(17) : estiloHorizonte ? HorizonteTipografia.titulo(.headline, peso: .bold) : (estiloPlumon ? PlumonTipografia.titulo(.headline, peso: .bold) : .headline))
                        if estiloPlumon && destacadoPlumon {
                            PlumonEstrellaForma(semilla: semilla &+ 7, grosor: 1.7)
                                .fill(plumon.amarillo)
                                .frame(width: 13, height: 13)
                                .accessibilityHidden(true)
                        }
                    }
                    Text(detalle).font(diseno == .terminal ? TerminalFuente.media.font(14) : estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .regular) : .subheadline)
                        .foregroundStyle(estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : (estiloPlumon ? plumon.secundario : tema.texto.opacity(0.72))))
                }
                Spacer(minLength: 4)
                Group {
                    if diseno == .terminal {
                        GlifoTerminal(sistema: "chevron.right", tamano: 15)
                            .foregroundStyle(tema.paletaTerminal.secundario)
                    } else {
                        Image(systemName: estiloRetro ? "arrow.up.right" : "chevron.right")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(estiloHorizonte ? horizonte.terciario : (estiloPlumon ? plumon.terciario : .primary))
                    }
                }
                .accessibilityHidden(true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto)))
            .background(estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.superficie : (estiloPlumon ? plumon.fondo : tema.superficie)), in: RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : estiloRetro ? 12 : 18, style: .continuous))
            .overlay {
                if estiloPlumon {
                    PlumonMarcoSeccionForma(semilla: semilla, grosor: 3.4, radio: 18)
                        .fill(plumon.tinta)
                        .allowsHitTesting(false)
                } else {
                    RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : estiloRetro ? 12 : 18)
                        .strokeBorder(diseno == .terminal ? tema.linea : estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : tema.texto.opacity(0.08)), lineWidth: estiloRetro ? 1.6 : 1)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
