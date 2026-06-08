import SwiftUI

@main
struct CardioRutaApp: App {
    /// Confirmación de uso profesional ya aceptada (directriz App Store 1.4.1).
    /// Booleano sin datos identificables, coherente con el diseño offline.
    @AppStorage("professionalUseAccepted") private var professionalUseAccepted = false

    var body: some Scene {
        WindowGroup {
            HomeView()
                .fullScreenCover(isPresented: .constant(!professionalUseAccepted)) {
                    ProfessionalGateView {
                        professionalUseAccepted = true
                    }
                }
        }
    }
}
