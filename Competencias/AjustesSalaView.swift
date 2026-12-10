import SwiftUI
import UIKit

enum TemaTemporalSala: Equatable {
    case claro, oscuro, sistema
    case personalizado(TemaApp)
}

struct AjustesSalaView: View {
    let codigo: String
    let diseno: DisenoApp
    @ObservedObject var modelo: SalasOnlineViewModel
    @Binding var temaSeleccionado: TemaTemporalSala?
    @Binding var mostrarScramble: Bool
    let salir: () -> Void

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @State private var confirmarSalida = false
    @State private var codigoCopiado = false

    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var texto: Color { estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : tema.texto) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Ajustes")
                    .font(.headline.weight(.bold))
                    .padding(.vertical, 12)

                VStack(alignment: .leading, spacing: 12) {
                    Label("Apariencia", systemImage: "paintpalette.fill")
                        .font(.headline)
                    Text("Tema de la sala")
                        .font(.subheadline.weight(.semibold))
                    HStack(spacing: 8) {
                        opcionTema(.claro, titulo: "Claro", icono: "sun.max.fill", id: "salas-ajustes-tema-claro")
                        opcionTema(.oscuro, titulo: "Oscuro", icono: "moon.fill", id: "salas-ajustes-tema-oscuro")
                        opcionTema(.sistema, titulo: "Sistema", icono: "circle.lefthalf.filled", id: "salas-ajustes-tema-sistema")
                    }
                    Button {
                        temaSeleccionado = nil
                    } label: {
                        HStack {
                            Label("Tema del cronómetro", systemImage: "stopwatch")
                            Spacer()
                            if temaSeleccionado == nil {
                                Image(systemName: "checkmark")
                            }
                        }
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("salas-ajustes-tema-cronometro")
                    if !estiloRetro && !estiloHorizonte {
                        Menu {
                            ForEach(TemaApp.allCases) { opcion in
                                Button {
                                    temaSeleccionado = .personalizado(opcion)
                                } label: {
                                    if temaSeleccionado == .personalizado(opcion) {
                                        Label(opcion.nombre, systemImage: "checkmark")
                                    } else {
                                        Text(opcion.nombre)
                                    }
                                }
                            }
                        } label: {
                            HStack {
                                Label("Más temas", systemImage: "paintpalette")
                                Spacer()
                                if case .personalizado(let seleccionado) = temaSeleccionado {
                                    Text(seleccionado.nombre).foregroundStyle(texto.opacity(0.7))
                                }
                                Image(systemName: "chevron.up.chevron.down")
                            }
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .accessibilityIdentifier("salas-ajustes-mas-temas")
                    }
                }
                .padding(14)
                .tarjetaAjustesSala(diseno: diseno)

                VStack(alignment: .leading, spacing: 12) {
                    Label("Cronómetro", systemImage: "stopwatch.fill")
                        .font(.headline)
                    Toggle("Mostrar scramble", isOn: $mostrarScramble)
                        .font(.subheadline.weight(.semibold))
                        .tint(estiloRetro ? paleta.lima : (estiloHorizonte ? horizonte.acento : tema.acento))
                        .accessibilityIdentifier("salas-ajustes-scramble")
                }
                .padding(14)
                .tarjetaAjustesSala(diseno: diseno)

                VStack(alignment: .leading, spacing: 12) {
                    Label("Reglas de la sala", systemImage: "cube")
                        .font(.headline)
                    LabeledContent("Categoría", value: modelo.sala?.categoria ?? modelo.sala?.ronda?.categoria ?? "3x3")
                    if modelo.sala?.esAnfitrion == true {
                        Toggle("Inspección", isOn: Binding(
                            get: { modelo.inspeccionSiguiente ?? modelo.sala?.ronda?.inspeccion ?? false },
                            set: { modelo.inspeccionSiguiente = $0 }
                        ))
                        .tint(estiloRetro ? paleta.lima : (estiloHorizonte ? horizonte.acento : tema.acento))
                        .accessibilityIdentifier("salas-ajustes-inspeccion")
                        Text("Los cambios se aplican en la siguiente ronda.")
                            .font(.caption).foregroundStyle(texto.opacity(0.7))
                    } else {
                        LabeledContent("Inspección", value: modelo.sala?.ronda?.inspeccion == true ? String(localized: "Activada") : String(localized: "Desactivada"))
                    }
                }
                .padding(14)
                .tarjetaAjustesSala(diseno: diseno)

                VStack(alignment: .leading, spacing: 12) {
                    Label("Invitar amigos", systemImage: "person.2.fill")
                        .font(.headline)
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Código de sala")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(texto.opacity(0.7))
                            Text(codigo)
                                .font(.system(.title3, design: .monospaced, weight: .bold))
                                .textSelection(.enabled)
                        }
                        Spacer()
                        Button {
                            UIPasteboard.general.string = codigo
                            codigoCopiado = true
                        } label: {
                            Image(systemName: codigoCopiado ? "checkmark" : "doc.on.doc")
                                .font(.headline)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(codigoCopiado ? "Código copiado" : "Copiar código")
                        .accessibilityIdentifier("salas-ajustes-copiar")
                    }
                    ShareLink(item: codigo) {
                        Label("Compartir", systemImage: "square.and.arrow.up")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.textoSobreAcento : tema.textoSobreAcento))
                            .background(estiloRetro ? paleta.lima : (estiloHorizonte ? horizonte.acento : tema.acento),
                                        in: RoundedRectangle(cornerRadius: estiloRetro ? 9 : 13))
                            .overlay {
                                if estiloRetro {
                                    RoundedRectangle(cornerRadius: 9).strokeBorder(paleta.linea, lineWidth: 1.3)
                                }
                            }
                    }
                    .accessibilityIdentifier("salas-ajustes-compartir")
                }
                .padding(14)
                .tarjetaAjustesSala(diseno: diseno)

                Button(role: .destructive) { confirmarSalida = true } label: {
                    Label("Salir de la sala", systemImage: "rectangle.portrait.and.arrow.right")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.peligro : Color.red))
                        .background(estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.superficie : tema.superficie),
                                    in: RoundedRectangle(cornerRadius: estiloRetro ? 10 : 14))
                        .overlay {
                            RoundedRectangle(cornerRadius: estiloRetro ? 10 : 14)
                                .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.peligro.opacity(0.45) : Color.red.opacity(0.35)), lineWidth: estiloRetro ? 1.5 : 1)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("salas-ajustes-salir")
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .frame(maxWidth: 650)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(texto)
        .alert("¿Salir de la sala?", isPresented: $confirmarSalida) {
            Button("Cancelar", role: .cancel) {}
            Button("Salir", role: .destructive, action: salir)
        }
    }

    private func opcionTema(_ opcion: TemaTemporalSala, titulo: LocalizedStringKey, icono: String, id: String) -> some View {
        let seleccionada = temaSeleccionado == opcion
        return Button { temaSeleccionado = opcion } label: {
            VStack(spacing: 6) {
                Image(systemName: icono).font(.headline)
                Text(titulo).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity, minHeight: 62)
            .foregroundStyle(seleccionada ? (estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.textoSobreAcento : tema.textoSobreAcento)) : texto)
            .background(seleccionada ? (estiloRetro ? paleta.amarillo : (estiloHorizonte ? horizonte.acento : tema.acento)) : (estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.superficieSecundaria.opacity(0.55) : tema.fondo)),
                        in: RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12))
            .overlay {
                RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12)
                    .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : tema.linea.opacity(0.3)), lineWidth: estiloRetro ? 1.2 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
        .accessibilityAddTraits(seleccionada ? .isSelected : [])
    }
}

private extension View {
    func tarjetaAjustesSala(diseno: DisenoApp) -> some View {
        modifier(TarjetaAjustesSala(diseno: diseno))
    }
}

private struct TarjetaAjustesSala: ViewModifier {
    let diseno: DisenoApp
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte

    func body(content: Content) -> some View {
        let retro = diseno == .retro
        let esHorizonte = diseno == .horizonte
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: retro ? 12 : 20)
                    .fill(retro ? paleta.papel : (esHorizonte ? horizonte.superficie : tema.superficie))
                    .shadow(color: retro ? paleta.sombra : (esHorizonte ? .clear : tema.linea.opacity(0.08)),
                            radius: retro ? 0 : 8, x: retro ? 3 : 0, y: retro ? 3 : 4)
            }
            .overlay {
                RoundedRectangle(cornerRadius: retro ? 12 : 20)
                    .strokeBorder(retro ? paleta.linea : (esHorizonte ? horizonte.borde : tema.linea.opacity(0.3)), lineWidth: retro ? 1.6 : 1)
            }
    }
}
