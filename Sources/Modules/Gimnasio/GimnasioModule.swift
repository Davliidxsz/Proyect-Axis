import SwiftUI

struct GimnasioModule: AxisModule {
    let id = "gimnasio"
    let title = "Gimnasio"
    let subtitle = "Rutinas y progreso"
    let systemImage = "dumbbell.fill"
    let accentColor: Color = .orange

    func makeRootView() -> AnyView {
        AnyView(
            ModulePlaceholderView(
                title: title,
                systemImage: systemImage,
                accentColor: accentColor
            )
        )
    }
}