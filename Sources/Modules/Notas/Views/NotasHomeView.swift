import SwiftData
import SwiftUI

enum ColorMateriaOption: String, CaseIterable, Identifiable {
    case indigo
    case blue
    case teal
    case green
    case orange
    case red
    case pink
    case purple

    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .indigo: return "Índigo"
        case .blue: return "Azul"
        case .teal: return "Turquesa"
        case .green: return "Verde"
        case .orange: return "Naranja"
        case .red: return "Rojo"
        case .pink: return "Rosa"
        case .purple: return "Morado"
        }
    }

    var color: Color {
        switch self {
        case .indigo: return .indigo
        case .blue: return .blue
        case .teal: return .teal
        case .green: return .green
        case .orange: return .orange
        case .red: return .red
        case .pink: return .pink
        case .purple: return .purple
        }
    }

    static func color(from clave: String) -> Color {
        ColorMateriaOption(rawValue: clave)?.color ?? .indigo
    }
}

struct NotasHomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Materia.creadaEn, order: .forward) private var materias: [Materia]

    @State private var mostrandoNuevaMateria = false
    @State private var nuevaTienePractica = false
    @State private var nombreNuevaMateria = ""
    @State private var colorNuevaMateria: ColorMateriaOption = .indigo

    @State private var materiaPrimeraConfirmacion: Materia?
    @State private var materiaSegundaConfirmacion: Materia?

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
                List {
                    ForEach(materias) { materia in
                        NavigationLink {
                            MateriaDetailView(materia: materia)
                        } label: {
                            MateriaCardRow(materia: materia)
                        }
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                materiaPrimeraConfirmacion = materia
                            } label: {
                                Label("Eliminar", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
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
                        colorNuevaMateria = .indigo
                        mostrandoNuevaMateria = true
                    } label: {
                        Label("Materia teórica", systemImage: "book.fill")
                    }

                    Button {
                        nuevaTienePractica = true
                        nombreNuevaMateria = ""
                        colorNuevaMateria = .indigo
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
                nombre: $nombreNuevaMateria,
                colorSeleccionado: $colorNuevaMateria
            ) {
                crearMateria()
            }
        }
        .confirmationDialog(
            "¿Eliminar \(materiaPrimeraConfirmacion?.nombre ?? "materia")?",
            isPresented: Binding(
                get: { materiaPrimeraConfirmacion != nil },
                set: { if !$0 { materiaPrimeraConfirmacion = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Continuar para eliminar", role: .destructive) {
                let objetivo = materiaPrimeraConfirmacion
                materiaPrimeraConfirmacion = nil
                materiaSegundaConfirmacion = objetivo
            }
            Button("Cancelar", role: .cancel) {
                materiaPrimeraConfirmacion = nil
            }
        } message: {
            Text("Se borrarán todas las categorías y notas registradas en esta materia.")
        }
        .confirmationDialog(
            "Confirmación final: ¿borrar \(materiaSegundaConfirmacion?.nombre ?? "materia")?",
            isPresented: Binding(
                get: { materiaSegundaConfirmacion != nil },
                set: { if !$0 { materiaSegundaConfirmacion = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Sí, eliminar definitivamente", role: .destructive) {
                if let materia = materiaSegundaConfirmacion {
                    materiaSegundaConfirmacion = nil
                    modelContext.delete(materia)
                    try? modelContext.save()
                }
            }
            Button("Cancelar", role: .cancel) {
                materiaSegundaConfirmacion = nil
            }
        } message: {
            Text("Esta acción no se puede deshacer.")
        }
    }

    private func crearMateria() {
        let limpio = nombreNuevaMateria.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return }

        let nueva = Materia(
            nombre: limpio,
            tienePractica: nuevaTienePractica,
            colorClave: colorNuevaMateria.rawValue
        )
        modelContext.insert(nueva)
        nueva.configurarComponentesIniciales(in: modelContext)
        try? modelContext.save()
        mostrandoNuevaMateria = false
    }
}

private struct MateriaCardRow: View {
    let materia: Materia

    var body: some View {
        let resumen = materia.calcularResumen()
        let acento = ColorMateriaOption.color(from: materia.colorClave)

        HStack(spacing: 14) {
            Circle()
                .fill(acento)
                .frame(width: 12, height: 12)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(materia.nombre)
                        .font(.headline)
                        .foregroundStyle(.white)

                    if materia.tienePractica {
                        Text("T+P")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(acento)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(acento.opacity(0.16))
                            .clipShape(Capsule())
                    }
                }

                Text(textoEstado(resumen.estado))
                    .font(.subheadline)
                    .foregroundStyle(colorEstado(resumen.estado))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(NotasFormato.textoDefinitiva(resumen.acumulado))
                    .font(.title2.bold().monospacedDigit())
                    .foregroundStyle(.primary)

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
    @Binding var colorSeleccionado: ColorMateriaOption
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

                Section("Color de énfasis") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 42))], spacing: 12) {
                        ForEach(ColorMateriaOption.allCases) { opcion in
                            Button {
                                colorSeleccionado = opcion
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(opcion.color)
                                        .frame(width: 34, height: 34)
                                    if colorSeleccionado == opcion {
                                        Circle()
                                            .stroke(Color.white, lineWidth: 2.5)
                                            .frame(width: 40, height: 40)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 6)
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
                    .tint(colorSeleccionado.color)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}