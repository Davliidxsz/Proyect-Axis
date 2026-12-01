import SwiftData
import SwiftUI

struct NotasHomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Materia.creadaEn, order: .forward) private var materias: [Materia]

    @State private var mostrandoNuevaMateria = false
    @State private var nuevaTienePractica = false
    @State private var nombreNuevaMateria = ""

    @State private var materiaAEliminar: Materia?

    var body: some View {
        Group {
            if materias.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "graduationcap.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.indigo)
                    Text("Sin materias")
                        .font(.title2.bold())
                    Text("Toca el botón + arriba a la derecha para agregar tu primera materia.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(uiColor: .systemGroupedBackground))
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(materias) { materia in
                            NavigationLink {
                                MateriaDetailView(materia: materia)
                            } label: {
                                MateriaCardRow(materia: materia)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) {
                                    materiaAEliminar = materia
                                } label: {
                                    Label("Eliminar materia", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .padding()
                }
                .background(Color(uiColor: .systemGroupedBackground))
            }
        }
        .navigationTitle("Notas")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        nuevaTienePractica = false
                        nombreNuevaMateria = ""
                        mostrandoNuevaMateria = true
                    } label: {
                        Label("Materia teórica", systemImage: "book.fill")
                    }

                    Button {
                        nuevaTienePractica = true
                        nombreNuevaMateria = ""
                        mostrandoNuevaMateria = true
                    } label: {
                        Label("Materia teórica y práctica", systemImage: "flask.fill")
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.headline)
                        .foregroundStyle(.indigo)
                }
            }
        }
        .sheet(isPresented: $mostrandoNuevaMateria) {
            NuevaMateriaSheet(
                tienePractica: nuevaTienePractica,
                nombre: $nombreNuevaMateria
            ) {
                crearMateria()
            }
        }
        .confirmationDialog(
            "¿Eliminar \(materiaAEliminar?.nombre ?? "materia")?",
            isPresented: Binding(
                get: { materiaAEliminar != nil },
                set: { if !$0 { materiaAEliminar = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Eliminar materia y sus notas", role: .destructive) {
                if let materia = materiaAEliminar {
                    modelContext.delete(materia)
                    materiaAEliminar = nil
                }
            }
            Button("Cancelar", role: .cancel) {
                materiaAEliminar = nil
            }
        } message: {
            Text("Se borrarán todas las categorías y notas registradas en esta materia.")
        }
    }

    private func crearMateria() {
        let limpio = nombreNuevaMateria.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return }

        let nueva = Materia(nombre: limpio, tienePractica: nuevaTienePractica)
        modelContext.insert(nueva)
        nueva.configurarComponentesIniciales(in: modelContext)
        mostrandoNuevaMateria = false
    }
}

private struct MateriaCardRow: View {
    let materia: Materia

    var body: some View {
        let resumen = materia.calcularResumen()

        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(materia.nombre)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    if materia.tienePractica {
                        Text("T+P")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.indigo)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.indigo.opacity(0.16))
                            .clipShape(Capsule())
                    }
                }

                Text(textoEstado(resumen.estado))
                    .font(.subheadline)
                    .foregroundStyle(colorEstado(resumen.estado))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                if case .finalizada = resumen.estado {
                    Text(NotasFormato.textoDefinitiva(resumen.acumulado))
                        .font(.title2.bold().monospacedDigit())
                        .foregroundStyle(.primary)
                } else {
                    Text(NotasFormato.textoNota(resumen.acumulado))
                        .font(.title2.bold().monospacedDigit())
                        .foregroundStyle(.primary)
                }

                Text("Meta \(NotasFormato.textoDefinitiva(materia.meta))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func textoEstado(_ estado: EstadoMateria) -> String {
        switch estado {
        case .sinNotas:
            return "Sin notas"
        case .enCurso:
            return "En curso"
        case .asegurada:
            return "Materia asegurada"
        case .imposible:
            return "Meta imposible"
        case .finalizada(let aprobada):
            return aprobada ? "Materia aprobada" : "Materia reprobada"
        }
    }

    private func colorEstado(_ estado: EstadoMateria) -> Color {
        switch estado {
        case .sinNotas:
            return .secondary
        case .enCurso:
            return .indigo
        case .asegurada, .finalizada(true):
            return .green
        case .imposible, .finalizada(false):
            return .red
        }
    }
}

private struct NuevaMateriaSheet: View {
    @Environment(\.dismiss) private var dismiss

    let tienePractica: Bool
    @Binding var nombre: String
    let onGuardar: () -> Void

    private var esValido: Bool {
        !nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nombre de la materia", text: $nombre)
                        .textInputAutocapitalization(.words)
                } header: {
                    Text(tienePractica ? "Materia teórica y práctica" : "Materia teórica")
                } footer: {
                    Text(
                        tienePractica
                        ? "Inicia con Teoría 60% y Laboratorio 40% en pestañas independientes, con el Corte 1 listo."
                        : "Inicia con Teoría 100% (Parcial 60%, Quices / Talleres 40%) y el Corte 1 listo."
                    )
                }
            }
            .navigationTitle("Nueva materia")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Crear") {
                        onGuardar()
                    }
                    .disabled(!esValido)
                    .tint(.indigo)
                }
            }
        }
        .presentationDetents([.medium])
    }
}