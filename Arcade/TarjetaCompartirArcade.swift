import SwiftUI

struct TarjetaCompartirArcade<Contenido: View>: View {
    let categoria: String
    let fecha: Date
    let valor: String
    let paleta: PaletaArcade
    var tintaResultado: PaletaArcade.Tinta? = nil
    var sello: String? = nil
    var datoSello: String? = nil
    var promedio = false
    var fuente: FuenteTimerAjuste = .predeterminado
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        VStack(spacing: 0) {
            cabecera
            VStack(spacing: 8) {
                if promedio { insignia }
                Text(valor).font(fuente == .predeterminado ? TerminalFuente.negrita.font(62) :
                                    fuente.font(tamano: 62, pesoPredeterminado: .bold))
                    .monospacedDigit()
                    .foregroundStyle(tintaResultado.map(paleta.tinta) ?? paleta.texto)
                    .lineLimit(1).minimumScaleFactor(0.5)
                if !promedio { insignia }
            }
            .frame(maxWidth: .infinity, minHeight: promedio ? 148 : sello == nil ? 124 : 144)
            contenido().padding(.top, 14)
            VStack(spacing: 12) {
                paleta.borde.opacity(0.5).frame(height: 1.5)
                Text(verbatim: "CUVOTIMER · ARCADE EDITION")
                    .font(FuenteArcade.pixel(10))
                    .foregroundStyle(paleta.secundario)
            }
            .frame(height: 42, alignment: .top)
            .padding(.top, 18)
        }
        .padding(.horizontal, 24)
        .foregroundStyle(paleta.texto)
        .background { fondo }
        .environment(\.temaApp, paleta.tema)
    }

    private var fondo: some View {
        Canvas { dibujo, tamano in
            if paleta.oscura {
                for y in stride(from: CGFloat(0), to: tamano.height, by: 4) {
                    dibujo.fill(Path(CGRect(x: 0, y: y, width: tamano.width, height: 1)), with: .color(.black.opacity(0.14)))
                }
            } else {
                for x in stride(from: CGFloat(10), to: tamano.width, by: 18) {
                    for y in stride(from: CGFloat(10), to: tamano.height, by: 18) {
                        dibujo.fill(Path(CGRect(x: x, y: y, width: 2, height: 2)), with: .color(paleta.borde.opacity(0.08)))
                    }
                }
            }
        }
        .background(paleta.fondo)
    }

    private var cabecera: some View {
        VStack(spacing: 12) {
            ZStack {
                Text(verbatim: "CUVOTIMER").font(FuenteArcade.pixel(15)).offset(x: 16)
                HStack {
                    HStack(spacing: 6) {
                        IconoPuzzle(categoria: categoria, size: 15)
                        Text(categoria).font(FuenteArcade.pixel(11)).lineLimit(1)
                    }
                    .foregroundStyle(paleta.sobre(.amarillo))
                    .padding(.horizontal, 8)
                    .frame(minHeight: 28)
                    .marcoArcade(paleta, fondo: paleta.tinta(.amarillo), borde: paleta.sombra, escalones: false)
                    Spacer()
                    Text(fecha, format: .dateTime.day(.twoDigits).month(.twoDigits).year(.twoDigits))
                        .font(TerminalFuente.media.font(10)).foregroundStyle(paleta.secundario)
                }
            }
            paleta.borde.opacity(0.45).frame(height: 1.5)
        }
        .padding(.top, 20)
        .frame(height: 70, alignment: .top)
    }

    @ViewBuilder private var insignia: some View {
        if let sello {
            HStack(spacing: 8) {
                Text(sello).font(FuenteArcade.pixel(11))
                if let datoSello {
                    Text(datoSello).font(promedio ? FuenteArcade.pixel(10.5) : TerminalFuente.media.font(11.5))
                }
            }
            .foregroundStyle(promedio && datoSello != nil ? paleta.sobre(.verde) : paleta.tinta(tintaResultado ?? .cian))
            .padding(.horizontal, 10)
            .frame(minHeight: 24)
            .marcoArcade(paleta, fondo: promedio && datoSello != nil ? paleta.tinta(.verde) : paleta.profunda,
                         borde: paleta.tinta(tintaResultado ?? .cian), escalones: false, grosor: 1.2)
        }
    }
}

struct FilasPNGArcade: View {
    let filas: [FilaTarjetaCompartida]
    let paleta: PaletaArcade
    let descartar: Bool

    var body: some View {
        VStack(spacing: 0) {
            ForEach(filas, id: \.numero) { fila in
                if fila.numero > 1 {
                    paleta.borde.opacity(0.28).frame(height: 1).padding(.horizontal, 10)
                }
                let mejor = descartar && fila.mejor
                let peor = descartar && fila.peor
                let tinta: PaletaArcade.Tinta? = mejor ? .verde : peor || fila.dnf ? .rojo : fila.penalizada ? .amarillo : nil
                HStack(spacing: 12) {
                    Text(verbatim: "#\(fila.numero)")
                        .font(TerminalFuente.media.font(11))
                        .foregroundStyle(paleta.secundario)
                        .frame(width: 28, alignment: .leading)
                    Text(fila.valor).font(TerminalFuente.negrita.font(14))
                    Spacer()
                    if mejor || peor || fila.penalizada {
                        Text(verbatim: mejor ? "BEST" : peor ? "WORST" : "+2").font(FuenteArcade.pixel(10))
                    }
                }
                .foregroundStyle(tinta.map(paleta.tinta) ?? paleta.texto)
                .padding(.horizontal, 14)
                .frame(height: 35)
            }
        }
        .padding(.vertical, 4)
    }
}

struct PanelPNGArcade<Contenido: View>: View {
    let titulo: LocalizedStringKey
    let paleta: PaletaArcade
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(titulo).font(FuenteArcade.pixel(11)).foregroundStyle(paleta.tinta(.cian))
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
            paleta.borde.opacity(0.6).frame(height: 1.2)
            contenido()
        }
        .marcoArcade(paleta, fondo: paleta.profunda, paso: 6, doble: true, sombra: CGSize(width: 2, height: 4))
    }
}
