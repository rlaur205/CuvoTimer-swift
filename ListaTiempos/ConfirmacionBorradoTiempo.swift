import SwiftUI
import UIKit

enum EstiloBorradoTiempo {
    case clasico, retro, horizonte, plumon, terminal, diario, arcade, ticket, plano

    init(tema: TemaApp) {
        if tema.esTerminal { self = .terminal }
        else if tema.esDiario { self = .diario }
        else if tema.esArcade { self = .arcade }
        else if tema.esTicket { self = .ticket }
        else if tema.esPlano { self = .plano }
        else { self = .clasico }
    }
}

extension View {
    func confirmacionBorradoTiempo(
        presentada: Binding<Bool>,
        valor: String,
        estilo: EstiloBorradoTiempo,
        eliminar: @escaping () -> Void
    ) -> some View {
        confirmacionBorrado(
            presentada: presentada, estilo: estilo, titulo: "Eliminar \(valor)", eliminar: eliminar
        )
    }

    func confirmacionBorradoTodos(
        presentada: Binding<Bool>,
        sesion: String,
        estilo: EstiloBorradoTiempo,
        eliminar: @escaping () -> Void
    ) -> some View {
        confirmacionBorrado(
            presentada: presentada, estilo: estilo, titulo: "Eliminar Tiempos",
            mensaje: "Se eliminarán todos los tiempos de \(sesion).", eliminar: eliminar
        )
    }

    func confirmacionAccion(
        presentada: Binding<Bool>,
        estilo: EstiloBorradoTiempo,
        titulo: LocalizedStringKey,
        mensaje: LocalizedStringKey? = nil,
        accionTitulo: LocalizedStringKey = "Eliminar",
        confirmar: @escaping () -> Void
    ) -> some View {
        confirmacionBorrado(
            presentada: presentada, estilo: estilo, titulo: titulo, mensaje: mensaje,
            accionTitulo: accionTitulo, eliminar: confirmar
        )
    }

    private func confirmacionBorrado(
        presentada: Binding<Bool>,
        estilo: EstiloBorradoTiempo,
        titulo: LocalizedStringKey,
        mensaje: LocalizedStringKey? = nil,
        accionTitulo: LocalizedStringKey = "Eliminar",
        eliminar: @escaping () -> Void
    ) -> some View {
        background {
            PresentadorBorradoTiempo(
                presentada: presentada, estilo: estilo, titulo: titulo, mensaje: mensaje,
                accionTitulo: accionTitulo, eliminar: eliminar
            )
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
        }
        .interactiveDismissDisabled(presentada.wrappedValue)
    }
}

private struct PresentadorBorradoTiempo: UIViewControllerRepresentable {
    @Binding var presentada: Bool
    let estilo: EstiloBorradoTiempo
    let titulo: LocalizedStringKey
    let mensaje: LocalizedStringKey?
    let accionTitulo: LocalizedStringKey
    let eliminar: () -> Void
    @Environment(\.self) private var entorno

    func makeUIViewController(context: Context) -> UIViewController {
        let ancla = UIViewController()
        ancla.view.isUserInteractionEnabled = false
        ancla.view.backgroundColor = .clear
        return ancla
    }

    func makeCoordinator() -> Coordinador { Coordinador() }

    func updateUIViewController(_ ancla: UIViewController, context: Context) {
        let coordinador = context.coordinator
        coordinador.actualizar = { [weak ancla, weak coordinador] in
            guard let ancla, let coordinador, ancla.viewIfLoaded?.window != nil else { return }
            guard presentada else {
                coordinador.cerrar()
                return
            }
            guard coordinador.dialogo == nil, !coordinador.cerrando else { return }

            let finalizar: (Bool) -> Void = { [weak coordinador] confirmado in
                coordinador?.cerrar {
                    presentada = false
                    if confirmado { eliminar() }
                }
            }
            let aviso = ConfirmacionBorradoTiempo(
                estilo: estilo, titulo: titulo, mensaje: mensaje, accionTitulo: accionTitulo,
                cancelar: { finalizar(false) },
                eliminar: { finalizar(true) }
            )
            .environment(\.self, entorno)
            let contenido = UIHostingController(rootView: aviso)
            contenido.view.backgroundColor = .clear

            let dialogo = UIViewController()
            dialogo.modalPresentationStyle = .overFullScreen
            dialogo.view.backgroundColor = .clear
            dialogo.view.accessibilityViewIsModal = true
            let desenfoque = UIVisualEffectView(effect: nil)
            desenfoque.isUserInteractionEnabled = false
            dialogo.view.addSubview(desenfoque)
            dialogo.addChild(contenido)
            dialogo.view.addSubview(contenido.view)
            contenido.didMove(toParent: dialogo)

            for vista in [desenfoque, contenido.view!] {
                vista.translatesAutoresizingMaskIntoConstraints = false
                NSLayoutConstraint.activate([
                    vista.leadingAnchor.constraint(equalTo: dialogo.view.leadingAnchor),
                    vista.trailingAnchor.constraint(equalTo: dialogo.view.trailingAnchor),
                    vista.topAnchor.constraint(equalTo: dialogo.view.topAnchor),
                    vista.bottomAnchor.constraint(equalTo: dialogo.view.bottomAnchor),
                ])
            }
            coordinador.dialogo = dialogo
            ancla.present(dialogo, animated: false) { [weak coordinador, weak dialogo] in
                guard let coordinador, let dialogo, coordinador.dialogo === dialogo, !coordinador.cerrando else { return }
                let animador = UIViewPropertyAnimator(duration: 1, curve: .linear) {
                    desenfoque.effect = UIBlurEffect(style: .systemUltraThinMaterial)
                }
                coordinador.animadorDesenfoque = animador
                animador.startAnimation()
                animador.pauseAnimation()
                animador.fractionComplete = 0.48
            }
        }
        DispatchQueue.main.async { coordinador.actualizar?() }
    }

    static func dismantleUIViewController(_ ancla: UIViewController, coordinator: Coordinador) {
        coordinator.actualizar = nil
        coordinator.cerrar()
    }

    @MainActor
    final class Coordinador {
        weak var dialogo: UIViewController?
        var animadorDesenfoque: UIViewPropertyAnimator?
        var actualizar: (() -> Void)?
        var cerrando = false

        func cerrar(alCerrar: (() -> Void)? = nil) {
            guard let dialogo, !cerrando else { return }
            cerrando = true
            dialogo.dismiss(animated: false) { [weak self] in
                self?.animadorDesenfoque?.stopAnimation(true)
                self?.animadorDesenfoque = nil
                self?.dialogo = nil
                self?.cerrando = false
                alCerrar?()
            }
        }
    }
}

private struct ConfirmacionBorradoTiempo: View {
    let estilo: EstiloBorradoTiempo
    let titulo: LocalizedStringKey
    let mensaje: LocalizedStringKey?
    let accionTitulo: LocalizedStringKey
    let cancelar: () -> Void
    let eliminar: () -> Void

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    var body: some View {
        ZStack {
            Color.black.opacity(0.27)
                .ignoresSafeArea()
                .onTapGesture(perform: cancelar)
                .accessibilityHidden(true)

            marcoTarjeta(VStack(alignment: .leading, spacing: 14) {
                Text(titulo)
                    .font(tipografia(titulo: true))
                    .foregroundStyle(tinta)
                    .accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
                detalleGrafico
                    .accessibilityHidden(true)
                if let mensaje {
                    Text(mensaje)
                        .font(tipografia(titulo: false))
                        .foregroundStyle(tinta)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 10) {
                    accion("Cancelar", destructiva: false, ejecutar: cancelar)
                    accion(accionTitulo, destructiva: true, ejecutar: eliminar)
                }
            }
            .padding(20)
            .frame(maxWidth: 340))
            .padding(.horizontal, 20)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, cancelar)
        }
        .ignoresSafeArea()
    }

    private func tipografia(titulo: Bool) -> Font {
        switch estilo {
        case .clasico: .system(size: titulo ? 22 : 16, weight: titulo ? .semibold : .medium)
        case .retro: .system(size: titulo ? 24 : 14, weight: .black, design: .monospaced)
        case .horizonte: .system(size: titulo ? 25 : 14, weight: .semibold, design: titulo ? .serif : .default)
        case .plumon: .system(size: titulo ? 24 : 14, weight: .bold, design: .rounded)
        case .terminal: TerminalFuente.negrita.font(titulo ? 22 : 14)
        case .diario: FuenteDiario.negrita.font(titulo ? 24 : 15)
        case .arcade: FuenteArcade.pixel(titulo ? 19 : 12)
        case .ticket: FuenteTicket.titulo(titulo ? 26 : 16)
        case .plano: FuentePlano.titulo(titulo ? 24 : 15)
        }
    }

    private var tinta: Color {
        switch estilo {
        case .clasico: .primary
        case .retro: retro.texto
        case .horizonte: horizonte.texto
        case .plumon: plumon.tinta
        default: tema.texto
        }
    }

    @ViewBuilder private var detalleGrafico: some View {
        switch estilo {
        case .terminal: tema.paletaTerminal.borde.frame(height: 1)
        case .diario: RegistroDiario(paleta: tema.paletaDiario)
        case .ticket: PerforacionTicket(color: tema.paletaTicket.borde)
        default: EmptyView()
        }
    }

    private func accion(_ titulo: LocalizedStringKey, destructiva: Bool, ejecutar: @escaping () -> Void) -> some View {
        Button(role: destructiva ? .destructive : .cancel, action: ejecutar) {
            marcoAccion(Text(titulo)
                .font(tipografia(titulo: false))
                .foregroundStyle(tintaAccion(destructiva))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 5)
                .frame(maxWidth: .infinity, minHeight: 44), destructiva: destructiva)
                .contentShape(Rectangle())
        }
        .buttonStyle(PulsacionPlana())
    }

    private func tintaAccion(_ destructiva: Bool) -> Color {
        switch estilo {
        case .clasico: destructiva ? EstiloVisual.peligro : tema.acento
        case .retro: retro.tinta
        case .horizonte: destructiva ? horizonte.peligro.textoContraste : horizonte.texto
        case .plumon: destructiva ? plumon.rojo : plumon.azul
        case .terminal: destructiva ? tema.paletaTerminal.rojo : tinta
        case .diario: destructiva ? tema.paletaDiario.sobre(.bermellon) : tinta
        case .arcade: destructiva ? tema.paletaArcade.tinta(.rojo).textoContraste : tinta
        case .ticket: destructiva ? tema.paletaTicket.tinta(.coral).textoContraste : tinta
        case .plano: destructiva ? tema.paletaPlano.coral.textoContraste : tinta
        }
    }

    @ViewBuilder private func marcoTarjeta<V: View>(_ vista: V) -> some View {
        switch estilo {
        case .clasico:
            let forma = RoundedRectangle(cornerRadius: 25, style: .continuous)
            vista.background(Color(uiColor: .secondarySystemBackground).opacity(0.90), in: forma)
                .overlay { forma.strokeBorder(.primary.opacity(0.13), lineWidth: 1) }
        case .retro:
            vista.cajaRetro(retro.papel, radio: 16, desplazamiento: 4, grosor: 2)
        case .horizonte:
            let forma = RoundedRectangle(cornerRadius: 18)
            vista.background {
                HorizonteFondoPintura(paleta: horizonte, opacidadTextura: horizonte.opacidadTexturaHoja,
                                      ignorarAreasSeguras: false).clipShape(forma)
            }
            .overlay { forma.strokeBorder(horizonte.borde, lineWidth: 1) }
        case .plumon:
            vista.background(plumon.fondo, in: RoundedRectangle(cornerRadius: 17))
                .marcoPlumon(color: plumon.tinta, semilla: 700, grosor: 3, radio: 17)
        case .terminal:
            let p = tema.paletaTerminal
            vista.background(p.superficie)
                .overlay { Rectangle().strokeBorder(p.borde, lineWidth: 1) }
                .overlay(alignment: .topLeading) { p.oro.frame(width: 34, height: 3) }
        case .diario:
            vista.recorteDiario(tema.paletaDiario, radio: 10, doble: true)
        case .arcade:
            let p = tema.paletaArcade
            vista.marcoArcade(p, fondo: p.profunda, paso: 5, doble: true, sombra: CGSize(width: 3, height: 4))
        case .ticket:
            vista.marcoTicket(tema.paletaTicket, corte: .recibo(doble: true), radio: 12)
        case .plano:
            vista.placaPlano(tema.paletaPlano, corte: 12, grosor: 1.5)
        }
    }

    @ViewBuilder private func marcoAccion<V: View>(_ vista: V, destructiva: Bool) -> some View {
        switch estilo {
        case .clasico:
            vista.background(.primary.opacity(0.09), in: Capsule())
        case .retro:
            vista.cajaRetro(destructiva ? retro.coral : retro.lavanda, radio: 9, desplazamiento: 3)
        case .horizonte:
            vista.background(destructiva ? horizonte.peligro : horizonte.superficieSolida,
                             in: RoundedRectangle(cornerRadius: 10))
        case .plumon:
            let borde = destructiva ? plumon.rojo : plumon.azul
            vista.background(plumon.fondo, in: RoundedRectangle(cornerRadius: 9))
                .marcoPlumon(color: borde, semilla: destructiva ? 702 : 701, grosor: 2.2, radio: 9)
        case .terminal:
            let p = tema.paletaTerminal
            let borde = destructiva ? p.rojo : p.borde
            vista.background(destructiva ? p.rojo.opacity(0.10) : p.fondo)
                .overlay { Rectangle().strokeBorder(borde, lineWidth: 1) }
        case .diario:
            let p = tema.paletaDiario
            vista.recorteDiario(p, tinta: destructiva ? .bermellon : nil, radio: 5, sombra: 0,
                              fondo: destructiva ? p.acento(.bermellon) : p.superficie)
        case .arcade:
            let p = tema.paletaArcade
            vista.marcoArcade(p, fondo: destructiva ? p.tinta(.rojo) : p.superficie,
                             borde: destructiva ? p.borde : p.tinta(.cian),
                             paso: 4, sombra: CGSize(width: 2, height: 2))
        case .ticket:
            let p = tema.paletaTicket
            vista.marcoTicket(p, corte: .esquinas, fondo: destructiva ? p.tinta(.coral) : p.talon,
                            mordida: 5, sombra: false)
        case .plano:
            let p = tema.paletaPlano
            vista.placaPlano(p, fondo: destructiva ? p.coral : p.profunda,
                            borde: destructiva ? p.coral : p.cian, corte: 7)
        }
    }
}
