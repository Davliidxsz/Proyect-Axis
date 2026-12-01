import SwiftUI

struct ModulePlaceholderView: View {
    let title: String
    let systemImage: String
    let accentColor: Color

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: systemImage)
                .font(.system(size: 48))
                .foregroundStyle(accentColor)
            Text("Módulo \(title)")
                .font(.title2.bold())
            Text("Esqueleto conectado correctamente.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}