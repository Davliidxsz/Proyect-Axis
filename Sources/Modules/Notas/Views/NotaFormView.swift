import SwiftData
import SwiftUI

struct NotaFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let materia: Materia
    let componente: Componente?
    let corte: Int
    let notaExistente: Nota?
    var onGuardarExitoso: (() -> Void)? = nil

    @State private var categoriaSeleccionadaID: PersistentIdentifier?
    @State private var nombre: String = ""
    @State private var valorTexto: String = ""
    @State private var confirmarEliminar: Bool = false

    private var categoriasDisponibles: [CategoriaNota] {
        if let comp = componente {
            return comp.categoriasOrdenadas()
        }
        return materia.categorias(esLaboratorio: false)
    }

    private var categoriaSeleccionada: CategoriaNota? {
        categoriasDisponibles.first { $0.persistentModelID == categoriaSeleccionadaID }
    }

    private var valorNumerico: Double? {
        let normalizado = valorTexto
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard !normalizado.isEmpty, let valor = Double(normalizado) else {
            return nil
        }
        guard valor >= 0.0 && valor <= 5.0 else {
            return nil
        }
        return valor
    }

    private var formularioValido: Bool {
        categoriaSeleccionada != nil && valorNumerico != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Tipo de evaluación") {
                    if categoriasDisponibles.isEmpty {
                        Text("No hay categorías configuradas en este componente.")
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("Tipo", selection: $categoriaSeleccionadaID) {
                            ForEach(categoriasDisponibles) { cat in
                                Text("\(cat.nombre) (\(Int(cat.peso.rounded()))%)")
                                    .tag(Optional(cat.persistentModelID))
                            }
                        }
                    }
                }

                Section("Detalle") {
                    TextField("Nombre (opcional, ej. Quiz 1)", text: $nombre)
                        .textInputAutocapitalization(.sentences)

                    TextField("Nota (0.0 a 5.0)", text: $valorTexto)
                        .keyboardType(.decimalPad)
                }

                if !valorTexto.isEmpty && valorNumerico == nil {
                    Section {
                        Text("Ingresa un valor válido entre 0.0 y 5.0.")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                if notaExistente != nil {
                    Section {
                        Button(role: .destructive) {
                            confirmarEliminar = true
                        } label: {
                            HStack {
                                Spacer()
                                Text("Eliminar nota")
                                    .fontWeight(.semibold)
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(notaExistente == nil ? "Nueva nota · Corte \(corte)" : "Editar nota")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        guardar()
                    }
                    .disabled(!formularioValido)
                    .tint(.indigo)
                }
            }
            .onAppear {
                cargarDatosIniciales()
            }
            .confirmationDialog(
                "¿Eliminar esta nota?",
                isPresented: $confirmarEliminar,
                titleVisibility: .visible
            ) {
                Button("Eliminar nota", role: .destructive) {
                    if let nota = notaExistente {
                        modelContext.delete(nota)
                        onGuardarExitoso?()
                        dismiss()
                    }
                }
                Button("Cancelar", role: .cancel) {}
            }
        }
        .presentationDetents([.medium])
    }

    private func cargarDatosIniciales() {
        if let nota = notaExistente {
            nombre = nota.nombre
            valorTexto = NotasFormato.textoNota(nota.valor)
            categoriaSeleccionadaID = nota.categoria?.persistentModelID ?? categoriasDisponibles.first?.persistentModelID
        } else {
            let quices = categoriasDisponibles.first {
                $0.nombre.lowercased().contains("quices")
            }
            categoriaSeleccionadaID = quices?.persistentModelID ?? categoriasDisponibles.first?.persistentModelID
        }
    }

    private func guardar() {
        guard let valor = valorNumerico, let categoria = categoriaSeleccionada else { return }
        let nombreLimpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)

        if let nota = notaExistente {
            nota.nombre = nombreLimpio
            nota.valor = valor
            nota.categoria = categoria
        } else {
            let nueva = Nota(nombre: nombreLimpio, valor: valor, corte: corte)
            nueva.categoria = categoria
            modelContext.insert(nueva)
        }

        onGuardarExitoso?()
        dismiss()
    }
}