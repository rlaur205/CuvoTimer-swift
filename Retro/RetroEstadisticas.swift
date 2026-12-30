import SwiftUI
import Charts

struct RetroEstadisticas: View {
    @ObservedObject var vm: RubikViewModel
    @State private var seleccionado: SeleccionPromedio?

    var body: some View {
        RetroContenidoEstadisticas(tiempos: vm.sesionActual.tiempos, categoria: vm.sesionActual.categoria,
                                    resumenTiempos: vm.resumenEstadistico, mejores: vm.recordsEstadisticos,
                                    abrirPromedio: { seleccionado = $0 })
            .hojaPromedio(item: $seleccionado) { RetroListaPromedio(vm: vm, seleccion: $0) }
            .task(id: vm.revisionEstadisticas) { await vm.cargarRecordsEstadisticos() }
    }
}

struct RetroContenidoEstadisticas: View {
    let tiempos: [Tiempo]
    let categoria: String
    let resumenTiempos: ResumenEstadisticasPractica
    let mejores: [Int: ResultadoPB]
    var antesDeProgreso: AnyView? = nil
    var abrirPromedio: ((SeleccionPromedio) -> Void)? = nil
    @Environment(\.retro) private var paleta
    private var movimiento = Movimiento()

    private let cantidades = [3] + ventanasAoEstadisticas

    var body: some View {
        PantallaRetro(margenSuperior: 13) {
            EncabezadoRetro(titulo: "Estadísticas") {
                if !categoria.isEmpty { SelloRetro(texto: Text(categoria), color: paleta.lavanda) }
            }
            if !tiempos.isEmpty {
                resumen.transition(movimiento.transicion(RespuestaMovimiento.elemento))
                promedios.transition(movimiento.transicion(RespuestaMovimiento.elemento))
                records.transition(movimiento.transicion(RespuestaMovimiento.elemento))
                antesDeProgreso
                progreso.transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .overlay {
            if tiempos.isEmpty {
                TarjetaEstadoVacio(diseno: .retro, contenido: .estadisticas)
                    .padding(.top, 72)
                    .padding(.bottom, 52)
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .animarMovimiento(.estructura, valor: tiempos.isEmpty)
    }

    private var resumen: some View {
        SeccionRetro(titulo: nil, color: paleta.lima, tituloDestacado: true) {
            cuadricula {
                metrica("Solves", valor: "\(tiempos.count)", estiloValor: .title3)
                metrica("Media", valor: EstiloVisual.promedio(resumenTiempos.media, formato: .compacto))
                metrica("Mejor tiempo", valor: resumenTiempos.mejor?.texto(largo: false, formato: .compacto) ?? "—")
                metrica("Peor tiempo", valor: resumenTiempos.peor?.texto(largo: false, formato: .compacto) ?? "—")
            }
        }
    }

    private var promedios: some View {
        SeccionRetro(titulo: "PROMEDIOS ACTUALES", color: paleta.amarillo, tituloDestacado: true) {
            cuadricula {
                metrica("Último", valor: tiempos.last?.texto(largo: false, formato: .compacto) ?? "—")
                ForEach(cantidades, id: \.self) { cantidad in
                    let resultado = resumenTiempos.actuales[cantidad] ?? .insuficiente
                    let ventana = resultado != .insuficiente ? Array(tiempos.suffix(cantidad)) : []
                    promedio(cantidad, resultado: resultado, resoluciones: ventana, esRecord: false)
                }
            }
        }
    }

    private var records: some View {
        SeccionRetro(titulo: "RÉCORDS PERSONALES", color: paleta.lavanda, tituloDestacado: true) {
            cuadricula {
                ForEach(cantidades, id: \.self) { cantidad in
                    let pb = mejores[cantidad] ?? .insuficiente
                    promedio(cantidad, resultado: pb.resultado, resoluciones: pb.tiempos, esRecord: true)
                }
                metrica("Desviación", valor: resumenTiempos.desviacion)
            }
        }
    }

    private var progreso: some View {
        let puntos = grafica(tiempos: tiempos)
        return SeccionRetro(titulo: "PROGRESO", color: paleta.menta, tituloDestacado: true) {
            if puntos.isEmpty {
                Text("Aún no hay tiempos válidos para graficar.").font(.subheadline)
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            } else {
                Chart(puntos) { punto in
                    LineMark(x: .value("Resolución", punto.indice), y: .value("Segundos", punto.value))
                        .lineStyle(StrokeStyle(lineWidth: 2))
                        .foregroundStyle(paleta.oscura ? paleta.menta : paleta.tinta)
                    PointMark(x: .value("Resolución", punto.indice), y: .value("Segundos", punto.value))
                        .symbolSize(22)
                        .foregroundStyle(paleta.oscura ? paleta.lima : paleta.tinta)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxisLabel("Resolución")
                .chartYAxisLabel("Segundos")
                .frame(height: 178)
                .accessibilityLabel("Gráfica de progreso")
                .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .animarMovimiento(.estructura, valor: puntos.isEmpty)
    }

    private func cuadricula<Contenido: View>(@ViewBuilder _ contenido: () -> Contenido) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8, content: contenido)
    }

    private func promedio(_ cantidad: Int, resultado: ResultadoPromedio, resoluciones: [Tiempo], esRecord: Bool) -> some View {
        let tipo: TipoPromedioEstadistico = cantidad == 3 ? .mo3 : .ao(cantidad)
        let titulo = tipo.titulo
        let valor = EstiloVisual.promedio(resultado, formato: .compacto)

        return Group {
            if resoluciones.isEmpty {
                metrica(titulo, valor: valor)
            } else {
                Button {
                    abrirPromedio?(SeleccionPromedio(promedio: tipo, tiempos: resoluciones, resultado: resultado, esRecord: esRecord))
                } label: {
                    metrica(titulo, valor: valor, detalle: true)
                }
                .buttonStyle(PulsacionPlana())
                .accessibilityHint("Muestra los tiempos del promedio")
            }
        }
    }

    private func metrica(
        _ titulo: String, valor: String, detalle: Bool = false, estiloValor: Font.TextStyle = .title
    ) -> some View {
        let titulos = ["Solves", "Media", "Mejor tiempo", "Peor tiempo", "Último", "Mo3", "Ao5", "Ao12", "Ao25", "Ao50", "Ao100", "Ao200", "Ao500", "Ao1000", "Desviación"]
        let colores: [Color] = [
            paleta.lima, paleta.amarillo, paleta.menta, paleta.coral,
            paleta.naranja, paleta.lavanda,
            Color(red: 0.67, green: 0.83, blue: 0.97),
            Color(red: 0.98, green: 0.72, blue: 0.77),
            Color(red: 0.76, green: 0.88, blue: 0.68),
            Color(red: 0.94, green: 0.80, blue: 0.62)
        ]
        let fondo = colores[(titulos.firstIndex(of: titulo) ?? 0) % colores.count]

        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 3) {
                Text(LocalizedStringKey(titulo)).font(.subheadline.weight(.bold))
                    .foregroundStyle(paleta.tinta)
                Spacer(minLength: 0)
                if detalle {
                    Image(systemName: "arrow.up.right").font(.caption2.weight(.bold)).accessibilityHidden(true)
                }
            }
            Text(valor)
                .font(.system(estiloValor, design: .monospaced, weight: .black))
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .sustituirContenido(alCambiar: valor)
        }
        .foregroundStyle(paleta.tinta)
        .padding(8)
        .frame(maxWidth: .infinity, minHeight: 55, alignment: .leading)
        .cajaRetro(fondo, radio: 10, desplazamiento: 1.5)
        .accessibilityElement(children: .combine)
    }
}


private struct RetroListaPromedio: View {
    let vm: RubikViewModel
    let seleccion: SeleccionPromedio

    private var promedio: TipoPromedioEstadistico { seleccion.promedio }
    private var tiempos: [Tiempo] { seleccion.tiempos }
    @Environment(\.retro) private var paleta
    @Environment(\.locale) private var locale
    @Environment(\.cerrarHojaTerminal) private var cerrar
    @State private var seleccionado: Tiempo?


    var body: some View {
        HojaPromedioAjustada(margenHorizontal: 17) {
            CabeceraHojaPromedio(extremos: seleccion.extremos, diseno: .retro) {
                if promedio.modoCompartir != nil {
                    IconoBotonRetro(
                        titulo: "Compartir promedio",
                        icono: "square.and.arrow.up",
                        relleno: paleta.menta,
                        accion: compartir
                    )
                    .accessibilityIdentifier("compartir-promedio")
                }
            } titulo: {
                Text(verbatim: promedio.titulo)
                    .font(.title2.weight(.black))
            } cerrar: {
                IconoBotonRetro(titulo: "Listo", icono: "checkmark", relleno: paleta.amarillo) { cerrar() }
                    .accessibilityIdentifier("cerrar-promedio")
            }
        } contenido: {
            LazyVStack(alignment: .leading, spacing: 17) {
                ForEach(tiempos.reversed()) { tiempo in
                    RetroFilaTiempo(tiempo: tiempo) { seleccionado = tiempo }
                }
            }
        } fondo: {
            paleta.fondo
        }
        .foregroundStyle(paleta.texto)
        .entradaPanelMovimiento()
        .accessibilityAction(.escape) { cerrar() }
        .sheet(item: $seleccionado) { tiempo in
            RetroDetalleTiempo(vm: vm, original: tiempo, soloLectura: true)
        }
    }

    private func compartir() {
        guard let modo = promedio.modoCompartir else { return }
        switch modo {
        case .imagen:
            guard let imagen = GeneradorImagenPromedio.renderizar(
                seleccion: seleccion,
                categoria: vm.sesionActual.categoria,
                estilo: .retro(paleta),
                locale: locale
            ) else { return }
            let valor = EstiloVisual.promedio(seleccion.resultado)
            let titulo = "\(promedio.titulo) \(valor) · \(vm.sesionActual.categoria) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo)

        case .texto:
            guard case .ao(let cantidad) = promedio else { return }
            let texto = ExportadorTextoPromedio.generar(
                cantidad: cantidad,
                tiempos: tiempos,
                resultado: seleccion.resultado
            )
            PresentadorCompartir.compartir(texto: texto)
        }
    }

}
