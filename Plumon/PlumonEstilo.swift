import SwiftUI

// MARK: - Variantes de apariencia para Plumón

enum VariantePlumon: String, CaseIterable, Identifiable, Hashable, Sendable {
    case claro
    case oscuro
    case sistema

    var id: String { rawValue }

    var nombre: LocalizedStringKey {
        switch self {
        case .claro: "Claro"
        case .oscuro: "Oscuro"
        case .sistema: "Sistema"
        }
    }

    var icono: String {
        switch self {
        case .claro: "sun.max.fill"
        case .oscuro: "moon.stars.fill"
        case .sistema: "circle.lefthalf.filled"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .claro: .light
        case .oscuro: .dark
        case .sistema: nil
        }
    }
}

// MARK: - Paleta de plumón / marcador de pintura

struct PaletaPlumon: Equatable, Sendable {
    let oscura: Bool

    // Fondos limpios sin degradados ni texturas dominantes
    var fondo: Color { oscura ? Color(hex: 0x000000) : Color(hex: 0xFFFFFF) }
    var superficie: Color { oscura ? Color(hex: 0x0D0D0D) : Color(hex: 0xFFFFFF) }

    // Tinta principal: marcador de pintura blanco en oscuro, plumón negro en claro
    var tinta: Color { oscura ? Color(hex: 0xF5F5F2) : Color(hex: 0x111111) }
    var secundario: Color { oscura ? Color(hex: 0xB5B5B0) : Color(hex: 0x525252) }
    var terciario: Color { oscura ? Color(hex: 0x7A7A75) : Color(hex: 0x767676) }
    var trazoSuave: Color {
        oscura ? Color(hex: 0xF5F5F2).opacity(0.32) : Color(hex: 0x111111).opacity(0.24)
    }
    var trazoMedio: Color {
        oscura ? Color(hex: 0xF5F5F2).opacity(0.50) : Color(hex: 0x111111).opacity(0.42)
    }

    // Paleta básica de 4 colores de marcador con contraste verificado en ambos modos
    var rojo: Color { oscura ? Color(hex: 0xFF5C5C) : Color(hex: 0xD92B2B) }
    var azul: Color { oscura ? Color(hex: 0x60A5FA) : Color(hex: 0x1B5FD9) }
    var verde: Color { oscura ? Color(hex: 0x4ADE80) : Color(hex: 0x15803D) }
    var amarillo: Color { oscura ? Color(hex: 0xFFD43B) : Color(hex: 0xEAB308) }
    var amarilloTexto: Color { oscura ? Color(hex: 0xFFD43B) : Color(hex: 0x9A6700) }
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

private struct PaletaPlumonKey: EnvironmentKey {
    static let defaultValue = PaletaPlumon(oscura: false)
}

extension EnvironmentValues {
    var plumon: PaletaPlumon {
        get { self[PaletaPlumonKey.self] }
        set { self[PaletaPlumonKey.self] = newValue }
    }
}

// MARK: - Tipografía de Plumón

enum PlumonTipografia {
    static func titulo(_ estilo: Font.TextStyle = .title3, peso: Font.Weight = .bold) -> Font {
        .system(estilo, design: .rounded, weight: peso)
    }

    static func digito(tamano: CGFloat, fuente: FuenteTimerAjuste = .predeterminado) -> Font {
        if fuente == .predeterminado {
            return .system(size: tamano, weight: .heavy, design: .rounded)
        }
        return fuente.font(tamano: tamano, pesoPredeterminado: .heavy)
    }

    static func cifra(_ estilo: Font.TextStyle = .subheadline, peso: Font.Weight = .bold) -> Font {
        .system(estilo, design: .rounded, weight: peso)
    }

    static func etiqueta(_ estilo: Font.TextStyle = .caption, peso: Font.Weight = .semibold) -> Font {
        .system(estilo, design: .default, weight: peso)
    }
}
