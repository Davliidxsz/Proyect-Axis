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
        NotasFormato.interpretarNota(valorTexto)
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

                Section {
                    TextField("Nombre (opcional, ej. Quiz 1)", text: $nombre)
                        .textInputAutocapitalization(.sentences)

                    TextField("Nota (ej. 4, 35, 4.00, 400)", text: $valorTexto)
                        .keyboardType(.decimalPad)
                } header: {
                    Text("Detalle")
                } footer: {
                    if !valorTexto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        if let val = valorNumerico {
                            Text("Se guardará como \(NotasFormato.textoNota(val))")
                                .foregroundStyle(.indigo)
                        } else {
                            Text("La nota debe estar entre 0 y 5")
                                .foregroundStyle(.red)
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

        try? modelContext.save()
        onGuardarExitoso?()
        dismiss()
    }
}