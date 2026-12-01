import SwiftUI

struct FinanzasModule: AxisModule {
    let id = "finanzas"
    let title = "Finanzas"
    let subtitle = "Ingresos y gastos"
    let systemImage = "banknote.fill"
    let accentColor: Color = .mint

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