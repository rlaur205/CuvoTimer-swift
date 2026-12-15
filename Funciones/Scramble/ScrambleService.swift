import Foundation

enum EstadoScramble: Equatable {
    case preparando
    case listo(String)
    case error
}

/// Mantiene una cola por categoría y precarga únicamente para el puzzle activo.
@MainActor
final class ScrambleService {
    static let shared = ScrambleService()

    private let objetivo = 5
    private var colas: [String: [String]] = [:]
    private var categoriaActiva: String?
    private var precarga: Task<Void, Never>?
    private var revision = UUID()

    var alPrimerScramble: ((String) -> Void)?
    var alFallar: ((String) -> Void)?

    private init() {}

    func siguiente(categoria: String) -> EstadoScramble {
        if categoriaActiva != categoria {
            categoriaActiva = categoria
            revision = UUID()
            precarga?.cancel()
            precarga = nil
        }
        guard let puzzle = ScrambleEngine.Puzzle(categoria: categoria) else { return .error }

        let siguiente: EstadoScramble
        if var cola = colas[categoria], !cola.isEmpty {
            siguiente = .listo(cola.removeFirst())
            colas[categoria] = cola
        } else {
            siguiente = .preparando
        }

        reponer(categoria: categoria, puzzle: puzzle)
        return siguiente
    }

    private func reponer(categoria: String, puzzle: ScrambleEngine.Puzzle) {
        guard precarga == nil, (colas[categoria]?.count ?? 0) < objetivo else { return }

        let revision = self.revision
        precarga = Task(priority: .utility) {
            defer {
                if self.revision == revision { precarga = nil }
            }

            while !Task.isCancelled && (colas[categoria]?.count ?? 0) < objetivo {
                do {
                    let scramble = try await ScrambleEngine.shared.scramble(puzzle: puzzle)
                    try Task.checkCancellation()
                    let estabaVacia = colas[categoria, default: []].isEmpty
                    colas[categoria, default: []].append(scramble)
                    if estabaVacia { alPrimerScramble?(categoria) }
                } catch {
                    guard !Task.isCancelled else { return }
                    #if DEBUG
                    NSLog("[Scramble] no se pudo generar \(categoria): \(error.localizedDescription)")
                    #endif
                    alFallar?(categoria)
                    return
                }
            }
        }
    }
}
