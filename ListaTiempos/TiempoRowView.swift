import SwiftUI

struct TiempoRowView: View {
    let tiempo: Tiempo
    let abrirDetalle: () -> Void
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        Button(action: abrirDetalle) {
            if temaApp.esTerminal { contenidoTerminal } else { contenido }
        }
        .buttonStyle(.plain)
        .accessibilityHint("Abre los detalles del tiempo")
    }

    private var contenidoTerminal: some View {
        let paleta = temaApp.paletaTerminal
        let color: Color = switch tiempo.penalizacion {
        case .ninguna: paleta.texto
        case .masDos: paleta.oro
        case .dnf: paleta.rojo
        }
        return HStack(spacing: 8) {
            Text(tiempo.texto(largo: false))
                .font(TerminalFuente.negrita.font(22))
                .foregroundStyle(color)
            Spacer()
            Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                .font(TerminalFuente.media.font(11, relativa: .caption))
                .foregroundStyle(paleta.secundario)
                .multilineTextAlignment(.trailing)
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(paleta.secundario)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    private var contenido: some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    valor
                    Spacer(minLength: 16)
                    fecha
                }
                VStack(alignment: .leading, spacing: 4) { valor; fecha }
            }
            Text(tiempo.scramble)
                .font(.system(.footnote, design: .monospaced))
                .foregroundStyle(temaApp.texto.opacity(0.65))
                .lineLimit(2)
                .truncationMode(.tail)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var valor: some View {
        Text(tiempo.texto(largo: true))
            .font(.system(.title, design: .rounded, weight: .bold))
            .monospacedDigit()
            .foregroundStyle(temaApp.texto)
    }

    private var fecha: some View {
        Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
            .font(.subheadline)
            .monospacedDigit()
            .foregroundStyle(temaApp.texto.opacity(0.8))
    }
}
