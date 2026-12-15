import SwiftUI
import UIKit

// MARK: - Modo de compartir y extremos

enum ModoCompartirPromedio: Equatable {
    case imagen
    case texto
}

/// Devuelve los IDs distintos del mejor y peor tiempo de la ventana.
/// Garantiza que nunca coincidan `mejorID` y `peorID` cuando hay al menos 2 elementos.
func extremosPromedio(tiempos: [Tiempo]) -> (mejorID: UUID?, peorID: UUID?) {
    let mejor = mejorTiempo(tiempos: tiempos)
    let peorDNF = tiempos.first { $0.penalizacion == .dnf }
    let peorValido = tiempos
        .reversed()
        .filter { $0.segundosValidos != nil && $0.id != mejor?.id }
        .max { ($0.segundosValidos ?? -.infinity) < ($1.segundosValidos ?? -.infinity) }
    let peor = peorDNF ?? peorValido ?? tiempos.last { $0.id != mejor?.id }
    return (mejor?.id, peor?.id)
}

// MARK: - Exportador de texto plano (Ao12, Ao25, Ao50, Ao100)

enum ExportadorTextoPromedio {
    static func generar(cantidad: Int, tiempos: [Tiempo], resultado: ResultadoPromedio) -> String {
        let (mejorID, peorID) = extremosPromedio(tiempos: tiempos)
        var lineas: [String] = []
        lineas.reserveCapacity(tiempos.count + 2)

        for (indice, tiempo) in tiempos.enumerated() {
            let valor = tiempo.texto(largo: false)
            let esExtremo = (tiempo.id == mejorID || tiempo.id == peorID)
            let tiempoFmt = esExtremo ? "(\(valor))" : valor
            if tiempo.scramble.isEmpty {
                lineas.append("\(indice + 1). \(tiempoFmt)")
            } else {
                lineas.append("\(indice + 1). \(tiempoFmt) - \(tiempo.scramble)")
            }
        }

        lineas.append("")
        lineas.append("avg\(cantidad) = \(EstiloVisual.promedio(resultado))")
        return lineas.joined(separator: "\n")
    }
}

// MARK: - Datos estructurados para la tarjeta visual (Mo3 y Ao5)

struct FilaTarjetaCompartida {
    let numero: Int
    let valor: String
    let mejor: Bool
    let peor: Bool
    let penalizada: Bool
    let dnf: Bool
}

private struct FilaPromedio: Identifiable {
    let numero: Int
    let tiempo: Tiempo
    let esMejor: Bool
    let esPeor: Bool
    let descartado: Bool
    let textoTiempo: String
    let tieneMasDos: Bool
    let esDNF: Bool

    var id: UUID { tiempo.id }
}

private struct DatosPromedioCompartido {
    let esAo: Bool
    let tituloMetrica: String
    let textoResultado: String
    let esDNF: Bool
    let fecha: Date
    let filas: [FilaPromedio]

    var filasMarcadas: [FilaTarjetaCompartida] {
        filas.map {
            FilaTarjetaCompartida(
                numero: $0.numero, valor: $0.textoTiempo, mejor: $0.esMejor,
                peor: $0.esPeor, penalizada: $0.tieneMasDos, dnf: $0.esDNF
            )
        }
    }

    init(promedio: TipoPromedioEstadistico, tiempos: [Tiempo]) {
        let esAo: Bool
        switch promedio {
        case .mo3: esAo = false
        case .ao: esAo = true
        }

        let resultado = promedio.calcularResultado(tiempos: tiempos)
        let (mejorID, peorID) = extremosPromedio(tiempos: tiempos)

        self.esAo = esAo
        self.tituloMetrica = promedio.titulo
        self.textoResultado = EstiloVisual.promedio(resultado)
        self.esDNF = resultado == .dnf
        self.fecha = tiempos.last?.fecha ?? Date()

        self.filas = tiempos.enumerated().map { indice, tiempo in
            let esMejor = tiempo.id == mejorID
            let esPeor = tiempo.id == peorID
            let descartado = esAo && (esMejor || esPeor)

            let base: String
            switch tiempo.penalizacion {
            case .dnf:
                base = "DNF"
            case .masDos:
                base = String(formatoTiempo(tiempo.tiempo + 2).dropLast())
            case .ninguna:
                base = String(formatoTiempo(tiempo.tiempo).dropLast())
            }

            let textoTiempo = descartado ? "(\(base))" : base

            return FilaPromedio(
                numero: indice + 1,
                tiempo: tiempo,
                esMejor: esMejor,
                esPeor: esPeor,
                descartado: descartado,
                textoTiempo: textoTiempo,
                tieneMasDos: tiempo.penalizacion == .masDos,
                esDNF: tiempo.penalizacion == .dnf
            )
        }
    }
}

// MARK: - Vista principal de la tarjeta de promedio

struct TarjetaCompartirPromedioView: View {
    let promedio: TipoPromedioEstadistico
    let tiempos: [Tiempo]
    let categoria: String
    let esRecord: Bool
    let estilo: EstiloTarjetaCompartir
    var fuenteTimer: FuenteTimerAjuste = .predeterminado

    private var datos: DatosPromedioCompartido {
        DatosPromedioCompartido(promedio: promedio, tiempos: tiempos)
    }

    var body: some View {
        Group {
            switch estilo {
            case .clasico(let tema) where tema.esPlano:
                let p = tema.paletaPlano
                TarjetaCompartirPlano(categoria: categoria, fecha: datos.fecha, valor: datos.textoResultado,
                                      paleta: p, fuente: fuenteTimer, titulo: datos.tituloMetrica,
                                      sello: esRecord ? String(localized: "Récord personal") : nil,
                                      colorValor: datos.esDNF ? colorPlano(0xFF8F9B) : esRecord ? colorPlano(0x7CEEC8) : .white) {
                    VStack(spacing: 0) {
                        CotaCompartirPlano(titulo: "Tiempos", paleta: p).padding(.bottom, 6)
                        ForEach(datos.filasMarcadas.prefix(17), id: \.numero) { fila in
                            let mejor = datos.esAo && fila.mejor
                            let peor = datos.esAo && fila.peor
                            let color = mejor ? p.esmeralda : peor || fila.dnf ? p.coral : fila.penalizada ? p.amarillo : p.texto
                            if fila.numero > 1 { p.bordeSuave.frame(height: 1) }
                            HStack {
                                Text("#\(fila.numero)").font(TerminalFuente.media.font(11.5)).foregroundStyle(p.secundario)
                                    .frame(width: 34, alignment: .leading)
                                Text(fila.valor).font(TerminalFuente.negrita.font(14))
                                Spacer()
                                if mejor || peor || fila.penalizada {
                                    Text(verbatim: mejor ? "BEST" : peor ? "WORST" : "+2").font(FuenteTicket.titulo(10))
                                        .foregroundStyle(.white).padding(.horizontal, 8).frame(height: 22)
                                        .background(color, in: ChaflanPlano(corte: 4))
                                }
                            }
                            .foregroundStyle(color).frame(height: 33)
                        }
                    }
                }
            case .clasico(let tema) where tema.esTicket:
                let paleta = tema.paletaTicket
                TarjetaCompartirTicket(categoria: categoria, fecha: datos.fecha, valor: datos.textoResultado,
                                       paleta: paleta, tinta: datos.esDNF ? .coral : esRecord ? .teal : nil,
                                       sello: datos.tituloMetrica, extra: esRecord ? String(localized: "Récord personal") : nil,
                                       promedio: true, fuente: fuenteTimer) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Tiempos").textCase(.uppercase).font(FuenteTicket.titulo(12)).foregroundStyle(paleta.tinta(.indigo))
                        ForEach(datos.filasMarcadas, id: \.numero) { fila in
                            let mejor = datos.esAo && fila.mejor
                            let peor = datos.esAo && fila.peor
                            let color = mejor ? paleta.tinta(.teal) : peor || fila.dnf ? paleta.acento : fila.penalizada ? paleta.tinta(.oro) : paleta.texto
                            if fila.numero > 1 { paleta.borde.opacity(0.25).frame(height: 1) }
                            HStack {
                                Text("#\(fila.numero)").font(TerminalFuente.media.font(11)).foregroundStyle(paleta.secundario)
                                    .frame(width: 34, alignment: .leading)
                                Text(fila.valor).font(TerminalFuente.negrita.font(14))
                                Spacer()
                                if mejor || peor || fila.penalizada {
                                    Text(verbatim: mejor ? "BEST" : peor ? "WORST" : "+2").font(FuenteTicket.titulo(10))
                                        .foregroundStyle(.white).padding(.horizontal, 7).frame(height: 19)
                                        .background(color, in: RoundedRectangle(cornerRadius: 5))
                                }
                            }
                            .foregroundStyle(color).frame(minHeight: 26)
                        }
                    }.padding(.vertical, 8)
                }
            case .clasico(let tema) where tema.esArcade:
                let paleta = tema.paletaArcade
                TarjetaCompartirArcade(categoria: categoria, fecha: datos.fecha, valor: datos.textoResultado,
                                       paleta: paleta, tintaResultado: datos.esDNF ? .rojo : esRecord ? .verde : nil,
                                       sello: datos.tituloMetrica, datoSello: esRecord ? String(localized: "Récord personal") : nil,
                                       promedio: true, fuente: fuenteTimer) {
                    PanelPNGArcade(titulo: "Tiempos", paleta: paleta) {
                        FilasPNGArcade(filas: datos.filasMarcadas, paleta: paleta, descartar: datos.esAo)
                    }
                }
            case .clasico(let tema) where tema.esDiario:
                let paleta = tema.paletaDiario
                TarjetaCompartirDiario(
                    categoria: categoria, fecha: datos.fecha, valor: datos.textoResultado, paleta: paleta,
                    tintaResultado: datos.esDNF ? .bermellon : esRecord ? .esmeralda : nil,
                    sello: datos.tituloMetrica, datoSello: esRecord ? String(localized: "Récord personal") : nil,
                    fuenteTimer: fuenteTimer, esPromedio: true
                ) {
                    PanelTarjetaDiario(titulo: "Tiempos", paleta: paleta) {
                        FilasTarjetaDiario(filas: datos.filasMarcadas, paleta: paleta, descartar: datos.esAo)
                    }
                }
            case .clasico(let tema) where tema.esTerminal:
                let paleta = tema.paletaTerminal
                TarjetaCompartirTerminal(
                    categoria: categoria, fecha: datos.fecha, valor: datos.textoResultado, paleta: paleta,
                    acentoResultado: datos.esDNF ? paleta.rojo : esRecord ? paleta.verde : nil,
                    sello: datos.tituloMetrica, datoSello: esRecord ? String(localized: "Récord personal") : nil,
                    fuenteTimer: fuenteTimer, esPromedio: true
                ) {
                    FilasTarjetaTerminal(filas: datos.filasMarcadas, paleta: paleta)
                }
            case .clasico(let tema):
                TarjetaPromedioClasica(
                    datos: datos,
                    categoria: categoria,
                    esRecord: esRecord,
                    tema: tema,
                    fuenteTimer: fuenteTimer
                )
            case .retro(let paleta):
                TarjetaPromedioRetro(
                    datos: datos,
                    categoria: categoria,
                    esRecord: esRecord,
                    paleta: paleta
                )
            case .horizonte(let paleta):
                TarjetaHorizonte(
                    categoria: categoria, fecha: datos.fecha, valor: datos.textoResultado,
                    metrica: datos.tituloMetrica, esRecord: esRecord, dnf: datos.esDNF,
                    penalizacion: nil, tiempoBase: nil,
                    detalle: .tiempos(datos.filasMarcadas),
                    paleta: paleta, fuenteTimer: fuenteTimer
                )
            case .plumon(let paleta):
                TarjetaPlumon(
                    categoria: categoria, fecha: datos.fecha, valor: datos.textoResultado,
                    metrica: datos.tituloMetrica, esRecord: esRecord, dnf: datos.esDNF,
                    penalizacion: nil, tiempoBase: nil, detalle: .tiempos(datos.filasMarcadas),
                    paleta: paleta, fuenteTimer: fuenteTimer
                )
            }
        }
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Diseño Clásico (27 temas)

private struct TarjetaPromedioClasica: View {
    let datos: DatosPromedioCompartido
    let categoria: String
    let esRecord: Bool
    let tema: TemaApp
    let fuenteTimer: FuenteTimerAjuste

    private var esOscuro: Bool { tema.colorScheme == .dark }
    private var acentoSecundario: Color { tema.estilo(.records).acento }
    private var acentoTerciario: Color { tema.estilo(.promedios).acento }
    private var colorMejor: Color { EstiloVisual.mejor }
    private var colorPeligro: Color { EstiloVisual.peligro }
    private var colorAdvertencia: Color { Color(red: 0.94, green: 0.62, blue: 0.14) }

    var body: some View {
        ZStack {
            fondoAtmosferico

            VStack(spacing: 18) {
                cabecera
                bloqueHero
                bloqueLista
                pieBranding
            }
            .padding(24)
            .background(fondoTarjeta)
            .overlay(bordeTarjeta)
            .shadow(
                color: Color.black.opacity(esOscuro ? 0.45 : 0.10),
                radius: 20,
                x: 0,
                y: 10
            )
            .padding(20)
        }
        .foregroundStyle(tema.texto)
    }

    private var fondoAtmosferico: some View {
        ZStack {
            LinearGradient(
                colors: [tema.fondo, tema.superficie],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [tema.acento.opacity(esOscuro ? 0.24 : 0.17), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 320
            )

            RadialGradient(
                colors: [acentoSecundario.opacity(esOscuro ? 0.22 : 0.16), .clear],
                center: .bottomLeading,
                startRadius: 10,
                endRadius: 300
            )

            Canvas { contexto, tamano in
                let paso: CGFloat = 18
                let radio: CGFloat = 1.1
                let colorPunto = tema.texto.opacity(0.055)
                var y: CGFloat = paso * 0.5
                while y < tamano.height {
                    var x: CGFloat = paso * 0.5
                    while x < tamano.width {
                        let rect = CGRect(x: x - radio, y: y - radio, width: radio * 2, height: radio * 2)
                        contexto.fill(Path(ellipseIn: rect), with: .color(colorPunto))
                        x += paso
                    }
                    y += paso
                }
            }
        }
    }

    private var fondoTarjeta: some View {
        let forma = RoundedRectangle(cornerRadius: 28, style: .continuous)
        return forma.fill(
            LinearGradient(
                colors: [
                    tema.superficie,
                    tema.superficie.opacity(0.94),
                    tema.acento.opacity(0.06)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .background(tema.superficie, in: forma)
    }

    private var bordeTarjeta: some View {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .strokeBorder(
                LinearGradient(
                    colors: [
                        tema.acento.opacity(0.48),
                        tema.linea.opacity(0.35),
                        acentoSecundario.opacity(0.32)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 1.2
            )
    }

    private var cabecera: some View {
        HStack(spacing: 10) {
            HStack(spacing: 7) {
                IconoPuzzle(categoria: categoria, size: 17, multiplicadorTrazo: 1.25)
                Text(categoria)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
            }
            .foregroundStyle(tema.acento)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(
                Capsule(style: .continuous)
                    .fill(tema.acento.opacity(esOscuro ? 0.20 : 0.12))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(tema.acento.opacity(0.30), lineWidth: 1)
            )

            Spacer(minLength: 8)

            Text(datos.fecha, format: .dateTime.day().month(.abbreviated).year().hour().minute())
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(tema.texto.opacity(0.62))
                .lineLimit(1)
        }
    }

    private var bloqueHero: some View {
        let colorPrincipal = datos.esDNF ? colorPeligro : (esOscuro ? Color.white : tema.texto)

        return VStack(spacing: 10) {
            HStack(spacing: 8) {
                Text(datos.tituloMetrica)
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .tracking(0.6)
                    .foregroundStyle(tema.acento)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 4)
                    .background(
                        Capsule(style: .continuous)
                            .fill(tema.acento.opacity(esOscuro ? 0.18 : 0.12))
                    )

                if esRecord {
                    HStack(spacing: 5) {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 11, weight: .bold))
                        Text("Récord personal")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(acentoSecundario)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 4)
                    .background(
                        Capsule(style: .continuous)
                            .fill(acentoSecundario.opacity(esOscuro ? 0.20 : 0.14))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(acentoSecundario.opacity(0.40), lineWidth: 1)
                    )
                }
            }

            tiempoHeroText(color: colorPrincipal)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.vertical, 2)
                .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private func tiempoHeroText(color: Color) -> some View {
        if fuenteTimer.esPredeterminado {
            Text(datos.textoResultado)
                .font(.system(size: 72, weight: .heavy, design: .default))
                .tracking(-1.8)
                .monospacedDigit()
                .foregroundStyle(color)
        } else {
            Text(datos.textoResultado)
                .font(fuenteTimer.font(tamano: 72, pesoPredeterminado: .bold))
                .monospacedDigit()
                .foregroundStyle(color)
        }
    }

    private var bloqueLista: some View {
        let forma = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return VStack(alignment: .leading, spacing: 10) {
            Text("Tiempos")
                .textCase(.uppercase)
                .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                .tracking(1.4)
                .foregroundStyle(tema.acento)

            VStack(spacing: 8) {
                ForEach(datos.filas) { fila in
                    filaVista(fila)
                }
            }
        }
        .padding(14)
        .background(forma.fill(tema.fondo.opacity(esOscuro ? 0.52 : 0.62)))
        .overlay(forma.strokeBorder(tema.linea.opacity(0.5), lineWidth: 1))
    }

    private func filaVista(_ fila: FilaPromedio) -> some View {
        let fondoFila: Color
        let bordeFila: Color
        let colorNumero: Color
        let fondoNumero: Color

        if fila.esMejor {
            fondoFila = colorMejor.opacity(esOscuro ? 0.16 : 0.11)
            bordeFila = colorMejor.opacity(0.45)
            colorNumero = colorMejor
            fondoNumero = colorMejor.opacity(esOscuro ? 0.24 : 0.16)
        } else if fila.esPeor {
            fondoFila = colorPeligro.opacity(esOscuro ? 0.16 : 0.10)
            bordeFila = colorPeligro.opacity(0.45)
            colorNumero = colorPeligro
            fondoNumero = colorPeligro.opacity(esOscuro ? 0.24 : 0.16)
        } else {
            fondoFila = tema.superficie.opacity(esOscuro ? 0.72 : 0.90)
            bordeFila = tema.linea.opacity(0.45)
            colorNumero = tema.texto.opacity(0.75)
            fondoNumero = tema.linea.opacity(esOscuro ? 0.35 : 0.30)
        }

        let forma = RoundedRectangle(cornerRadius: 13, style: .continuous)

        return HStack(spacing: 10) {
            Text("\(fila.numero)")
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(colorNumero)
                .frame(width: 26, height: 26)
                .background(Circle().fill(fondoNumero))

            Text(fila.textoTiempo)
                .font(.system(size: 19, weight: (fila.esMejor || fila.esPeor) ? .bold : .semibold, design: .monospaced))
                .foregroundStyle(fila.esDNF ? colorPeligro : tema.texto)
                .lineLimit(1)

            if fila.tieneMasDos {
                Text("+2")
                    .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                    .foregroundStyle(colorAdvertencia)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule(style: .continuous)
                            .fill(colorAdvertencia.opacity(esOscuro ? 0.22 : 0.14))
                    )
            }

            Spacer(minLength: 8)

            if fila.esMejor {
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 10, weight: .bold))
                    Text("Mejor")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                }
                .foregroundStyle(colorMejor)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    Capsule(style: .continuous)
                        .fill(colorMejor.opacity(esOscuro ? 0.22 : 0.14))
                )
            } else if fila.esPeor {
                Text("Peor")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(colorPeligro)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(
                        Capsule(style: .continuous)
                            .fill(colorPeligro.opacity(esOscuro ? 0.22 : 0.14))
                    )
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(forma.fill(fondoFila))
        .overlay(forma.strokeBorder(bordeFila, lineWidth: 1))
    }

    private var pieBranding: some View {
        VStack(spacing: 14) {
            Rectangle()
                .fill(tema.linea.opacity(0.45))
                .frame(height: 1)

            HStack(spacing: 12) {
                LogoCuvoTimerSlot(estilo: .clasico(tema))

                VStack(alignment: .leading, spacing: 1) {
                    Text("Generado por")
                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(tema.texto.opacity(0.58))
                    Text("CuvoTimer")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(tema.texto)
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    Circle().fill(tema.acento).frame(width: 7, height: 7)
                    Circle().fill(acentoTerciario).frame(width: 7, height: 7)
                    Circle().fill(acentoSecundario).frame(width: 7, height: 7)
                }
            }
        }
    }
}

// MARK: - Diseño Retro (Claro y Oscuro)

private struct TarjetaPromedioRetro: View {
    let datos: DatosPromedioCompartido
    let categoria: String
    let esRecord: Bool
    let paleta: PaletaRetro

    private var colorBanner: Color {
        datos.esDNF ? paleta.coral : paleta.amarillo
    }

    private var fondoFilaNormal: Color {
        paleta.oscura ? Color(red: 0.08, green: 0.08, blue: 0.08) : paleta.fondo
    }

    var body: some View {
        ZStack {
            fondoHalftone

            let formaTarjeta = RoundedRectangle(cornerRadius: 20, style: .continuous)
            VStack(alignment: .leading, spacing: 18) {
                cabecera
                bannerHero
                bloqueLista
                pieTalon
            }
            .padding(20)
            .background(paleta.papel, in: formaTarjeta)
            .background {
                formaTarjeta.fill(paleta.sombra).offset(x: 5, y: 5)
            }
            .overlay {
                formaTarjeta.strokeBorder(paleta.linea, lineWidth: 2)
            }
            .padding(20)
        }
        .foregroundStyle(paleta.texto)
    }

    private var fondoHalftone: some View {
        ZStack {
            paleta.fondo

            Canvas { contexto, tamano in
                let paso: CGFloat = 14
                let radio: CGFloat = 1.4
                let color = paleta.linea.opacity(paleta.oscura ? 0.16 : 0.11)
                var fila = 0
                var y: CGFloat = paso * 0.5
                while y < tamano.height {
                    let desfase: CGFloat = fila.isMultiple(of: 2) ? 0 : paso * 0.5
                    var x: CGFloat = desfase
                    while x < tamano.width {
                        let rect = CGRect(x: x - radio, y: y - radio, width: radio * 2, height: radio * 2)
                        contexto.fill(Path(ellipseIn: rect), with: .color(color))
                        x += paso
                    }
                    fila += 1
                    y += paso
                }
            }
        }
    }

    private var cabecera: some View {
        HStack(spacing: 10) {
            let formaCategoria = RoundedRectangle(cornerRadius: 9, style: .continuous)
            HStack(spacing: 6) {
                IconoPuzzle(categoria: categoria, size: 16, multiplicadorTrazo: 1.35)
                Text(categoria)
                    .textCase(.uppercase)
                    .font(.system(size: 12, weight: .black, design: .monospaced))
            }
            .foregroundStyle(paleta.tinta)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(paleta.lavanda, in: formaCategoria)
            .background {
                formaCategoria.fill(paleta.sombra).offset(x: 2, y: 2)
            }
            .overlay {
                formaCategoria.strokeBorder(paleta.linea, lineWidth: 1.6)
            }

            Spacer(minLength: 8)

            Text(datos.fecha, format: .dateTime.day().month(.abbreviated).year().hour().minute())
                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(paleta.secundario)
                .lineLimit(1)
        }
    }

    private var bannerHero: some View {
        let formaBanner = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return VStack(spacing: 12) {
            HStack(spacing: 8) {
                Text(datos.tituloMetrica)
                    .textCase(.uppercase)
                    .font(.system(size: 12, weight: .black, design: .monospaced))
                    .foregroundStyle(paleta.tinta)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(paleta.papel, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(paleta.linea, lineWidth: 1.5)
                    }

                if esRecord {
                    let formaPB = RoundedRectangle(cornerRadius: 7, style: .continuous)
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10, weight: .black))
                        Text("PB")
                            .font(.system(size: 12, weight: .black, design: .monospaced))
                    }
                    .foregroundStyle(paleta.tinta)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(paleta.lima, in: formaPB)
                    .background {
                        formaPB.fill(paleta.sombra).offset(x: 2, y: 2)
                    }
                    .overlay {
                        formaPB.strokeBorder(paleta.linea, lineWidth: 1.5)
                    }
                    .rotationEffect(.degrees(-2))
                }

                Spacer(minLength: 0)
            }

            Text(datos.textoResultado)
                .font(.system(size: 64, weight: .black, design: .monospaced))
                .foregroundStyle(paleta.tinta)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.vertical, 4)
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(colorBanner, in: formaBanner)
        .background {
            formaBanner.fill(paleta.sombra).offset(x: 3.5, y: 3.5)
        }
        .overlay {
            formaBanner.strokeBorder(paleta.linea, lineWidth: 1.8)
        }
    }

    private var bloqueLista: some View {
        VStack(alignment: .leading, spacing: 10) {
            SelloRetro(texto: Text("Tiempos"), color: paleta.menta, destacado: true)
                .textCase(.uppercase)

            VStack(spacing: 8) {
                ForEach(datos.filas) { fila in
                    filaRetro(fila)
                }
            }
        }
    }

    private func filaRetro(_ fila: FilaPromedio) -> some View {
        let destacado = fila.esMejor || fila.esPeor
        let relleno: Color = if fila.esMejor {
            paleta.menta
        } else if fila.esPeor {
            paleta.coral
        } else {
            fondoFilaNormal
        }
        let colorContenido = destacado ? paleta.tinta : paleta.texto
        let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let formaIndice = RoundedRectangle(cornerRadius: 6, style: .continuous)

        return HStack(spacing: 10) {
            Text("\(fila.numero)")
                .font(.system(size: 12, weight: .black, design: .monospaced))
                .foregroundStyle(destacado ? paleta.tinta : paleta.texto)
                .frame(width: 24, height: 24)
                .background(destacado ? paleta.papel : paleta.papel, in: formaIndice)
                .overlay {
                    formaIndice.strokeBorder(paleta.linea, lineWidth: 1.3)
                }

            Text(fila.textoTiempo)
                .font(.system(size: 19, weight: .black, design: .monospaced))
                .foregroundStyle(colorContenido)
                .lineLimit(1)

            if fila.tieneMasDos {
                Text("+2")
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundStyle(paleta.tinta)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(paleta.naranja, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(paleta.linea, lineWidth: 1.2)
                    }
            }

            Spacer(minLength: 8)

            if fila.esMejor {
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 9.5, weight: .black))
                    Text("Mejor")
                        .textCase(.uppercase)
                        .font(.system(size: 10.5, weight: .black, design: .monospaced))
                }
                .foregroundStyle(paleta.tinta)
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .background(paleta.lima, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(paleta.linea, lineWidth: 1.3)
                }
            } else if fila.esPeor {
                Text("Peor")
                    .textCase(.uppercase)
                    .font(.system(size: 10.5, weight: .black, design: .monospaced))
                    .foregroundStyle(paleta.tinta)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(paleta.papel, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(paleta.linea, lineWidth: 1.3)
                    }
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .background(relleno, in: forma)
        .background {
            forma.fill(paleta.sombra).offset(x: 2, y: 2)
        }
        .overlay {
            forma.strokeBorder(paleta.linea, lineWidth: 1.6)
        }
    }

    private var pieTalon: some View {
        VStack(spacing: 14) {
            lineaPunteada

            HStack(spacing: 12) {
                LogoCuvoTimerSlot(estilo: .retro(paleta))

                VStack(alignment: .leading, spacing: 1) {
                    Text("Generado por")
                        .textCase(.uppercase)
                        .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                        .tracking(1)
                        .foregroundStyle(paleta.secundario)
                    Text("CuvoTimer")
                        .font(.system(size: 18, weight: .black, design: .default))
                        .tracking(-0.8)
                        .foregroundStyle(paleta.texto)
                }

                Spacer(minLength: 8)

                HStack(spacing: 5) {
                    registroColor(paleta.lima)
                    registroColor(paleta.amarillo)
                    registroColor(paleta.coral)
                }
            }
        }
    }

    private func registroColor(_ color: Color) -> some View {
        RoundedRectangle(cornerRadius: 3, style: .continuous)
            .fill(color)
            .frame(width: 11, height: 11)
            .overlay {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .strokeBorder(paleta.linea, lineWidth: 1.3)
            }
    }

    private var lineaPunteada: some View {
        Path { trazado in
            trazado.move(to: CGPoint(x: 0, y: 0.7))
            trazado.addLine(to: CGPoint(x: 420, y: 0.7))
        }
        .stroke(paleta.linea.opacity(0.65), style: StrokeStyle(lineWidth: 1.4, dash: [5, 4]))
        .frame(height: 1.4)
        .clipped()
    }
}

// MARK: - Generador de imagen HD

@MainActor
enum GeneradorImagenPromedio {
    static func renderizar(
        promedio: TipoPromedioEstadistico,
        tiempos: [Tiempo],
        categoria: String,
        esRecord: Bool,
        estilo: EstiloTarjetaCompartir,
        fuenteTimer: FuenteTimerAjuste = .predeterminado,
        locale: Locale
    ) -> UIImage? {
        let esquema: ColorScheme
        let tema: TemaApp
        let paleta: PaletaRetro

        switch estilo {
        case .clasico(let temaElegido):
            tema = temaElegido
            esquema = temaElegido.colorScheme
            paleta = PaletaRetro(oscura: esquema == .dark)
        case .retro(let paletaElegida):
            paleta = paletaElegida
            esquema = paletaElegida.oscura ? .dark : .light
            tema = esquema == .dark ? .oscuro : .claro
        case .horizonte(let paletaHorizonte):
            esquema = paletaHorizonte.oscura ? .dark : .light
            tema = esquema == .dark ? .oscuro : .claro
            paleta = PaletaRetro(oscura: esquema == .dark)
        case .plumon(let paletaPlumon):
            esquema = paletaPlumon.oscura ? .dark : .light
            tema = esquema == .dark ? .oscuro : .claro
            paleta = PaletaRetro(oscura: esquema == .dark)
        }

        let tarjeta = TarjetaCompartirPromedioView(
            promedio: promedio,
            tiempos: tiempos,
            categoria: categoria,
            esRecord: esRecord,
            estilo: estilo,
            fuenteTimer: fuenteTimer
        )
        .environment(\.locale, locale)
        .environment(\.colorScheme, esquema)
        .environment(\.temaApp, tema)
        .environment(\.retro, paleta)
        .environment(\.horizonte, {
            if case .horizonte(let h) = estilo { return h }
            return PaletaHorizonte(oscura: esquema == .dark)
        }())
        .environment(\.plumon, {
            if case .plumon(let p) = estilo { return p }
            return PaletaPlumon(oscura: esquema == .dark)
        }())

        let renderizador = ImageRenderer(content: tarjeta)
        renderizador.scale = 5.0
        renderizador.isOpaque = true
        if let cgImage = renderizador.cgImage {
            return UIImage(cgImage: cgImage, scale: 1.0, orientation: .up)
        }
        return renderizador.uiImage
    }
}
