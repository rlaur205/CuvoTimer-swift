
import SwiftUI
import SwiftData

@main
struct CuvoTimer: App {
    @StateObject private var practica = RubikViewModel()
    @StateObject private var simulador = SimuladorCompetencia()

    init() {
        AparienciaDiseno.migrarSiEsNecesario()
    }

    var body: some Scene {
        WindowGroup {
            ContentView(vm: practica, simulador: simulador)
        }
    }
}
