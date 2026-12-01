import SwiftData
import SwiftUI

struct MateriaDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var materia: Materia

    @State private var seleccionPestana: Int = 0 // 0 = Teoría, 1 = Laboratorio
    @State private var corteParaNuevaNota: Int?
    @State private var notaAEditar: Nota?
    @State private var notaAEliminar: Nota?
    @State private var mostrandoAjustes = false
    @State private var refrescoVersion: Int = 0

    private var componenteActivo: Componente? {
        if materia.tienePractica {
            return seleccionPestana == 1 ? materia.componenteLaboratorio() : materia.componenteTeoria()
        } else {
            return materia.componenteTeoria()
        }
    }

    var body: some View {
        let _ = refrescoVersion
        let resumenGeneral = materia.calcularResumen()

        List {
            Section {
                ResumenGeneralCardView(materia: materia, resumen: resumenGeneral)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            if materia.tienePractica {
                Section {
                    Picker("Componente", selection: $seleccionPestana) {
                        Text("Teoría (\(Int((materia.componenteTeoria()?.peso ?? materia.pesoTeoria).rounded()))%)")
                            .tag(0)
                        Text("Laboratorio (\(Int((materia.componenteLaboratorio()?.peso ?? max(0, 100 - materia.pesoTeoria)).rounded()))%)")
                            .tag(1)
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
                }
            }

            if let comp = componenteActivo {
                let resumenComp = materia.calcularResumen(componente: comp)
                let visibles = max(1, min(3, comp.cortesVisibles))

                Section {
                    ComponenteResumenCardView(
                        componente: comp,
                        resumen: resumenComp
                    )
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                ForEach(1...visibles, id: \.self) { corte in
                    CorteSectionRows(
                        materia: materia,
                        componente: comp,
                        corte: corte,
                        resumenGeneral: resumenGeneral,
                        onToggleCambio: { refrescoVersion += 1 },
                        onAgregarNota: { corteParaNuevaNota = corte },
                        onEditarNota: { notaAEditar = $0 },
                        onSolicitarEliminarNota: { notaAEliminar = $0 }
                    )
                }

                if visibles < 3 || (visibles > 1 && !comp.tieneNotasEnCorte(visibles)) {
                    Section {
                        if visibles < 3 {
                            Button {
                                comp.cortesVisibles = visibles + 1
                                try? modelContext.save()
                                refrescoVersion += 1
                            } label: {
                                HStack {
                                    Image(systemName: "plus.square.fill")
                                    Text("Agregar Corte \(visibles + 1)")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .foregroundStyle(.indigo)
                            }
                        }

                        if visibles > 1 && !comp.tieneNotasEnCorte(visibles) {
                            Button(role: .destructive) {
                                comp.cortesVisibles = visibles - 1
                                try? modelContext.save()
                                refrescoVersion += 1
                            } label: {
                                HStack {
                                    Image(systemName: "minus.circle")
                                    Text("Quitar Corte \(visibles)")
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                    }
                    .listRowBackground(Color(uiColor: .secondarySystemGroupedBackground))
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(materia.nombre)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    mostrandoAjustes = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .foregroundStyle(.indigo)
                }
            }
        }
        .sheet(
            isPresented: Binding(
                get: { corteParaNuevaNota != nil },
                set: { if !$0 { corteParaNuevaNota = nil } }
            )
        ) {
            if let corte = corteParaNuevaNota, let comp = componenteActivo {
                NotaFormView(
                    materia: materia,
                    componente: comp,
                    corte: corte,
                    notaExistente: nil,
                    onGuardarExitoso: { refrescoVersion += 1 }
                )
            }
        }
        .sheet(item: $notaAEditar) { nota in
            NotaFormView(
                materia: materia,
                componente: nota.categoria?.componente ?? componenteActivo,
                corte: nota.corte,
                notaExistente: nota,
                onGuardarExitoso: { refrescoVersion += 1 }
            )
        }
        .sheet(isPresented: $mostrandoAjustes, onDismiss: {
            refrescoVersion += 1
        }) {
            MateriaAjustesView(materia: materia)
        }
        .confirmationDialog(
            "¿Eliminar \(notaAEliminar?.nombre.isEmpty == false ? (notaAEliminar?.nombre ?? "esta nota") : (notaAEliminar?.categoria?.nombre ?? "esta nota"))?",
            isPresented: Binding(
                get: { notaAEliminar != nil },
                set: { if !$0 { notaAEliminar = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Eliminar nota", role: .destructive) {
                if let nota = notaAEliminar {
                    notaAEliminar = nil
                    modelContext.delete(nota)
                    try? modelContext.save()
                    refrescoVersion += 1
                }
            }
            Button("Cancelar", role: .cancel) {
                notaAEliminar = nil
            }
        }
    }
}

private struct ResumenGeneralCardView: View {
    let materia: Materia
    let resumen: ResumenMateria

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(materia.tienePractica ? "Definitiva combinada" : "Nota actual")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let actual = resumen.promedioActual {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(NotasFormato.textoDefinitiva(actual))
                                .font(.system(size: 32, weight: .bold).monospacedDigit())
                            Text("(\(NotasFormato.textoNota(actual)))")
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Text("—")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("Meta")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(NotasFormato.textoDefinitiva(materia.meta))
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(.indigo)
                }
            }

            Text(textoEstadoMateria(resumen.estado))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(colorEstado(resumen.estado))

            if case .enCurso(let necesaria) = resumen.estado {
                Text("Para pasar la materia necesitas \(NotasFormato.textoNecesaria(necesaria)) de promedio en lo que falta")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func textoEstadoMateria(_ estado: EstadoMateria) -> String {
        switch estado {
        case .sinNotas:
            return "Sin notas registradas"
        case .enCurso(let necesaria):
            return "En curso · Necesitas \(NotasFormato.textoNecesaria(necesaria)) en lo restante"
        case .asegurada:
            return "Aprobación asegurada"
        case .imposible(let necesaria):
            return "Meta imposible (\(NotasFormato.textoNecesaria(necesaria)))"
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

private struct ComponenteResumenCardView: View {
    let componente: Componente
    let resumen: ResumenMateria

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(componente.esLaboratorio ? "Resumen Laboratorio" : "Resumen Teoría")
                    .font(.subheadline.weight(.semibold))
                if let actual = resumen.promedioActual {
                    Text("Promedio del componente: \(NotasFormato.textoNota(actual))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                } else {
                    Text("Sin notas en este componente")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            let porcentaje = Int((resumen.pesoEvaluado * 100.0).rounded())
            Text("Evaluado: \(porcentaje)%")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.indigo)
        }
        .padding(14)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct CorteSectionRows: View {
    let materia: Materia
    @Bindable var componente: Componente
    let corte: Int
    let resumenGeneral: ResumenMateria

    let onToggleCambio: () -> Void
    let onAgregarNota: () -> Void
    let onEditarNota: (Nota) -> Void
    let onSolicitarEliminarNota: (Nota) -> Void

    private var cerradoBinding: Binding<Bool> {
        switch corte {
        case 1:
            return Binding(
                get: { componente.corte1Cerrado },
                set: { componente.corte1Cerrado = $0; onToggleCambio() }
            )
        case 2:
            return Binding(
                get: { componente.corte2Cerrado },
                set: { componente.corte2Cerrado = $0; onToggleCambio() }
            )
        default:
            return Binding(
                get: { componente.corte3Cerrado },
                set: { componente.corte3Cerrado = $0; onToggleCambio() }
            )
        }
    }

    private var pesoCorte: Double {
        componente.pesoDelCorte(corte)
    }

    private var notasDelCorte: [Nota] {
        var resultado: [Nota] = []
        for cat in componente.categoriasOrdenadas() {
            let notasCat = cat.notas
                .filter { $0.corte == corte }
                .sorted { $0.fecha < $1.fecha }
            resultado.append(contentsOf: notasCat)
        }
        return resultado
    }

    private var categoriasPendientes: [CategoriaNota] {
        componente.categoriasOrdenadas().filter { cat in
            cat.notas.filter { $0.corte == corte }.isEmpty
        }
    }

    private var categoriaObjetivoCorte3: CategoriaNota? {
        guard corte == 3 else { return nil }
        if let parcial = categoriasPendientes.first(where: { $0.nombre.lowercased().contains("parcial") }) {
            return parcial
        }
        return categoriasPendientes.max(by: { $0.peso < $1.peso })
    }

    var body: some View {
        let prom = componente.promedioCorte(corte)
        let estaCerrado = componente.corteCerrado(corte)
        let necesariaCorte = materia.notaNecesariaParaCorte(corte, componente: componente)
        let catC3 = categoriaObjetivoCorte3
        let necesariaParcialC3 = catC3.flatMap { materia.notaNecesariaEnTipoParaMateria(corte: 3, categoria: $0) }

        Section {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Corte \(corte) (\(Int(pesoCorte.rounded()))%)")
                        .font(.headline)
                    if let prom {
                        Text("Promedio: \(NotasFormato.textoNota(prom))")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.indigo)
                    } else {
                        Text("Sin notas en este corte")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Toggle("Corte terminado", isOn: cerradoBinding)
                    .labelsHidden()
                    .tint(.indigo)
            }
            .listRowBackground(Color(uiColor: .secondarySystemGroupedBackground))

            HStack {
                Text("Corte terminado")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(estaCerrado ? "Sí" : "No")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(estaCerrado ? .indigo : .secondary)
            }
            .listRowBackground(Color(uiColor: .secondarySystemGroupedBackground))

            if !estaCerrado && !categoriasPendientes.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    if let nec = necesariaCorte {
                        if nec <= 0 {
                            Text("Corte asegurado")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.green)
                        } else if nec > 5.0 {
                            Text("Imposible pasar el corte")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.red)
                        } else {
                            let textoNec = NotasFormato.textoNecesaria(nec)
                            ForEach(categoriasPendientes) { cat in
                                Text("Necesitas \(textoNec) en \(cat.nombre) para pasar el corte")
                                    .font(.caption)
                                    .foregroundStyle(.indigo)
                            }
                        }
                    }

                    if let necC3 = necesariaParcialC3 {
                        if necC3 <= 0 {
                            Text("Materia asegurada")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.green)
                        } else if necC3 > 5.0 {
                            Text("Imposible con este parcial")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.red)
                        } else {
                            Text("Necesitas \(NotasFormato.textoNecesaria(necC3)) en el parcial del corte 3 para pasar la materia")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.indigo)
                        }
                    }

                    if case .enCurso(let necMateria) = resumenGeneral.estado {
                        Text("Para pasar la materia necesitas \(NotasFormato.textoNecesaria(necMateria)) de promedio en lo que falta")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 2)
                .listRowBackground(Color(uiColor: .secondarySystemGroupedBackground))
            }

            ForEach(notasDelCorte) { nota in
                Button {
                    onEditarNota(nota)
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(nota.nombre.isEmpty ? (nota.categoria?.nombre ?? "Nota") : nota.nombre)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)

                            if let cat = nota.categoria {
                                Text(cat.nombre)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Spacer()

                        Text(NotasFormato.textoNota(nota.valor))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.primary)

                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(Color(uiColor: .secondarySystemGroupedBackground))
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        onSolicitarEliminarNota(nota)
                    } label: {
                        Label("Eliminar", systemImage: "trash")
                    }
                }
            }

            Button {
                onAgregarNota()
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Agregar nota")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .foregroundStyle(.indigo)
            }
            .listRowBackground(Color(uiColor: .secondarySystemGroupedBackground))
        }
    }
}