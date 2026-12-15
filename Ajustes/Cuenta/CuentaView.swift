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

    var body: some View {
        Group {
            switch diseno {
            case .retro:
                PanelRetro(titulo: "Cuenta") {
                    contenido
                }
            case .horizonte:
                HorizontePanel(titulo: "Cuenta", conPaisaje: true) {
                    contenido
                }
            case .plumon:
                PlumonPanel(titulo: "Cuenta") {
                    contenido
                }
            case .plano:
                VStack(spacing: 0) {
                    CabeceraPlano(titulo: "Cuenta") {
                        HerramientaPlano(titulo: "Cerrar", icono: "xmark", color: tema.paletaPlano.coral) { cerrar() }
                            .accessibilityIdentifier("cuenta-cerrar")
                    }
                    ScrollView { contenido.padding(16).frame(maxWidth: 550).frame(maxWidth: .infinity) }
                }
                .font(FuentePlano.cuerpo(16))
                .foregroundStyle(tema.texto).tint(tema.acento)
                .background { FondoPlano(paleta: tema.paletaPlano).ignoresSafeArea() }
            case .ticket:
                VStack(spacing: 0) {
                    CabeceraTicket(titulo: "Cuenta") {
                        BotonIconoTicket(titulo: "Cerrar", icono: "xmark") { cerrar() }
                            .accessibilityIdentifier("cuenta-cerrar")
                    }
                    ScrollView { contenido.padding(16).frame(maxWidth: 550).frame(maxWidth: .infinity) }
                }
                .foregroundStyle(tema.texto)
                .tint(tema.acento)
                .background { FondoTicket(paleta: tema.paletaTicket).ignoresSafeArea() }
            case .arcade:
                VStack(spacing: 0) {
                    CabeceraArcade(titulo: "Cuenta") {
                        ArcadePulsador(titulo: "Cerrar", icono: "xmark", tinta: .rojo) { cerrar() }
                            .accessibilityIdentifier("cuenta-cerrar")
                    }
                    ScrollView {
                        contenido.padding(16).frame(maxWidth: 550).frame(maxWidth: .infinity)
                    }
                }
                .foregroundStyle(tema.texto)
                .tint(tema.acento)
                .background { FondoArcade(paleta: tema.paletaArcade).ignoresSafeArea() }
            case .diario:
                VStack(spacing: 0) {
                    CabeceraDiario(titulo: "Cuenta") {
                        SelloDiario(titulo: "Cerrar", icono: "xmark", tinta: .bermellon, rellenoPapel: true) { cerrar() }
                            .accessibilityIdentifier("cuenta-cerrar")
                    }
                    ScrollView {
                        contenido.padding(16).frame(maxWidth: 550).frame(maxWidth: .infinity)
                    }
                }
                .foregroundStyle(tema.texto)
                .tint(tema.acento)
                .background { FondoPapelDiario(paleta: tema.paletaDiario).ignoresSafeArea() }
            case .clasico, .terminal:
                NavigationStack {
                    ScrollView {
                        contenido
                            .padding(.horizontal, diseno == .terminal ? 16 : 20)
                            .padding(.vertical, 20)
                            .frame(maxWidth: 550)
                            .frame(maxWidth: .infinity)
                    }
                    .background(tema.fondo)
                    .foregroundStyle(tema.texto)
                    .navigationTitle("Cuenta")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar(diseno == .terminal ? .hidden : .automatic, for: .navigationBar)
                    .safeAreaInset(edge: .top, spacing: 0) {
                        if diseno == .terminal {
                            PestanaTerminal(titulo: Text("Cuenta")) {
                                Button("Cerrar") { cerrar() }
                                    .font(TerminalFuente.media.font(12))
                                    .padding(.horizontal, 14)
                                    .frame(minHeight: 46)
                                    .foregroundStyle(tema.acento)
                                    .buttonStyle(.plain)
                                    .overlay(alignment: .leading) { tema.linea.frame(width: 1) }
                                    .accessibilityIdentifier("cuenta-cerrar")
                            }
                        }
                    }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cerrar") { cerrar() }
                                .accessibilityIdentifier("cuenta-cerrar")
                        }
                    }
                    .tint(tema.acento)
                }
            }
        }
        .interactiveDismissDisabled(trabajando)
        .onChange(of: cuenta.usuario?.id) { _, _ in
            proveedorVinculado = false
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
                    else { formularioNombre }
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
        .padding(diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano ? 16 : estiloRetro ? 18 : 22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(diseno == .arcade || diseno == .ticket || diseno == .plano ? .clear : estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.superficie : (estiloPlumon ? plumon.fondo : tema.superficie)), in: RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : diseno == .diario ? 6 : estiloRetro ? 14 : (estiloPlumon ? 18 : 20), style: .continuous))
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
        HStack(spacing: 12) {
            Group {
                if diseno == .terminal {
                    GlifoTerminal(sistema: icono, tamano: 22)
                } else {
                    Image(systemName: icono).font(.title3.weight(.semibold))
                }
            }
                .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? plumon.azul : tema.acento)))
                .frame(width: 46, height: 46)
                .background(diseno == .terminal ? tema.fondo : estiloRetro ? paleta.lavanda : (estiloHorizonte ? horizonte.acento.opacity(0.14) : (estiloPlumon ? plumon.fondo : tema.acento.opacity(0.13))), in: RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : 14))
                .overlay {
                    if diseno == .terminal {
                        Rectangle().strokeBorder(tema.acento, lineWidth: 1)
                    } else if estiloPlumon {
                        PlumonCajaForma(semilla: 905, grosor: 2.5, radio: 12, irregularidad: 1.8)
                            .fill(plumon.azul)
                    }
                }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo)
                    .font(diseno == .terminal ? .system(size: 18, weight: .bold) : estiloHorizonte ? HorizonteTipografia.titulo(.title2, peso: .bold) : (estiloPlumon ? PlumonTipografia.titulo(.title2, peso: .bold) : .title2.bold()))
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
        VStack(alignment: .leading, spacing: diseno == .terminal ? 12 : 16) {
            encabezado("Iniciar sesión", icono: "person.crop.circle")
            Text("Usa tu cuenta de Apple o Google para entrar o crear tu cuenta.")
                .font(diseno == .terminal ? TerminalFuente.media.font(16) : .subheadline)
                .foregroundStyle(diseno == .terminal ? tema.paletaTerminal.secundario : tema.texto)
            botonProveedor(.apple, vincular: false)
            botonProveedor(.google, vincular: false)
        }
    }

    private func botonProveedor(_ proveedor: ProveedorCuenta, vincular: Bool) -> some View {
        Button {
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
                } else if diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano {
                    Image("MarcaGoogle")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 19, height: 19)
                        .accessibilityHidden(true)
                }
                Text(tituloProveedor(proveedor, vincular: vincular))
                    .font(diseno == .ticket || diseno == .plano ? .system(size: 14, weight: .medium) : diseno == .terminal ? (proveedor == .apple ? TerminalFuente.seminegrita.font(14) : .system(size: 14, weight: .medium)) : .headline)
            }
            .frame(maxWidth: .infinity, minHeight: diseno == .terminal ? 48 : 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(proveedor == .apple ? Color.white : Color.black)
        .background(proveedor == .apple ? Color.black : Color.white, in: RoundedRectangle(cornerRadius: diseno == .terminal || diseno == .arcade ? 0 : diseno == .diario || diseno == .plano ? 6 : diseno == .ticket ? 10 : 12))
        .overlay {
            RoundedRectangle(cornerRadius: diseno == .terminal || diseno == .arcade ? 0 : diseno == .diario || diseno == .plano ? 6 : diseno == .ticket ? 10 : 12)
                .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : (estiloPlumon ? plumon.tinta.opacity(0.65) : tema.texto.opacity(0.3))), lineWidth: (estiloRetro || estiloPlumon) ? 1.6 : 1)
        }
        .accessibilityIdentifier(proveedor == .apple ? "cuenta-apple" : "cuenta-google")
    }

    private func tituloProveedor(_ proveedor: ProveedorCuenta, vincular: Bool) -> LocalizedStringKey {
        switch (proveedor, vincular) {
        case (.apple, false): return "Continuar con Apple"
        case (.google, false): return "Continuar con Google"
        case (.apple, true): return "Vincular Apple"
        case (.google, true): return diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano ? "Vincular con Google" : "Vincular Google"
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
                 : largo ? "El nombre puede tener hasta 30 caracteres." : "Hasta 30 caracteres")
                .font(TerminalFuente.media.font(12))
                .foregroundStyle(controles || largo ? paleta.rojo : paleta.secundario)
                .padding(.horizontal, 16)
            let habilitado = !limpio.isEmpty && limpio != usuario.username && !controles && !largo
            Button {
                ejecutar {
                    try await cuenta.guardarUsuario(limpio)
                    editandoNombre = false
                }
            } label: {
                Text("Guardar nombre")
                    .font(TerminalFuente.seminegrita.font(14))
                    .foregroundStyle(habilitado ? tema.textoSobreAcento : paleta.secundario.opacity(0.55))
                    .frame(maxWidth: .infinity, minHeight: 40)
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
        let habilitado = !limpio.isEmpty && limpio != usuario.username && !largo && !controles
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
            .frame(maxWidth: .infinity, minHeight: 40)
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
            } else { botonCerrarSesion }
        }
    }

    private var formularioNombre: some View {
        VStack(alignment: .leading, spacing: 14) {
            encabezado(editandoNombre ? "Editar usuario" : "Elige tu usuario", icono: "person.text.rectangle")
            Text("Este nombre aparecerá en las salas y los resultados.")
                .font(.subheadline)
            etiqueta("Usuario")
            TextField("Usuario", text: $nombre)
                .textInputAutocapitalization(.words)
                .accessibilityIdentifier("cuenta-usuario")
                .estiloCampoCuenta(diseno: diseno)
            boton("Guardar", id: "cuenta-guardar-usuario", deshabilitado: nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                ejecutar {
                    try await cuenta.guardarUsuario(nombre.trimmingCharacters(in: .whitespacesAndNewlines))
                    editandoNombre = false
                }
            }
            if editandoNombre {
                Button("Cancelar") {
                    editandoNombre = false
                    error = nil
                }
            } else {
                botonCerrarSesion
            }
        }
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
            Menu {
                Button("Vincular Apple") { vincularAppleTerminal() }
            } label: {
                Text("Vincular otra cuenta")
                    .font(TerminalFuente.negrita.font(16))
                    .foregroundStyle(paleta.texto)
            }
            .buttonStyle(.plain)
            botonProveedor(.google, vincular: true)
            if proveedorVinculado {
                Text("Cuenta vinculada correctamente.")
                    .font(TerminalFuente.media.font(12))
                    .foregroundStyle(paleta.verde)
            }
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
                .padding(.horizontal, 23).frame(height: 38)
                .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(acento).allowsHitTesting(false) }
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
            Menu {
                Button("Vincular Apple") { vincularAppleTerminal() }
            } label: {
                Text("Vincular otra cuenta").font(.system(size: 16, weight: .bold)).foregroundStyle(tema.texto)
            }
            .buttonStyle(.plain)
            botonProveedor(.google, vincular: true)
            if proveedorVinculado {
                Text("Cuenta vinculada correctamente.").font(.footnote).foregroundStyle(tema.esPlano ? plano.esmeralda : paleta.tinta(.teal))
            }
            botonCerrarSesion(perfil: true)
        }
    }

    private func formularioNombreTicket(_ usuario: UsuarioCuvo) -> some View {
        let paleta = tema.paletaTicket
        let plano = tema.paletaPlano
        let acento = tema.esPlano ? plano.cian : paleta.acento
        let secundario = tema.esPlano ? plano.secundario : paleta.secundario
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        let invalido = limpio.count > 30 || nombre.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
        return VStack(alignment: .leading, spacing: 12) {
            Text("Tu cuenta").font(tema.esPlano ? FuentePlano.titulo(20) : FuenteTicket.titulo(20)).accessibilityAddTraits(.isHeader)
            Text(editandoNombre ? "Editar nombre público" : "Elige un nombre público para tu cuenta.").foregroundStyle(secundario)
            TextField("Nombre público", text: $nombre).textInputAutocapitalization(.words)
                .padding(14).background {
                    if tema.esPlano { Color.clear.placaPlano(plano, borde: invalido ? plano.coral : nil) }
                    else { Color.clear.marcoTicket(paleta, corte: .recibo(doble: true), borde: invalido ? acento : nil) }
                }
                .accessibilityIdentifier("cuenta-usuario")
            Text(invalido ? "Introduce un nombre válido de hasta 30 caracteres." : "Hasta 30 caracteres.")
                .font(.footnote).foregroundStyle(invalido ? acento : secundario)
            Button {
                ejecutar {
                    try await cuenta.guardarUsuario(limpio)
                    editandoNombre = false
                }
            } label: { Text("Guardar nombre").frame(maxWidth: .infinity) }
                .buttonStyle(BotonCuentaEditorial(plano: tema.esPlano, principal: true))
                .disabled(limpio.isEmpty || invalido || limpio == usuario.username)
                .accessibilityIdentifier("cuenta-guardar-usuario")
            if editandoNombre {
                Button("Cancelar") {
                    nombre = usuario.username ?? ""
                    editandoNombre = false
                    error = nil
                }
                .buttonStyle(BotonCuentaEditorial(plano: tema.esPlano, principal: false))
            } else { botonCerrarSesion }
        }
    }

    private func perfilArcade(_ usuario: UsuarioCuvo) -> some View {
        let paleta = tema.paletaArcade
        let visible = usuario.username ?? ""
        return VStack(alignment: .leading, spacing: 12) {
            Text("Tu cuenta").font(FuenteArcade.pixel(17)).accessibilityAddTraits(.isHeader)
            VStack(spacing: 8) {
                avatar(visible)
                Text(visible).font(FuenteArcade.pixel(20)).accessibilityIdentifier("cuenta-nombre-actual")
                Button("Editar nombre") {
                    nombre = visible
                    error = nil
                    editandoNombre = true
                }
                .buttonStyle(BotonRectangularArcade(acento: .amarillo, anchoCompleto: false, alto: 38))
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
            Menu {
                Button("Vincular Apple") { vincularAppleTerminal() }
            } label: {
                Text("Vincular otra cuenta").font(.system(size: 15, weight: .bold)).foregroundStyle(paleta.texto)
            }
            .buttonStyle(.plain)
            botonProveedor(.google, vincular: true)
            if proveedorVinculado {
                Text("Cuenta vinculada correctamente.").font(.footnote).foregroundStyle(paleta.tinta(.verde))
            }
            botonCerrarSesion(perfil: true)
        }
    }

    private func formularioNombreArcade(_ usuario: UsuarioCuvo) -> some View {
        let paleta = tema.paletaArcade
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        let largo = limpio.count > 30
        let invalido = largo || nombre.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
        return VStack(alignment: .leading, spacing: 12) {
            Text("Tu cuenta").font(FuenteArcade.pixel(17)).accessibilityAddTraits(.isHeader)
            Text(editandoNombre ? "Editar nombre público" : "Elige un nombre público para tu cuenta.")
                .foregroundStyle(paleta.secundario)
            TextField("Nombre público", text: $nombre)
                .textInputAutocapitalization(.words)
                .padding(14)
                .marcoArcade(paleta, fondo: paleta.profunda, borde: invalido ? paleta.tinta(.rojo) : paleta.borde)
                .accessibilityIdentifier("cuenta-usuario")
            Text(largo ? "El nombre puede tener hasta 30 caracteres." :
                 invalido ? "El nombre no puede contener caracteres de control." : "Hasta 30 caracteres.")
                .font(.footnote).foregroundStyle(invalido ? paleta.tinta(.rojo) : paleta.secundario)
            Button("Guardar nombre") {
                ejecutar {
                    try await cuenta.guardarUsuario(limpio)
                    editandoNombre = false
                }
            }
            .buttonStyle(BotonArcade(anchoCompleto: true))
            .disabled(limpio.isEmpty || invalido || limpio == usuario.username)
            .accessibilityIdentifier("cuenta-guardar-usuario")
            if editandoNombre {
                Button("Cancelar") {
                    nombre = usuario.username ?? ""
                    editandoNombre = false
                    error = nil
                }
                .buttonStyle(BotonArcade(tinta: .rojo, relleno: false, anchoCompleto: true))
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
            Menu {
                Button("Vincular Apple") { vincularAppleTerminal() }
            } label: {
                Text("Vincular otra cuenta").font(.system(size: 16, weight: .bold))
                    .foregroundStyle(paleta.texto)
            }
            .buttonStyle(.plain)
            botonProveedor(.google, vincular: true)
            if proveedorVinculado {
                Text("Cuenta vinculada correctamente.").font(.footnote).foregroundStyle(paleta.acento(.esmeralda))
            }
            botonCerrarSesion(perfil: true)
        }
    }

    private func vincularAppleTerminal() {
        ejecutar {
            try await cuenta.vincular(.apple)
            proveedorVinculado = true
        }
    }

    private func perfil(_ usuario: UsuarioCuvo) -> some View {
        VStack(alignment: .leading, spacing: diseno == .terminal ? 12 : 24) {
            VStack(spacing: diseno == .terminal ? 8 : 14) {
                avatar(usuario.username ?? "")

                Text(usuario.username ?? "")
                    .font(estiloHorizonte ? HorizonteTipografia.titulo(.title, peso: .bold) : (estiloPlumon ? PlumonTipografia.titulo(.title, peso: .bold) : .title.bold()))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("cuenta-nombre-actual")

                Button {
                    nombre = usuario.username ?? ""
                    error = nil
                    editandoNombre = true
                } label: {
                    Group {
                        if diseno == .terminal { Text("Editar nombre") }
                        else { Label("Editar usuario", systemImage: "pencil") }
                    }
                        .font(estiloRetro ? .system(.subheadline, design: .monospaced, weight: .bold) : .subheadline.weight(.semibold))
                        .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? plumon.azul : tema.acento)))
                        .padding(.horizontal, 16)
                        .frame(minHeight: 44)
                        .background(estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.acento.opacity(0.12) : (estiloPlumon ? plumon.fondo : tema.acento.opacity(diseno == .terminal ? 0 : 0.10))), in: RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : estiloRetro ? 8 : 12))
                        .overlay {
                            if diseno == .terminal {
                                Rectangle().strokeBorder(tema.acento)
                            } else if estiloRetro {
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(paleta.linea, lineWidth: 1.5)
                            } else if estiloPlumon {
                                PlumonCajaForma(semilla: 915, grosor: 2.5, radio: 12, irregularidad: 1.9)
                                    .fill(plumon.azul)
                            }
                        }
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

            if let correo = usuario.email, !correo.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Correo electrónico")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : (estiloPlumon ? plumon.secundario : tema.texto.opacity(0.65))))
                    Text(correo)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .accessibilityIdentifier("cuenta-correo-actual")
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Vincular otra cuenta")
                    .font(estiloRetro ? .system(.headline, design: .monospaced, weight: .bold) : (estiloPlumon ? PlumonTipografia.titulo(.headline, peso: .bold) : .headline))
                    .accessibilityAddTraits(.isHeader)
                botonProveedor(.apple, vincular: true)
                botonProveedor(.google, vincular: true)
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
                            .font(.footnote)
                    }
                }
            }

            botonCerrarSesion(perfil: true)
        }
    }

    @ViewBuilder
    private func avatar(_ nombre: String) -> some View {
        let iniciales = nombre.split(whereSeparator: \.isWhitespace).prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
        let texto = Text(iniciales)
            .font(.system(size: 27, weight: .heavy, design: estiloRetro ? .monospaced : (estiloHorizonte ? .serif : .rounded)))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(width: 76, height: 76)
            .accessibilityHidden(true)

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
            texto.font(FuentePlano.titulo(27)).foregroundStyle(p.cian)
                .placaPlano(p, fondo: p.suave(p.cian), borde: p.cian, corte: 8)
        case .ticket:
            texto.font(FuenteTicket.titulo(26))
                .foregroundStyle(tema.paletaTicket.tinta(.indigo))
                .marcoTicket(tema.paletaTicket, corte: .esquinas, fondo: tema.paletaTicket.suave(.indigo),
                             borde: tema.paletaTicket.tinta(.indigo), mordida: 4.5)
        case .arcade:
            texto.font(FuenteArcade.pixel(26))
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
        botonCerrarSesion(perfil: false)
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
                    .frame(maxWidth: .infinity, minHeight: 46)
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
                    Label("Cerrar sesión", systemImage: "rectangle.portrait.and.arrow.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.peligro : (estiloPlumon ? plumon.rojo : tema.texto)))
                        .padding(.horizontal, 14)
                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .center)
                        .background(estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.superficie : (estiloPlumon ? plumon.fondo : tema.superficie)), in: RoundedRectangle(cornerRadius: estiloRetro ? 10 : 12))
                        .overlay {
                            if estiloPlumon {
                                PlumonCajaForma(semilla: 929, grosor: 2.6, radio: 12, irregularidad: 1.9)
                                    .fill(plumon.rojo)
                            } else {
                                RoundedRectangle(cornerRadius: estiloRetro ? 10 : 12)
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
    func estiloCampoCuenta(diseno: DisenoApp) -> some View {
        modifier(CampoCuentaStyle(diseno: diseno))
    }

}

private struct CampoCuentaStyle: ViewModifier {
    let diseno: DisenoApp
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    func body(content: Content) -> some View {
        let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let textoColor = diseno == .retro ? paleta.texto : (diseno == .horizonte ? horizonte.texto : (diseno == .plumon ? plumon.tinta : tema.texto))
        let tinte = diseno == .retro ? paleta.texto : (diseno == .horizonte ? horizonte.acento : (diseno == .plumon ? plumon.azul : tema.acento))
        let fondo = diseno == .retro ? paleta.fondo : (diseno == .horizonte ? horizonte.fondo : (diseno == .plumon ? plumon.fondo : tema.fondo))
        let borde = diseno == .retro ? paleta.linea : (diseno == .horizonte ? horizonte.borde : tema.texto.opacity(0.25))

        content
            .textFieldStyle(.plain)
            .foregroundStyle(textoColor)
            .tint(tinte)
            .padding(.horizontal, 14)
            .frame(minHeight: 50)
            .background(fondo, in: forma)
            .overlay {
                if diseno == .plumon {
                    PlumonCajaForma(semilla: 923, grosor: 2.5, radio: 12, irregularidad: 1.9)
                        .fill(plumon.tinta)
                        .allowsHitTesting(false)
                } else {
                    forma.strokeBorder(borde, lineWidth: diseno == .retro ? 1.6 : 1)
                }
            }
    }
}


private struct BotonCuentaEditorial: ButtonStyle {
    let plano: Bool
    let principal: Bool

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if plano {
            BotonPlano(relleno: principal, mayusculas: false).makeBody(configuration: configuration)
        } else {
            BotonTicket(tinta: principal ? .teal : .coral, relleno: principal).makeBody(configuration: configuration)
        }
    }
}
