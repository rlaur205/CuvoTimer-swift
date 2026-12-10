
import SwiftUI
import SwiftData

@main
struct CuvoTimer: App {
    init() {
        AparienciaDiseno.migrarSiEsNecesario()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
