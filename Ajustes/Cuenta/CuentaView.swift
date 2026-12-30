import SwiftUI
import UIKit

struct CuentaView: View {
    var diseno: DisenoApp = .clasico
    @EnvironmentObject private var cuenta: CuentaViewModel
    @Environment(\.dismiss) private var cerrar
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @State private var nombre = ""
    @State private var editandoNombre = false
    @State private var proveedorVinculado = false
    @State private var trabajando = false
    @State private var error: String?

    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }

    private var textoPrincipal: Color {
        if estiloRetro { return paleta.texto }
        if estiloHorizonte { return horizonte.texto }
        if estiloPlumon { return plumon.tinta }
        return tema.texto
    }

    private var textoSecundario: Color {
        if estiloRetro { return paleta.secundario }
        if estiloHorizonte { return horizonte.secundario }
        if estiloPlumon { return plumon.secundario }
        if diseno == .terminal { return tema.paletaTerminal.secundario }
        if diseno == .diario { return tema.paletaDiario.secundario }
        if diseno == .arcade { return tema.paletaArcade.secundario }
        if diseno == .ticket { return tema.paletaTicket.secundario }
        if diseno == .plano { return tema.paletaPlano.secundario }
        return tema.texto.opacity(0.68)
    }

    private var esOscuroActivo: Bool {
        if estiloRetro { return paleta.oscura }
        if estiloHorizonte { return horizonte.oscura }
        if estiloPlumon { return plumon.oscura }
        return tema.colorScheme == .dark
    }

    private var radioBotonProveedor: CGFloat {
        switch diseno {
        case .terminal, .arcade: 0
        case .diario, .plano: 6
        case .ticket: 10
        default: 12
        }
    }

    var body: some View {
        pantalla
            .interactiveDismissDisabled(trabajando)
            .task { await cuenta.restaurarSesion() }
            .onChange(of: cuenta.usuario?.id) { _, _ in
                proveedorVinculado = false
            }
    }

    private var pantalla: AnyView {
        switch diseno {
        case .retro:
            return AnyView(PantallaConCabeceraDesplazable {
                ZStack {
                    Text("Cuenta")
                        .font(.system(size: 24, weight: .black))
                        .foregroundStyle(paleta.texto)
                        .lineLimit(1)
                        .padding(.horizontal, 56)
                        .accessibilityAddTraits(.isHeader)
                    HStack {
                        IconoBotonRetro(titulo: "Volver", icono: "chevron.left", relleno: paleta.amarillo) { cerrar() }
                            .accessibilityIdentifier("cuenta-cerrar")
                        Spacer(minLength: 0)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 6)
            } contenido: {
                contenido.padding(.horizontal, 16).padding(.vertical, 20).frame(maxWidth: 550).frame(maxWidth: .infinity)
            }
            .foregroundStyle(paleta.texto)
            .background { paleta.fondo.ignoresSafeArea() })
        case .horizonte:
            return AnyView(PantallaConCabeceraDesplazable {
                ZStack {
                    Text("Cuenta")
                        .font(HorizonteTipografia.titulo(.title2, peso: .bold))
                        .foregroundStyle(horizonte.texto)
                        .lineLimit(1)
                        .padding(.horizontal, 56)
                        .accessibilityAddTraits(.isHeader)
                    HStack {
                        IconoBotonHorizonte(titulo: "Volver", icono: "chevron.left") { cerrar() }
                            .accessibilityIdentifier("cuenta-cerrar")
                        Spacer(minLength: 0)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 6)
            } contenido: {
                contenido.padding(.horizontal, 16).padding(.vertical, 20).frame(maxWidth: 550).frame(maxWidth: .infinity)
            }
            .foregroundStyle(horizonte.texto)
            .tint(horizonte.acento)
            .background {
                HorizonteFondoPintura(paleta: horizonte, opacidadTextura: horizonte.oscura ? 0.86 : 0.72)
            })
        case .plumon:
            return AnyView(PantallaConCabeceraDesplazable {
                ZStack {
                    Text("Cuenta")
                        .font(PlumonTipografia.titulo(.title2, peso: .bold))
                        .foregroundStyle(plumon.tinta)
                        .lineLimit(1)
                        .padding(.horizontal, 56)
                        .accessibilityAddTraits(.isHeader)
                    HStack {
                        IconoBotonPlumon(titulo: "Volver", icono: "chevron.left", semilla: 99) { cerrar() }
                            .accessibilityIdentifier("cuenta-cerrar")
                        Spacer(minLength: 0)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 6)
            } contenido: {
                contenido.padding(.horizontal, 16).padding(.vertical, 20).frame(maxWidth: 550).frame(maxWidth: .infinity)
            }
            .foregroundStyle(plumon.tinta)
            .tint(plumon.azul)
            .background { plumon.fondo.ignoresSafeArea() })
        case .plano:
            return AnyView(PantallaConCabeceraDesplazable {
                CabeceraPlano(titulo: "Cuenta", volver: { cerrar() }, tituloCentrado: true) { EmptyView() }
            } contenido: {
                contenido.padding(.horizontal, 16).padding(.vertical, 20).frame(maxWidth: 550).frame(maxWidth: .infinity)
            }
            .font(FuentePlano.cuerpo(16))
            .foregroundStyle(tema.texto).tint(tema.acento)
            .background { FondoPlano(paleta: tema.paletaPlano).ignoresSafeArea() })
        case .ticket:
            return AnyView(PantallaConCabeceraDesplazable {
                CabeceraTicket(titulo: "Cuenta", volver: { cerrar() }, tituloCentrado: true) { EmptyView() }
            } contenido: {
                contenido.padding(.horizontal, 16).padding(.vertical, 20).frame(maxWidth: 550).frame(maxWidth: .infinity)
            }
            .foregroundStyle(tema.texto)
            .tint(tema.acento)
            .background { FondoTicket(paleta: tema.paletaTicket).ignoresSafeArea() })
        case .arcade:
            return AnyView(PantallaConCabeceraDesplazable {
                CabeceraArcade(titulo: "Cuenta", volver: { cerrar() }, tituloCentrado: true) { EmptyView() }
            } contenido: {
                contenido.padding(.horizontal, 16).padding(.vertical, 20).frame(maxWidth: 550).frame(maxWidth: .infinity)
            }
            .foregroundStyle(tema.texto)
            .tint(tema.acento)
            .background { FondoArcade(paleta: tema.paletaArcade).ignoresSafeArea() })
        case .diario:
            return AnyView(PantallaConCabeceraDesplazable {
                CabeceraDiario(titulo: "Cuenta", volver: { cerrar() }, iconoVolver: "chevron.left", tituloCentrado: true) { EmptyView() }
            } contenido: {
                contenido.padding(.horizontal, 16).padding(.vertical, 20).frame(maxWidth: 550).frame(maxWidth: .infinity)
            }
            .foregroundStyle(tema.texto)
            .tint(tema.acento)
            .background { FondoPapelDiario(paleta: tema.paletaDiario).ignoresSafeArea() })
        case .clasico, .terminal:
            return AnyView(NavigationStack {
                PantallaConCabeceraDesplazable {
                    if diseno == .terminal {
                        PestanaTerminal(titulo: Text("Cuenta"), volver: { cerrar() }, tituloCentrado: true) { EmptyView() }
                    } else {
                        CabeceraNativaDesplazable(titulo: Text("Cuenta"), alineacion: .leading) {
                            BotonCabeceraClasica(titulo: "Volver", icono: "chevron.left") { cerrar() }
                                .accessibilityIdentifier("cuenta-cerrar")
                        }
                        .padding(.top, 4)
                    }
                } contenido: {
                    contenido
                        .padding(.horizontal, 16)
                        .padding(.vertical, 20)
                        .frame(maxWidth: 550)
                        .frame(maxWidth: .infinity)
                }
                .background(tema.fondo)
                .foregroundStyle(tema.texto)
                .toolbar(.hidden, for: .navigationBar)
                .tint(tema.acento)
            })
        }
    }

    private var contenido: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let usuario = cuenta.usuario {
                if usuario.username == nil || editandoNombre {
                    if diseno == .terminal { formularioNombreTerminal(usuario) }
                    else if diseno == .plano || diseno == .ticket { formularioNombreTicket(usuario) }
                    else if diseno == .arcade { formularioNombreArcade(usuario) }
                    else if diseno == .diario { formularioNombreDiario(usuario) }
                    else { formularioNombre(usuario) }
                } else if diseno == .plano || diseno == .ticket {
                    perfilTicket(usuario)
                } else if diseno == .arcade {
                    perfilArcade(usuario)
                } else if diseno == .diario {
                    perfilDiario(usuario)
                } else if diseno == .terminal {
                    perfilTerminal(usuario)
                } else {
                    perfil(usuario)
                }
            } else {
                inicioSesion
            }
            if let error {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.peligro : (estiloPlumon ? plumon.rojo : .red)))
                    .accessibilityIdentifier("cuenta-error")
            }
            if trabajando {
                ProgressView()
                    .tint(estiloPlumon ? plumon.azul : nil)
                    .accessibilityLabel("Cargando")
                    .frame(maxWidth: .infinity)
            }
        }
        .animarMovimiento(.contenido, valor: cuenta.usuario?.id)
        .animarMovimiento(.contenido, valor: cuenta.usuario?.username == nil || editandoNombre)
        .animarMovimiento(.contenido, valor: trabajando)
        .animarMovimiento(.contenido, valor: error != nil)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(diseno == .arcade || diseno == .ticket || diseno == .plano ? .clear : estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.superficie : (estiloPlumon ? plumon.fondo : tema.superficie)), in: RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : diseno == .diario ? 6 : estiloRetro ? 14 : (estiloPlumon ? 18 : 20), style: .continuous))
        .background {
            if estiloRetro {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(paleta.sombra)
                    .offset(x: 3, y: 4)
            }
        }
        .background {
            if diseno == .plano { Color.clear.placaPlano(tema.paletaPlano, corte: 6) }
            else if diseno == .ticket { Color.clear.marcoTicket(tema.paletaTicket, radio: 12) }
            else if diseno == .arcade { Color.clear.marcoArcade(tema.paletaArcade, paso: 5, doble: true) }
        }
        .overlay {
            if estiloPlumon {
                PlumonMarcoSeccionForma(semilla: 901, grosor: 3.4, radio: 18)
                    .fill(plumon.tinta)
                    .allowsHitTesting(false)
            } else if diseno != .arcade && diseno != .ticket && diseno != .plano {
                RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : diseno == .diario ? 6 : estiloRetro ? 14 : 20, style: .continuous)
                    .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : diseno == .diario ? tema.linea : tema.texto.opacity(0.09)), lineWidth: estiloRetro ? 2 : 1)
            }
        }
        .disabled(trabajando)
    }

    private func encabezado(_ titulo: LocalizedStringKey, icono: String) -> some View {
        let colorIcono: Color = {
            if estiloRetro { return paleta.tinta }
            if estiloHorizonte { return horizonte.acento }
            if estiloPlumon { return plumon.azul }
            if diseno == .arcade { return tema.paletaArcade.cianFormulario }
            if diseno == .ticket { return tema.paletaTicket.tinta(.indigo) }
            if diseno == .plano { return tema.paletaPlano.cian }
            return tema.acento
        }()
        let fondoIcono: Color = {
            if estiloRetro { return paleta.lavanda }
            if estiloHorizonte { return horizonte.acento.opacity(0.14) }
            if estiloPlumon { return plumon.fondo }
            if diseno == .terminal { return tema.fondo }
            if diseno == .diario { return tema.paletaDiario.suave(.cobalto) }
            if diseno == .arcade || diseno == .ticket || diseno == .plano { return .clear }
            return tema.acento.opacity(0.13)
        }()
        let fuenteTitulo: Font = {
            switch diseno {
            case .terminal: .system(size: 18, weight: .bold)
            case .horizonte: HorizonteTipografia.titulo(.title3, peso: .bold)
            case .plumon: PlumonTipografia.titulo(.title3, peso: .bold)
            case .arcade: FuenteArcade.pixel(16)
            case .ticket: FuenteTicket.titulo(20)
            case .plano: FuentePlano.titulo(20)
            default: .system(size: 19, weight: .bold)
            }
        }()

        return HStack(spacing: 12) {
            Group {
                if diseno == .terminal {
                    GlifoTerminal(sistema: icono, tamano: 22)
                } else {
                    Image(systemName: icono).font(.title3.weight(.semibold))
                }
            }
            .foregroundStyle(colorIcono)
            .frame(width: 48, height: 48)
            .background(fondoIcono, in: RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : diseno == .diario ? 6 : 12, style: .continuous))
            .background {
                if estiloRetro {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(paleta.sombra)
                        .offset(x: 2, y: 3)
                }
            }
            .background {
                if diseno == .arcade {
                    Color.clear.marcoArcade(tema.paletaArcade, fondo: tema.paletaArcade.suave(.cian), borde: tema.paletaArcade.cianFormulario, paso: 3.5, doble: false, sombra: CGSize(width: 1.5, height: 2))
                } else if diseno == .ticket {
                    Color.clear.marcoTicket(tema.paletaTicket, fondo: tema.paletaTicket.suave(.indigo), borde: tema.paletaTicket.tinta(.indigo), radio: 8, mordida: 3.5, sombra: true)
                } else if diseno == .plano {
                    Color.clear.placaPlano(tema.paletaPlano, fondo: tema.paletaPlano.suave(tema.paletaPlano.cian), borde: tema.paletaPlano.cian, corte: 7, grosor: 1.4)
                }
            }
            .overlay {
                if diseno == .terminal {
                    Rectangle().strokeBorder(tema.acento, lineWidth: 1)
                } else if diseno == .diario {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(tema.paletaDiario.acento(.cobalto).opacity(0.65), lineWidth: 1.2)
                } else if estiloRetro {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(paleta.linea, lineWidth: 1.8)
                } else if estiloHorizonte {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(horizonte.borde, lineWidth: 1)
                } else if estiloPlumon {
                    PlumonCajaForma(semilla: 905, grosor: 2.5, radio: 12, irregularidad: 1.8)
                        .fill(plumon.azul)
                }
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(titulo)
                    .font(fuenteTitulo)
                    .textCase(diseno == .arcade ? .uppercase : nil)
                    .foregroundStyle(textoPrincipal)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if estiloPlumon {
                    PlumonSubrayadoForma(semilla: 907, grosor: 2.4)
                        .fill(plumon.azul)
                        .frame(width: 56, height: 4)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    private func etiqueta(_ titulo: LocalizedStringKey) -> some View {
        Text(titulo)
            .font(.subheadline.weight(.semibold))
            .accessibilityHidden(true)
    }

    private var inicioSesion: some View {
        VStack(alignment: .leading, spacing: diseno == .terminal ? 12 : 14) {
            encabezado("Iniciar sesión", icono: "person.crop.circle")
            Text("Usa tu cuenta de Apple o Google para entrar o crear tu cuenta.")
                .font(diseno == .terminal ? TerminalFuente.media.font(14.5) : .subheadline)
                .foregroundStyle(textoSecundario)
            botonProveedor(.apple, vincular: false)
            botonProveedor(.google, vincular: false)
        }
    }

    private func botonProveedor(_ proveedor: ProveedorCuenta, vincular: Bool) -> some View {
        let radio = radioBotonProveedor
        let bordeApple: Color = estiloRetro ? paleta.linea : (estiloPlumon ? plumon.tinta.opacity(0.65) : (esOscuroActivo ? Color.white.opacity(0.24) : Color.black.opacity(0.18)))
        let bordeGoogle: Color = estiloRetro ? paleta.linea : (estiloPlumon ? plumon.tinta.opacity(0.65) : Color(red: 0x74 / 255.0, green: 0x77 / 255.0, blue: 0x75 / 255.0))
        let grosorBorde: CGFloat = (estiloRetro || estiloPlumon) ? 1.6 : 1

        return Button {
            ejecutar {
                if vincular {
                    try await cuenta.vincular(proveedor)
                    proveedorVinculado = true
                } else {
                    try await cuenta.iniciarSesion(con: proveedor)
                    nombre = cuenta.usuario?.username ?? ""
                }
            }
        } label: {
            HStack(spacing: 10) {
                if proveedor == .apple {
                    Image(systemName: "apple.logo")
                        .font(.title3.weight(.semibold))
                        .accessibilityHidden(true)
                } else {
                    Image("MarcaGoogle")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 19, height: 19)
                        .accessibilityHidden(true)
                }
                Text(tituloProveedor(proveedor, vincular: vincular))
                    .font(proveedor == .apple ? .system(size: 15, weight: .semibold) : .system(size: 14.5, weight: .medium))
            }
            .frame(maxWidth: .infinity, minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(PulsacionPlana())
        .foregroundStyle(proveedor == .apple ? Color.white : Color(red: 0x1F / 255.0, green: 0x1F / 255.0, blue: 0x1F / 255.0))
        .background(proveedor == .apple ? Color.black : Color.white, in: RoundedRectangle(cornerRadius: radio, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: radio, style: .continuous)
                .strokeBorder(proveedor == .apple ? bordeApple : bordeGoogle, lineWidth: grosorBorde)
        }
        .accessibilityIdentifier(proveedor == .apple ? "cuenta-apple" : "cuenta-google")
    }

    private func tituloProveedor(_ proveedor: ProveedorCuenta, vincular: Bool) -> LocalizedStringKey {
        switch (proveedor, vincular) {
        case (.apple, false): return "Continuar con Apple"
        case (.google, false): return "Continuar con Google"
        case (.apple, true): return "Vincular Apple"
        case (.google, true): return "Vincular Google"
        }
    }

    private var colorPositivo: Color {
        if estiloRetro { return paleta.menta }
        if estiloHorizonte { return horizonte.positivo }
        if estiloPlumon { return plumon.verde }
        if diseno == .terminal { return tema.paletaTerminal.verde }
        if diseno == .diario { return tema.paletaDiario.acento(.esmeralda) }
        if diseno == .arcade { return tema.paletaArcade.verdeFormulario }
        if diseno == .ticket { return tema.paletaTicket.tinta(.teal) }
        if diseno == .plano { return tema.paletaPlano.esmeralda }
        return esOscuroActivo
            ? Color(red: 0x6C / 255.0, green: 0xD9 / 255.0, blue: 0x95 / 255.0)
            : Color(red: 0x14 / 255.0, green: 0x7D / 255.0, blue: 0x48 / 255.0)
    }

    private var textoPositivoBadge: Color {
        if estiloRetro { return paleta.tinta }
        return colorPositivo
    }

    private var fondoPositivoBadge: Color {
        if estiloRetro { return paleta.menta }
        return colorPositivo.opacity(esOscuroActivo ? 0.20 : 0.14)
    }

    private func filaProveedorVinculado(_ proveedor: ProveedorCuenta) -> some View {
        let radio = radioBotonProveedor
        let borde: Color = estiloRetro ? paleta.linea : (estiloPlumon ? plumon.tinta.opacity(0.45) : (estiloHorizonte ? horizonte.borde : (diseno == .arcade ? tema.paletaArcade.borde : tema.linea)))
        let grosor: CGFloat = (estiloRetro || estiloPlumon) ? 1.5 : 1
        let fondoFila: Color = estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.superficieSecundaria : (estiloPlumon ? plumon.fondo : (diseno == .terminal ? tema.fondo : tema.texto.opacity(esOscuroActivo ? 0.06 : 0.03))))

        return HStack(spacing: 10) {
            if proveedor == .apple {
                Image(systemName: "apple.logo")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(textoPrincipal)
                    .frame(width: 22, height: 22)
                    .accessibilityHidden(true)
            } else {
                Image("MarcaGoogle")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 19, height: 19)
                    .accessibilityHidden(true)
            }
            Text(proveedor == .apple ? "Apple" : "Google")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(textoPrincipal)
            Spacer(minLength: 8)
            HStack(spacing: 5) {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                Text("Vinculado")
                    .font(.system(size: 12.5, weight: .semibold))
            }
            .foregroundStyle(textoPositivoBadge)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(fondoPositivoBadge, in: RoundedRectangle(cornerRadius: diseno == .terminal || diseno == .arcade ? 0 : 999, style: .continuous))
            .overlay {
                if estiloRetro {
                    RoundedRectangle(cornerRadius: 999, style: .continuous)
                        .strokeBorder(paleta.linea, lineWidth: 1)
                }
            }
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, minHeight: 50)
        .background(fondoFila, in: RoundedRectangle(cornerRadius: radio, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: radio, style: .continuous)
                .strokeBorder(borde, lineWidth: grosor)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(proveedor == .apple ? "cuenta-apple-vinculado" : "cuenta-google-vinculado")
    }

    private func metodosAcceso(_ usuario: UsuarioCuvo) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Métodos de acceso")
                .font(estiloRetro ? .system(.headline, design: .monospaced, weight: .bold) : (estiloPlumon ? PlumonTipografia.titulo(.headline, peso: .bold) : .headline))
                .foregroundStyle(textoPrincipal)
                .accessibilityAddTraits(.isHeader)
            if usuario.tieneVinculado(.apple) {
                filaProveedorVinculado(.apple)
            } else {
                botonProveedor(.apple, vincular: true)
            }
            if usuario.tieneVinculado(.google) {
                filaProveedorVinculado(.google)
            } else {
                botonProveedor(.google, vincular: true)
            }
            if proveedorVinculado {
                if estiloPlumon {
                    HStack(spacing: 6) {
                        PlumonCheckForma(semilla: 921, grosor: 2.3)
                            .fill(plumon.verde)
                            .frame(width: 14, height: 14)
                        Text("Cuenta vinculada correctamente.")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(plumon.verde)
                    }
                } else {
                    Text("Cuenta vinculada correctamente.")
                        .font(diseno == .terminal ? TerminalFuente.media.font(12) : .footnote)
                        .foregroundStyle(colorPositivo)
                }
            }
        }
    }

    private func formularioNombreTerminal(_ usuario: UsuarioCuvo) -> some View {
        let paleta = tema.paletaTerminal
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        let controles = nombre.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
        let largo = limpio.count > 30
        return VStack(alignment: .leading, spacing: 12) {
            tituloCuentaTerminal
            Text(editandoNombre ? "Editar nombre público" : "Elige un nombre público para tu cuenta.")
                .font(TerminalFuente.media.font(16))
                .foregroundStyle(paleta.secundario)
            TextField("Nombre público", text: $nombre)
                .font(TerminalFuente.media.font(16))
                .textInputAutocapitalization(.words)
                .padding(.horizontal, 16)
                .frame(minHeight: 56)
                .overlay {
                    Rectangle().strokeBorder(controles || largo ? paleta.rojo : paleta.borde)
                        .overlay(alignment: .topLeading) {
                            if !nombre.isEmpty {
                                Text("Nombre público")
                                    .font(TerminalFuente.media.font(12))
                                    .foregroundStyle(controles || largo ? paleta.rojo : paleta.secundario)
                                    .padding(.horizontal, 4)
                                    .background(paleta.superficie)
                                    .padding(.leading, 12)
                                    .offset(y: -8)
                                    .accessibilityHidden(true)
                            }
                        }
                        .allowsHitTesting(false)
                }
                .accessibilityIdentifier("cuenta-usuario")
            Text(controles ? "El nombre no puede contener caracteres de control."
                 : largo ? "El nombre puede tener hasta 30 caracteres." : "Hasta 30 caracteres.")
                .font(TerminalFuente.media.font(12))
                .foregroundStyle(controles || largo ? paleta.rojo : paleta.secundario)
                .padding(.horizontal, 16)
            let habilitado = !limpio.isEmpty && limpio != usuario.username && !controles && !largo && !trabajando
            Button {
                ejecutar {
                    try await cuenta.guardarUsuario(limpio)
                    editandoNombre = false
                }
            } label: {
                Text("Guardar nombre")
                    .font(TerminalFuente.seminegrita.font(14))
                    .foregroundStyle(habilitado ? tema.textoSobreAcento : paleta.secundario.opacity(0.55))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(habilitado ? paleta.azul : paleta.texto.opacity(0.12), in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!habilitado)
            .accessibilityIdentifier("cuenta-guardar-usuario")
            if editandoNombre {
                Button("Cancelar") {
                    nombre = usuario.username ?? ""
                    editandoNombre = false
                    error = nil
                }
                .buttonStyle(.plain)
                .font(TerminalFuente.seminegrita.font(14))
                .frame(maxWidth: .infinity, minHeight: 48)
                .overlay { Rectangle().strokeBorder(paleta.borde).allowsHitTesting(false) }
                .disabled(trabajando)
            } else {
                botonCerrarSesion
            }
        }
    }

    private func formularioNombreDiario(_ usuario: UsuarioCuvo) -> some View {
        let paleta = tema.paletaDiario
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        let controles = nombre.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
        let largo = limpio.count > 30
        let habilitado = !limpio.isEmpty && limpio != usuario.username && !largo && !controles && !trabajando
        return VStack(alignment: .leading, spacing: 12) {
            tituloCuentaTerminal
            Text(editandoNombre ? "Editar nombre público" : "Elige un nombre público para tu cuenta.")
                .foregroundStyle(paleta.secundario)
            TextField("Nombre público", text: $nombre)
                .textInputAutocapitalization(.words)
                .padding(.horizontal, 16)
                .frame(minHeight: 56)
                .overlay {
                    RoundedRectangle(cornerRadius: 5).strokeBorder(controles || largo ? paleta.acento(.bermellon) : paleta.borde)
                        .overlay(alignment: .topLeading) {
                            Text("Nombre público").font(.system(size: 12)).foregroundStyle(paleta.secundario)
                                .padding(.horizontal, 4).background(paleta.superficie).padding(.leading, 12).offset(y: -8)
                                .accessibilityHidden(true)
                        }
                        .allowsHitTesting(false)
                }
                .accessibilityIdentifier("cuenta-usuario")
            Text(controles ? "El nombre no puede contener caracteres de control."
                 : largo ? "El nombre puede tener hasta 30 caracteres." : "Hasta 30 caracteres.")
                .font(.system(size: 12))
                .foregroundStyle(controles || largo ? paleta.acento(.bermellon) : paleta.secundario)
                .padding(.horizontal, 16)
            Button("Guardar nombre") {
                ejecutar {
                    try await cuenta.guardarUsuario(limpio)
                    editandoNombre = false
                }
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, minHeight: 48)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(habilitado ? paleta.sobre(.bermellon) : paleta.secundario.opacity(0.55))
            .background(habilitado ? paleta.acento(.bermellon) : paleta.texto.opacity(0.12), in: Capsule())
            .contentShape(Capsule())
            .disabled(!habilitado)
            .accessibilityIdentifier("cuenta-guardar-usuario")
            if editandoNombre {
                Button("Cancelar") {
                    editandoNombre = false
                    nombre = usuario.username ?? ""
                    error = nil
                }
                .buttonStyle(BotonDiario(anchoCompleto: true))
                .disabled(trabajando)
            } else { botonCerrarSesion }
        }
    }

    private func formularioNombre(_ usuario: UsuarioCuvo) -> some View {
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        let controles = nombre.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
        let largo = limpio.count > 30
        let invalido = controles || largo
        let habilitado = !limpio.isEmpty && limpio != usuario.username && !invalido && !trabajando
        let colorError: Color = estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.peligro : (estiloPlumon ? plumon.rojo : .red))
        let tituloFont: Font = estiloHorizonte
            ? HorizonteTipografia.titulo(.title3, peso: .bold)
            : (estiloPlumon ? .system(size: 20, weight: .heavy, design: .rounded) : .system(size: 19, weight: .bold))
        return VStack(alignment: .leading, spacing: 12) {
            Text("Tu cuenta")
                .font(tituloFont)
                .foregroundStyle(textoPrincipal)
                .accessibilityAddTraits(.isHeader)
            Text(editandoNombre ? "Editar nombre público" : "Elige un nombre público para tu cuenta.")
                .font(.subheadline)
                .foregroundStyle(textoSecundario)
            VStack(alignment: .leading, spacing: 6) {
                Text("Nombre público")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(invalido ? colorError : textoSecundario)
                    .accessibilityHidden(true)
                TextField("Nombre público", text: $nombre)
                    .textInputAutocapitalization(.words)
                    .disabled(trabajando)
                    .accessibilityIdentifier("cuenta-usuario")
                    .estiloCampoCuenta(diseno: diseno, invalido: invalido)
                Text(controles ? "El nombre no puede contener caracteres de control."
                     : largo ? "El nombre puede tener hasta 30 caracteres." : "Hasta 30 caracteres.")
                    .font(.footnote)
                    .foregroundStyle(invalido ? colorError : textoSecundario)
            }
            boton("Guardar nombre", id: "cuenta-guardar-usuario", deshabilitado: !habilitado) {
                ejecutar {
                    try await cuenta.guardarUsuario(limpio)
                    editandoNombre = false
                }
            }
            if editandoNombre {
                botonCancelarEstandar(usuario)
            } else {
                botonCerrarSesion
            }
        }
    }

    private func botonCancelarEstandar(_ usuario: UsuarioCuvo) -> some View {
        Button {
            nombre = usuario.username ?? ""
            editandoNombre = false
            error = nil
        } label: {
            Text("Cancelar")
                .font(estiloRetro ? .system(.subheadline, design: .monospaced, weight: .bold) : .system(size: 15, weight: estiloPlumon ? .bold : .semibold))
                .foregroundStyle(textoPrincipal)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background {
                    if estiloRetro {
                        Color.clear.cajaRetro(paleta.papel, relieve: true, radio: 10, desplazamiento: 3)
                    } else if estiloHorizonte {
                        RoundedRectangle(cornerRadius: 14, style: .continuous).fill(horizonte.superficie)
                    } else if estiloPlumon {
                        RoundedRectangle(cornerRadius: 14, style: .continuous).fill(plumon.fondo)
                    }
                }
                .overlay {
                    if estiloPlumon {
                        PlumonCajaForma(semilla: 929, grosor: 2.4, radio: 14, irregularidad: 1.8)
                            .fill(plumon.tinta)
                            .allowsHitTesting(false)
                    } else if !estiloRetro {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(estiloHorizonte ? horizonte.borde : tema.texto.opacity(0.25), lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                }
                .padding(.trailing, estiloRetro ? 4 : 0)
                .padding(.bottom, estiloRetro ? 4 : 0)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(trabajando)
    }

    private var tituloCuentaTerminal: some View {
        Text("Tu cuenta")
            .font(.system(size: 18, weight: .bold))
            .accessibilityAddTraits(.isHeader)
    }

    private func perfilTerminal(_ usuario: UsuarioCuvo) -> some View {
        let paleta = tema.paletaTerminal
        let usuarioVisible = usuario.username ?? ""
        return VStack(alignment: .leading, spacing: 12) {
            tituloCuentaTerminal
            VStack(spacing: 8) {
                avatar(usuarioVisible)
                Text(usuarioVisible)
                    .font(.system(size: 20, weight: .bold))
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("cuenta-nombre-actual")
                Button {
                    nombre = usuarioVisible
                    error = nil
                    editandoNombre = true
                } label: {
                    Text("Editar nombre")
                        .font(TerminalFuente.media.font(14))
                        .foregroundStyle(paleta.azul)
                        .padding(.horizontal, 24)
                        .frame(minHeight: 40)
                        .overlay { Rectangle().strokeBorder(paleta.azul, lineWidth: 1) }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("cuenta-editar-usuario")
            }
            .frame(maxWidth: .infinity)
            paleta.texto.opacity(0.15).frame(height: 1)
            if let correo = usuario.email?.trimmingCharacters(in: .whitespacesAndNewlines),
               !correo.isEmpty, !correo.lowercased().hasSuffix("@identity.invalid") {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Correo electrónico")
                        .font(TerminalFuente.media.font(12))
                        .foregroundStyle(paleta.secundario)
                    Text(correo)
                        .font(TerminalFuente.media.font(14))
                        .textSelection(.enabled)
                        .accessibilityIdentifier("cuenta-correo-actual")
                }
            }
            metodosAcceso(usuario)
            botonCerrarSesion(perfil: true)
        }
    }

    private func perfilTicket(_ usuario: UsuarioCuvo) -> some View {
        let paleta = tema.paletaTicket
        let plano = tema.paletaPlano
        let acento = tema.esPlano ? plano.cian : paleta.acento
        let secundario = tema.esPlano ? plano.secundario : paleta.secundario
        let nombreVisible = usuario.username ?? ""
        return VStack(alignment: .leading, spacing: 14) {
            Text("Tu cuenta").font(tema.esPlano ? FuentePlano.titulo(20) : FuenteTicket.titulo(20)).accessibilityAddTraits(.isHeader)
            VStack(spacing: 9) {
                avatar(nombreVisible)
                Text(nombreVisible).font(tema.esPlano ? FuentePlano.titulo(22) : FuenteTicket.titulo(22)).accessibilityIdentifier("cuenta-nombre-actual")
                Button("Editar nombre") {
                    nombre = nombreVisible
                    error = nil
                    editandoNombre = true
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(acento)
                .padding(.horizontal, 24).frame(height: 40)
                .overlay { RoundedRectangle(cornerRadius: tema.esPlano ? 6 : 10).strokeBorder(acento).allowsHitTesting(false) }
                .buttonStyle(.plain)
                .accessibilityIdentifier("cuenta-editar-usuario")
            }
            .frame(maxWidth: .infinity)
            if tema.esPlano { ReglaPlano(borde: plano.bordeSuave, acento: plano.cian) }
            else { PerforacionTicket(color: paleta.borde.opacity(0.58)) }
            if let correo = usuario.email?.trimmingCharacters(in: .whitespacesAndNewlines),
               !correo.isEmpty, !correo.lowercased().hasSuffix("@identity.invalid") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Correo electrónico").font(.system(size: 12, weight: .semibold)).foregroundStyle(secundario)
                    Text(correo).font(.system(size: 14, weight: .medium)).textSelection(.enabled)
                        .accessibilityIdentifier("cuenta-correo-actual")
                }
            }
            metodosAcceso(usuario)
            botonCerrarSesion(perfil: true)
        }
    }

    private func formularioNombreTicket(_ usuario: UsuarioCuvo) -> some View {
        let paleta = tema.paletaTicket
        let plano = tema.paletaPlano
        let colorError = tema.esPlano ? plano.coral : paleta.tinta(.coral)
        let secundario = tema.esPlano ? plano.secundario : paleta.secundario
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        let controles = nombre.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
        let largo = limpio.count > 30
        let invalido = controles || largo
        let habilitado = !limpio.isEmpty && limpio != usuario.username && !invalido && !trabajando
        let ayuda: LocalizedStringKey = controles ? "El nombre no puede contener caracteres de control."
            : largo ? "El nombre puede tener hasta 30 caracteres." : "Hasta 30 caracteres."
        return VStack(alignment: .leading, spacing: 12) {
            Text("Tu cuenta").font(tema.esPlano ? FuentePlano.titulo(20) : FuenteTicket.titulo(20)).accessibilityAddTraits(.isHeader)
            Text(editandoNombre ? "Editar nombre público" : "Elige un nombre público para tu cuenta.")
                .font(.subheadline)
                .foregroundStyle(secundario)
            VStack(alignment: .leading, spacing: 6) {
                Text("Nombre público")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(invalido ? colorError : secundario)
                    .accessibilityHidden(true)
                TextField("Nombre público", text: $nombre)
                    .textInputAutocapitalization(.words)
                    .disabled(trabajando)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                    .frame(minHeight: 50)
                    .background {
                        if tema.esPlano {
                            Color.clear.placaPlano(plano, fondo: plano.superficie, borde: invalido ? plano.coral : plano.borde, corte: 8, grosor: 1.4)
                        } else {
                            Color.clear.marcoTicket(paleta, corte: .recibo(doble: true), fondo: paleta.superficie, borde: invalido ? colorError : paleta.borde)
                        }
                    }
                    .accessibilityIdentifier("cuenta-usuario")
                Text(ayuda)
                    .font(.footnote)
                    .foregroundStyle(invalido ? colorError : secundario)
            }
            if tema.esPlano {
                Button {
                    ejecutar {
                        try await cuenta.guardarUsuario(limpio)
                        editandoNombre = false
                    }
                } label: {
                    Text("Guardar nombre")
                }
                .buttonStyle(BotonPlano(color: plano.cian, relleno: true, mayusculas: false, anchoCompleto: true))
                .disabled(!habilitado)
                .accessibilityIdentifier("cuenta-guardar-usuario")
                if editandoNombre {
                    Button {
                        nombre = usuario.username ?? ""
                        editandoNombre = false
                        error = nil
                    } label: {
                        Text("Cancelar")
                    }
                    .buttonStyle(BotonPlano(color: plano.cian, relleno: false, mayusculas: false, anchoCompleto: true))
                    .disabled(trabajando)
                } else { botonCerrarSesion }
            } else {
                Button {
                    ejecutar {
                        try await cuenta.guardarUsuario(limpio)
                        editandoNombre = false
                    }
                } label: {
                    Text("Guardar nombre")
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(BotonTicket(tinta: .teal, relleno: true))
                .disabled(!habilitado)
                .accessibilityIdentifier("cuenta-guardar-usuario")
                if editandoNombre {
                    Button {
                        nombre = usuario.username ?? ""
                        editandoNombre = false
                        error = nil
                    } label: {
                        Text("Cancelar")
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(BotonTicket(tinta: .coral, relleno: false))
                    .disabled(trabajando)
                } else { botonCerrarSesion }
            }
        }
    }

    private func perfilArcade(_ usuario: UsuarioCuvo) -> some View {
        let paleta = tema.paletaArcade
        let visible = usuario.username ?? ""
        return VStack(alignment: .leading, spacing: 12) {
            Text("Tu cuenta").font(FuenteArcade.pixel(17)).textCase(.uppercase).accessibilityAddTraits(.isHeader)
            VStack(spacing: 8) {
                avatar(visible)
                Text(visible).font(FuenteArcade.pixel(20)).accessibilityIdentifier("cuenta-nombre-actual")
                Button("Editar nombre") {
                    nombre = visible
                    error = nil
                    editandoNombre = true
                }
                .buttonStyle(BotonRectangularArcade(acento: .cian, anchoCompleto: false, alto: 40))
                .accessibilityIdentifier("cuenta-editar-usuario")
            }
            .frame(maxWidth: .infinity)
            DivisorPelletsArcade(color: paleta.borde.opacity(0.45))
            if let correo = usuario.email?.trimmingCharacters(in: .whitespacesAndNewlines),
               !correo.isEmpty, !correo.lowercased().hasSuffix("@identity.invalid") {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Correo electrónico").font(.system(size: 12)).foregroundStyle(paleta.secundario)
                    Text(correo).font(.system(size: 14)).textSelection(.enabled)
                        .accessibilityIdentifier("cuenta-correo-actual")
                }
            }
            metodosAcceso(usuario)
            botonCerrarSesion(perfil: true)
        }
    }

    private func formularioNombreArcade(_ usuario: UsuarioCuvo) -> some View {
        let paleta = tema.paletaArcade
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        let controles = nombre.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
        let largo = limpio.count > 30
        let invalido = largo || controles
        let habilitado = !limpio.isEmpty && !invalido && limpio != usuario.username && !trabajando
        return VStack(alignment: .leading, spacing: 12) {
            Text("Tu cuenta").font(FuenteArcade.pixel(17)).textCase(.uppercase).accessibilityAddTraits(.isHeader)
            Text(editandoNombre ? "Editar nombre público" : "Elige un nombre público para tu cuenta.")
                .font(.subheadline)
                .foregroundStyle(paleta.secundario)
            VStack(alignment: .leading, spacing: 6) {
                Text("Nombre público")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(invalido ? paleta.tinta(.rojo) : paleta.secundario)
                    .accessibilityHidden(true)
                TextField("Nombre público", text: $nombre)
                    .textInputAutocapitalization(.words)
                    .disabled(trabajando)
                    .padding(14)
                    .frame(minHeight: 50)
                    .marcoArcade(paleta, fondo: paleta.profunda, borde: invalido ? paleta.tinta(.rojo) : paleta.borde)
                    .accessibilityIdentifier("cuenta-usuario")
                Text(controles ? "El nombre no puede contener caracteres de control."
                     : largo ? "El nombre puede tener hasta 30 caracteres." : "Hasta 30 caracteres.")
                    .font(.footnote).foregroundStyle(invalido ? paleta.tinta(.rojo) : paleta.secundario)
            }
            Button {
                ejecutar {
                    try await cuenta.guardarUsuario(limpio)
                    editandoNombre = false
                }
            } label: {
                Text("Guardar nombre")
                    .textCase(.uppercase)
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(BotonArcade(anchoCompleto: true))
            .disabled(!habilitado)
            .accessibilityIdentifier("cuenta-guardar-usuario")
            if editandoNombre {
                Button {
                    nombre = usuario.username ?? ""
                    editandoNombre = false
                    error = nil
                } label: {
                    Text("Cancelar")
                        .textCase(.uppercase)
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(BotonArcade(tinta: .rojo, relleno: false, anchoCompleto: true))
                .disabled(trabajando)
            } else { botonCerrarSesion }
        }
    }

    private func perfilDiario(_ usuario: UsuarioCuvo) -> some View {
        let paleta = tema.paletaDiario
        let visible = usuario.username ?? ""
        return VStack(alignment: .leading, spacing: 12) {
            tituloCuentaTerminal
            VStack(spacing: 8) {
                avatar(visible)
                Text(visible)
                    .font(.system(size: 20, weight: .bold))
                    .accessibilityIdentifier("cuenta-nombre-actual")
                Button("Editar nombre") {
                    nombre = visible
                    error = nil
                    editandoNombre = true
                }
                .buttonStyle(.plain)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(tema.acento)
                .padding(.horizontal, 24)
                .frame(minHeight: 40)
                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(tema.acento).allowsHitTesting(false) }
                .accessibilityIdentifier("cuenta-editar-usuario")
            }
            .frame(maxWidth: .infinity)
            paleta.regla.frame(height: 1)
            if let correo = usuario.email?.trimmingCharacters(in: .whitespacesAndNewlines),
               !correo.isEmpty, !correo.lowercased().hasSuffix("@identity.invalid") {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Correo electrónico").font(.system(size: 12)).foregroundStyle(paleta.secundario)
                    Text(correo).font(.system(size: 14)).textSelection(.enabled)
                        .accessibilityIdentifier("cuenta-correo-actual")
                }
            }
            metodosAcceso(usuario)
            botonCerrarSesion(perfil: true)
        }
    }

    private func perfil(_ usuario: UsuarioCuvo) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Tu cuenta")
                .font(estiloHorizonte ? HorizonteTipografia.titulo(.title3, peso: .bold) : (estiloPlumon ? PlumonTipografia.titulo(.title3, peso: .bold) : .system(size: 19, weight: .bold)))
                .foregroundStyle(textoPrincipal)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 10) {
                avatar(usuario.username ?? "")

                Text(usuario.username ?? "")
                    .font(estiloHorizonte ? HorizonteTipografia.titulo(.title3, peso: .bold) : (estiloPlumon ? PlumonTipografia.titulo(.title3, peso: .bold) : .system(size: 20, weight: .bold)))
                    .foregroundStyle(textoPrincipal)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("cuenta-nombre-actual")

                Button {
                    nombre = usuario.username ?? ""
                    error = nil
                    editandoNombre = true
                } label: {
                    Text("Editar nombre")
                        .font(.system(size: 14, weight: estiloPlumon ? .bold : .semibold))
                        .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? plumon.azul : tema.acento)))
                        .padding(.horizontal, 24)
                        .frame(minHeight: 40)
                        .background(estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.acento.opacity(0.12) : (estiloPlumon ? plumon.fondo : .clear)), in: RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12, style: .continuous))
                        .background {
                            if estiloRetro {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(paleta.sombra)
                                    .offset(x: 2, y: 3)
                            }
                        }
                        .overlay {
                            if estiloRetro {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(paleta.linea, lineWidth: 1.6)
                            } else if estiloHorizonte {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(horizonte.acento.opacity(0.45), lineWidth: 1)
                            } else if estiloPlumon {
                                PlumonCajaForma(semilla: 915, grosor: 2.3, radio: 12, irregularidad: 1.8)
                                    .fill(plumon.azul)
                            } else {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(tema.acento, lineWidth: 1)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("cuenta-editar-usuario")
            }
            .frame(maxWidth: .infinity)

            if estiloPlumon {
                PlumonDivisorTrazo(semilla: 919, grosor: 2.0, corto: false)
            } else {
                Rectangle()
                    .fill(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : tema.texto.opacity(0.14)))
                    .frame(height: estiloRetro ? 1.5 : 1)
                    .accessibilityHidden(true)
            }

            if let correo = usuario.email?.trimmingCharacters(in: .whitespacesAndNewlines),
               !correo.isEmpty, !correo.lowercased().hasSuffix("@identity.invalid") {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Correo electrónico")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(textoSecundario)
                    Text(correo)
                        .font(.subheadline)
                        .foregroundStyle(textoPrincipal)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .accessibilityIdentifier("cuenta-correo-actual")
                }
            }

            metodosAcceso(usuario)

            botonCerrarSesion(perfil: true)
        }
    }

    @ViewBuilder
    private func avatar(_ nombre: String) -> some View {
        let iniciales = nombre.split(whereSeparator: \.isWhitespace).prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
        let textoBase = Text(iniciales)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(width: 76, height: 76)
            .accessibilityHidden(true)
        let texto = textoBase
            .font(.system(size: 27, weight: .heavy, design: estiloRetro ? .monospaced : (estiloHorizonte ? .serif : .rounded)))

        switch diseno {
        case .retro:
            texto
                .foregroundStyle(paleta.tinta)
                .cajaRetro(paleta.naranja, radio: 8, desplazamiento: 4)
                .padding([.trailing, .bottom], 4)
        case .horizonte:
            texto
                .foregroundStyle(horizonte.acento)
                .background(horizonte.acento.opacity(0.14), in: Circle())
                .overlay { Circle().strokeBorder(horizonte.acento.opacity(0.35), lineWidth: 1) }
        case .plumon:
            texto
                .foregroundStyle(plumon.azul)
                .background(plumon.fondo, in: Circle())
                .overlay {
                    PlumonCirculoForma(semilla: 911, grosor: 3.2, vueltasExtra: 0.10)
                        .fill(plumon.azul)
                }
        case .terminal:
            texto
                .foregroundStyle(tema.acento)
                .background(tema.fondo)
                .overlay { Rectangle().strokeBorder(tema.acento) }
        case .plano:
            let p = tema.paletaPlano
            textoBase.font(FuentePlano.titulo(27)).foregroundStyle(p.cian)
                .placaPlano(p, fondo: p.suave(p.cian), borde: p.cian, corte: 8)
        case .ticket:
            textoBase.font(FuenteTicket.titulo(26))
                .foregroundStyle(tema.paletaTicket.tinta(.indigo))
                .marcoTicket(tema.paletaTicket, corte: .esquinas, fondo: tema.paletaTicket.suave(.indigo),
                             borde: tema.paletaTicket.tinta(.indigo), mordida: 4.5)
        case .arcade:
            textoBase.font(FuenteArcade.pixel(28))
                .foregroundStyle(tema.paletaArcade.tinta(.cian))
                .marcoArcade(tema.paletaArcade, fondo: tema.paletaArcade.suave(.cian),
                             borde: tema.paletaArcade.tinta(.cian), paso: 6, doble: true)
        case .diario:
            texto
                .foregroundStyle(tema.acento)
                .background(tema.paletaDiario.suave(.cobalto), in: RoundedRectangle(cornerRadius: 6))
                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(tema.paletaDiario.acento(.cobalto).opacity(0.65), lineWidth: 1.3) }
        case .clasico:
            texto
                .foregroundStyle(tema.acento)
                .background(tema.acento.opacity(0.13), in: Circle())
        }
    }

    private var botonCerrarSesion: some View {
        botonCerrarSesion(perfil: true)
    }

    private func botonCerrarSesion(perfil: Bool) -> some View {
        Button(role: .destructive) {
            ejecutar {
                try await cuenta.cerrarSesion()
                nombre = ""
            }
        } label: {
            if diseno == .terminal {
                Text("Cerrar sesión")
                    .font(TerminalFuente.seminegrita.font(14))
                    .foregroundStyle(tema.texto)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .overlay { Rectangle().strokeBorder(tema.linea).allowsHitTesting(false) }
                    .contentShape(Rectangle())
            } else if diseno == .plano {
                Text("Cerrar sesión").font(FuentePlano.titulo(15)).foregroundStyle(tema.paletaPlano.cian)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .placaPlano(tema.paletaPlano, fondo: .clear, corte: 6)
                    .contentShape(Rectangle())
            } else if diseno == .ticket {
                Text("Cerrar sesión").font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(tema.texto)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(tema.linea).allowsHitTesting(false) }
                    .contentShape(Rectangle())
            } else if diseno == .arcade {
                Text("Cerrar sesión").font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(tema.texto)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .overlay { Rectangle().strokeBorder(tema.paletaArcade.borde).allowsHitTesting(false) }
                    .contentShape(Rectangle())
            } else if diseno == .diario {
                Text("Cerrar sesión")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(tema.texto)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(tema.linea).allowsHitTesting(false) }
                    .contentShape(Rectangle())
            } else if perfil {
                Text("Cerrar sesión")
                    .font(.system(size: 14, weight: estiloPlumon ? .bold : .semibold))
                    .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.peligro : (estiloPlumon ? plumon.rojo : tema.texto)))
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .center)
                    .background(estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.superficie : (estiloPlumon ? plumon.fondo : .clear)), in: RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12, style: .continuous))
                    .background {
                        if estiloRetro {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(paleta.sombra)
                                .offset(x: 2, y: 3)
                        }
                    }
                    .overlay {
                        if estiloPlumon {
                            PlumonCajaForma(semilla: 929, grosor: 2.6, radio: 12, irregularidad: 1.9)
                                .fill(plumon.rojo)
                        } else {
                            RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12, style: .continuous)
                                .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.peligro.opacity(0.45) : tema.texto.opacity(0.35)), lineWidth: estiloRetro ? 1.6 : 1)
                        }
                    }
                    .contentShape(Rectangle())
            } else {
                Text("Cerrar sesión")
            }
        }
        .accessibilityIdentifier("cuenta-cerrar-sesion")
    }

    private func boton(_ titulo: LocalizedStringKey, id: String, deshabilitado: Bool = false, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            Text(titulo)
                .font(estiloRetro ? .system(.subheadline, design: .monospaced, weight: .bold) : .headline)
                .frame(maxWidth: .infinity, minHeight: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(BotonCuentaStyle(diseno: diseno))
        .disabled(deshabilitado)
        .accessibilityIdentifier(id)
    }

    private func ejecutar(_ operacion: @escaping @MainActor () async throws -> Void) {
        guard !trabajando else { return }
        error = nil
        trabajando = true
        Task {
            do {
                try await operacion()
            } catch ErrorCuenta.cancelado {
                self.error = nil
            } catch {
                self.error = error.localizedDescription
            }
            trabajando = false
        }
    }
}

private struct BotonCuentaStyle: ButtonStyle {
    let diseno: DisenoApp
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.isEnabled) private var habilitado

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        switch diseno {
        case .retro:
            configuration.label
                .foregroundStyle(habilitado ? paleta.tinta : paleta.secundario)
                .cajaRetro(
                    habilitado ? paleta.naranja : paleta.naranja.opacity(0.3),
                    relieve: habilitado && !configuration.isPressed,
                    radio: 10,
                    desplazamiento: 3
                )
                .offset(x: habilitado && configuration.isPressed ? 2 : 0,
                        y: habilitado && configuration.isPressed ? 2 : 0)
                .padding(.trailing, 4)
                .padding(.bottom, 4)
        case .horizonte:
            let fondo = habilitado ? horizonte.acento : horizonte.borde.opacity(0.45)
            let texto = habilitado ? horizonte.textoSobreAcento : horizonte.secundario
            configuration.label
                .foregroundStyle(texto)
                .background(fondo, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .opacity(configuration.isPressed ? 0.78 : 1)
        case .plumon:
            let trazo = habilitado ? plumon.azul : plumon.trazoMedio
            let texto = habilitado ? plumon.azul : plumon.secundario
            configuration.label
                .foregroundStyle(texto)
                .background(plumon.fondo, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    PlumonCajaForma(semilla: 927, grosor: 3.0, radio: 14, irregularidad: 2.0)
                        .fill(trazo)
                        .allowsHitTesting(false)
                }
                .opacity(habilitado && configuration.isPressed ? 0.68 : 1)
        case .plano:
            BotonPlano().makeBody(configuration: configuration)
        case .clasico, .terminal, .diario, .arcade, .ticket:
            let fondo = habilitado ? tema.acento : tema.texto.opacity(0.12)
            let texto = habilitado ? tema.textoSobreAcento : tema.texto.opacity(0.68)
            configuration.label
                .foregroundStyle(texto)
                .background(fondo, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .opacity(configuration.isPressed ? 0.75 : 1)
        }
    }
}

private extension View {
    @ViewBuilder
    func estiloCampoCuenta(diseno: DisenoApp, invalido: Bool = false) -> some View {
        modifier(CampoCuentaStyle(diseno: diseno, invalido: invalido))
    }

}

private struct CampoCuentaStyle: ViewModifier {
    let diseno: DisenoApp
    var invalido = false
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    func body(content: Content) -> some View {
        let radio: CGFloat = diseno == .retro ? 10 : 12
        let forma = RoundedRectangle(cornerRadius: radio, style: .continuous)
        let textoColor = diseno == .retro ? paleta.texto : (diseno == .horizonte ? horizonte.texto : (diseno == .plumon ? plumon.tinta : tema.texto))
        let tinte = diseno == .retro ? paleta.texto : (diseno == .horizonte ? horizonte.acento : (diseno == .plumon ? plumon.azul : tema.acento))
        let fondo = diseno == .retro ? paleta.papel : (diseno == .horizonte ? horizonte.superficieSolida : (diseno == .plumon ? plumon.fondo : tema.fondo))
        let colorError = diseno == .retro ? paleta.coral : (diseno == .horizonte ? horizonte.peligro : (diseno == .plumon ? plumon.rojo : .red))
        let borde = invalido ? colorError : (diseno == .retro ? paleta.linea : (diseno == .horizonte ? horizonte.borde : tema.texto.opacity(0.25)))

        content
            .textFieldStyle(.plain)
            .foregroundStyle(textoColor)
            .tint(tinte)
            .padding(.horizontal, 14)
            .frame(minHeight: 50)
            .background(fondo, in: forma)
            .background {
                if diseno == .retro {
                    forma.fill(paleta.sombra).offset(x: 2, y: 2)
                }
            }
            .overlay {
                if diseno == .plumon {
                    PlumonCajaForma(semilla: 923, grosor: 2.5, radio: radio, irregularidad: 1.9)
                        .fill(invalido ? plumon.rojo : plumon.tinta)
                        .allowsHitTesting(false)
                } else {
                    forma.strokeBorder(borde, lineWidth: diseno == .retro ? 1.6 : 1)
                        .allowsHitTesting(false)
                }
            }
    }
}
