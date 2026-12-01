import SwiftData
import SwiftUI

@main
struct AxisApp: App {
    private let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for: ModuleRegistry.schema)
        } catch {
            fatalError("No se pudo crear la base de datos: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            HomeView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(container)
    }
}