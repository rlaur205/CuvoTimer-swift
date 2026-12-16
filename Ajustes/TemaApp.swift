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
    case limon
    case melocoton
    case salvia
    case jacinto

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
    case cobalto
    case pizarra
    case oliva
    case terminalClaro
    case terminalOscuro
    case ticketClaro
    case planoClaro
    case planoOscuro
    case ticketOscuro
    case arcadeClaro
    case arcadeOscuro
    case diarioClaro
    case diarioOscuro
    case terracota

    var id: String { rawValue }

    static var temasClasicos: [Self] { allCases.filter { !$0.esTerminal && !$0.esDiario && !$0.esArcade && !$0.esTicket && !$0.esPlano } }
    var esTerminal: Bool { self == .terminalClaro || self == .terminalOscuro }
    var esPlano: Bool { self == .planoClaro || self == .planoOscuro }
    var paletaPlano: PaletaPlano { PaletaPlano(oscura: self == .planoOscuro) }

    var esTicket: Bool { self == .ticketClaro || self == .ticketOscuro }
    var paletaTicket: PaletaTicket { PaletaTicket(oscura: self == .ticketOscuro) }
    var esArcade: Bool { self == .arcadeClaro || self == .arcadeOscuro }
    var paletaArcade: PaletaArcade { PaletaArcade(oscura: self == .arcadeOscuro) }
    var esDiario: Bool { self == .diarioClaro || self == .diarioOscuro }
    var paletaDiario: PaletaDiario { PaletaDiario(oscura: self == .diarioOscuro) }
    var paletaTerminal: PaletaTerminal { PaletaTerminal(oscura: self == .terminalOscuro) }

    var nombre: String {
        switch self {
        case .terminalClaro, .terminalOscuro: "Terminal"
        case .diarioClaro, .diarioOscuro: "Diario"
        case .arcadeClaro, .arcadeOscuro: "Arcade"
        case .planoClaro, .planoOscuro: "Plano"
        case .ticketClaro, .ticketOscuro: "Ticket"
        case .claro: "Claro"
        case .titanio: "Titanio"
        case .arena: "Arena"
        case .glaciar: "Glaciar"
        case .lavanda: "Lavanda"
        case .sakura: "Sakura"
        case .menta: "Menta"
        case .limon: "Limón"
        case .melocoton: "Melocotón"
        case .salvia: "Salvia"
        case .jacinto: "Jacinto"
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
        case .cobalto: "Cobalto"
        case .pizarra: "Pizarra"
        case .oliva: "Oliva"
        case .terracota: "Terracota"
        }
    }

    var fondo: Color {
        switch self {
        case .terminalClaro, .terminalOscuro: paletaTerminal.fondo
        case .diarioClaro, .diarioOscuro: paletaDiario.fondo
        case .arcadeClaro, .arcadeOscuro: paletaArcade.fondo
        case .planoClaro, .planoOscuro: paletaPlano.fondo
        case .ticketClaro, .ticketOscuro: paletaTicket.fondo
        case .claro: Color(hex: 0xF2F2F7)
        case .titanio: Color(hex: 0xD1DAE5)
        case .arena: Color(hex: 0xF6EFE3)
        case .glaciar: Color(hex: 0xD2EAF8)
        case .lavanda: Color(hex: 0xEAE0F5)
        case .sakura: Color(hex: 0xFBF0F3)
        case .menta: Color(hex: 0xEEF7F3)
        case .limon: Color(hex: 0xF8EFC1)
        case .melocoton: Color(hex: 0xF7DBCA)
        case .salvia: Color(hex: 0xDBE3CE)
        case .jacinto: Color(hex: 0xDCE1FC)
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
        case .cobalto: Color(hex: 0x14275C)
        case .pizarra: Color(hex: 0x243537)
        case .oliva: Color(hex: 0x2E2D17)
        case .terracota: Color(hex: 0x39221A)
        }
    }

    var superficie: Color {
        switch self {
        case .terminalClaro, .terminalOscuro: paletaTerminal.superficie
        case .diarioClaro, .diarioOscuro: paletaDiario.superficie
        case .arcadeClaro, .arcadeOscuro: paletaArcade.superficie
        case .planoClaro, .planoOscuro: paletaPlano.superficie
        case .ticketClaro, .ticketOscuro: paletaTicket.superficie
        case .claro: Color(hex: 0xFFFFFF)
        case .titanio: Color(hex: 0xE5EBF3)
        case .arena: Color(hex: 0xFFFBF3)
        case .glaciar: Color(hex: 0xEDF8FF)
        case .lavanda: Color(hex: 0xF8F1FE)
        case .sakura: Color(hex: 0xFFFFFF)
        case .menta: Color(hex: 0xFFFFFF)
        case .limon: Color(hex: 0xFFF9DE)
        case .melocoton: Color(hex: 0xFFF0E5)
        case .salvia: Color(hex: 0xF1F4E8)
        case .jacinto: Color(hex: 0xF0F2FF)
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
        case .cobalto: Color(hex: 0x203978)
        case .pizarra: Color(hex: 0x314649)
        case .oliva: Color(hex: 0x403D21)
        case .terracota: Color(hex: 0x503027)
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
        case .terminalClaro, .terminalOscuro: paletaTerminal.borde
        case .diarioClaro, .diarioOscuro: paletaDiario.borde
        case .arcadeClaro, .arcadeOscuro: paletaArcade.borde
        case .planoClaro, .planoOscuro: paletaPlano.borde
        case .ticketClaro, .ticketOscuro: paletaTicket.borde
        case .claro: Color(hex: 0xD1D1D6)
        case .titanio: Color(hex: 0x929FB2)
        case .arena: Color(hex: 0xDCCBB0)
        case .glaciar: Color(hex: 0x9DC8DF)
        case .lavanda: Color(hex: 0xCDB7DF)
        case .sakura: Color(hex: 0xF0CCD7)
        case .menta: Color(hex: 0xC8E3D6)
        case .limon: Color(hex: 0xC8B361)
        case .melocoton: Color(hex: 0xD1A08B)
        case .salvia: Color(hex: 0xA5B195)
        case .jacinto: Color(hex: 0xA1ACDE)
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
        case .cobalto: Color(hex: 0x506BB1)
        case .pizarra: Color(hex: 0x617D80)
        case .oliva: Color(hex: 0x77734C)
        case .terracota: Color(hex: 0x946859)
        }
    }

    var acento: Color {
        switch self {
        case .terminalClaro, .terminalOscuro: paletaTerminal.azul
        case .diarioClaro, .diarioOscuro: paletaDiario.acento(.bermellon)
        case .arcadeClaro, .arcadeOscuro: paletaArcade.acento
        case .planoClaro, .planoOscuro: paletaPlano.acento
        case .ticketClaro, .ticketOscuro: paletaTicket.acento
        case .claro, .oscuro: Color(hex: 0x32ADE6)
        case .titanio: Color(hex: 0x3E506B)
        case .arena: Color(hex: 0xC2703A)
        case .glaciar: Color(hex: 0x23668C)
        case .lavanda: Color(hex: 0x77488F)
        case .sakura: Color(hex: 0xD6457A)
        case .menta: Color(hex: 0x1FA37A)
        case .limon: Color(hex: 0x755500)
        case .melocoton: Color(hex: 0x983F25)
        case .salvia: Color(hex: 0x425D32)
        case .jacinto: Color(hex: 0x3548A0)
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
        case .cobalto: Color(hex: 0xFFC38A)
        case .pizarra: Color(hex: 0xF6ACC8)
        case .oliva: Color(hex: 0xB9D9F5)
        case .terracota: Color(hex: 0x9DE2D2)
        }
    }

    var texto: Color {
        switch self {
        case .terminalClaro, .terminalOscuro: paletaTerminal.texto
        case .diarioClaro, .diarioOscuro: paletaDiario.texto
        case .arcadeClaro, .arcadeOscuro: paletaArcade.texto
        case .planoClaro, .planoOscuro: paletaPlano.texto
        case .ticketClaro, .ticketOscuro: paletaTicket.texto
        case .claro: Color(hex: 0x000000)
        case .titanio: Color(hex: 0x101722)
        case .arena: Color(hex: 0x2B2118)
        case .glaciar: Color(hex: 0x152F43)
        case .lavanda: Color(hex: 0x33243F)
        case .sakura: Color(hex: 0x331620)
        case .menta: Color(hex: 0x12261E)
        case .limon: Color(hex: 0x28200A)
        case .melocoton: Color(hex: 0x2A1811)
        case .salvia: Color(hex: 0x171F14)
        case .jacinto: Color(hex: 0x151C34)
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
        case .cobalto: Color(hex: 0xF3F5FF)
        case .pizarra: Color(hex: 0xF0F6F5)
        case .oliva: Color(hex: 0xF6F4E4)
        case .terracota: Color(hex: 0xFFF0E9)
        }
    }

    var colorScheme: ColorScheme {
        switch self {
        case .terminalClaro, .diarioClaro, .arcadeClaro, .ticketClaro, .planoClaro: .light
        case .terminalOscuro, .diarioOscuro, .arcadeOscuro, .ticketOscuro, .planoOscuro: .dark
        case .claro, .titanio, .arena, .glaciar, .lavanda, .sakura, .menta, .limon, .melocoton, .salvia, .jacinto: .light
        case .oscuro, .carbon, .azulNoche, .oceano, .bosque, .neon, .cosmico, .aurora, .cereza, .eclipse, .atardecer, .volcan, .cobalto, .pizarra, .oliva, .terracota: .dark
        }
    }

    /// Color de texto (.black o .white) con mayor contraste WCAG sobre `acento`.
    var textoSobreAcento: Color {
        acento.textoContraste
    }

    // MARK: - Bloques de estadísticas

    private var paletaBloques: [(superficie: UInt32, acento: UInt32)] {
        switch self {
        case .planoClaro: [(0xDDF3FF, 0x0284C7), (0xFFF4D6, 0xD97706), (0xDDF7EC, 0x059669), (0xFFE4EA, 0xE11D48)]
        case .planoOscuro: [(0x0C365E, 0x38E8FF), (0x2B2C1B, 0xFFD84D), (0x0C3635, 0x3CE89E), (0x361A2B, 0xFF6B7A)]
        case .ticketClaro: [(0xFDECEF, 0xE63956), (0xEEF1FD, 0x2E44C8), (0xE6F8F2, 0x0B8E69), (0xFEF5E7, 0xD9820B)]
        case .ticketOscuro: [(0x321824, 0xFF5C7A), (0x1C203D, 0x7B8FFF), (0x112C24, 0x2EE6A6), (0x2E2212, 0xFFB830)]
        case .arcadeClaro: [(0xFFF5CC, 0xE59F00), (0xD6F5FF, 0x0086B8), (0xD5F7E0, 0x10963E), (0xFFDCE0, 0xDC2638)]
        case .arcadeOscuro: [(0x241D0B, 0xFFD93B), (0x072438, 0x00F0FF), (0x07291A, 0x2DFF6B), (0x2E0B18, 0xFF3B4E)]
        case .diarioClaro: [(0xFFEFC4, 0xD98E04), (0xDCE8FF, 0x1E56C5), (0xD6F4E7, 0x147D54), (0xFCE0DC, 0xD93829)]
        case .diarioOscuro: [(0x3A2D15, 0xFFC247), (0x1B2B44, 0x6EA8FF), (0x173428, 0x45D49B), (0x3C201D, 0xFF6B5B)]
        case .terminalClaro: [(0xEAEAEB, 0x4078F2), (0xEAEAEB, 0x4078F2), (0xEAEAEB, 0xC18401), (0xEAEAEB, 0x0184BC)]
        case .terminalOscuro: [(0x21252B, 0x61AFEF), (0x21252B, 0x61AFEF), (0x21252B, 0xE5C07B), (0x21252B, 0x56B6C2)]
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
        case .limon:
            [(0xFBF4CE, 0x705100), (0xEEF3D1, 0x455E1E), (0xFAECD4, 0x874B1A), (0xE8F1DC, 0x2F5F48)]
        case .melocoton:
            [(0xFCE9DC, 0x923B22), (0xFBEEDB, 0x734410), (0xF9E3E5, 0x8E344B), (0xECEFE4, 0x3A5E49)]
        case .salvia:
            [(0xE8EEE0, 0x3B552C), (0xE2ECEA, 0x255956), (0xEFECE0, 0x6A4E23), (0xE5E9F0, 0x3A4F73)]
        case .jacinto:
            [(0xE9ECFF, 0x33469B), (0xEFE8FC, 0x623B94), (0xE3EFFB, 0x245387), (0xE3F1F0, 0x225B63)]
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
        case .cobalto:
            [(0x1D3570, 0xFFC58F), (0x193A6E, 0x8FD4FF), (0x283273, 0xD2B8FF), (0x183D65, 0x8CE3C8)]
        case .pizarra:
            [(0x2A3D40, 0xF7B0CB), (0x294148, 0x99D9EA), (0x333C48, 0xCBBCEB), (0x2A413B, 0xA1DFC3)]
        case .oliva:
            [(0x3B391E, 0xBDDCF7), (0x383C20, 0xC9E09E), (0x453B21, 0xF3CF95), (0x323D2B, 0x9EE0C5)]
        case .terracota:
            [(0x4B2D24, 0xA3E6D6), (0x523426, 0xF9C99B), (0x502B30, 0xF7B0BF), (0x3E3228, 0xC9DE9B)]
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
    @ViewBuilder
    func fondoNavegacion(_ tema: TemaApp) -> some View {
        if #available(iOS 18, *), TemaApp.temasClasicos.contains(tema) {
            containerBackground(tema.fondo, for: .navigation)
        } else {
            self
        }
    }

    func filaTema(_ tema: TemaApp) -> some View {
        listRowBackground(tema.superficie)
            .listRowSeparatorTint(tema.linea)
    }
}

// MARK: - Color desde HEX y contraste

extension Color {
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

    fileprivate init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}
