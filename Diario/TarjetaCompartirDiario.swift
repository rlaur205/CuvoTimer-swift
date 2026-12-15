import SwiftUI
import UIKit

struct TarjetaCompartirDiario<Detalle: View>: View {
    let categoria: String
    let fecha: Date
    let valor: String
    let paleta: PaletaDiario
    var tintaResultado: PaletaDiario.Tinta? = nil
    var sello: String? = nil
    var datoSello: String? = nil
    var fuenteTimer: FuenteTimerAjuste = .predeterminado
    var esPromedio = false
    @ViewBuilder var detalle: () -> Detalle

    var body: some View {
        VStack(spacing: 0) {
            cabecera
            VStack(spacing: 8) {
                if esPromedio { etiqueta }
                Text(valor)
                    .font(fuenteTimer == .predeterminado ? FuenteDiario.negrita.font(64)
                          : fuenteTimer.font(tamano: 64, pesoPredeterminado: .bold))
                    .monospacedDigit()
                    .foregroundStyle(tintaResultado.map(paleta.acento) ?? paleta.texto)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                if !esPromedio { etiqueta }
            }
            .frame(maxWidth: .infinity, minHeight: esPromedio ? 148 : sello != nil ? 144 : 124)
            detalle().padding(.top, 14)
            VStack(spacing: 10) {
                paleta.borde.frame(height: 1.2)
                Text(verbatim: "CUVOTIMER · EDICIÓN PRENSA")
                    .font(TerminalFuente.negrita.font(10.5))
                    .tracking(1)
                    .foregroundStyle(paleta.secundario)
            }
            .frame(height: 42, alignment: .top)
            .padding(.top, 16)
        }
        .padding(.horizontal, 24)
        .foregroundStyle(paleta.texto)
        .background {
            paleta.fondo
            Canvas { contexto, tamano in
                for fraccion in [1.0 / 3, 2.0 / 3] {
                    let x = tamano.width * fraccion
                    let guia = Path { ruta in
                        ruta.move(to: CGPoint(x: x, y: 0))
                        ruta.addLine(to: CGPoint(x: x, y: tamano.height))
                    }
                    contexto.stroke(guia, with: .color(paleta.regla.opacity(0.45)), lineWidth: 1)
                }
                var y: CGFloat = 18
                var x: CGFloat = 14
                while y < tamano.height {
                    contexto.fill(Path(ellipseIn: CGRect(x: x - 0.8, y: y - 0.8, width: 1.6, height: 1.6)),
                                  with: .color(paleta.borde.opacity(paleta.oscura ? 0.06 : 0.04)))
                    x = (x + 53).truncatingRemainder(dividingBy: max(tamano.width - 16, 1)) + 8
                    y += 27
                }
            }
        }
    }

    private var cabecera: some View {
        VStack(spacing: 0) {
            paleta.borde.frame(height: 1.8)
            paleta.borde.frame(height: 0.8).padding(.top, 2.2)
            ZStack {
                Text(verbatim: "CUVOTIMER")
                    .font(FuenteDiario.negrita.font(16))
                    .tracking(1.2)
                    .offset(x: 16)
                HStack(spacing: 8) {
                    HStack(spacing: 6) {
                        IconoPuzzle(categoria: categoria, size: 15)
                        Text(categoria)
                            .font(TerminalFuente.negrita.font(11.5))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(paleta.sobre(.bermellon))
                    .padding(.horizontal, 8)
                    .frame(minHeight: 26)
                    .background(paleta.acento(.bermellon), in: RoundedRectangle(cornerRadius: 6))
                    .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(paleta.borde, lineWidth: 1.2) }
                    Spacer(minLength: 0)
                    Text(fecha, format: .dateTime.day(.twoDigits).month(.twoDigits).year(.twoDigits))
                        .font(TerminalFuente.media.font(10))
                        .foregroundStyle(paleta.secundario)
                }
            }
            .padding(.top, 6.2)
            HStack(spacing: 8) {
                ForEach([PaletaDiario.Tinta.bermellon, .ocre, .esmeralda, .cobalto], id: \.self) { tinta in
                    RoundedRectangle(cornerRadius: 2).fill(paleta.acento(tinta))
                }
            }
            .frame(height: 3.5)
            .padding(.top, 7)
            paleta.regla.frame(height: 1).padding(.top, 6.5)
        }
        .padding(.top, 14)
        .frame(height: 70, alignment: .top)
    }

    @ViewBuilder
    private var etiqueta: some View {
        if let sello {
            let tinta = tintaResultado ?? .cobalto
            let record = esPromedio && datoSello != nil
            let fondo = esPromedio ? record ? paleta.acento(.esmeralda) : paleta.superficie : paleta.acento(tinta).opacity(0.14)
            let frente = esPromedio ? record ? paleta.sobre(.esmeralda) : paleta.texto : paleta.acento(tinta)
            HStack(spacing: 7) {
                Text(sello).foregroundStyle(frente)
                if let datoSello {
                    if record { Image(systemName: "star.fill").font(.system(size: 8.5)).foregroundStyle(frente) }
                    Text(datoSello).foregroundStyle(record ? frente : paleta.secundario)
                }
            }
            .font(TerminalFuente.negrita.font(11.5))
            .padding(.horizontal, 11)
            .frame(minHeight: 24)
            .background(fondo, in: RoundedRectangle(cornerRadius: 6))
            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(paleta.borde, lineWidth: 1.2) }
        }
    }
}

struct PanelTarjetaDiario<Contenido: View>: View {
    let titulo: LocalizedStringKey
    let paleta: PaletaDiario
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(titulo)
                .textCase(.uppercase)
                .font(TerminalFuente.negrita.font(11))
                .tracking(0.8)
                .foregroundStyle(paleta.sobre(.cobalto))
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                .background(paleta.acento(.cobalto))
            paleta.borde.frame(height: 1.2)
            contenido()
                .frame(maxWidth: .infinity)
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .recorteDiario(paleta, radio: 8)
    }
}

struct FilasTarjetaDiario: View {
    let filas: [FilaTarjetaCompartida]
    let paleta: PaletaDiario
    let descartar: Bool

    var body: some View {
        VStack(spacing: 0) {
            ForEach(filas, id: \.numero) { fila in
                if fila.numero > 1 { paleta.regla.frame(height: 1) }
                let mejor = descartar && fila.mejor
                let peor = descartar && fila.peor
                let tinta: PaletaDiario.Tinta? = mejor ? .esmeralda : peor || fila.dnf ? .bermellon : fila.penalizada ? .ocre : nil
                HStack(spacing: 12) {
                    Text(verbatim: "#\(fila.numero)")
                        .font(TerminalFuente.media.font(11.5))
                        .foregroundStyle(paleta.secundario)
                        .frame(width: 30, alignment: .leading)
                    Text(fila.valor)
                        .font(FuenteDiario.negrita.font(14))
                    Spacer()
                    if mejor || peor || fila.penalizada {
                        Text(verbatim: mejor ? "BEST" : peor ? "WORST" : "+2")
                            .font(TerminalFuente.negrita.font(10.5))
                    }
                }
                .foregroundStyle(tinta.map(paleta.acento) ?? paleta.texto)
                .padding(.horizontal, 12)
                .frame(minHeight: 35)
            }
        }
    }
}
