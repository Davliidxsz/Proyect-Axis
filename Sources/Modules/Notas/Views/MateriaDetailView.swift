import SwiftData
import SwiftUI

struct MateriaDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var materia: Materia

    @State private var corteParaNuevaNota: Int?
    @State private var notaAEditar: Nota?
    @State private var mostrandoAjustes = false

    var body: some View {
        let resumen = materia.calcularResumen()

        ScrollView {
            VStack(spacing: 16) {
                ResumenCardView(materia: materia, resumen: resumen)

                CorteSectionView(
                    materia: materia,
                    corte: 1,
                    pesoCorte: materia.pesoCorte1,
                    cerrado: $materia.corte1Cerrado,
                    onAgregarNota: { corteParaNuevaNota = 1 },
                    onEditarNota: { notaAEditar = $0 },
                    onEliminarNota: eliminarNota
                )

                CorteSectionView(
                    materia: materia,
                    corte: 2,
                    pesoCorte: materia.pesoCorte2,
                    cerrado: $materia.corte2Cerrado,
                    onAgregarNota: { corteParaNuevaNota = 2 },
                    onEditarNota: { notaAEditar = $0 },
                    onEliminarNota: eliminarNota
                )

                CorteSectionView(
                    materia: materia,
                    corte: 3,
                    pesoCorte: materia.pesoCorte3,
                    cerrado: $materia.corte3Cerrado,
                    onAgregarNota: { corteParaNuevaNota = 3 },
                    onEditarNota: { notaAEditar = $0 },
                    onEliminarNota: eliminarNota
                )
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
            if let corte = corteParaNuevaNota {
                NotaFormView(materia: materia, corte: corte, notaExistente: nil)
            }
        }
        .sheet(item: $notaAEditar) { nota in
            NotaFormView(materia: materia, corte: nota.corte, notaExistente: nota)
        }
        .sheet(isPresented: $mostrandoAjustes) {
            MateriaAjustesView(materia: materia)
        }
    }

    private func eliminarNota(_ nota: Nota) {
        modelContext.delete(nota)
    }
}

private struct ResumenCardView: View {
    let materia: Materia
    let resumen: ResumenMateria

    var body: some View {
        VStack(spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Nota actual")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let actual = resumen.promedioActual {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(NotasFormato.textoDefinitiva(actual))
                                .font(.system(size: 36, weight: .bold).monospacedDigit())
                            Text("(\(NotasFormato.textoNota(actual)))")
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Text("—")
                            .font(.system(size: 36, weight: .bold))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("Meta")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(NotasFormato.textoDefinitiva(materia.meta))
                        .font(.title3.bold().monospacedDigit())
                        .foregroundStyle(.indigo)
                }
            }

            Divider()

            HStack {
                Text(textoEstado(resumen.estado))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(colorEstado(resumen.estado))

                Spacer()

                let porcentaje = Int((resumen.pesoEvaluado * 100.0).rounded())
                Text("Evaluado: \(porcentaje)%")
                    .font(.caption.monospacedDigit())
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
            return "Sin notas registradas"
        case .enCurso(let necesaria):
            return "Necesitas \(NotasFormato.textoNecesaria(necesaria)) en lo restante"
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

private struct CorteSectionView: View {
    let materia: Materia
    let corte: Int
    let pesoCorte: Double
    @Binding var cerrado: Bool

    let onAgregarNota: () -> Void
    let onEditarNota: (Nota) -> Void
    let onEliminarNota: (Nota) -> Void

    private var notasDelCorte: [Nota] {
        var resultado: [Nota] = []
        let catsTeoria = materia.categorias(esLaboratorio: false)
        for cat in catsTeoria {
            let notasCat = cat.notas
                .filter { $0.corte == corte }
                .sorted { $0.fecha < $1.fecha }
            resultado.append(contentsOf: notasCat)
        }
        if materia.tienePractica {
            let catsLab = materia.categorias(esLaboratorio: true)
            for cat in catsLab {
                let notasCat = cat.notas
                    .filter { $0.corte == corte }
                    .sorted { $0.fecha < $1.fecha }
                resultado.append(contentsOf: notasCat)
            }
        }
        return resultado
    }

    var body: some View {
        let prom = materia.promedioCorte(corte)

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

                Toggle("Corte terminado", isOn: $cerrado)
                    .labelsHidden()
                    .tint(.indigo)
            }

            HStack {
                Text("Corte terminado")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(cerrado ? "Sí" : "No")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(cerrado ? .indigo : .secondary)
            }

            if !notasDelCorte.isEmpty {
                Divider()

                VStack(spacing: 8) {
                    ForEach(notasDelCorte) { nota in
                        NotaRowItem(
                            nota: nota,
                            mostrarBloque: materia.tienePractica,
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
    let mostrarBloque: Bool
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
                        let prefijo = mostrarBloque ? (cat.esLaboratorio ? "Lab · " : "Teoría · ") : ""
                        Text("\(prefijo)\(cat.nombre)")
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
                Label("Eliminar nota", systemImage: "trash")
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive, action: onDelete) {
                Label("Eliminar", systemImage: "trash")
            }
        }
    }
}