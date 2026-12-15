import SwiftUI

struct TiempoDetalleView: View {
    struct Edicion {
        let aplicarPenalizacion: (PenalizacionTiempo) -> Void
        let eliminar: () -> Void
    }

    @State var tiempo: Tiempo
    let categoria: String
    var edicion: Edicion? = nil

    @Environment(\.dismiss) private var cerrar
    @Environment(\.cerrarHojaTerminal) private var cerrarTerminal
    @Environment(\.temaApp) private var temaApp
    @Environment(\.locale) private var locale
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer: FuenteTimerAjuste = AjustesInicioCronometro.fuenteTimerPredeterminada
    @StateObject private var capturador = CapturadorDiagrama()
    @State private var generandoCompartir = false
    @State private var confirmarEliminarTerminal = false
    @State private var alturaContenido: CGFloat = 0
    @ScaledMetric(relativeTo: .body) private var tamanoScramble = 20.4

    var body: some View {
        ScrollView {
            Group {
                if temaApp.esTerminal {
                    contenidoTerminal
                } else {
                    contenidoClasico
                }
            }
            .onGeometryChange(for: CGFloat.self) { geometria in
                geometria.size.height.rounded(.up)
            } action: { altura in
                alturaContenido = altura
            }
        }
        .background(temaApp.fondo)
        .foregroundStyle(temaApp.texto)
        .presentationBackground(temaApp.fondo)
        .presentationDetents([alturaContenido > 0 ? .height(alturaContenido) : .medium])
        .presentationDragIndicator(.visible)
        .fondoHojaTerminal(temaApp, altura: alturaContenido)
        .hojaTerminal(presentada: $confirmarEliminarTerminal, tema: temaApp) {
            if let edicion {
                DialogoTerminal(
                    titulo: "Eliminar tiempo",
                    mensaje: LocalizedStringKey(tiempo.texto(largo: true)),
                    accion: "Eliminar",
                    destructiva: true,
                    superficie: true,
                    cerrar: { confirmarEliminarTerminal = false },
                    confirmar: {
                        confirmarEliminarTerminal = false
                        edicion.eliminar()
                    }
                )
            }
        }
        .accessibilityAction(.escape) { if temaApp.esTerminal { cerrarTerminal() } else { cerrar() } }
    }

    private var contenidoClasico: some View {
            VStack(alignment: .leading, spacing: 24) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(tiempo.texto(largo: true))
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .monospacedDigit()
                        Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                            .font(.subheadline)
                            .foregroundStyle(temaApp.texto.opacity(0.65))
                    }

                    Spacer(minLength: 0)

                    Button(action: compartir) {
                        Group {
                            if generandoCompartir {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 17, weight: .semibold))
                            }
                        }
                        .foregroundStyle(temaApp.acento)
                        .frame(width: 42, height: 42)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(temaApp.acento.opacity(0.14))
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(generandoCompartir)
                    .accessibilityLabel("Compartir tiempo")
                    .accessibilityIdentifier("compartir-tiempo")
                }

                if !tiempo.scramble.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Scramble").font(.headline)
                        Text(tiempo.scramble)
                            .font(.system(size: tamanoScramble, design: .monospaced))
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    ImagenScrambleView(scramble: tiempo.scramble, categoria: categoria, capturador: capturador)
                        .frame(height: 180)
                        .frame(maxWidth: .infinity)
                }

                if let edicion {
                    HStack(spacing: 12) {
                        selectorPenalizacion(edicion.aplicarPenalizacion)
                        Spacer(minLength: 0)
                        Button(role: .destructive, action: edicion.eliminar) {
                            Label("Eliminar tiempo", systemImage: "trash")
                                .labelStyle(.iconOnly)
                                .font(.title3)
                                .frame(minWidth: 28, minHeight: 30)
                        }
                        .buttonStyle(.bordered)
                        .tint(EstiloVisual.peligro)
                    }
                }
            }
            .frame(maxWidth: 480, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
    }

    private var contenidoTerminal: some View {
        let paleta = temaApp.paletaTerminal
        let penalizacion = tiempo.penalizacion
        let color = penalizacion == .dnf ? paleta.rojo : penalizacion == .masDos ? paleta.oro : paleta.texto
        let puzzle = Text(categoria)
            .font(TerminalFuente.negrita.font(12.5))
            .foregroundColor(paleta.oro)
        let fecha = Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
            .font(TerminalFuente.media.font(11.5, relativa: .caption))
            .foregroundColor(paleta.secundario)

        return VStack(spacing: 0) {
            TiradorTerminal()
            PestanaTerminal(titulo: Text("\(puzzle)  ·  \(fecha)"), marcoPestana: false) {
                BotonTerminal("Compartir tiempo", icono: "square.and.arrow.up", accion: compartir)
                    .disabled(generandoCompartir)
                    .accessibilityIdentifier("compartir-tiempo")
                BotonTerminal("Cerrar", icono: "xmark", color: paleta.texto, accion: cerrarTerminal)
            }
            VStack(spacing: 8) {
                Text(tiempo.texto(largo: false))
                    .font(TerminalFuente.negrita.cifras(44))
                    .foregroundStyle(color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if penalizacion == .masDos {
                    Text("+2")
                        .font(TerminalFuente.negrita.font(11))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .foregroundStyle(paleta.oro)
                        .background(paleta.oro.opacity(0.14))
                        .overlay { Rectangle().strokeBorder(paleta.oro.opacity(0.6), lineWidth: 1) }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.vertical, 22)
            paleta.borde.frame(height: 1)
            if !tiempo.scramble.isEmpty {
                EncabezadoPanelTerminal(titulo: "Scramble", acento: paleta.azul)
                VStack(spacing: 0) {
                    Text(paleta.mezcla(tiempo.scramble))
                        .font(TerminalFuente.media.font(13))
                        .lineSpacing(3)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                    paleta.divisor.frame(height: 1)
                    ImagenScrambleView(scramble: tiempo.scramble, categoria: categoria, capturador: capturador)
                        .padding(.vertical, 10)
                        .frame(height: 188)
                        .frame(maxWidth: .infinity)
                }
                .background(paleta.superficie)
                paleta.borde.frame(height: 1)
            }
            if let edicion {
                EncabezadoPanelTerminal(titulo: "Penalización", acento: paleta.oro)
                HStack(spacing: 1) {
                    selector(.ninguna, titulo: "Normal", paleta: paleta, acento: paleta.verde, edicion: edicion)
                    selector(.masDos, titulo: "+2", paleta: paleta, acento: paleta.oro, edicion: edicion)
                    selector(.dnf, titulo: "DNF", paleta: paleta, acento: paleta.rojo, edicion: edicion)
                }
                .background(paleta.borde)
                .disabled(tiempo.esDNFDeInspeccion)
                paleta.borde.frame(height: 1)
                Button(role: .destructive) { confirmarEliminarTerminal = true } label: {
                    HStack(spacing: 8) {
                        GlifoTerminal(sistema: "trash", tamano: 17)
                        Text("Eliminar tiempo")
                            .textCase(.uppercase)
                            .tracking(0.8)
                    }
                    .font(TerminalFuente.negrita.font(12.5))
                    .foregroundStyle(paleta.rojo)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(paleta.superficie)
                    .overlay { Rectangle().strokeBorder(paleta.rojo, lineWidth: 1) }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 14)
                .padding(.top, 14)
            }
        }
        .padding(.bottom, 24)
    }

    private func selector(_ opcion: PenalizacionTiempo, titulo: LocalizedStringKey, paleta: PaletaTerminal, acento: Color, edicion: Edicion) -> some View {
        let activa = tiempo.penalizacion == opcion
        return CeldaSelectorTerminal(activa: activa, acento: acento, alto: 48) {
            edicion.aplicarPenalizacion(opcion)
            tiempo.penalizacion = opcion
        } contenido: {
            Text(titulo).font((activa ? TerminalFuente.negrita : .media).font(12.5))
        }
    }

    private func selectorPenalizacion(_ aplicar: @escaping (PenalizacionTiempo) -> Void) -> some View {
        Picker("Penalización", selection: Binding(
            get: { tiempo.penalizacion },
            set: { penalizacion in
                aplicar(penalizacion)
                tiempo.penalizacion = penalizacion
            }
        )) {
            Text(PenalizacionTiempo.dnf.titulo).tag(PenalizacionTiempo.dnf)
            Text(PenalizacionTiempo.masDos.titulo).tag(PenalizacionTiempo.masDos)
            Image(systemName: "checkmark")
                .accessibilityLabel(LocalizedStringKey(PenalizacionTiempo.ninguna.titulo))
                .tag(PenalizacionTiempo.ninguna)
        }
        .pickerStyle(.segmented)
        .disabled(tiempo.esDNFDeInspeccion)
        .frame(width: 144)
    }

    private func compartir() {
        guard !generandoCompartir else { return }
        generandoCompartir = true
        Task {
            defer { generandoCompartir = false }
            let diagrama = tiempo.scramble.isEmpty ? nil : await capturador.capturarImagen()
            guard let imagen = GeneradorImagenTiempo.renderizar(
                tiempo: tiempo,
                categoria: categoria,
                diagrama: diagrama,
                estilo: .clasico(temaApp),
                fuenteTimer: fuenteTimer,
                locale: locale
            ) else { return }
            let titulo = "\(tiempo.texto(largo: false)) · \(categoria) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo)
        }
    }
}
