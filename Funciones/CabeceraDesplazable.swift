import SwiftUI

struct PantallaConCabeceraDesplazable<Cabecera: View, Contenido: View>: View {
    var centrarContenido = false
    @ViewBuilder let cabecera: () -> Cabecera
    @ViewBuilder let contenido: () -> Contenido

    var body: some View {
        if centrarContenido {
            GeometryReader { espacio in
                ScrollView {
                    VStack(spacing: 0) {
                        cabecera()
                        contenido().frame(maxHeight: .infinity)
                    }
                    .frame(minHeight: espacio.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        } else {
            ScrollView {
                VStack(spacing: 0) {
                    cabecera()
                    contenido()
                }
            }
        }
    }
}

struct CabeceraClasicaDesplazable<Acciones: View>: View {
    let titulo: LocalizedStringKey
    @ViewBuilder let acciones: () -> Acciones

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if Acciones.self != EmptyView.self {
                botones.fondoControlesCabecera()
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            Text(titulo)
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private var botones: some View {
        HStack(spacing: 0, content: acciones)
            .labelStyle(.iconOnly)
            .font(.title3.weight(.medium))
            .buttonStyle(.borderless)
            .padding(.horizontal, 4)
    }
}

struct CabeceraPrincipalClasica<Acciones: View>: View {
    let titulo: LocalizedStringKey
    var margenHorizontal: CGFloat = 16
    var margenSuperior: CGFloat = 2
    var margenInferior: CGFloat = 8
    var alturaMinima: CGFloat = 44
    @ViewBuilder let acciones: () -> Acciones

    var body: some View {
        HStack(spacing: 8) {
            Text(titulo)
                .font(.largeTitle.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)

            if Acciones.self != EmptyView.self {
                HStack(spacing: 0, content: acciones)
                    .labelStyle(.iconOnly)
                    .font(.title3.weight(.medium))
                    .buttonStyle(.borderless)
                    .fondoControlesCabecera()
            }
        }
        .frame(minHeight: alturaMinima)
        .padding(.horizontal, margenHorizontal)
        .padding(.top, margenSuperior)
        .padding(.bottom, margenInferior)
    }
}

struct CabeceraNativaDesplazable<Acciones: View>: View {
    let titulo: Text
    var alineacion: Alignment = .trailing
    var margenAcciones: CGFloat = 54
    var fuenteTitulo: Font = .headline
    var fondoNativo = true
    @ViewBuilder let acciones: () -> Acciones

    var body: some View {
        titulo
            .font(fuenteTitulo)
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, Acciones.self == EmptyView.self ? 16 : margenAcciones)
            .frame(maxWidth: .infinity, minHeight: 48)
            .overlay(alignment: alineacion) {
                if Acciones.self != EmptyView.self {
                    if fondoNativo {
                        HStack(spacing: 2, content: acciones)
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                            .fondoControlesCabecera()
                    } else {
                        HStack(spacing: 2, content: acciones)
                    }
                }
            }
            .padding(.horizontal, 16)
    }
}

extension View {
    @ViewBuilder func fondoControlesCabecera() -> some View {
        if #available(iOS 26, *) {
            glassEffect(.regular.interactive(), in: .capsule)
        } else {
            background(.regularMaterial, in: Capsule())
        }
    }

    func filaCabeceraDesplazable() -> some View {
        listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}

struct BotonCabeceraClasica: View {
    @Environment(\.temaApp) private var tema
    let titulo: LocalizedStringKey
    let icono: String
    var rol: ButtonRole? = nil
    let accion: () -> Void

    var body: some View {
        Button(role: rol, action: accion) {
            Label(titulo, systemImage: icono)
                .foregroundStyle(tema.acento)
                .frame(minWidth: 48, minHeight: 44)
                .contentShape(Rectangle())
        }
    }
}
