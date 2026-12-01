import SwiftData
import SwiftUI

struct NotasModule: AxisModule {
    let id = "notas"
    let title = "Notas"
    let subtitle = "Cortes y promedios"
    let systemImage = "graduationcap.fill"
    let accentColor: Color = .indigo

    var modelTypes: [any PersistentModel.Type] {
        [Materia.self, Componente.self, CategoriaNota.self, Nota.self]
    }

    func makeRootView() -> AnyView {
        AnyView(NotasHomeView())
    }
}