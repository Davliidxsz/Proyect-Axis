import SwiftUI

struct HomeView: View {
    private let modules = MiniAppItem.initialModules

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Tus módulos")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)

                    ForEach(modules) { module in
                        NavigationLink {
                            ModulePlaceholderView(module: module)
                        } label: {
                            HStack(spacing: 16) {
                                Image(systemName: module.systemImage)
                                    .font(.title2)
                                    .foregroundStyle(module.accentColor)
                                    .frame(width: 48, height: 48)
                                    .background(module.accentColor.opacity(0.16))
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(module.title)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text(module.subtitle)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(16)
                            .background(Color(uiColor: .secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Axis")
        }
    }
}

struct ModulePlaceholderView: View {
    let module: MiniAppItem

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: module.systemImage)
                .font(.system(size: 48))
                .foregroundStyle(module.accentColor)
            Text("Módulo \(module.title)")
                .font(.title2.bold())
            Text("Esqueleto conectado correctamente.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(module.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}