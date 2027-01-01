import SwiftUI

struct ParcialIntentoSplits: Sendable {
    let nombre: String
    let segundos: TimeInterval
}

extension IntentoSplits {
    var desglose: [ParcialIntentoSplits] {
        zip(fases, parciales).map { ParcialIntentoSplits(nombre: $0, segundos: $1) }
    }
}

extension EnvironmentValues {
    @Entry var parcialesSplits: [UUID: [ParcialIntentoSplits]] = [:]
    @Entry var filasEstadisticasSplits = false
    @Entry var disenoParcialesSplits: DisenoApp = .clasico
    @Entry var parcialesTarjetaCompartida: [ParcialIntentoSplits] = []
}

struct ParcialesTiempoSplits: View {
    let tiempo: Tiempo
    let formato: TablaParcialesSplits.Formato
    @Environment(\.parcialesSplits) private var parciales
    @Environment(\.disenoParcialesSplits) private var diseno
    @Environment(\.filasEstadisticasSplits) private var desdeEstadisticas

    var body: some View {
        if let datos = parciales[tiempo.id], !datos.isEmpty {
            let ampliar = desdeEstadisticas && formato == .lista
            let esTiempos = !desdeEstadisticas && formato == .lista
            TablaParcialesSplits(parciales: datos, formato: formato)
                .padding(.top, ampliar ? separacionDeFila.antes / 2 : (esTiempos ? 6 : 0))
                .padding(.bottom, ampliar && !tiempo.scramble.isEmpty ? separacionDeFila.despues : (esTiempos && !tiempo.scramble.isEmpty ? 6 : 0))
        }
    }

    private var separacionDeFila: (antes: CGFloat, despues: CGFloat) {
        switch diseno {
        case .clasico: (10, 0)
        case .retro: (7, 7)
        case .horizonte, .plumon, .terminal: (5, 5)
        case .ticket: (9, 4) // Dos espacios de 4 pt y la perforación de 1 pt.
        case .diario, .arcade, .plano: (4, 4)
        }
    }
}

struct TablaParcialesSplits: View {
    enum Formato {
        case cronometro, lista, ficha
    }

    let parciales: [ParcialIntentoSplits]
    let formato: Formato
    @Environment(\.disenoParcialesSplits) private var diseno
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    private var ficha: Bool { formato == .ficha }
    private var cronometro: Bool { formato == .cronometro }
    private var separacion: CGFloat {
        switch diseno {
        case .clasico: ficha ? 8 : 6
        case .plano: ficha ? 10 : 8
        case .terminal: 0
        case .plumon: ficha ? 10 : 0
        default: ficha ? 10 : 6
        }
    }
    private var identificador: String {
        switch formato {
        case .cronometro: "splits-parciales-cronometro"
        case .lista: "splits-parciales-fila"
        case .ficha: "splits-parciales-ficha"
        }
    }

    var body: some View {
        if !parciales.isEmpty {
            Group {
                switch formato {
                case .cronometro:
                    let columnas = parciales.count <= 6 ? parciales.count : (parciales.count + 1) / 2
                    rejilla(columnas: columnas)
                        .frame(maxWidth: CGFloat(columnas) * 96)
                        .padding(.horizontal, 12)
                case .lista where parciales.count > 4:
                    ScrollView(.horizontal) {
                        HStack(spacing: separacion) {
                            ForEach(parciales.indices, id: \.self) { indice in
                                celda(indice, separador: indice > 0).frame(width: 76)
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                case .lista:
                    rejilla(columnas: parciales.count)
                case .ficha:
                    rejilla(columnas: parciales.count == 10 ? 2 : min(3, parciales.count))
                        .padding(.vertical, 2)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(identificador)
        }
    }

    private func rejilla(columnas: Int) -> some View {
        Grid(horizontalSpacing: cronometro ? 10 : separacion, verticalSpacing: ficha || cronometro ? 8 : 4) {
            ForEach(0..<((parciales.count + columnas - 1) / columnas), id: \.self) { fila in
                GridRow {
                    ForEach(0..<columnas, id: \.self) { columna in
                        let indice = fila * columnas + columna
                        if indice < parciales.count {
                            celda(indice, separador: columna > 0)
                        } else {
                            Color.clear.frame(maxWidth: .infinity)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func celda(_ indice: Int, separador: Bool) -> some View {
        let dato = parciales[indice]
        let nombre = nombreFaseSplits(dato.nombre, indice: indice)
        let valor = textoTiempoSplits(dato.segundos)
        let izquierda = diseno == .diario || diseno == .terminal
        let sangria: CGFloat = diseno == .terminal ? 17 : diseno == .diario ? 11 : diseno == .plumon ? 6 : 5
        let alto: CGFloat = cronometro ? 52 : ficha ? 64 : 48
        return VStack(alignment: izquierda ? .leading : .center, spacing: diseno == .ticket ? 8 : 1) {
            Text(verbatim: nombre)
                .font(fuenteEtiqueta(cronometro ? 12.5 : ficha ? 12.65 : 11.5))
                .foregroundStyle(estilo.texto.opacity(0.77))
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(height: cronometro ? 18 : nil)
            Text(verbatim: valor)
                .font(fuenteCifra(cronometro ? 20 : ficha ? 26 : 18.2))
                .monospacedDigit()
                .foregroundStyle(estilo.texto)
                .lineLimit(1)
                .minimumScaleFactor(0.52)
                .frame(height: cronometro ? 26 : nil)
        }
        .padding(.leading, sangria)
        .padding(.trailing, diseno == .plumon ? 6 : 5)
        .padding(.bottom, diseno == .plumon || diseno == .plano ? 4 : 0)
        .frame(maxWidth: .infinity, minHeight: alto, maxHeight: cronometro ? alto : nil,
               alignment: izquierda ? .leading : .center)
        .background {
            ArteFaseSplits(estilo: estilo, indice: indice, separador: separador, ficha: ficha,
                           lista: formato == .lista, oscura: tema.colorScheme == .dark)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(nombre), \(valor)"))
    }

    private func fuenteEtiqueta(_ tamano: CGFloat) -> Font {
        switch diseno {
        case .retro, .plano, .terminal, .arcade: TerminalFuente.media.font(tamano)
        case .ticket: FuenteTicket.titulo(tamano)
        case .diario: FuenteDiario.negrita.font(tamano)
        case .horizonte: .system(size: tamano, weight: .medium, design: .serif)
        case .clasico, .plumon: .system(size: tamano, weight: .medium, design: .rounded)
        }
    }

    private func fuenteCifra(_ tamano: CGFloat) -> Font {
        switch diseno {
        case .clasico: .system(size: tamano, weight: ficha ? .bold : .semibold, design: .rounded)
        case .plumon: .system(size: tamano, weight: .semibold, design: .rounded)
        case .diario: FuenteDiario.negrita.font(tamano)
        case .horizonte: .system(size: tamano, weight: .semibold, design: .serif)
        case .ticket: FuenteTicket.titulo(tamano)
        case .retro, .terminal, .arcade, .plano: TerminalFuente.negrita.font(tamano)
        }
    }

    private var estilo: EstiloParcialesSplits {
        switch diseno {
        case .retro:
            .init(diseno: diseno, texto: retro.texto, superficie: retro.papel,
                  acento: retro.lima, borde: retro.linea, sombra: retro.sombra)
        case .horizonte:
            .init(diseno: diseno, texto: horizonte.texto, superficie: horizonte.superficieSolida,
                  acento: horizonte.acento, borde: horizonte.borde)
        case .plumon:
            .init(diseno: diseno, texto: plumon.tinta, superficie: plumon.superficie, acento: plumon.azul, borde: plumon.tinta)
        case .diario:
            .init(diseno: diseno, texto: tema.texto, superficie: tema.superficie, acento: tema.paletaDiario.acento(.cobalto),
                  borde: tema.paletaDiario.borde)
        case .arcade:
            .init(diseno: diseno, texto: tema.texto, superficie: tema.paletaArcade.profunda, acento: tema.paletaArcade.tinta(.cian),
                  borde: tema.paletaArcade.borde)
        case .ticket:
            .init(diseno: diseno, texto: tema.texto, superficie: tema.superficie, acento: tema.paletaTicket.tinta(.teal),
                  borde: tema.paletaTicket.borde)
        case .plano:
            .init(diseno: diseno, texto: tema.texto, superficie: tema.superficie, acento: tema.paletaPlano.cian, borde: tema.linea)
        case .terminal:
            .init(diseno: diseno, texto: tema.texto, superficie: tema.superficie, acento: tema.paletaTerminal.oro, borde: tema.linea)
        case .clasico:
            .init(diseno: diseno, texto: tema.texto, superficie: tema.superficie, acento: tema.acento, borde: tema.linea)
        }
    }
}

struct AccionFilaTiempo: ViewModifier {
    let tiempo: Tiempo
    let abrir: () -> Void
    @Environment(\.parcialesSplits) private var parciales

    func body(content: Content) -> some View {
        if (parciales[tiempo.id]?.count ?? 0) > 4 {
            // El desplazamiento horizontal de la tabla no debe activar la fila.
            content.contentShape(Rectangle())
                .onTapGesture(perform: abrir)
                .accessibilityElement(children: .contain)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { abrir() }
        } else {
            Button(action: abrir) { content }
        }
    }
}

private struct EstiloParcialesSplits {
    let diseno: DisenoApp
    let texto: Color
    let superficie: Color
    let acento: Color
    let borde: Color
    var sombra: Color = .clear
}

private struct ArteFaseSplits: View {
    let estilo: EstiloParcialesSplits
    let indice: Int
    let separador: Bool
    let ficha: Bool
    let lista: Bool
    let oscura: Bool

    var body: some View {
        Canvas { contexto, tamano in
            let w = tamano.width, h = tamano.height
            let rect = CGRect(origin: .zero, size: tamano).insetBy(dx: 0.75, dy: 0.75)
            let acento = estilo.acento
            func linea(_ puntos: [CGPoint], _ color: Color, grosor: CGFloat = 1, guiones: [CGFloat] = []) {
                let camino = Path { $0.addLines(puntos) }
                contexto.stroke(camino, with: .color(color), style: StrokeStyle(lineWidth: grosor, lineCap: .round, dash: guiones))
            }
            func punto(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

            switch estilo.diseno {
            case .clasico:
                let forma = RoundedRectangle(cornerRadius: 10).path(in: rect)
                contexto.fill(forma, with: .color(estilo.texto.opacity(oscura ? 0.075 : 0.04)))
                contexto.stroke(forma, with: .color(estilo.texto.opacity(oscura ? 0.14 : 0.10)), lineWidth: 1)
            case .retro:
                let tecla = CGRect(x: rect.minX, y: rect.minY, width: rect.width - 2, height: rect.height - 3)
                let forma = RoundedRectangle(cornerRadius: 7).path(in: tecla)
                contexto.fill(forma.offsetBy(dx: 2, dy: 3), with: .color(estilo.sombra))
                contexto.fill(forma, with: .color(estilo.superficie))
                contexto.stroke(forma, with: .color(estilo.borde), lineWidth: 1.35)
            case .horizonte:
                let forma = RoundedRectangle(cornerRadius: 12).path(in: rect)
                contexto.fill(forma, with: .color(oscura ? estilo.superficie.opacity(0.86) : estilo.texto.opacity(0.035)))
                contexto.stroke(forma, with: .color(estilo.borde), lineWidth: 1)
            case .plumon:
                if lista && separador {
                    let vaiven: CGFloat = indice.isMultiple(of: 2) ? 1.2 : -1.2
                    let trazo = Path { ruta in
                        ruta.move(to: punto(1.1, 7))
                        ruta.addCurve(to: punto(1.1, h - 7),
                                      control1: punto(1.1 + vaiven, h * 0.35),
                                      control2: punto(1.1 - vaiven, h * 0.65))
                    }
                    contexto.stroke(trazo, with: .color(estilo.texto.opacity(0.22)),
                                    style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
                }
                let largo = min(w * 0.68, ficha ? 56 : 37)
                let subrayado = CGRect(x: (w - largo) / 2, y: h - 8, width: largo, height: 5)
                contexto.fill(PlumonSubrayadoForma(semilla: 11 + indice * 7, grosor: 2).path(in: subrayado),
                              with: .color(acento.opacity(0.86)))
            case .diario:
                let tinta = estilo.texto.opacity(0.40)
                linea([punto(2, 3), punto(w - 2, 3)], tinta)
                linea([punto(2, h - 3), punto(w - 2, h - 3)], tinta)
                contexto.fill(Path(CGRect(x: 2, y: 9, width: 3, height: h - 18)), with: .color(acento.opacity(0.76)))
            case .arcade:
                let forma = FormaArcade(paso: 2, dobleEscalon: true).path(in: rect)
                contexto.fill(forma, with: .color(estilo.superficie.opacity(0.92)))
                contexto.stroke(forma, with: .color(estilo.borde), lineWidth: 1.25)
                for x in [5.0, w - 8] {
                    contexto.fill(Path(CGRect(x: x, y: 6, width: 3, height: 3)), with: .color(acento))
                }
            case .ticket:
                let perforacion: CGFloat = 0.4
                let forma = FormaBoleto(radio: 5, mordida: 3, corte: .lateral(perforacion)).path(in: rect)
                contexto.fill(forma, with: .color(estilo.superficie))
                contexto.fill(forma, with: .color(acento.opacity(0.07)))
                contexto.stroke(forma, with: .color(estilo.borde), lineWidth: 1)
                linea([punto(10, h * perforacion), punto(w - 10, h * perforacion)], acento.opacity(0.55), guiones: [1, 3])
            case .plano:
                contexto.fill(Path(CGRect(x: 5, y: 4, width: max(0, w - 10), height: max(0, h - 10))),
                              with: .color(acento.opacity(oscura ? 0.095 : 0.06)))
                let tinta = acento.opacity(0.78)
                linea([punto(5, 11), punto(5, 4), punto(12, 4)], tinta)
                linea([punto(w - 12, 4), punto(w - 5, 4), punto(w - 5, 11)], tinta)
                linea([punto(5, h - 6), punto(w - 5, h - 6)], estilo.texto.opacity(0.25))
                for x in [6.0, w / 2, w - 6] {
                    linea([punto(x, h - 9), punto(x, h - 3)], tinta)
                }
            case .terminal:
                contexto.fill(Path(rect), with: .color(estilo.texto.opacity(0.045)))
                if lista && separador {
                    linea([punto(0.5, 6), punto(0.5, h - 6)], estilo.texto.opacity(oscura ? 0.18 : 0.15))
                }
                let y = h * 0.36
                linea([punto(6, y - 3), punto(10, y), punto(6, y + 3)], acento, grosor: 1.3)
            }
        }
    }
}
