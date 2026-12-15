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
        HStack(spacing: 12) {
            Text(titulo)
            Spacer(minLength: 8)
            Text(valor)
                .foregroundStyle(temaApp.texto.opacity(0.65))
                .multilineTextAlignment(.trailing)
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
        .accessibilityElement(children: .combine)
        .accessibilityValue(bloqueada ? Text("\(Text(valor)). Bloqueado por Tema del sistema") : Text(valor))
    }
}

// MARK: - Selector de color

struct AjustesCirculoColor: View {
    let opcion: ColorListoAjuste
    let seleccionado: Bool
    let accion: () -> Void

    @ScaledMetric(relativeTo: .body) private var diametro: CGFloat = 30
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        Button(action: accion) {
            if temaApp.esTerminal {
                ZStack {
                    Rectangle()
                        .strokeBorder(seleccionado ? temaApp.texto : .clear, lineWidth: 2)
                        .frame(width: 34, height: 34)
                    Rectangle()
                        .fill(opcion.color)
                        .frame(width: 26, height: 26)
                        .overlay { Rectangle().strokeBorder(temaApp.linea, lineWidth: 1) }
                }
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
            } else {
                colorCircular
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Circle())
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Color \(Text(LocalizedStringKey(opcion.nombre)))")
        .accessibilityValue(seleccionado ? "Seleccionado" : "No seleccionado")
        .accessibilityHint("Selecciona este color para cuando el temporizador esté listo")
        .accessibilityAddTraits(seleccionado ? .isSelected : AccessibilityTraits())
    }

    private var colorCircular: some View {
        ZStack {
                Circle()
                    .strokeBorder(seleccionado ? temaApp.acento : .clear, lineWidth: 2.5)
                    .frame(width: diametro + 8, height: diametro + 8)
                Circle()
                    .fill(opcion.color)
                    .frame(width: diametro, height: diametro)
                    .overlay {
                        Circle().strokeBorder(Color.black.opacity(0.08), lineWidth: 1)
                    }
            }
    }
}

// MARK: - Tarjeta de tema

struct AjustesTarjetaTema: View {
    let tema: TemaApp?
    let seleccionado: Bool
    let accion: () -> Void

    @Environment(\.temaApp) private var temaApp

    var body: some View {
        let nombre = tema.map { LocalizedStringKey($0.nombre) } ?? "Sistema"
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
        .accessibilityIdentifier("tema-" + (tema?.rawValue ?? "sistema"))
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

    var body: some View {
        let ejemplo = "R U2 F' D L2 B R' U"
        let tamanoFuente = tamano.tamanoFuenteAjustado(para: "3x3")
        Group {
            if temaApp.esTerminal {
                Text(temaApp.paletaTerminal.mezcla(ejemplo))
                    .font(fuente.esPredeterminado ? TerminalFuente.negrita.font(tamanoFuente)
                          : fuente.font(tamano: tamanoFuente))
            } else {
                Text("R U2 F′ D L2 B R′ U")
                    .font(fuente.font(tamano: tamanoFuente, pesoPredeterminado: .medium))
            }
        }
            .monospacedDigit()
            .foregroundStyle(temaApp.texto)
            .minimumScaleFactor(0.6)
            .lineLimit(2)
            .frame(maxWidth: .infinity)
            .padding(12)
            .background {
                if temaApp.esTerminal {
                    Rectangle().fill(temaApp.fondo)
                        .overlay { Rectangle().strokeBorder(temaApp.linea, lineWidth: 1) }
                } else {
                    RoundedRectangle(cornerRadius: 10).fill(temaApp.superficie)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: tamano)
            .animation(.easeInOut(duration: 0.2), value: fuente)
            .accessibilityLabel("Vista previa del scramble: R U2 F prima D L2 B R prima U")
            .accessibilityIdentifier("preview-scramble")
    }
}

struct AjustesVistaPreviaTimer: View {
    let tamano: Double
    var fuente: FuenteTimerAjuste = .predeterminado
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        Text(AjustesInicioCronometro.ejemploTemporizador)
            .font(fuente.font(tamano: CGFloat(tamano), pesoPredeterminado: .semibold))
            .monospacedDigit()
            .foregroundStyle(temaApp.texto)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .padding(.horizontal, 8)
            .background(
                temaApp.superficie,
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .animation(.easeInOut(duration: 0.2), value: tamano)
            .animation(.easeInOut(duration: 0.2), value: fuente)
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
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitado

    var body: some View {
        if tema.esTerminal {
            GeometryReader { espacio in
                let ancho = max(espacio.size.width - 12, 1)
                let avance = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
                let posicion = min(1, max(0, avance)) * ancho
                let paleta = tema.paletaTerminal
                let pasos = Int(((range.upperBound - range.lowerBound) / step).rounded())
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(paleta.azul.opacity(0.18))
                        .frame(height: 12)
                    Capsule()
                        .fill(paleta.azul)
                        .frame(width: max(0, posicion - 4), height: 12)
                    if pasos <= 20 {
                        ForEach(0...pasos, id: \.self) { i in
                            let x = 6 + CGFloat(i) / CGFloat(max(1, pasos)) * ancho
                            if abs(x - posicion - 6) > 6 {
                                Circle()
                                    .fill(x < posicion ? paleta.fondo : paleta.azul)
                                    .frame(width: 3, height: 3)
                                    .offset(x: x - 1.5)
                            }
                        }
                    }
                    Capsule()
                        .fill(paleta.azul)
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
            .frame(height: 44)
            .accessibilityElement()
            .accessibilityAdjustableAction { direccion in
                switch direccion {
                case .increment: ajustar(value + step)
                case .decrement: ajustar(value - step)
                @unknown default: break
                }
            }
        } else {
            Slider(value: $value, in: range, step: step)
        }
    }

    private func ajustar(_ valor: Double) {
        guard habilitado else { return }
        let pasos = ((valor - range.lowerBound) / step).rounded()
        value = min(range.upperBound, max(range.lowerBound, range.lowerBound + pasos * step))
    }
}
