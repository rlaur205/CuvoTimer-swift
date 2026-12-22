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

    var tinta: Color {
        switch diseno {
        case .horizonte: Self.color(0x23182F)
        case .plumon: Self.color(0x142038)
        case .terminal: Self.color(0x182230)
        case .diario: Self.color(0x281B15)
        case .arcade: Self.color(0x171637)
        case .ticket: Self.color(0x172336)
        case .plano: Self.color(0x14243C)
        default: retro.tinta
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

    private var tintas: Tintas? {
        switch diseno {
        case .horizonte: Tintas(lavanda: 0xDED2FF, amarillo: 0xFFD99E, lima: 0xF8C6DB, menta: 0xBCEBD8, coral: 0xFFBAC6, naranja: 0xFFD0AA)
        case .plumon: Tintas(lavanda: 0xBFD7FF, amarillo: 0xFFE282, lima: 0xBFD7FF, menta: 0xBDECCE, coral: 0xFFBFC5, naranja: 0xFFD39C)
        case .terminal: Tintas(lavanda: 0xB5CCF5, amarillo: 0xF0CB83, lima: 0x9CDCD3, menta: 0xB4D9A2, coral: 0xEFB2B7, naranja: 0xEEC3A1)
        case .diario: Tintas(lavanda: 0xCADAF4, amarillo: 0xF2CD81, lima: 0xF1B3A5, menta: 0xBDE6D0, coral: 0xF1B3A5, naranja: 0xF5D29D)
        case .arcade: Tintas(lavanda: 0xB9A9FF, amarillo: 0xFFDA35, lima: 0x73E0FF, menta: 0x9DE982, coral: 0xFF91BD, naranja: 0xFFBA68)
        case .ticket: Tintas(lavanda: 0xC7D3FF, amarillo: 0xFFE19A, lima: 0xF6B6BD, menta: 0xB1E5CC, coral: 0xF6B6BD, naranja: 0xF8C4A1)
        case .plano: Tintas(lavanda: 0xC5CFFF, amarillo: 0xFFDF8E, lima: 0x91DAF9, menta: 0xA0E4D0, coral: 0xFFB5B1, naranja: 0xFFD0A0)
        default: nil
        }
    }

    var lavanda: Color { tintas.map { Self.color($0.lavanda) } ?? retro.lavanda }
    var amarillo: Color { tintas.map { Self.color($0.amarillo) } ?? retro.amarillo }
    var lima: Color { tintas.map { Self.color($0.lima) } ?? retro.lima }
    var menta: Color { tintas.map { Self.color($0.menta) } ?? retro.menta }
    var coral: Color { tintas.map { Self.color($0.coral) } ?? retro.coral }
    var naranja: Color { tintas.map { Self.color($0.naranja) } ?? retro.naranja }

    private static func color(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

struct MarcoTorneoOnline: ViewModifier {
    let diseno: DisenoApp
    var color: Color? = nil
    var compacto = false
    var amigos = false
    @Environment(\.temaApp) private var tema
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    func body(content: Content) -> some View {
        let radio: CGFloat = compacto ? 7 : 16
        switch diseno {
        case .horizonte:
            let forma = RoundedRectangle(cornerRadius: radio)
            content.background {
                if amigos, let color {
                    forma.fill(LinearGradient(colors: [color.opacity(0.64), color], startPoint: .topLeading, endPoint: .bottomTrailing))
                } else {
                    forma.fill(color ?? (amigos ? horizonte.superficie : horizonte.superficieSolida))
                }
            }
            .overlay { forma.strokeBorder(horizonte.borde, lineWidth: 1).allowsHitTesting(false) }
            .shadow(color: .black.opacity(compacto ? 0.08 : 0.16), radius: compacto ? 2 : 6, y: compacto ? 1 : 3)
        case .plumon:
            content
                .background(color ?? plumon.superficie, in: RoundedRectangle(cornerRadius: radio))
                .marcoPlumon(color: color == nil ? plumon.tinta : .black.opacity(0.62),
                             semilla: compacto ? 418 : 411, grosor: compacto ? 1.5 : 2.8, radio: radio)
        case .terminal:
            let terminal = tema.paletaTerminal
            content
                .background(color ?? terminal.superficie)
                .overlay { Rectangle().strokeBorder(terminal.borde, lineWidth: 1).allowsHitTesting(false) }
                .overlay(alignment: .leading) {
                    if color == nil { terminal.cian.frame(width: 2).allowsHitTesting(false) }
                }
        case .diario:
            let papel = tema.paletaDiario
            if let color {
                content
                    .background(color, in: RoundedRectangle(cornerRadius: 4))
                    .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(papel.borde.opacity(0.65), lineWidth: 1).allowsHitTesting(false) }
            } else {
                content.recorteDiario(papel, radio: 6, doble: true)
            }
        case .arcade:
            let arcade = tema.paletaArcade
            content.marcoArcade(arcade, fondo: color, paso: compacto ? 3 : 5,
                                doble: !compacto, sombra: compacto ? .zero : CGSize(width: 2, height: 4),
                                grosor: compacto ? 1.5 : 2)
        case .ticket:
            let ticket = tema.paletaTicket
            content.marcoTicket(ticket, corte: amigos ? .lateral(0.5) : .sencillo, fondo: color,
                                radio: compacto ? 6 : 12, mordida: compacto ? (amigos ? 3.8 : 2.5) : 5.5,
                                sombra: !compacto)
        case .plano:
            let plano = tema.paletaPlano
            if compacto {
                content.placaPlano(plano, fondo: color, corte: 5, grosor: 1.2)
            } else {
                content.marcoPlano(plano, fondo: color)
            }
        default:
            content.cajaRetro(color, radio: compacto ? 6 : 10, desplazamiento: compacto ? 1 : 3, grosor: compacto ? 1.6 : 2)
        }
    }
}

struct SelloTorneo<Contenido: View>: View {
    let color: Color
    @ViewBuilder var contenido: () -> Contenido
    @Environment(\.disenoTorneoOnline) private var diseno
    private var arte = PaletaTorneoOnline()

    var body: some View {
        contenido()
            .font(.system(.caption, design: diseno.fuenteTituloTorneo, weight: .bold))
            .foregroundStyle(arte.tinta)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .modifier(MarcoTorneoOnline(diseno: diseno, color: color, compacto: true))
    }
}

struct DatoTematicoTorneo<Valor: View>: View {
    let titulo: LocalizedStringKey
    var icono: String? = nil
    var color: Color
    @ViewBuilder var valor: () -> Valor

    var body: some View {
        HStack(spacing: 8) {
            if let icono { Label(titulo, systemImage: icono) }
            else { Text(titulo) }
            Spacer(minLength: 4)
            SelloTorneo(color: color, contenido: valor)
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
                    SelloTorneo(color: acentoTematico ?? arte.lavanda) {
                        HStack {
                            if let icono { Label(titulo, systemImage: icono) }
                            else { Text(titulo) }
                            Spacer(minLength: 0)
                        }
                        .font(diseno.tituloPanelTorneo)
                    }
                    .accessibilityAddTraits(.isHeader)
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
                Divider()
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
            LazyVStack(alignment: .leading, spacing: 14) {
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
                PanelTorneoOnline("Clasificación", icono: "chart.bar", diseno: diseno, acentoTematico: arte.lima) {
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
                            if tematico { Color.clear.modifier(MarcoTorneoOnline(diseno: diseno, color: arte.lavanda, compacto: true)) }
                        }
                        .tint(tematico ? arte.tinta : acento)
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
                        HStack(alignment: .top, spacing: 12) {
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
                            VStack(alignment: .leading, spacing: 4) {
                                Text(nombre(puesto)).font(.headline).lineLimit(2)
                                if cerrada != nil, let avance {
                                    Label(puesto.position <= avance ? "Clasificado" : "Eliminado",
                                          systemImage: puesto.position <= avance ? "checkmark.circle" : "xmark.circle")
                                        .font(.caption)
                                        .foregroundStyle(fueraDelCorte ? peligro : acento)
                                }
                            }
                            Spacer(minLength: 4)
                            if tematico {
                                SelloTorneo(color: fueraDelCorte ? arte.coral : arte.lavanda) {
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text(torneo.attemptCount == 5 && !esperandoIntentos && puesto.results.count == 4
                                             ? String(localized: "Ao5 provisional") : FormatoCompetencia.para(categoria: categoria).rawValue)
                                        Text(promedio(puesto)).font(.system(.subheadline, design: .monospaced, weight: .heavy))
                                    }
                                }
                            } else {
                                VStack(alignment: .trailing, spacing: 4) {
                                    if torneo.attemptCount == 5 && !esperandoIntentos && puesto.results.count == 4 {
                                        Text("Ao5 provisional").font(.caption)
                                    } else {
                                        Text(FormatoCompetencia.para(categoria: categoria).rawValue).font(.caption)
                                    }
                                    Text(promedio(puesto)).font(.headline.monospacedDigit())
                                }
                                .foregroundStyle(acento)
                            }
                        }
                        if !puesto.results.isEmpty {
                            Divider()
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
                        if diseno == .horizonte {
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
    @Environment(\.temaApp) private var tema
    @Environment(\.horizonte) private var horizonte

    func makeBody(configuration: Configuration) -> some View {
        let horizonteDeshabilitado = diseno == .horizonte && !amigos && !habilitado
        if diseno == .retro {
            BotonRetro(relleno: color).makeBody(configuration: configuration)
        } else {
            configuration.label
                .font(amigos && diseno == .arcade ? FuenteArcade.pixel(12.65)
                      : [.arcade, .ticket, .plano].contains(diseno) ? diseno.tituloPanelTorneo
                      : .system(.subheadline, design: diseno == .terminal ? .monospaced : diseno == .diario ? .serif : .default, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(horizonteDeshabilitado ? horizonte.secundario : amigos && diseno == .ticket
                                 ? AcentoSalaAmigos.azul.tintaControl(diseno, oscuro: tema.colorScheme == .dark)
                                 : .black.opacity(0.85))
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .modifier(MarcoTorneoOnline(diseno: diseno, color: horizonteDeshabilitado ? horizonte.superficieSolida : color,
                                            compacto: true, amigos: amigos))
                .opacity(habilitado ? (configuration.isPressed ? 0.72 : 1) : (horizonteDeshabilitado ? 1 : 0.48))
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
            content.tarjetaSala(diseno: diseno, semilla: 1531, acento: torneo ? nil : .menta)
        }
    }
}
