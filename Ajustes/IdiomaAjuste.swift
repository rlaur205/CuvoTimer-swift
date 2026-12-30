import SwiftUI

enum IdiomaAjuste: String, CaseIterable, Identifiable {
    case sistema
    case english = "en"
    case espanol = "es"
    case chinoSimplificado = "zh-Hans"
    case chinoTradicional = "zh-Hant"
    case portugues = "pt-BR"
    case frances = "fr"

    static let clave = "idiomaApp"
    static let ordenSelector: [IdiomaAjuste] = [
        .sistema,
        .espanol,
        .english,
        .chinoSimplificado,
        .chinoTradicional,
        .portugues,
        .frances,
    ]

    var id: String { rawValue }

    var nombre: LocalizedStringKey {
        switch self {
        case .sistema: "Sistema"
        case .english: "English"
        case .espanol: "Español"
        case .chinoSimplificado: "简体中文"
        case .chinoTradicional: "繁體中文"
        case .portugues: "Português"
        case .frances: "Français"
        }
    }

    var locale: Locale {
        guard self == .sistema else { return Locale(identifier: rawValue) }

        let disponibles = Self.allCases.filter { $0 != .sistema }.map(\.rawValue)
        let idioma = Bundle.preferredLocalizations(from: disponibles).first ?? Self.english.rawValue
        var componentes = Locale.Components(locale: .autoupdatingCurrent)
        let idiomaSeleccionado = Locale.Language.Components(identifier: idioma)
        componentes.languageComponents.languageCode = idiomaSeleccionado.languageCode
        componentes.languageComponents.script = idiomaSeleccionado.script
        return Locale(components: componentes)
    }
}
