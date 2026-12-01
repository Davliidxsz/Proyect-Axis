import SwiftUI

enum ModuleRegistry {
    static let all: [any AxisModule] = [
        NotasModule(),
        FinanzasModule(),
        GimnasioModule()
    ]
}