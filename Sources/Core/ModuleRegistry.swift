import SwiftData
import SwiftUI

enum ModuleRegistry {
    static let all: [any AxisModule] = [
        NotasModule(),
        FinanzasModule(),
        GimnasioModule()
    ]

    static var schema: Schema {
        Schema(all.flatMap { $0.modelTypes })
    }
}