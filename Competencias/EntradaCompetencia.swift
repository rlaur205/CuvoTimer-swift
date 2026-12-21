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
            case .clasico, .terminal, .diario, .arcade, .ticket, .plano:
                Button("Competir", systemImage: "trophy", action: abrir)
                    .labelStyle(.iconOnly)
            }
        }
        .accessibilityIdentifier("abrir-competencia")
    }
}

extension DisenoApp {
    func temaEntradaCompetencia(_ base: TemaApp, esquema: ColorScheme) -> TemaApp {
        let oscuro = esquema == .dark
        return switch self {
        case .terminal: PaletaTerminal(oscura: oscuro).tema
        case .diario: PaletaDiario(oscura: oscuro).tema
        case .arcade: PaletaArcade(oscura: oscuro).tema
        case .ticket: PaletaTicket(oscura: oscuro).tema
        case .plano: PaletaPlano(oscura: oscuro).tema
        default: base
        }
    }
}

struct MenuCompetirView: View {
    @ObservedObject var simulador: SimuladorCompetencia
    let diseno: DisenoApp
    let abrirSimulador: () -> Void
    private var estiloRetro: Bool { diseno == .retro }
    @Environment(\.dismiss) private var cerrar
    @Environment(\.temaApp) private var temaHeredado
    @Environment(\.colorScheme) private var esquema
    private var tema: TemaApp { diseno.temaEntradaCompetencia(temaHeredado, esquema: esquema) }
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @State private var mostrarSalas = false
    @State private var mostrarTorneoOnline = false
    @State private var mostrarPracticaSplits = false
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
                        if diseno == .terminal {
                            cambiarPantallaTerminal { mostrarSalas = true }
                        } else {
                            mostrarSalas = true
                        }
                    }
                    .accessibilityIdentifier("competir-salas")
                    opcion("Simular torneo online", detalle: "Torneo con 3 jugadores o más", icono: "trophy.circle.fill",
                           color: paleta.menta, semilla: 1016, destacadoPlumon: false) {
                        mostrarTorneoOnline = true
                    }
                    .accessibilityIdentifier("competir-torneo-online")
                    opcion("Simular torneo", detalle: (diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano) && simulador.activa != nil ? "Torneo en curso" : "Competencia individual", icono: "trophy.fill", color: paleta.lavanda, semilla: 1021, destacadoPlumon: true) {
                        if simulador.cargaHistorial == .listo && ((diseno != .terminal && diseno != .diario && diseno != .arcade && diseno != .ticket && diseno != .plano) || simulador.activa != nil) {
                            confirmarSimulador = true
                        } else {
                            abrirSimulador()
                        }
                    }
                    .accessibilityIdentifier("competir-simulador")
                    .disabled(simulador.guardando)
                    if diseno == .clasico {
                        opcion("Práctica por splits", detalle: "Cronometra cada fase de una resolución",
                               icono: "flag.checkered", color: tema.acento, semilla: 1026, destacadoPlumon: false) {
                            mostrarPracticaSplits = true
                        }
                        .accessibilityIdentifier("competir-splits")
                    }
                }
                .padding(diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano ? 16 : 20)
                .frame(maxWidth: 580)
                .frame(maxWidth: .infinity)
            }
            .background {
                if diseno == .plano {
                    FondoPlano(paleta: tema.paletaPlano).ignoresSafeArea()
                } else if diseno == .ticket {
                    FondoTicket(paleta: tema.paletaTicket).ignoresSafeArea()
                } else if diseno == .arcade {
                    FondoArcade(paleta: tema.paletaArcade).ignoresSafeArea()
                } else if diseno == .diario {
                    FondoPapelDiario(paleta: tema.paletaDiario).ignoresSafeArea()
                } else if estiloHorizonte {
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
            .toolbar(diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano ? .hidden : .automatic, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                if diseno == .plano {
                    CabeceraPlano(titulo: "Competir") { HerramientaPlano(titulo: "Cerrar", icono: "xmark", color: tema.paletaPlano.coral) { cerrar() } }
                } else if diseno == .ticket {
                    CabeceraTicket(titulo: "Competir") { BotonIconoTicket(titulo: "Cerrar", icono: "xmark") { cerrar() } }
                } else if diseno == .arcade {
                    CabeceraArcade(titulo: "Competir") {
                        ArcadePulsador(titulo: "Cerrar", icono: "xmark", tinta: .rojo) { cerrar() }
                    }
                } else if diseno == .diario {
                    CabeceraDiario(titulo: "Competir") {
                        SelloDiario(titulo: "Cerrar", icono: "xmark", tinta: .bermellon) { cerrar() }
                    }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                } else if diseno == .terminal {
                    PestanaTerminal(titulo: Text("Competir")) {
                        BotonTerminal("Cerrar", icono: "xmark") { cambiarPantallaTerminal { cerrar() } }
                    }
                }
            }
            .toolbarBackground(estiloPlumon ? plumon.fondo : .clear, for: .navigationBar)
            .toolbarColorScheme(estiloPlumon ? (plumon.oscura ? .dark : .light) : nil, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar", systemImage: "xmark") { cerrar() }
                        .labelStyle(.iconOnly)
                }
            }
            .navigationDestination(isPresented: $mostrarSalas) {
                SalasOnlineView(diseno: diseno)
            }
            .navigationDestination(isPresented: $mostrarTorneoOnline) {
                SalasOnlineView(diseno: diseno, esTorneo: true)
            }
            .fullScreenCover(isPresented: $mostrarPracticaSplits) {
                PracticaSplitsView()
                    .environment(\.temaApp, tema)
                    .environment(\.colorScheme, tema.colorScheme)
            }
            .alert(pregunta, isPresented: Binding(
                get: { diseno != .terminal && diseno != .diario && diseno != .arcade && diseno != .ticket && diseno != .plano && confirmarSimulador },
                set: { if diseno != .terminal && diseno != .diario && diseno != .arcade && diseno != .ticket && diseno != .plano { confirmarSimulador = $0 } }
            )) {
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
            .overlay {
                if (diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano) && confirmarSimulador {
                    confirmacionDiario
                } else if diseno == .terminal && confirmarSimulador {
                    confirmacionTerminal
                }
            }
        }
        .environment(\.temaApp, tema)
        .presentationBackground(estiloRetro ? paleta.fondo : (estiloHorizonte ? horizonte.fondo : (estiloPlumon ? plumon.fondo : tema.fondo)))
    }

    private var confirmacionDiario: some View {
        let paleta = tema.paletaDiario
        return ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture { confirmarSimulador = false }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                Text(pregunta).font(.system(size: 16, weight: .medium))
                    .accessibilityAddTraits(.isHeader)
                if simulador.aviso == .guardado {
                    Text(LocalizedStringKey(AvisoCompetencia.guardado.rawValue)).font(.footnote)
                        .foregroundStyle(paleta.acento(.bermellon))
                }
                Button(accion) {
                    confirmarSimulador = false
                    abrirSimulador()
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                if let activa = simulador.activa {
                    Button("Empezar de cero", role: .destructive) {
                        Task {
                            await simulador.descartarActiva(activa.id)
                            if simulador.activa == nil {
                                confirmarSimulador = false
                                abrirSimulador()
                            }
                        }
                    }
                    .buttonStyle(BotonReiniciarCompetencia(tema: tema))
                }
                Button("Cancelar") { confirmarSimulador = false }
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .font(tema.esPlano ? FuentePlano.titulo(15) : .system(size: 14, weight: .medium))
            .buttonStyle(.plain)
            .padding(18)
            .frame(maxWidth: 320, alignment: .leading)
            .background {
                if diseno == .plano { Color.clear.placaPlano(tema.paletaPlano, corte: 10) }
                else if diseno == .ticket { Color.clear.panelDiarioOArcade(tema) }
                else if diseno == .arcade { Color.clear.marcoArcade(tema.paletaArcade, doble: true) }
                else { Color.clear.recorteDiario(paleta, radio: 8) }
            }
            .padding(.horizontal, 24)
            .accessibilityAddTraits(.isModal)
        }
    }

    private var confirmacionTerminal: some View {
        let paleta = tema.paletaTerminal
        let cancelar = { confirmarSimulador = false }
        return ZStack {
            Color.black.opacity(0.60).ignoresSafeArea()
                .onTapGesture(perform: cancelar)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                Text(pregunta)
                    .font(TerminalFuente.seminegrita.font(16))
                    .accessibilityAddTraits(.isHeader)
                if simulador.aviso == .guardado {
                    Text(LocalizedStringKey(AvisoCompetencia.guardado.rawValue))
                        .font(TerminalFuente.media.font(12))
                        .foregroundStyle(paleta.rojo)
                }
                Button(accion) {
                    confirmarSimulador = false
                    abrirSimulador()
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                if let activa = simulador.activa {
                    Button(role: .destructive) {
                        Task {
                            await simulador.descartarActiva(activa.id)
                            if simulador.activa == nil {
                                confirmarSimulador = false
                                abrirSimulador()
                            }
                        }
                    } label: {
                        Text("Empezar de cero")
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .foregroundStyle(tema.textoSobreAcento)
                            .background(Color(red: 228 / 255, green: 91 / 255, blue: 82 / 255))
                            .contentShape(Rectangle())
                    }
                    .disabled(simulador.guardando)
                }
                Button("Cancelar", action: cancelar)
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .font(TerminalFuente.media.font(14))
            .buttonStyle(.plain)
            .foregroundStyle(paleta.texto)
            .padding(18)
            .frame(maxWidth: 344, alignment: .leading)
            .panelTerminal(paleta)
            .padding(.horizontal, 24)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, cancelar)
        }
    }

    @ViewBuilder
    private func opcion(_ titulo: LocalizedStringKey, detalle: LocalizedStringKey, icono: String, color: Color, semilla: Int = 1011, destacadoPlumon: Bool = false, accion: @escaping () -> Void) -> some View {
        if diseno == .plano {
            let p = tema.paletaPlano
            Button(action: accion) {
                HStack(spacing: 12) {
                    GlifoTerminal(sistema: icono, tamano: 21).foregroundStyle(p.cian)
                        .frame(width: 45, height: 45).placaPlano(p, fondo: p.suave(p.cian), borde: p.cian, corte: 6)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(titulo).textCase(.uppercase).font(FuentePlano.titulo(20))
                        Text(detalle).font(FuentePlano.cuerpo(14)).foregroundStyle(p.secundario)
                    }
                    Spacer(minLength: 6)
                    Image(systemName: "chevron.right").foregroundStyle(p.cian)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading).placaPlano(p, corte: 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(PulsacionPlano())
        } else if diseno == .ticket {
            let colores = tema.paletaTicket
            Button(action: accion) {
                HStack(spacing: 13) {
                    Image(systemName: destacadoPlumon ? "trophy" : "person.crop.circle")
                        .font(.system(size: 20)).foregroundStyle(colores.tinta(.indigo))
                        .frame(width: 45, height: 45)
                        .marcoTicket(colores, corte: .esquinas, fondo: colores.suave(.indigo), borde: colores.tinta(.indigo))
                        .padding(.leading, 14)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(titulo).textCase(.uppercase).font(FuenteTicket.titulo(20)).lineLimit(1).minimumScaleFactor(0.66)
                        Text(detalle).font(.system(size: 13, weight: .medium)).foregroundStyle(colores.secundario)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 13)).foregroundStyle(colores.secundario)
                        .padding(.trailing, 12)
                }
                .frame(minHeight: 79)
                .marcoTicket(colores, radio: 12)
            }
            .buttonStyle(PulsacionTicket())
        } else if diseno == .arcade {
            let paleta = tema.paletaArcade
            Button(action: accion) {
                HStack(spacing: 14) {
                    IconoSalaArcade(icono: destacadoPlumon ? "trophy" : "person.crop.circle")
                    VStack(alignment: .leading, spacing: 4) {
                        Text(titulo).font(FuenteArcade.pixel(15)).tracking(0.8).lineLimit(1).minimumScaleFactor(0.7)
                        Text(detalle).font(.system(size: 14, weight: .medium)).foregroundStyle(paleta.secundario)
                    }
                    Spacer(minLength: 4)
                    GlifoTerminal(sistema: "chevron.right", tamano: 16).foregroundStyle(paleta.secundario)
                        .accessibilityHidden(true)
                }
                .padding(16)
                .marcoArcade(paleta, paso: 5, doble: true, sombra: CGSize(width: 2, height: 4))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else if diseno == .diario {
            let paleta = tema.paletaDiario
            Button(action: accion) {
                HStack(spacing: 14) {
                    IconoSalaDiario(icono: destacadoPlumon ? "trophy" : "person.crop.circle")
                    VStack(alignment: .leading, spacing: 3) {
                        Text(titulo).font(FuenteDiario.negrita.font(18))
                        Text(detalle).font(.system(size: 14, weight: .medium)).foregroundStyle(paleta.secundario)
                    }
                    Spacer(minLength: 4)
                    GlifoTerminal(sistema: "chevron.right", tamano: 16).foregroundStyle(paleta.secundario)
                        .accessibilityHidden(true)
                }
                .padding(16)
                .recorteDiario(paleta, radio: 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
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
}

struct IconoSalaDiario: View {
    let icono: String
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaDiario
        GlifoTerminal(sistema: icono, tamano: 22)
            .foregroundStyle(paleta.sobre(.cobalto))
            .frame(width: 46, height: 46)
            .background(paleta.acento(.cobalto), in: RoundedRectangle(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(paleta.borde, lineWidth: 1.5) }
            .accessibilityHidden(true)
    }
}


private struct BotonReiniciarCompetencia: ButtonStyle {
    let tema: TemaApp

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if tema.esPlano {
            BotonPlano(color: tema.paletaPlano.coral, anchoCompleto: true).makeBody(configuration: configuration)
        } else {
            BotonDiario(tinta: .bermellon, relleno: true, anchoCompleto: true).makeBody(configuration: configuration)
        }
    }
}
