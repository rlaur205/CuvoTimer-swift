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
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer: FuenteTimerAjuste = AjustesInicioCronometro.fuenteTimerPredeterminada
    @StateObject private var capturador = CapturadorDiagrama()
    @State private var generandoCompartir = false
    @State private var confirmarEliminarTerminal = false
    @State private var alturaContenido: CGFloat = 0
    @ScaledMetric(relativeTo: .body) private var tamanoScramble = 20.4

    var body: some View {
        ScrollView {
            Group {
                if temaApp.esPlano { contenidoPlano }
                else if temaApp.esTicket {
                    contenidoTicket
                } else if temaApp.esArcade {
                    contenidoArcade
                } else if temaApp.esDiario {
                    contenidoDiario
                } else if temaApp.esTerminal {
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
        .presentationDragIndicator(temaApp.esArcade ? .hidden : .visible)
        .presentationCornerRadius(temaApp.esPlano ? 8 : temaApp.esArcade ? 0 : temaApp.esTicket ? 16 : temaApp.esDiario ? 12 : nil)
        .fondoHojaTerminal(temaApp, altura: alturaContenido)
        .hojaTerminal(presentada: $confirmarEliminarTerminal, tema: temaApp) {
            if let edicion {
                if temaApp.esPlano {
                    DialogoPlano(titulo: "Eliminar tiempo", detalle: Text(tiempo.texto(largo: true)), aceptar: "Eliminar") {
                        confirmarEliminarTerminal = false
                    } confirmar: {
                        confirmarEliminarTerminal = false
                        edicion.eliminar()
                    }
                    .presentationBackground(.clear)
                } else if temaApp.esTicket {
                    DialogoTicket(titulo: "Eliminar tiempo", detalle: Text(tiempo.texto(largo: true)), aceptar: "Eliminar") {
                        confirmarEliminarTerminal = false
                    } confirmar: {
                        confirmarEliminarTerminal = false
                        edicion.eliminar()
                    }
                    .presentationBackground(.clear)
                } else if temaApp.esArcade {
                    DialogoArcade(titulo: "Eliminar tiempo", detalle: Text(tiempo.texto(largo: true)), confirmarTitulo: "Eliminar") {
                        confirmarEliminarTerminal = false
                    } confirmar: {
                        confirmarEliminarTerminal = false
                        edicion.eliminar()
                    }
                    .presentationBackground(.clear)
                } else if temaApp.esDiario {
                    DialogoDiario(titulo: "Eliminar tiempo", mensaje: LocalizedStringKey(tiempo.texto(largo: true)),
                                  accion: "Eliminar", tinta: .bermellon) {
                        confirmarEliminarTerminal = false
                    } confirmar: {
                        confirmarEliminarTerminal = false
                        edicion.eliminar()
                    }
                } else {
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
                            .sustituirContenido(alCambiar: tiempo.penalizacion)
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
                        .animarMovimiento(.contenido, valor: generandoCompartir)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(temaApp.acento.opacity(0.14))
                        )
                    }
                    .buttonStyle(PulsacionPlana())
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

    private var contenidoPlano: some View {
        let p = temaApp.paletaPlano
        let opciones: [(PenalizacionTiempo, String, Color)] = [
            (.ninguna, "OK", p.cian), (.masDos, "+2", p.amarillo), (.dnf, "DNF", p.coral),
        ]
        return VStack(spacing: 16) {
            HStack {
                EtiquetaPlano(titulo: categoria, color: p.cian)
                Spacer()
                HerramientaPlano(titulo: "Compartir resultado", icono: "square.and.arrow.up", accion: compartir)
                    .disabled(generandoCompartir).accessibilityIdentifier("compartir-tiempo")
            }
            VStack(spacing: 6) {
                Text(tiempo.texto(largo: true)).font(FuentePlano.titulo(44)).monospacedDigit()
                    .foregroundStyle(p.penalizacion(tiempo.penalizacion) ?? p.texto)
                    .lineLimit(1).minimumScaleFactor(0.62)
                    .sustituirContenido(alCambiar: tiempo.penalizacion)
                Text(tiempo.fecha, format: .dateTime.day(.twoDigits).month(.twoDigits).year(.twoDigits).hour().minute())
                    .font(TerminalFuente.media.font(13)).foregroundStyle(p.secundario)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 18).marcoPlano(p)
            if let edicion {
                HStack(spacing: 8) {
                    ForEach(opciones, id: \.0) { opcion, titulo, color in
                        let activa = tiempo.penalizacion == opcion
                        Button {
                            tiempo.penalizacion = opcion
                            edicion.aplicarPenalizacion(opcion)
                        } label: {
                            Text(titulo).font(FuentePlano.titulo(15)).foregroundStyle(activa ? .white : color)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .placaPlano(p, fondo: activa ? p.hero : p.suave(color), borde: activa ? color : p.borde, corte: 6)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(PulsacionPlano())
                        .accessibilityAddTraits(activa ? .isSelected : [])
                    }
                }
                .disabled(tiempo.esDNFDeInspeccion)
            }
            if !tiempo.scramble.isEmpty {
                CotaPlano(titulo: "Scramble")
                Text(p.mezcla(tiempo.scramble)).font(TerminalFuente.negrita.font(16)).lineSpacing(4)
                    .multilineTextAlignment(.center).textSelection(.enabled)
                    .frame(maxWidth: .infinity).padding(14).marcoPlano(p, fondo: p.profunda)
                ImagenScrambleView(scramble: tiempo.scramble, categoria: categoria, capturador: capturador)
                    .frame(height: 190).padding(8)
            }
            if edicion != nil {
                Button(role: .destructive) { confirmarEliminarTerminal = true } label: {
                    Label("Eliminar tiempo", systemImage: "trash").frame(maxWidth: .infinity)
                }
                .buttonStyle(BotonPlano(color: p.coral))
            }
        }
        .padding(.horizontal, 20).padding(.top, 4).padding(.bottom, 24)
    }

    private var contenidoTicket: some View {
        let paleta = temaApp.paletaTicket
        let opciones: [(PenalizacionTiempo, LocalizedStringKey, PaletaTicket.Tinta)] = [
            (.ninguna, "Normal", .teal), (.masDos, "+2", .oro), (.dnf, "DNF", .coral)
        ]
        let tono: Color = tiempo.penalizacion == .dnf ? .pink : tiempo.penalizacion == .masDos ? .yellow : .white
        return VStack(spacing: 14) {
            HStack {
                Spacer()
                BotonIconoTicket(titulo: "Compartir resultado", icono: "square.and.arrow.up", tinta: .teal, accion: compartir)
                    .disabled(generandoCompartir).accessibilityIdentifier("compartir-tiempo")
                BotonIconoTicket(titulo: "Cerrar", icono: "xmark", tinta: .coral, neutral: true) { cerrar() }
            }
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(tiempo.texto(largo: true)).font(TerminalFuente.negrita.font(36)).foregroundStyle(tono)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .sustituirContenido(alCambiar: tiempo.penalizacion)
                    Text(tiempo.fecha, format: .dateTime.day(.twoDigits).month(.twoDigits).year(.twoDigits).hour().minute())
                        .font(TerminalFuente.media.font(12.5)).foregroundStyle(.white.opacity(0.78))
                }
                Spacer()
                SelloGomaTicket(texto: categoria, tinta: .coral)
            }
            .padding(.horizontal, 18).padding(.vertical, 16)
            .marcoTicket(paleta, corte: .lateral(0.5), fondo: paleta.hero, radio: 14, mordida: 6.5)
            if let edicion {
                let franjaActiva: [(FormaBoletoFranja.Region, Color)] = opciones.enumerated().compactMap { indice, item in
                    tiempo.penalizacion == item.0 ? (.segmento(indice: indice, total: opciones.count), paleta.tinta(item.2)) : nil
                }
                HStack(spacing: 0) {
                    ForEach(opciones.indices, id: \.self) { indice in
                        let (opcion, titulo, tinta) = opciones[indice]
                        let activa = tiempo.penalizacion == opcion
                        Button {
                            tiempo.penalizacion = opcion
                            edicion.aplicarPenalizacion(opcion)
                        } label: {
                            Text(titulo).textCase(.uppercase).font(FuenteTicket.titulo(15)).tracking(0.6)
                                .foregroundStyle(activa ? paleta.sobre(tinta) : paleta.texto)
                                .frame(maxWidth: .infinity).frame(height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(activa ? .isSelected : [])
                    }
                }
                .disabled(tiempo.esDNFDeInspeccion)
                .marcoTicket(paleta, corte: .rifa(3), mordida: 3.5, franjas: franjaActiva)
            }
            if !tiempo.scramble.isEmpty {
                VStack(spacing: 10) {
                    Text(paleta.mezcla(tiempo.scramble)).font(TerminalFuente.negrita.font(14))
                        .multilineTextAlignment(.center).textSelection(.enabled)
                    PerforacionTicket(color: paleta.borde.opacity(0.5))
                    ImagenScrambleView(scramble: tiempo.scramble, categoria: categoria, capturador: capturador)
                        .frame(height: 170)
                }
                .padding(13)
                .marcoTicket(paleta, corte: .recibo(doble: true))
            }
            if edicion != nil {
                Button(role: .destructive) { confirmarEliminarTerminal = true } label: {
                    Text("Eliminar tiempo").textCase(.uppercase).frame(maxWidth: .infinity)
                }
                .buttonStyle(BotonTicket())
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 16)
    }

    private var contenidoArcade: some View {
        let paleta = temaApp.paletaArcade
        let penalizacion = tintaPenalizacionArcade(tiempo.penalizacion)
        let tinta = penalizacion ?? .cian
        let valor = tiempo.texto(largo: true)
        return VStack(spacing: 0) {
            TiradorArcade()
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    EtiquetaArcade(titulo: Text(categoria), tinta: tinta)
                    Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                        .font(TerminalFuente.media.font(11.5)).foregroundStyle(paleta.secundario)
                        .lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    ArcadePulsador(titulo: "Compartir resultado", icono: "square.and.arrow.up", tinta: .cian, accion: compartir)
                        .disabled(generandoCompartir)
                        .accessibilityIdentifier("compartir-tiempo")
                    ArcadePulsador(titulo: "Cerrar", icono: "xmark", tinta: nil) { cerrar() }
                }
                VStack(spacing: 10) {
                    EtiquetaArcade(titulo: Text(categoria), tinta: tinta)
                    ZStack {
                        Text(valor).font(TerminalFuente.negrita.font(44))
                            .lineLimit(1).minimumScaleFactor(0.5)
                            .foregroundStyle(penalizacion.map(paleta.tinta) ?? paleta.texto)
                            .id(valor)
                            .transition(reducirMovimiento ? .identity : .opacity.combined(with: .scale(scale: 0.92)))
                    }
                    .animarMovimiento(.contenido, valor: valor)
                }
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity)
                .marcoArcade(paleta, fondo: tiempo.penalizacion == .dnf ? paleta.suave(.rojo) : paleta.profunda,
                             borde: tiempo.penalizacion == .dnf ? paleta.tinta(.rojo) : paleta.borde,
                             paso: 5.5, doble: true, sombra: CGSize(width: 2, height: 4))

                if let edicion {
                    HStack(spacing: 8) {
                        ForEach([PenalizacionTiempo.ninguna, .masDos, .dnf], id: \.self) { opcion in
                            let seleccionada = tiempo.penalizacion == opcion
                            Button(opcion == .ninguna ? "Normal" : opcion == .masDos ? "+2" : "DNF") {
                                tiempo.penalizacion = opcion
                                edicion.aplicarPenalizacion(opcion)
                            }
                            .buttonStyle(BotonArcade(tinta: tintaPenalizacionArcade(opcion) ?? .verde,
                                                    relleno: seleccionada, anchoCompleto: true))
                            .accessibilityAddTraits(seleccionada ? .isSelected : [])
                        }
                    }
                    .disabled(tiempo.esDNFDeInspeccion)
                }
                if !tiempo.scramble.isEmpty {
                    VStack(spacing: 10) {
                        Text(paleta.mezcla(tiempo.scramble)).font(TerminalFuente.negrita.font(14))
                            .multilineTextAlignment(.center).textSelection(.enabled)
                        DivisorPelletsArcade(color: paleta.borde.opacity(0.45))
                        ImagenScrambleView(scramble: tiempo.scramble, categoria: categoria, capturador: capturador)
                            .frame(height: 172)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(16)
                    .marcoArcade(paleta, fondo: paleta.profunda, doble: true)
                }
                if edicion != nil {
                    Button("Eliminar tiempo", role: .destructive) { confirmarEliminarTerminal = true }
                        .buttonStyle(BotonArcade(tinta: .rojo, anchoCompleto: true))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .padding(.bottom, 16)
        }
    }

    private var contenidoDiario: some View {
        let paleta = temaApp.paletaDiario
        let tinta = tintaPenalizacionDiario(tiempo.penalizacion)
        let valor = tiempo.texto(largo: true)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Text(categoria)
                    .textCase(.uppercase)
                    .font(TerminalFuente.negrita.font(12))
                    .foregroundStyle(paleta.sobre(.bermellon))
                    .padding(.horizontal, 8).padding(.vertical, 5)
                    .background(paleta.acento(.bermellon), in: RoundedRectangle(cornerRadius: 4))
                Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                    .font(TerminalFuente.media.font(11.5))
                    .foregroundStyle(paleta.secundario)
                    .lineLimit(1)
                Spacer(minLength: 0)
                SelloDiario(titulo: "Compartir", icono: "square.and.arrow.up", tinta: .cobalto, accion: compartir)
                    .disabled(generandoCompartir)
                    .accessibilityIdentifier("compartir-tiempo")
                SelloDiario(titulo: "Cerrar", icono: "xmark", tinta: .bermellon, rellenoPapel: true, neutral: true) { cerrar() }
            }
            VStack(spacing: 0) {
                let banda = tinta ?? .cobalto
                Text(categoria).textCase(.uppercase)
                    .font(TerminalFuente.negrita.font(12))
                    .tracking(0.8)
                    .foregroundStyle(paleta.sobre(banda))
                    .frame(maxWidth: .infinity, minHeight: 32)
                    .background {
                        paleta.acento(banda)
                        TramaDiario(color: paleta.sobre(banda).opacity(0.25), paso: 3)
                    }
                ZStack {
                    Text(valor)
                        .font(FuenteDiario.negrita.font(46, relativa: .largeTitle))
                        .monospacedDigit()
                        .foregroundStyle(tinta.map(paleta.acento) ?? paleta.texto)
                        .lineLimit(1).minimumScaleFactor(0.55)
                        .id(valor)
                        .transition(reducirMovimiento ? .identity : .opacity.combined(with: .scale(scale: 0.92)))
                }
                .animarMovimiento(.contenido, valor: valor)
                .padding(.horizontal, 18)
                .padding(.vertical, 20)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .recorteDiario(paleta, radio: 8)
            .animarMovimiento(.seleccion, valor: tiempo.penalizacion)

            if let edicion {
                HStack(spacing: 8) {
                    opcionDiario(.ninguna, titulo: "Normal", tinta: .esmeralda, edicion: edicion)
                    opcionDiario(.masDos, titulo: "+2", tinta: .ocre, edicion: edicion)
                    opcionDiario(.dnf, titulo: "DNF", tinta: .bermellon, edicion: edicion)
                }
                .disabled(tiempo.esDNFDeInspeccion)
            }
            if !tiempo.scramble.isEmpty {
                VStack(spacing: 12) {
                    Text(paleta.mezcla(tiempo.scramble))
                        .font(TerminalFuente.negrita.font(14))
                        .lineSpacing(4)
                        .multilineTextAlignment(.center)
                        .textSelection(.enabled)
                    ImagenScrambleView(scramble: tiempo.scramble, categoria: categoria, capturador: capturador)
                        .frame(height: 156)
                        .frame(maxWidth: .infinity)
                }
                .padding(16)
                .recorteDiario(paleta, radio: 8)
            }
            HStack(spacing: 10) {
                Button("Compartir", action: compartir)
                    .textCase(.uppercase)
                    .buttonStyle(BotonDiario(tinta: .cobalto, relleno: true, anchoCompleto: true))
                    .disabled(generandoCompartir)
                if edicion != nil {
                    Button("Eliminar", role: .destructive) { confirmarEliminarTerminal = true }
                        .textCase(.uppercase)
                        .buttonStyle(BotonDiario(tinta: .bermellon, relleno: true, anchoCompleto: true))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 24)
    }

    private func opcionDiario(_ opcion: PenalizacionTiempo, titulo: LocalizedStringKey,
                              tinta: PaletaDiario.Tinta, edicion: Edicion) -> some View {
        let paleta = temaApp.paletaDiario
        let activa = opcion == tiempo.penalizacion
        return Button {
            tiempo.penalizacion = opcion
            edicion.aplicarPenalizacion(opcion)
        } label: {
            Text(titulo)
                .textCase(.uppercase)
                .tracking(0.8)
                .font(TerminalFuente.negrita.font(12))
                .foregroundStyle(activa ? paleta.sobre(tinta) : paleta.texto)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(activa ? paleta.acento(tinta) : paleta.superficie, in: RoundedRectangle(cornerRadius: 6))
                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(activa ? paleta.acento(tinta) : paleta.borde.opacity(0.65), lineWidth: 1.4) }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(activa ? .isSelected : [])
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
                    .sustituirContenido(alCambiar: tiempo.penalizacion)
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
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo, comoPNG: temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano)
        }
    }
}
