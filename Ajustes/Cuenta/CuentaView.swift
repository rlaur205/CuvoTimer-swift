import SwiftUI
import UIKit

struct CuentaView: View {
    var diseno: DisenoApp = .clasico
    @EnvironmentObject private var cuenta: CuentaViewModel
    @Environment(\.dismiss) private var cerrar
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @State private var nombre = ""
    @State private var editandoNombre = false
    @State private var proveedorVinculado = false
    @State private var trabajando = false
    @State private var error: String?

    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }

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
            case .clasico:
                NavigationStack {
                    ScrollView {
                        contenido
                            .padding(20)
                            .frame(maxWidth: 550)
                            .frame(maxWidth: .infinity)
                    }
                    .background(tema.fondo)
                    .foregroundStyle(tema.texto)
                    .navigationTitle("Cuenta")
                    .navigationBarTitleDisplayMode(.inline)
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
                    formularioNombre
                } else {
                    perfil(usuario)
                }
            } else {
                inicioSesion
            }
            if let error {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.peligro : .red))
                    .accessibilityIdentifier("cuenta-error")
            }
            if trabajando {
                ProgressView()
                    .accessibilityLabel("Cargando")
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(estiloRetro ? 18 : 22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.superficie : tema.superficie), in: RoundedRectangle(cornerRadius: estiloRetro ? 14 : 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: estiloRetro ? 14 : 20, style: .continuous)
                .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : tema.texto.opacity(0.09)), lineWidth: estiloRetro ? 2 : 1)
        }
        .disabled(trabajando)
    }

    private func encabezado(_ titulo: LocalizedStringKey, icono: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icono)
                .font(.title3.weight(.semibold))
                .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.acento : tema.acento))
                .frame(width: 46, height: 46)
                .background(estiloRetro ? paleta.lavanda : (estiloHorizonte ? horizonte.acento.opacity(0.14) : tema.acento.opacity(0.13)), in: RoundedRectangle(cornerRadius: 14))
                .accessibilityHidden(true)
            Text(titulo)
                .font(estiloHorizonte ? HorizonteTipografia.titulo(.title2, peso: .bold) : .title2.bold())
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private func etiqueta(_ titulo: LocalizedStringKey) -> some View {
        Text(titulo)
            .font(.subheadline.weight(.semibold))
            .accessibilityHidden(true)
    }

    private var inicioSesion: some View {
        VStack(alignment: .leading, spacing: 16) {
            encabezado("Iniciar sesión", icono: "person.crop.circle")
            Text("Usa tu cuenta de Apple o Google para entrar o crear tu cuenta.")
                .font(.subheadline)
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
                }
                Text(tituloProveedor(proveedor, vincular: vincular))
                    .font(.headline)
            }
            .frame(maxWidth: .infinity, minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(proveedor == .apple ? Color.white : Color.black)
        .background(proveedor == .apple ? Color.black : Color.white, in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : tema.texto.opacity(0.3)), lineWidth: estiloRetro ? 1.6 : 1)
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

    private func perfil(_ usuario: UsuarioCuvo) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(spacing: 14) {
                avatar(usuario.username ?? "")

                Text(usuario.username ?? "")
                    .font(estiloHorizonte ? HorizonteTipografia.titulo(.title, peso: .bold) : .title.bold())
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("cuenta-nombre-actual")

                Button {
                    nombre = usuario.username ?? ""
                    error = nil
                    editandoNombre = true
                } label: {
                    Label("Editar usuario", systemImage: "pencil")
                        .font(estiloRetro ? .system(.subheadline, design: .monospaced, weight: .bold) : .subheadline.weight(.semibold))
                        .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.acento : tema.acento))
                        .padding(.horizontal, 16)
                        .frame(minHeight: 44)
                        .background(estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.acento.opacity(0.12) : tema.acento.opacity(0.10)), in: RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12))
                        .overlay {
                            if estiloRetro {
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(paleta.linea, lineWidth: 1.5)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("cuenta-editar-usuario")
            }
            .frame(maxWidth: .infinity)

            Rectangle()
                .fill(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : tema.texto.opacity(0.14)))
                .frame(height: estiloRetro ? 1.5 : 1)
                .accessibilityHidden(true)

            if let correo = usuario.email, !correo.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Correo electrónico")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : tema.texto.opacity(0.65)))
                    Text(correo)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .accessibilityIdentifier("cuenta-correo-actual")
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Vincular otra cuenta")
                    .font(estiloRetro ? .system(.headline, design: .monospaced, weight: .bold) : .headline)
                    .accessibilityAddTraits(.isHeader)
                botonProveedor(.apple, vincular: true)
                botonProveedor(.google, vincular: true)
                if proveedorVinculado {
                    Text("Cuenta vinculada correctamente.")
                        .font(.footnote)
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
            if perfil {
                Label("Cerrar sesión", systemImage: "rectangle.portrait.and.arrow.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.peligro : tema.texto))
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .center)
                    .background(estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.superficie : tema.superficie), in: RoundedRectangle(cornerRadius: estiloRetro ? 10 : 12))
                    .overlay {
                        RoundedRectangle(cornerRadius: estiloRetro ? 10 : 12)
                            .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.peligro.opacity(0.45) : tema.texto.opacity(0.35)), lineWidth: estiloRetro ? 1.6 : 1)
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
        case .clasico:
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

    func body(content: Content) -> some View {
        let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let textoColor = diseno == .retro ? paleta.texto : (diseno == .horizonte ? horizonte.texto : tema.texto)
        let tinte = diseno == .retro ? paleta.texto : (diseno == .horizonte ? horizonte.acento : tema.acento)
        let fondo = diseno == .retro ? paleta.fondo : (diseno == .horizonte ? horizonte.fondo : tema.fondo)
        let borde = diseno == .retro ? paleta.linea : (diseno == .horizonte ? horizonte.borde : tema.texto.opacity(0.25))

        content
            .textFieldStyle(.plain)
            .foregroundStyle(textoColor)
            .tint(tinte)
            .padding(.horizontal, 14)
            .frame(minHeight: 50)
            .background(fondo, in: forma)
            .overlay { forma.strokeBorder(borde, lineWidth: diseno == .retro ? 1.6 : 1) }
    }
}
