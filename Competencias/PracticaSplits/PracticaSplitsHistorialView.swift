import SwiftUI

func nombreFaseSplits(_ nombre: String, indice: Int) -> String {
    nombre.isEmpty ? String(localized: "Fase \(indice + 1)") : nombre
}

func textoTiempoSplits(_ segundos: TimeInterval) -> String {
    String(formatoTiempo(segundos).dropLast())
}

struct FormularioSesionSplits: View {
    var diseno: DisenoApp = .clasico
    let guardar: (SesionSplits) -> Void
    @Environment(\.dismiss) private var cerrar
    @Environment(\.temaApp) private var tema
    @Environment(\.colorScheme) private var esquema
    @State private var mostrar = true
    @State private var nombreInvalido = false
    @State private var cantidad = SesionSplits.cantidadFases.lowerBound
    @State private var nombres: [String] = []
    @State private var borrador = ""
    @FocusState private var escribiendoFase: Bool

    private var nombreFase: String { borrador.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var completo: Bool { nombres.count == cantidad }

    var body: some View {
        switch diseno {
        case .retro:
            RetroNuevaSesion(crear: crear, fases: AnyView(camposFases), permiteCrear: nombreFase.isEmpty)
        case .horizonte:
            HorizonteNuevaSesion(crear: crear, fases: AnyView(camposFases), permiteCrear: nombreFase.isEmpty)
        case .plumon:
            PlumonNuevaSesion(crear: crear, fases: AnyView(camposFases), permiteCrear: nombreFase.isEmpty)
        default:
            CrearCategoriaView(mostrarFormulario: $mostrar, mostrarAlertaNombreInvalido: $nombreInvalido,
                               fases: AnyView(camposFases), permiteCrear: nombreFase.isEmpty) { nombre, categoria in
                guard crear(nombre, categoria) else { return false }
                if diseno != .terminal { cerrar() }
                return true
            }
        }
    }

    private func crear(_ nombre: String, _ categoria: String) -> Bool {
        let nombre = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nombre.isEmpty, nombreFase.isEmpty else { return false }
        let fases = nombres + Array(repeating: "", count: cantidad - nombres.count)
        guardar(SesionSplits(id: UUID(), nombre: nombre, categoria: categoria, fases: fases))
        return true
    }

    private var camposFases: some View {
        let oscura = esquema == .dark
        let divisorStepper: Color = switch diseno {
        case .retro: PaletaRetro(oscura: oscura).linea
        case .horizonte: PaletaHorizonte(oscura: oscura).borde
        case .plumon: PaletaPlumon(oscura: oscura).tinta
        case .terminal: tema.paletaTerminal.borde
        case .diario: tema.paletaDiario.borde.opacity(0.6)
        case .arcade: tema.paletaArcade.borde
        case .ticket: tema.paletaTicket.borde
        case .plano: tema.paletaPlano.borde
        case .clasico: tema.texto.opacity(0.25)
        }
        let colorConfirmar = colorIconoConfirmar(activo: !nombreFase.isEmpty)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("Fases: \(cantidad)")
                    .font(fuenteEtiquetaFases)
                    .foregroundStyle(tema.texto)
                    .fixedSize()
                IndicadorFasesSplits(cantidad: cantidad, completas: nombres.count, tamano: 8, espacio: 4,
                                     etiqueta: Text("\(nombres.count) de \(cantidad) fases con nombre"))
                    .frame(maxWidth: .infinity)
                HStack(spacing: 0) {
                    paso("Disminuir", imagen: "minus", permitido: cantidad > max(SesionSplits.cantidadFases.lowerBound, nombres.count)) {
                        cantidad -= 1
                    }
                    Rectangle().fill(divisorStepper).frame(width: 1, height: 23)
                    paso("Aumentar", imagen: "plus", permitido: cantidad < SesionSplits.cantidadFases.upperBound) {
                        cantidad += 1
                    }
                }
                .modifier(MarcoStepperFases(diseno: diseno))
            }
            HStack(spacing: 8) {
                Group {
                    if completo {
                        Text(nombres.last ?? "")
                            .font(fuenteCampoFases)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        TextField("Fase \(nombres.count + 1)", text: $borrador)
                            .font(fuenteCampoFases)
                            .focused($escribiendoFase)
                            .accessibilityIdentifier("splits-nombre-fase")
                    }
                }
                .padding(12)
                .frame(minHeight: 44)
                .modifier(MarcoCampoFases(diseno: diseno))

                if completo {
                    Image(systemName: "checkmark")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(colorIconoConfirmar(activo: true))
                        .frame(width: 44, height: 44)
                        .accessibilityLabel("Todas las fases tienen nombre")
                } else {
                    Button {
                        guard !nombreFase.isEmpty, !completo else { return }
                        nombres.append(nombreFase)
                        borrador = ""
                        if completo { escribiendoFase = false }
                    } label: {
                        Image(systemName: "checkmark")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(colorConfirmar)
                            .frame(width: 44, height: 44)
                            .modifier(MarcoCheckFases(diseno: diseno, activo: !nombreFase.isEmpty))
                    }
                    .buttonStyle(.plain)
                    .disabled(nombreFase.isEmpty)
                    .accessibilityLabel("Guardar nombre de fase")
                    .accessibilityIdentifier("splits-confirmar-fase")
                }
            }
        }
        .animarMovimiento(.estructura, valor: cantidad)
        .animarMovimiento(.seleccion, valor: nombres.count)
    }

    private var fuenteEtiquetaFases: Font {
        switch diseno {
        case .retro: .system(size: 14, weight: .bold, design: .monospaced)
        case .terminal: TerminalFuente.negrita.font(13)
        case .arcade: TerminalFuente.negrita.font(14)
        case .ticket: FuenteTicket.titulo(15)
        case .plano: FuentePlano.titulo(14)
        case .diario: FuenteDiario.negrita.font(15)
        default: .subheadline.weight(.medium)
        }
    }

    private var fuenteCampoFases: Font {
        switch diseno {
        case .retro: .system(size: 15, weight: .semibold, design: .monospaced)
        case .terminal: TerminalFuente.negrita.font(14)
        case .arcade: TerminalFuente.negrita.font(15)
        case .ticket: TerminalFuente.negrita.font(15)
        case .plano: TerminalFuente.negrita.font(15)
        case .diario: FuenteDiario.negrita.font(15)
        default: .body
        }
    }

    private func colorIconoConfirmar(activo: Bool) -> Color {
        guard activo else { return tema.texto.opacity(0.32) }
        let oscura = esquema == .dark
        return switch diseno {
        case .retro: PaletaRetro(oscura: oscura).tinta
        case .plumon: PaletaPlumon(oscura: oscura).azul
        case .terminal: tema.paletaTerminal.azul
        case .diario: tema.paletaDiario.acento(.bermellon)
        case .arcade: tema.paletaArcade.cianFormulario
        case .ticket: tema.paletaTicket.acento
        case .plano: tema.paletaPlano.cian
        default: tema.acento
        }
    }

    private func paso(_ etiqueta: LocalizedStringKey, imagen: String, permitido: Bool, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            Image(systemName: imagen)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tema.texto.opacity(permitido ? 1 : 0.32))
                .frame(width: 44, height: 34)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!permitido)
        .accessibilityLabel(etiqueta)
    }
}

private struct MarcoStepperFases: ViewModifier {
    let diseno: DisenoApp
    @Environment(\.temaApp) private var tema
    @Environment(\.colorScheme) private var esquema

    @ViewBuilder func body(content: Content) -> some View {
        let oscura = esquema == .dark
        switch diseno {
        case .retro:
            let p = PaletaRetro(oscura: oscura)
            content.background(p.papel, in: Capsule())
                .overlay { Capsule().strokeBorder(p.linea, lineWidth: 1.6) }
        case .horizonte:
            let p = PaletaHorizonte(oscura: oscura)
            content.background(p.superficieSecundaria, in: Capsule())
                .overlay { Capsule().strokeBorder(p.borde, lineWidth: 1) }
        case .plumon:
            let p = PaletaPlumon(oscura: oscura)
            content.background(p.fondo, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay { PlumonCajaForma(semilla: 311, grosor: 2.0, radio: 12, irregularidad: 1.8).fill(p.tinta).allowsHitTesting(false) }
        case .terminal:
            let p = tema.paletaTerminal
            content.background(p.superficie)
                .overlay { Rectangle().strokeBorder(p.borde, lineWidth: 1) }
        case .diario:
            let p = tema.paletaDiario
            content.background(p.superficie, in: RoundedRectangle(cornerRadius: 6))
                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(p.borde.opacity(0.65), lineWidth: 1.2) }
        case .arcade:
            let p = tema.paletaArcade
            content.marcoArcade(p, fondo: p.profunda, paso: 3)
        case .ticket:
            let p = tema.paletaTicket
            content.marcoTicket(p, corte: .esquinas, fondo: p.superficie, radio: 6, mordida: 3.5, sombra: false)
        case .plano:
            let p = tema.paletaPlano
            content.placaPlano(p, fondo: p.profunda, corte: 5, grosor: 1.3)
        case .clasico:
            content.background(tema.texto.opacity(0.14), in: Capsule())
        }
    }
}

private struct MarcoCampoFases: ViewModifier {
    let diseno: DisenoApp
    @Environment(\.temaApp) private var tema
    @Environment(\.colorScheme) private var esquema

    @ViewBuilder func body(content: Content) -> some View {
        let oscura = esquema == .dark
        switch diseno {
        case .retro:
            let p = PaletaRetro(oscura: oscura)
            content.background(p.papel, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(p.linea, lineWidth: 1.6) }
        case .horizonte:
            let p = PaletaHorizonte(oscura: oscura)
            content.background(p.superficieSecundaria, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(p.borde, lineWidth: 1) }
        case .plumon:
            let p = PaletaPlumon(oscura: oscura)
            content.background(p.fondo, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay { PlumonCajaForma(semilla: 317, grosor: 2.0, radio: 12, irregularidad: 1.8).fill(p.tinta).allowsHitTesting(false) }
        case .terminal:
            let p = tema.paletaTerminal
            content.background(p.fondo)
                .overlay { Rectangle().strokeBorder(p.borde, lineWidth: 1) }
        case .diario:
            let p = tema.paletaDiario
            content.background(p.superficie, in: RoundedRectangle(cornerRadius: 6))
                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(p.borde.opacity(0.65), lineWidth: 1.2) }
        case .arcade:
            let p = tema.paletaArcade
            content.marcoArcade(p, fondo: p.profunda, paso: 3)
        case .ticket:
            let p = tema.paletaTicket
            content.marcoTicket(p, corte: .esquinas, fondo: p.superficie, radio: 6, mordida: 3.5, sombra: false)
        case .plano:
            let p = tema.paletaPlano
            content.placaPlano(p, fondo: p.superficie, corte: 5, grosor: 1.3)
        case .clasico:
            content.background(tema.superficie, in: RoundedRectangle(cornerRadius: 10))
                .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(tema.linea) }
        }
    }
}

private struct MarcoCheckFases: ViewModifier {
    let diseno: DisenoApp
    let activo: Bool
    @Environment(\.temaApp) private var tema
    @Environment(\.colorScheme) private var esquema

    @ViewBuilder func body(content: Content) -> some View {
        let oscura = esquema == .dark
        switch diseno {
        case .retro:
            let p = PaletaRetro(oscura: oscura)
            content.background(activo ? p.lima : p.papel, in: Circle())
                .overlay { Circle().strokeBorder(p.linea, lineWidth: 1.6) }
        case .horizonte:
            let p = PaletaHorizonte(oscura: oscura)
            content.background(p.superficieSecundaria, in: Circle())
                .overlay { Circle().strokeBorder(activo ? p.acento : p.borde, lineWidth: 1) }
        case .plumon:
            let p = PaletaPlumon(oscura: oscura)
            content.background(p.fondo, in: Circle())
                .overlay { PlumonCajaForma(semilla: 331, grosor: 2.0, radio: 22, irregularidad: 1.7).fill(activo ? p.azul : p.tinta).allowsHitTesting(false) }
        case .terminal:
            let p = tema.paletaTerminal
            content.background(p.superficie)
                .overlay { Rectangle().strokeBorder(activo ? p.azul : p.borde, lineWidth: 1) }
        case .diario:
            let p = tema.paletaDiario
            content.background(p.superficie, in: RoundedRectangle(cornerRadius: 6))
                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(activo ? p.acento(.bermellon) : p.borde.opacity(0.65), lineWidth: 1.2) }
        case .arcade:
            let p = tema.paletaArcade
            content.marcoArcade(p, fondo: p.profunda, borde: activo ? p.cianFormulario : p.borde, paso: 3)
        case .ticket:
            let p = tema.paletaTicket
            content.marcoTicket(p, corte: .esquinas, fondo: p.superficie, borde: activo ? p.acento : p.borde, radio: 6, mordida: 3.5, sombra: false)
        case .plano:
            let p = tema.paletaPlano
            content.placaPlano(p, fondo: p.superficie, borde: activo ? p.cian : p.borde, corte: 5, grosor: 1.3)
        case .clasico:
            content.background(tema.superficie, in: Circle())
                .overlay { Circle().strokeBorder(tema.linea) }
        }
    }
}

struct IndicadorFasesSplits: View {
    let cantidad: Int
    let completas: Int
    let tamano: CGFloat
    let espacio: CGFloat
    let etiqueta: Text
    var proporcionBorde: CGFloat = 0.135
    var tinta: Color? = nil
    @Environment(\.temaApp) private var tema

    var body: some View {
        ViewThatFits(in: .horizontal) {
            puntos(tamano: tamano, espacio: espacio)
            puntos(tamano: tamano * 0.8, espacio: espacio * 0.5)
            HStack(spacing: espacio * 0.5) {
                ForEach(0..<cantidad, id: \.self) { indice in
                    punto(indice, tamano: tamano * 0.8)
                        .aspectRatio(1, contentMode: .fit)
                        .frame(maxWidth: tamano * 0.8, maxHeight: tamano * 0.8)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(etiqueta)
    }

    private func puntos(tamano: CGFloat, espacio: CGFloat) -> some View {
        HStack(spacing: espacio) {
            ForEach(0..<cantidad, id: \.self) { indice in
                punto(indice, tamano: tamano)
                    .frame(width: tamano, height: tamano)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .fixedSize()
    }

    private func punto(_ indice: Int, tamano: CGFloat) -> some View {
        let color = tinta ?? tema.texto
        return Circle()
            .fill(indice < completas ? color : .clear)
            .overlay {
                Circle().strokeBorder(color.opacity(0.85), lineWidth: max(1, tamano * proporcionBorde))
            }
    }
}

struct TiemposSplitsView: View {
    let sesion: SesionSplits?
    @Environment(\.temaApp) private var tema
    @AppStorage("splits.mostrarTiemposEnCuadricula") private var mostrarCuadricula = false
    @Namespace private var cifras
    @State private var detalle: IntentoSplits?
    private var disposicion = MovimientoDisposicion()

    var body: some View {
        Group {
            if let sesion, !sesion.intentos.isEmpty {
                let tiempos = Array(sesion.tiempos.reversed())
                if mostrarCuadricula {
                    PantallaConCabeceraDesplazable {
                        cabecera()
                    } contenido: {
                        CuadriculaTiempos(tiempos: tiempos, geometriaTiempos: cifras,
                                          propiedadesGeometria: disposicion.propiedades, abrirDetalle: abrirDetalle)
                            .padding(.horizontal, 20)
                            .padding(.top, 5)
                            .padding(.bottom, 12)
                    }
                } else {
                    List {
                        cabecera(margenHorizontal: 0).filaCabeceraDesplazable()
                        Section {
                            ForEach(tiempos) { tiempo in
                                TiempoRowView(tiempo: tiempo, mostrarScramble: true, cifras: cifras,
                                              propiedades: disposicion.propiedades) { abrirDetalle(tiempo) }
                                    .tarjetaMovimientoHistorial(tiempo.id, en: cifras, propiedades: disposicion.propiedades)
                                    .listRowBackground(tema.superficie)
                                    .listRowSeparatorTint(tema.linea)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .listSectionSpacing(7)
                    .id(tema)
                    .scrollContentBackground(.hidden)
                    .contentMargins(.top, 0, for: .scrollContent)
                }
            } else {
                PantallaConCabeceraDesplazable(centrarContenido: true) {
                    cabecera()
                } contenido: {
                    TarjetaEstadoVacio(diseno: .clasico).padding(.bottom, 72)
                }
            }
        }
        .animarMovimiento(.contenido, valor: sesion?.intentos.isEmpty ?? true)
        .sheet(item: $detalle) { intento in
            TiempoDetalleView(tiempo: intento.tiempo, categoria: intento.tiempo.categoria ?? sesion?.categoria ?? "",
                              mostrarAccionesClasicasSinEdicion: true)
        }
    }

    private func cabecera(margenHorizontal: CGFloat = 16) -> some View {
        CabeceraTiemposClasica(mostrarCuadricula: mostrarCuadricula,
                               alternarVista: { disposicion.cambiar { mostrarCuadricula.toggle() } },
                               ordenar: {}, eliminar: {}, margenHorizontal: margenHorizontal)
    }

    private func abrirDetalle(_ tiempo: Tiempo) {
        detalle = sesion?.intentos.first { $0.id == tiempo.id }
    }
}

struct EstadisticasSplitsView: View {
    let sesion: SesionSplits?
    @Environment(\.temaApp) private var tema
    @State private var records: [Int: ResultadoPB] = [:]
    @State private var resumen = ResumenEstadisticasPractica()

    var body: some View {
        Group {
            if let sesion, !sesion.intentos.isEmpty {
                lista(sesion)
            } else {
                PantallaConCabeceraDesplazable(centrarContenido: true) {
                    CabeceraEstadisticasClasica()
                } contenido: {
                    TarjetaEstadoVacio(diseno: .clasico, contenido: .estadisticas).padding(.bottom, 72)
                }
            }
        }
        .animarMovimiento(.contenido, valor: sesion?.intentos.isEmpty ?? true)
        .task(id: sesion?.tiempos) {
            records = [:]
            resumen = ResumenEstadisticasPractica()
            let tiempos = sesion?.tiempos ?? []
            guard !tiempos.isEmpty else { return }
            let calculo = Task.detached {
                let resumen = ResumenEstadisticasPractica(tiempos: tiempos)
                var records = [3: PBmo3(tiempos: tiempos)]
                for cantidad in ventanasAoEstadisticas {
                    if Task.isCancelled { break }
                    records[cantidad] = PBavg(tiempos: tiempos, cantidad: cantidad)
                }
                return (resumen, records)
            }
            let resultados = await withTaskCancellationHandler { await calculo.value } onCancel: { calculo.cancel() }
            guard !Task.isCancelled else { return }
            (resumen, records) = resultados
        }
    }

    private func lista(_ sesion: SesionSplits) -> some View {
        List {
            ResumenEstadisticasClasico(tiempos: sesion.tiempos, resumen: resumen)
            bloque("Promedios actuales", icono: "chart.line.uptrend.xyaxis", tipo: .promedios) {
                TiemposActualesView(actual: sesion.tiempos, resumen: resumen, categoria: sesion.categoria)
            }
            bloque("Récords personales", icono: "trophy.fill", tipo: .records) {
                TiemposPBView(records: records, desviacion: resumen.desviacion, categoria: sesion.categoria)
            }
            if !sesion.intentosComparables.isEmpty {
                parciales(sesion)
            }
            bloque("Progreso", icono: "chart.xyaxis.line", tipo: .progreso) {
                GraficoProgresoEstadistico(actual: sesion.tiempos, revision: 0, estilo: tema.estilo(.progreso), temaApp: tema)
            }
        }
        .listStyle(.insetGrouped)
        .contentMargins(.top, 0, for: .scrollContent)
        .id(tema)
        .scrollContentBackground(.hidden)
    }

    private func bloque<Contenido: View>(_ titulo: LocalizedStringKey, icono: String, tipo: BloqueTema,
                                         @ViewBuilder contenido: () -> Contenido) -> some View {
        let estilo = tema.estilo(tipo)
        return Section {
            contenido()
                .listRowBackground(FondoBloqueEstadistico(estilo: estilo))
                .listRowSeparator(.hidden)
        } header: {
            EncabezadoBloqueEstadistico(titulo: titulo, sistema: icono, estilo: estilo)
        }
    }

    private func parciales(_ sesion: SesionSplits) -> some View {
        bloque("Por fase", icono: "stopwatch", tipo: .promedios) {
            ResultadosPorFaseSplits(sesion: sesion).padding(.vertical, 8)
        }
    }
}
