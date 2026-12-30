import SwiftUI

// MARK: - Filas

struct AjustesToggleFila: View {
    let titulo: LocalizedStringKey
    var subtitulo: LocalizedStringKey? = nil
    @Binding var estaActivo: Bool

    @Environment(\.temaApp) private var temaApp

    var body: some View {
        Toggle(isOn: $estaActivo) {
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo)
                if let subtitulo {
                    Text(subtitulo)
                        .font(.footnote)
                        .foregroundStyle(temaApp.texto.opacity(0.65))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .tint(temaApp.acento)
    }
}

struct AjustesFilaValor: View {
    let titulo: LocalizedStringKey
    let valor: LocalizedStringKey
    var bloqueada = false
    var muestraIndicador = false

    @Environment(\.temaApp) private var temaApp

    var body: some View {
        HStack(spacing: 6) {
            Text(titulo)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
            Spacer(minLength: 6)
            Text(valor)
                .foregroundStyle(temaApp.texto.opacity(0.65))
                .lineLimit(1)
                .minimumScaleFactor(0.76)
                .multilineTextAlignment(.trailing)
                .sustituirContenido(alCambiar: valor)
            if bloqueada {
                Image(systemName: "lock.fill")
                    .font(.caption2)
                    .foregroundStyle(temaApp.texto.opacity(0.4))
                    .accessibilityHidden(true)
            }
            if muestraIndicador {
                if temaApp.esTerminal {
                    GlifoTerminal(sistema: "chevron.right", tamano: 16).foregroundStyle(temaApp.paletaTerminal.secundario)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(temaApp.texto.opacity(0.35))
                        .accessibilityHidden(true)
                }
            }
        }
        .opacity(bloqueada ? 0.5 : 1)
        .animarMovimiento(.seleccion, valor: bloqueada)
        .accessibilityElement(children: .combine)
        .accessibilityValue(bloqueada ? Text("\(Text(valor)). Bloqueado por Tema del sistema") : Text(valor))
    }
}

// MARK: - Tarjeta de tema

struct AjustesTarjetaTema: View {
    let tema: TemaApp?
    let seleccionado: Bool
    var etiqueta: LocalizedStringKey? = nil
    let accion: () -> Void

    @Environment(\.temaApp) private var temaApp

    var body: some View {
        let nombre = etiqueta ?? tema.map { LocalizedStringKey($0.nombre) } ?? "Sistema"
        Button(action: accion) {
            VStack(spacing: 8) {
                superficieMiniatura
                    .padding(.horizontal, 4)
                Text(nombre)
                    .font(seleccionado ? .footnote.bold() : .caption2)
                    .foregroundStyle(seleccionado ? (temaApp.colorScheme == .dark ? Color.white : Color.black) : temaApp.texto.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tema \(Text(nombre))")
        .accessibilityValue(seleccionado ? "Seleccionado" : "No seleccionado")
        .accessibilityHint("Selecciona este tema para la app")
        .accessibilityAddTraits(.isButton)
        .accessibilityAddTraits(seleccionado ? .isSelected : AccessibilityTraits())
        .accessibilityIdentifier("tema-" + (etiqueta == nil ? tema?.rawValue ?? "sistema" : "principal"))
    }

    private var superficieMiniatura: some View {
        Group {
            if let tema {
                miniatura(tema)
            } else {
                miniatura(.claro)
                    .overlay {
                        miniatura(.oscuro)
                            .mask { MitadDiagonalTema() }
                    }
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if seleccionado {
                Image(systemName: "checkmark")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(temaApp.colorScheme == .dark ? Color.black : Color.white)
                    .frame(width: 16, height: 16)
                    .background(temaApp.estilo(.resumen).acento, in: Circle())
                    .padding(4)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityHidden(true)
    }

    private func miniatura(_ tema: TemaApp) -> some View {
        let colores = tema.coloresMiniatura
        return RoundedRectangle(cornerRadius: 9, style: .continuous)
            .fill(colores.fondo)
            .frame(height: 66)
            .overlay {
                VStack(alignment: .leading, spacing: 4) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(colores.superficie)
                        .frame(height: 42)
                        .overlay(alignment: .topLeading) {
                            VStack(alignment: .leading, spacing: 3) {
                                Capsule().fill(tema.estilo(.resumen).acento).frame(height: 3)
                                Capsule().fill(tema.estilo(.promedios).acento).frame(height: 3)
                                Capsule().fill(tema.estilo(.records).acento).frame(height: 3).padding(.trailing, 8)
                            }
                            .padding(6)
                        }

                    Capsule().fill(tema.linea).frame(height: 4).padding(.horizontal, 4)
                    Capsule().fill(tema.linea).frame(height: 4).padding(.horizontal, 4)
                }
                .padding(.horizontal, 7)
            }
    }
}

private struct MitadDiagonalTema: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX + rect.width * 0.57, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.43, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

// MARK: - Vistas previas

struct AjustesVistaPreviaScramble: View {
    let tamano: TamanoScramble
    var fuente: FuenteScrambleAjuste = .predeterminado
    @Environment(\.temaApp) private var temaApp
    private var movimiento = Movimiento()

    var body: some View {
        let ejemplo = "R U2 F' D L2 B R' U"
        let tamanoFuente = tamano.tamanoFuenteAjustado(para: "3x3")
        let textoScramble: Text = if temaApp.esTerminal {
            Text(temaApp.paletaTerminal.mezcla(ejemplo))
                .font(fuente.esPredeterminado ? TerminalFuente.negrita.font(tamanoFuente)
                      : fuente.font(tamano: tamanoFuente))
        } else if temaApp.esTicket {
            Text(temaApp.paletaTicket.mezcla(ejemplo))
                .font(fuente.font(tamano: tamanoFuente, pesoPredeterminado: .bold))
        } else if temaApp.esPlano {
            Text(temaApp.paletaPlano.mezcla(ejemplo))
                .font(fuente.font(tamano: tamanoFuente, pesoPredeterminado: .bold))
        } else if temaApp.esArcade {
            Text(temaApp.paletaArcade.mezcla(ejemplo))
                .font(fuente.font(tamano: tamanoFuente, pesoPredeterminado: .bold))
        } else if temaApp.esDiario {
            Text(temaApp.paletaDiario.mezcla(ejemplo))
                .font(fuente.font(tamano: tamanoFuente, pesoPredeterminado: .bold))
        } else {
            Text("R U2 F′ D L2 B R′ U")
                .font(fuente.font(tamano: tamanoFuente, pesoPredeterminado: .medium))
        }

        let base = textoScramble
            .monospacedDigit()
            .foregroundStyle(temaApp.texto)
            .minimumScaleFactor(0.6)
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 12)
            .padding(.vertical, temaApp.esTicket ? 15 : 12)

        Group {
            if temaApp.esTerminal {
                base.background {
                    Rectangle().fill(temaApp.fondo)
                        .overlay { Rectangle().strokeBorder(temaApp.linea, lineWidth: 1) }
                }
            } else if temaApp.esTicket {
                let p = temaApp.paletaTicket
                base.marcoTicket(p, corte: .recibo(doble: true), fondo: p.talon, borde: p.borde, mordida: 5)
            } else if temaApp.esPlano {
                let p = temaApp.paletaPlano
                base.marcoPlano(p, fondo: p.profunda)
            } else if temaApp.esArcade {
                let p = temaApp.paletaArcade
                base.marcoArcade(p, fondo: p.profunda, borde: p.borde, paso: 3.5, doble: false, escalones: true, grosor: 1.8)
            } else if temaApp.esDiario {
                let p = temaApp.paletaDiario
                base.background(p.fondo, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(p.borde.opacity(0.65), lineWidth: 1.2)
                    }
            } else {
                base.background(temaApp.fondo.opacity(0.7), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(temaApp.linea.opacity(0.45), lineWidth: 0.8)
                    }
            }
        }
            .animation(movimiento.animacion(.seleccion, alternativa: .easeInOut(duration: 0.2)), value: tamano)
            .animation(movimiento.animacion(.contenido, alternativa: .easeInOut(duration: 0.2)), value: fuente)
            .accessibilityLabel("Vista previa del scramble: R U2 F prima D L2 B R prima U")
            .accessibilityIdentifier("preview-scramble")
    }
}

struct AjustesVistaPreviaTimer: View {
    let tamano: Double
    var fuente: FuenteTimerAjuste = .predeterminado
    @Environment(\.temaApp) private var temaApp
    private var movimiento = Movimiento()

    private var fuenteTimer: Font {
        let base = CGFloat(tamano)
        if fuente.esPredeterminado {
            if temaApp.esArcade { return FuenteArcade.pixel(base * 0.92) }
            if temaApp.esTicket { return FuenteTicket.titulo(base) }
            if temaApp.esPlano { return FuentePlano.titulo(base) }
            if temaApp.esDiario { return .system(size: base, weight: .bold, design: .serif) }
            if temaApp.esTerminal { return TerminalFuente.negrita.font(base) }
        }
        return fuente.font(tamano: base, pesoPredeterminado: .semibold)
    }

    var body: some View {
        let texto = Text(AjustesInicioCronometro.ejemploTemporizador)
            .font(fuenteTimer)
            .monospacedDigit()
            .foregroundStyle(temaApp.texto)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .frame(maxWidth: .infinity)
            .padding(.vertical, temaApp.esTicket ? 12 : 10)
            .padding(.horizontal, 10)

        Group {
            if temaApp.esTerminal {
                texto.background {
                    Rectangle().fill(temaApp.fondo)
                        .overlay { Rectangle().strokeBorder(temaApp.linea, lineWidth: 1) }
                }
            } else if temaApp.esTicket {
                let p = temaApp.paletaTicket
                texto.marcoTicket(p, corte: .recibo(doble: true), fondo: p.talon, borde: p.borde, mordida: 5)
            } else if temaApp.esPlano {
                let p = temaApp.paletaPlano
                texto.marcoPlano(p, fondo: p.profunda)
            } else if temaApp.esArcade {
                let p = temaApp.paletaArcade
                texto.marcoArcade(p, fondo: p.profunda, borde: p.borde, paso: 3.5, doble: false, escalones: true, grosor: 1.8)
            } else if temaApp.esDiario {
                let p = temaApp.paletaDiario
                texto.background(p.fondo, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(p.borde.opacity(0.65), lineWidth: 1.2)
                    }
            } else {
                texto.background(temaApp.fondo.opacity(0.7), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(temaApp.linea.opacity(0.45), lineWidth: 0.8)
                    }
            }
        }
        .animation(movimiento.animacion(.seleccion, alternativa: .easeInOut(duration: 0.2)), value: tamano)
        .animation(movimiento.animacion(.contenido, alternativa: .easeInOut(duration: 0.2)), value: fuente)
        .accessibilityLabel("Vista previa del temporizador")
        .accessibilityValue(AjustesInicioCronometro.ejemploTemporizador)
        .accessibilityIdentifier("preview-timer")
    }
}

// MARK: - Aviso honesto de función futura

extension View {
    func mostrarAviso(_ aviso: Binding<AjustesAviso?>) -> some View {
        alert(
            aviso.wrappedValue?.titulo ?? "",
            isPresented: Binding(
                get: { aviso.wrappedValue != nil },
                set: { if !$0 { aviso.wrappedValue = nil } }
            ),
            presenting: aviso.wrappedValue
        ) { _ in
            Button("Entendido", role: .cancel) { }
        } message: { aviso in
            Text(aviso.mensaje)
        }
    }
}

struct AjustesDeslizador: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    var colorActivo: Color? = nil
    var colorInactivo: Color? = nil
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitado

    private var acentoBarra: Color {
        if let colorActivo { return colorActivo }
        if tema.esTerminal { return tema.paletaTerminal.azul }
        if tema.esDiario { return tema.paletaDiario.acento(.bermellon) }
        if tema.esArcade { return tema.paletaArcade.tinta(.amarillo) }
        if tema.esTicket { return tema.paletaTicket.tinta(.coral) }
        if tema.esPlano { return tema.paletaPlano.cian }
        return tema.acento
    }

    private var pistaInactiva: Color {
        if let colorInactivo { return colorInactivo }
        if tema.esTerminal { return acentoBarra.opacity(0.18) }
        if tema.esTicket { return tema.paletaTicket.borde.opacity(0.28) }
        if tema.esArcade { return tema.paletaArcade.borde.opacity(0.24) }
        if tema.esPlano { return tema.paletaPlano.borde.opacity(0.24) }
        if tema.esDiario { return tema.paletaDiario.borde.opacity(0.22) }
        return tema.linea.opacity(0.45)
    }

    var body: some View {
        GeometryReader { espacio in
            let ancho = max(espacio.size.width - 12, 1)
            let avance = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
            let posicion = min(1, max(0, avance)) * ancho
            let pasos = Int(((range.upperBound - range.lowerBound) / step).rounded())
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(pistaInactiva)
                    .frame(height: 12)
                Capsule()
                    .fill(acentoBarra)
                    .frame(width: max(0, posicion + 4), height: 12)
                if pasos <= 20 {
                    ForEach(0...pasos, id: \.self) { i in
                        let x = 6 + CGFloat(i) / CGFloat(max(1, pasos)) * ancho
                        if abs(x - (posicion + 6)) > 6 {
                            Circle()
                                .fill(x < posicion + 4 ? (acentoBarra.textoContraste == .black ? Color.black.opacity(0.45) : Color.white.opacity(0.8)) : acentoBarra.opacity(0.75))
                                .frame(width: 3.5, height: 3.5)
                                .offset(x: x - 1.75)
                        }
                    }
                }
                Capsule()
                    .fill(acentoBarra)
                    .frame(width: 4, height: 34)
                    .offset(x: posicion + 4)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .opacity(habilitado ? 1 : 0.42)
            .gesture(DragGesture(minimumDistance: 0).onChanged { toque in
                guard habilitado else { return }
                let progreso = min(1, max(0, (toque.location.x - 6) / ancho))
                ajustar(range.lowerBound + progreso * (range.upperBound - range.lowerBound))
            })
        }
        .frame(height: 40)
        .accessibilityElement()
        .accessibilityAdjustableAction { direccion in
            switch direccion {
            case .increment: ajustar(value + step)
            case .decrement: ajustar(value - step)
            @unknown default: break
            }
        }
    }

    private func ajustar(_ valor: Double) {
        guard habilitado else { return }
        let pasos = ((valor - range.lowerBound) / step).rounded()
        value = min(range.upperBound, max(range.lowerBound, range.lowerBound + pasos * step))
    }
}
