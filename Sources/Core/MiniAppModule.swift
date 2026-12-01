import SwiftUI

struct MiniAppItem: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let systemImage: String
    let accentColor: Color
}

extension MiniAppItem {
    static let initialModules: [MiniAppItem] = [
        MiniAppItem(
            title: "Notas",
            subtitle: "Cortes y promedios",
            systemImage: "graduationcap.fill",
            accentColor: .indigo
        ),
        MiniAppItem(
            title: "Finanzas",
            subtitle: "Ingresos y gastos",
            systemImage: "banknote.fill",
            accentColor: .mint
        ),
        MiniAppItem(
            title: "Gimnasio",
            subtitle: "Rutinas y progreso",
            systemImage: "dumbbell.fill",
            accentColor: .orange
        )
    ]
}