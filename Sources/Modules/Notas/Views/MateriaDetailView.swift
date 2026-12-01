import SwiftData
import SwiftUI

struct MateriaDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var materia: Materia

    @State private var seleccionPestana: Int = 0 // 0 = Teoría, 1 = Laboratorio
    @State private var corteParaNuevaNota: Int?
    @State private var notaAEditar: Nota?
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

        ScrollView {
            VStack(spacing: 16) {
                ResumenGeneralCardView(materia: materia, resumen: resumenGeneral)

                if materia.tienePractica {
                    Picker("Componente", selection: $seleccionPestana) {
                        Text("Teoría (\(Int((materia.componenteTeoria()?.peso ?? materia.pesoTeoria).rounded()))%)")
                            .tag(0)
                        Text("Laboratorio (\(Int((materia.componenteLaboratorio()?.peso ?? max(0, 100 - materia.pesoTeoria)).rounded()))%)")
                            .tag(1)
                    }
                    .pickerStyle(.segmented)
                }

                if let comp = componenteActivo {
                    let resumenComp = materia.calcularResumen(componente: comp)
                    ComponenteResumenCardView(
                        materia: materia,
                        componente: comp,
                        resumen: resumenComp
                    )

                    let visibles = max(1, min(3, comp.cortesVisibles))

                    ForEach(1...visibles, id: \.self) { corte in
                        CorteSectionView(
                            materia: materia,
                            componente: comp,
                            corte: corte,
                            resumenGeneral: resumenGeneral,
                            onToggleCambio: { refrescoVersion += 1 },
                            onAgregarNota: { corteParaNuevaNota = corte },
                            onEditarNota: { notaAEditar = $0 },
                            onEliminarNota: { eliminarNota($0) }
                        )
                    }

                    if visibles < 3 {
                        Button {
                            comp.cortesVisibles = visibles + 1
                            refrescoVersion += 1
                        } label: {
                            HStack {
                                Image(systemName: "plus.square.fill")
                                Text("Agregar Corte \(visibles + 1)")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.indigo.opacity(0.16))
                            .foregroundStyle(.indigo)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }

                    if visibles > 1 && !comp.tieneNotasEnCorte(visibles) {
                        Button(role: .destructive) {
                            comp.cortesVisibles = visibles - 1
                            refrescoVersion += 1
                        } label: {
                            HStack {
                                Image(systemName: "minus.circle")
                                Text("Quitar Corte \(visibles)")
                            }
                            .font(.subheadline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
        }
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
    }

    private func eliminarNota(_ nota: Nota) {
        modelContext.delete(nota)
        refrescoVersion += 1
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
    let materia: Materia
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

private struct CorteSectionView: View {
    let materia: Materia
    @Bindable var componente: Componente
    let corte: Int
    let resumenGeneral: ResumenMateria

    let onToggleCambio: () -> Void
    let onAgregarNota: () -> Void
    let onEditarNota: (Nota) -> Void
    let onEliminarNota: (Nota) -> Void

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

    var body: some View {
        let prom = componente.promedioCorte(corte)
        let estaCerrado = componente.corteCerrado(corte)
        let necesariaCorte = materia.notaNecesariaParaCorte(corte, componente: componente)

        VStack(alignment: .leading, spacing: 12) {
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

            HStack {
                Text("Corte terminado")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(estaCerrado ? "Sí" : "No")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(estaCerrado ? .indigo : .secondary)
            }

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

                    if case .enCurso(let necMateria) = resumenGeneral.estado {
                        Text("Para pasar la materia necesitas \(NotasFormato.textoNecesaria(necMateria)) de promedio en lo que falta")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .tertiarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            if !notasDelCorte.isEmpty {
                Divider()

                VStack(spacing: 8) {
                    ForEach(notasDelCorte) { nota in
                        NotaRowItem(
                            nota: nota,
                            onTap: { onEditarNota(nota) },
                            onDelete: { onEliminarNota(nota) }
                        )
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
                .padding(.vertical, 12)
                .background(Color.indigo.opacity(0.16))
                .foregroundStyle(.indigo)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct NotaRowItem: View {
    let nota: Nota
    let onTap: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Button(action: onTap) {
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
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive, action: onDelete) {
                Label("Eliminar", systemImage: "trash")
            }
        }
    }
}