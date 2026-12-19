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
                    .navigationTitle("Ajustes")
                    .navigationBarTitleDisplayMode(.inline)
            }
        } else {
            ajustesTematicos
        }
    }

    private var ajustesNativos: some View {
        let colores = PaletaSalaClasica(tema: tema)
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                PanelSalaClasica("Apariencia") {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 12) {
                            Text("Tema de la sala")
                            Spacer(minLength: 0)
                            selectorTemaClasico
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Tema de la sala")
                            selectorTemaClasico
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                PanelSalaClasica("Cronómetro") {
                    Toggle("Mostrar scramble", isOn: $mostrarScramble)
                        .accessibilityIdentifier("salas-ajustes-scramble")
                }
                PanelSalaClasica("Reglas de la sala") {
                    let categoria = modelo.sala?.categoria ?? modelo.sala?.ronda?.categoria
                    LabeledContent("Categoría", value: categoria ?? String(localized: "Pendiente de confirmar"))
                    Divider().overlay(colores.borde)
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
                PanelSalaClasica("Invitar amigos") {
                    LabeledContent {
                        Text(codigo).monospaced().textSelection(.enabled)
                    } label: { Text("Código de sala") }
                    GrupoAccionesSalaClasica {
                        Button(codigoCopiado ? "Código copiado" : "Copiar código", systemImage: "doc.on.doc") {
                            UIPasteboard.general.string = codigo
                            codigoCopiado = true
                        }
                        .buttonSalaNativo()
                        .accessibilityIdentifier("salas-ajustes-copiar")
                        ShareLink(item: invitacionSala(codigo: codigo)) { Label("Compartir", systemImage: "square.and.arrow.up") }
                            .buttonSalaNativo()
                            .accessibilityIdentifier("salas-ajustes-compartir")
                    }
                }
                Button(role: .destructive, action: salir) {
                    Label("Salir de la sala", systemImage: "rectangle.portrait.and.arrow.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonSalaNativo(peligro: true)
                .accessibilityIdentifier("salas-ajustes-salir")
            }
            .padding(16)
            .frame(maxWidth: 590)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
        .fondoSalaClasica(tema)
        .barraSuperiorSalaClasica(tema)
    }

    private var selectorTemaClasico: some View {
        Menu {
            Picker("Tema de la sala", selection: $temaSeleccionado) {
                Text("Tema del cronómetro").tag(nil as TemaTemporalSala?)
                Text("Claro").tag(TemaTemporalSala?.some(.claro))
                Text("Oscuro").tag(TemaTemporalSala?.some(.oscuro))
                Text("Sistema").tag(TemaTemporalSala?.some(.sistema))
                ForEach(TemaApp.temasClasicos) { opcion in
                    Text(opcion.nombre).tag(TemaTemporalSala?.some(.personalizado(opcion)))
                }
            }
        } label: {
            HStack(spacing: 4) {
                nombreTemaClasico
                Image(systemName: "chevron.up.chevron.down").font(.caption2.weight(.semibold))
            }
            .font(.subheadline)
            .foregroundStyle(PaletaSalaClasica(tema: tema).tintaAcento)
            .fixedSize(horizontal: true, vertical: false)
            .frame(minHeight: 36)
        }
        .accessibilityLabel("Tema de la sala")
        .accessibilityValue(nombreTemaClasico)
    }

    private var nombreTemaClasico: Text {
        switch temaSeleccionado {
        case nil: Text("Tema del cronómetro")
        case .claro: Text("Claro")
        case .oscuro: Text("Oscuro")
        case .sistema: Text("Sistema")
        case .personalizado(let opcion): Text(opcion.nombre)
        }
    }

    @ViewBuilder
    private var ajustesTematicos: some View {
        if diseno == .plano {
            VStack(spacing: 0) {
                CabeceraPlano(titulo: "Ajustes") {}
                ajustesDesplazables
            }
        } else {
            ajustesDesplazables
                .safeAreaInset(edge: .top, spacing: 0) { cabeceraAjustes }
        }
    }

    private var ajustesDesplazables: some View {
        let diario = tema.paletaDiario
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                seccionAjustes("Apariencia", icono: "slider.horizontal.3") {
                    Text("Tema de la sala")
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 6) { opcionesApariencia }
                            .frame(minWidth: anchoMinimoApariencia)
                        VStack(alignment: .leading, spacing: 6) { opcionesApariencia }
                    }
                    controlAjustes(
                        Button { temaSeleccionado = nil } label: { Text("Tema del cronómetro").frame(maxWidth: .infinity) },
                        seleccionado: temaSeleccionado == nil
                    )
                    .accessibilityAddTraits(temaSeleccionado == nil ? .isSelected : [])
                    .accessibilityIdentifier("salas-ajustes-tema-cronometro")

                }

                seccionAjustes("Cronómetro", icono: "stopwatch") {
                    Toggle("Mostrar scramble", isOn: $mostrarScramble)
                        .toggleStyle(EstiloInterruptorSala(terminal: diseno == .terminal ? tema.paletaTerminal : nil, diario: diseno == .diario ? diario : nil, arcade: diseno == .arcade ? tema.paletaArcade : nil, plano: diseno == .plano, ticket: diseno == .ticket, plumon: estiloPlumon, retro: estiloRetro))
                        .accessibilityIdentifier("salas-ajustes-scramble")
                }

                seccionAjustes("Reglas de la sala", icono: "cube.transparent") {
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
                    .toggleStyle(EstiloInterruptorSala(terminal: diseno == .terminal ? tema.paletaTerminal : nil, diario: diseno == .diario ? diario : nil, arcade: diseno == .arcade ? tema.paletaArcade : nil, plano: diseno == .plano, ticket: diseno == .ticket, plumon: estiloPlumon, retro: estiloRetro))
                    .accessibilityIdentifier("salas-ajustes-inspeccion")
                    Text("Los cambios se aplican en la siguiente ronda.")
                        .font(diseno == .terminal ? TerminalFuente.media.font(12) : .caption)
                        .foregroundStyle(texto.opacity(0.72))
                    CederAnfitrionSalaView(modelo: modelo, diseno: diseno, mostrarError: true)
                }

                seccionAjustes("Invitar amigos", icono: "person.crop.circle") {
                    Text("Código de sala").foregroundStyle(texto.opacity(0.72))
                    Text(codigo)
                        .font(diseno == .diario ? FuenteDiario.negrita.font(22) : diseno == .arcade ? FuenteArcade.pixel(18) : TerminalFuente.negrita.font(22))
                        .textSelection(.enabled)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { accionesInvitacion }
                            .frame(minWidth: anchoMinimoApariencia)
                        VStack(alignment: .leading, spacing: 8) { accionesInvitacion }
                    }
                }

                controlAjustes(Button(role: .destructive, action: salir) {
                    Text("Salir de la sala").frame(maxWidth: .infinity)
                }, peligro: true)
                    .accessibilityIdentifier("salas-ajustes-salir")
            }
            .padding(16)
            .frame(maxWidth: 650)
            .frame(maxWidth: .infinity)
            .font(diseno == .terminal ? TerminalFuente.media.font(16) : .system(size: 16))
        }
        .scrollIndicators(.hidden)
        .foregroundStyle(texto)
        .tint(estiloRetro ? paleta.lima : estiloHorizonte ? horizonte.acento : tema.acento)
    }

    @ViewBuilder
    private var cabeceraAjustes: some View {
        switch diseno {
        case .ticket: CabeceraTicket(titulo: "Ajustes") {}.background(tema.paletaTicket.fondo)
        case .arcade: CabeceraArcade(titulo: "Ajustes") {}.background(tema.paletaArcade.fondo)
        case .diario:
            CabeceraDiario(titulo: "Ajustes") {}.padding(.horizontal, 16).background(tema.paletaDiario.fondo)
        case .terminal: PestanaTerminal(titulo: Text("Ajustes")) {}.background(tema.fondo)
        default:
            Text("Ajustes")
                .font(estiloPlumon ? PlumonTipografia.titulo(.title2, peso: .bold) : .system(size: 24, weight: .bold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(estiloRetro ? paleta.fondo : estiloPlumon ? plumon.fondo : estiloHorizonte ? horizonte.fondo : tema.fondo)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private func seccionAjustes<Contenido: View>(_ titulo: LocalizedStringKey, icono: String,
                                                   @ViewBuilder contenido: () -> Contenido) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: icono).font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(estiloRetro ? paleta.texto : estiloPlumon ? plumon.azul : estiloHorizonte ? horizonte.acento : tema.acento)
                    .accessibilityHidden(true)
                Text(titulo)
                    .font(fuenteTituloAjuste)
                    .accessibilityAddTraits(.isHeader)
            }
            contenido()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            switch diseno {
            case .terminal: Color.clear.panelTerminal(tema.paletaTerminal)
            case .diario, .arcade, .ticket, .plano: Color.clear.panelDiarioOArcade(tema)
            default: Color.clear.tarjetaAjustesSala(diseno: diseno)
            }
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
        controlAjustes(Button {
            UIPasteboard.general.string = codigo
            codigoCopiado = true
        } label: {
            Text(codigoCopiado ? "Código copiado" : "Copiar código").frame(maxWidth: .infinity)
        })
        .accessibilityIdentifier("salas-ajustes-copiar")
        controlAjustes(ShareLink(item: invitacionSala(codigo: codigo)) { Text("Compartir").frame(maxWidth: .infinity) })
            .accessibilityIdentifier("salas-ajustes-compartir")
    }

    private func opcionApariencia(_ opcion: TemaTemporalSala, titulo: LocalizedStringKey, id: String) -> some View {
        let seleccionada = temaSeleccionado == opcion
        return controlAjustes(Button { temaSeleccionado = opcion } label: {
            Text(titulo)
                .frame(maxWidth: .infinity)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }, seleccionado: seleccionada)
        .accessibilityAddTraits(seleccionada ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    @ViewBuilder
    private func controlAjustes<Control: View>(_ control: Control, seleccionado: Bool = false, peligro: Bool = false) -> some View {
        switch diseno {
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
        case .retro: control.buttonStyle(BotonRetro(relleno: peligro ? paleta.coral : seleccionado ? paleta.naranja : nil))
        case .horizonte: control.buttonStyle(BotonHorizonte(estilo: peligro ? .destructivo : seleccionado ? .primario : .secundario))
        case .plumon:
            control.buttonStyle(BotonPlumon(color: peligro ? plumon.rojo : seleccionado ? plumon.azul : plumon.tinta, semilla: 1905))
        case .clasico: control.buttonSalaNativo(destacado: seleccionado)
        }
    }

}

private extension View {
    func tarjetaAjustesSala(diseno: DisenoApp, semilla: Int = 1901) -> some View {
        modifier(TarjetaAjustesSala(diseno: diseno, semilla: semilla))
    }
}

private struct TarjetaAjustesSala: ViewModifier {
    let diseno: DisenoApp
    let semilla: Int
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    func body(content: Content) -> some View {
        let retro = diseno == .retro
        let esHorizonte = diseno == .horizonte
        let esPlumon = diseno == .plumon
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: retro ? 12 : (esPlumon ? 18 : 20), style: .continuous)
                    .fill(retro ? paleta.papel : (esHorizonte ? horizonte.superficie : (esPlumon ? plumon.fondo : tema.superficie)))
                    .shadow(color: retro ? paleta.sombra : ((esHorizonte || esPlumon) ? .clear : tema.linea.opacity(0.08)),
                            radius: retro ? 0 : 8, x: retro ? 3 : 0, y: retro ? 3 : 4)
            }
            .overlay {
                if esPlumon {
                    PlumonMarcoSeccionForma(semilla: semilla, grosor: 3.4, radio: 18)
                        .fill(plumon.tinta)
                        .allowsHitTesting(false)
                } else {
                    RoundedRectangle(cornerRadius: retro ? 12 : 20)
                        .strokeBorder(retro ? paleta.linea : (esHorizonte ? horizonte.borde : tema.linea.opacity(0.3)), lineWidth: retro ? 1.6 : 1)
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
            InterruptorTerminal(paleta: terminal).makeBody(configuration: configuration)
        } else if plano {
            InterruptorPlano().makeBody(configuration: configuration)
        } else if ticket {
            InterruptorTicket().makeBody(configuration: configuration)
        } else if let arcade {
            Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(InterruptorArcade(paleta: arcade))
        } else if retro {
            InterruptorRetro(pomoCircular: true).makeBody(configuration: configuration)
        } else if plumon {
            InterruptorPlumon().makeBody(configuration: configuration)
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

    @Environment(\.temaApp) private var tema
    @Environment(\.plumon) private var plumon
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @ScaledMetric(relativeTo: .body) private var anchoAcciones: CGFloat = 244
    @State private var visible = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.32).ignoresSafeArea().onTapGesture(perform: cancelar)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 14) {
                Text("¿Salir de la sala?")
                    .font(fuenteTitulo)
                    .accessibilityAddTraits(.isHeader)
                Text(resultadoPendiente ? "Tu tiempo seguirá pendiente para cuando vuelvas a esta sala." : "Saldrás de esta sala.")
                    .font(diseno == .plumon ? PlumonTipografia.etiqueta(.subheadline, peso: .regular) : .subheadline)
                    .foregroundStyle(diseno == .plumon ? plumon.secundario : tema.texto.opacity(0.75))
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) {
                        accion(destructiva: false)
                        accion(destructiva: true)
                    }
                    .frame(minWidth: anchoAcciones)
                    VStack(alignment: .leading, spacing: 10) {
                        accion(destructiva: false)
                        accion(destructiva: true)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: 342, alignment: .leading)
            .background { superficie }
            .padding(.horizontal, 24)
            .foregroundStyle(diseno == .plumon ? plumon.tinta : tema.texto)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, cancelar)
        }
        .opacity(visible || reducirMovimiento ? 1 : 0)
        .onAppear { withAnimation(reducirMovimiento ? nil : .easeOut(duration: 0.20)) { visible = true } }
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
        default:
            RoundedRectangle(cornerRadius: 16).fill(tema.superficie)
        }
    }

    @ViewBuilder
    private func accion(destructiva: Bool) -> some View {
        let boton = Button(role: destructiva ? .destructive : .cancel,
                           action: destructiva ? confirmar : cancelar) {
            Text(destructiva ? "Salir" : "Quedarme")
                .font(.system(size: 14, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 46)
                .contentShape(Rectangle())
        }
        switch diseno {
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
            boton.buttonStyle(BotonRetro(relleno: destructiva ? retro.coral : nil))
        case .terminal:
            let color = destructiva ? tema.paletaTerminal.rojo : tema.texto
            boton.buttonStyle(.plain)
                .foregroundStyle(color)
                .overlay { Rectangle().strokeBorder(destructiva ? color : tema.linea) }
        default:
            let color = destructiva ? Color.red : tema.texto
            boton.buttonStyle(.plain)
                .foregroundStyle(color)
                .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(destructiva ? color : tema.linea) }
        }
    }
}

struct CederAnfitrionSalaView: View {
    @ObservedObject var modelo: SalasOnlineViewModel
    var diseno: DisenoApp = .clasico
    var mostrarError = false
    @Environment(\.temaApp) private var tema
    @Environment(\.plumon) private var plumon
    @State private var eligiendo = false

    var body: some View {
        if !modelo.candidatosAnfitrion.isEmpty {
            accionCeder
                .accessibilityIdentifier(mostrarError ? "salas-ajustes-ceder" : "salas-ceder")
                .disabled(modelo.cediendoAnfitrion)
                .confirmationDialog("Elige al nuevo anfitrión", isPresented: $eligiendo, titleVisibility: .visible) {
                    ForEach(modelo.candidatosAnfitrion) { candidato in
                        Button(modelo.nombreVisible(candidato.nombre, id: candidato.id)) {
                            Task { await modelo.cederAnfitrion(a: candidato.id) }
                        }
                    }
                }
        }
        if mostrarError, let error = modelo.error {
            Text(error).font(.footnote).foregroundStyle(.red)
        }
    }

    @ViewBuilder
    private var accionCeder: some View {
        if diseno == .clasico {
            Button("Ceder rol de anfitrión") { eligiendo = true }
                .buttonSalaNativo()
        } else {
            let boton = Button {
                eligiendo = true
            } label: {
                Text("Ceder rol de anfitrión")
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            switch diseno {
            case .arcade: boton.buttonStyle(BotonArcade(tinta: .cian, relleno: false, anchoCompleto: true, tamanoTexto: 14))
            case .plano: boton.buttonStyle(AccionSalaPlano(destacado: false))
            case .ticket: boton.buttonStyle(BotonTicket(tinta: .indigo, relleno: false, estiloSalaEspera: !mostrarError))
            case .diario: boton.buttonStyle(BotonDiario(anchoCompleto: true))
            case .terminal: boton.font(TerminalFuente.seminegrita.font(14)).buttonStyle(.plain).panelTerminal(tema.paletaTerminal)
            case .plumon: boton.buttonStyle(BotonPlumon(color: plumon.tinta, semilla: 1924))
            case .horizonte: boton.buttonStyle(BotonHorizonte(estilo: .secundario))
            case .retro: boton.buttonStyle(BotonRetro())
            case .clasico: boton
            }
        }
    }
}
