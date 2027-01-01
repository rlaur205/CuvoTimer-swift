import SwiftUI

struct TorneoOnline: Codable, Equatable {
    struct Resultado: Codable, Equatable {
        let milliseconds: Int?
        let inspectionPlusTwo: Bool?
    }

    struct Puesto: Codable, Equatable, Identifiable {
        let id: String
        let name: String
        let results: [Resultado]
        let averageMilliseconds: Int?
        let position: Int
    }

    struct Ronda: Codable, Equatable, Identifiable {
        let stage: Int
        let standings: [Puesto]
        var id: Int { stage }
    }

    let cuts: [Int]
    let stage: Int
    let attempt: Int
    let attemptCount: Int
    let completed: [Ronda]
    let finished: Bool
    let standings: [Puesto]
    let edition: Int?

    var totalRondas: Int { cuts.count + 1 }
    var esFinal: Bool { stage == totalRondas }
    var ultimoIntento: Bool { attempt == attemptCount }
    var intentosMinimosParaClasificar: Int { attemptCount == 5 ? 4 : attemptCount }

    func tituloRonda(_ numero: Int) -> LocalizedStringKey {
        if numero == totalRondas { return "Final" }
        if numero == totalRondas - 1 { return "Semifinal" }
        return "Ronda \(numero)"
    }

    var accionSiguiente: LocalizedStringKey {
        if !ultimoIntento { return "Siguiente scramble" }
        return esFinal ? "Finalizar torneo" : "Cerrar ronda y continuar"
    }
}

struct FormatoTorneoOnline: Equatable {
    private(set) var rondas = 2
    private(set) var cortes: [Int] = [2]

    static func maximoRondas(_ inscritos: Int) -> Int { min(10, inscritos - 1) }

    func limites(indice: Int, inscritos: Int) -> ClosedRange<Int> {
        let quedan = cortes.count - 1 - indice
        let entrada = indice == 0 ? inscritos : cortes[indice - 1]
        return (2 + quedan)...max(2 + quedan, entrada - 1)
    }

    mutating func ajustar(rondas solicitadas: Int, inscritos: Int) {
        rondas = max(2, min(solicitadas, Self.maximoRondas(inscritos)))
        let anteriores = cortes
        cortes = Array(repeating: 2, count: rondas - 1)
        for indice in cortes.indices.dropLast() {
            let rango = limites(indice: indice, inscritos: inscritos)
            let previo = anteriores.indices.contains(indice) && anteriores[indice] > 2 ? anteriores[indice] : rango.upperBound
            cortes[indice] = min(max(previo, rango.lowerBound), rango.upperBound)
        }
    }

    mutating func ajustar(corte: Int, indice: Int, inscritos: Int) {
        let rango = limites(indice: indice, inscritos: inscritos)
        cortes[indice] = min(max(corte, rango.lowerBound), rango.upperBound)
        for siguiente in cortes.indices.dropFirst(indice + 1).dropLast() {
            cortes[siguiente] = min(cortes[siguiente], limites(indice: siguiente, inscritos: inscritos).upperBound)
        }
    }
}

struct HistorialTorneoOnline: Codable, Identifiable {
    let id: String
    let categoria: String
    let torneo: TorneoOnline
    let nombres: [String: String]
    let fecha: Date

    static var registros: [Self] {
        guard let datos = UserDefaults.standard.data(forKey: "competir.torneos-online.historial") else { return [] }
        return (try? JSONDecoder().decode([Self].self, from: datos)) ?? []
    }

    func guardar() {
        let anteriores = Self.registros
        guard !anteriores.contains(where: { $0.id == id }),
              let datos = try? JSONEncoder().encode([self] + anteriores) else { return }
        UserDefaults.standard.set(datos, forKey: "competir.torneos-online.historial")
    }
}

extension DisenoApp {
    var accionIlustradaTorneo: Bool { arteTorneoOnline && self != .retro }
    var fuenteTituloTorneo: Font.Design {
        switch self {
        case .terminal, .retro: .monospaced
        case .diario, .horizonte: .serif
        case .plumon: .rounded
        default: .default
        }
    }
    @MainActor
    var tituloPanelTorneo: Font {
        switch self {
        case .arcade: FuenteArcade.pixel(11)
        case .ticket: FuenteTicket.titulo(18)
        case .plano: FuentePlano.titulo(15)
        default: .system(.subheadline, design: fuenteTituloTorneo, weight: .heavy)
        }
    }

    var arteTorneoOnline: Bool { self != .clasico }
}

private struct DisenoTorneoOnlineKey: EnvironmentKey {
    static let defaultValue: DisenoApp = .clasico
}

extension EnvironmentValues {
    var disenoTorneoOnline: DisenoApp {
        get { self[DisenoTorneoOnlineKey.self] }
        set { self[DisenoTorneoOnlineKey.self] = newValue }
    }
}

struct PaletaTorneoOnline: DynamicProperty {
    @Environment(\.disenoTorneoOnline) private var disenoHeredado
    private let disenoAsignado: DisenoApp?
    private var diseno: DisenoApp { disenoAsignado ?? disenoHeredado }

    init(diseno: DisenoApp? = nil) { disenoAsignado = diseno }

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    var texto: Color {
        switch diseno {
        case .horizonte: horizonte.texto
        case .plumon: plumon.tinta
        case .terminal: tema.paletaTerminal.texto
        case .diario: tema.paletaDiario.texto
        case .arcade: tema.paletaArcade.texto
        case .ticket: tema.paletaTicket.texto
        case .plano: tema.paletaPlano.texto
        default: retro.texto
        }
    }

    var oscura: Bool { tema.colorScheme == .dark }

    var tinta: Color {
        if oscura { return Self.color(0xF5F5F7) }
        switch diseno {
        case .horizonte: return Self.color(0x23182F)
        case .plumon: return Self.color(0x142038)
        case .terminal: return Self.color(0x182230)
        case .diario: return Self.color(0x281B15)
        case .arcade: return Self.color(0x171637)
        case .ticket: return Self.color(0x172336)
        case .plano: return Self.color(0x14243C)
        default: return retro.tinta
        }
    }

    private struct Tintas {
        let lavanda: UInt32
        let amarillo: UInt32
        let lima: UInt32
        let menta: UInt32
        let coral: UInt32
        let naranja: UInt32
    }

    private var tintas: Tintas {
        Self.tintas(diseno: diseno, oscura: oscura)
    }

    private var tintasTextoOscuro: Tintas {
        Self.tintasTextoOscuro(diseno: diseno)
    }

    var lavanda: Color { Self.color(tintas.lavanda) }
    var amarillo: Color { Self.color(tintas.amarillo) }
    var lima: Color { Self.color(tintas.lima) }
    var menta: Color { Self.color(tintas.menta) }
    var coral: Color { Self.color(tintas.coral) }
    var naranja: Color { Self.color(tintas.naranja) }

    static func tintaSobre(_ fondo: Color, diseno: DisenoApp, oscura: Bool, retro: PaletaRetro? = nil) -> Color {
        if !oscura { return tinta(diseno: diseno, retro: retro) }
        if diseno == .retro { return (retro ?? PaletaRetro(oscura: true)).tinta }
        let t = tintasTextoOscuro(diseno: diseno)
        let f = tintas(diseno: diseno, oscura: true)
        if fondo == color(f.lavanda) { return color(t.lavanda) }
        if fondo == color(f.amarillo) { return color(t.amarillo) }
        if fondo == color(f.lima) { return color(t.lima) }
        if fondo == color(f.menta) { return color(t.menta) }
        if fondo == color(f.coral) { return color(t.coral) }
        if fondo == color(f.naranja) { return color(t.naranja) }
        if diseno == .horizonte && fondo == color(0x152E52) { return color(0xA9DCFF) }
        return color(0xF5F5F7)
    }

    static func bordeSobre(_ fondo: Color, diseno: DisenoApp, oscura: Bool, retro: PaletaRetro? = nil) -> Color? {
        guard oscura else { return nil }
        if diseno == .retro { return (retro ?? PaletaRetro(oscura: true)).tinta.opacity(0.28) }
        let t = tintasTextoOscuro(diseno: diseno)
        let f = tintas(diseno: diseno, oscura: true)
        let alpha: Double = switch diseno {
        case .arcade: 1.0
        case .plumon: 0.95
        case .plano: 0.88
        case .ticket: 0.80
        case .diario: 0.72
        case .horizonte: 0.68
        case .terminal: 0.58
        default: 0.65
        }
        if fondo == color(f.lavanda) { return color(t.lavanda).opacity(alpha) }
        if fondo == color(f.amarillo) { return color(t.amarillo).opacity(alpha) }
        if fondo == color(f.lima) { return color(t.lima).opacity(alpha) }
        if fondo == color(f.menta) { return color(t.menta).opacity(alpha) }
        if fondo == color(f.coral) { return color(t.coral).opacity(alpha) }
        if fondo == color(f.naranja) { return color(t.naranja).opacity(alpha) }
        if diseno == .horizonte && fondo == color(0x152E52) { return color(0x8ED0FF).opacity(0.68) }
        return nil
    }

    func tintaSobre(_ fondo: Color) -> Color {
        Self.tintaSobre(fondo, diseno: diseno, oscura: oscura, retro: retro)
    }

    func bordeSobre(_ fondo: Color) -> Color? {
        Self.bordeSobre(fondo, diseno: diseno, oscura: oscura, retro: retro)
    }

    private static func tinta(diseno: DisenoApp, retro: PaletaRetro?) -> Color {
        switch diseno {
        case .horizonte: return color(0x23182F)
        case .plumon: return color(0x142038)
        case .terminal: return color(0x182230)
        case .diario: return color(0x281B15)
        case .arcade: return color(0x171637)
        case .ticket: return color(0x172336)
        case .plano: return color(0x14243C)
        default: return (retro ?? PaletaRetro(oscura: false)).tinta
        }
    }

    private static func tintas(diseno: DisenoApp, oscura: Bool) -> Tintas {
        if oscura {
            switch diseno {
            case .horizonte: return Tintas(lavanda: 0x2C2258, amarillo: 0x4A2B36, lima: 0x3F1F42, menta: 0x143642, coral: 0x451C36, naranja: 0x3F2536)
            case .plumon: return Tintas(lavanda: 0x0B1A2E, amarillo: 0x261F05, lima: 0x0B1A2E, menta: 0x082413, coral: 0x2A0B0B, naranja: 0x291405)
            case .terminal: return Tintas(lavanda: 0x232E40, amarillo: 0x332E24, lima: 0x213238, menta: 0x263327, coral: 0x382529, naranja: 0x32263B)
            case .diario: return Tintas(lavanda: 0x1B2B44, amarillo: 0x362812, lima: 0x341E30, menta: 0x153025, coral: 0x3B1F1C, naranja: 0x382115)
            case .arcade: return Tintas(lavanda: 0x14154F, amarillo: 0x261E07, lima: 0x05243A, menta: 0x062B1A, coral: 0x30091E, naranja: 0x2E1608)
            case .ticket: return Tintas(lavanda: 0x1C203D, amarillo: 0x2C1F0E, lima: 0x281840, menta: 0x0F2B23, coral: 0x361422, naranja: 0x331B12)
            case .plano: return Tintas(lavanda: 0x1F245E, amarillo: 0x25334C, lima: 0x0D385C, menta: 0x0C3847, coral: 0x2E2249, naranja: 0x2B2B47)
            default: return Tintas(lavanda: 0xD9CEFF, amarillo: 0xFFD269, lima: 0xD9F369, menta: 0xA8E7CB, coral: 0xFF907F, naranja: 0xF7A56D)
            }
        }
        switch diseno {
        case .horizonte: return Tintas(lavanda: 0xDED2FF, amarillo: 0xFFD99E, lima: 0xF8C6DB, menta: 0xBCEBD8, coral: 0xFFBAC6, naranja: 0xFFD0AA)
        case .plumon: return Tintas(lavanda: 0xBFD7FF, amarillo: 0xFFE282, lima: 0xBFD7FF, menta: 0xBDECCE, coral: 0xFFBFC5, naranja: 0xFFD39C)
        case .terminal: return Tintas(lavanda: 0xB5CCF5, amarillo: 0xF0CB83, lima: 0x9CDCD3, menta: 0xB4D9A2, coral: 0xEFB2B7, naranja: 0xEEC3A1)
        case .diario: return Tintas(lavanda: 0xCADAF4, amarillo: 0xF2CD81, lima: 0xF1B3A5, menta: 0xBDE6D0, coral: 0xF1B3A5, naranja: 0xF5D29D)
        case .arcade: return Tintas(lavanda: 0xB9A9FF, amarillo: 0xFFDA35, lima: 0x73E0FF, menta: 0x9DE982, coral: 0xFF91BD, naranja: 0xFFBA68)
        case .ticket: return Tintas(lavanda: 0xC7D3FF, amarillo: 0xFFE19A, lima: 0xF6B6BD, menta: 0xB1E5CC, coral: 0xF6B6BD, naranja: 0xF8C4A1)
        case .plano: return Tintas(lavanda: 0xC5CFFF, amarillo: 0xFFDF8E, lima: 0x91DAF9, menta: 0xA0E4D0, coral: 0xFFB5B1, naranja: 0xFFD0A0)
        default: return Tintas(lavanda: 0xD9CEFF, amarillo: 0xFFD269, lima: 0xD6E875, menta: 0xA8E7CB, coral: 0xFF907F, naranja: 0xFFB580)
        }
    }

    private static func tintasTextoOscuro(diseno: DisenoApp) -> Tintas {
        switch diseno {
        case .horizonte: Tintas(lavanda: 0xE3D9FF, amarillo: 0xFFD782, lima: 0xFFB3C9, menta: 0x7EF7CF, coral: 0xFFA6BA, naranja: 0xFFC096)
        case .plumon: Tintas(lavanda: 0x60A5FA, amarillo: 0xFFD43B, lima: 0x60A5FA, menta: 0x4ADE80, coral: 0xFF5C5C, naranja: 0xFB923C)
        case .terminal: Tintas(lavanda: 0x61AFEF, amarillo: 0xE5C07B, lima: 0x56B6C2, menta: 0x98C379, coral: 0xE06C75, naranja: 0xC678DD)
        case .diario: Tintas(lavanda: 0x82B6FF, amarillo: 0xFFC95C, lima: 0xF099D0, menta: 0x58E0AA, coral: 0xFF8577, naranja: 0xFFA470)
        case .arcade: Tintas(lavanda: 0xC4BDFF, amarillo: 0xFFE45E, lima: 0x5CF7FF, menta: 0x6BFF96, coral: 0xFF7ACD, naranja: 0xFFA954)
        case .ticket: Tintas(lavanda: 0x96A6FF, amarillo: 0xFFCB63, lima: 0xD3A4FF, menta: 0x4CF0B8, coral: 0xFF809A, naranja: 0xFF996B)
        case .plano: Tintas(lavanda: 0xD6B0FF, amarillo: 0xFFE27A, lima: 0x80F1FF, menta: 0x78F2BE, coral: 0xFF99A3, naranja: 0xFFB978)
        default: Tintas(lavanda: 0x1D2520, amarillo: 0x1D2520, lima: 0x1D2520, menta: 0x1D2520, coral: 0x1D2520, naranja: 0x1D2520)
        }
    }

    private static func color(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

struct MarcoTorneoOnline: ViewModifier {
    let diseno: DisenoApp
    var color: Color? = nil
    var compacto = false
    var amigos = false
    var borde: Color? = nil
    var cabecera = false
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    func body(content: Content) -> some View {
        let oscura = tema.colorScheme == .dark
        let radio: CGFloat = compacto ? 7 : 16
        switch diseno {
        case .horizonte:
            let forma = RoundedRectangle(cornerRadius: radio)
            content.background {
                if let color, amigos {
                    forma.fill(LinearGradient(colors: [color.opacity(0.64), color], startPoint: .topLeading, endPoint: .bottomTrailing))
                } else if let color, oscura {
                    ZStack {
                        forma.fill(horizonte.superficieSolida)
                        forma.fill(LinearGradient(
                            colors: [(borde ?? color).opacity(0.30), color.opacity(0.92)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ))
                    }
                } else {
                    forma.fill(color ?? (amigos ? horizonte.superficie : horizonte.superficieSolida))
                }
            }
            .overlay { forma.strokeBorder(borde ?? horizonte.borde, lineWidth: borde == nil ? 1 : (oscura ? 1.25 : 1.3)).allowsHitTesting(false) }
        case .plumon:
            let esNeutra = color == nil || color == plumon.fondo || color == plumon.superficie || color == tema.fondo || color == tema.superficie
            content
                .background(color ?? plumon.superficie, in: RoundedRectangle(cornerRadius: radio))
                .marcoPlumon(color: borde ?? (esNeutra ? plumon.tinta : .black.opacity(0.62)),
                             semilla: compacto ? 418 : 411, grosor: borde != nil ? 2.2 : compacto ? 1.5 : 2.8, radio: radio)
        case .terminal:
            let terminal = tema.paletaTerminal
            content
                .background(color ?? terminal.superficie)
                .overlay { Rectangle().strokeBorder(borde.map { oscura && color != nil ? $0.opacity(0.45) : $0 } ?? terminal.borde, lineWidth: borde == nil ? 1 : 1.1).allowsHitTesting(false) }
                .overlay(alignment: .leading) {
                    if color == nil {
                        terminal.cian.frame(width: oscura ? 3 : 2).allowsHitTesting(false)
                    } else if oscura, let barra = borde {
                        barra.opacity(1).frame(width: 3).allowsHitTesting(false)
                    }
                }
        case .diario:
            let papel = tema.paletaDiario
            if let color {
                content
                    .background(color, in: RoundedRectangle(cornerRadius: 4))
                    .overlay {
                        RoundedRectangle(cornerRadius: 4)
                            .strokeBorder(borde ?? papel.borde.opacity(0.65), lineWidth: borde == nil ? 1 : 1.35)
                            .allowsHitTesting(false)
                    }
                    .overlay(alignment: .top) {
                        if oscura && cabecera, let b = borde {
                            b.opacity(0.55).frame(height: 1).padding(.horizontal, 6).padding(.top, 3).allowsHitTesting(false)
                        }
                    }
                    .overlay(alignment: .bottom) {
                        if oscura && cabecera, let b = borde {
                            b.opacity(0.55).frame(height: 1).padding(.horizontal, 6).padding(.bottom, 3).allowsHitTesting(false)
                        }
                    }
            } else {
                content.recorteDiario(papel, radio: 6, doble: true)
            }
        case .arcade:
            let arcade = tema.paletaArcade
            content.marcoArcade(arcade, fondo: color, borde: borde, paso: compacto ? 3 : 5,
                                doble: !compacto,
                                sombra: compacto ? (oscura && color != nil ? CGSize(width: 2, height: 3) : .zero) : CGSize(width: 2, height: 4),
                                grosor: compacto ? (oscura && color != nil ? 2 : 1.5) : 2)
        case .ticket:
            let ticket = tema.paletaTicket
            content.marcoTicket(ticket, corte: (amigos || (oscura && color == nil)) ? .lateral(0.5) : .sencillo,
                                fondo: color, borde: borde ?? (oscura && color == nil ? Color(red: 0x4D/255, green: 0x45/255, blue: 0x68/255) : nil),
                                radio: compacto ? 6 : 12, mordida: compacto ? (amigos ? 3.8 : 2.5) : (oscura ? 6.5 : 5.5),
                                sombra: !compacto)
        case .plano:
            let plano = tema.paletaPlano
            if compacto {
                content.placaPlano(plano, fondo: color, borde: borde, corte: 5, grosor: borde == nil ? 1.2 : (oscura ? 1.5 : 1.4))
            } else {
                content.marcoPlano(plano, fondo: color)
            }
        default:
            if oscura {
                let forma = RoundedRectangle(cornerRadius: compacto ? 6 : 10, style: .continuous)
                let relieve: CGFloat = color == nil ? 5 : (compacto ? 2 : 3)
                content
                    .background(color ?? retro.papel, in: forma)
                    .background { forma.fill(retro.sombra).offset(x: relieve, y: relieve + 1) }
                    .overlay {
                        forma.strokeBorder(color == nil ? retro.linea : (borde ?? retro.tinta.opacity(0.28)),
                                           lineWidth: color == nil ? 2 : 1.2)
                            .allowsHitTesting(false)
                    }
            } else {
                content.cajaRetro(color, radio: compacto ? 6 : 10, desplazamiento: compacto ? 1 : 3, grosor: compacto ? 1.6 : 2)
            }
        }
    }
}

struct SelloTorneo<Contenido: View>: View {
    let color: Color
    var codigoGrande = false
    var monoespaciado = false
    var cabecera = false
    @ViewBuilder var contenido: () -> Contenido
    @Environment(\.disenoTorneoOnline) private var diseno
    private var arte = PaletaTorneoOnline()

    var body: some View {
        contenido()
            .font(codigoGrande
                  ? .system(size: 16, weight: .heavy, design: .monospaced)
                  : monoespaciado
                  ? .system(size: 14, weight: .bold, design: .monospaced)
                  : .system(.caption, design: diseno.fuenteTituloTorneo, weight: .bold))
            .foregroundStyle(arte.tintaSobre(color))
            .padding(.horizontal, codigoGrande ? 10 : 8)
            .padding(.vertical, codigoGrande ? 6 : 5)
            .modifier(MarcoTorneoOnline(diseno: diseno, color: color, compacto: true,
                                        borde: arte.bordeSobre(color), cabecera: cabecera))
    }
}

struct DatoTematicoTorneo<Valor: View>: View {
    let titulo: LocalizedStringKey
    var icono: String? = nil
    var color: Color
    var monoespaciado = false
    @ViewBuilder var valor: () -> Valor

    var body: some View {
        HStack(spacing: 8) {
            if let icono { Label(titulo, systemImage: icono) }
            else { Text(titulo) }
            Spacer(minLength: 4)
            SelloTorneo(color: color, monoespaciado: monoespaciado, contenido: valor)
        }
        .font(.subheadline.weight(.semibold))
    }
}

struct PanelTorneoOnline<Contenido: View>: View {
    var titulo: LocalizedStringKey?
    var icono: String?
    let diseno: DisenoApp
    var acentoTematico: Color?
    @ViewBuilder var contenido: () -> Contenido
    private var arte = PaletaTorneoOnline()

    init(_ titulo: LocalizedStringKey? = nil, icono: String? = nil, diseno: DisenoApp, acentoTematico: Color? = nil,
         @ViewBuilder contenido: @escaping () -> Contenido) {
        self.titulo = titulo
        self.icono = icono
        self.diseno = diseno
        self.acentoTematico = acentoTematico
        self.contenido = contenido
    }

    var body: some View {
        if !diseno.arteTorneoOnline {
            PanelSalaClasica(titulo, icono: icono, contenido: contenido)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                if let titulo {
                    SelloTorneo(color: acentoTematico ?? arte.lavanda, cabecera: true) {
                        HStack {
                            if let icono { Label(titulo, systemImage: icono) }
                            else { Text(titulo) }
                            Spacer(minLength: 0)
                        }
                        .font(diseno.tituloPanelTorneo)
                    }
                    .accessibilityAddTraits(.isHeader)
                    if diseno == .ticket && arte.oscura {
                        Path { p in
                            p.move(to: .zero)
                            p.addLine(to: CGPoint(x: 1000, y: 0))
                        }
                        .stroke(Color(red: 0x4D/255, green: 0x45/255, blue: 0x68/255).opacity(0.85),
                                style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [5, 4]))
                        .frame(height: 1)
                        .clipped()
                    }
                }
                contenido()
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(MarcoTorneoOnline(diseno: diseno))
            .foregroundStyle(arte.texto)
            .environment(\.disenoTorneoOnline, diseno)
        }
    }
}

struct ConfigurarTorneoOnlineView: View {
    let inscritos: Int
    @Binding var formato: FormatoTorneoOnline
    var diseno: DisenoApp = .clasico
    @Environment(\.temaApp) private var tema
    private var arte = PaletaTorneoOnline()

    var body: some View {
        PanelTorneoOnline("Formato del torneo", icono: "list.number", diseno: diseno, acentoTematico: arte.amarillo) {
            if inscritos < 3 {
                Label("Se necesitan al menos 3 competidores.", systemImage: "person.3")
                    .font(.subheadline)
            } else {
                if inscritos == 3 {
                    if diseno.arteTorneoOnline { DatoTematicoTorneo(titulo: "Rondas", color: arte.lavanda) { Text("2") } }
                    else { LabeledContent("Rondas", value: "2") }
                } else {
                    LabeledContent("Rondas") {
                        Picker("Rondas", selection: Binding(
                            get: { formato.rondas },
                            set: { formato.ajustar(rondas: $0, inscritos: inscritos) }
                        )) {
                            ForEach(2...FormatoTorneoOnline.maximoRondas(inscritos), id: \.self) { cantidad in
                                Text("\(cantidad)").tag(cantidad)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .accessibilityIdentifier("torneo-rondas")
                    }
                }
                ForEach(formato.cortes.indices.dropLast(), id: \.self) { indice in
                    let entrada = indice == 0 ? inscritos : formato.cortes[indice - 1]
                    Stepper(value: Binding(
                        get: { formato.cortes[indice] },
                        set: { formato.ajustar(corte: $0, indice: indice, inscritos: inscritos) }
                    ), in: formato.limites(indice: indice, inscritos: inscritos)) {
                        LabeledContent("Ronda \(indice + 1)", value: String(localized: "Pasan \(formato.cortes[indice]) de \(entrada)"))
                    }
                }
                if diseno.arteTorneoOnline {
                    Divider()
                } else {
                    Rectangle().fill(tema.linea.opacity(0.65)).frame(height: 1)
                }
                if diseno.arteTorneoOnline { DatoTematicoTorneo(titulo: "Final", color: arte.menta) { Text("2 jugadores") } }
                else { LabeledContent("Final", value: String(localized: "2 jugadores")) }
            }
        }
        .tint(diseno.arteTorneoOnline ? arte.texto : PaletaSalaClasica(tema: tema).tintaAcento)
    }
}

struct ClasificacionTorneoOnlineView: View {
    let torneo: TorneoOnline
    let categoria: String
    let nombre: (TorneoOnline.Puesto) -> String
    var repetir: (() -> Void)? = nil
    var puedeRepetir = true
    var errorRepeticion: String? = nil
    var diseno: DisenoApp = .clasico
    var alSalir: (() -> Void)? = nil
    @Environment(\.dismiss) private var cerrar
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.temaApp) private var tema
    @Environment(\.locale) private var locale
    private var arte = PaletaTorneoOnline()
    @State private var seleccion: Int?

    var body: some View {
        let colores = PaletaSalaClasica(tema: tema)
        let tematico = diseno.arteTorneoOnline
        let texto = tematico ? arte.texto : tema.texto
        let acento = tematico ? arte.texto : colores.tintaAcento
        let secundario = tematico ? arte.texto.opacity(0.74) : colores.secundario
        let peligro = tematico ? arte.coral : colores.peligro
        let numero = seleccion ?? torneo.stage
        let cerrada = torneo.completed.first { $0.stage == numero }
        let clasificacion = cerrada?.standings ?? torneo.standings
        let avance = torneo.cuts.indices.contains(numero - 1) ? torneo.cuts[numero - 1] : nil
        let esperandoIntentos = clasificacion.contains { $0.results.count < torneo.intentosMinimosParaClasificar }

        PantallaConCabeceraDesplazable {
            cabecera
        } contenido: {
            LazyVStack(alignment: .leading, spacing: diseno == .plano ? 18 : 14) {
                if let ganador = torneo.finished ? torneo.completed.last?.standings.first : nil {
                    PanelTorneoOnline(diseno: diseno) {
                        Label {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Ganador del torneo").font(.subheadline)
                                Text(nombre(ganador)).font(.title2.weight(.bold))
                            }
                        } icon: {
                            Image(systemName: "trophy.fill").font(.title2)
                        }
                        .foregroundStyle(acento)
                        .accessibilityIdentifier("torneo-ganador")
                        if let repetir {
                            let boton = Button("Repetir torneo", systemImage: "arrow.clockwise", action: repetir)
                            Group {
                                switch diseno {
                                case .retro: boton.buttonStyle(BotonRetro(relleno: arte.naranja))
                                case .horizonte: boton.buttonStyle(BotonHorizonte(estilo: .primario))
                                case .plumon: boton.buttonStyle(BotonPlumon(color: arte.tinta, semilla: 410))
                                case .clasico: boton.buttonSalaNativo(destacado: true)
                                default: boton.buttonStyle(BotonAccionTematicoTorneo(diseno: diseno, color: arte.amarillo))
                                }
                            }
                            .disabled(!puedeRepetir)
                            .accessibilityIdentifier("torneo-repetir")
                            if let errorRepeticion {
                                Text(errorRepeticion).font(.subheadline).foregroundStyle(peligro)
                            }
                        }
                    }
                }
                PanelTorneoOnline("Clasificación", icono: "chart.bar.fill", diseno: diseno, acentoTematico: arte.lima) {
                    LabeledContent("Ronda") {
                        Picker("Ronda", selection: Binding(
                            get: { numero }, set: { seleccion = $0 == torneo.stage ? nil : $0 }
                        )) {
                            ForEach(1...torneo.stage, id: \.self) { etapa in
                                Text(torneo.tituloRonda(etapa)).tag(etapa)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .padding(.horizontal, tematico ? 4 : 0)
                        .background {
                            if tematico {
                                Color.clear.modifier(MarcoTorneoOnline(diseno: diseno, color: arte.lavanda, compacto: true,
                                                                       borde: arte.bordeSobre(arte.lavanda)))
                            }
                        }
                        .tint(tematico ? arte.tintaSobre(arte.lavanda) : acento)
                    }
                    if let avance {
                        if tematico {
                            SelloTorneo(color: arte.menta) { Label("Pasan \(avance) de \(clasificacion.count)", systemImage: "arrow.up.right") }
                        } else {
                            Label("Pasan \(avance) de \(clasificacion.count)", systemImage: "arrow.up.right")
                                .font(.subheadline).foregroundStyle(secundario)
                        }
                    }
                    if esperandoIntentos {
                        Label("La clasificación se ordenará cuando todos tengan \(torneo.intentosMinimosParaClasificar) intentos.",
                              systemImage: "clock")
                            .font(.subheadline)
                            .foregroundStyle(secundario)
                    }
                }
                ForEach(clasificacion) { puesto in
                    let fueraDelCorte = avance.map { puesto.position > $0 } ?? false
                    PanelTorneoOnline(diseno: diseno) {
                        HStack(alignment: .center, spacing: 10) {
                            if tematico {
                                SelloTorneo(color: fueraDelCorte ? arte.coral : puesto.position == 1 ? arte.amarillo : arte.menta) {
                                    Text(puesto.position > 0 ? "\(puesto.position)" : "—").frame(minWidth: 12)
                                }
                                .accessibilityHidden(puesto.position == 0)
                            } else if puesto.position > 0 {
                                Text("\(puesto.position)")
                                    .font(.subheadline.bold().monospacedDigit())
                                    .foregroundStyle(fueraDelCorte ? peligro : texto)
                                    .padding(8)
                                    .background(fueraDelCorte ? peligro.opacity(0.14) : colores.realce,
                                                in: RoundedRectangle(cornerRadius: 8))
                                    .accessibilityValue(fueraDelCorte && cerrada == nil ? Text("Fuera del corte provisional") : Text(""))
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(nombre(puesto)).font(.headline).lineLimit(2)
                                if cerrada != nil, let avance {
                                    Label(puesto.position <= avance ? "Clasificado" : "Eliminado",
                                          systemImage: puesto.position <= avance ? "checkmark.circle" : "xmark.circle")
                                        .font(.caption)
                                        .foregroundStyle(fueraDelCorte ? peligro : acento)
                                }
                            }
                            Spacer(minLength: 4)
                            let etiquetaMetrica = torneo.attemptCount == 5 && !esperandoIntentos && puesto.results.count == 4
                                ? String(localized: "Ao5 provisional") : FormatoCompetencia.para(categoria: categoria).rawValue
                            if tematico {
                                SelloTorneo(color: fueraDelCorte ? arte.coral : arte.lavanda) {
                                    HStack(spacing: 6) {
                                        Text(etiquetaMetrica)
                                        Text(promedio(puesto)).font(.system(.subheadline, design: .monospaced, weight: .heavy))
                                    }
                                    .fixedSize(horizontal: true, vertical: false)
                                }
                            } else {
                                HStack(spacing: 6) {
                                    Text(etiquetaMetrica).font(.caption)
                                    Text(promedio(puesto)).font(.subheadline.weight(.bold).monospacedDigit())
                                }
                                .fixedSize(horizontal: true, vertical: false)
                                .foregroundStyle(acento)
                            }
                        }
                        if !puesto.results.isEmpty {
                            if diseno.arteTorneoOnline {
                                Divider()
                            } else {
                                Rectangle().fill(tema.linea.opacity(0.65)).frame(height: 1)
                            }
                            ViewThatFits(in: .horizontal) {
                                HStack(spacing: 8) { resultados(puesto) }
                                VStack(alignment: .leading, spacing: 8) { resultados(puesto) }
                            }
                        }
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: 590)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(texto)
        .tint(acento)
        .background { if !tematico { colores.fondo.ignoresSafeArea() } }
        .toolbar(.hidden, for: .navigationBar)
    }

    @ViewBuilder
    private var cabecera: some View {
        let volver = alSalir == nil
        let accion = alSalir ?? { cerrar() }
        let etiqueta: LocalizedStringKey = volver ? "Volver" : "Salir de la sala"
        let icono = volver ? "chevron.left" : "xmark"

        switch diseno {
        case .clasico:
            CabeceraNativaDesplazable(titulo: Text("Torneo online"), alineacion: .leading) {
                BotonCabeceraClasica(titulo: etiqueta, icono: icono, accion: accion)
            }
        case .terminal:
            PestanaTerminal(titulo: Text("Torneo online")) {
                BotonTerminal(etiqueta, icono: icono, accion: accion)
            }
        case .diario:
            CabeceraDiario(titulo: "Torneo online", volver: accion, tituloVolver: etiqueta, iconoVolver: icono) {}
                .padding(.horizontal, 16)
        case .arcade:
            CabeceraArcade(titulo: "Torneo online") {
                ArcadePulsador(titulo: etiqueta, icono: icono, tinta: .rojo, accion: accion)
            }
        case .ticket:
            CabeceraTicket(titulo: "Torneo online") {
                BotonIconoTicket(titulo: etiqueta, icono: icono, accion: accion)
            }
        case .plano:
            CabeceraPlano(titulo: "Torneo online") {
                HerramientaPlano(titulo: etiqueta, icono: icono, color: tema.paletaPlano.coral,
                                fondoSolido: true, accion: accion)
            }
        default:
            Text("Torneo online")
                .font(.system(size: 17, weight: .semibold, design: diseno.fuenteTituloTorneo))
                .padding(.horizontal, 54)
                .frame(maxWidth: .infinity, minHeight: 50)
                .foregroundStyle(diseno == .horizonte ? horizonte.texto : diseno == .plumon ? plumon.tinta : retro.texto)
                .accessibilityAddTraits(.isHeader)
                .overlay(alignment: .leading) {
                    Group {
                        if diseno == .horizonte && horizonte.oscura {
                            Button(action: accion) {
                                Image(systemName: icono)
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(horizonte.acento)
                                    .frame(width: 44, height: 44)
                                    .background(horizonte.superficieSolida.opacity(0.92), in: Circle())
                                    .overlay { Circle().strokeBorder(horizonte.acento.opacity(0.45), lineWidth: 1) }
                                    .contentShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(etiqueta)
                        } else if diseno == .horizonte {
                            IconoBotonHorizonte(titulo: etiqueta, icono: icono, accion: accion)
                        } else if diseno == .plumon {
                            IconoBotonPlumon(titulo: etiqueta, icono: icono, semilla: 419, accion: accion)
                        } else {
                            IconoBotonRetro(titulo: etiqueta, icono: icono,
                                            relleno: retro.coral, accion: accion)
                        }
                    }
                    .padding(.leading, 16)
                }
                .background(diseno == .horizonte || diseno == .plumon ? .clear : retro.fondo)
        }
    }

    private func promedio(_ puesto: TorneoOnline.Puesto) -> String {
        if let marca = puesto.averageMilliseconds { return FormatoVisualTiempo.compacto.aplicar(ConfiguracionCompetencia.texto(marca / 10, locale: locale)) }
        return puesto.results.count == torneo.attemptCount ? "DNF" : "—"
    }

    private func resultados(_ puesto: TorneoOnline.Puesto) -> some View {
        ForEach(Array(puesto.results.enumerated()), id: \.offset) { _, resultado in
            let tiempo = resultado.milliseconds.map { FormatoVisualTiempo.compacto.aplicar(ConfiguracionCompetencia.texto($0 / 10, locale: locale)) } ?? "DNF"
            let marca = resultado.inspectionPlusTwo == true ? "\(tiempo) +2" : tiempo
            if diseno.arteTorneoOnline {
                SelloTorneo(color: resultado.milliseconds == nil ? arte.coral : resultado.inspectionPlusTwo == true ? arte.amarillo : arte.menta) {
                    Text(verbatim: marca).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                }
            } else {
                Text(verbatim: marca).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(tema.texto)
                    .padding(.horizontal, 8).padding(.vertical, 5)
                    .background(PaletaSalaClasica(tema: tema).campo, in: Capsule())
            }
        }
    }
}

struct BotonAccionTematicoTorneo: ButtonStyle {
    @Environment(\.isEnabled) private var habilitado
    let diseno: DisenoApp
    let color: Color
    var amigos = false
    var secundarioColorido = false
    var textoExplicito: Color? = nil
    var bordeExplicito: Color? = nil
    var unaLinea = false
    @Environment(\.temaApp) private var tema
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    func makeBody(configuration: Configuration) -> some View {
        let oscura = tema.colorScheme == .dark
        let deshabilitadoTorneo = !amigos && !habilitado
        let fondoDeshabilitado: Color = switch diseno {
        case .horizonte: horizonte.superficieSolida
        case .plumon: oscura ? tema.superficie : plumon.fondo
        case .terminal: tema.paletaTerminal.superficie
        case .diario: tema.paletaDiario.superficie
        case .arcade: tema.paletaArcade.superficie
        case .ticket: tema.paletaTicket.superficie
        case .plano: tema.paletaPlano.superficie
        default: tema.superficie
        }
        let estiloSecundario: (fondo: Color, borde: Color, tinta: Color)? = {
            guard secundarioColorido && !deshabilitadoTorneo else { return nil }
            switch diseno {
            case .horizonte:
                return oscura
                    ? (Color(red: 0x2C/255, green: 0x22/255, blue: 0x58/255), Color(red: 0xD2/255, green: 0xC4/255, blue: 0xFF/255).opacity(0.68), Color(red: 0xE3/255, green: 0xD9/255, blue: 0xFF/255))
                    : (Color(red: 0xEF/255, green: 0xE9/255, blue: 0xFA/255), Color(red: 0x8C/255, green: 0x72/255, blue: 0xCC/255), Color(red: 0x4D/255, green: 0x34/255, blue: 0x94/255))
            case .plumon:
                return oscura
                    ? (Color(red: 0x0B/255, green: 0x1A/255, blue: 0x2E/255), Color(red: 0x60/255, green: 0xA5/255, blue: 0xFA/255).opacity(0.95), Color(red: 0x60/255, green: 0xA5/255, blue: 0xFA/255))
                    : (Color(red: 0xE8/255, green: 0xF0/255, blue: 0xFE/255), Color(red: 0x1B/255, green: 0x5F/255, blue: 0xD9/255), Color(red: 0x1B/255, green: 0x5F/255, blue: 0xD9/255))
            case .terminal:
                return oscura
                    ? (Color(red: 0x23/255, green: 0x2E/255, blue: 0x40/255), Color(red: 0x61/255, green: 0xAF/255, blue: 0xEF/255).opacity(0.58), Color(red: 0x61/255, green: 0xAF/255, blue: 0xEF/255))
                    : (Color(red: 0xE6/255, green: 0xEE/255, blue: 0xFA/255), Color(red: 0x40/255, green: 0x78/255, blue: 0xF2/255), Color(red: 0x2A/255, green: 0x5C/255, blue: 0xC7/255))
            case .diario:
                return oscura
                    ? (Color(red: 0x1B/255, green: 0x2B/255, blue: 0x44/255), Color(red: 0x6E/255, green: 0xA8/255, blue: 0xFF/255).opacity(0.72), Color(red: 0x82/255, green: 0xB6/255, blue: 0xFF/255))
                    : (Color(red: 0xE6/255, green: 0xEC/255, blue: 0xF5/255), Color(red: 0x2B/255, green: 0x4D/255, blue: 0x82/255), Color(red: 0x23/255, green: 0x40/255, blue: 0x6E/255))
            case .arcade:
                return oscura
                    ? (Color(red: 0x14/255, green: 0x15/255, blue: 0x4F/255), Color(red: 0x7C/255, green: 0x6B/255, blue: 0xFF/255), Color(red: 0xC4/255, green: 0xBD/255, blue: 0xFF/255))
                    : (Color(red: 0xEC/255, green: 0xE7/255, blue: 0xFF/255), Color(red: 0x4C/255, green: 0x3A/255, blue: 0xA8/255), Color(red: 0x22/255, green: 0x19/255, blue: 0x5E/255))
            case .ticket:
                return oscura
                    ? (Color(red: 0x1C/255, green: 0x20/255, blue: 0x3D/255), Color(red: 0x7B/255, green: 0x8F/255, blue: 0xFF/255).opacity(0.80), Color(red: 0x96/255, green: 0xA6/255, blue: 0xFF/255))
                    : (Color(red: 0xEC/255, green: 0xEF/255, blue: 0xFB/255), Color(red: 0x4A/255, green: 0x58/255, blue: 0x99/255), Color(red: 0x2D/255, green: 0x38/255, blue: 0x6E/255))
            case .plano:
                return oscura
                    ? (Color(red: 0x1F/255, green: 0x24/255, blue: 0x5E/255), Color(red: 0xC0/255, green: 0x84/255, blue: 0xFC/255).opacity(0.88), Color(red: 0xD6/255, green: 0xB0/255, blue: 0xFF/255))
                    : (Color(red: 0xE4/255, green: 0xEC/255, blue: 0xF8/255), Color(red: 0x2D/255, green: 0x58/255, blue: 0xA8/255), Color(red: 0x17/255, green: 0x3B/255, blue: 0x7A/255))
            default:
                return nil
            }
        }()
        let tintaDeshabilitada: Color = switch diseno {
        case .horizonte: horizonte.secundario
        case .terminal: tema.paletaTerminal.secundario
        case .arcade: tema.paletaArcade.secundario
        default: tema.texto.opacity(0.52)
        }
        if diseno == .retro {
            if deshabilitadoTorneo {
                let paleta = PaletaRetro(oscura: oscura)
                let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
                configuration.label
                    .font(.system(.subheadline, design: .monospaced, weight: .bold))
                    .foregroundStyle(paleta.secundario)
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(paleta.papel, in: forma)
                    .overlay { forma.strokeBorder(paleta.linea.opacity(0.65), lineWidth: 1.5) }
            } else if oscura && !amigos {
                let paleta = PaletaRetro(oscura: true)
                let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
                configuration.label
                    .font(.system(.subheadline, design: .monospaced, weight: .bold))
                    .foregroundStyle(PaletaTorneoOnline.tintaSobre(color, diseno: .retro, oscura: true, retro: paleta))
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(color, in: forma)
                    .background { forma.fill(paleta.sombra).offset(x: 3, y: 4) }
                    .overlay { forma.strokeBorder(paleta.tinta.opacity(0.28), lineWidth: 1.2) }
            } else {
                BotonRetro(relleno: color).makeBody(configuration: configuration)
            }
        } else {
            configuration.label
                .font(amigos && diseno == .arcade ? FuenteArcade.pixel(12.65)
                      : unaLinea && diseno == .arcade ? FuenteArcade.pixel(10.5)
                      : [.arcade, .ticket, .plano].contains(diseno) ? diseno.tituloPanelTorneo
                      : .system(.subheadline, design: diseno == .terminal ? .monospaced : diseno == .diario ? .serif : .default, weight: .bold))
                .textCase(diseno == .plano ? .uppercase : nil)
                .lineLimit(unaLinea ? 1 : nil)
                .minimumScaleFactor(unaLinea ? 0.72 : 1)
                .multilineTextAlignment(.center)
                .foregroundStyle(deshabilitadoTorneo ? tintaDeshabilitada
                                 : textoExplicito ?? estiloSecundario?.tinta
                                 ?? (amigos && diseno == .ticket
                                        ? AcentoSalaAmigos.azul.tintaControl(diseno, oscuro: oscura)
                                        : (oscura && !amigos ? PaletaTorneoOnline.tintaSobre(color, diseno: diseno, oscura: true) : .black.opacity(0.85))))
                .padding(.horizontal, unaLinea ? 9 : 12)
                .frame(minHeight: 44)
                .modifier(MarcoTorneoOnline(diseno: diseno,
                                            color: deshabilitadoTorneo ? fondoDeshabilitado : (estiloSecundario?.fondo ?? color),
                                            compacto: true, amigos: amigos,
                                            borde: deshabilitadoTorneo ? nil : (bordeExplicito ?? estiloSecundario?.borde ?? (amigos ? nil : PaletaTorneoOnline.bordeSobre(color, diseno: diseno, oscura: oscura)))))
                .opacity(habilitado ? (configuration.isPressed ? 0.72 : 1) : (deshabilitadoTorneo ? 1 : 0.48))
        }
    }
}

struct TarjetaParticipantesTorneo: ViewModifier {
    let diseno: DisenoApp
    let torneo: Bool

    func body(content: Content) -> some View {
        if torneo && diseno.arteTorneoOnline {
            content.padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .modifier(MarcoTorneoOnline(diseno: diseno))
        } else {
            content.tarjetaSala(diseno: diseno, semilla: 1531, acento: nil)
        }
    }
}
