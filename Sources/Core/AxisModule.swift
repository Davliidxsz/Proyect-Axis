import SwiftUI
import SwiftData

protocol AxisModule {
    var id: String { get }
    var title: String { get }
    var subtitle: String { get }
    var systemImage: String { get }
    var accentColor: Color { get }
    var modelTypes: [any PersistentModel.Type] { get }
    func makeRootView() -> AnyView
}

extension AxisModule {
    var modelTypes: [any PersistentModel.Type] { [] }
}