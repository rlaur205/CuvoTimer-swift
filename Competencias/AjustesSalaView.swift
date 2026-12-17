import SwiftUI
import UIKit

enum TemaTemporalSala: Equatable {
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
    @State private var confirmarSalida = false
    @State private var codigoCopiado = false

    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }
    private var texto: Color { estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto)) }

    var body: some View {
        Group {
            if diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano {
                ajustesTerminal
            } else {
                ajustesClasicos
            }
        }
        .foregroundStyle(texto)
        .alert("¿Salir de la sala?", isPresented: $confirmarSalida) {
            Button("Cancelar", role: .cancel) {}
            Button("Salir", role: .destructive, action: salir)
        }
    }

    private var ajustesClasicos: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CederAnfitrionSalaView(modelo: modelo, mostrarError: true)
                if estiloPlumon {
                    HStack(spacing: 8) {
                        PlumonLineaForma(semilla: 17, grosor: 3.2, vertical: true)
                            .fill(plumon.azul)
                            .frame(width: 5, height: 24)
                            .accessibilityHidden(true)
                        Text("Ajustes")
                            .font(PlumonTipografia.titulo(.title2, peso: .bold))
                    }
                    .padding(.vertical, 10)
                } else {
                    Text("Ajustes")
                        .font(.headline.weight(.bold))
                        .padding(.vertical, 12)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Label("Apariencia", systemImage: "paintpalette.fill")
                        .font(estiloPlumon ? PlumonTipografia.titulo(.headline, peso: .bold) : .headline)
                    Text("Tema de la sala")
                        .font(estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .semibold) : .subheadline.weight(.semibold))
                    HStack(spacing: 8) {
                        opcionTema(.claro, titulo: "Claro", icono: "sun.max.fill", id: "salas-ajustes-tema-claro")
                        opcionTema(.oscuro, titulo: "Oscuro", icono: "moon.fill", id: "salas-ajustes-tema-oscuro")
                        opcionTema(.sistema, titulo: "Sistema", icono: "circle.lefthalf.filled", id: "salas-ajustes-tema-sistema")
                    }
                    if estiloPlumon {
                        PlumonDivisorTrazo(semilla: 1905, grosor: 1.9, corto: false)
                    }
                    Button {
                        temaSeleccionado = nil
                    } label: {
                        HStack {
                            Label("Tema del cronómetro", systemImage: "stopwatch")
                            Spacer()
                            if temaSeleccionado == nil {
                                if estiloPlumon {
                                    PlumonCheckForma(semilla: 1907, grosor: 2.5)
                                        .fill(plumon.verde)
                                        .frame(width: 16, height: 16)
                                } else {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                        .font(estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .semibold) : .subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("salas-ajustes-tema-cronometro")
                    if diseno == .clasico {
                        Menu {
                            ForEach(TemaApp.temasClasicos) { opcion in
                                Button {
                                    temaSeleccionado = .personalizado(opcion)
                                } label: {
                                    if temaSeleccionado == .personalizado(opcion) {
                                        Label(opcion.nombre, systemImage: "checkmark")
                                    } else {
                                        Text(opcion.nombre)
                                    }
                                }
                            }
                        } label: {
                            HStack {
                                Label("Más temas", systemImage: "paintpalette")
                                Spacer()
                                if case .personalizado(let seleccionado) = temaSeleccionado {
                                    Text(seleccionado.nombre).foregroundStyle(texto.opacity(0.7))
                                }
                                Image(systemName: "chevron.up.chevron.down")
                            }
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .accessibilityIdentifier("salas-ajustes-mas-temas")
                    }
                }
                .padding(14)
                .tarjetaAjustesSala(diseno: diseno, semilla: 1901)

                VStack(alignment: .leading, spacing: 12) {
                    Label("Cronómetro", systemImage: "stopwatch.fill")
                        .font(estiloPlumon ? PlumonTipografia.titulo(.headline, peso: .bold) : .headline)
                    if estiloPlumon {
                        Toggle("Mostrar scramble", isOn: $mostrarScramble)
                            .toggleStyle(InterruptorPlumon())
                            .accessibilityIdentifier("salas-ajustes-scramble")
                    } else {
                        Toggle("Mostrar scramble", isOn: $mostrarScramble)
                            .font(.subheadline.weight(.semibold))
                            .tint(estiloRetro ? paleta.lima : (estiloHorizonte ? horizonte.acento : tema.acento))
                            .accessibilityIdentifier("salas-ajustes-scramble")
                    }
                }
                .padding(14)
                .tarjetaAjustesSala(diseno: diseno, semilla: 1911)

                VStack(alignment: .leading, spacing: 12) {
                    Label("Reglas de la sala", systemImage: "cube")
                        .font(estiloPlumon ? PlumonTipografia.titulo(.headline, peso: .bold) : .headline)
                    if estiloPlumon {
                        HStack {
                            Text("Categoría")
                                .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                                .foregroundStyle(plumon.secundario)
                            Spacer()
                            Text(modelo.sala?.categoria ?? modelo.sala?.ronda?.categoria ?? "3x3")
                                .font(PlumonTipografia.cifra(.subheadline, peso: .bold))
                                .foregroundStyle(plumon.tinta)
                        }
                        PlumonDivisorTrazo(semilla: 1923, grosor: 1.9, corto: false)
                    } else {
                        LabeledContent("Categoría", value: modelo.sala?.categoria ?? modelo.sala?.ronda?.categoria ?? "3x3")
                    }
                    if modelo.sala?.esAnfitrion == true {
                        if estiloPlumon {
                            Toggle("Inspección", isOn: Binding(
                                get: { modelo.inspeccionSiguiente ?? modelo.sala?.ronda?.inspeccion ?? false },
                                set: { modelo.inspeccionSiguiente = $0 }
                            ))
                            .toggleStyle(InterruptorPlumon())
                            .accessibilityIdentifier("salas-ajustes-inspeccion")
                            Text("Los cambios se aplican en la siguiente ronda.")
                                .font(PlumonTipografia.etiqueta(.caption, peso: .regular))
                                .foregroundStyle(plumon.secundario)
                        } else {
                            Toggle("Inspección", isOn: Binding(
                                get: { modelo.inspeccionSiguiente ?? modelo.sala?.ronda?.inspeccion ?? false },
                                set: { modelo.inspeccionSiguiente = $0 }
                            ))
                            .tint(estiloRetro ? paleta.lima : (estiloHorizonte ? horizonte.acento : tema.acento))
                            .accessibilityIdentifier("salas-ajustes-inspeccion")
                            Text("Los cambios se aplican en la siguiente ronda.")
                                .font(.caption).foregroundStyle(texto.opacity(0.7))
                        }
                    } else {
                        if estiloPlumon {
                            HStack {
                                Text("Inspección")
                                    .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                                    .foregroundStyle(plumon.secundario)
                                Spacer()
                                Text(modelo.sala?.ronda?.inspeccion == true ? "Activada" : "Desactivada")
                                    .font(PlumonTipografia.etiqueta(.subheadline, peso: .bold))
                                    .foregroundStyle(modelo.sala?.ronda?.inspeccion == true ? plumon.verde : plumon.tinta)
                            }
                        } else {
                            LabeledContent("Inspección", value: modelo.sala?.ronda?.inspeccion == true ? String(localized: "Activada") : String(localized: "Desactivada"))
                        }
                    }
                }
                .padding(14)
                .tarjetaAjustesSala(diseno: diseno, semilla: 1921)

                VStack(alignment: .leading, spacing: 12) {
                    Label("Invitar amigos", systemImage: "person.2.fill")
                        .font(estiloPlumon ? PlumonTipografia.titulo(.headline, peso: .bold) : .headline)
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Código de sala")
                                .font(estiloPlumon ? PlumonTipografia.etiqueta(.caption, peso: .semibold) : .caption.weight(.semibold))
                                .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.7))
                            Text(codigo)
                                .font(.system(.title3, design: .monospaced, weight: .bold))
                                .textSelection(.enabled)
                        }
                        Spacer()
                        Button {
                            UIPasteboard.general.string = codigo
                            codigoCopiado = true
                        } label: {
                            if estiloPlumon {
                                Group {
                                    if codigoCopiado {
                                        PlumonCheckForma(semilla: 1933, grosor: 2.5)
                                            .fill(plumon.verde)
                                            .frame(width: 17, height: 17)
                                    } else {
                                        Image(systemName: "doc.on.doc")
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(plumon.tinta)
                                    }
                                }
                                .frame(width: 42, height: 42)
                                .background(plumon.fondo, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                .overlay {
                                    PlumonCajaForma(semilla: 1934, grosor: 2.3, radio: 11, irregularidad: 1.8)
                                        .fill(codigoCopiado ? plumon.verde : plumon.tinta)
                                        .allowsHitTesting(false)
                                }
                            } else {
                                Image(systemName: codigoCopiado ? "checkmark" : "doc.on.doc")
                                    .font(.headline)
                                    .frame(width: 44, height: 44)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(codigoCopiado ? "Código copiado" : "Copiar código")
                        .accessibilityIdentifier("salas-ajustes-copiar")
                    }
                    if estiloPlumon {
                        PlumonDivisorTrazo(semilla: 1935, grosor: 1.9, corto: false)
                        ShareLink(item: codigo) {
                            Label("Compartir", systemImage: "square.and.arrow.up")
                                .font(PlumonTipografia.etiqueta(.subheadline, peso: .bold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .foregroundStyle(plumon.azul)
                                .background(plumon.fondo, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay {
                                    PlumonCajaForma(semilla: 1937, grosor: 2.8, radio: 12, irregularidad: 1.9)
                                        .fill(plumon.azul)
                                        .allowsHitTesting(false)
                                }
                        }
                        .accessibilityIdentifier("salas-ajustes-compartir")
                    } else {
                        ShareLink(item: codigo) {
                            Label("Compartir", systemImage: "square.and.arrow.up")
                                .font(.subheadline.weight(.bold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.textoSobreAcento : tema.textoSobreAcento))
                                .background(estiloRetro ? paleta.lima : (estiloHorizonte ? horizonte.acento : tema.acento),
                                            in: RoundedRectangle(cornerRadius: estiloRetro ? 9 : 13))
                                .overlay {
                                    if estiloRetro {
                                        RoundedRectangle(cornerRadius: 9).strokeBorder(paleta.linea, lineWidth: 1.3)
                                    }
                                }
                        }
                        .accessibilityIdentifier("salas-ajustes-compartir")
                    }
                }
                .padding(14)
                .tarjetaAjustesSala(diseno: diseno, semilla: 1931)

                if estiloPlumon {
                    Button(role: .destructive) { confirmarSalida = true } label: {
                        Label("Salir de la sala", systemImage: "rectangle.portrait.and.arrow.right")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(BotonPlumon(color: plumon.rojo, semilla: 1941))
                    .accessibilityIdentifier("salas-ajustes-salir")
                } else {
                    Button(role: .destructive) { confirmarSalida = true } label: {
                        Label("Salir de la sala", systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.peligro : Color.red))
                            .background(estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.superficie : tema.superficie),
                                        in: RoundedRectangle(cornerRadius: estiloRetro ? 10 : 14))
                            .overlay {
                                RoundedRectangle(cornerRadius: estiloRetro ? 10 : 14)
                                    .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.peligro.opacity(0.45) : Color.red.opacity(0.35)), lineWidth: estiloRetro ? 1.5 : 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("salas-ajustes-salir")
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .frame(maxWidth: 650)
            .frame(maxWidth: .infinity)
        }
    }

    private var ajustesTerminal: some View {
        let paleta = tema.paletaTerminal
        let editorial = diseno == .diario
        let diario = tema.paletaDiario
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CederAnfitrionSalaView(modelo: modelo, mostrarError: true)
                tarjetaTerminal("Apariencia", icono: "slider.horizontal.3") {
                    Text("Tema de la sala")
                    HStack(spacing: 4) {
                        temaTerminal(.claro, titulo: "Claro", id: "salas-ajustes-tema-claro")
                        temaTerminal(.oscuro, titulo: "Oscuro", id: "salas-ajustes-tema-oscuro")
                        temaTerminal(.sistema, titulo: "Sistema", id: "salas-ajustes-tema-sistema")
                    }
                    Button { temaSeleccionado = nil } label: {
                        HStack(spacing: 6) {
                            if temaSeleccionado == nil { Text("✓").accessibilityHidden(true) }
                            Text("Tema del cronómetro")
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(temaSeleccionado == nil ? .isSelected : [])
                    .accessibilityIdentifier("salas-ajustes-tema-cronometro")
                }

                tarjetaTerminal("Cronómetro", icono: "stopwatch") {
                    Toggle("Mostrar scramble", isOn: $mostrarScramble)
                        .toggleStyle(EstiloInterruptorSala(diario: editorial ? diario : nil, arcade: diseno == .arcade ? tema.paletaArcade : nil, plano: diseno == .plano))
                        .accessibilityIdentifier("salas-ajustes-scramble")
                }

                tarjetaTerminal("Reglas de la sala", icono: "cube.transparent") {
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
                    .toggleStyle(EstiloInterruptorSala(diario: editorial ? diario : nil, arcade: diseno == .arcade ? tema.paletaArcade : nil, plano: diseno == .plano))
                    .accessibilityIdentifier("salas-ajustes-inspeccion")
                    Text("Los cambios se aplican en la siguiente ronda.")
                        .font(editorial ? .system(size: 12) : TerminalFuente.media.font(12))
                        .foregroundStyle(editorial ? diario.secundario : paleta.secundario)
                }

                tarjetaTerminal("Invitar amigos", icono: "person.crop.circle") {
                    Text("Código de sala").foregroundStyle(editorial ? diario.secundario : paleta.secundario)
                    Text(codigo)
                        .font(editorial ? FuenteDiario.negrita.font(22) : TerminalFuente.negrita.font(22))
                        .textSelection(.enabled)
                    HStack {
                        Button(codigoCopiado ? "Código copiado" : "Copiar código") {
                            UIPasteboard.general.string = codigo
                            codigoCopiado = true
                        }
                        .accessibilityIdentifier("salas-ajustes-copiar")
                        ShareLink(item: invitacionSala(codigo: codigo)) { Text("Compartir") }
                            .accessibilityIdentifier("salas-ajustes-compartir")
                    }
                    .buttonStyle(.plain)
                    .font(editorial ? .system(size: 14, weight: .medium) : TerminalFuente.seminegrita.font(14))
                    .frame(minHeight: 42)
                }

                Button("Salir de la sala", action: salir)
                    .buttonStyle(.plain)
                    .font(editorial ? .system(size: 14, weight: .medium) : TerminalFuente.seminegrita.font(14))
                    .foregroundStyle(editorial ? diario.secundario : paleta.secundario)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .overlay { Rectangle().strokeBorder(paleta.borde).allowsHitTesting(false) }
                    .contentShape(Rectangle())
                    .accessibilityIdentifier("salas-ajustes-salir")
            }
            .padding(16)
            .font(editorial ? .system(size: 16, weight: .medium) : TerminalFuente.media.font(16))
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .top, spacing: 0) {
            if diseno == .plano { CabeceraPlano(titulo: "Ajustes") {} }
            else if diseno == .ticket { CabeceraTicket(titulo: "Ajustes") {} }
            else if diseno == .arcade { CabeceraArcade(titulo: "Ajustes") {} }
            else if editorial { CabeceraDiario(titulo: "Ajustes") {}.padding(.horizontal, 16) }
            else { PestanaTerminal(titulo: Text("Ajustes")) {} }
        }
    }

    private func tarjetaTerminal<Contenido: View>(_ titulo: LocalizedStringKey, icono: String,
                                                   @ViewBuilder contenido: () -> Contenido) -> some View {
        let editorial = diseno == .diario
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                GlifoTerminal(sistema: icono, tamano: 22).foregroundStyle(tema.acento)
                Text(titulo)
                    .font(diseno == .plano ? FuentePlano.titulo(20) : diseno == .ticket ? FuenteTicket.titulo(22) : diseno == .arcade ? FuenteArcade.pixel(16) : editorial ? .system(size: 19, weight: .bold) : TerminalFuente.negrita.font(19))
                    .accessibilityAddTraits(.isHeader)
            }
            contenido()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            if editorial || diseno == .arcade || diseno == .ticket || diseno == .plano { Color.clear.panelDiarioOArcade(tema) }
            else { Color.clear.panelTerminal(tema.paletaTerminal) }
        }
    }

    private func temaTerminal(_ opcion: TemaTemporalSala, titulo: LocalizedStringKey, id: String) -> some View {
        let seleccionada = temaSeleccionado == opcion
        let editorial = diseno == .diario
        let forma = RoundedRectangle(cornerRadius: editorial || diseno == .plano ? 6 : 0)
        return Button { temaSeleccionado = opcion } label: {
            HStack(spacing: 4) {
                if seleccionada { Text("✓").accessibilityHidden(true) }
                Text(titulo).lineLimit(1).minimumScaleFactor(0.7)
            }
            .font(editorial ? .system(size: 12, weight: .medium) : TerminalFuente.media.font(12))
            .frame(maxWidth: .infinity, minHeight: 40)
            .foregroundStyle(seleccionada ? tema.textoSobreAcento : tema.texto)
            .background(seleccionada ? tema.acento : tema.fondo, in: forma)
            .overlay { forma.strokeBorder(tema.linea, lineWidth: 1) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(seleccionada ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private func opcionTema(_ opcion: TemaTemporalSala, titulo: LocalizedStringKey, icono: String, id: String) -> some View {
        let seleccionada = temaSeleccionado == opcion
        return Button { temaSeleccionado = opcion } label: {
            VStack(spacing: 5) {
                Image(systemName: icono).font(.headline)
                Text(titulo).font(.caption.weight(seleccionada ? .bold : .semibold)).lineLimit(1).minimumScaleFactor(0.75)
                if estiloPlumon && seleccionada {
                    PlumonSubrayadoForma(semilla: semillaPlumonEstable(id, salto: 11), grosor: 2.0)
                        .fill(plumon.azul)
                        .frame(width: 24, height: 3)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 62)
            .foregroundStyle(estiloPlumon ? (seleccionada ? plumon.azul : plumon.tinta) : (seleccionada ? (estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.textoSobreAcento : tema.textoSobreAcento)) : texto))
            .background(estiloPlumon ? plumon.fondo : (seleccionada ? (estiloRetro ? paleta.amarillo : (estiloHorizonte ? horizonte.acento : tema.acento)) : (estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.superficieSecundaria.opacity(0.55) : tema.fondo))),
                        in: RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12, style: .continuous))
            .overlay {
                if estiloPlumon {
                    PlumonCajaForma(
                        semilla: semillaPlumonEstable(id, salto: 9),
                        grosor: seleccionada ? 2.8 : 1.9,
                        radio: 12,
                        irregularidad: 1.9
                    )
                    .fill(seleccionada ? plumon.azul : plumon.trazoMedio)
                    .allowsHitTesting(false)
                } else {
                    RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12)
                        .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : tema.linea.opacity(0.3)), lineWidth: estiloRetro ? 1.2 : 1)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
        .accessibilityAddTraits(seleccionada ? .isSelected : [])
    }
}

struct ConfirmacionSalidaSalaTerminal: View {
    let resultadoPendiente: Bool
    let cerrar: () -> Void
    let confirmar: () -> Void

    var body: some View {
        DialogoTerminal(
            titulo: "¿Salir de la sala?",
            mensaje: resultadoPendiente ? "Hay un tiempo pendiente de envío." : "Saldrás de esta sala.",
            accion: "Salir",
            destructiva: true,
            superficie: true,
            tituloCancelar: "Quedarme",
            estiloSala: true,
            cerrar: cerrar,
            confirmar: confirmar
        )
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
    let diario: PaletaDiario?
    let arcade: PaletaArcade?
    var plano = false

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if plano {
            InterruptorPlano().makeBody(configuration: configuration)
        } else if let arcade {
            Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(InterruptorArcade(paleta: arcade))
        } else if let diario {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(InterruptorDiario(paleta: diario, tinta: .esmeralda, rectangular: true))
        } else {
            Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(.switch)
        }
    }
}

struct ConfirmacionSalidaSalaDiario: View {
    let resultadoPendiente: Bool
    let cancelar: () -> Void
    let confirmar: () -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var visible = false

    var body: some View {
        let paleta = tema.paletaDiario
        ZStack {
            Color.black.opacity(0.60).ignoresSafeArea().onTapGesture(perform: cancelar)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 16) {
                Text("¿Salir de la sala?").font(.system(size: 24, weight: .medium))
                    .accessibilityAddTraits(.isHeader)
                Text(resultadoPendiente ? "Hay un tiempo pendiente de envío." : "Saldrás de esta sala.")
                    .font(.system(size: 14)).foregroundStyle(paleta.secundario)
                HStack(spacing: 8) {
                    Spacer(minLength: 0)
                    Button("Quedarme", action: cancelar)
                        .padding(.horizontal, 12).frame(minHeight: 44)
                    Button("Salir", role: .destructive, action: confirmar)
                        .foregroundStyle(paleta.acento(.bermellon))
                        .padding(.horizontal, 12).frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .font(.system(size: 14, weight: .medium))
            }
            .padding(24)
            .frame(maxWidth: 300)
            .background(paleta.superficie, in: RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 24)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, cancelar)
        }
        .foregroundStyle(paleta.texto)
        .opacity(visible || reducirMovimiento ? 1 : 0)
        .onAppear { withAnimation(reducirMovimiento ? nil : .terminalFundido(0.20)) { visible = true } }
    }
}


struct CederAnfitrionSalaView: View {
    @ObservedObject var modelo: SalasOnlineViewModel
    var mostrarError = false
    @State private var eligiendo = false

    var body: some View {
        if !modelo.candidatosAnfitrion.isEmpty {
            Button("Ceder rol de anfitrión") { eligiendo = true }
                .accessibilityIdentifier(mostrarError ? "salas-ajustes-ceder" : "salas-ceder")
                .disabled(modelo.cediendoAnfitrion)
                .confirmationDialog("Elige al nuevo anfitrión", isPresented: $eligiendo, titleVisibility: .visible) {
                    ForEach(modelo.candidatosAnfitrion) { candidato in
                        Button(candidato.nombre) {
                            Task { await modelo.cederAnfitrion(a: candidato.id) }
                        }
                    }
                }
        }
        if mostrarError, let error = modelo.error {
            Text(error).font(.footnote).foregroundStyle(.red)
        }
    }
}
