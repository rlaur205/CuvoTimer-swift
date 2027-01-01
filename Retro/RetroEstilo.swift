import SwiftUI

enum AparienciaRetro {
    static let claveActivada = "modoRetro"
    static let claveOscura = "modoRetroOscuro"
}

struct PaletaRetro {
    let oscura: Bool

    var fondo: Color { oscura ? .black : Color(hex: 0xF6F0DD) }
    var papel: Color { oscura ? Color(hex: 0x191919) : Color(hex: 0xFFFBEE) }
    var texto: Color { oscura ? Color(hex: 0xF6F0DD) : tinta }
    var secundario: Color { oscura ? Color(hex: 0xC3C3C3) : Color(hex: 0x53574F) }
    var linea: Color { oscura ? Color(hex: 0xB7B7B7) : tinta }
    var sombra: Color { oscura ? Color(hex: 0x363636) : tinta }
    let tinta = Color(hex: 0x1D2520)
    let lima = Color(hex: 0xD9F369)
    let amarillo = Color(hex: 0xFFD269)
    let lavanda = Color(hex: 0xD9CEFF)
    let menta = Color(hex: 0xA8E7CB)
    let coral = Color(hex: 0xFF907F)
    let naranja = Color(hex: 0xF7A56D)
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 255) / 255,
            green: Double((hex >> 8) & 255) / 255,
            blue: Double(hex & 255) / 255
        )
    }
}

private struct PaletaRetroKey: EnvironmentKey {
    static let defaultValue = PaletaRetro(oscura: false)
}

extension EnvironmentValues {
    var retro: PaletaRetro {
        get { self[PaletaRetroKey.self] }
        set { self[PaletaRetroKey.self] = newValue }
    }
}

extension View {
    func cajaRetro(_ relleno: Color? = nil, relieve: Bool = true, radio: CGFloat = 16, desplazamiento: CGFloat = 3, grosor: CGFloat = 1.6, opacidadRelieve: Double = 1, borde: Color? = nil) -> some View {
        modifier(CajaRetro(relleno: relleno, relieve: relieve, radio: radio, desplazamiento: desplazamiento, grosor: grosor, opacidadRelieve: opacidadRelieve, borde: borde))
    }
}

private struct CajaRetro: ViewModifier {
    @Environment(\.retro) private var paleta
    let relleno: Color?
    let relieve: Bool
    let radio: CGFloat
    let desplazamiento: CGFloat
    let grosor: CGFloat
    let opacidadRelieve: Double
    let borde: Color?

    func body(content: Content) -> some View {
        let forma = RoundedRectangle(cornerRadius: radio, style: .continuous)
        content
            .background(relleno ?? paleta.papel, in: forma)
            .background {
                if relieve {
                    forma.fill(paleta.sombra)
                        .offset(x: desplazamiento, y: desplazamiento + 1)
                        .opacity(opacidadRelieve)
                }
            }
            .overlay { forma.strokeBorder(borde ?? paleta.linea, lineWidth: grosor).allowsHitTesting(false) }
    }
}

struct BotonRetro: ButtonStyle {
    @Environment(\.retro) private var paleta
    @Environment(\.isEnabled) private var habilitado
    private var movimiento = Movimiento()
    var relleno: Color? = nil
    var margenHorizontal: CGFloat = 12
    var atenuaDeshabilitado = true

    func makeBody(configuration: Configuration) -> some View {
        let presionado = configuration.isPressed
        let desplazamiento: CGFloat = presionado && (!movimiento.habilitado || movimiento.activo) ? 2 : 0
        return configuration.label
            .font(.system(.subheadline, design: .monospaced, weight: .bold))
            .foregroundStyle(relleno == nil ? paleta.texto : paleta.tinta)
            .padding(.horizontal, margenHorizontal)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .cajaRetro(relleno, radio: 12, opacidadRelieve: presionado ? 0 : 1)
            .offset(x: desplazamiento, y: desplazamiento)
            .animarMovimiento(presionado ? .pulsacion : .liberacion, valor: presionado)
            .opacity(habilitado || !atenuaDeshabilitado ? 1 : 0.45)
    }
}

struct IconoBotonRetro: View {
    let titulo: LocalizedStringKey
    let icono: String
    var relleno: Color? = nil
    var rol: ButtonRole? = nil
    let accion: () -> Void

    var body: some View {
        Button(role: rol, action: accion) {
            Image(systemName: icono).frame(minWidth: 19)
        }
        .buttonStyle(BotonRetro(relleno: relleno))
        .accessibilityLabel(titulo)
    }
}

struct SelloRetro: View {
    @Environment(\.retro) private var paleta
    let texto: Text
    var color: Color? = nil
    var destacado = false
    var relieve = false

    var body: some View {
        texto
            .font(.system(destacado ? .caption : .caption2, design: .monospaced, weight: .heavy))
            .tracking(1)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .foregroundStyle(color == nil ? paleta.texto : paleta.tinta)
            .cajaRetro(color, relieve: relieve, radio: 7)
    }
}

struct EncabezadoRetro<Acciones: View>: View {
    @Environment(\.retro) private var paleta
    let titulo: LocalizedStringKey
    var contador: Int? = nil
    @ViewBuilder var acciones: () -> Acciones

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if let contador {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        textoTitulo
                        sello(contador)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        textoTitulo
                        sello(contador)
                    }
                }
            } else {
                textoTitulo
            }
            Spacer(minLength: 0)
            acciones()
        }
    }

    private var textoTitulo: some View {
        Text(titulo)
            .font(.system(.largeTitle, design: .default, weight: .black))
            .tracking(-1.5)
            .accessibilityAddTraits(.isHeader)
    }

    private func sello(_ cantidad: Int) -> some View {
        SelloRetro(texto: Text(cantidad, format: .number), color: paleta.amarillo, destacado: true, relieve: true)
            .sustituirContenido(alCambiar: cantidad)
            .accessibilityLabel("Total: \(cantidad)")
    }
}

struct PantallaRetro<Contenido: View>: View {
    @Environment(\.retro) private var paleta
    var alturaContenido: Binding<CGFloat>? = nil
    var margenSuperior: CGFloat = 12
    var margenInferior: CGFloat = 15
    var separacion: CGFloat = 17
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: separacion, content: contenido)
                .padding(.horizontal, 17)
                .padding(.top, margenSuperior)
                .padding(.bottom, margenInferior)
                .background {
                    if let alturaContenido {
                        Color.clear.onGeometryChange(for: CGFloat.self) { geometria in
                            geometria.size.height.rounded(.up)
                        } action: { altura in
                            alturaContenido.wrappedValue = altura
                        }
                    }
                }
        }
        .background(paleta.fondo)
        .scrollDismissesKeyboard(.interactively)
    }
}

let margenExteriorPanelRetro: CGFloat = 9

struct PanelRetro<Accesorios: View, Contenido: View>: View {
    @Environment(\.retro) private var paleta
    let titulo: LocalizedStringKey?
    var alturaContenido: Binding<CGFloat>? = nil
    var margenInferior: CGFloat = 15
    var muestraCerrar = true
    var margenSuperior: CGFloat = 12
    var separacion: CGFloat = 17
    @ViewBuilder var accesorios: () -> Accesorios
    @ViewBuilder var contenido: () -> Contenido
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        PantallaRetro(alturaContenido: alturaContenido, margenSuperior: margenSuperior,
                      margenInferior: margenInferior, separacion: separacion) {
            if let titulo {
                EncabezadoRetro(titulo: titulo) {
                    HStack(spacing: 8) {
                        accesorios()
                        if muestraCerrar {
                            IconoBotonRetro(titulo: "Cerrar", icono: "xmark", relleno: paleta.amarillo) { cerrar() }
                        }
                    }
                }
            }
            contenido()
        }
        .padding(.top, margenExteriorPanelRetro)
        .entradaPanelMovimiento()
        .foregroundStyle(paleta.texto)
        .background(paleta.fondo.ignoresSafeArea())
        .presentationBackground(paleta.fondo)
    }
}

extension PanelRetro where Accesorios == EmptyView {
    init(titulo: LocalizedStringKey?, alturaContenido: Binding<CGFloat>? = nil, margenInferior: CGFloat = 15, @ViewBuilder contenido: @escaping () -> Contenido) {
        self.init(titulo: titulo, alturaContenido: alturaContenido, margenInferior: margenInferior, accesorios: { EmptyView() }, contenido: contenido)
    }
}

struct SeccionRetro<Contenido: View>: View {
    let titulo: LocalizedStringKey?
    let color: Color
    var tituloDestacado = false
    var rellenoVertical: CGFloat = 13
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            if let titulo {
                SelloRetro(texto: Text(titulo), color: color, destacado: tituloDestacado).accessibilityAddTraits(.isHeader)
            }
            VStack(alignment: .leading, spacing: 13, content: contenido)
                .padding(.horizontal, 13)
                .padding(.vertical, rellenoVertical)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cajaRetro()
        }
    }
}

struct VacioRetro: View {
    let icono: String
    let titulo: LocalizedStringKey
    let mensaje: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icono).font(.title2.weight(.semibold)).accessibilityHidden(true)
            Text(titulo).font(.title3.weight(.black))
            Text(mensaje).font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .cajaRetro()
    }
}

struct ConfirmacionRetro: View {
    @Environment(\.retro) private var paleta
    @Environment(\.dismiss) private var cerrar
    let titulo: LocalizedStringKey
    let mensaje: LocalizedStringKey
    let accionTitulo: LocalizedStringKey
    let accion: () -> Void

    var body: some View {
        PanelRetro(titulo: titulo) {
            Text(mensaje).font(.body)
            HStack {
                Button("Cancelar") { cerrar() }.buttonStyle(BotonRetro())
                Spacer()
                Button(accionTitulo, role: .destructive) {
                    accion()
                    cerrar()
                }
                .buttonStyle(BotonRetro(relleno: paleta.coral))
            }
        }
        .presentationDetents([.medium, .large])
    }
}
