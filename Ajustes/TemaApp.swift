import SwiftUI
import UIKit

// MARK: - Tema de la app

enum TemaApp: String, CaseIterable, Identifiable, Hashable {
    case claro
    case titanio
    case arena
    case glaciar
    case lavanda
    case sakura
    case menta

    case oscuro
    // Mantiene la selección de quienes usaban Grafito.
    case carbon = "grafito"
    case azulNoche
    case oceano
    case bosque
    case neon
    case cosmico
    case aurora
    case cereza
    case eclipse
    case atardecer
    case volcan

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .claro: "Claro"
        case .titanio: "Titanio"
        case .arena: "Arena"
        case .glaciar: "Glaciar"
        case .lavanda: "Lavanda"
        case .sakura: "Sakura"
        case .menta: "Menta"
        case .oscuro: "Oscuro"
        case .carbon: "Carbón"
        case .azulNoche: "Noche"
        case .oceano: "Océano"
        case .bosque: "Bosque"
        case .neon: "Neón"
        case .cosmico: "Cósmico"
        case .aurora: "Aurora"
        case .cereza: "Cereza"
        case .eclipse: "Eclipse"
        case .atardecer: "Atardecer"
        case .volcan: "Volcán"
        }
    }

    var fondo: Color {
        switch self {
        case .claro: Color(hex: 0xF2F2F7)
        case .titanio: Color(hex: 0xD1DAE5)
        case .arena: Color(hex: 0xF6EFE3)
        case .glaciar: Color(hex: 0xD2EAF8)
        case .lavanda: Color(hex: 0xEAE0F5)
        case .sakura: Color(hex: 0xFBF0F3)
        case .menta: Color(hex: 0xEEF7F3)
        case .oscuro: Color(hex: 0x000000)
        case .carbon: Color(hex: 0x2B2F35)
        case .azulNoche: Color(hex: 0x02050E)
        case .oceano: Color(hex: 0x06202B)
        case .bosque: Color(hex: 0x0F1F17)
        case .neon: Color(hex: 0x151B09)
        case .cosmico: Color(hex: 0x0A0618)
        case .aurora: Color(hex: 0x211D38)
        case .cereza: Color(hex: 0x250D1A)
        case .eclipse: Color(hex: 0x221819)
        case .atardecer: Color(hex: 0x493518)
        case .volcan: Color(hex: 0x1A0B0B)
        }
    }

    var superficie: Color {
        switch self {
        case .claro: Color(hex: 0xFFFFFF)
        case .titanio: Color(hex: 0xE5EBF3)
        case .arena: Color(hex: 0xFFFBF3)
        case .glaciar: Color(hex: 0xEDF8FF)
        case .lavanda: Color(hex: 0xF8F1FE)
        case .sakura: Color(hex: 0xFFFFFF)
        case .menta: Color(hex: 0xFFFFFF)
        case .oscuro: Color(hex: 0x1C1C1E)
        case .carbon: Color(hex: 0x383D45)
        case .azulNoche: Color(hex: 0x080F20)
        case .oceano: Color(hex: 0x0C3445)
        case .bosque: Color(hex: 0x183327)
        case .neon: Color(hex: 0x222C11)
        case .cosmico: Color(hex: 0x1A0F33)
        case .aurora: Color(hex: 0x312A49)
        case .cereza: Color(hex: 0x3B1728)
        case .eclipse: Color(hex: 0x352728)
        case .atardecer: Color(hex: 0x594321)
        case .volcan: Color(hex: 0x2E1414)
        }
    }

    var coloresMiniatura: (fondo: Color, superficie: Color) {
        if self == .carbon {
            return (Color(hex: 0x1E2125), Color(hex: 0x2C3036))
        }
        return (fondo, superficie)
    }

    var linea: Color {
        switch self {
        case .claro: Color(hex: 0xD1D1D6)
        case .titanio: Color(hex: 0x929FB2)
        case .arena: Color(hex: 0xDCCBB0)
        case .glaciar: Color(hex: 0x9DC8DF)
        case .lavanda: Color(hex: 0xCDB7DF)
        case .sakura: Color(hex: 0xF0CCD7)
        case .menta: Color(hex: 0xC8E3D6)
        case .oscuro: Color(hex: 0x3A3A3C)
        case .carbon: Color(hex: 0x4C525B)
        case .azulNoche: Color(hex: 0x20365B)
        case .oceano: Color(hex: 0x1E6A80)
        case .bosque: Color(hex: 0x2F6B4A)
        case .neon: Color(hex: 0x4D5D25)
        case .cosmico: Color(hex: 0x5B2FB8)
        case .aurora: Color(hex: 0x56466F)
        case .cereza: Color(hex: 0x6C2D4C)
        case .eclipse: Color(hex: 0x684741)
        case .atardecer: Color(hex: 0x8A6A32)
        case .volcan: Color(hex: 0x7A2A1E)
        }
    }

    var acento: Color {
        switch self {
        case .claro, .oscuro: Color(hex: 0x32ADE6)
        case .titanio: Color(hex: 0x3E506B)
        case .arena: Color(hex: 0xC2703A)
        case .glaciar: Color(hex: 0x23668C)
        case .lavanda: Color(hex: 0x77488F)
        case .sakura: Color(hex: 0xD6457A)
        case .menta: Color(hex: 0x1FA37A)
        case .carbon: Color(hex: 0xF3C16F)
        case .azulNoche: Color(hex: 0x5AA9FF)
        case .oceano: Color(hex: 0x2DD4BF)
        case .bosque: Color(hex: 0x5FD38D)
        case .neon: Color(hex: 0xCEFA52)
        case .cosmico: Color(hex: 0xC77DFF)
        case .aurora: Color(hex: 0xA9DFC3)
        case .cereza: Color(hex: 0xFF79AC)
        case .eclipse: Color(hex: 0xEAAE83)
        case .atardecer: Color(hex: 0xF5C66C)
        case .volcan: Color(hex: 0xFF5A36)
        }
    }

    var texto: Color {
        switch self {
        case .claro: Color(hex: 0x000000)
        case .titanio: Color(hex: 0x101722)
        case .arena: Color(hex: 0x2B2118)
        case .glaciar: Color(hex: 0x152F43)
        case .lavanda: Color(hex: 0x33243F)
        case .sakura: Color(hex: 0x331620)
        case .menta: Color(hex: 0x12261E)
        case .oscuro: Color(hex: 0xFFFFFF)
        case .carbon: Color(hex: 0xF2F4F7)
        case .azulNoche: Color(hex: 0xE8EEFF)
        case .oceano: Color(hex: 0xE0F7FA)
        case .bosque: Color(hex: 0xE6F4EA)
        case .neon: Color(hex: 0xF2F7DD)
        case .cosmico: Color(hex: 0xF1E9FF)
        case .aurora: Color(hex: 0xF3EEFC)
        case .cereza: Color(hex: 0xFFEAF2)
        case .eclipse: Color(hex: 0xFCEDE3)
        case .atardecer: Color(hex: 0xFFF1D5)
        case .volcan: Color(hex: 0xFFE8E2)
        }
    }

    var colorScheme: ColorScheme {
        switch self {
        case .claro, .titanio, .arena, .glaciar, .lavanda, .sakura, .menta: .light
        case .oscuro, .carbon, .azulNoche, .oceano, .bosque, .neon, .cosmico, .aurora, .cereza, .eclipse, .atardecer, .volcan: .dark
        }
    }

    /// Color de texto (.black o .white) con mayor contraste WCAG sobre `acento`.
    var textoSobreAcento: Color {
        acento.textoContraste
    }

    // MARK: - Bloques de estadísticas

    private var paletaBloques: [(superficie: UInt32, acento: UInt32)] {
        switch self {
        case .claro:
            [(0xEAF4FC, 0x2F6F9C), (0xEAF5F0, 0x2E7163), (0xF2EDF9, 0x78589D), (0xFCF3E7, 0x94642C)]
        case .titanio:
            [(0xEAF0F5, 0x3A4D67), (0xE2E8E5, 0x315752), (0xE7E0E7, 0x643F60), (0xEEE7E0, 0x694D38)]
        case .arena:
            [(0xFCF0DF, 0x8C5C31), (0xECF0E0, 0x5D703D), (0xF4E6DF, 0x965E4E), (0xE6EEF0, 0x466B77)]
        case .glaciar:
            [(0xC9E3F5, 0x245B82), (0xD8EEE9, 0x32675A), (0xE4E7F8, 0x55528A), (0xD3E9F1, 0x276270)]
        case .lavanda:
            [(0xE5D5F1, 0x6E4183), (0xF0E0EB, 0x874765), (0xEAE2F5, 0x5E518E), (0xE5E9F5, 0x485D80)]
        case .sakura:
            [(0xF8E1E9, 0x993052), (0xF5E7EF, 0x82456D), (0xF9EADD, 0x8A523F), (0xF0E7F5, 0x6E4B87)]
        case .menta:
            [(0xDCF2E8, 0x256B53), (0xE3F1F2, 0x276775), (0xEDF0E0, 0x58652F), (0xE6F0F7, 0x3C6180)]
        case .oscuro:
            [(0x172B37, 0x78B8D5), (0x192E2B, 0x7CB6A5), (0x2A2236, 0xB39ACF), (0x332A20, 0xD2B080)]
        case .carbon:
            [(0x3A3124, 0xF3C16F), (0x303841, 0xB2CBE3), (0x37313C, 0xD4C1DF), (0x2C3934, 0xB8D8C9)]
        case .azulNoche:
            [(0x0B1732, 0x83B8F0), (0x17383F, 0x78BCB6), (0x302A49, 0xB7A1D8), (0x202E43, 0x9AAEC9)]
        case .oceano:
            [(0x103B4A, 0x81C3D5), (0x123D37, 0x84C6AF), (0x203451, 0x9BAFDC), (0x3A382B, 0xD1C18E)]
        case .bosque:
            [(0x193B2D, 0x7AC79D), (0x303B25, 0xA9BE79), (0x3B3322, 0xD3B67C), (0x1B3538, 0x80B6B8)]
        case .neon:
            [(0x303C16, 0xDCFF73), (0x263B24, 0xB4F39D), (0x3C391C, 0xFFE08C), (0x243B32, 0xA2EAD3)]
        case .cosmico:
            [(0x281944, 0xC2A0E6), (0x1C2B43, 0x8FAED8), (0x3A2440, 0xD5A0C3), (0x19343E, 0x82BDC7)]
        case .aurora:
            [(0x332C50, 0xC7B5F6), (0x263C3D, 0x9AD8BE), (0x453146, 0xE1B0D7), (0x303A51, 0xA7C5F2)]
        case .cereza:
            [(0x4A1C34, 0xFF92BC), (0x42213E, 0xE7A8EA), (0x46282F, 0xF6AF9E), (0x342844, 0xCFBDFB)]
        case .eclipse:
            [(0x402E2B, 0xE9AF8D), (0x3A2839, 0xDCA7C9), (0x423627, 0xE0C488), (0x2B3539, 0x9BC2CA)]
        case .atardecer:
            [(0x5E4527, 0xF9D58A), (0x544138, 0xF4BAA5), (0x594C30, 0xF6DCA3), (0x45483A, 0xD2D7A3)]
        case .volcan:
            [(0x431C18, 0xFFA086), (0x3B231C, 0xE9AE82), (0x40232E, 0xE9A1B6), (0x3B2B20, 0xF4C48B)]
        }
    }

    /// Superficie, acento y borde curados para cada rol de bloque de estadísticas.
    func estilo(_ rol: BloqueTema) -> EstiloBloqueTema {
        let paleta = paletaBloques[rol.rawValue]
        return EstiloBloqueTema(
            superficie: Color(hex: paleta.superficie),
            acento: Color(hex: paleta.acento)
        )
    }
}

// MARK: - Entorno

private struct TemaAppKey: EnvironmentKey {
    static let defaultValue: TemaApp = .claro
}

extension EnvironmentValues {
    var temaApp: TemaApp {
        get { self[TemaAppKey.self] }
        set { self[TemaAppKey.self] = newValue }
    }
}

// MARK: - Estilo de fila

extension View {
    func filaTema(_ tema: TemaApp) -> some View {
        listRowBackground(tema.superficie)
            .listRowSeparatorTint(tema.linea)
    }
}

// MARK: - Color desde HEX y contraste

private extension Color {
    var textoContraste: Color {
        let uiColor = UIColor(self)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard uiColor.getRed(&r, green: &g, blue: &b, alpha: &a) else {
            return .white
        }
        func linealizar(_ componente: CGFloat) -> Double {
            let valor = min(max(Double(componente), 0), 1)
            return valor <= 0.04045 ? valor / 12.92 : pow((valor + 0.055) / 1.055, 2.4)
        }
        let luminancia = 0.2126 * linealizar(r) + 0.7152 * linealizar(g) + 0.0722 * linealizar(b)
        let contrasteBlanco = 1.05 / (luminancia + 0.05)
        let contrasteNegro = (luminancia + 0.05) / 0.05
        return contrasteNegro > contrasteBlanco ? .black : .white
    }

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
