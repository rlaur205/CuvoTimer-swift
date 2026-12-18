import SwiftUI

extension Color {
    static func plumonExportacion(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

struct TarjetaPlumon: View {
    enum Detalle {
        case scramble(String, DiagramaTarjetaPlumon?, CGFloat)
        case tiempos([FilaTarjetaCompartida])
    }

    let categoria: String
    let fecha: Date
    let valor: String
    let metrica: String?
    let esRecord: Bool
    let dnf: Bool
    let penalizacion: String?
    let tiempoBase: String?
    let detalle: Detalle
    let paleta: PaletaPlumon
    let fuenteTimer: FuenteTimerAjuste

    private let ancho: CGFloat = 332
    private let centro: CGFloat = 210
    private var papel: Color { .plumonExportacion(paleta.oscura ? 0x161E2A : 0xFFFEF7) }
    private var fondo: Color { .plumonExportacion(paleta.oscura ? 0x0D1420 : 0xEAF0FC) }
    private var cuadricula: Color { .plumonExportacion(paleta.oscura ? 0x314057 : 0xD5E1FA) }
    private var tinta: Color { .plumonExportacion(paleta.oscura ? 0xF5F3EA : 0x172339) }
    private var tintaLinea: Color { paleta.oscura ? tinta : .plumonExportacion(0x151515) }
    private var secundario: Color { .plumonExportacion(paleta.oscura ? 0xB9C6DE : 0x53627C) }
    private var azul: Color { .plumonExportacion(paleta.oscura ? 0x8BBAFF : 0x1B5FD9) }
    private var amarillo: Color { .plumonExportacion(paleta.oscura ? 0x6A5631 : 0xFFE57E) }
    private var dos: Color { .plumonExportacion(paleta.oscura ? 0xF6D58B : 0x80510A) }

    private var tieneDetalle: Bool {
        if case .scramble(let texto, _, _) = detalle {
            return !texto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return true
    }

    var body: some View {
        VStack(spacing: 0) {
            encabezado
            if tieneDetalle {
                switch detalle {
                case .scramble(let texto, let imagen, let tamano):
                    bloqueScramble(texto.trimmingCharacters(in: .whitespacesAndNewlines), imagen: imagen, tamano: tamano)
                case .tiempos(let filas):
                    bloqueTiempos(filas)
                }
            }
            pie.padding(.top, tieneDetalle ? 23 : 5)
        }
        .frame(width: 420)
        .background {
            ZStack {
                fondo
                cuadriculado(paso: 16)
                PlumonMarcoSeccionForma(semilla: 701, grosor: 2.1, radio: 18, intensidad: 0.78, relleno: true)
                    .fill(papel)
                    .padding(20)
                PlumonMarcoSeccionForma(semilla: 701, grosor: 2.1, radio: 18, intensidad: 0.78)
                    .fill(tintaLinea)
                    .padding(20)
            }
        }
        .foregroundStyle(tinta)
    }

    private var encabezado: some View {
        ZStack(alignment: .top) {
            cabecera
                .padding(.top, 43)
            if let metrica {
                HStack(spacing: 9) {
                    Text(metrica).font(.system(size: 15, weight: .heavy, design: .rounded))
                    if esRecord {
                        Image(systemName: "star.fill").font(.system(size: 10, weight: .bold))
                        Text("Récord personal")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(secundario)
                    }
                }
                .foregroundStyle(azul)
                .position(x: centro, y: 100)
            }
            resultado
                .position(x: centro, y: 143)
            if let penalizacion {
                HStack(spacing: 7) {
                    Text(penalizacion)
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundStyle(dnf ? paleta.rojo : dos)
                    if let tiempoBase {
                        Text("(\(tiempoBase))")
                            .font(.system(size: 13, weight: .medium, design: .monospaced))
                            .foregroundStyle(secundario)
                    }
                }
                .position(x: centro, y: 204)
            }
        }
        .frame(width: 420, height: penalizacion == nil ? 210 : 244)
    }

    private var cabecera: some View {
        HStack(spacing: 12) {
            HStack(spacing: 5) {
                IconoPuzzle(categoria: categoria, size: 17, multiplicadorTrazo: 1.45)
                    .foregroundStyle(tintaLinea)
                Text(categoria)
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(azul.opacity(0.085), in: RoundedRectangle(cornerRadius: 10))
            .overlay { PlumonCajaForma(semilla: 703, grosor: 1.5, radio: 10, irregularidad: 1.8).fill(tintaLinea) }
            Spacer(minLength: 12)
            Text(fecha, format: .dateTime.day().month(.abbreviated).year().hour().minute())
                .font(.system(size: 12.5, weight: .bold, design: .rounded))
                .foregroundStyle(secundario)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(width: ancho)
    }

    private var resultado: some View {
        Text(valor)
            .font(PlumonTipografia.digito(tamano: 76, fuente: fuenteTimer))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.45)
            .foregroundStyle(dnf ? paleta.rojo : tinta)
            .padding(.horizontal, 3)
            .background(alignment: .bottom) {
                ZStack(alignment: .bottom) {
                    let color = dnf ? paleta.rojo.opacity(0.24) : amarillo
                    ResaltadorExportacionPlumon().fill(color)
                    PlumonSubrayadoForma(semilla: 710, grosor: 1.45)
                        .fill(color.opacity(0.8))
                        .frame(height: 5)
                        .padding(.leading, 5)
                        .padding(.trailing, 19)
                        .offset(y: 2)
                }
                .padding(.horizontal, -9)
                .frame(height: 29)
                .offset(y: -9)
            }
            .overlay(alignment: .trailing) {
                Canvas { ctx, _ in
                    let rayas = Path { p in
                        p.move(to: CGPoint(x: 0, y: 10))
                        p.addQuadCurve(to: CGPoint(x: 8, y: 1), control: CGPoint(x: 6, y: 5))
                        p.move(to: CGPoint(x: 6, y: 19))
                        p.addQuadCurve(to: CGPoint(x: 15, y: 15), control: CGPoint(x: 12, y: 17))
                    }
                    ctx.stroke(rayas, with: .color(tintaLinea), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                }
                .frame(width: 17, height: 20)
                .offset(x: 28, y: -6)
                .accessibilityHidden(true)
            }
            .frame(maxWidth: 290)
    }

    private func bloqueScramble(_ scramble: String, imagen: DiagramaTarjetaPlumon?, tamano: CGFloat) -> some View {
        VStack(spacing: 0) {
            if let imagen {
                VStack(spacing: 0) {
                    DibujoDiagramaPlumon(diagrama: imagen)
                        .padding(.top, 20)
                    Spacer(minLength: 0)
                    ReglaTarjetaPlumon(color: tintaLinea.opacity(0.38), semilla: 714, discontinua: true)
                        .frame(height: 4)
                        .padding(.horizontal, 12)
                        .offset(y: 2)
                }
                .frame(height: 185)
                .frame(maxWidth: .infinity)
                .background {
                    cuadriculado(paso: 14)
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 11, topTrailingRadius: 11))
                        .padding(1)
                }
            }
            Text(scramble)
                .font(.system(size: tamano, weight: .medium, design: .monospaced))
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 19)
                .padding(.top, 20)
                .padding(.bottom, 24.6)
        }
        .frame(width: ancho)
        .modifier(MarcoDetallePlumon(titulo: "Scramble", papel: papel, tinta: tintaLinea, azul: azul))
    }

    private func bloqueTiempos(_ filas: [FilaTarjetaCompartida]) -> some View {
        VStack(spacing: 0) {
            ForEach(filas, id: \.numero) { fila in
                vistaFila(fila)
                    .overlay(alignment: .top) {
                        if fila.numero != filas.first?.numero {
                            ReglaTarjetaPlumon(color: tintaLinea.opacity(0.31), semilla: 720 + fila.numero, discontinua: true)
                                .frame(height: 4)
                                .offset(y: -2)
                                .padding(.horizontal, 15)
                        }
                    }
            }
        }
        .padding(.top, 19)
        .padding(.bottom, 10)
        .frame(width: ancho)
        .modifier(MarcoDetallePlumon(titulo: "Tiempos", papel: papel, tinta: tintaLinea, azul: azul))
    }

    private func vistaFila(_ fila: FilaTarjetaCompartida) -> some View {
        HStack(spacing: 0) {
            Text("\(fila.numero)")
                .font(.system(size: 14, weight: .heavy, design: .rounded))
                .foregroundStyle(azul)
                .frame(width: 22)
                .padding(.trailing, 15)

            Text(fila.valor)
                .font(.system(size: 23, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(fila.dnf ? paleta.rojo : tinta)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .background {
                    if fila.mejor {
                        PlumonCirculoForma(semilla: 733, grosor: 1.95, vueltasExtra: 0.035)
                            .fill(paleta.verde)
                            .padding(.horizontal, -10)
                            .padding(.vertical, -5)
                    }
                }
                .overlay(alignment: .bottomLeading) {
                    if fila.peor {
                        ZStack(alignment: .trailing) {
                            ReglaTarjetaPlumon(color: paleta.rojo, semilla: 737, grosor: 1.55)
                            PlumonSubrayadoForma(semilla: 738, grosor: 1.05)
                                .fill(paleta.rojo.opacity(0.76))
                                .frame(width: 39)
                                .offset(y: 3.7)
                        }
                        .frame(height: 4)
                        .padding(.horizontal, -3)
                        .offset(y: 1)
                    }
                }

            if fila.penalizada {
                Text("+2")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundStyle(dos)
                    .padding(.leading, 13)
            }
            Spacer(minLength: 13)
            if fila.mejor || fila.peor {
                HStack(spacing: 6) {
                    if fila.mejor {
                        Image(systemName: "star.fill").font(.system(size: 10, weight: .bold))
                    }
                    Text(fila.mejor ? LocalizedStringKey("Mejor") : LocalizedStringKey("Peor"))
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .foregroundStyle(fila.mejor ? paleta.verde : paleta.rojo)
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 24)
        .frame(height: 46)
    }

    private var pie: some View {
        VStack(spacing: 17) {
            ReglaTarjetaPlumon(color: tintaLinea.opacity(0.55), semilla: 746, grosor: 1.8)
                .frame(height: 4)
            if case .scramble = detalle {
                FirmaTarjetaIndividual(edicion: "Plumon Edition", tinta: tinta,
                                        secundario: secundario, acento: azul,
                                        fuente: .system(size: 19, weight: .heavy, design: .rounded),
                                        forma: AnyShape(PlumonMarcoSeccionForma(semilla: 746, grosor: 1.1, radio: 6, intensidad: 0.5)),
                                        tamanoLogo: 38)
            } else {
                firmaPromedio
            }
            Spacer(minLength: 0)
        }
        .frame(width: ancho, height: 93, alignment: .top)
    }

    private var firmaPromedio: some View {
        HStack(spacing: 12) {
            cuboPie
                .frame(width: 40, height: 38)
                .background(azul.opacity(0.10), in: RoundedRectangle(cornerRadius: 11))
            VStack(alignment: .leading, spacing: 0) {
                Text("Generado por")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(secundario)
                Text("CuvoTimer")
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
            }
            Spacer()
            plumonPie.frame(width: 38, height: 34)
        }
    }

    private var cuboPie: some View {
        Canvas { ctx, _ in
            let a = CGPoint(x: 9, y: 12), b = CGPoint(x: 20, y: 6), c = CGPoint(x: 31, y: 12)
            let d = CGPoint(x: 20, y: 18), e = CGPoint(x: 9, y: 25), f = CGPoint(x: 20, y: 31), g = CGPoint(x: 31, y: 25)
            let silueta = Path { p in
                p.addLines([a, b, c, g, f, e])
                p.closeSubpath()
                p.addLines([a, d, c])
                p.addLines([d, f])
            }
            ctx.stroke(silueta, with: .color(tintaLinea), style: StrokeStyle(lineWidth: 1.65, lineCap: .round, lineJoin: .round))
            for (p1, p2, p3, p4) in [(a, b, c, d), (a, d, f, e), (d, c, g, f)] {
                for paso in [1.0 / 3, 2.0 / 3] {
                    func punto(_ ini: CGPoint, _ fin: CGPoint) -> CGPoint {
                        CGPoint(x: ini.x + (fin.x - ini.x) * paso, y: ini.y + (fin.y - ini.y) * paso)
                    }
                    let lineas = Path { p in
                        p.addLines([punto(p1, p2), punto(p4, p3)])
                        p.addLines([punto(p1, p4), punto(p2, p3)])
                    }
                    ctx.stroke(lineas, with: .color(tintaLinea), lineWidth: 0.75)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var plumonPie: some View {
        Canvas { ctx, _ in
            let mancha = Path { p in
                p.move(to: CGPoint(x: 2, y: 30))
                p.addQuadCurve(to: CGPoint(x: 20, y: 25), control: CGPoint(x: 13, y: 28))
            }
            ctx.stroke(mancha, with: .color(amarillo), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
            var cuerpo = ctx
            cuerpo.translateBy(x: 20, y: 14)
            cuerpo.rotate(by: .degrees(-38))
            let rect = CGRect(x: -11, y: -5, width: 26, height: 10)
            cuerpo.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(azul.opacity(0.11)))
            cuerpo.fill(PlumonCajaForma(semilla: 751, grosor: 1.35, radio: 2, irregularidad: 0.55).path(in: rect), with: .color(tintaLinea))
            let partes = Path { p in
                p.addLines([
                    CGPoint(x: -11, y: -3), CGPoint(x: -16, y: -1.8),
                    CGPoint(x: -17, y: 1.4), CGPoint(x: -11, y: 3),
                ])
                p.move(to: CGPoint(x: 9, y: -5))
                p.addQuadCurve(to: CGPoint(x: 9, y: 5), control: CGPoint(x: 8, y: 0))
            }
            cuerpo.stroke(partes, with: .color(tintaLinea), style: StrokeStyle(lineWidth: 1.35, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }

    private func cuadriculado(paso: CGFloat) -> some View {
        Canvas { ctx, size in
            let lineas = Path { p in
                for x in stride(from: paso / 2, to: size.width, by: paso) {
                    p.addLines([CGPoint(x: x, y: 0), CGPoint(x: x, y: size.height)])
                }
                for y in stride(from: paso / 2, to: size.height, by: paso) {
                    p.addLines([CGPoint(x: 0, y: y), CGPoint(x: size.width, y: y)])
                }
            }
            ctx.stroke(lineas, with: .color(cuadricula), lineWidth: 0.52)
        }
        .accessibilityHidden(true)
    }
}

private struct MarcoDetallePlumon: ViewModifier {
    let titulo: LocalizedStringKey
    let papel: Color
    let tinta: Color
    let azul: Color

    func body(content: Content) -> some View {
        content
            .overlay {
                PlumonMarcoSeccionForma(semilla: 711, grosor: 1.95, radio: 11, intensidad: 0.76)
                    .fill(tinta)
            }
            .overlay(alignment: .topLeading) {
                Text(titulo)
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundStyle(azul)
                    .padding(.horizontal, 7)
                    .background(papel)
                    .offset(x: 13, y: -11)
            }
    }
}

private struct ReglaTarjetaPlumon: View {
    let color: Color
    let semilla: Int
    var discontinua = false
    var grosor: CGFloat = 1.6

    var body: some View {
        Canvas { ctx, size in
            guard size.width > 0 else { return }
            let base = size.height / 2
            let onda: CGFloat = discontinua ? 0.95 : 1.9
            let puntos = PlumonTrazoMotor.muestrearSegmento(
                de: CGPoint(x: 0, y: base + onda), a: CGPoint(x: size.width, y: base - onda),
                curvatura: onda, pasos: 42, semilla: semilla
            )
            if discontinua {
                let linea = Path { $0.addLines(puntos) }
                ctx.stroke(linea, with: .color(color), style: StrokeStyle(lineWidth: 0.9, lineCap: .round, dash: [2, 3, 3.4, 3.8, 1.5, 4]))
            } else {
                ctx.fill(PlumonTrazoMotor.cinta(puntos: puntos, grosor: grosor, variacion: 0.28, semilla: semilla), with: .color(color))
            }
        }
        .accessibilityHidden(true)
    }
}

private struct ResaltadorExportacionPlumon: Shape {
    func path(in rect: CGRect) -> Path {
        let l = rect.minX, r = rect.maxX, y = rect.midY + 4, w = rect.width
        return Path { p in
            p.move(to: CGPoint(x: l + 4, y: y - 12))
            p.addCurve(to: CGPoint(x: l + w * 0.45, y: y - 13), control1: CGPoint(x: l + w * 0.14, y: y - 16), control2: CGPoint(x: l + w * 0.29, y: y - 9))
            p.addCurve(to: CGPoint(x: r - 2, y: y - 17), control1: CGPoint(x: l + w * 0.65, y: y - 17), control2: CGPoint(x: r - w * 0.16, y: y - 10))
            for (x, dy) in [(r - 4, -10.0), (r, -6.0), (r - 5, 2.0), (r - 2, 5.0)] {
                p.addLine(to: CGPoint(x: x, y: y + dy))
            }
            p.addCurve(to: CGPoint(x: l + w * 0.5, y: y + 6), control1: CGPoint(x: r - w * 0.18, y: y + 8), control2: CGPoint(x: r - w * 0.29, y: y + 2))
            p.addCurve(to: CGPoint(x: l, y: y + 11), control1: CGPoint(x: l + w * 0.34, y: y + 10), control2: CGPoint(x: l + w * 0.08, y: y + 5))
            p.addLine(to: CGPoint(x: l + 3, y: y + 3))
            p.addLine(to: CGPoint(x: l + 1, y: y - 2))
            p.closeSubpath()
        }
    }
}
