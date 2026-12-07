import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct CuentaView: View {
    var estiloRetro = false
    @EnvironmentObject private var cuenta: CuentaViewModel
    @Environment(\.dismiss) private var cerrar
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @State private var correo = ""
    @State private var codigo = ""
    @State private var nombre = ""
    @State private var desafio: DesafioCuenta?
    @State private var editandoNombre = false
    @State private var cambiandoCorreo = false
    @State private var correoNuevo = ""
    @State private var desafioCorreoNuevo: DesafioCuenta?
    @State private var codigoCorreoNuevo = ""
    @State private var correoActualizado = false
    @State private var confirmarCodigoRecuperacion = false
    @State private var codigoGenerado: String?
    @State private var codigoCopiado = false
    @State private var recuperandoCuenta = false
    @State private var codigoRespaldo = ""
    @State private var correoRecuperacion = ""
    @State private var desafioRecuperacion: DesafioCuenta?
    @State private var codigoVerificacionRecuperacion = ""
    @State private var trabajando = false
    @State private var error: String?

    var body: some View {
        Group {
            if estiloRetro {
                PanelRetro(titulo: "Cuenta") {
                    contenido
                }
            } else {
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
        .confirmationDialog("Generar un nuevo código reemplazará el anterior.", isPresented: $confirmarCodigoRecuperacion, titleVisibility: .visible) {
            Button("Generar código") {
                ejecutar {
                    codigoGenerado = try await cuenta.generarCodigoRecuperacion()
                    codigoCopiado = false
                }
            }
            Button("Cancelar", role: .cancel) {}
        }
        .onChange(of: cuenta.usuario?.id) { _, _ in
            cancelarCambioCorreo()
            cancelarRecuperacion()
            codigoGenerado = nil
            codigoCopiado = false
            correoActualizado = false
        }
    }

    private var correoValido: Bool {
        esCorreoValido(correo)
    }

    private func esCorreoValido(_ correo: String) -> Bool {
        let valor = correo.trimmingCharacters(in: .whitespacesAndNewlines)
        let partes = valor.split(separator: "@", omittingEmptySubsequences: false)
        guard partes.count == 2, !partes[0].isEmpty, !valor.contains(where: \.isWhitespace) else { return false }
        let dominio = partes[1].split(separator: ".", omittingEmptySubsequences: false)
        return dominio.count >= 2 && dominio.allSatisfy { !$0.isEmpty }
    }

    private var contenido: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let usuario = cuenta.usuario {
                if let codigoGenerado {
                    mostrarCodigoRecuperacion(codigoGenerado)
                } else if usuario.username == nil || editandoNombre {
                    formularioNombre
                } else if cambiandoCorreo {
                    if let desafioCorreoNuevo {
                        formularioCodigoCorreoNuevo(desafioCorreoNuevo)
                    } else {
                        formularioCorreoNuevo
                    }
                } else {
                    perfil(usuario)
                }
            } else if recuperandoCuenta {
                if let desafioRecuperacion {
                    formularioVerificacionRecuperacion(desafioRecuperacion)
                } else {
                    formularioRecuperacion
                }
            } else if let desafio {
                formularioCodigo(desafio)
            } else {
                formularioCorreo
            }
            if let error {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(estiloRetro ? paleta.coral : .red)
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
        .background(estiloRetro ? paleta.papel : tema.superficie, in: RoundedRectangle(cornerRadius: estiloRetro ? 14 : 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: estiloRetro ? 14 : 20, style: .continuous)
                .strokeBorder(estiloRetro ? paleta.linea : tema.texto.opacity(0.09), lineWidth: estiloRetro ? 2 : 1)
        }
        .disabled(trabajando)
    }

    private func encabezado(_ titulo: LocalizedStringKey, icono: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icono)
                .font(.title3.weight(.semibold))
                .foregroundStyle(estiloRetro ? paleta.tinta : tema.acento)
                .frame(width: 46, height: 46)
                .background(estiloRetro ? paleta.lavanda : tema.acento.opacity(0.13), in: RoundedRectangle(cornerRadius: 14))
                .accessibilityHidden(true)
            Text(titulo)
                .font(.title2.bold())
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private func etiqueta(_ titulo: LocalizedStringKey) -> some View {
        Text(titulo)
            .font(.subheadline.weight(.semibold))
            .accessibilityHidden(true)
    }

    private var formularioCorreo: some View {
        VStack(alignment: .leading, spacing: 14) {
            encabezado("Iniciar sesión", icono: "person.crop.circle")
            Text("Te enviaremos un código para entrar o crear tu cuenta.")
                .font(.subheadline)
            etiqueta("Correo electrónico")
            TextField("Correo electrónico", text: $correo)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .accessibilityIdentifier("cuenta-correo")
                .estiloCampoCuenta(retro: estiloRetro)
            boton("Enviar código", id: "cuenta-enviar-codigo", deshabilitado: !correoValido) {
                ejecutar {
                    desafio = try await cuenta.solicitarCodigo(correo: correo.trimmingCharacters(in: .whitespacesAndNewlines))
                    codigo = ""
                }
            }
            Button("Recuperar cuenta") {
                recuperandoCuenta = true
                error = nil
            }
            .accessibilityIdentifier("cuenta-recuperar")
        }
    }

    private func formularioCodigo(_ desafio: DesafioCuenta) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            encabezado("Revisa tu correo", icono: "envelope.badge")
            Text("Escribe el código enviado a \(correo).")
                .font(.subheadline)
            etiqueta("Código de verificación")
            TextField("Código de verificación", text: $codigo)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .accessibilityIdentifier("cuenta-codigo")
                .estiloCampoCuenta(retro: estiloRetro)
            #if DEBUG
            if let debugCode = desafio.debugCode {
                Text("Código de prueba local: \(debugCode)")
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
                    .accessibilityIdentifier("cuenta-codigo-local")
            }
            #endif
            boton("Verificar código", id: "cuenta-verificar-codigo", deshabilitado: codigo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                ejecutar {
                    try await cuenta.verificarCodigo(desafio: desafio, codigo: codigo.trimmingCharacters(in: .whitespacesAndNewlines))
                    nombre = cuenta.usuario?.username ?? ""
                    self.desafio = nil
                    codigo = ""
                }
            }
            Button("Cambiar correo") {
                self.desafio = nil
                codigo = ""
                error = nil
            }
            .accessibilityIdentifier("cuenta-cambiar-correo")
            Button("Reenviar código") {
                ejecutar {
                    self.desafio = try await cuenta.solicitarCodigo(correo: correo.trimmingCharacters(in: .whitespacesAndNewlines))
                    codigo = ""
                }
            }
            .accessibilityIdentifier("cuenta-reenviar-codigo")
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
                .estiloCampoCuenta(retro: estiloRetro)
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
                    .font(.title.bold())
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
                        .foregroundStyle(estiloRetro ? paleta.texto : tema.acento)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 44)
                        .background(estiloRetro ? paleta.papel : tema.acento.opacity(0.10), in: RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12))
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
                .fill(estiloRetro ? paleta.linea : tema.texto.opacity(0.14))
                .frame(height: estiloRetro ? 1.5 : 1)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 12) {
                Text("Inicio de sesión")
                    .font(estiloRetro ? .system(.headline, design: .monospaced, weight: .bold) : .headline)
                    .accessibilityAddTraits(.isHeader)
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "envelope")
                        .foregroundStyle(estiloRetro ? paleta.secundario : tema.texto.opacity(0.65))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Correo electrónico")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(estiloRetro ? paleta.secundario : tema.texto.opacity(0.65))
                        Text(usuario.email)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                            .accessibilityIdentifier("cuenta-correo-actual")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        correoNuevo = ""
                        codigoCorreoNuevo = ""
                        desafioCorreoNuevo = nil
                        correoActualizado = false
                        error = nil
                        cambiandoCorreo = true
                    } label: {
                        Image(systemName: "pencil")
                            .frame(width: 44, height: 44)
                            .foregroundStyle(estiloRetro ? paleta.texto : tema.acento)
                            .background(estiloRetro ? paleta.fondo : tema.acento.opacity(0.10), in: RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12))
                            .overlay {
                                if estiloRetro {
                                    RoundedRectangle(cornerRadius: 8).strokeBorder(paleta.linea, lineWidth: 1.5)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Cambiar correo electrónico")
                    .accessibilityIdentifier("cuenta-cambiar-correo-perfil")
                }
                if correoActualizado {
                    Text("Correo actualizado correctamente.")
                        .font(.footnote)
                        .accessibilityIdentifier("cuenta-correo-actualizado")
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Recuperación de cuenta")
                    .font(estiloRetro ? .system(.headline, design: .monospaced, weight: .bold) : .headline)
                    .accessibilityAddTraits(.isHeader)
                Button("Generar código de recuperación") {
                    error = nil
                    confirmarCodigoRecuperacion = true
                }
                .accessibilityIdentifier("cuenta-generar-recuperacion")
            }

            botonCerrarSesion(perfil: true)
        }
    }

    private var formularioCorreoNuevo: some View {
        VStack(alignment: .leading, spacing: 14) {
            encabezado("Cambiar correo electrónico", icono: "envelope")
            Text("Te enviaremos un código al correo nuevo para confirmar el cambio.")
                .font(.subheadline)
            etiqueta("Correo nuevo")
            TextField("Correo nuevo", text: $correoNuevo)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .accessibilityIdentifier("cuenta-correo-nuevo")
                .estiloCampoCuenta(retro: estiloRetro)
            boton("Enviar código", id: "cuenta-enviar-codigo-correo", deshabilitado: !esCorreoValido(correoNuevo)) {
                ejecutar {
                    desafioCorreoNuevo = try await cuenta.solicitarCambioCorreo(correo: correoNuevo.trimmingCharacters(in: .whitespacesAndNewlines))
                    codigoCorreoNuevo = ""
                }
            }
            Button("Cancelar") { cancelarCambioCorreo() }
                .accessibilityIdentifier("cuenta-cancelar-cambio-correo")
        }
    }

    private func formularioCodigoCorreoNuevo(_ desafio: DesafioCuenta) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            encabezado("Revisa tu correo", icono: "envelope.badge")
            Text("Escribe el código enviado a \(correoNuevo).")
                .font(.subheadline)
            etiqueta("Código de verificación")
            TextField("Código de verificación", text: $codigoCorreoNuevo)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .accessibilityIdentifier("cuenta-codigo-correo")
                .estiloCampoCuenta(retro: estiloRetro)
            #if DEBUG
            if let debugCode = desafio.debugCode {
                Text("Código de prueba local: \(debugCode)")
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
                    .accessibilityIdentifier("cuenta-codigo-correo-local")
            }
            #endif
            boton("Verificar código", id: "cuenta-verificar-codigo-correo", deshabilitado: codigoCorreoNuevo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                ejecutar {
                    try await cuenta.verificarCambioCorreo(desafio: desafio, codigo: codigoCorreoNuevo.trimmingCharacters(in: .whitespacesAndNewlines))
                    correo = cuenta.usuario?.email ?? correo
                    cancelarCambioCorreo()
                    correoActualizado = true
                }
            }
            Button("Cambiar correo nuevo") {
                desafioCorreoNuevo = nil
                codigoCorreoNuevo = ""
                error = nil
            }
            .accessibilityIdentifier("cuenta-editar-correo-nuevo")
            Button("Reenviar código") {
                ejecutar {
                    desafioCorreoNuevo = try await cuenta.solicitarCambioCorreo(correo: correoNuevo.trimmingCharacters(in: .whitespacesAndNewlines))
                    codigoCorreoNuevo = ""
                }
            }
            .accessibilityIdentifier("cuenta-reenviar-codigo-correo-nuevo")
            Button("Cancelar") { cancelarCambioCorreo() }
                .accessibilityIdentifier("cuenta-cancelar-cambio-correo")
        }
    }

    private func cancelarCambioCorreo() {
        cambiandoCorreo = false
        correoNuevo = ""
        codigoCorreoNuevo = ""
        desafioCorreoNuevo = nil
        error = nil
    }

    private func mostrarCodigoRecuperacion(_ codigo: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            encabezado("Recuperación de cuenta", icono: "key")
            Text("Guarda este código en un lugar seguro. Solo se mostrará una vez.")
                .font(.subheadline)
            Text(codigo)
                .font(.system(.body, design: .monospaced, weight: .bold))
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(estiloRetro ? paleta.fondo : tema.fondo, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityIdentifier("cuenta-respaldo-generado")
            boton("Copiar código", id: "cuenta-respaldo-copiar") {
                UIPasteboard.general.setItems(
                    [[UTType.utf8PlainText.identifier: codigo]],
                    options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)]
                )
                codigoCopiado = true
            }
            if codigoCopiado {
                Text("Código copiado")
                    .font(.footnote)
            }
            Button("Listo") {
                codigoGenerado = nil
                codigoCopiado = false
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier("cuenta-respaldo-listo")
        }
    }

    private var formularioRecuperacion: some View {
        VStack(alignment: .leading, spacing: 14) {
            encabezado("Recuperar cuenta", icono: "key")
            Text("Introduce tu código de recuperación y un correo nuevo.")
                .font(.subheadline)
            etiqueta("Código de recuperación")
            TextField("Código de recuperación", text: $codigoRespaldo)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .accessibilityIdentifier("cuenta-respaldo")
                .estiloCampoCuenta(retro: estiloRetro)
            etiqueta("Correo nuevo")
            TextField("Correo nuevo", text: $correoRecuperacion)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .accessibilityIdentifier("cuenta-recuperacion-correo")
                .estiloCampoCuenta(retro: estiloRetro)
            boton("Enviar código de verificación", id: "cuenta-recuperacion-enviar",
                  deshabilitado: codigoRespaldo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !esCorreoValido(correoRecuperacion)) {
                solicitarCodigoRecuperacion()
            }
            Button("Cancelar") { cancelarRecuperacion() }
                .frame(minHeight: 44)
                .accessibilityIdentifier("cuenta-recuperacion-cancelar")
        }
    }

    private func formularioVerificacionRecuperacion(_ desafio: DesafioCuenta) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            encabezado("Revisa tu correo", icono: "envelope.badge")
            Text("Escribe el código enviado a \(correoRecuperacion).")
                .font(.subheadline)
            etiqueta("Código de verificación")
            TextField("Código de verificación", text: $codigoVerificacionRecuperacion)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .accessibilityIdentifier("cuenta-recuperacion-codigo")
                .estiloCampoCuenta(retro: estiloRetro)
            #if DEBUG
            if let debugCode = desafio.debugCode {
                Text("Código de prueba local: \(debugCode)")
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
                    .accessibilityIdentifier("cuenta-recuperacion-codigo-local")
            }
            #endif
            boton("Verificar código", id: "cuenta-recuperacion-verificar",
                  deshabilitado: codigoVerificacionRecuperacion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                ejecutar {
                    try await cuenta.verificarRecuperacion(
                        desafio: desafio,
                        codigo: codigoVerificacionRecuperacion.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                    correo = cuenta.usuario?.email ?? correoRecuperacion
                    nombre = cuenta.usuario?.username ?? ""
                    cancelarRecuperacion()
                }
            }
            Button("Cambiar datos") {
                desafioRecuperacion = nil
                codigoVerificacionRecuperacion = ""
                error = nil
            }
            .accessibilityIdentifier("cuenta-recuperacion-editar")
            Button("Reenviar código") { solicitarCodigoRecuperacion() }
                .accessibilityIdentifier("cuenta-recuperacion-reenviar")
            Button("Cancelar") { cancelarRecuperacion() }
                .accessibilityIdentifier("cuenta-recuperacion-cancelar")
        }
    }

    private func solicitarCodigoRecuperacion() {
        ejecutar {
            desafioRecuperacion = try await cuenta.solicitarRecuperacion(
                codigo: codigoRespaldo.trimmingCharacters(in: .whitespacesAndNewlines),
                correo: correoRecuperacion.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            codigoVerificacionRecuperacion = ""
        }
    }

    private func cancelarRecuperacion() {
        recuperandoCuenta = false
        codigoRespaldo = ""
        correoRecuperacion = ""
        desafioRecuperacion = nil
        codigoVerificacionRecuperacion = ""
        error = nil
    }

    @ViewBuilder
    private func avatar(_ nombre: String) -> some View {
        let iniciales = nombre.split(whereSeparator: \.isWhitespace).prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
        let texto = Text(iniciales)
            .font(.system(size: 27, weight: .heavy, design: estiloRetro ? .monospaced : .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(width: 76, height: 76)
            .accessibilityHidden(true)

        if estiloRetro {
            texto
                .foregroundStyle(paleta.tinta)
                .cajaRetro(paleta.naranja, radio: 8, desplazamiento: 4)
                .padding([.trailing, .bottom], 4)
        } else {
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
                desafio = nil
                codigo = ""
                nombre = ""
            }
        } label: {
            if perfil {
                Label("Cerrar sesión", systemImage: "rectangle.portrait.and.arrow.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(estiloRetro ? paleta.texto : tema.texto)
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .center)
                    .background(estiloRetro ? paleta.papel : tema.superficie, in: RoundedRectangle(cornerRadius: estiloRetro ? 10 : 12))
                    .overlay {
                        RoundedRectangle(cornerRadius: estiloRetro ? 10 : 12)
                            .strokeBorder(estiloRetro ? paleta.linea : tema.texto.opacity(0.35), lineWidth: estiloRetro ? 1.6 : 1)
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
        .buttonStyle(BotonCuentaStyle(retro: estiloRetro))
        .disabled(deshabilitado)
        .accessibilityIdentifier(id)
    }

    private func ejecutar(_ operacion: @escaping @MainActor () async throws -> Void) {
        error = nil
        trabajando = true
        Task {
            do {
                try await operacion()
            } catch {
                self.error = error.localizedDescription
            }
            trabajando = false
        }
    }
}

private struct BotonCuentaStyle: ButtonStyle {
    let retro: Bool
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.isEnabled) private var habilitado

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if retro {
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
        } else {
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
    func estiloCampoCuenta(retro: Bool) -> some View {
        modifier(CampoCuentaStyle(retro: retro))
    }

}

private struct CampoCuentaStyle: ViewModifier {
    let retro: Bool
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta

    func body(content: Content) -> some View {
        let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
        content
            .textFieldStyle(.plain)
            .foregroundStyle(retro ? paleta.texto : tema.texto)
            .tint(retro ? paleta.texto : tema.acento)
            .padding(.horizontal, 14)
            .frame(minHeight: 50)
            .background(retro ? paleta.fondo : tema.fondo, in: forma)
            .overlay { forma.strokeBorder(retro ? paleta.linea : tema.texto.opacity(0.25), lineWidth: retro ? 1.6 : 1) }
    }
}
