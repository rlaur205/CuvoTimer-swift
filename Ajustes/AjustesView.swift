import SwiftUI

struct AjustesView: View {
    let vm: RubikViewModel?
    let varianteSplits: Binding<VarianteHorizonte>?
    @EnvironmentObject private var cuenta: CuentaViewModel
    @State private var mostrarCuenta = false
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    @AppStorage(AparienciaDiseno.claveDiseno) private var disenoApp: DisenoApp = .clasico
    @State private var mostrarSelectorTema = false
    @State private var mostrarExportador = false
    @State private var mostrarImportador = false
    @AppStorage(AjustesInicioCronometro.claveInspeccion)
    private var inspeccionActivada = AjustesInicioCronometro.inspeccionPredeterminada
    @AppStorage(AjustesInicioCronometro.claveOcultarTiempo)
    private var ocultarTiempo = AjustesInicioCronometro.ocultarTiempoPredeterminado
    private var vibracion = PreferenciasVibracionCronometro()
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar)
    private var mantenerParaIniciar = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera)
    private var tiempoEspera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble)
    private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveMostrarScramble)
    private var mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer)
    private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer)
    private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble)
    private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada
    @AppStorage(AparienciaDiseno.claveVariantePlano) private var variantePlano: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteTicket) private var varianteTicket: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteArcade) private var varianteArcade: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteDiario) private var varianteDiario: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteTerminal) private var varianteTerminal: VarianteHorizonte = .sistema
    @Environment(\.temaApp) private var temaApp
    private var movimiento = Movimiento()

    init(vm: RubikViewModel? = nil, varianteSplits: Binding<VarianteHorizonte>? = nil) {
        self.vm = vm
        self.varianteSplits = varianteSplits
        if varianteSplits != nil {
            _inspeccionActivada = AppStorage(wrappedValue: AjustesInicioCronometro.inspeccionPredeterminada, "splits.inspeccion")
            _ocultarTiempo = AppStorage(wrappedValue: AjustesInicioCronometro.ocultarTiempoPredeterminado,
                                        AjustesInicioCronometro.claveOcultarTiempo, store: preferenciasSuperficieSplits)
            _mantenerParaIniciar = AppStorage(wrappedValue: AjustesInicioCronometro.mantenerPredeterminado, "splits.mantener")
            _tiempoEspera = AppStorage(wrappedValue: AjustesInicioCronometro.esperaPredeterminada, "splits.espera")
            _tamanoScramble = AppStorage(wrappedValue: AjustesInicioCronometro.tamanoScramblePredeterminado, "splits.tamanoScramble")
            _mostrarScramble = AppStorage(wrappedValue: AjustesInicioCronometro.mostrarScramblePredeterminado, "splits.mostrarMezcla")
            _tamanoTimer = AppStorage(wrappedValue: AjustesInicioCronometro.tamanoTimerPredeterminado, "splits.tamanoTimer")
        }
    }

    private var esperaConfigurada: Binding<Double> {
        Binding(
            get: { AjustesInicioCronometro.esperaValida(tiempoEspera) },
            set: { tiempoEspera = AjustesInicioCronometro.esperaValida($0) }
        )
    }

    private var tamanoTimerConfigurado: Binding<Double> {
        Binding(
            get: { AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) },
            set: { tamanoTimer = AjustesInicioCronometro.tamanoTimerValido($0) }
        )
    }

    var body: some View {
        ContenedorNavegacionOpcional(omitirPila: temaApp.esTerminal || temaApp.esDiario) {
            Group {
                if temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano {
                    AjustesDesplazables(
                        separacion: 20,
                        margenes: EdgeInsets(top: margenAntesDeCuenta, leading: 16, bottom: 78, trailing: 16),
                        muestraIndicadores: false
                    ) {
                        cabeceraTematica
                    } contenido: {
                        secciones
                    }
                } else {
                    ListaAjustesClasica {
                        secciones
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background {
                if temaApp.esPlano { FondoPlano(paleta: temaApp.paletaPlano).ignoresSafeArea() }
                else if temaApp.esTicket { FondoTicket(paleta: temaApp.paletaTicket).ignoresSafeArea() }
                else if temaApp.esArcade { FondoArcade(paleta: temaApp.paletaArcade).ignoresSafeArea() }
                else if temaApp.esDiario { Color.clear }
                else { temaApp.fondo.ignoresSafeArea() }
            }
            .foregroundStyle(temaApp.texto)
            .toolbar(.hidden, for: .navigationBar)
            .tint(temaApp.acento)
            .fondoNavegacion(temaApp)
        }
        .sheet(isPresented: $mostrarSelectorTema) {
            TemaSelectorView(diseno: disenoApp)
                .entradaPanelMovimiento(habilitada: disenoApp != .clasico && disenoApp != .retro)
        }
        .pantallaOHoja(presentada: $mostrarCuenta, pantallaCompleta: true) {
            CuentaView(diseno: disenoApp)
        }
        .hojaTerminal(presentada: $mostrarExportador, tema: temaApp) {
            if let vm { ExportarTiemposView(vm: vm, diseno: disenoApp) }
        }
        .hojaTerminal(presentada: $mostrarImportador, tema: temaApp) {
            if let vm { ImportarTiemposView(vm: vm, diseno: disenoApp) }
        }
    }

    @ViewBuilder
    private var cabeceraTematica: some View {
        if temaApp.esTerminal {
            PestanaTerminal(titulo: Text("Ajustes"), rellenoVerticalTab: 13) {}
        } else if temaApp.esPlano {
            CabeceraPlano(titulo: "Ajustes", mostrarDivisor: false, margenSuperior: 13) {}
        } else if temaApp.esTicket {
            CabeceraTicket(titulo: "Ajustes", margenSuperior: 13, mostrarDivisor: false) {}
        } else if temaApp.esArcade {
            CabeceraArcade(titulo: "Ajustes", margenSuperior: 13) {}
        } else if temaApp.esDiario {
            CabeceraDiario(titulo: "Ajustes", mostrarLineaRegistro: false, margenSuperior: 13) {}
        }
    }

    private var margenAntesDeCuenta: CGFloat {
        if temaApp.esArcade { return 6 }
        if temaApp.esTerminal { return 13 }
        if temaApp.esDiario { return 8 }
        if temaApp.esTicket { return 10 }
        if temaApp.esPlano { return 12 }
        return 5
    }

    @ViewBuilder
    private var secciones: some View {
        if varianteSplits == nil {
        SeccionAjustes(titulo: "CUENTA", acento: temaApp.acento, separacion: 8, espacioLista: 3) {
            Button { mostrarCuenta = true } label: {
                if temaApp.esTerminal {
                    filaCuentaTerminal
                } else if temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano {
                    HStack(spacing: 12) {
                        GlifoTerminal(sistema: "person.crop.circle", tamano: 20)
                        if let nombre = cuenta.usuario?.username {
                            Text(nombre)
                        } else {
                            Text(cuenta.usuario == nil ? "Iniciar sesión" : "Completar perfil")
                        }
                        Spacer()
                        GlifoTerminal(sistema: "chevron.right", tamano: 12)
                            .foregroundStyle(temaApp.paletaDiario.secundario)
                    }
                    .font(temaApp.esPlano ? FuentePlano.titulo(16) : .system(size: 16, weight: .semibold))
                    .padding(.horizontal, 16)
                    .frame(minHeight: 52)
                    .contentShape(Rectangle())
                } else {
                    HStack {
                        if let usuario = cuenta.usuario {
                            Label {
                                if let nombre = usuario.username {
                                    Text(nombre)
                                } else {
                                    Text("Completar perfil")
                                }
                            } icon: {
                                Image(systemName: "person.crop.circle")
                            }
                        } else {
                            Label("Iniciar sesión", systemImage: "person.crop.circle")
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(temaApp.texto.opacity(0.4))
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(temaApp.texto)
                }
            }
            .buttonStyle(PulsacionPlana())
            .accessibilityIdentifier("abrir-cuenta")
            .filaTema(temaApp)
        }
        }
        AparienciaSeccion(varianteSplits: varianteSplits) {
            mostrarSelectorTema = true
        }
        TextoSeccion(
            mostrarScramble: $mostrarScramble,
            tamanoScramble: $tamanoScramble,
            fuenteScramble: $fuenteScramble,
            muestraFuenteScramble: varianteSplits == nil
        )
        TemporizadorSeccion(
            inspeccionActivada: $inspeccionActivada,
            ocultarTiempo: $ocultarTiempo,
            tamanoTimer: tamanoTimerConfigurado,
            fuenteTimer: $fuenteTimer,
            mantenerParaIniciar: $mantenerParaIniciar,
            tiempoEspera: esperaConfigurada,
            muestraFuenteTimer: varianteSplits == nil,
            muestraVibracion: varianteSplits == nil
        )
        if varianteSplits == nil {
        DatosSeccion(
            abrirExportador: { mostrarExportador = true },
            abrirImportador: { mostrarImportador = true }
        )
        AcercaDeSeccion(version: AjustesInformacionApp.version,
                        restablecer: restablecerAjustes)
        }
    }

    private func restablecerAjustes() {
        withAnimation(movimiento.animacion(.contenido, alternativa: .easeInOut(duration: 0.2))) {
            inspeccionActivada = AjustesInicioCronometro.inspeccionPredeterminada
            ocultarTiempo = AjustesInicioCronometro.ocultarTiempoPredeterminado
            vibracion.restablecer()
            mantenerParaIniciar = AjustesInicioCronometro.mantenerPredeterminado
            tiempoEspera = AjustesInicioCronometro.esperaPredeterminada
            tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
            mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
            tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
            fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
            fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada
        }
    }

    private var filaCuentaTerminal: some View {
        let paleta = temaApp.paletaTerminal
        return HStack(spacing: 12) {
            GlifoTerminal(sistema: "person.crop.circle", tamano: 18)
                .foregroundStyle(paleta.azul)
                .frame(width: 34, height: 34)
                .background(paleta.fondo)
                .overlay { Rectangle().strokeBorder(paleta.azul, lineWidth: 1) }
                .accessibilityHidden(true)
            if let usuario = cuenta.usuario {
                if let nombre = usuario.username {
                    Text(nombre)
                } else {
                    Text("Completar perfil")
                }
            } else {
                Text("Iniciar sesión")
            }
            Spacer(minLength: 8)
            GlifoTerminal(sistema: "chevron.right", tamano: 14)
                .foregroundStyle(paleta.secundario)
        }
        .font(TerminalFuente.seminegrita.font(14.5))
        .foregroundStyle(paleta.texto)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }
}

struct ListaAjustesClasica<Contenido: View>: View {
    @Environment(\.temaApp) private var tema
    @ViewBuilder let contenido: () -> Contenido

    var body: some View {
        List {
            Section {
            } header: {
                CabeceraPrincipalClasica(titulo: "Ajustes", margenHorizontal: 0, margenSuperior: 13, margenInferior: 3, alturaMinima: 0) { EmptyView() }
                    .textCase(nil)
                    .foregroundStyle(tema.texto)
            }
            .listRowInsets(EdgeInsets())
            .listSectionSpacing(0)
            contenido()
        }
        .listStyle(.insetGrouped)
        .contentMargins(.top, 0, for: .scrollContent)
        .id(tema)
    }
}

struct SeccionAjustes<Filas: View>: View {
    let titulo: LocalizedStringKey
    let acento: Color
    var separacion: CGFloat = 10
    var tintaDiario: PaletaDiario.Tinta = .bermellon
    var espacioLista: CGFloat? = nil
    @ViewBuilder var filas: () -> Filas
    @Environment(\.temaApp) private var tema

    var body: some View {
        if tema.esTerminal {
            VStack(spacing: separacion) {
                EncabezadoPanelTerminal(titulo: titulo, acento: acento, alturaMinima: 42)
                VStack(spacing: 0, content: filas)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .panelTerminal(tema.paletaTerminal)
            }
        } else if tema.esPlano {
            let paleta = tema.paletaPlano
            VStack(spacing: separacion) {
                CotaPlano(titulo: titulo, color: acento, fondoSolido: true)
                VStack(spacing: 0, content: filas)
                    .font(FuentePlano.titulo(15))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .placaPlano(paleta, corte: 10)
                    .toggleStyle(InterruptorPlano())
            }
        } else if tema.esTicket {
            let paleta = tema.paletaTicket
            let tinta: PaletaTicket.Tinta = switch tintaDiario {
            case .esmeralda: .teal
            case .cobalto: .indigo
            case .ciruela: .violeta
            case .ocre: .oro
            default: .coral
            }
            VStack(spacing: separacion) {
                CorteSeccionTicket(titulo: titulo, tinta: tinta)
                VStack(spacing: 0, content: filas)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .marcoTicket(paleta, radio: 14)
                    .toggleStyle(InterruptorTicket())
            }
        } else if tema.esArcade {
            let paleta = tema.paletaArcade
            let tinta: PaletaArcade.Tinta = switch tintaDiario {
            case .esmeralda: .verde
            case .cobalto: .cian
            case .ciruela, .ocre: .amarillo
            default: .amarillo
            }
            VStack(spacing: separacion) {
                SelloArcade(titulo: titulo, tinta: tinta)
                VStack(spacing: 0, content: filas)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .marcoArcade(paleta, paso: 5, doble: true, sombra: CGSize(width: 2, height: 4))
                    .toggleStyle(InterruptorArcade(paleta: paleta))
            }
        } else if tema.esDiario {
            VStack(spacing: separacion) {
                EncabezadoSeccionDiario(titulo: titulo, tinta: tintaDiario, mostrarReglas: false)
                VStack(spacing: 0, content: filas)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .recorteDiario(tema.paletaDiario, radio: 8, doble: true)
                    .toggleStyle(InterruptorDiario(paleta: tema.paletaDiario, tinta: tintaDiario))
            }
        } else {
            Section(content: filas, header: { Text(titulo) })
                .listSectionSpacing(espacioLista.map { .custom($0) } ?? .default)
        }
    }
}

extension View {
    @ViewBuilder
    func filaAjustes(_ tema: TemaApp) -> some View {
        if tema.esTerminal {
            padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .bottom) { tema.paletaTerminal.divisor.frame(height: 1) }
        } else if tema.esPlano {
            padding(.horizontal, 16).padding(.vertical, 13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .bottom) {
                    ReglaPlano(borde: tema.paletaPlano.bordeSuave, acento: tema.paletaPlano.bordeSuave)
                        .frame(height: 4).padding(.horizontal, 15)
                }
        } else if tema.esTicket {
            padding(.horizontal, 15)
                .padding(.vertical, 13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .bottom) { PerforacionTicket(color: tema.linea.opacity(0.48)).padding(.horizontal, 14) }
        } else if tema.esArcade {
            padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .bottom) { tema.linea.opacity(0.45).frame(height: 1).padding(.horizontal, 16) }
        } else if tema.esDiario {
            padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .bottom) { tema.paletaDiario.regla.frame(height: 1).padding(.horizontal, 16) }
        } else {
            filaTema(tema)
        }
    }
}

#Preview("Ajustes") {
    AjustesView(vm: RubikViewModel())
        .environmentObject(CuentaViewModel())
}
