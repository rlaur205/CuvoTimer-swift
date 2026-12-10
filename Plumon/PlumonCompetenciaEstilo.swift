import SwiftUI

enum EstadoMarcaPlumon: Equatable {
    case campeon
    case victoria
    case clasifica
    case finalista
    case noClasifica
    case eliminado(ronda: Int)
    case enCurso
    case sinResultado

    static func desde(_ resultado: ResultadoCompetencia?, textoVacio: EstadoMarcaPlumon = .enCurso) -> EstadoMarcaPlumon {
        guard let resultado else { return textoVacio }
        switch resultado {
        case .campeon: return .campeon
        case .finalista: return .finalista
        case .eliminado(let ronda): return .eliminado(ronda: ronda)
        }
    }

    var titulo: LocalizedStringKey {
        switch self {
        case .campeon: "Campeón"
        case .victoria: "Victoria"
        case .clasifica: "Clasifica"
        case .finalista: "Finalista"
        case .noClasifica: "No clasifica"
        case .eliminado(let ronda): "Eliminado en ronda \(ronda + 1)"
        case .enCurso: "En curso"
        case .sinResultado: "Sin resultado"
        }
    }
}

struct MarcaEstadoCompetenciaPlumon: View {
    let estado: EstadoMarcaPlumon
    var semilla: Int = 1307

    @Environment(\.plumon) private var paleta

    var body: some View {
        contenido
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var contenido: some View {
        switch estado {
        case .campeon, .victoria:
            HStack(spacing: 5) {
                PlumonEstrellaForma(semilla: semilla &+ 1, grosor: 1.8)
                    .fill(paleta.amarillo)
                    .frame(width: 14, height: 14)
                    .accessibilityHidden(true)
                Text(estado.titulo)
                    .font(PlumonTipografia.etiqueta(.caption, peso: .heavy))
                    .foregroundStyle(paleta.verde)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 4)
            .overlay {
                PlumonCirculoForma(semilla: semilla &+ 3, grosor: 2.3, vueltasExtra: 0.08)
                    .fill(paleta.verde)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

        case .clasifica:
            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 4) {
                    PlumonCheckForma(semilla: semilla &+ 5, grosor: 2.3)
                        .fill(paleta.verde)
                        .frame(width: 13, height: 13)
                        .accessibilityHidden(true)
                    Text(estado.titulo)
                        .font(PlumonTipografia.etiqueta(.caption, peso: .heavy))
                        .foregroundStyle(paleta.verde)
                }
                PlumonSubrayadoForma(semilla: semilla &+ 7, grosor: 2.2)
                    .fill(paleta.verde)
                    .frame(width: 58, height: 3)
                    .accessibilityHidden(true)
            }

        case .finalista:
            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 4) {
                    PlumonEstrellaForma(semilla: semilla &+ 9, grosor: 1.7)
                        .fill(paleta.amarillo)
                        .frame(width: 13, height: 13)
                        .accessibilityHidden(true)
                    Text(estado.titulo)
                        .font(PlumonTipografia.etiqueta(.caption, peso: .heavy))
                        .foregroundStyle(paleta.amarilloTexto)
                }
                PlumonSubrayadoForma(semilla: semilla &+ 11, grosor: 2.2)
                    .fill(paleta.amarillo)
                    .frame(width: 56, height: 3)
                    .accessibilityHidden(true)
            }

        case .noClasifica, .eliminado:
            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 4) {
                    PlumonTacheForma(semilla: semilla &+ 13, grosor: 1.8)
                        .fill(paleta.rojo)
                        .frame(width: 10, height: 10)
                        .accessibilityHidden(true)
                    Text(estado.titulo)
                        .font(PlumonTipografia.etiqueta(.caption, peso: .heavy))
                        .foregroundStyle(paleta.rojo)
                }
                PlumonSubrayadoForma(semilla: semilla &+ 15, grosor: 2.2)
                    .fill(paleta.rojo)
                    .frame(width: 64, height: 3)
                    .accessibilityHidden(true)
            }

        case .enCurso, .sinResultado:
            VStack(alignment: .trailing, spacing: 2) {
                Text(estado.titulo)
                    .font(PlumonTipografia.etiqueta(.caption, peso: .bold))
                    .foregroundStyle(paleta.azul)
                PlumonSubrayadoForma(semilla: semilla &+ 17, grosor: 2.0)
                    .fill(paleta.azul)
                    .frame(width: 54, height: 3)
                    .accessibilityHidden(true)
            }
        }
    }
}
