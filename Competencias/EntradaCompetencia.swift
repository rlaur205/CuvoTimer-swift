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
    @ScaledMetric(relativeTo: .headline) private var tamanoTitulo = 25.5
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
        PantallaConCabeceraDesplazable {
            cabecera
        } contenido: {
            VStack(spacing: 14) {
                opcion("Jugar con amigos", detalle: "Crear o unirse a una sala", icono: "person.2.fill", slot: 0, semilla: 1011, destacadoPlumon: false) {
                    if diseno == .terminal {
                        cambiarPantallaTerminal { mostrarSalas = true }
                    } else {
                        mostrarSalas = true
                    }
                }
                .accessibilityIdentifier("competir-salas")
                opcion("Torneo online", detalle: "Torneo con 3 jugadores o más", icono: "globe",
                       slot: 1, semilla: 1016, destacadoPlumon: false) {
                    mostrarTorneoOnline = true
                }
                .accessibilityIdentifier("competir-torneo-online")
                opcion("Simular torneo", detalle: (diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano) && simulador.activa != nil ? "Torneo en curso" : "Competencia individual", icono: "trophy.fill", slot: 2, semilla: 1021, destacadoPlumon: true) {
                    if simulador.cargaHistorial == .listo && ((diseno != .terminal && diseno != .diario && diseno != .arcade && diseno != .ticket && diseno != .plano) || simulador.activa != nil) {
                        confirmarSimulador = true
                    } else {
                        abrirSimulador()
                    }
                }
                .accessibilityIdentifier("competir-simulador")
                .disabled(simulador.guardando)
                opcion("Multifase (Splits)", detalle: "Cronometra cada fase de una resolución",
                       icono: "flag.checkered", slot: 3, semilla: 1026, destacadoPlumon: false) {
                    mostrarPracticaSplits = true
                }
                .accessibilityIdentifier("competir-splits")
            }
            .padding(diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano ? 16 : 20)
            .frame(maxWidth: 580)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .entradaPanelMovimiento(habilitada: diseno != .clasico)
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
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $mostrarSalas) {
            SalasOnlineView(diseno: diseno)
                .environment(\.temaApp, tema)
                .environment(\.retro, paleta)
                .environment(\.horizonte, horizonte)
                .environment(\.plumon, plumon)
        }
        .navigationDestination(isPresented: $mostrarTorneoOnline) {
            SalasOnlineView(diseno: diseno, esTorneo: true)
                .environment(\.temaApp, tema)
                .environment(\.retro, paleta)
                .environment(\.horizonte, horizonte)
                .environment(\.plumon, plumon)
        }
        .fullScreenCover(isPresented: $mostrarPracticaSplits) {
            PracticaSplitsView(diseno: diseno)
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
        .environment(\.temaApp, tema)
    }

    @ViewBuilder private var cabecera: some View {
        let volver = { cerrar() }
        if diseno == .plano {
            CabeceraPlano(titulo: "Competir", volver: volver, herramientasSolidas: true, tituloCentrado: true) {}
        } else if diseno == .ticket {
            CabeceraTicket(titulo: "Competir", volver: volver, tituloCentrado: true) {}
        } else if diseno == .arcade {
            CabeceraArcade(titulo: "Competir", volver: volver, tituloCentrado: true) {}
        } else if diseno == .diario {
            CabeceraDiario(titulo: "Competir", volver: volver, iconoVolver: "chevron.left", tituloCentrado: true) {}
        } else if diseno == .terminal {
            PestanaTerminal(titulo: Text("Competir"), volver: volver, tituloCentrado: true, tamanoTituloCentrado: 22.5) {}
        } else {
            CabeceraNativaDesplazable(
                titulo: Text("Competir"),
                alineacion: .leading,
                fuenteTitulo: .system(
                    size: tamanoTitulo,
                    weight: estiloHorizonte ? .bold : .semibold,
                    design: estiloHorizonte ? .serif : .default
                ),
                fondoNativo: !estiloHorizonte
            ) {
                switch diseno {
                case .retro:
                    IconoBotonRetro(titulo: "Volver", icono: "chevron.left", relleno: paleta.naranja, accion: volver)
                case .horizonte:
                    IconoBotonHorizonte(titulo: "Volver", icono: "chevron.left", accion: volver)
                case .plumon:
                    IconoBotonPlumon(titulo: "Volver", icono: "chevron.left", semilla: 19, accion: volver)
                default:
                    BotonCabeceraClasica(titulo: "Volver", icono: "chevron.left", accion: volver)
                }
            }
        }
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
    private func opcion(_ titulo: LocalizedStringKey, detalle: LocalizedStringKey, icono: String, slot: Int, semilla: Int = 1011, destacadoPlumon: Bool = false, accion: @escaping () -> Void) -> some View {
        let oscura = esquema == .dark
        if diseno == .plano {
            let p = tema.paletaPlano
            let acento = [p.naranja, p.esmeralda, p.lila, p.cian][slot]
            Button(action: accion) {
                HStack(spacing: 12) {
                    GlifoTerminal(sistema: icono, tamano: 21).foregroundStyle(acento)
                        .frame(width: 45, height: 45).placaPlano(p, fondo: p.suave(acento), borde: acento, corte: 6)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(titulo).textCase(.uppercase).font(FuentePlano.titulo(20)).lineLimit(1).minimumScaleFactor(0.72)
                        Text(detalle).font(FuentePlano.cuerpo(14)).foregroundStyle(p.secundario)
                    }
                    Spacer(minLength: 6)
                    Image(systemName: "chevron.right").foregroundStyle(acento)
                }
                .padding(.leading, 15).padding(.trailing, 12).padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .leading) { acento.frame(width: 3.5).padding(.vertical, 7) }
                .placaPlano(p, corte: 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(PulsacionPlano())
        } else if diseno == .ticket {
            let colores = tema.paletaTicket
            let tinta: PaletaTicket.Tinta = [.coral, .teal, .oro, .indigo][slot]
            Button(action: accion) {
                HStack(spacing: 13) {
                    GlifoTerminal(sistema: icono, tamano: 20).foregroundStyle(colores.tinta(tinta))
                        .frame(width: 45, height: 45)
                        .marcoTicket(colores, corte: .esquinas, fondo: colores.suave(tinta), borde: colores.tinta(tinta))
                        .padding(.leading, 18)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(titulo).textCase(.uppercase).font(FuenteTicket.titulo(20)).lineLimit(1).minimumScaleFactor(0.66)
                        Text(detalle).font(.system(size: 13, weight: .medium)).foregroundStyle(colores.secundario)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 13)).foregroundStyle(colores.tinta(tinta))
                        .padding(.trailing, 12)
                }
                .frame(minHeight: 79)
                .overlay(alignment: .leading) { colores.tinta(tinta).frame(width: 4.5).padding(.vertical, 12) }
                .marcoTicket(colores, radio: 12)
            }
            .buttonStyle(PulsacionTicket())
        } else if diseno == .arcade {
            let paleta = tema.paletaArcade
            let tinta: PaletaArcade.Tinta = [.naranja, .verde, .magenta, .cian][slot]
            Button(action: accion) {
                HStack(spacing: 14) {
                    IconoSalaArcade(icono: icono, tinta: tinta)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(titulo).font(FuenteArcade.pixel(15)).tracking(0.8).lineLimit(1).minimumScaleFactor(0.7)
                        Text(detalle).font(.system(size: 14, weight: .medium)).foregroundStyle(paleta.secundario)
                    }
                    Spacer(minLength: 4)
                    GlifoTerminal(sistema: "chevron.right", tamano: 16).foregroundStyle(paleta.tinta(tinta))
                        .accessibilityHidden(true)
                }
                .padding(16)
                .marcoArcade(paleta, paso: 5, doble: true, sombra: CGSize(width: 2, height: 4))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else if diseno == .diario {
            let paleta = tema.paletaDiario
            let tinta: PaletaDiario.Tinta = [.terracota, .esmeralda, .ciruela, .cobalto][slot]
            Button(action: accion) {
                HStack(spacing: 14) {
                    IconoSalaDiario(icono: icono, tinta: tinta)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(titulo).font(FuenteDiario.negrita.font(18))
                        Text(detalle).font(.system(size: 14, weight: .medium)).foregroundStyle(paleta.secundario)
                    }
                    Spacer(minLength: 4)
                    GlifoTerminal(sistema: "chevron.right", tamano: 16).foregroundStyle(paleta.acento(tinta))
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 16).padding(.top, 17).padding(.bottom, 15)
                .recorteDiario(paleta, tinta: tinta, radio: 8, banda: true, fondo: paleta.superficie)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            let colorRetro: Color = [paleta.naranja, paleta.menta, paleta.lavanda, Color(red: 0x5C/255, green: 0xB8/255, blue: 0xF6/255)][slot]
            let bloqueClasico = tema.estilo(BloqueTema.allCases[slot % BloqueTema.allCases.count])
            let colorClasico: Color = bloqueClasico.acento
            let colorHorizonte: Color = oscura
                ? [Color(red: 0xFF/255, green: 0xC7/255, blue: 0x5F/255), Color(red: 0x6E/255, green: 0xF0/255, blue: 0xC2/255), Color(red: 0xD2/255, green: 0xC4/255, blue: 0xFF/255), Color(red: 0x8E/255, green: 0xD0/255, blue: 0xFF/255)][slot]
                : [Color(red: 0xB4/255, green: 0x53/255, blue: 0x09/255), Color(red: 0x0F/255, green: 0x76/255, blue: 0x6E/255), Color(red: 0x5B/255, green: 0x3F/255, blue: 0xA8/255), Color(red: 0x1D/255, green: 0x4E/255, blue: 0xD8/255)][slot]
            let colorPlumon: Color = oscura
                ? [Color(red: 0xFB/255, green: 0x92/255, blue: 0x3C/255), plumon.verde, Color(red: 0xC0/255, green: 0x84/255, blue: 0xFC/255), plumon.azul][slot]
                : [Color(red: 0xEA/255, green: 0x58/255, blue: 0x0C/255), plumon.verde, Color(red: 0x7C/255, green: 0x3A/255, blue: 0xED/255), plumon.azul][slot]
            let colorTerminal: Color = [tema.paletaTerminal.oro, tema.paletaTerminal.verde, tema.paletaTerminal.purpura, tema.paletaTerminal.azul][slot]
            let tintaIcono = estiloRetro ? paleta.tinta : (diseno == .terminal ? colorTerminal : (estiloHorizonte ? colorHorizonte : (estiloPlumon ? colorPlumon : colorClasico)))
            let fondoIcono = diseno == .terminal ? tema.fondo : (estiloRetro ? colorRetro : (estiloPlumon ? plumon.fondo : (diseno == .clasico ? bloqueClasico.superficie : tintaIcono.opacity(oscura ? 0.22 : 0.14))))

            Button(action: accion) {
                HStack(spacing: 14) {
                    GlifoTerminal(sistema: icono, tamano: diseno == .terminal ? 20 : 22)
                        .frame(width: diseno == .terminal ? 42 : 46, height: diseno == .terminal ? 42 : 46)
                        .foregroundStyle(tintaIcono)
                        .background(fondoIcono, in: RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : 12))
                        .overlay {
                            if diseno == .terminal {
                                Rectangle().strokeBorder(colorTerminal, lineWidth: 1)
                            } else if estiloRetro {
                                RoundedRectangle(cornerRadius: 12).strokeBorder(paleta.tinta, lineWidth: 1.5)
                            } else if estiloPlumon {
                                PlumonCajaForma(semilla: semilla &+ 3, grosor: 2.5, radio: 12, irregularidad: 1.8)
                                    .fill(colorPlumon)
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
                                .foregroundStyle(colorTerminal)
                        } else {
                            Image(systemName: estiloRetro ? "arrow.up.right" : "chevron.right")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? colorHorizonte : (estiloPlumon ? colorPlumon : colorClasico.opacity(0.75))))
                        }
                    }
                    .accessibilityHidden(true)
                }
                .padding(.leading, diseno == .terminal || estiloHorizonte ? 19 : 16)
                .padding(.trailing, 16)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto)))
                .background {
                    if !estiloRetro {
                        RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : 18, style: .continuous)
                            .fill(estiloHorizonte ? horizonte.superficie : (estiloPlumon ? plumon.fondo : tema.superficie))
                    }
                }
                .overlay(alignment: .leading) {
                    if diseno == .terminal {
                        colorTerminal.frame(width: 3)
                    } else if estiloHorizonte {
                        colorHorizonte.frame(width: 3.5).padding(.vertical, 10)
                    }
                }
                .overlay {
                    if estiloPlumon {
                        PlumonMarcoSeccionForma(semilla: semilla, grosor: 3.4, radio: 18)
                            .fill(plumon.tinta)
                            .allowsHitTesting(false)
                    } else if !estiloRetro {
                        RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : 18)
                            .strokeBorder(diseno == .terminal ? tema.linea : (estiloHorizonte ? horizonte.borde : tema.linea.opacity(oscura ? 0.55 : 0.45)), lineWidth: 1)
                    }
                }
                .modifier(MarcoRetroCompetir(activo: estiloRetro))
            }
            .buttonStyle(PulsacionPlana())
        }
    }
}

private struct MarcoRetroCompetir: ViewModifier {
    let activo: Bool
    @ViewBuilder func body(content: Content) -> some View {
        if activo {
            content.cajaRetro(relieve: true, radio: 12, desplazamiento: 3.5, grosor: 1.6)
        } else {
            content
        }
    }
}

struct IconoSalaDiario: View {
    let icono: String
    var tinta: PaletaDiario.Tinta = .cobalto
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaDiario
        GlifoTerminal(sistema: icono, tamano: 22)
            .foregroundStyle(paleta.sobre(tinta))
            .frame(width: 46, height: 46)
            .background(paleta.acento(tinta), in: RoundedRectangle(cornerRadius: 8))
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
