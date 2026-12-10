import SwiftUI

struct SelectorDiseno: View {
    @Binding var diseno: DisenoApp
    let esquemaClasico: ColorScheme
    let esquemaRetro: ColorScheme
    let esquemaHorizonte: ColorScheme
    let esquemaPlumon: ColorScheme
    let texto: Color
    let linea: Color
    let seleccion: Color
    var escalaTexto: CGFloat = 1
    @ScaledMetric(relativeTo: .subheadline) private var tituloTamano: CGFloat = 15
    @ScaledMetric(relativeTo: .caption) private var nombreTamano: CGFloat = 12

    @Environment(\.dynamicTypeSize) private var tamanoTexto

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("Diseño de la app")
                .font(.system(size: tituloTamano * escalaTexto, weight: .semibold))
                .accessibilityAddTraits(.isHeader)

            if tamanoTexto.isAccessibilitySize {
                VStack(spacing: 10) {
                    tarjeta(.clasico, esquema: esquemaClasico)
                    tarjeta(.retro, esquema: esquemaRetro)
                    tarjeta(.horizonte, esquema: esquemaHorizonte)
                    tarjeta(.plumon, esquema: esquemaPlumon)
                }
            } else {
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        tarjeta(.clasico, esquema: esquemaClasico)
                        tarjeta(.retro, esquema: esquemaRetro)
                    }
                    HStack(spacing: 8) {
                        tarjeta(.horizonte, esquema: esquemaHorizonte)
                        tarjeta(.plumon, esquema: esquemaPlumon)
                    }
                }
            }
        }
        .foregroundStyle(texto)
    }

    private func tarjeta(_ opcion: DisenoApp, esquema: ColorScheme) -> some View {
        let activa = diseno == opcion
        let radioExterior: CGFloat = diseno == .retro ? 7 : (diseno == .horizonte ? 13 : 11)
        let radioInterior: CGFloat = diseno == .retro ? 4 : (diseno == .horizonte ? 9 : 7)
        let forma = RoundedRectangle(cornerRadius: radioExterior, style: .continuous)

        return Button {
            diseno = opcion
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                IlustracionDiseno(diseno: opcion, oscura: esquema == .dark)
                    .aspectRatio(1.55, contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: radioInterior, style: .continuous))
                    .accessibilityHidden(true)

                HStack(spacing: 3) {
                    Text(opcion.nombre)
                        .font(.system(size: nombreTamano * escalaTexto, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Spacer(minLength: 2)
                    Image(systemName: activa ? "checkmark.circle.fill" : "circle")
                        .font(.caption)
                        .foregroundStyle(activa ? seleccion : linea)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 2)
                .padding(.bottom, 2)
            }
            .padding(5)
            .background((activa && diseno != .plumon) ? seleccion.opacity(0.10) : .clear, in: forma)
            .overlay {
                if diseno == .plumon {
                    PlumonCajaForma(
                        semilla: 61 + opcion.hashValue,
                        grosor: activa ? 2.4 : 1.3,
                        radio: radioExterior,
                        irregularidad: 1.0
                    )
                    .fill(activa ? seleccion : linea)
                } else {
                    forma.strokeBorder(activa ? seleccion : linea, lineWidth: activa ? 2 : 1)
                }
            }
            .contentShape(forma)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(activa ? .isSelected : [])
        .accessibilityIdentifier("diseno-\(opcion.rawValue)")
    }
}

private struct IlustracionDiseno: View {
    let diseno: DisenoApp
    let oscura: Bool

    var body: some View {
        switch diseno {
        case .clasico:
            Canvas { contexto, tamano in
                var dibujo = contexto
                dibujo.scaleBy(x: tamano.width / 160, y: tamano.height / 104)
                dibujarClasico(dibujo)
            }
        case .retro:
            Canvas { contexto, tamano in
                var dibujo = contexto
                dibujo.scaleBy(x: tamano.width / 160, y: tamano.height / 104)
                dibujarRetro(dibujo)
            }
        case .horizonte:
            let paleta = PaletaHorizonte(oscura: oscura)
            ZStack {
                HorizontePaisajeView(modo: .miniatura, oscuraOverride: oscura)

                Canvas { dibujo, tamano in
                    let w = tamano.width
                    let h = tamano.height

                    // Disco solar / lunar cálido
                    let solCentro = CGPoint(x: w * 0.74, y: h * 0.62)
                    let solRect = CGRect(x: solCentro.x - 10, y: solCentro.y - 10, width: 20, height: 20)
                    dibujo.fill(Path(ellipseIn: solRect), with: .color(paleta.dorado.opacity(oscura ? 0.85 : 0.78)))

                    // Cresta lejana lavanda
                    var lomaLejana = Path()
                    lomaLejana.move(to: CGPoint(x: 0, y: h))
                    lomaLejana.addLine(to: CGPoint(x: 0, y: h * 0.74))
                    lomaLejana.addQuadCurve(
                        to: CGPoint(x: w, y: h * 0.68),
                        control: CGPoint(x: w * 0.45, y: h * 0.56)
                    )
                    lomaLejana.addLine(to: CGPoint(x: w, y: h))
                    lomaLejana.closeSubpath()
                    dibujo.fill(lomaLejana, with: .color(paleta.lavanda.opacity(oscura ? 0.46 : 0.48)))

                    // Cresta cercana profunda
                    var lomaCercana = Path()
                    lomaCercana.move(to: CGPoint(x: 0, y: h))
                    lomaCercana.addLine(to: CGPoint(x: 0, y: h * 0.82))
                    lomaCercana.addQuadCurve(
                        to: CGPoint(x: w, y: h * 0.84),
                        control: CGPoint(x: w * 0.62, y: h * 0.70)
                    )
                    lomaCercana.addLine(to: CGPoint(x: w, y: h))
                    lomaCercana.closeSubpath()
                    dibujo.fill(lomaCercana, with: .color(paleta.pradera.opacity(oscura ? 0.75 : 0.58)))
                }

                Text("8.42")
                    .font(HorizonteTipografia.digito(tamano: 20))
                    .monospacedDigit()
                    .foregroundStyle(paleta.texto)
                    .offset(y: -14)
            }
        case .plumon:
            let paleta = PaletaPlumon(oscura: oscura)
            ZStack {
                paleta.fondo

                VStack(spacing: 5) {
                    PlumonCajaForma(semilla: 77, grosor: 2.2, radio: 8, irregularidad: 1.0)
                        .fill(paleta.tinta)
                        .frame(height: 16)
                        .padding(.horizontal, 16)

                    HStack(spacing: 4) {
                        Text("8.42")
                            .font(PlumonTipografia.digito(tamano: 17))
                            .monospacedDigit()
                            .foregroundStyle(paleta.verde)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .overlay {
                                PlumonCirculoForma(semilla: 91, grosor: 1.8, vueltasExtra: 0.08)
                                    .fill(paleta.verde)
                            }

                        VStack(spacing: 1) {
                            Text("9.15")
                                .font(PlumonTipografia.cifra(.caption2, peso: .bold))
                                .foregroundStyle(paleta.rojo)
                            PlumonSubrayadoForma(semilla: 83, grosor: 1.8)
                                .fill(paleta.rojo)
                                .frame(width: 22, height: 2)
                        }
                    }

                    ZStack(alignment: .leading) {
                        PlumonCajaForma(semilla: 97, grosor: 2.0, radio: 8, irregularidad: 0.9)
                            .fill(paleta.tinta)
                        PlumonCirculoForma(semilla: 99, grosor: 1.6, vueltasExtra: 0.08)
                            .fill(paleta.azul)
                            .frame(width: 14, height: 11)
                            .padding(.leading, 8)
                    }
                    .frame(height: 16)
                    .padding(.horizontal, 18)
                }
                .padding(.vertical, 6)
            }
        }
    }

    private func dibujarClasico(_ dibujo: GraphicsContext) {
        let fondo = oscura ? Color(red: 0.08, green: 0.10, blue: 0.16) : Color(red: 0.87, green: 0.91, blue: 0.95)
        let superficie = oscura ? Color(red: 0.13, green: 0.17, blue: 0.25) : Color(red: 0.94, green: 0.96, blue: 0.98)
        let borde = oscura ? Color(red: 0.24, green: 0.31, blue: 0.42) : Color(red: 0.72, green: 0.79, blue: 0.86)
        let tinta = oscura ? Color(red: 0.62, green: 0.72, blue: 0.85) : Color(red: 0.18, green: 0.27, blue: 0.40)
        let acento = oscura ? Color(red: 0.37, green: 0.52, blue: 0.72) : Color(red: 0.30, green: 0.49, blue: 0.70)

        dibujo.fill(Path(CGRect(x: 0, y: 0, width: 160, height: 104)), with: .color(fondo))

        let panel = Path(roundedRect: CGRect(x: 20, y: 16, width: 120, height: 72), cornerRadius: 13)
        dibujo.fill(panel, with: .color(superficie))
        dibujo.stroke(panel, with: .color(borde), lineWidth: 1)

        for (desplazamiento, color) in [(-10.0, borde), (0.0, tinta), (10.0, acento)] {
            var curva = Path()
            curva.move(to: CGPoint(x: 42, y: 58 + desplazamiento))
            curva.addCurve(
                to: CGPoint(x: 80, y: 52 + desplazamiento),
                control1: CGPoint(x: 55, y: 58 + desplazamiento),
                control2: CGPoint(x: 62, y: 37 + desplazamiento)
            )
            curva.addCurve(
                to: CGPoint(x: 118, y: 46 + desplazamiento),
                control1: CGPoint(x: 98, y: 67 + desplazamiento),
                control2: CGPoint(x: 105, y: 46 + desplazamiento)
            )
            dibujo.stroke(curva, with: .color(color), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
    }

    private func dibujarRetro(_ dibujo: GraphicsContext) {
        let paleta = PaletaRetro(oscura: oscura)
        dibujo.fill(Path(CGRect(x: 0, y: 0, width: 160, height: 104)), with: .color(paleta.fondo))

        for x in stride(from: 8, to: 160, by: 12) {
            for y in stride(from: 8, to: 104, by: 12) {
                let punto = CGRect(x: x, y: y, width: 1, height: 1)
                dibujo.fill(Path(ellipseIn: punto), with: .color(paleta.texto.opacity(0.32)))
            }
        }

        bloque(CGRect(x: 20, y: 18, width: 76, height: 64), color: paleta.lavanda)
        bloque(CGRect(x: 80, y: 30, width: 58, height: 50), color: paleta.naranja)
        bloque(CGRect(x: 97, y: 16, width: 44, height: 19), color: paleta.lima)

        for (x, alto) in [(33.0, 15.0), (44.0, 26.0), (55.0, 36.0), (66.0, 21.0)] {
            dibujo.fill(Path(CGRect(x: x, y: 69 - alto, width: 6, height: alto)), with: .color(paleta.tinta))
        }

        var cruz = Path()
        cruz.move(to: CGPoint(x: 102, y: 56))
        cruz.addLine(to: CGPoint(x: 118, y: 56))
        cruz.move(to: CGPoint(x: 110, y: 48))
        cruz.addLine(to: CGPoint(x: 110, y: 64))
        dibujo.stroke(cruz, with: .color(paleta.tinta), lineWidth: 2.5)

        func bloque(_ rect: CGRect, color: Color) {
            let forma = Path(roundedRect: rect, cornerRadius: 5)
            dibujo.fill(Path(roundedRect: rect.offsetBy(dx: 3, dy: 4), cornerRadius: 5), with: .color(paleta.sombra))
            dibujo.fill(forma, with: .color(color))
            dibujo.stroke(forma, with: .color(paleta.tinta), lineWidth: 1.8)
        }
    }
}
