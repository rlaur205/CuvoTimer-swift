import SwiftUI
import UIKit
import LinkPresentation

// MARK: - Estilo y datos compartidos

enum EstiloTarjetaCompartir {
    case clasico(TemaApp)
    case retro(PaletaRetro)
    case horizonte(PaletaHorizonte)
    case plumon(PaletaPlumon)
}

private struct DatosTiempoCompartido {
    let textoPrincipal: String
    let etiquetaPenalizacion: String?
    let tiempoBase: String?
    let esDNF: Bool
    let esMasDos: Bool
    let tamanoFuenteScramble: CGFloat

    init(tiempo: Tiempo) {
        switch tiempo.penalizacion {
        case .ninguna:
            self.textoPrincipal = String(formatoTiempo(tiempo.tiempo).dropLast())
            self.etiquetaPenalizacion = nil
            self.tiempoBase = nil
            self.esDNF = false
            self.esMasDos = false
        case .masDos:
            self.textoPrincipal = String(formatoTiempo(tiempo.tiempo + 2).dropLast())
            self.etiquetaPenalizacion = "+2"
            self.tiempoBase = String(formatoTiempo(tiempo.tiempo).dropLast())
            self.esDNF = false
            self.esMasDos = true
        case .dnf:
            self.textoPrincipal = "DNF"
            self.etiquetaPenalizacion = "DNF"
            self.tiempoBase = tiempo.esDNFDeInspeccion ? nil : String(formatoTiempo(tiempo.tiempo).dropLast())
            self.esDNF = true
            self.esMasDos = false
        }

        let longitud = tiempo.scramble.count
        if longitud <= 70 {
            self.tamanoFuenteScramble = 14.5
        } else if longitud <= 150 {
            self.tamanoFuenteScramble = 12.8
        } else {
            self.tamanoFuenteScramble = 11.2
        }
    }
}

// MARK: - Espacio reservado para el logo

struct LogoCuvoTimerSlot: View {
    let estilo: EstiloTarjetaCompartir
    var tamano: CGFloat = 36

    // TODO: Reemplazar con el logo oficial de CuvoTimer cuando esté disponible (p. ej. Image("LogoCuvoTimer")).
    var body: some View {
        switch estilo {
        case .clasico(let tema):
            let esOscuro = tema.colorScheme == .dark
            let forma = RoundedRectangle(cornerRadius: 10, style: .continuous)
            ZStack {
                forma.fill(tema.acento.opacity(esOscuro ? 0.16 : 0.12))
                forma.strokeBorder(tema.acento.opacity(0.42), lineWidth: 1.2)
                emblemaCubo(color: tema.acento, lado: tamano * 0.56)
            }
            .frame(width: tamano, height: tamano)

        case .retro(let paleta):
            let forma = RoundedRectangle(cornerRadius: 9, style: .continuous)
            ZStack {
                forma.fill(paleta.sombra).offset(x: 2, y: 2)
                forma.fill(paleta.lima)
                forma.strokeBorder(paleta.linea, lineWidth: 1.6)
                emblemaCubo(color: paleta.tinta, lado: tamano * 0.54)
            }
            .frame(width: tamano, height: tamano)

        case .horizonte(let paleta):
            let forma = RoundedRectangle(cornerRadius: 11, style: .continuous)
            ZStack {
                forma.fill(paleta.acento.opacity(paleta.oscura ? 0.22 : 0.14))
                forma.strokeBorder(paleta.acento.opacity(0.45), lineWidth: 1.2)
                emblemaCubo(color: paleta.acento, lado: tamano * 0.54)
            }
            .frame(width: tamano, height: tamano)

        case .plumon(let paleta):
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(paleta.fondo)
                PlumonCajaForma(semilla: 641, grosor: 2.2, radio: 10, irregularidad: 1.0)
                    .fill(paleta.tinta)
                emblemaCubo(color: paleta.azul, lado: tamano * 0.50)
            }
            .frame(width: tamano, height: tamano)
        }
    }

    private func emblemaCubo(color: Color, lado: CGFloat) -> some View {
        let paso = lado / 3
        let separacion = max(1.4, lado * 0.1)
        let celda = paso - separacion
        return VStack(spacing: separacion) {
            ForEach(0..<3, id: \.self) { fila in
                HStack(spacing: separacion) {
                    ForEach(0..<3, id: \.self) { columna in
                        let opacidad = (fila == 1 && columna == 1) ? 0.45 : 1.0
                        RoundedRectangle(cornerRadius: max(1.2, celda * 0.25), style: .continuous)
                            .fill(color.opacity(opacidad))
                            .frame(width: celda, height: celda)
                    }
                }
            }
        }
    }
}

// MARK: - Firma de la resolución individual

let fechaTarjetaIndividual: Date.FormatStyle = .dateTime.day().month(.abbreviated).year().hour().minute()

struct FirmaTarjetaIndividual: View {
    let edicion: String
    let tinta: Color
    let secundario: Color
    let acento: Color
    var fondoSello: Color? = nil
    var tintaSello: Color? = nil
    var fuente: Font = .system(size: 16, weight: .bold, design: .rounded)
    var etiqueta: Font = .system(size: 10, weight: .semibold, design: .rounded)
    var forma: AnyShape = AnyShape(RoundedRectangle(cornerRadius: 7))
    var tamanoLogo: CGFloat = 34
    var sombra: Color? = nil

    var body: some View {
        HStack(spacing: 10) {
            Image("LogoCuvoTarjeta")
                .resizable()
                .interpolation(.high)
                .frame(width: tamanoLogo, height: tamanoLogo)
                .clipShape(RoundedRectangle(cornerRadius: 9))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("Generado por").font(etiqueta).foregroundStyle(secundario)
                Text(verbatim: "CuvoTimer").font(fuente).foregroundStyle(tinta)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            Spacer(minLength: 8)
            Text(verbatim: edicion)
                .font(etiqueta)
                .foregroundStyle(tintaSello ?? acento)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .frame(height: 22)
                .background {
                    if let sombra { forma.fill(sombra).offset(x: 2, y: 2) }
                    forma.fill(fondoSello ?? acento.opacity(0.12))
                }
                .overlay { forma.stroke(acento.opacity(0.7), lineWidth: 1) }
                .fixedSize()
        }
    }
}

// MARK: - Vista principal de la tarjeta

struct TarjetaCompartirTiempoView: View {
    let tiempo: Tiempo
    let categoria: String
    let diagrama: UIImage?
    let estilo: EstiloTarjetaCompartir
    var fuenteTimer: FuenteTimerAjuste = .predeterminado

    private var datos: DatosTiempoCompartido {
        DatosTiempoCompartido(tiempo: tiempo)
    }

    private var diagramaConColor: UIImage? {
        diagrama.flatMap { ImagenDiagramaCompartido($0)?.imagen(opacidad: 230) }
    }

    var body: some View {
        Group {
            switch estilo {
            case .clasico(let tema) where tema.esPlano:
                let p = tema.paletaPlano
                TarjetaCompartirPlano(categoria: categoria, fecha: tiempo.fecha, valor: datos.textoPrincipal,
                                      paleta: p, fuente: fuenteTimer, sello: datos.etiquetaPenalizacion,
                                      extra: datos.tiempoBase,
                                      colorValor: tiempo.penalizacion == .dnf ? colorPlano(0xFF8F9B) : tiempo.penalizacion == .masDos ? colorPlano(0xFFD875) : .white) {
                    if !tiempo.scramble.isEmpty {
                        VStack(spacing: 11) {
                            CotaCompartirPlano(titulo: "Scramble", paleta: p)
                            if let diagramaConColor {
                                Image(uiImage: diagramaConColor).resizable().scaledToFit().frame(width: 216, height: 150)
                            }
                            Text(tiempo.scramble).font(TerminalFuente.media.font(datos.tamanoFuenteScramble))
                                .fixedSize(horizontal: false, vertical: true)
                                .lineLimit(14).frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 8)
                        }
                    }
                }
            case .clasico(let tema) where tema.esTicket:
                let paleta = tema.paletaTicket
                TarjetaCompartirTicket(categoria: categoria, fecha: tiempo.fecha, valor: datos.textoPrincipal,
                                       paleta: paleta, tinta: tintaPenalizacionTicket(tiempo.penalizacion),
                                       sello: datos.etiquetaPenalizacion, extra: datos.tiempoBase, fuente: fuenteTimer) {
                    if !tiempo.scramble.isEmpty {
                        VStack(alignment: .leading, spacing: 9) {
                            Text("Scramble").textCase(.uppercase).font(FuenteTicket.titulo(12)).foregroundStyle(paleta.tinta(.indigo))
                            if let diagramaConColor {
                                Image(uiImage: diagramaConColor).resizable().scaledToFit()
                                    .frame(width: 216, height: 152).frame(maxWidth: .infinity)
                            }
                            Text(tiempo.scramble).font(TerminalFuente.media.font(datos.tamanoFuenteScramble))
                                .fixedSize(horizontal: false, vertical: true)
                                .lineLimit(14).frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 8)
                        }
                        .padding(.vertical, 8)
                    }
                }
            case .clasico(let tema) where tema.esArcade:
                let paleta = tema.paletaArcade
                TarjetaCompartirArcade(categoria: categoria, fecha: tiempo.fecha, valor: datos.textoPrincipal,
                                       paleta: paleta, tintaResultado: tintaPenalizacionArcade(tiempo.penalizacion),
                                       sello: datos.etiquetaPenalizacion, datoSello: datos.tiempoBase, fuente: fuenteTimer) {
                    if !tiempo.scramble.isEmpty {
                        PanelPNGArcade(titulo: "Scramble", paleta: paleta) {
                            VStack(spacing: 8) {
                                if let diagramaConColor {
                                    Image(uiImage: diagramaConColor).resizable().scaledToFit()
                                        .frame(width: 220, height: 154).padding(.top, 10)
                                    paleta.borde.opacity(0.45).frame(height: 1)
                                }
                                Text(tiempo.scramble).font(TerminalFuente.media.font(datos.tamanoFuenteScramble))
                                    .lineLimit(14).frame(maxWidth: .infinity, alignment: .leading).padding(14)
                            }
                        }
                    }
                }
            case .clasico(let tema) where tema.esDiario:
                let paleta = tema.paletaDiario
                TarjetaCompartirDiario(
                    categoria: categoria, fecha: tiempo.fecha, valor: datos.textoPrincipal, paleta: paleta,
                    tintaResultado: tintaPenalizacionDiario(tiempo.penalizacion), sello: datos.etiquetaPenalizacion,
                    datoSello: datos.tiempoBase, fuenteTimer: fuenteTimer
                ) {
                    if !tiempo.scramble.isEmpty {
                        PanelTarjetaDiario(titulo: "Scramble", paleta: paleta, cuaderno: true) {
                            VStack(spacing: 8) {
                                if let diagramaConColor {
                                    Image(uiImage: diagramaConColor).resizable().scaledToFit()
                                        .frame(width: 220, height: 154).padding(.top, 10)
                                    paleta.regla.frame(height: 1)
                                }
                                Text(paleta.mezcla(tiempo.scramble))
                                    .font(TerminalFuente.media.font(datos.tamanoFuenteScramble))
                                    .lineLimit(14)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(14)
                            }
                        }
                    }
                }
            case .clasico(let tema) where tema.esTerminal:
                let paleta = tema.paletaTerminal
                TarjetaCompartirTerminal(
                    categoria: categoria, fecha: tiempo.fecha, valor: datos.textoPrincipal, paleta: paleta,
                    acentoResultado: datos.esDNF ? paleta.rojo : datos.esMasDos ? paleta.oro : nil,
                    sello: datos.etiquetaPenalizacion, datoSello: datos.tiempoBase, fuenteTimer: fuenteTimer
                ) {
                    ScrambleTarjetaTerminal(mezcla: tiempo.scramble, categoria: categoria, diagrama: diagramaConColor,
                                           tamano: datos.tamanoFuenteScramble, paleta: paleta)
                }
            case .clasico(let tema):
                TarjetaCompartirClasica(
                    tiempo: tiempo,
                    datos: datos,
                    categoria: categoria,
                    diagrama: diagramaConColor,
                    tema: tema,
                    fuenteTimer: fuenteTimer
                )
            case .retro(let paleta):
                TarjetaCompartirRetro(
                    tiempo: tiempo,
                    datos: datos,
                    categoria: categoria,
                    diagrama: diagramaConColor,
                    paleta: paleta
                )
            case .horizonte(let paleta):
                TarjetaHorizonte(
                    categoria: categoria, fecha: tiempo.fecha, valor: datos.textoPrincipal,
                    metrica: nil, esRecord: false, dnf: datos.esDNF,
                    penalizacion: datos.etiquetaPenalizacion, tiempoBase: datos.tiempoBase,
                    detalle: .scramble(
                        texto: tiempo.scramble,
                        imagen: diagrama.flatMap { ImagenDiagramaCompartido($0)?.imagen(opacidad: paleta.oscura ? 232 : 244) },
                        tamano: datos.tamanoFuenteScramble
                    ),
                    paleta: paleta, fuenteTimer: fuenteTimer
                )
            case .plumon(let paleta):
                TarjetaPlumon(
                    categoria: categoria, fecha: tiempo.fecha, valor: datos.textoPrincipal,
                    metrica: nil, esRecord: false, dnf: datos.esDNF,
                    penalizacion: datos.etiquetaPenalizacion, tiempoBase: datos.tiempoBase,
                    detalle: .scramble(
                        tiempo.scramble,
                        DiagramaTarjetaPlumon(scramble: tiempo.scramble, categoria: categoria)
                            ?? diagrama.flatMap { DiagramaTarjetaPlumon($0, categoria: categoria, nocturno: paleta.oscura) },
                        datos.tamanoFuenteScramble
                    ),
                    paleta: paleta, fuenteTimer: fuenteTimer
                )
            }
        }
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Diseño Clásico (27 temas)

private struct TarjetaCompartirClasica: View {
    let tiempo: Tiempo
    let datos: DatosTiempoCompartido
    let categoria: String
    let diagrama: UIImage?
    let tema: TemaApp
    let fuenteTimer: FuenteTimerAjuste

    private var esOscuro: Bool { tema.colorScheme == .dark }
    private var acentoSecundario: Color { tema.estilo(.records).acento }
    private var acentoTerciario: Color { tema.estilo(.promedios).acento }
    private var colorPeligro: Color { EstiloVisual.peligro }
    private var colorAdvertencia: Color { Color(red: 0.94, green: 0.62, blue: 0.14) }

    var body: some View {
        ZStack {
            fondoAtmosferico

            VStack(spacing: 20) {
                cabecera
                bloqueTiempo
                if !tiempo.scramble.isEmpty {
                    bloqueScramble
                }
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

            Text(tiempo.fecha, format: .dateTime.day().month(.abbreviated).year().hour().minute())
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(tema.texto.opacity(0.62))
                .lineLimit(1)
        }
    }

    private var bloqueTiempo: some View {
        let colorPrincipal = datos.esDNF ? colorPeligro : (esOscuro ? Color.white : tema.texto)

        return VStack(spacing: 10) {
            Capsule(style: .continuous)
                .fill(tema.acento.opacity(0.65))
                .frame(width: 36, height: 3.5)

            tiempoHeroText(color: colorPrincipal)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.vertical, 2)
                .frame(maxWidth: .infinity)

            if let etiqueta = datos.etiquetaPenalizacion {
                let colorBadge = datos.esDNF ? colorPeligro : colorAdvertencia
                HStack(spacing: 6) {
                    Text(etiqueta)
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(colorBadge)

                    if let base = datos.tiempoBase {
                        Text("(\(base))")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundStyle(tema.texto.opacity(0.72))
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(
                    Capsule(style: .continuous)
                        .fill(colorBadge.opacity(esOscuro ? 0.18 : 0.12))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(colorBadge.opacity(0.45), lineWidth: 1)
                )
            }
        }
    }

    @ViewBuilder
    private func tiempoHeroText(color: Color) -> some View {
        if fuenteTimer.esPredeterminado {
            Text(datos.textoPrincipal)
                .font(.system(size: 76, weight: .heavy, design: .default))
                .tracking(-2.0)
                .monospacedDigit()
                .foregroundStyle(color)
        } else {
            Text(datos.textoPrincipal)
                .font(fuenteTimer.font(tamano: 76, pesoPredeterminado: .bold))
                .monospacedDigit()
                .foregroundStyle(color)
        }
    }

    private var bloqueScramble: some View {
        let forma = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return VStack(spacing: 0) {
            if let diagrama {
                Image(uiImage: diagrama)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(maxHeight: 185)
                    .padding(18)
                    .frame(maxWidth: .infinity)

                Rectangle()
                    .fill(tema.linea.opacity(0.45))
                    .frame(height: 1)
            }

            VStack(alignment: .leading, spacing: 7) {
                Text("Scramble")
                    .textCase(.uppercase)
                    .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(tema.acento)

                Text(tiempo.scramble)
                    .font(.system(size: datos.tamanoFuenteScramble, weight: .medium, design: .monospaced))
                    .lineSpacing(4)
                    .foregroundStyle(tema.texto.opacity(0.92))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
        }
        .background(forma.fill(tema.fondo.opacity(esOscuro ? 0.50 : 0.65)))
        .overlay(forma.strokeBorder(tema.linea.opacity(0.5), lineWidth: 1))
    }

    private var pieBranding: some View {
        VStack(spacing: 14) {
            Rectangle()
                .fill(tema.linea.opacity(0.45))
                .frame(height: 1)

            FirmaTarjetaIndividual(edicion: "Clasic Edition", tinta: tema.texto,
                                    secundario: tema.texto.opacity(0.70), acento: tema.texto,
                                    fondoSello: tema.acento.opacity(0.16),
                                    forma: AnyShape(Capsule()), tamanoLogo: 36)
        }
    }
}

// MARK: - Diseño Retro (Claro y Oscuro)

private struct TarjetaCompartirRetro: View {
    let tiempo: Tiempo
    let datos: DatosTiempoCompartido
    let categoria: String
    let diagrama: UIImage?
    let paleta: PaletaRetro

    private var colorBanner: Color {
        if datos.esDNF { return paleta.coral }
        if datos.esMasDos { return paleta.naranja }
        return paleta.amarillo
    }

    private var fondoCajaScramble: Color {
        paleta.oscura ? Color(red: 0.06, green: 0.06, blue: 0.06) : paleta.fondo
    }

    var body: some View {
        ZStack {
            fondoHalftone

            let formaTarjeta = RoundedRectangle(cornerRadius: 20, style: .continuous)
            VStack(alignment: .leading, spacing: 18) {
                cabecera
                bannerTiempo
                if !tiempo.scramble.isEmpty {
                    bloqueScramble
                }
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

            Text(tiempo.fecha, format: .dateTime.day().month(.abbreviated).year().hour().minute())
                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(paleta.secundario)
                .lineLimit(1)
        }
    }

    private var bannerTiempo: some View {
        let formaBanner = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return VStack(spacing: 8) {
            Text(datos.textoPrincipal)
                .font(.system(size: 62, weight: .black, design: .monospaced))
                .foregroundStyle(paleta.tinta)
                .lineLimit(1)
                .minimumScaleFactor(0.5)

            if let etiqueta = datos.etiquetaPenalizacion {
                let formaSello = RoundedRectangle(cornerRadius: 7, style: .continuous)
                let rellenoSello = paleta.oscura ? paleta.lima : paleta.papel
                HStack(spacing: 6) {
                    Text(etiqueta)
                        .font(.system(size: 12, weight: .black, design: .monospaced))
                    if let base = datos.tiempoBase {
                        Text("(\(base))")
                            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                    }
                }
                .foregroundStyle(paleta.tinta)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(rellenoSello, in: formaSello)
                .background {
                    formaSello.fill(paleta.sombra).offset(x: 2, y: 2)
                }
                .overlay {
                    formaSello.strokeBorder(paleta.linea, lineWidth: 1.6)
                }
                .rotationEffect(.degrees(-2))
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity)
        .background(colorBanner, in: formaBanner)
        .background {
            formaBanner.fill(paleta.sombra).offset(x: 3.5, y: 3.5)
        }
        .overlay {
            formaBanner.strokeBorder(paleta.linea, lineWidth: 1.8)
        }
    }

    private var bloqueScramble: some View {
        let formaCaja = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return VStack(alignment: .leading, spacing: 10) {
            SelloRetro(texto: Text("SCRAMBLE"), color: paleta.menta, destacado: true)

            VStack(spacing: 0) {
                if let diagrama {
                    Image(uiImage: diagrama)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(maxHeight: 175)
                        .padding(14)
                        .frame(maxWidth: .infinity)

                    lineaPunteada
                }

                Text(tiempo.scramble)
                    .font(.system(size: datos.tamanoFuenteScramble, weight: .medium, design: .monospaced))
                    .lineSpacing(4)
                    .foregroundStyle(paleta.texto)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(14)
            }
            .background(fondoCajaScramble, in: formaCaja)
            .overlay {
                formaCaja.strokeBorder(paleta.linea, lineWidth: 1.6)
            }
        }
    }

    private var pieTalon: some View {
        VStack(spacing: 14) {
            lineaPunteada

            FirmaTarjetaIndividual(edicion: "Retro Edition", tinta: paleta.texto,
                                    secundario: paleta.secundario, acento: paleta.linea,
                                    fondoSello: paleta.lima, tintaSello: paleta.tinta,
                                    fuente: .system(size: 18, weight: .black),
                                    etiqueta: .system(size: 10, weight: .heavy, design: .monospaced),
                                    forma: AnyShape(RoundedRectangle(cornerRadius: 5)),
                                    tamanoLogo: 36, sombra: paleta.sombra)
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

// MARK: - Generador de imagen HD y presentador nativo

@MainActor
enum GeneradorImagenTiempo {
    static func renderizar(
        tiempo: Tiempo,
        categoria: String,
        diagrama: UIImage?,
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

        let tarjeta = TarjetaCompartirTiempoView(
            tiempo: tiempo,
            categoria: categoria,
            diagrama: diagrama,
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

@MainActor
enum PresentadorCompartir {
    static func compartir(imagen: UIImage, titulo: String, comoPNG: Bool = false) {
        if comoPNG {
            guard let datos = imagen.pngData() else { return }
            let archivo = FileManager.default.temporaryDirectory
                .appendingPathComponent("CuvoTimer-\(UUID().uuidString).png")
            do {
                try datos.write(to: archivo, options: .atomic)
            } catch {
                return
            }
            let elemento = ElementoImagenCompartida(imagen: imagen, titulo: titulo, archivo: archivo)
            presentar(elementos: [elemento]) { try? FileManager.default.removeItem(at: archivo) }
        } else {
            let elemento = ElementoImagenCompartida(imagen: imagen, titulo: titulo)
            presentar(elementos: [elemento])
        }
    }

    static func compartir(texto: String, titulo: String? = nil) {
        presentar(elementos: [texto])
    }

    private static func presentar(elementos: [Any], alCerrar: (() -> Void)? = nil) {
        guard let origen = controladorSuperior() else {
            alCerrar?()
            return
        }

        let actividad = UIActivityViewController(activityItems: elementos, applicationActivities: nil)
        actividad.completionWithItemsHandler = { _, _, _, _ in alCerrar?() }

        if let popover = actividad.popoverPresentationController {
            popover.sourceView = origen.view
            popover.sourceRect = CGRect(
                x: origen.view.bounds.midX,
                y: origen.view.bounds.midY,
                width: 0,
                height: 0
            )
            popover.permittedArrowDirections = []
        }

        origen.present(actividad, animated: true)
    }

    private static func controladorSuperior() -> UIViewController? {
        let escenas = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let ventana = escenas
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) ?? escenas.flatMap(\.windows).first

        var actual = ventana?.rootViewController
        while let presentado = actual?.presentedViewController {
            actual = presentado
        }
        return actual
    }
}

private final class ElementoImagenCompartida: NSObject, UIActivityItemSource {
    private let imagen: UIImage
    private let titulo: String
    private let archivo: URL?

    init(imagen: UIImage, titulo: String, archivo: URL? = nil) {
        self.imagen = imagen
        self.titulo = titulo
        self.archivo = archivo
    }

    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any {
        (archivo as Any?) ?? imagen
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        itemForActivityType activityType: UIActivity.ActivityType?
    ) -> Any? {
        (archivo as Any?) ?? imagen
    }

    func activityViewControllerLinkMetadata(_ activityViewController: UIActivityViewController) -> LPLinkMetadata? {
        let metadatos = LPLinkMetadata()
        metadatos.title = titulo
        metadatos.imageProvider = NSItemProvider(object: imagen)
        return metadatos
    }
}
