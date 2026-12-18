import SwiftUI
import UIKit

struct TarjetaHorizonte: View {
    enum Detalle {
        case scramble(texto: String, imagen: UIImage?, tamano: CGFloat)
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
    let paleta: PaletaHorizonte
    let fuenteTimer: FuenteTimerAjuste

    private var papel: Color { paleta.oscura ? color(0x111631) : color(0xFFFBF4) }
    private var panel: Color { paleta.oscura ? color(0x191E40) : color(0xF9EFE8) }
    private var tintaPaisaje: Color { paleta.oscura ? color(0xFFF5DFB7) : color(0x3D1F39) }
    private var ancho: CGFloat { 336 }

    var body: some View {
        VStack(spacing: 18) {
            cabecera
            hero
            switch detalle {
            case .scramble(let texto, let imagen, let tamano):
                if !texto.isEmpty {
                    bloqueScramble(texto, imagen: imagen, tamano: tamano)
                }
            case .tiempos(let filas):
                bloqueTiempos(filas)
            }
            firma
        }
        .frame(width: ancho)
        .padding(22)
        .background {
            RoundedRectangle(cornerRadius: 23).fill(papel)
                .shadow(color: .black.opacity(0.17), radius: 12, y: 5)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 23).strokeBorder(paleta.borde, lineWidth: 1)
        }
        .padding(20)
        .background {
            HorizonteFondoPintura(paleta: paleta, opacidadTextura: 0.58, ignorarAreasSeguras: false)
        }
        .foregroundStyle(paleta.texto)
    }

    private var cabecera: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                IconoPuzzle(categoria: categoria, size: 17, multiplicadorTrazo: 1.2)
                Text(categoria)
                    .font(.system(size: 14, weight: .bold, design: .serif))
                    .lineLimit(1)
            }
            .foregroundStyle(paleta.acento)
            .padding(.horizontal, 10)
            .frame(height: 29)
            .background(paleta.acento.opacity(0.09), in: Capsule())
            .overlay { Capsule().strokeBorder(paleta.acento.opacity(0.30), lineWidth: 1) }

            Spacer(minLength: 6)

            Text(fecha, format: .dateTime.day().month(.abbreviated).year().hour().minute())
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(paleta.secundario)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .frame(height: 31)
    }

    private var hero: some View {
        ZStack(alignment: .top) {
            paisaje
            if let metrica {
                HStack(spacing: 5) {
                    Text(metrica).fontWeight(.bold)
                    if esRecord {
                        Image(systemName: "star.fill").font(.system(size: 9))
                        Text("Récord personal")
                    }
                }
                .font(.system(size: 12, weight: .semibold))
                .padding(.horizontal, 11)
                .frame(height: 23)
                .background(papel.opacity(paleta.oscura ? 0.70 : 0.58), in: Capsule())
                .padding(.top, 13)
                .foregroundStyle(tintaPaisaje)
            }

            Text(valor)
                .font(HorizonteTipografia.digito(tamano: 72, fuente: fuenteTimer))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.45)
                .frame(width: 246, height: 90)
                .foregroundStyle(dnf ? paleta.peligro : tintaPaisaje)
                .padding(.top, penalizacion == nil ? 29 : 19)

            if let penalizacion {
                HStack(spacing: 6) {
                    Text(penalizacion)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(dnf ? paleta.peligro : paleta.advertencia)
                    if let tiempoBase {
                        Text(verbatim: "(\(tiempoBase))")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundStyle(paleta.secundario)
                    }
                }
                .padding(.horizontal, 9)
                .frame(height: 23)
                .background(papel, in: Capsule())
                .padding(.top, 107)
            }
        }
        .frame(width: ancho, height: 158)
        .clipShape(RoundedRectangle(cornerRadius: 17))
        .overlay { RoundedRectangle(cornerRadius: 17).strokeBorder(paleta.borde, lineWidth: 1) }
    }

    private var paisaje: some View {
        ZStack {
            LinearGradient(
                colors: paleta.oscura
                    ? [color(0x292C60), color(0x613D74), color(0x996182)]
                    : [color(0xB7A1CB), color(0xF4BEAE), color(0xFFE0A3)],
                startPoint: .top, endPoint: .bottom
            )
            Canvas { ctx, _ in
                let colores = paleta.oscura
                    ? [color(0xFFDDA4), color(0x674973), color(0x473960), color(0x2B2851)]
                    : [color(0xFFF2B9), color(0xC9859B), color(0x9C6C96), color(0x674D7D)]
                ctx.fill(Path(ellipseIn: CGRect(x: 285, y: 29, width: 37, height: 37)), with: .color(colores[0].opacity(0.26)))
                ctx.fill(Path(ellipseIn: CGRect(x: 291, y: 35, width: 25, height: 25)), with: .color(colores[0]))
                if paleta.oscura {
                    for punto in [CGPoint(x: 34, y: 25), CGPoint(x: 65, y: 49), CGPoint(x: 267, y: 23)] {
                        let perfil = Path(ellipseIn: CGRect(x: punto.x, y: punto.y, width: 2, height: 2))
                        ctx.fill(perfil, with: .color(colores[0].opacity(0.9)))
                    }
                }
                ctx.fill(Path { p in
                    p.move(to: CGPoint(x: 0, y: 103))
                    p.addQuadCurve(to: CGPoint(x: 139, y: 129), control: CGPoint(x: 62, y: 107))
                    p.addQuadCurve(to: CGPoint(x: 336, y: 103), control: CGPoint(x: 224, y: 151))
                    p.addLine(to: CGPoint(x: 336, y: 158))
                    p.addLine(to: CGPoint(x: 0, y: 158))
                    p.closeSubpath()
                }, with: .color(colores[1]))
                ctx.fill(Path { p in
                    p.move(to: CGPoint(x: 0, y: 140))
                    p.addQuadCurve(to: CGPoint(x: 217, y: 130), control: CGPoint(x: 101, y: 109))
                    p.addQuadCurve(to: CGPoint(x: 336, y: 130), control: CGPoint(x: 289, y: 145))
                    p.addLine(to: CGPoint(x: 336, y: 158))
                    p.addLine(to: CGPoint(x: 0, y: 158))
                    p.closeSubpath()
                }, with: .color(colores[2]))
                ctx.fill(Path { p in
                    p.move(to: CGPoint(x: 0, y: 145))
                    p.addQuadCurve(to: CGPoint(x: 173, y: 153), control: CGPoint(x: 83, y: 157))
                    p.addQuadCurve(to: CGPoint(x: 336, y: 143), control: CGPoint(x: 249, y: 148))
                    p.addLine(to: CGPoint(x: 336, y: 158))
                    p.addLine(to: CGPoint(x: 0, y: 158))
                    p.closeSubpath()
                }, with: .color(colores[3]))
            }
            Image(PaletaHorizonte.nombreTexturaPincel)
                .resizable(resizingMode: .tile)
                .blendMode(.softLight)
                .opacity(0.69)
        }
        .compositingGroup()
        .accessibilityHidden(true)
    }

    private func bloqueScramble(_ scramble: String, imagen: UIImage?, tamano: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            titulo("Scramble")
            if let imagen {
                let pegatinas = Image(uiImage: imagen).resizable().interpolation(.high).scaledToFit()
                pegatinas
                    .overlay {
                        Image(PaletaHorizonte.nombreTexturaPincel)
                            .resizable()
                            .opacity(paleta.oscura ? 0.24 : 0.30)
                            .blendMode(.softLight)
                            .mask(pegatinas)
                    }
                    .frame(width: 235, height: 166)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                divisor
            }
            Text(scramble)
                .font(.system(size: tamano, weight: .medium, design: .monospaced))
                .lineSpacing(3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, imagen == nil ? 9 : 13)
                .padding(.bottom, 2)
        }
        .padding(15)
        .background(panel, in: RoundedRectangle(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(paleta.borde, lineWidth: 1) }
    }

    private func bloqueTiempos(_ filas: [FilaTarjetaCompartida]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            titulo("Tiempos")
                .padding(.bottom, 7)
            ForEach(filas, id: \.numero) { fila in
                renglon(fila)
                if fila.numero != filas.last?.numero { divisor }
            }
        }
        .padding(15)
        .background(panel, in: RoundedRectangle(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(paleta.borde, lineWidth: 1) }
    }

    private func titulo(_ clave: LocalizedStringKey) -> some View {
        Text(clave)
            .font(.system(size: 18, weight: .semibold, design: .serif))
            .foregroundStyle(paleta.texto)
            .frame(height: 23, alignment: .leading)
    }

    private func renglon(_ fila: FilaTarjetaCompartida) -> some View {
        HStack(spacing: 10) {
            Text("\(fila.numero)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(paleta.terciario)
                .frame(width: 18)
            Text(fila.valor)
                .font(.system(size: 22, weight: .semibold, design: .serif))
                .monospacedDigit()
                .foregroundStyle(fila.dnf ? paleta.peligro : paleta.texto)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
            if fila.penalizada {
                Text("+2")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(paleta.advertencia)
            }
            Spacer(minLength: 8)
            if fila.mejor || fila.peor {
                Text(fila.mejor ? LocalizedStringKey("Mejor") : LocalizedStringKey("Peor"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(fila.mejor ? paleta.positivo : paleta.peligro)
                    .padding(.horizontal, 9)
                    .frame(height: 21)
                    .background((fila.mejor ? paleta.positivo : paleta.peligro).opacity(0.11), in: Capsule())
            }
        }
        .frame(height: 41)
    }

    private var divisor: some View {
        Rectangle().fill(paleta.separador).frame(height: 1)
    }

    private var firma: some View {
        VStack(spacing: 12) {
            divisor
            if case .scramble = detalle {
                FirmaTarjetaIndividual(edicion: "Horizonte Edition", tinta: tintaPaisaje,
                                        secundario: paleta.secundario, acento: paleta.secundario,
                                        fondoSello: paleta.acento.opacity(0.15),
                                        fuente: .system(size: 17, weight: .bold, design: .serif),
                                        forma: AnyShape(Capsule()))
            } else {
                firmaPromedio
            }
        }
    }

    private var firmaPromedio: some View {
        HStack(spacing: 10) {
            LogoCuvoTimerSlot(estilo: .horizonte(paleta), tamano: 34)
            VStack(alignment: .leading, spacing: 0) {
                Text("Generado por")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(paleta.secundario)
                Text("CuvoTimer")
                    .font(.system(size: 17, weight: .bold, design: .serif))
            }
            Spacer()
        }
        .frame(height: 34)
    }

    private func color(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
}
