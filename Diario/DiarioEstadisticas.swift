import SwiftUI

struct DiarioEstadisticas<Fuente: FuenteEstadisticasTematicas>: View {
    @ObservedObject var vm: Fuente
    var antesDeProgreso: AnyView? = nil
    @Environment(\.temaApp) private var tema

    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }
    private var paleta: PaletaDiario { tema.paletaDiario }

    var body: some View {
        PantallaConCabeceraDesplazable(centrarContenido: tiempos.isEmpty) {
            CabeceraDiario(titulo: "Estadísticas", subtitulo: Text(vm.sesionActual.nombre), gruesa: true,
                           mostrarLineaRegistro: false, margenSuperior: 13) {
                Text(vm.sesionActual.categoria.uppercased())
                    .font(TerminalFuente.negrita.font(12))
                    .tracking(0.8)
                    .foregroundStyle(paleta.sobre(.bermellon))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(paleta.acento(.bermellon), in: RoundedRectangle(cornerRadius: 6))
                    .background {
                        TramaDiario(color: paleta.acento(.cobalto).opacity(0.5))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .offset(x: 2.5, y: 2.5)
                    }
            }
        } contenido: {
            if tiempos.isEmpty {
                TarjetaEstadoVacio(diseno: .diario, contenido: .estadisticas)
                    .padding(.bottom, 72)
            } else {
                LazyVStack(spacing: 20) {
                    resumen
                    VStack(spacing: 12) {
                        EncabezadoSeccionDiario(titulo: "Promedios actuales", tinta: .cobalto, mostrarReglaInferior: false)
                        TiemposActualesView(actual: tiempos, resumen: vm.resumenEstadistico, categoria: vm.sesionActual.categoria)
                    }
                    VStack(spacing: 12) {
                        EncabezadoSeccionDiario(titulo: "Récords personales", tinta: .ocre, mostrarReglaInferior: false)
                        TiemposPBView(records: vm.recordsEstadisticos, desviacion: vm.resumenEstadistico.desviacion, categoria: vm.sesionActual.categoria)
                    }
                    antesDeProgreso
                    VStack(spacing: 12) {
                        EncabezadoSeccionDiario(titulo: "Progreso", tinta: .bermellon, mostrarReglaInferior: false)
                        GraficoProgresoDiario(tiempos: tiempos, revision: vm.revisionEstadisticas, paleta: paleta)
                            .equatable()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 11)
                .padding(.bottom, 78)
            }
        }
        .scrollIndicators(.hidden)
        .animarMovimiento(.estructura, valor: tiempos.isEmpty)
        .task(id: vm.revisionEstadisticas) {
            await vm.cargarRecordsEstadisticos()
        }
    }

    private var resumen: some View {
        Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            GridRow {
                DiarioMetrica(titulo: "Solves", valor: String(tiempos.count), tinta: .ocre, resumen: true)
                DiarioMetrica(titulo: "Media", valor: EstiloVisual.promedio(vm.resumenEstadistico.media, formato: .compacto), tinta: .cobalto, resumen: true)
            }
            GridRow {
                DiarioMetrica(titulo: "Mejor", valor: vm.resumenEstadistico.mejor?.texto(largo: false, formato: .compacto) ?? "—", tinta: .esmeralda, resumen: true)
                DiarioMetrica(titulo: "Peor", valor: vm.resumenEstadistico.peor?.texto(largo: true) ?? "—", tinta: .bermellon, resumen: true)
            }
        }
    }
}

struct DiarioMetrica: View {
    let titulo: LocalizedStringKey
    let valor: String
    let tinta: PaletaDiario.Tinta
    var resumen = false
    var enlace = false
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaDiario
        let disponible = valor != "—"
        let banda = paleta.acento(tinta)
        VStack(spacing: resumen ? 0 : 5) {
            Text(titulo)
                .textCase(.uppercase)
                .font(TerminalFuente.negrita.font(12))
                .tracking(0.8)
                .foregroundStyle(resumen ? paleta.sobre(tinta) : disponible ? banda : paleta.secundario)
                .frame(maxWidth: .infinity, minHeight: resumen ? 37 : 0)
                .background {
                    if resumen {
                        banda.overlay(alignment: .bottom) {
                            TramaDiario(color: paleta.sobre(tinta).opacity(0.23)).frame(height: 13)
                        }
                    }
                }
            Text(valor)
                .sustituirContenido(alCambiar: valor)
                .font(FuenteDiario.negrita.font(resumen ? 38 : 30, relativa: .title))
                .monospacedDigit()
                .minimumScaleFactor(0.55)
                .lineLimit(1)
                .foregroundStyle(!disponible ? paleta.secundario : resumen && (tinta == .esmeralda || tinta == .bermellon) ? banda : paleta.texto)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, minHeight: resumen ? 73 : 33)
        }
        .padding(.vertical, resumen ? 0 : 12)
        .background(disponible || resumen ? paleta.suave(tinta) : paleta.superficie.opacity(0.55), in: RoundedRectangle(cornerRadius: 6))
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay {
            if disponible || resumen {
                RoundedRectangle(cornerRadius: 6).strokeBorder(banda.opacity(0.8))
            } else {
                RoundedRectangle(cornerRadius: 6).strokeBorder(paleta.regla, style: StrokeStyle(lineWidth: 0.7, dash: [2, 3]))
            }
        }
        .overlay(alignment: .top) {
            if !resumen && disponible { banda.frame(height: 5).clipShape(RoundedRectangle(cornerRadius: 6)) }
        }
        .overlay(alignment: .topTrailing) {
            if enlace {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(paleta.sobre(tinta))
                    .frame(width: 20, height: 20)
                    .background(banda, in: RoundedRectangle(cornerRadius: 4))
                    .padding(7)
                    .accessibilityHidden(true)
            }
        }
        .background {
            if disponible || resumen {
                TramaDiario(color: banda.opacity(0.40))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .offset(x: 2.5, y: 2.5)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct GraficoProgresoDiario: View, Equatable {
    let tiempos: [Tiempo]
    let revision: Int
    let paleta: PaletaDiario
    @Environment(\.displayScale) private var escala
    @State private var datos: DatosGraficoDiario?

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.revision == rhs.revision && lhs.tiempos.count == rhs.tiempos.count && lhs.paleta == rhs.paleta
    }

    private struct DatosGraficoDiario: Sendable {
        let revision: Int
        let cantidad: Int
        let valores: [Double]
        let promedios: [Item]
        let piso: Double
        let techo: Double
        let media: Double
        let mejor: Int
    }

    private nonisolated static func calcular(tiempos: [Tiempo], revision: Int) -> DatosGraficoDiario? {
        let puntos = grafica(tiempos: tiempos)
        guard !puntos.isEmpty else { return nil }
        var valores: [Double] = []
        valores.reserveCapacity(puntos.count)
        var menor = Double.infinity
        var mayor = -Double.infinity
        var mejor = 0
        var suma = 0.0
        var promedios: [Item] = []
        if puntos.count >= 5 { promedios.reserveCapacity(puntos.count) }

        for (posicion, punto) in puntos.enumerated() {
            let v = punto.value
            valores.append(v)
            suma += v
            if v < menor {
                menor = v
                mejor = posicion
            }
            if v > mayor { mayor = v }

            if punto.indice >= 5 {
                let inicio = punto.indice - 5
                var dnf = 0
                var minV = Double.infinity
                var maxV = -Double.infinity
                var totalV = 0.0
                for j in inicio..<punto.indice {
                    if let s = tiempos[j].segundosValidos {
                        totalV += s
                        if s < minV { minV = s }
                        if s > maxV { maxV = s }
                    } else {
                        dnf += 1
                    }
                }
                if dnf == 0 {
                    promedios.append(Item(value: (totalV - minV - maxV) / 3.0, indice: posicion))
                } else if dnf == 1 {
                    promedios.append(Item(value: (totalV - minV) / 3.0, indice: posicion))
                }
            }
        }
        let piso = max(0, menor - 0.5)
        let techo = max(mayor + 0.5, piso + 1)
        return DatosGraficoDiario(
            revision: revision,
            cantidad: tiempos.count,
            valores: valores,
            promedios: promedios,
            piso: piso,
            techo: techo,
            media: suma / Double(valores.count),
            mejor: mejor
        )
    }

    var body: some View {
        let activo = datos?.revision == revision && datos?.cantidad == tiempos.count ? datos : nil
        VStack(spacing: 0) {
            paleta.acento(.bermellon)
                .overlay { TramaDiario(color: paleta.sobre(.bermellon).opacity(0.16), paso: 2.6) }
                .frame(height: 6)

            if let activo {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        leyenda("SOLVE", tinta: .bermellon)
                        leyenda("AVG", tinta: .cobalto)
                        if !activo.promedios.isEmpty { leyenda("AO5", tinta: .esmeralda) }
                        leyenda("PB", tinta: .ocre)
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    HStack(spacing: 0) {
                        VStack(alignment: .trailing) {
                            etiquetaEje(activo.techo)
                            Spacer()
                            etiquetaEje((activo.piso + activo.techo) / 2)
                            Spacer()
                            etiquetaEje(activo.piso)
                        }
                        .frame(width: 34, alignment: .trailing)
                        .padding(.trailing, 6)
                        TrazadoProgresoDiario(
                            revision: activo.revision,
                            cantidad: activo.cantidad,
                            puntos: activo.valores,
                            promedios: activo.promedios,
                            piso: activo.piso,
                            techo: activo.techo,
                            media: activo.media,
                            mejor: activo.mejor,
                            paleta: paleta,
                            escala: escala
                        )
                        .equatable()
                        .padding(.trailing, 4)
                    }
                    .frame(height: 176)
                }
                .padding(14)
            } else {
                Text("Sin tiempos válidos para mostrar")
                    .font(FuenteDiario.regular.font(13))
                    .foregroundStyle(paleta.secundario)
                    .frame(maxWidth: .infinity, minHeight: 130)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .recorteDiario(paleta, radio: 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Progreso de los tiempos de la sesión")
        .task(id: revision) {
            let copia = tiempos
            let rev = revision
            if copia.count <= 200 {
                datos = Self.calcular(tiempos: copia, revision: rev)
            } else {
                let calculo = Task.detached(priority: .userInitiated) {
                    Self.calcular(tiempos: copia, revision: rev)
                }
                let resultado = await withTaskCancellationHandler {
                    await calculo.value
                } onCancel: {
                    calculo.cancel()
                }
                guard !Task.isCancelled else { return }
                datos = resultado
            }
        }
    }

    private func leyenda(_ texto: String, tinta: PaletaDiario.Tinta) -> some View {
        let color = paleta.acento(tinta)
        return HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(verbatim: texto).font(TerminalFuente.negrita.font(10)).tracking(0.6)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(paleta.suave(tinta), in: RoundedRectangle(cornerRadius: 4))
        .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(color.opacity(0.4), lineWidth: 0.9) }
    }

    private func etiquetaEje(_ valor: Double) -> some View {
        Text(String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), valor))
            .font(TerminalFuente.media.font(10))
            .foregroundStyle(paleta.secundario)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }
}

private struct TrazadoProgresoDiario: View, Equatable {
    let revision: Int
    let cantidad: Int
    let puntos: [Double]
    let promedios: [Item]
    let piso: Double
    let techo: Double
    let media: Double
    let mejor: Int
    let paleta: PaletaDiario
    let escala: CGFloat
    @State private var cache = CacheGeometria()

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.revision == rhs.revision && lhs.cantidad == rhs.cantidad
            && lhs.paleta == rhs.paleta && lhs.escala == rhs.escala
    }

    private struct Geometria {
        let coordenadas: [CGPoint]
        let rejilla: Path
        let lineaMedia: Path
        let curvaTiempos: Path
        let curvaPromedios: Path
        let mejor: Int
    }

    @MainActor
    private final class CacheGeometria {
        private var clave: (Int, Int, CGFloat, CGSize)?
        private var valor: Geometria?

        func obtener(
            revision: Int, cantidad: Int, escala: CGFloat, tamano: CGSize,
            preparar: () -> Geometria?
        ) -> Geometria? {
            let nueva = (revision, cantidad, escala, tamano)
            if let clave, clave.0 == nueva.0, clave.1 == nueva.1, clave.2 == nueva.2, clave.3 == nueva.3 {
                return valor
            }
            let calculada = preparar()
            clave = nueva
            valor = calculada
            return calculada
        }
    }

    var body: some View {
        Canvas { dibujo, espacio in
            guard let geometria = cache.obtener(
                revision: revision, cantidad: cantidad, escala: escala, tamano: espacio,
                preparar: { preparar(espacio) }
            ) else { return }

            dibujo.stroke(geometria.rejilla, with: .color(paleta.regla),
                          style: StrokeStyle(lineWidth: 1, dash: [5 / escala, 7 / escala]))
            dibujo.stroke(geometria.lineaMedia, with: .color(paleta.acento(.cobalto).opacity(0.85)),
                          style: StrokeStyle(lineWidth: 1.6, dash: [10 / escala, 6 / escala]))

            let coords = geometria.coordenadas
            let color = paleta.acento(.bermellon)
            let resto = dibujo
            dibujo.clip(to: Path(CGRect(x: 0, y: 0, width: espacio.width, height: espacio.height)))
            if coords.count >= 2 {
                dibujo.stroke(geometria.curvaTiempos, with: .color(color),
                              style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                if coords.count <= 25 {
                    for posicion in coords {
                        dibujo.fill(circulo(posicion, radio: 4.2), with: .color(paleta.superficie))
                        dibujo.fill(circulo(posicion, radio: 2.5), with: .color(color))
                    }
                }
            }
            if promedios.count >= 2 {
                dibujo.stroke(geometria.curvaPromedios, with: .color(paleta.acento(.esmeralda)),
                              style: StrokeStyle(lineWidth: 1.9, lineCap: .round, dash: [8 / escala, 5 / escala]))
            }
            let mejor = geometria.mejor
            if coords.indices.contains(mejor) {
                let posicion = coords[mejor]
                resto.fill(circulo(posicion, radio: 7), with: .color(paleta.acento(.ocre)))
                resto.fill(circulo(posicion, radio: 4), with: .color(paleta.superficie))
                resto.fill(circulo(posicion, radio: 2.2), with: .color(color))
            }
        }
    }

    private func preparar(_ tamano: CGSize) -> Geometria? {
        guard tamano.height > 8, !puntos.isEmpty else { return nil }
        let ancho = tamano.width
        let alto = tamano.height
        let borde = 4 / escala
        let rango = techo - piso
        let divisorX = puntos.count == 1 ? 1.0 : CGFloat(puntos.count - 1)

        func altura(_ valor: Double) -> CGFloat {
            min(alto - borde, max(borde, alto - (valor - piso) / rango * alto))
        }
        func punto(_ indice: Int, _ valor: Double) -> CGPoint {
            let x = puntos.count == 1 ? ancho / 2 : ancho * CGFloat(indice) / divisorX
            return CGPoint(x: x, y: altura(valor))
        }

        var coordenadas: [CGPoint] = []
        coordenadas.reserveCapacity(puntos.count)
        for i in puntos.indices {
            coordenadas.append(punto(i, puntos[i]))
        }

        var rejilla = Path()
        for y in [borde, alto / 2, alto - borde] {
            rejilla.move(to: CGPoint(x: 0, y: y))
            rejilla.addLine(to: CGPoint(x: ancho, y: y))
        }
        var lineaMedia = Path()
        let yMedia = altura(media)
        lineaMedia.move(to: CGPoint(x: 0, y: yMedia))
        lineaMedia.addLine(to: CGPoint(x: ancho, y: yMedia))

        var coordsPromedios: [CGPoint] = []
        coordsPromedios.reserveCapacity(promedios.count)
        for item in promedios {
            coordsPromedios.append(punto(item.indice, item.value))
        }

        return Geometria(
            coordenadas: coordenadas,
            rejilla: rejilla,
            lineaMedia: lineaMedia,
            curvaTiempos: curva(coordenadas),
            curvaPromedios: curva(coordsPromedios),
            mejor: mejor
        )
    }

    private func circulo(_ centro: CGPoint, radio: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: centro.x - radio, y: centro.y - radio,
                               width: radio * 2, height: radio * 2))
    }

    private func curva(_ puntos: [CGPoint]) -> Path {
        Path { ruta in
            guard let origen = puntos.first else { return }
            ruta.move(to: origen)
            for i in 1..<puntos.count {
                let a = puntos[i - 1]
                let b = puntos[i]
                let medio = (a.x + b.x) / 2
                ruta.addCurve(to: b, control1: CGPoint(x: medio, y: a.y), control2: CGPoint(x: medio, y: b.y))
            }
        }
    }
}
