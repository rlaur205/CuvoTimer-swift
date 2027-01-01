import SwiftUI

let escalaCifraDetalle: CGFloat = 1.2

@MainActor
func alturaMaximaFichaTiempo() -> CGFloat {
    let escenas = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let alto = escenas.first(where: { $0.activationState == .foregroundActive })?.screen.bounds.height
        ?? escenas.first?.screen.bounds.height
        ?? 852
    return (alto * 0.80).rounded(.down)
}

func detenteFichaTiempo(alturaContenido: CGFloat, tope: CGFloat) -> PresentationDetent {
    alturaContenido > 0 ? .height(min(alturaContenido, tope)) : .height(min(500, tope))
}

struct TiempoDetalleView: View {
    static let margenCabecera: CGFloat = 25
    static let margenCabeceraConContorno = margenCabecera + 1

    struct Edicion {
        let aplicarPenalizacion: (PenalizacionTiempo) -> Void
        let eliminar: () -> Void
    }

    @State var tiempo: Tiempo
    let categoria: String
    var edicion: Edicion? = nil
    var mostrarAccionesClasicasSinEdicion = false

    @Environment(\.dismiss) private var cerrar
    @Environment(\.cerrarHojaTerminal) private var cerrarTerminal
    @Environment(\.temaApp) private var temaApp
    @Environment(\.parcialesSplits) private var parciales
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer: FuenteTimerAjuste = AjustesInicioCronometro.fuenteTimerPredeterminada
    @StateObject private var capturador = CapturadorDiagrama()
    @State private var generandoCompartir = false
    @State private var confirmarEliminar = false
    @State private var alturaContenido: CGFloat = 0
    @ScaledMetric(relativeTo: .body) private var tamanoScramble = 20.4
    @ScaledMetric(relativeTo: .largeTitle) private var tamanoCifraClasica = 34 * escalaCifraDetalle

    private var esClasico: Bool {
        !temaApp.esPlano && !temaApp.esTicket && !temaApp.esArcade && !temaApp.esDiario && !temaApp.esTerminal
    }

    private var muestraAcciones: Bool {
        edicion != nil || mostrarAccionesClasicasSinEdicion
    }

    private var muestraAccionesClasicas: Bool {
        esClasico && muestraAcciones
    }

    private var topeHoja: CGFloat {
        alturaMaximaFichaTiempo()
    }

    private var detente: PresentationDetent {
        detenteFichaTiempo(alturaContenido: alturaContenido, tope: topeHoja)
    }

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
        .presentationDetents([detente])
        .presentationDragIndicator(temaApp.esArcade ? .hidden : .visible)
        .presentationCornerRadius(temaApp.esPlano ? 8 : temaApp.esArcade ? 0 : temaApp.esTicket ? 16 : temaApp.esDiario ? 12 : nil)
        .confirmacionBorradoTiempo(presentada: $confirmarEliminar, valor: tiempo.texto(largo: true),
                                  estilo: EstiloBorradoTiempo(tema: temaApp)) {
            edicion?.eliminar()
        }
        .fondoHojaTerminal(temaApp, altura: alturaContenido, alturaMaxima: topeHoja)
        .accessibilityAction(.escape) {
            if confirmarEliminar { confirmarEliminar = false }
            else if temaApp.esTerminal { cerrarTerminal() }
            else { cerrar() }
        }
    }

    private var contenidoClasico: some View {
            VStack(alignment: .leading, spacing: 24) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(tiempo.texto(largo: true))
                            .font(.system(size: tamanoCifraClasica, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .lineLimit(1).minimumScaleFactor(0.55)
                            .sustituirContenido(alCambiar: tiempo.penalizacion)
                        Text(fechaCortaDetalle(tiempo.fecha, locale: locale))
                            .font(.subheadline)
                            .foregroundStyle(temaApp.texto.opacity(0.65))
                    }

                    Spacer(minLength: 0)

                    cabeceraAccionesClasicas
                }

                if !tiempo.scramble.isEmpty {
                    Text(tiempo.scramble)
                        .font(.system(size: tamanoScramble * 0.85, design: .monospaced))
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)

                    ImagenScrambleView(scramble: tiempo.scramble, categoria: categoria, capturador: capturador)
                        .frame(height: 180)
                        .frame(maxWidth: .infinity)
                }
                ParcialesTiempoSplits(tiempo: tiempo, formato: .ficha)
                if muestraAccionesClasicas {
                    accionesClasicas(edicion)
                        .allowsHitTesting(edicion != nil)
                        .accessibilityHidden(edicion == nil)
                }
            }
            .frame(maxWidth: 480, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.top, Self.margenCabeceraConContorno)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity)
    }

    private var fechaCabecera: Text {
        Text(fechaCortaDetalle(tiempo.fecha, locale: locale))
    }

    private var contenidoPlano: some View {
        let p = temaApp.paletaPlano
        let opciones: [(PenalizacionTiempo, Color)] = [
            (.dnf, p.coral), (.masDos, p.amarillo), (.ninguna, p.cian),
        ]
        return VStack(spacing: 16) {
            CabeceraDetalleTiempo {
                VStack(alignment: .leading, spacing: 5) {
                    Text(tiempo.texto(largo: true))
                        .font(FuentePlano.titulo(42 * escalaCifraDetalle)).monospacedDigit()
                        .foregroundStyle(p.penalizacion(tiempo.penalizacion) ?? p.texto)
                        .lineLimit(1).minimumScaleFactor(0.5)
                        .sustituirContenido(alCambiar: tiempo.penalizacion)
                    HStack(spacing: 7) {
                        Canvas { contexto, size in
                            let centro = CGPoint(x: size.width / 2, y: size.height / 2)
                            let anillo = CGRect(x: centro.x - 4, y: centro.y - 4, width: 8, height: 8)
                            let ejes = Path { ruta in
                                ruta.move(to: CGPoint(x: centro.x, y: 0))
                                ruta.addLine(to: CGPoint(x: centro.x, y: size.height))
                                ruta.move(to: CGPoint(x: 0, y: centro.y))
                                ruta.addLine(to: CGPoint(x: size.width, y: centro.y))
                            }
                            contexto.stroke(Path(ellipseIn: anillo), with: .color(p.cian), lineWidth: 1)
                            contexto.stroke(ejes, with: .color(p.cian), lineWidth: 1)
                        }
                        .frame(width: 14, height: 14)
                        .accessibilityHidden(true)
                        fechaCabecera
                            .font(TerminalFuente.media.font(11)).foregroundStyle(p.secundario)
                            .lineLimit(1)
                    }
                }
            } acciones: {
                HerramientaPlano(titulo: "Compartir resultado", icono: "square.and.arrow.up", accion: compartir)
                    .disabled(generandoCompartir).accessibilityIdentifier("compartir-tiempo")
                HerramientaPlano(titulo: "Cerrar", icono: "checkmark", color: p.secundario) { cerrar() }
                    .accessibilityIdentifier("cerrar-detalle-tiempo")
            }
            if !tiempo.scramble.isEmpty {
                VStack(spacing: 10) {
                    Text(p.mezcla(tiempo.scramble)).font(TerminalFuente.negrita.font(16)).lineSpacing(4)
                        .multilineTextAlignment(.center).textSelection(.enabled)
                    p.borde.opacity(0.6).frame(height: 1)
                    ImagenScrambleView(scramble: tiempo.scramble, categoria: categoria, capturador: capturador)
                        .frame(height: 190)
                }
                .frame(maxWidth: .infinity).padding(14).marcoPlano(p, fondo: p.profunda)
            }
            ParcialesTiempoSplits(tiempo: tiempo, formato: .ficha)
            if muestraAcciones {
                HStack(spacing: 10) {
                    HStack(spacing: 4) {
                        ForEach(opciones, id: \.0) { opcion, color in
                            let activa = tiempo.penalizacion == opcion
                            let tinta = activa ? color.textoContraste : p.texto
                            Button {
                                guard let edicion else { return }
                                tiempo.penalizacion = opcion
                                edicion.aplicarPenalizacion(opcion)
                            } label: {
                                Group {
                                    if opcion == .ninguna {
                                        GlifoTerminal(sistema: "checkmark", tamano: 18)
                                    } else {
                                        Text(LocalizedStringKey(opcion.titulo)).font(FuentePlano.titulo(15))
                                    }
                                }
                                .foregroundStyle(tinta)
                                .frame(maxWidth: .infinity).frame(height: 38)
                                .placaPlano(p, fondo: activa ? color : p.superficie,
                                            borde: activa ? color : p.borde, corte: 4, grosor: activa ? 1.5 : 1)
                                .overlay(alignment: .topTrailing) {
                                    if activa {
                                        Rectangle().fill(tinta).frame(width: 5, height: 5)
                                            .rotationEffect(.degrees(45)).padding(7)
                                            .accessibilityHidden(true)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(PulsacionPlano())
                            .accessibilityLabel(LocalizedStringKey(opcion.titulo))
                            .accessibilityAddTraits(activa ? .isSelected : [])
                        }
                    }
                    .padding(5)
                    .placaPlano(p, fondo: p.profunda, corte: 8)
                    .disabled(tiempo.esDNFDeInspeccion)

                    Button(role: .destructive) { if edicion != nil { confirmarEliminar = true } } label: {
                        GlifoTerminal(sistema: "trash", tamano: 19)
                            .foregroundStyle(p.sobre(p.coral))
                            .frame(width: 48, height: 48)
                            .placaPlano(p, fondo: p.coral, borde: p.borde, corte: 8)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PulsacionPlano())
                    .accessibilityLabel("Eliminar tiempo")
                }
            }
        }
        .padding(.horizontal, 20).padding(.top, Self.margenCabeceraConContorno)
        .padding(.bottom, muestraAcciones ? 12 : 0)
    }

    private var contenidoTicket: some View {
        let paleta = temaApp.paletaTicket
        let opciones: [(PenalizacionTiempo, PaletaTicket.Tinta)] = [
            (.dnf, .coral), (.masDos, .oro), (.ninguna, .teal)
        ]
        let tono = switch tiempo.penalizacion {
        case .dnf: paleta.tinta(.coral)
        case .masDos: paleta.tinta(.oro)
        case .ninguna: paleta.texto
        }
        return VStack(spacing: 14) {
            CabeceraDetalleTiempo {
                VStack(alignment: .leading, spacing: 4) {
                    Text(tiempo.texto(largo: true))
                        .font(TerminalFuente.negrita.font(40 * escalaCifraDetalle)).foregroundStyle(tono)
                        .lineLimit(1).minimumScaleFactor(0.5)
                        .sustituirContenido(alCambiar: tiempo.penalizacion)
                    fechaCabecera
                        .font(TerminalFuente.media.font(11.5)).foregroundStyle(paleta.texto)
                        .lineLimit(1)
                        .padding(.horizontal, 9).padding(.vertical, 4)
                        .marcoTicket(paleta, corte: .esquinas, fondo: paleta.talon, mordida: 4, sombra: false)
                }
            } acciones: {
                BotonIconoTicket(titulo: "Compartir resultado", icono: "square.and.arrow.up", tinta: .teal, accion: compartir)
                    .disabled(generandoCompartir).accessibilityIdentifier("compartir-tiempo")
                BotonIconoTicket(titulo: "Cerrar", icono: "checkmark", tinta: .coral, neutral: true) { cerrar() }
                    .accessibilityIdentifier("cerrar-detalle-tiempo")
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
            ParcialesTiempoSplits(tiempo: tiempo, formato: .ficha)
            if muestraAcciones {
                let franjas: [(FormaBoletoFranja.Region, Color)] = opciones.enumerated().compactMap { indice, item in
                    tiempo.penalizacion == item.0 ? (.segmento(indice: indice, total: opciones.count), paleta.tinta(item.1)) : nil
                }
                HStack(spacing: 10) {
                    HStack(spacing: 0) {
                        ForEach(opciones.indices, id: \.self) { indice in
                            let (opcion, tinta) = opciones[indice]
                            let activa = tiempo.penalizacion == opcion
                            Button {
                                guard let edicion else { return }
                                tiempo.penalizacion = opcion
                                edicion.aplicarPenalizacion(opcion)
                            } label: {
                                Group {
                                    if opcion == .ninguna {
                                        GlifoTerminal(sistema: "checkmark", tamano: 18)
                                    } else {
                                        Text(LocalizedStringKey(opcion.titulo))
                                            .font(FuenteTicket.titulo(15)).tracking(0.6)
                                    }
                                }
                                .foregroundStyle(activa ? paleta.sobre(tinta) : paleta.texto)
                                .frame(maxWidth: .infinity).frame(height: 48)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(LocalizedStringKey(opcion.titulo))
                            .accessibilityAddTraits(activa ? .isSelected : [])
                        }
                    }
                    .padding(.horizontal, 3.5)
                    .marcoTicket(paleta, corte: .rifa(3), mordida: 3.5, franjas: franjas)
                    .disabled(tiempo.esDNFDeInspeccion)

                    Button(role: .destructive) { if edicion != nil { confirmarEliminar = true } } label: {
                        GlifoTerminal(sistema: "trash", tamano: 19)
                            .foregroundStyle(paleta.sobre(.coral))
                            .frame(width: 48, height: 48)
                            .marcoTicket(paleta, corte: .esquinas, fondo: paleta.tinta(.coral), mordida: 5)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PulsacionTicket(escala: 0.97, hundimiento: 1.5))
                    .accessibilityLabel("Eliminar tiempo")
                }
            }
        }
        .padding(.horizontal, 16).padding(.top, Self.margenCabeceraConContorno)
        .padding(.bottom, muestraAcciones ? 12 : 0)
    }

    private var contenidoArcade: some View {
        let paleta = temaApp.paletaArcade
        let penalizacion = tintaPenalizacionArcade(tiempo.penalizacion)
        let valor = tiempo.texto(largo: true)
        return VStack(spacing: 0) {
            TiradorArcade(alto: Self.margenCabecera, fondo: paleta.fondo)
            VStack(alignment: .leading, spacing: 14) {
                CabeceraDetalleTiempo {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(valor).font(FuenteArcade.pixel(42 * escalaCifraDetalle))
                            .lineLimit(1).minimumScaleFactor(0.5)
                            .foregroundStyle(penalizacion.map(paleta.tinta) ?? paleta.texto)
                            .shadow(color: paleta.tinta(.cian).opacity(0.8), radius: 0, x: 2, y: 3)
                            .sustituirContenido(alCambiar: tiempo.penalizacion)
                        fechaCabecera
                            .font(TerminalFuente.media.font(11.5)).foregroundStyle(paleta.secundario)
                            .lineLimit(1)
                    }
                } acciones: {
                    ArcadePulsador(titulo: "Compartir resultado", icono: "square.and.arrow.up", tinta: .cian, accion: compartir)
                        .disabled(generandoCompartir).accessibilityIdentifier("compartir-tiempo")
                    ArcadePulsador(titulo: "Cerrar", icono: "checkmark", tinta: nil) { cerrar() }
                        .accessibilityIdentifier("cerrar-detalle-tiempo")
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
                ParcialesTiempoSplits(tiempo: tiempo, formato: .ficha)
                if muestraAcciones {
                    HStack(spacing: 10) {
                        HStack(spacing: 4) {
                            ForEach(PenalizacionTiempo.allCases) { opcion in
                                let seleccionada = tiempo.penalizacion == opcion
                                let acento = tintaPenalizacionArcade(opcion) ?? .verde
                                Button {
                                    guard let edicion else { return }
                                    tiempo.penalizacion = opcion
                                    edicion.aplicarPenalizacion(opcion)
                                } label: {
                                    Group {
                                        if opcion == .ninguna {
                                            GlifoTerminal(sistema: "checkmark", tamano: 21.6)
                                        } else {
                                            Text(LocalizedStringKey(opcion.titulo)).font(FuenteArcade.pixel(13.2))
                                        }
                                    }
                                    .foregroundStyle(seleccionada ? paleta.sobre(acento) : paleta.texto)
                                    .frame(maxWidth: .infinity).frame(height: 36)
                                    .marcoArcade(paleta, fondo: seleccionada ? paleta.tinta(acento) : paleta.superficie,
                                                 borde: seleccionada ? paleta.sombra : paleta.borde,
                                                 paso: 3, sombra: .zero)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(PulsacionPlana())
                                .accessibilityLabel(LocalizedStringKey(opcion.titulo))
                                .accessibilityAddTraits(seleccionada ? .isSelected : [])
                            }
                        }
                        .padding(6)
                        .marcoArcade(paleta, fondo: paleta.profunda, paso: 4, doble: true,
                                     sombra: CGSize(width: 2, height: 3))
                        .disabled(tiempo.esDNFDeInspeccion)

                        Button(role: .destructive) { if edicion != nil { confirmarEliminar = true } } label: {
                            GlifoTerminal(sistema: "trash", tamano: 19)
                                .foregroundStyle(paleta.sobre(.rojo))
                                .frame(width: 48, height: 48)
                                .marcoArcade(paleta, fondo: paleta.tinta(.rojo), borde: paleta.sombra,
                                             paso: 4, sombra: CGSize(width: 2, height: 3))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(PulsacionPlana())
                        .accessibilityLabel("Eliminar tiempo")
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, muestraAcciones ? 12 : 0)
        }
    }

    private var contenidoDiario: some View {
        let paleta = temaApp.paletaDiario
        let tinta = tintaPenalizacionDiario(tiempo.penalizacion)
        let valor = tiempo.texto(largo: true)
        return VStack(alignment: .leading, spacing: 14) {
            CabeceraDetalleTiempo {
                VStack(alignment: .leading, spacing: 5) {
                    Text(valor)
                        .font(FuenteDiario.negrita.font(44 * escalaCifraDetalle, relativa: .largeTitle))
                        .monospacedDigit()
                        .foregroundStyle(tinta.map(paleta.acento) ?? paleta.texto)
                        .lineLimit(1).minimumScaleFactor(0.5)
                        .sustituirContenido(alCambiar: tiempo.penalizacion)
                    HStack(spacing: 7) {
                        Canvas { contexto, size in
                            let centro = CGPoint(x: size.width / 2, y: size.height / 2)
                            let tinta = GraphicsContext.Shading.color(paleta.acento(.bermellon))
                            let anillo = CGRect(x: 1, y: 1, width: size.width - 2, height: size.height - 2)
                            contexto.stroke(Path(ellipseIn: anillo), with: tinta, lineWidth: 1)
                            for indice in 0..<5 {
                                let angulo = Double(indice) * 2 * .pi / 5 - .pi / 2
                                let x = centro.x + 3.1 * cos(angulo)
                                let y = centro.y + 3.1 * sin(angulo)
                                contexto.fill(Path(ellipseIn: CGRect(x: x - 0.8, y: y - 0.8, width: 1.6, height: 1.6)), with: tinta)
                            }
                        }
                        .frame(width: 14, height: 14)
                        .accessibilityHidden(true)
                        fechaCabecera
                            .font(TerminalFuente.media.font(11.5)).foregroundStyle(paleta.secundario)
                            .lineLimit(1)
                    }
                }
            } acciones: {
                SelloDiario(titulo: "Compartir", icono: "square.and.arrow.up", tinta: .cobalto, accion: compartir)
                    .disabled(generandoCompartir).accessibilityIdentifier("compartir-tiempo")
                SelloDiario(titulo: "Cerrar", icono: "checkmark", tinta: .bermellon, rellenoPapel: true, neutral: true) { cerrar() }
                    .accessibilityIdentifier("cerrar-detalle-tiempo")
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
                .marcasCorteDiario(color: temaApp.colorScheme == .dark ? Color(red: 0x3E/255, green: 0x35/255, blue: 0x2C/255) : Color(red: 0xCB/255, green: 0xBB/255, blue: 0xA2/255))
                .recorteDiario(paleta, radio: 8)
            }
            ParcialesTiempoSplits(tiempo: tiempo, formato: .ficha)
            if muestraAcciones {
                HStack(spacing: 10) {
                    HStack(spacing: 0) {
                        opcionDiario(.dnf, tinta: .bermellon, edicion: edicion)
                        paleta.borde.opacity(0.45).frame(width: 1)
                        opcionDiario(.masDos, tinta: .ocre, edicion: edicion)
                        paleta.borde.opacity(0.45).frame(width: 1)
                        opcionDiario(.ninguna, tinta: .esmeralda, edicion: edicion)
                    }
                    .frame(height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .recorteDiario(paleta, radio: 6, sombra: 0)
                    .disabled(tiempo.esDNFDeInspeccion)

                    Button(role: .destructive) { if edicion != nil { confirmarEliminar = true } } label: {
                        GlifoTerminal(sistema: "trash", tamano: 19)
                            .foregroundStyle(paleta.acento(.bermellon))
                            .frame(width: 48, height: 48)
                            .recorteDiario(paleta, tinta: .bermellon, radio: 6, doble: true, sombra: 0)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PulsacionPlana())
                    .accessibilityLabel("Eliminar tiempo")
                    .accessibilityIdentifier("eliminar-tiempo")
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, Self.margenCabeceraConContorno)
        .padding(.bottom, muestraAcciones ? 12 : 0)
    }

    private func opcionDiario(_ opcion: PenalizacionTiempo, tinta: PaletaDiario.Tinta, edicion: Edicion?) -> some View {
        let paleta = temaApp.paletaDiario
        let activa = opcion == tiempo.penalizacion
        return Button {
            guard let edicion else { return }
            tiempo.penalizacion = opcion
            edicion.aplicarPenalizacion(opcion)
        } label: {
            Group {
                if opcion == .ninguna {
                    GlifoTerminal(sistema: "checkmark", tamano: 18)
                } else {
                    Text(LocalizedStringKey(opcion.titulo))
                        .tracking(0.8)
                        .font(TerminalFuente.negrita.font(12))
                }
            }
            .foregroundStyle(activa ? paleta.sobre(tinta) : paleta.texto)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(activa ? paleta.acento(tinta) : paleta.superficie)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(LocalizedStringKey(opcion.titulo))
        .accessibilityAddTraits(activa ? .isSelected : [])
    }

    private var contenidoTerminal: some View {
        let paleta = temaApp.paletaTerminal
        let penalizacion = tiempo.penalizacion
        let color = penalizacion == .dnf ? paleta.rojo : penalizacion == .masDos ? paleta.oro : paleta.texto
        let fecha = Text(fechaCortaDetalle(tiempo.fecha, locale: locale))
            .font(TerminalFuente.media.font(11.5, relativa: .caption))
            .foregroundColor(paleta.secundario)

        return VStack(spacing: 0) {
            TiradorTerminal(alto: Self.margenCabecera)
            CabeceraDetalleTiempo {
                VStack(alignment: .leading, spacing: 4) {
                    Text(tiempo.texto(largo: true))
                        .font(TerminalFuente.negrita.cifras(42 * escalaCifraDetalle)).foregroundStyle(color)
                        .lineLimit(1).minimumScaleFactor(0.5)
                        .sustituirContenido(alCambiar: tiempo.penalizacion)
                    HStack(spacing: 7) {
                        Text(verbatim: ">")
                            .font(TerminalFuente.negrita.font(14))
                            .foregroundStyle(paleta.oro)
                            .accessibilityHidden(true)
                        fecha.lineLimit(1)
                    }
                }
            } acciones: {
                HStack(spacing: 0) {
                    BotonTerminal("Compartir tiempo", icono: "square.and.arrow.up", accion: compartir)
                        .disabled(generandoCompartir).accessibilityIdentifier("compartir-tiempo")
                    BotonTerminal("Cerrar", icono: "checkmark", color: paleta.texto, accion: cerrarTerminal)
                        .accessibilityIdentifier("cerrar-detalle-tiempo")
                }
                .background(paleta.superficie)
                .overlay { Rectangle().strokeBorder(paleta.borde, lineWidth: 1).allowsHitTesting(false) }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
            paleta.borde.frame(height: 1)
            if !tiempo.scramble.isEmpty {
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
            if parciales[tiempo.id]?.isEmpty == false {
                ParcialesTiempoSplits(tiempo: tiempo, formato: .ficha).padding(14)
            }
            if muestraAcciones {
                HStack(spacing: 10) {
                    HStack(spacing: 1) {
                        selector(.dnf, acento: paleta.rojo, edicion: edicion)
                        selector(.masDos, acento: paleta.oro, edicion: edicion)
                        selector(.ninguna, acento: paleta.verde, edicion: edicion)
                    }
                    .background(paleta.borde)
                    .overlay { Rectangle().strokeBorder(paleta.borde, lineWidth: 1).allowsHitTesting(false) }
                    .disabled(tiempo.esDNFDeInspeccion)

                    Button(role: .destructive) { if edicion != nil { confirmarEliminar = true } } label: {
                        GlifoTerminal(sistema: "trash", tamano: 19)
                            .foregroundStyle(paleta.rojo)
                            .frame(width: 48, height: 48)
                            .background(paleta.superficie)
                            .overlay { Rectangle().strokeBorder(paleta.rojo, lineWidth: 1).allowsHitTesting(false) }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PulsacionPlana())
                    .accessibilityLabel("Eliminar tiempo")
                    .accessibilityIdentifier("eliminar-tiempo")
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)
            }
        }
        .padding(.bottom, muestraAcciones ? 12 : 6)
    }

    private func selector(_ opcion: PenalizacionTiempo, acento: Color, edicion: Edicion?) -> some View {
        let activa = tiempo.penalizacion == opcion
        return CeldaSelectorTerminal(activa: activa, acento: acento, alto: 48) {
            guard let edicion else { return }
            edicion.aplicarPenalizacion(opcion)
            tiempo.penalizacion = opcion
        } contenido: {
            if opcion == .ninguna {
                GlifoTerminal(sistema: "checkmark", tamano: 18)
            } else {
                Text(LocalizedStringKey(opcion.titulo)).font((activa ? TerminalFuente.negrita : .media).font(12.5))
            }
        }
        .accessibilityLabel(LocalizedStringKey(opcion.titulo))
    }

    @ViewBuilder
    private var cabeceraAccionesClasicas: some View {
        if #available(iOS 26, *) {
            GlassEffectContainer(spacing: 6) {
                botonesCabeceraClasica
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .controlSize(.large)
            }
        } else {
            botonesCabeceraClasica
                .buttonStyle(PulsacionPlana())
        }
    }

    private var botonesCabeceraClasica: some View {
        HStack(spacing: 8) {
            Button(action: compartir) {
                Group {
                    if generandoCompartir {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
                .foregroundStyle(temaApp.acento)
                .animarMovimiento(.contenido, valor: generandoCompartir)
                .modifier(GlifoAccionClasica())
            }
            .disabled(generandoCompartir)
            .accessibilityLabel("Compartir tiempo")
            .accessibilityIdentifier("compartir-tiempo")

            Button { cerrar() } label: {
                Image(systemName: "checkmark")
                    .foregroundStyle(temaApp.texto)
                    .modifier(GlifoAccionClasica())
            }
            .accessibilityLabel("Cerrar")
            .accessibilityIdentifier("cerrar-detalle-tiempo")
        }
    }

    private struct GlifoAccionClasica: ViewModifier {
        func body(content: Content) -> some View {
            if #available(iOS 26, *) {
                content.font(.system(size: 17, weight: .semibold))
                    .frame(width: 20, height: 20)
            } else {
                content.font(.system(size: 17, weight: .semibold))
                    .frame(width: 44, height: 44)
                    .background(.regularMaterial, in: Circle())
            }
        }
    }

    private func accionesClasicas(_ edicion: Edicion?) -> some View {
        HStack(spacing: 10) {
            selectorPenalizacion(edicion?.aplicarPenalizacion)

            Button(role: .destructive, action: { if edicion != nil { confirmarEliminar = true } }) {
                Label("Eliminar tiempo", systemImage: "trash")
                    .labelStyle(.iconOnly)
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 48, height: 48)
                    .foregroundStyle(EstiloVisual.peligro)
                    .background(EstiloVisual.peligro.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(PulsacionPlana())
        }
        .frame(maxWidth: 480)
        .background(temaApp.fondo)
    }

    private func selectorPenalizacion(_ aplicar: ((PenalizacionTiempo) -> Void)?) -> some View {
        HStack(spacing: 0) {
            ForEach(PenalizacionTiempo.allCases) { opcion in
                let seleccionada = tiempo.penalizacion == opcion

                Button {
                    guard let aplicar else { return }
                    aplicar(opcion)
                    tiempo.penalizacion = opcion
                } label: {
                    Group {
                        if opcion == .ninguna {
                            Image(systemName: "checkmark")
                                .font(.system(size: 18, weight: .semibold))
                        } else {
                            Text(LocalizedStringKey(opcion.titulo))
                                .font(.system(size: 13, weight: .semibold))
                        }
                    }
                    .foregroundStyle(temaApp.texto)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(seleccionada ? temaApp.superficie : .clear,
                                in: RoundedRectangle(cornerRadius: 10))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(LocalizedStringKey(opcion.titulo))
                .accessibilityAddTraits(seleccionada ? .isSelected : [])
            }
        }
        .padding(2)
        .background(temaApp.texto.opacity(temaApp.colorScheme == .dark ? 0.16 : 0.08),
                    in: RoundedRectangle(cornerRadius: 12))
        .animarMovimiento(.seleccion, valor: tiempo.penalizacion)
        .opacity(tiempo.esDNFDeInspeccion ? 0.55 : 1)
        .disabled(tiempo.esDNFDeInspeccion)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Penalización")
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
                locale: locale,
                parciales: parciales[tiempo.id] ?? []
            ) else { return }
            let titulo = "\(tiempo.texto(largo: false)) · \(categoria) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo,
                comoPNG: parciales[tiempo.id]?.isEmpty == false || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano)
        }
    }
}

struct CabeceraDetalleTiempo<Resultado: View, Acciones: View>: View {
    @ViewBuilder var resultado: () -> Resultado
    @ViewBuilder var acciones: () -> Acciones

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            resultado()
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 8, content: acciones)
                .fixedSize(horizontal: true, vertical: false)
        }
    }
}

func fechaCortaDetalle(_ fecha: Date, locale: Locale) -> String {
    let formato = DateFormatter()
    formato.locale = locale
    if locale.language.languageCode?.identifier == "es" {
        formato.dateFormat = "dd/MM/yy, h:mm a"
        formato.amSymbol = "a.m."
        formato.pmSymbol = "p.m."
    } else {
        formato.setLocalizedDateFormatFromTemplate("yyMMddjm")
    }
    return formato.string(from: fecha)
}
