import SwiftUI
import UIKit

enum TemaTemporalSala: Hashable {
    case claro, oscuro, sistema
    case personalizado(TemaApp)
}

struct AjustesSalaView: View {
    let codigo: String
    let diseno: DisenoApp
    @ObservedObject var modelo: SalasOnlineViewModel
    @Binding var temaSeleccionado: TemaTemporalSala?
    @Binding var mostrarScramble: Bool
    let salir: () -> Void

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @AppStorage("temaDelSistema") private var temaDelSistema = true
    @Environment(\.colorScheme) private var esquema
    @State private var mostrarSelectorTema = false
    @State private var codigoCopiado = false
    @ScaledMetric(relativeTo: .body) private var anchoMinimoApariencia: CGFloat = 270

    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }
    private var texto: Color { estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto)) }

    var body: some View {
        if diseno == .clasico {
            NavigationStack {
                ajustesNativos
                    .toolbar(.hidden, for: .navigationBar)
            }
        } else {
            ajustesTematicos
        }
    }

    private var ajustesNativos: some View {
        let colores = PaletaSalaClasica(tema: tema)
        return PantallaConCabeceraDesplazable {
            CabeceraNativaDesplazable(titulo: Text("Ajustes")) { EmptyView() }
        } contenido: {
            VStack(alignment: .leading, spacing: 14) {
                PanelSalaClasica("Apariencia", icono: "slider.horizontal.3") {
                    selectorTemaClasico
                }
                if modelo.esTorneo {
                    PanelSalaClasica("Reglas del torneo", icono: "list.bullet") {
                        let categoria = modelo.sala?.ronda?.categoria ?? "3x3"
                        LabeledContent("Categoría", value: categoria)
                        LabeledContent("Formato", value: FormatoCompetencia.para(categoria: categoria).rawValue)
                        if let torneo = modelo.sala?.ronda?.torneo {
                            LabeledContent("Rondas", value: "\(torneo.totalRondas)")
                        }
                        CederAnfitrionSalaView(modelo: modelo, diseno: diseno, mostrarError: true)
                    }
                } else {
                    PanelSalaClasica("Cronómetro", icono: "stopwatch") {
                        Toggle("Mostrar scramble", isOn: $mostrarScramble)
                            .accessibilityIdentifier("salas-ajustes-scramble")
                    }
                    PanelSalaClasica("Reglas de la sala", icono: "cube.transparent") {
                        if let categoria = modelo.sala?.categoria ?? modelo.sala?.ronda?.categoria {
                            Text("Categoría · \(categoria)")
                        } else {
                            Text("Categoría · Pendiente de confirmar")
                        }
                        Toggle("Inspección", isOn: Binding(
                            get: { modelo.inspeccionSiguiente ?? modelo.sala?.ronda?.inspeccion ?? false },
                            set: { modelo.inspeccionSiguiente = $0 }
                        ))
                        .disabled(modelo.sala?.esAnfitrion != true)
                        .accessibilityIdentifier("salas-ajustes-inspeccion")
                        Text("Los cambios se aplican en la siguiente ronda.")
                            .font(.caption)
                            .foregroundStyle(colores.secundario)
                        CederAnfitrionSalaView(modelo: modelo, diseno: diseno, mostrarError: true)
                    }
                }
                if modelo.jugadoresModeracion != nil {
                    GestionJugadoresSalaView(modelo: modelo, diseno: diseno)
                }
                PanelSalaClasica(modelo.esTorneo ? "Código del torneo" : "Invitar amigos",
                                 icono: modelo.esTorneo ? "number" : "person.crop.circle") {
                    if modelo.esTorneo {
                        LabeledContent {
                            Text(codigo).monospaced().textSelection(.enabled)
                        } label: { Text("Código de torneo") }
                    } else {
                        Text("Código de sala").foregroundStyle(colores.secundario)
                        Text(codigo).font(.title3.monospaced().bold()).textSelection(.enabled)
                    }
                    HStack(spacing: 8) {
                        Button {
                            UIPasteboard.general.string = codigo
                            codigoCopiado = true
                        } label: {
                            Label(codigoCopiado ? "Código copiado" : "Copiar código", systemImage: "doc.on.doc")
                                .lineLimit(1).minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity, minHeight: 42)
                                .background(colores.campo, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(colores.tintaAcento)
                        .accessibilityIdentifier("salas-ajustes-copiar")
                        ShareLink(item: invitacionSala(codigo: codigo)) {
                            Label("Compartir", systemImage: "square.and.arrow.up")
                                .lineLimit(1).minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity, minHeight: 42)
                                .background(colores.campo, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(colores.tintaAcento)
                        .accessibilityIdentifier("salas-ajustes-compartir")
                    }
                }
                if modelo.esTorneo, modelo.gestionAnfitrion, modelo.sala?.esAnfitrion == true {
                    GrupoAccionesSalaClasica {
                        CerrarSalaControl(modelo: modelo, diseno: diseno, mostrarError: false)
                        botonSalirClasico(anchoCompleto: false)
                    }
                    if let error = modelo.errorCierreSala {
                        Text(error).font(.footnote).foregroundStyle(PaletaSalaClasica(tema: tema).peligro)
                    }
                } else {
                    CerrarSalaControl(modelo: modelo, diseno: diseno)
                    botonSalirClasico(anchoCompleto: true)
                }
            }
            .padding(16)
            .frame(maxWidth: 590)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
        .fondoSalaClasica(tema)
    }

    private func botonSalirClasico(anchoCompleto: Bool) -> some View {
        let peligro = PaletaSalaClasica(tema: tema).peligro
        return Button(role: .destructive, action: salir) {
            Label("Salir de la sala", systemImage: "rectangle.portrait.and.arrow.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(peligro)
                .frame(maxWidth: anchoCompleto ? .infinity : nil, minHeight: 44)
                .padding(.horizontal, 14)
                .background(peligro.opacity(tema.colorScheme == .dark ? 0.22 : 0.12), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("salas-ajustes-salir")
    }

    private var paletaClasicaSeleccionada: TemaApp? {
        switch temaSeleccionado {
        case nil: temaDelSistema ? nil : tema
        case .sistema: nil
        case .claro: .claro
        case .oscuro: .oscuro
        case .personalizado(let opcion): opcion
        }
    }

    private var selectorTemaClasico: some View {
        let nombre = paletaClasicaSeleccionada.map { Text($0.nombre) } ?? Text("Sistema")
        return Button {
            mostrarSelectorTema = true
        } label: {
            HStack(spacing: 8) {
                Text("Tema de la sala")
                    .foregroundStyle(tema.texto)
                    .frame(maxWidth: .infinity, alignment: .leading)
                nombre
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(PaletaSalaClasica(tema: tema).tintaAcento)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Tema de la sala")
        .accessibilityValue(nombre)
        .accessibilityIdentifier("salas-ajustes-selector-tema")
        .sheet(isPresented: $mostrarSelectorTema) {
            TemaSelectorView(seleccionSala: Binding(
                get: { paletaClasicaSeleccionada },
                set: { temaSeleccionado = $0.map(TemaTemporalSala.personalizado) ?? .sistema }
            ))
        }
    }

    private var arte = PaletaTorneoOnline()

    private var ajustesTematicos: some View {
        let diario = tema.paletaDiario
        return PantallaConCabeceraDesplazable {
            cabeceraAjustes
        } contenido: {
            VStack(alignment: .leading, spacing: 16) {
                seccionAjustes("Apariencia", icono: "slider.horizontal.3") {
                    Text("Tema de la sala")
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 6) { opcionesApariencia }
                            .frame(minWidth: anchoMinimoApariencia)
                        VStack(alignment: .leading, spacing: 6) { opcionesApariencia }
                    }

                }

                if !modelo.esTorneo {
                    seccionAjustes("Cronómetro", icono: "stopwatch") {
                        Toggle("Mostrar scramble", isOn: $mostrarScramble)
                            .toggleStyle(EstiloInterruptorSala(terminal: diseno == .terminal ? tema.paletaTerminal : nil, diario: diseno == .diario ? diario : nil, arcade: diseno == .arcade ? tema.paletaArcade : nil, plano: diseno == .plano, ticket: diseno == .ticket, plumon: estiloPlumon, retro: estiloRetro))
                            .accessibilityIdentifier("salas-ajustes-scramble")
                    }
                }

                seccionAjustes(modelo.esTorneo ? "Reglas del torneo" : "Reglas de la sala",
                              icono: modelo.esTorneo ? "list.bullet" : "cube.transparent") {
                    if modelo.esTorneo {
                        let categoria = modelo.sala?.ronda?.categoria ?? "3x3"
                        if diseno.arteTorneoOnline {
                            DatoTematicoTorneo(titulo: "Categoría", color: arte.lima) { Text(categoria) }
                            DatoTematicoTorneo(titulo: "Formato", color: arte.lavanda) {
                                Text(FormatoCompetencia.para(categoria: categoria).rawValue)
                            }
                            if let torneo = modelo.sala?.ronda?.torneo {
                                DatoTematicoTorneo(titulo: "Rondas", color: arte.menta) { Text("\(torneo.totalRondas)") }
                            }
                        } else {
                            LabeledContent("Categoría", value: categoria)
                            LabeledContent("Formato", value: FormatoCompetencia.para(categoria: categoria).rawValue)
                            if let torneo = modelo.sala?.ronda?.torneo {
                                LabeledContent("Rondas", value: "\(torneo.totalRondas)")
                            }
                        }
                    } else {
                        if let categoria = modelo.sala?.categoria ?? modelo.sala?.ronda?.categoria {
                            Text("Categoría · \(categoria)")
                        } else {
                            Text("Categoría · Pendiente de confirmar")
                        }
                        HStack(spacing: 10) {
                            Text("Inspección").foregroundStyle(texto)
                            Spacer(minLength: 8)
                            Toggle(isOn: Binding(
                                get: { modelo.inspeccionSiguiente ?? modelo.sala?.ronda?.inspeccion ?? false },
                                set: { modelo.inspeccionSiguiente = $0 }
                            )) { EmptyView() }
                            .disabled(modelo.sala?.esAnfitrion != true)
                            .toggleStyle(EstiloInterruptorSala(terminal: diseno == .terminal ? tema.paletaTerminal : nil, diario: diseno == .diario ? diario : nil, arcade: diseno == .arcade ? tema.paletaArcade : nil, plano: diseno == .plano, ticket: diseno == .ticket, plumon: estiloPlumon, retro: estiloRetro))
                            .accessibilityLabel("Inspección")
                            .accessibilityIdentifier("salas-ajustes-inspeccion")
                        }
                        Text("Los cambios se aplican en la siguiente ronda.")
                            .font(diseno == .terminal ? TerminalFuente.media.font(12) : .caption)
                            .foregroundStyle(texto.opacity(0.72))
                    }
                    CederAnfitrionSalaView(modelo: modelo, diseno: diseno, mostrarError: true)
                }

                if modelo.jugadoresModeracion != nil {
                    GestionJugadoresSalaView(modelo: modelo, diseno: diseno)
                }

                seccionAjustes(modelo.esTorneo ? "Código del torneo" : "Invitar amigos",
                              icono: modelo.esTorneo ? "number" : "person.crop.circle") {
                    if modelo.esTorneo && diseno.arteTorneoOnline {
                        DatoTematicoTorneo(titulo: "Código de torneo", color: arte.amarillo, monoespaciado: true) {
                            Text(codigo).textSelection(.enabled)
                        }
                    } else if modelo.esTorneo {
                        LabeledContent {
                            Text(codigo).monospaced().textSelection(.enabled)
                        } label: {
                            Text("Código de torneo")
                        }
                    } else {
                        Text("Código de sala").foregroundStyle(texto.opacity(0.72))
                        Text(codigo)
                            .font(diseno == .diario ? FuenteDiario.negrita.font(22) : diseno == .arcade ? .system(size: 21, weight: .bold, design: .monospaced) : TerminalFuente.negrita.font(22))
                            .textSelection(.enabled)
                    }
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { accionesInvitacion }
                            .frame(minWidth: anchoMinimoApariencia)
                        VStack(alignment: .leading, spacing: 8) { accionesInvitacion }
                    }
                }

                if modelo.esTorneo, modelo.gestionAnfitrion, modelo.sala?.esAnfitrion == true {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { accionesSalidaTematica }
                            .frame(minWidth: anchoMinimoApariencia)
                        VStack(alignment: .leading, spacing: 8) { accionesSalidaTematica }
                    }
                    if let error = modelo.errorCierreSala {
                        Text(error).font(.footnote).foregroundStyle(estiloRetro ? paleta.coral : .red)
                    }
                } else {
                    CerrarSalaControl(modelo: modelo, diseno: diseno)
                    botonSalirTematico
                }
            }
            .padding(16)
            .frame(maxWidth: 650)
            .frame(maxWidth: .infinity)
            .font(diseno == .terminal ? TerminalFuente.media.font(16) : .system(size: 16))
        }
        .scrollIndicators(.hidden)
        .foregroundStyle(texto)
        .tint(estiloRetro ? arte.lima : estiloHorizonte ? horizonte.acento : tema.acento)
    }

    @ViewBuilder
    private var accionesSalidaTematica: some View {
        CerrarSalaControl(modelo: modelo, diseno: diseno, mostrarError: false)
        botonSalirTematico
    }

    private var botonSalirTematico: some View {
        let boton = Button(role: .destructive, action: salir) {
            Text("Salir de la sala").frame(maxWidth: .infinity)
        }
        return Group {
            if modelo.esTorneo && diseno.accionIlustradaTorneo {
                boton.buttonStyle(BotonAccionTematicoTorneo(diseno: diseno, color: arte.coral))
            } else {
                controlAjustes(boton, peligro: true)
            }
        }
        .accessibilityIdentifier("salas-ajustes-salir")
    }

    @ViewBuilder
    private var cabeceraAjustes: some View {
        switch diseno {
        case .plano: CabeceraPlano(titulo: "Ajustes") {}
        case .ticket: CabeceraTicket(titulo: "Ajustes") {}.background(tema.paletaTicket.fondo)
        case .arcade: CabeceraArcade(titulo: "Ajustes") {}.background(tema.paletaArcade.fondo)
        case .diario:
            CabeceraDiario(titulo: "Ajustes") {}.padding(.horizontal, 16).background(tema.paletaDiario.fondo)
        case .terminal: PestanaTerminal(titulo: Text("Ajustes")) {}.background(tema.fondo)
        default:
            Text("Ajustes")
                .foregroundStyle(texto)
                .font(estiloPlumon ? PlumonTipografia.titulo(.title2, peso: .bold) : estiloHorizonte ? .system(size: 24, weight: .bold, design: .serif) : .system(size: 24, weight: .bold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(estiloRetro ? paleta.fondo : estiloPlumon ? plumon.fondo : estiloHorizonte ? .clear : tema.fondo)
                .accessibilityAddTraits(.isHeader)
        }
    }

    @ViewBuilder
    private func seccionAjustes<Contenido: View>(_ titulo: LocalizedStringKey, icono: String,
                                                   @ViewBuilder contenido: @escaping () -> Contenido) -> some View {
        if diseno.arteTorneoOnline && modelo.esTorneo {
            PanelTorneoOnline(titulo, icono: icono, diseno: diseno,
                              acentoTematico: icono == "number" ? arte.menta : icono == "checklist" ? arte.amarillo : arte.lavanda,
                              contenido: contenido)
        } else {
            let acento: AcentoSalaAmigos = switch icono {
            case "stopwatch": .azul
            case "cube.transparent": .oro
            case "person.crop.circle", "person.2": .menta
            default: .lavanda
            }
            let esRetroOscuro = estiloRetro && esquema == .dark && !modelo.esTorneo
            let relleno = modelo.esTorneo ? nil : acento.relleno(diseno, oscuro: esquema == .dark)
            let pillRetro: Color = switch icono {
            case "stopwatch": paleta.lima
            case "cube.transparent": paleta.amarillo
            case "person.crop.circle", "person.2": paleta.menta
            default: paleta.lavanda
            }
            VStack(alignment: .leading, spacing: 10) {
                if esRetroOscuro {
                    HStack(spacing: 6) {
                        Image(systemName: icono).font(.system(size: 13, weight: .bold))
                            .foregroundStyle(paleta.tinta)
                            .accessibilityHidden(true)
                        Text(titulo)
                            .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                            .textCase(.uppercase)
                            .foregroundStyle(paleta.tinta)
                            .accessibilityAddTraits(.isHeader)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(pillRetro, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(paleta.tinta.opacity(0.28), lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                } else {
                    HStack(spacing: 10) {
                        Image(systemName: icono).font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(estiloRetro ? paleta.texto : estiloPlumon ? plumon.azul : estiloHorizonte ? horizonte.acento : tema.acento)
                            .accessibilityHidden(true)
                        Text(titulo)
                            .font(fuenteTituloAjuste)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
                contenido()
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                let oscuro = esquema == .dark
                let bordeOsc = oscuro && !modelo.esTorneo ? acento.bordeOscuro(diseno) : nil
                switch diseno {
                case .terminal:
                    Color.clear.panelTerminal(tema.paletaTerminal, fondo: relleno)
                        .overlay { if let b = bordeOsc { Rectangle().strokeBorder(b.opacity(0.60), lineWidth: 1).allowsHitTesting(false) } }
                case .diario:
                    if let b = bordeOsc {
                        RoundedRectangle(cornerRadius: 8).fill(relleno ?? tema.paletaDiario.superficie)
                            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(b.opacity(0.72), lineWidth: 1.4).allowsHitTesting(false) }
                    } else {
                        Color.clear.recorteDiario(tema.paletaDiario, radio: 8, fondo: relleno)
                    }
                case .arcade:
                    Color.clear.marcoArcade(tema.paletaArcade, fondo: relleno, borde: bordeOsc,
                                            paso: 5, doble: true, sombra: CGSize(width: 2, height: 4))
                case .ticket:
                    if let b = bordeOsc {
                        Color.clear.marcoTicket(tema.paletaTicket, corte: .lateral(0.5),
                                                fondo: relleno ?? tema.paletaTicket.superficie,
                                                borde: b.opacity(0.72), radio: 14)
                    } else {
                        Color.clear.panelDiarioOArcade(tema, fondo: relleno)
                    }
                case .plano:
                    if let b = bordeOsc {
                        Color.clear.placaPlano(tema.paletaPlano, fondo: relleno ?? tema.paletaPlano.superficie,
                                               borde: b.opacity(0.78), corte: 7)
                    } else {
                        Color.clear.panelDiarioOArcade(tema, fondo: relleno)
                    }
                default: Color.clear.tarjetaAjustesSala(diseno: diseno, relleno: relleno, acento: modelo.esTorneo ? nil : acento)
                }
            }
            .padding(.trailing, estiloRetro && esquema == .dark && !modelo.esTorneo ? 4 : 0)
            .padding(.bottom, estiloRetro && esquema == .dark && !modelo.esTorneo ? 4 : 0)
        }
    }

    private var fuenteTituloAjuste: Font {
        switch diseno {
        case .terminal: TerminalFuente.negrita.font(19)
        case .arcade: FuenteArcade.pixel(14)
        case .diario: FuenteDiario.negrita.font(19)
        case .plano: FuentePlano.titulo(19)
        case .ticket: FuenteTicket.titulo(20)
        case .plumon: PlumonTipografia.titulo(.headline, peso: .bold)
        case .horizonte: HorizonteTipografia.titulo(.headline, peso: .bold)
        default: .system(size: 19, weight: .bold)
        }
    }

    @ViewBuilder
    private var opcionesApariencia: some View {
        opcionApariencia(.claro, titulo: "Claro", id: "salas-ajustes-tema-claro")
        opcionApariencia(.oscuro, titulo: "Oscuro", id: "salas-ajustes-tema-oscuro")
        opcionApariencia(.sistema, titulo: "Sistema", id: "salas-ajustes-tema-sistema")
    }

    @ViewBuilder
    private var accionesInvitacion: some View {
        let esRetroOscuro = estiloRetro && esquema == .dark && !modelo.esTorneo
        controlAjustes(Button {
            UIPasteboard.general.string = codigo
            codigoCopiado = true
        } label: {
            Text(codigoCopiado ? "Código copiado" : "Copiar código").frame(maxWidth: .infinity)
        }, acento: .menta, rellenoRetro: esRetroOscuro ? paleta.menta : nil)
        .accessibilityIdentifier("salas-ajustes-copiar")
        controlAjustes(ShareLink(item: invitacionSala(codigo: codigo)) { Text("Compartir").frame(maxWidth: .infinity) },
                       acento: esRetroOscuro ? .lavanda : .menta)
            .accessibilityIdentifier("salas-ajustes-compartir")
    }

    private func opcionApariencia(_ opcion: TemaTemporalSala, titulo: LocalizedStringKey, id: String) -> some View {
        let seleccionada = (temaSeleccionado ?? (esquema == .dark ? .oscuro : .claro)) == opcion
        return controlAjustes(Button { temaSeleccionado = opcion } label: {
            Text(titulo)
                .frame(maxWidth: .infinity)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }, seleccionado: seleccionada, acento: seleccionada ? (opcion == .claro ? .oro : opcion == .oscuro ? .lavanda : .azul) : nil)
        .accessibilityAddTraits(seleccionada ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    @ViewBuilder
    private func controlAjustes<Control: View>(_ control: Control, seleccionado: Bool = false, peligro: Bool = false,
                                               acento: AcentoSalaAmigos? = nil, rellenoRetro: Color? = nil) -> some View {
        let rol: AcentoSalaAmigos? = peligro ? .coral : acento
        let relleno = modelo.esTorneo ? nil : (rellenoRetro ?? rol?.relleno(diseno, oscuro: tema.colorScheme == .dark, destacado: true))
        switch diseno {
        case _ where diseno.usaAcentosAmigosPropios && relleno != nil:
            control.buttonStyle(BotonAccionTematicoTorneo(diseno: diseno, color: relleno ?? tema.superficie, amigos: true))
        case .arcade: control.buttonStyle(BotonArcade(tinta: peligro ? .rojo : seleccionado ? .amarillo : .cian, relleno: seleccionado, salidaSala: peligro))
        case .plano: control.buttonStyle(AccionSalaPlano(destacado: seleccionado, destructiva: peligro))
        case .ticket: control.buttonStyle(BotonTicket(tinta: peligro || seleccionado ? .coral : .indigo, relleno: seleccionado))
        case .diario: control.buttonStyle(BotonDiario(tinta: peligro || seleccionado ? .bermellon : nil, relleno: seleccionado, papelNeutro: peligro))
        case .terminal:
            control.font(TerminalFuente.media.font(13))
                .padding(.horizontal, 9).frame(minHeight: 44)
                .foregroundStyle(peligro ? tema.paletaTerminal.rojo : seleccionado ? tema.textoSobreAcento : tema.texto)
                .background(seleccionado ? tema.acento : tema.superficie)
                .overlay { Rectangle().strokeBorder(tema.linea, lineWidth: 1) }
                .buttonStyle(.plain)
        case .retro: control.buttonStyle(BotonRetro(relleno: relleno ?? (peligro ? paleta.coral : seleccionado ? paleta.naranja : nil)))
        case .horizonte: control.buttonStyle(BotonHorizonte(estilo: peligro ? .destructivo : seleccionado ? .primario : .secundario,
                                                                 rellenoSala: relleno, tintaSala: relleno == nil ? nil : rol?.tinta,
                                                                 fondoSolido: modelo.esTorneo))
        case .plumon:
            control.buttonStyle(BotonPlumon(color: peligro ? plumon.rojo : seleccionado ? plumon.azul : plumon.tinta, semilla: 1905))
        case .clasico: control.buttonSalaNativo(destacado: seleccionado)
        }
    }

}

private struct GestionJugadoresSalaView: View {
    @ObservedObject var modelo: SalasOnlineViewModel
    let diseno: DisenoApp
    @Environment(\.temaApp) private var tema
    @State private var abierta = false
    @State private var jugadorID: String?
    @State private var accion: AccionModeracionSala?
    @State private var borrarEstadisticas = false

    var body: some View {
        BotonDialogoSala(diseno: diseno, texto: Text("Gestionar jugadores"),
                        acentoAmigos: diseno.usaAcentosAmigosPropios ? .lavanda : .azul) {
            volverALista()
            abierta = true
        }
        .disabled(modelo.desconectada || modelo.conectando)
        .accessibilityIdentifier("salas-gestionar-jugadores")
        .fullScreenCover(isPresented: $abierta) {
            PanelDialogoSala(diseno: diseno, titulo: tituloPanel, cancelar: cerrar) {
                if let jugador = modelo.jugadoresModeracion?.first(where: { $0.id == jugadorID }) {
                    Text(modelo.nombreVisible(jugador.name, id: jugador.id)).font(.headline)
                    if let accion {
                        confirmacion(jugador, accion: accion)
                    } else {
                        acciones(jugador)
                    }
                } else {
                    lista
                }
                if let error = modelo.error {
                    Text(error).font(.footnote).foregroundStyle(diseno == .clasico ? PaletaSalaClasica(tema: tema).peligro : .red)
                }
                if modelo.moderando { ProgressView().frame(maxWidth: .infinity) }
            }
            .disabled(modelo.moderando)
            .interactiveDismissDisabled(modelo.moderando)
            .presentationBackground(.clear)
            .onChange(of: modelo.jugadoresModeracion == nil) { _, sinPermiso in
                if sinPermiso { abierta = false }
            }
        }
    }

    private var tituloPanel: Text {
        switch accion {
        case .expulsar: Text("Expulsar de la sala")
        case .borrar: Text("Borrar estadísticas")
        case .readmitir: Text("Readmitir jugador")
        case nil: Text("Gestionar jugadores")
        }
    }

    private var lista: some View {
        Group {
            if let jugadores = modelo.jugadoresModeracion, !jugadores.isEmpty {
                ForEach(jugadores) { jugador in
                    let estado: LocalizedStringKey = jugador.removed ? "Expulsado" : jugador.connected ? "Conectado" : "Desconectado"
                    let nombre = modelo.nombreVisible(jugador.name, id: jugador.id)
                    BotonDialogoSala(diseno: diseno, texto: Text("\(nombre) · \(Text(estado))")) {
                        jugadorID = jugador.id
                    }
                }
            } else {
                Text("No hay jugadores para gestionar.")
            }
            BotonDialogoSala(diseno: diseno, texto: Text("Cerrar"), accion: cerrar)
        }
    }

    private func acciones(_ jugador: JugadorModeracionSala) -> some View {
        Group {
            if jugador.removed {
                BotonDialogoSala(diseno: diseno, texto: Text("Readmitir jugador")) { accion = .readmitir }
            } else {
                BotonDialogoSala(diseno: diseno, texto: Text("Expulsar de la sala"), destructiva: true) {
                    borrarEstadisticas = false
                    accion = .expulsar
                }
            }
            if jugador.hasStats {
                BotonDialogoSala(diseno: diseno, texto: Text("Borrar estadísticas"), destructiva: true) { accion = .borrar }
            }
            BotonDialogoSala(diseno: diseno, texto: Text("Volver"), accion: volverALista)
        }
    }

    private func confirmacion(_ jugador: JugadorModeracionSala, accion: AccionModeracionSala) -> some View {
        Group {
            switch accion {
            case .expulsar:
                Text("El jugador solo podrá volver si lo readmites.")
                Toggle("Borrar también sus estadísticas de esta sala", isOn: $borrarEstadisticas)
                    .toggleStyle(EstiloInterruptorSala(
                        terminal: diseno == .terminal ? tema.paletaTerminal : nil,
                        diario: diseno == .diario ? tema.paletaDiario : nil,
                        arcade: diseno == .arcade ? tema.paletaArcade : nil,
                        plano: diseno == .plano, ticket: diseno == .ticket,
                        plumon: diseno == .plumon, retro: diseno == .retro
                    ))
                    .tint(diseno == .clasico ? tema.acento : nil)
            case .borrar:
                Text("Se borrarán sus tiempos, su media y sus puntos de esta sala. Sus tiempos personales se conservarán.")
            case .readmitir:
                Text("El jugador podrá volver a entrar con el código de la sala.")
            }
            if accion == .expulsar && borrarEstadisticas {
                Text("Se borrarán sus tiempos, su media y sus puntos de esta sala. Sus tiempos personales se conservarán.")
            }
            BotonDialogoSala(diseno: diseno, texto: Text("Confirmar"), destructiva: accion != .readmitir) {
                Task {
                    if await modelo.moderar(jugador, accion: accion, borrarEstadisticas: borrarEstadisticas) { volverALista() }
                }
            }
            BotonDialogoSala(diseno: diseno, texto: Text("Cancelar")) { self.accion = nil }
        }
    }

    private func volverALista() {
        jugadorID = nil
        accion = nil
        borrarEstadisticas = false
        modelo.limpiarError()
    }

    private func cerrar() {
        if !modelo.moderando { abierta = false }
    }
}

private extension View {
    func tarjetaAjustesSala(diseno: DisenoApp, semilla: Int = 1901, relleno: Color? = nil, acento: AcentoSalaAmigos? = nil) -> some View {
        modifier(TarjetaAjustesSala(diseno: diseno, semilla: semilla, relleno: relleno, acento: acento))
    }
}

private struct TarjetaAjustesSala: ViewModifier {
    let diseno: DisenoApp
    let semilla: Int
    let relleno: Color?
    let acento: AcentoSalaAmigos?
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    func body(content: Content) -> some View {
        let retro = diseno == .retro
        let esHorizonte = diseno == .horizonte
        let esPlumon = diseno == .plumon
        let oscuro = tema.colorScheme == .dark || (retro && paleta.oscura) || (esHorizonte && horizonte.oscura) || (esPlumon && plumon.oscura)
        let bordeOsc = oscuro && !retro ? acento?.bordeOscuro(diseno) : nil
        let sombraRetro = paleta.sombra
        let desplazamientoRetro: CGFloat = 3
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: retro ? 12 : (esPlumon ? 18 : 20), style: .continuous)
                    .fill(relleno ?? (retro ? paleta.papel : (esHorizonte ? horizonte.superficie : (esPlumon ? plumon.fondo : tema.superficie))))
                    .shadow(color: retro ? sombraRetro : ((esHorizonte || esPlumon) ? .clear : tema.linea.opacity(0.08)),
                            radius: retro ? 0 : 8, x: retro ? desplazamientoRetro : 0, y: retro ? desplazamientoRetro : 4)
            }
            .overlay {
                if esPlumon {
                    PlumonMarcoSeccionForma(semilla: semilla, grosor: 3.4, radio: 18)
                        .fill(bordeOsc ?? plumon.tinta)
                        .allowsHitTesting(false)
                } else {
                    RoundedRectangle(cornerRadius: retro ? 12 : 20)
                        .strokeBorder(
                            bordeOsc.map { esHorizonte ? $0.opacity(0.55) : $0 }
                                ?? (retro ? paleta.linea : (esHorizonte ? horizonte.borde : tema.linea.opacity(0.3))),
                            lineWidth: retro ? 1.6 : 1
                        )
                }
            }
    }
}

private struct EstiloInterruptorSala: ToggleStyle {
    let terminal: PaletaTerminal?
    let diario: PaletaDiario?
    let arcade: PaletaArcade?
    var plano = false
    var ticket = false
    var plumon = false
    var retro = false

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if let terminal {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(InterruptorTerminal(paleta: terminal))
        } else if plano {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(InterruptorPlano())
        } else if ticket {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(InterruptorTicket())
        } else if let arcade {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(InterruptorArcade(paleta: arcade))
        } else if retro {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(InterruptorRetro(pomoCircular: true))
        } else if plumon {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(InterruptorPlumon())
        } else if let diario {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(InterruptorDiario(paleta: diario, tinta: .esmeralda, rectangular: true))
        } else {
            Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(.switch)
        }
    }
}

struct ConfirmacionSalidaSalaTematica: View {
    let diseno: DisenoApp
    let resultadoPendiente: Bool
    let cancelar: () -> Void
    let confirmar: () -> Void

    var body: some View {
        PanelDialogoSala(diseno: diseno, titulo: Text("¿Salir de la sala?"), cancelar: cancelar) {
            Text(resultadoPendiente ? "Tu tiempo seguirá pendiente para cuando vuelvas a esta sala." : "Saldrás de esta sala.")
                .font(.subheadline)
            AccionesDialogoSala(diseno: diseno, botonCancelar: "Quedarme", botonConfirmar: "Salir",
                               cancelar: cancelar, confirmar: confirmar)
        }
    }
}

struct CerrarSalaControl: View {
    @ObservedObject var modelo: SalasOnlineViewModel
    let diseno: DisenoApp
    var mostrarError = true
    var anchoCompleto = false
    var neutroAmigos = false
    @State private var confirmar = false
    private var arte = PaletaTorneoOnline()
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    var body: some View {
        if modelo.gestionAnfitrion, modelo.sala?.esAnfitrion == true {
            VStack(alignment: .leading, spacing: 6) {
                if diseno == .clasico {
                    Button(role: .destructive) { confirmar = true } label: {
                        Group {
                            if modelo.esTorneo || !anchoCompleto {
                                Label("Cerrar sala", systemImage: "xmark.circle")
                            } else {
                                Text("Cerrar sala")
                            }
                        }
                        .frame(maxWidth: anchoCompleto ? .infinity : nil, minHeight: anchoCompleto ? 22 : nil)
                    }
                    .buttonSalaNativo(peligro: true)
                } else if neutroAmigos {
                    botonPeligroContorneadoSala(titulo: "Cerrar sala", diseno: diseno, tema: tema,
                                                paleta: paleta, horizonte: horizonte, plumon: plumon,
                                                solidoRetroOscuro: true) {
                        confirmar = true
                    }
                } else if modelo.esTorneo && diseno.accionIlustradaTorneo {
                    let esArcade = diseno == .arcade
                    let oscura = tema.colorScheme == .dark
                    Button { confirmar = true } label: {
                        Label("Cerrar sala", systemImage: "xmark.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(BotonAccionTematicoTorneo(
                        diseno: diseno,
                        color: esArcade ? (oscura ? Color(red: 0x8C/255, green: 0x1D/255, blue: 0x2E/255) : tema.paletaArcade.tinta(.rojo)) : arte.coral,
                        textoExplicito: esArcade ? .white : (oscura ? arte.tintaSobre(arte.coral) : nil),
                        bordeExplicito: esArcade && oscura ? Color(red: 0xFF/255, green: 0x4D/255, blue: 0x62/255) : nil,
                        unaLinea: true
                    ))
                } else if modelo.esTorneo && diseno == .retro {
                    let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
                    if paleta.oscura {
                        Button { confirmar = true } label: {
                            Label("Cerrar sala", systemImage: "xmark.circle")
                                .font(.system(.subheadline, design: .monospaced, weight: .bold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.76)
                                .foregroundStyle(arte.tintaSobre(arte.coral))
                                .padding(.horizontal, 9)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(arte.coral, in: forma)
                                .background { forma.fill(paleta.sombra).offset(x: 3, y: 4) }
                                .overlay { forma.strokeBorder(paleta.tinta.opacity(0.28), lineWidth: 1.2) }
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button { confirmar = true } label: {
                            Label("Cerrar sala", systemImage: "xmark.circle")
                                .lineLimit(1)
                                .minimumScaleFactor(0.76)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(BotonRetro(relleno: paleta.coral, margenHorizontal: 9))
                    }
                } else {
                    BotonDialogoSala(diseno: diseno, texto: Text("Cerrar sala"), destructiva: true) { confirmar = true }
                }
                if mostrarError, let error = modelo.errorCierreSala { Text(error).font(.footnote).foregroundStyle(diseno == .clasico ? PaletaSalaClasica(tema: tema).peligro : Color.red) }
            }
            .disabled(modelo.cerrandoSala || !modelo.conexionConfirmada)
            .accessibilityIdentifier("salas-cerrar")
            .alert("¿Cerrar la sala para todos?", isPresented: Binding(
                get: { diseno == .clasico && confirmar }, set: { confirmar = $0 }
            )) {
                Button("Cancelar", role: .cancel) {}
                Button("Cerrar sala", role: .destructive, action: cerrar)
            } message: {
                Text("Se desconectará a todos y se borrarán los datos de esta sala.")
            }
            .fullScreenCover(isPresented: Binding(
                get: { diseno != .clasico && confirmar }, set: { confirmar = $0 }
            )) {
                PanelDialogoSala(diseno: diseno, titulo: Text("¿Cerrar la sala para todos?"), cancelar: { confirmar = false }) {
                    Text("Se desconectará a todos y se borrarán los datos de esta sala.").font(.subheadline)
                    AccionesDialogoSala(diseno: diseno, botonCancelar: "Cancelar", botonConfirmar: "Cerrar sala",
                                       cancelar: { confirmar = false }, confirmar: cerrar)
                }
                .presentationBackground(.clear)
            }
        }
    }

    private func cerrar() {
        confirmar = false
        Task { await modelo.cerrarSala() }
    }
}

struct PanelDialogoSala<Contenido: View>: View {
    let diseno: DisenoApp
    let titulo: Text
    let cancelar: () -> Void
    @ViewBuilder let contenido: () -> Contenido

    @Environment(\.temaApp) private var tema
    @Environment(\.plumon) private var plumon
    @Environment(\.horizonte) private var horizonte
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var visible = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.32).ignoresSafeArea().onTapGesture(perform: cancelar)
                .accessibilityHidden(true)
            ViewThatFits(in: .vertical) {
                cuerpo
                ScrollView { cuerpo }.scrollBounceBehavior(.basedOnSize)
            }
            .frame(maxWidth: 342)
            .background { superficie }
            .padding(24)
            .foregroundStyle(diseno == .plumon ? plumon.tinta : tema.texto)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, cancelar)
        }
        .opacity(visible || reducirMovimiento ? 1 : 0)
        .onAppear { withAnimation(reducirMovimiento ? nil : .easeOut(duration: 0.20)) { visible = true } }
    }

    private var cuerpo: some View {
        VStack(alignment: .leading, spacing: 14) {
            titulo.font(fuenteTitulo)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            contenido()
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var fuenteTitulo: Font {
        switch diseno {
        case .terminal: TerminalFuente.negrita.font(22)
        case .arcade: FuenteArcade.pixel(15)
        case .plano: FuentePlano.titulo(21)
        case .ticket: FuenteTicket.titulo(24)
        case .diario: FuenteDiario.negrita.font(23)
        case .plumon: PlumonTipografia.titulo(.title2, peso: .bold)
        default: .title3.bold()
        }
    }

    @ViewBuilder
    private var superficie: some View {
        switch diseno {
        case .arcade:
            Color.clear.marcoArcade(tema.paletaArcade, paso: 5, doble: true, sombra: CGSize(width: 3, height: 4))
        case .plano:
            Color.clear.placaPlano(tema.paletaPlano, corte: 9)
        case .ticket:
            Color.clear.marcoTicket(tema.paletaTicket, corte: .recibo(doble: true), radio: 14)
        case .diario:
            Color.clear.recorteDiario(tema.paletaDiario, radio: 8, doble: true)
        case .plumon:
            RoundedRectangle(cornerRadius: 16)
                .fill(plumon.fondo)
                .marcoPlumon(color: plumon.tinta, semilla: 1945, grosor: 3.4, radio: 16)
        case .terminal:
            Color.clear.panelTerminal(tema.paletaTerminal)
        case .retro:
            Color.clear.cajaRetro(radio: 16)
        case .horizonte:
            RoundedRectangle(cornerRadius: 16).fill(horizonte.superficie)
                .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(horizonte.borde) }
        case .clasico:
            Color.clear.superficieSalaClasica(tema, radio: 24)
        }
    }
}

struct AccionesDialogoSala: View {
    let diseno: DisenoApp
    let botonCancelar: LocalizedStringKey
    let botonConfirmar: LocalizedStringKey
    let cancelar: () -> Void
    let confirmar: () -> Void
    @ScaledMetric(relativeTo: .body) private var anchoAcciones: CGFloat = 244

    var body: some View {
        let esperar = BotonDialogoSala(diseno: diseno, texto: Text(botonCancelar), accion: cancelar)
        let cerrar = BotonDialogoSala(diseno: diseno, texto: Text(botonConfirmar), destructiva: true, accion: confirmar)
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { esperar; cerrar }.frame(minWidth: anchoAcciones)
            VStack(spacing: 10) { esperar; cerrar }
        }
    }
}

struct BotonDialogoSala: View {
    let diseno: DisenoApp
    let texto: Text
    var destructiva = false
    var acentoAmigos: AcentoSalaAmigos = .azul
    let accion: () -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.plumon) private var plumon

    @Environment(\.coloresAmigos) private var coloresAmigos

    var body: some View {
        let acento: AcentoSalaAmigos = destructiva ? .coral : acentoAmigos
        let relleno = coloresAmigos ? acento.relleno(diseno, oscuro: tema.colorScheme == .dark, destacado: true) : nil
        let boton = Button(role: destructiva ? .destructive : nil, action: accion) {
            texto
                .font(fuente)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 46)
                .contentShape(Rectangle())
        }
        switch diseno {
        case _ where diseno.usaAcentosAmigosPropios && relleno != nil:
            boton.buttonStyle(BotonAccionTematicoTorneo(diseno: diseno, color: relleno ?? tema.superficie, amigos: true))
        case .arcade:
            boton.buttonStyle(BotonArcade(tinta: .rojo, relleno: destructiva))
        case .plano:
            boton.buttonStyle(BotonPlano(color: destructiva ? tema.paletaPlano.coral : nil, relleno: destructiva))
        case .ticket:
            boton.buttonStyle(BotonTicket(tinta: destructiva ? .coral : .indigo, relleno: destructiva))
        case .diario:
            boton.buttonStyle(BotonDiario(tinta: destructiva ? .bermellon : nil, relleno: destructiva))
        case .plumon:
            boton.buttonStyle(BotonPlumon(color: destructiva ? plumon.rojo : nil, semilla: destructiva ? 1947 : 1946))
        case .retro:
            boton.buttonStyle(BotonRetro(relleno: relleno ?? (destructiva ? retro.coral : nil)))
        case .terminal:
            let color = destructiva ? tema.paletaTerminal.rojo : tema.texto
            boton.buttonStyle(.plain)
                .foregroundStyle(color)
                .overlay { Rectangle().strokeBorder(destructiva ? color : tema.linea) }
        case .clasico:
            if tema.colorScheme == .dark && !destructiva {
                boton.buttonStyle(.bordered).tint(tema.texto).foregroundStyle(tema.texto)
                    .environment(\.colorScheme, .dark)
            } else {
                boton.buttonSalaNativo(destacado: destructiva, peligro: destructiva)
            }
        case .horizonte:
            boton.buttonStyle(BotonHorizonte(estilo: destructiva ? .primario : .secundario,
                                               rellenoSala: relleno, tintaSala: relleno.map { _ in acento.tinta }))
        }
    }

    private var fuente: Font {
        switch diseno {
        case .arcade: FuenteArcade.pixel(11)
        case .ticket: FuenteTicket.titulo(16)
        case .terminal: TerminalFuente.negrita.font(14)
        case .retro: .system(size: 14, weight: .bold, design: .monospaced)
        default: .system(size: 14, weight: .bold)
        }
    }

}

struct CederAnfitrionSalaView: View {
    @ObservedObject var modelo: SalasOnlineViewModel
    var diseno: DisenoApp = .clasico
    var mostrarError = false
    var anchoCompleto = false
    var neutroAmigos = false
    @Environment(\.temaApp) private var tema
    @Environment(\.plumon) private var plumon
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @State private var eligiendo = false

    var body: some View {
        if !modelo.candidatosAnfitrion.isEmpty {
            accionCeder
                .accessibilityIdentifier(mostrarError ? "salas-ajustes-ceder" : "salas-ceder")
                .disabled(modelo.cediendoAnfitrion)
                .fullScreenCover(isPresented: $eligiendo) {
                    PanelDialogoSala(diseno: diseno, titulo: Text("Elige al nuevo anfitrión"),
                                     cancelar: { eligiendo = false }) {
                        ForEach(modelo.candidatosAnfitrion) { candidato in
                            BotonDialogoSala(diseno: diseno, texto: Text(modelo.nombreVisible(candidato.nombre, id: candidato.id))) {
                                eligiendo = false
                                Task { await modelo.cederAnfitrion(a: candidato.id) }
                            }
                        }
                        BotonDialogoSala(diseno: diseno, texto: Text("Cancelar")) { eligiendo = false }
                    }
                    .presentationBackground(.clear)
                    .onChange(of: modelo.candidatosAnfitrion.isEmpty) { _, vacio in
                        if vacio { eligiendo = false }
                    }
                }
        }
        if mostrarError, let error = modelo.error {
            Text(error).font(.footnote).foregroundStyle(diseno == .clasico ? PaletaSalaClasica(tema: tema).peligro : .red)
        }
    }

    @ViewBuilder
    private var accionCeder: some View {
        if diseno == .clasico {
            Button { eligiendo = true } label: {
                Text(anchoCompleto && modelo.esTorneo ? "Cambiar anfitrión" : "Ceder rol de anfitrión")
                    .lineLimit(anchoCompleto && !tipoDinamico.isAccessibilitySize ? 1 : nil)
                    .minimumScaleFactor(anchoCompleto ? 0.75 : 1)
                    .frame(maxWidth: anchoCompleto ? .infinity : nil, minHeight: anchoCompleto ? 22 : nil)
            }
            .buttonSalaNativo()
        } else {
            let boton = Button {
                eligiendo = true
            } label: {
                Text(anchoCompleto ? "Cambiar anfitrión" : "Ceder rol de anfitrión")
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            let rellenoAmigos = (modelo.esTorneo || neutroAmigos) ? nil : AcentoSalaAmigos.menta.relleno(diseno, oscuro: tema.colorScheme == .dark, destacado: true)
            if modelo.esTorneo && anchoCompleto && diseno.accionIlustradaTorneo {
                Button { eligiendo = true } label: {
                    Text("Cambiar anfitrión")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BotonAccionTematicoTorneo(
                    diseno: diseno,
                    color: tema.superficie,
                    secundarioColorido: true,
                    unaLinea: true
                ))
            } else if modelo.esTorneo && anchoCompleto && diseno == .retro {
                let oscura = tema.colorScheme == .dark
                let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
                let paleta = PaletaRetro(oscura: oscura)
                let fondoR = oscura ? paleta.papel : Color(red: 0xED/255, green: 0xE6/255, blue: 0xFF/255)
                let tintaR = oscura ? paleta.lavanda : paleta.texto
                Button { eligiendo = true } label: {
                    Text("Cambiar anfitrión")
                        .font(.system(.subheadline, design: .monospaced, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .foregroundStyle(tintaR)
                        .padding(.horizontal, 9)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(fondoR, in: forma)
                        .background { forma.fill(paleta.sombra).offset(x: 3, y: 4) }
                        .overlay { forma.strokeBorder(paleta.linea, lineWidth: 1.6) }
                }
                .buttonStyle(.plain)
            } else {
            switch diseno {
            case _ where diseno.usaAcentosAmigosPropios && rellenoAmigos != nil:
                boton.buttonStyle(BotonAccionTematicoTorneo(diseno: diseno, color: rellenoAmigos ?? tema.superficie, amigos: true))
            case .arcade: boton.buttonStyle(BotonArcade(tinta: .cian, relleno: false, anchoCompleto: true, tamanoTexto: 14))
            case .plano: boton.buttonStyle(AccionSalaPlano(destacado: false))
            case .ticket: boton.buttonStyle(BotonTicket(tinta: .indigo, relleno: false, estiloSalaEspera: !mostrarError))
            case .diario:
                if neutroAmigos {
                    let paletaDiario = tema.paletaDiario
                    Button { eligiendo = true } label: {
                        Text(anchoCompleto ? "Cambiar anfitrión" : "Ceder rol de anfitrión")
                            .font(FuenteDiario.negrita.font(15))
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .foregroundStyle(paletaDiario.texto)
                            .background(paletaDiario.superficie, in: RoundedRectangle(cornerRadius: 6))
                            .overlay {
                                RoundedRectangle(cornerRadius: 6)
                                    .strokeBorder(paletaDiario.borde, lineWidth: 1.5)
                                    .allowsHitTesting(false)
                            }
                            .contentShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                } else {
                    boton.buttonStyle(BotonDiario(anchoCompleto: true))
                }
            case .terminal: boton.font(TerminalFuente.seminegrita.font(14)).buttonStyle(.plain).panelTerminal(tema.paletaTerminal)
            case .plumon: boton.buttonStyle(BotonPlumon(color: plumon.tinta, semilla: 1924))
            case .horizonte:
                let relleno = (modelo.esTorneo || neutroAmigos) ? nil : AcentoSalaAmigos.menta.relleno(diseno, oscuro: tema.colorScheme == .dark, destacado: true)
                boton.buttonStyle(BotonHorizonte(rellenoSala: relleno, tintaSala: relleno.map { _ in AcentoSalaAmigos.menta.tinta }))
            case .retro:
                boton.buttonStyle(BotonRetro(relleno: (modelo.esTorneo || neutroAmigos) ? nil : AcentoSalaAmigos.menta.relleno(diseno, oscuro: tema.colorScheme == .dark, destacado: true)))
            case .clasico: boton
            }
            }
        }
    }
}
