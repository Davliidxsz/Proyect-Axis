import SwiftData
import SwiftUI

private struct CategoriaEditable: Identifiable {
    let id = UUID()
    var original: CategoriaNota?
    var nombre: String
    var esLaboratorio: Bool
    var pesoTexto: String

    var pesoNumero: Double {
        let limpio = pesoTexto.replacingOccurrences(of: ",", with: ".")
        return Double(limpio) ?? 0
    }

    var cantidadNotas: Int {
        original?.notas.count ?? 0
    }
}

struct MateriaAjustesView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Bindable var materia: Materia

    @State private var nombre: String = ""
    @State private var metaTexto: String = ""
    @State private var colorSeleccionado: ColorMateriaOption = .indigo
    @State private var pesoTeoriaTexto: String = ""

    @State private var teoriaC1Texto: String = ""
    @State private var teoriaC2Texto: String = ""
    @State private var teoriaC3Texto: String = ""

    @State private var labC1Texto: String = ""
    @State private var labC2Texto: String = ""
    @State private var labC3Texto: String = ""

    @State private var itemsTeoria: [CategoriaEditable] = []
    @State private var itemsLaboratorio: [CategoriaEditable] = []
    @State private var eliminadas: [CategoriaNota] = []

    @State private var categoriaPendienteEliminar: CategoriaEditable?
    @State private var mostrandoNuevaCategoria = false
    @State private var nuevaCatEsLab = false
    @State private var nuevaCatNombre = ""
    @State private var nuevaCatPesoTexto = ""

    private let sugerencias = [
        "Parcial",
        "Quices / Talleres",
        "Informe",
        "Preinforme",
        "Quiz",
        "Exposición",
        "Taller"
    ]

    private var metaNumero: Double? {
        NotasFormato.interpretarNota(metaTexto)
    }

    private var pesoTeoriaNumero: Double {
        let limpio = pesoTeoriaTexto.replacingOccurrences(of: ",", with: ".")
        return Double(limpio) ?? 0
    }

    private var pesoLabNumero: Double {
        max(0, 100.0 - pesoTeoriaNumero)
    }

    private var sumaCortesTeoria: Double {
        let c1 = Double(teoriaC1Texto.replacingOccurrences(of: ",", with: ".")) ?? 0
        let c2 = Double(teoriaC2Texto.replacingOccurrences(of: ",", with: ".")) ?? 0
        let c3 = Double(teoriaC3Texto.replacingOccurrences(of: ",", with: ".")) ?? 0
        return c1 + c2 + c3
    }

    private var sumaCortesLab: Double {
        let c1 = Double(labC1Texto.replacingOccurrences(of: ",", with: ".")) ?? 0
        let c2 = Double(labC2Texto.replacingOccurrences(of: ",", with: ".")) ?? 0
        let c3 = Double(labC3Texto.replacingOccurrences(of: ",", with: ".")) ?? 0
        return c1 + c2 + c3
    }

    private var sumaTeoria: Double {
        itemsTeoria.reduce(0) { $0 + $1.pesoNumero }
    }

    private var sumaLaboratorio: Double {
        itemsLaboratorio.reduce(0) { $0 + $1.pesoNumero }
    }

    private var erroresValidacion: [String] {
        var errores: [String] = []
        if nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errores.append("El nombre de la materia no puede estar vacío.")
        }
        if metaNumero == nil {
            errores.append("La meta debe estar entre 0 y 5.")
        }
        if materia.tienePractica {
            if abs((pesoTeoriaNumero + pesoLabNumero) - 100.0) > 0.01 || pesoTeoriaNumero <= 0 || pesoTeoriaNumero >= 100 {
                errores.append("Teoría y Laboratorio deben sumar 100% (actual: \(Int((pesoTeoriaNumero + pesoLabNumero).rounded()))%).")
            }
        }
        if abs(sumaCortesTeoria - 100.0) > 0.01 {
            errores.append("Los cortes de Teoría deben sumar 100% (actual: \(Int(sumaCortesTeoria.rounded()))%).")
        }
        if itemsTeoria.isEmpty || abs(sumaTeoria - 100.0) > 0.01 {
            errores.append("Los tipos de Teoría deben sumar 100% (actual: \(Int(sumaTeoria.rounded()))%).")
        }
        if itemsTeoria.contains(where: { $0.nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            errores.append("Todos los tipos de Teoría deben tener nombre.")
        }
        if materia.tienePractica {
            if abs(sumaCortesLab - 100.0) > 0.01 {
                errores.append("Los cortes de Laboratorio deben sumar 100% (actual: \(Int(sumaCortesLab.rounded()))%).")
            }
            if itemsLaboratorio.isEmpty || abs(sumaLaboratorio - 100.0) > 0.01 {
                errores.append("Los tipos de Laboratorio deben sumar 100% (actual: \(Int(sumaLaboratorio.rounded()))%).")
            }
            if itemsLaboratorio.contains(where: { $0.nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                errores.append("Todos los tipos de Laboratorio deben tener nombre.")
            }
        }
        return errores
    }

    var body: some View {
        NavigationStack {
            Form {
                if !erroresValidacion.isEmpty {
                    Section {
                        ForEach(erroresValidacion, id: \.self) { error in
                            Label(error, systemImage: "exclamationmark.triangle.fill")
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                }

                Section {
                    TextField("Nombre de la materia", text: $nombre)
                    HStack {
                        Text("Meta de aprobación")
                        Spacer()
                        TextField("3.0", text: $metaTexto)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                    }
                } header: {
                    Text("General")
                } footer: {
                    if let metaVal = metaNumero {
                        Text("Meta interpretada: \(NotasFormato.textoNota(metaVal))")
                            .foregroundStyle(.indigo)
                    } else if !metaTexto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text("La nota debe estar entre 0 y 5")
                            .foregroundStyle(.red)
                    }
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

                if materia.tienePractica {
                    Section("Porcentaje de la materia") {
                        HStack {
                            Text("Teoría (%)")
                            Spacer()
                            TextField("60", text: $pesoTeoriaTexto)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 70)
                        }
                        HStack {
                            Text("Laboratorio (%)")
                            Spacer()
                            Text("\(Int(pesoLabNumero.rounded()))%")
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Cortes · Teoría (Suma: \(Int(sumaCortesTeoria.rounded()))%)") {
                    filaPorcentaje(titulo: "Corte 1 (%)", texto: $teoriaC1Texto)
                    filaPorcentaje(titulo: "Corte 2 (%)", texto: $teoriaC2Texto)
                    filaPorcentaje(titulo: "Corte 3 (%)", texto: $teoriaC3Texto)
                }

                Section("Tipos en Teoría (Suma: \(Int(sumaTeoria.rounded()))%)") {
                    ForEach($itemsTeoria) { $item in
                        filaCategoriaEditable(item: $item)
                    }
                    Button {
                        abrirNuevaCategoria(esLaboratorio: false)
                    } label: {
                        Label("Agregar tipo en Teoría", systemImage: "plus.circle.fill")
                            .foregroundStyle(.indigo)
                    }
                }

                if materia.tienePractica {
                    Section("Cortes · Laboratorio (Suma: \(Int(sumaCortesLab.rounded()))%)") {
                        filaPorcentaje(titulo: "Corte 1 (%)", texto: $labC1Texto)
                        filaPorcentaje(titulo: "Corte 2 (%)", texto: $labC2Texto)
                        filaPorcentaje(titulo: "Corte 3 (%)", texto: $labC3Texto)
                    }

                    Section("Tipos en Laboratorio (Suma: \(Int(sumaLaboratorio.rounded()))%)") {
                        ForEach($itemsLaboratorio) { $item in
                            filaCategoriaEditable(item: $item)
                        }
                        Button {
                            abrirNuevaCategoria(esLaboratorio: true)
                        } label: {
                            Label("Agregar tipo en Laboratorio", systemImage: "plus.circle.fill")
                                .foregroundStyle(.indigo)
                        }
                    }
                }
            }
            .navigationTitle("Ajustes de materia")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        guardarCambios()
                    }
                    .disabled(!erroresValidacion.isEmpty)
                    .tint(.indigo)
                }
            }
            .onAppear {
                cargarEstadoInicial()
            }
            .confirmationDialog(
                "¿Eliminar \(categoriaPendienteEliminar?.nombre ?? "tipo")?",
                isPresented: Binding(
                    get: { categoriaPendienteEliminar != nil },
                    set: { if !$0 { categoriaPendienteEliminar = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Eliminar tipo y sus notas", role: .destructive) {
                    if let item = categoriaPendienteEliminar {
                        ejecutarEliminacion(item)
                        categoriaPendienteEliminar = nil
                    }
                }
                Button("Cancelar", role: .cancel) {
                    categoriaPendienteEliminar = nil
                }
            } message: {
                Text("Este tipo tiene \(categoriaPendienteEliminar?.cantidadNotas ?? 0) nota(s) registrada(s) que también se borrarán.")
            }
            .sheet(isPresented: $mostrandoNuevaCategoria) {
                NuevaCategoriaSheet(
                    esLaboratorio: nuevaCatEsLab,
                    sugerencias: sugerencias,
                    nombre: $nuevaCatNombre,
                    pesoTexto: $nuevaCatPesoTexto
                ) {
                    agregarNuevaCategoria()
                }
            }
        }
    }

    private func filaPorcentaje(titulo: String, texto: Binding<String>) -> some View {
        HStack {
            Text(titulo)
            Spacer()
            TextField("0", text: texto)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 70)
        }
    }

    private func filaCategoriaEditable(item: Binding<CategoriaEditable>) -> some View {
        HStack(spacing: 10) {
            TextField("Nombre", text: item.nombre)

            TextField("0", text: item.pesoTexto)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 55)

            Text("%")
                .foregroundStyle(.secondary)

            Button(role: .destructive) {
                solicitarEliminar(item.wrappedValue)
            } label: {
                Image(systemName: "minus.circle.fill")
                    .foregroundStyle(.red)
            }
            .buttonStyle(.plain)
        }
    }

    private func cargarEstadoInicial() {
        nombre = materia.nombre
        metaTexto = NotasFormato.textoDefinitiva(materia.meta)
        colorSeleccionado = ColorMateriaOption(rawValue: materia.colorClave) ?? .indigo

        let teoriaComp = materia.componenteTeoria()
        let labComp = materia.componenteLaboratorio()

        let pesoT = teoriaComp?.peso ?? (materia.tienePractica ? materia.pesoTeoria : 100)
        pesoTeoriaTexto = "\(Int(pesoT.rounded()))"

        teoriaC1Texto = "\(Int((teoriaComp?.pesoCorte1 ?? 30).rounded()))"
        teoriaC2Texto = "\(Int((teoriaComp?.pesoCorte2 ?? 30).rounded()))"
        teoriaC3Texto = "\(Int((teoriaComp?.pesoCorte3 ?? 40).rounded()))"

        labC1Texto = "\(Int((labComp?.pesoCorte1 ?? 30).rounded()))"
        labC2Texto = "\(Int((labComp?.pesoCorte2 ?? 30).rounded()))"
        labC3Texto = "\(Int((labComp?.pesoCorte3 ?? 40).rounded()))"

        itemsTeoria = materia.categorias(esLaboratorio: false).map {
            CategoriaEditable(
                original: $0,
                nombre: $0.nombre,
                esLaboratorio: false,
                pesoTexto: "\(Int($0.peso.rounded()))"
            )
        }

        itemsLaboratorio = materia.categorias(esLaboratorio: true).map {
            CategoriaEditable(
                original: $0,
                nombre: $0.nombre,
                esLaboratorio: true,
                pesoTexto: "\(Int($0.peso.rounded()))"
            )
        }
    }

    private func solicitarEliminar(_ item: CategoriaEditable) {
        if item.cantidadNotas > 0 {
            categoriaPendienteEliminar = item
        } else {
            ejecutarEliminacion(item)
        }
    }

    private func ejecutarEliminacion(_ item: CategoriaEditable) {
        if let original = item.original {
            eliminadas.append(original)
        }
        if item.esLaboratorio {
            itemsLaboratorio.removeAll { $0.id == item.id }
        } else {
            itemsTeoria.removeAll { $0.id == item.id }
        }
    }

    private func abrirNuevaCategoria(esLaboratorio: Bool) {
        nuevaCatEsLab = esLaboratorio
        nuevaCatNombre = ""
        nuevaCatPesoTexto = ""
        mostrandoNuevaCategoria = true
    }

    private func agregarNuevaCategoria() {
        let limpio = nuevaCatNombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return }

        let nuevoItem = CategoriaEditable(
            original: nil,
            nombre: limpio,
            esLaboratorio: nuevaCatEsLab,
            pesoTexto: nuevaCatPesoTexto.isEmpty ? "0" : nuevaCatPesoTexto
        )

        if nuevaCatEsLab {
            itemsLaboratorio.append(nuevoItem)
        } else {
            itemsTeoria.append(nuevoItem)
        }
        mostrandoNuevaCategoria = false
    }

    private func guardarCambios() {
        guard erroresValidacion.isEmpty, let metaVal = metaNumero else { return }

        materia.nombre = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        materia.meta = metaVal
        materia.colorClave = colorSeleccionado.rawValue

        let teoriaComp = materia.componenteTeoria() ?? {
            let nuevo = Componente(esLaboratorio: false, peso: materia.tienePractica ? pesoTeoriaNumero : 100, cortesVisibles: 1)
            nuevo.materia = materia
            modelContext.insert(nuevo)
            materia.componentes.append(nuevo)
            return nuevo
        }()

        if materia.tienePractica {
            materia.pesoTeoria = pesoTeoriaNumero
            teoriaComp.peso = pesoTeoriaNumero
        } else {
            materia.pesoTeoria = 100
            teoriaComp.peso = 100
        }

        teoriaComp.pesoCorte1 = Double(teoriaC1Texto.replacingOccurrences(of: ",", with: ".")) ?? 30
        teoriaComp.pesoCorte2 = Double(teoriaC2Texto.replacingOccurrences(of: ",", with: ".")) ?? 30
        teoriaComp.pesoCorte3 = Double(teoriaC3Texto.replacingOccurrences(of: ",", with: ".")) ?? 40

        var labComp: Componente? = materia.componenteLaboratorio()
        if materia.tienePractica {
            let compLab = labComp ?? {
                let nuevo = Componente(esLaboratorio: true, peso: pesoLabNumero, cortesVisibles: 1)
                nuevo.materia = materia
                modelContext.insert(nuevo)
                materia.componentes.append(nuevo)
                return nuevo
            }()
            compLab.peso = pesoLabNumero
            compLab.pesoCorte1 = Double(labC1Texto.replacingOccurrences(of: ",", with: ".")) ?? 30
            compLab.pesoCorte2 = Double(labC2Texto.replacingOccurrences(of: ",", with: ".")) ?? 30
            compLab.pesoCorte3 = Double(labC3Texto.replacingOccurrences(of: ",", with: ".")) ?? 40
            labComp = compLab
        }

        for cat in eliminadas {
            materia.categorias.removeAll { $0.persistentModelID == cat.persistentModelID }
            teoriaComp.categorias.removeAll { $0.persistentModelID == cat.persistentModelID }
            labComp?.categorias.removeAll { $0.persistentModelID == cat.persistentModelID }
            modelContext.delete(cat)
        }

        var ordenActual = 0
        for item in itemsTeoria {
            aplicar(item: item, componente: teoriaComp, orden: ordenActual)
            ordenActual += 1
        }

        if materia.tienePractica, let compLab = labComp {
            ordenActual = 0
            for item in itemsLaboratorio {
                aplicar(item: item, componente: compLab, orden: ordenActual)
                ordenActual += 1
            }
        }

        try? modelContext.save()
        dismiss()
    }

    private func aplicar(item: CategoriaEditable, componente: Componente, orden: Int) {
        let nombreLimpio = item.nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        if let existente = item.original {
            existente.nombre = nombreLimpio
            existente.peso = item.pesoNumero
            existente.orden = orden
            existente.componente = componente
        } else {
            let nueva = CategoriaNota(
                nombre: nombreLimpio,
                esLaboratorio: item.esLaboratorio,
                peso: item.pesoNumero,
                orden: orden
            )
            nueva.componente = componente
            nueva.materia = materia
            modelContext.insert(nueva)
            componente.categorias.append(nueva)
            materia.categorias.append(nueva)
        }
    }
}

private struct NuevaCategoriaSheet: View {
    @Environment(\.dismiss) private var dismiss

    let esLaboratorio: Bool
    let sugerencias: [String]
    @Binding var nombre: String
    @Binding var pesoTexto: String
    let onAgregar: () -> Void

    private var esValido: Bool {
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        let peso = Double(pesoTexto.replacingOccurrences(of: ",", with: ".")) ?? -1
        return !limpio.isEmpty && peso > 0 && peso <= 100
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Sugerencias rápidas") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(sugerencias, id: \.self) { sug in
                                Button(sug) {
                                    nombre = sug
                                }
                                .buttonStyle(.bordered)
                                .tint(.indigo)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section(esLaboratorio ? "Nuevo tipo en Laboratorio" : "Nuevo tipo en Teoría") {
                    TextField("Nombre", text: $nombre)
                    TextField("Porcentaje (ej. 50)", text: $pesoTexto)
                        .keyboardType(.decimalPad)
                }
            }
            .navigationTitle("Agregar tipo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Agregar") {
                        onAgregar()
                    }
                    .disabled(!esValido)
                    .tint(.indigo)
                }
            }
        }
        .presentationDetents([.medium])
    }
}