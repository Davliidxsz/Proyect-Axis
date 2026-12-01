import Foundation
import SwiftData

@Model
final class Materia {
    var nombre: String = ""
    var tienePractica: Bool = false
    var pesoTeoria: Double = 100     // % de la materia que vale la teoría (100 si no hay práctica)
    var meta: Double = 3.0
    var colorClave: String = "indigo"
    var pesoCorte1: Double = 30      // obsoleto: migrado a Componente
    var pesoCorte2: Double = 30      // obsoleto: migrado a Componente
    var pesoCorte3: Double = 40      // obsoleto: migrado a Componente
    var corte1Cerrado: Bool = false  // obsoleto
    var corte2Cerrado: Bool = false  // obsoleto
    var corte3Cerrado: Bool = false  // obsoleto
    var creadaEn: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \CategoriaNota.materia)
    var categorias: [CategoriaNota] = []

    @Relationship(deleteRule: .cascade, inverse: \Componente.materia)
    var componentes: [Componente] = []

    init(nombre: String, tienePractica: Bool, colorClave: String = "indigo") {
        self.nombre = nombre
        self.tienePractica = tienePractica
        self.pesoTeoria = tienePractica ? 60 : 100
        self.colorClave = colorClave
    }
}

@Model
final class Componente {
    var esLaboratorio: Bool = false
    var peso: Double = 100
    var pesoCorte1: Double = 30
    var pesoCorte2: Double = 30
    var pesoCorte3: Double = 40
    var cortesVisibles: Int = 3
    var corte1Cerrado: Bool = false  // obsoleto
    var corte2Cerrado: Bool = false  // obsoleto
    var corte3Cerrado: Bool = false  // obsoleto
    var materia: Materia?

    @Relationship(deleteRule: .cascade, inverse: \CategoriaNota.componente)
    var categorias: [CategoriaNota] = []

    init(esLaboratorio: Bool, peso: Double, cortesVisibles: Int = 1) {
        self.esLaboratorio = esLaboratorio
        self.peso = peso
        self.pesoCorte1 = 30
        self.pesoCorte2 = 30
        self.pesoCorte3 = 40
        self.cortesVisibles = cortesVisibles
        self.corte1Cerrado = false
        self.corte2Cerrado = false
        self.corte3Cerrado = false
    }
}

@Model
final class CategoriaNota {
    var nombre: String = ""
    var esLaboratorio: Bool = false   // false = teoría, true = laboratorio
    var peso: Double = 0              // % dentro de su bloque (teoría o laboratorio), 0 a 100
    var orden: Int = 0
    var materia: Materia?
    var componente: Componente?

    @Relationship(deleteRule: .cascade, inverse: \Nota.categoria)
    var notas: [Nota] = []

    init(nombre: String, esLaboratorio: Bool, peso: Double, orden: Int) {
        self.nombre = nombre
        self.esLaboratorio = esLaboratorio
        self.peso = peso
        self.orden = orden
    }
}

@Model
final class Nota {
    var nombre: String = ""
    var valor: Double = 0     // 0.0 a 5.0
    var corte: Int = 1        // 1, 2 o 3
    var fecha: Date = Date()
    var categoria: CategoriaNota?

    init(nombre: String, valor: Double, corte: Int) {
        self.nombre = nombre
        self.valor = valor
        self.corte = corte
    }
}

extension Materia {
    // Categorías iniciales sin asociar a ningún modelo
    func categoriasPorDefecto() -> [CategoriaNota] {
        var lista = [
            CategoriaNota(nombre: "Parcial", esLaboratorio: false, peso: 60, orden: 0),
            CategoriaNota(nombre: "Quices / Talleres", esLaboratorio: false, peso: 40, orden: 1)
        ]
        if tienePractica {
            lista.append(CategoriaNota(nombre: "Laboratorio", esLaboratorio: true, peso: 100, orden: 2))
        }
        return lista
    }

    // Crea y asocia los componentes (1 corte visible al crear) y sus categorías por defecto
    func configurarComponentesIniciales(in context: ModelContext) {
        let teoria = Componente(esLaboratorio: false, peso: tienePractica ? pesoTeoria : 100, cortesVisibles: 1)
        teoria.materia = self
        context.insert(teoria)
        componentes.append(teoria)

        let tParcial = CategoriaNota(nombre: "Parcial", esLaboratorio: false, peso: 60, orden: 0)
        let tQuices = CategoriaNota(nombre: "Quices / Talleres", esLaboratorio: false, peso: 40, orden: 1)
        tParcial.componente = teoria
        tQuices.componente = teoria
        tParcial.materia = self
        tQuices.materia = self
        context.insert(tParcial)
        context.insert(tQuices)
        teoria.categorias.append(contentsOf: [tParcial, tQuices])
        categorias.append(contentsOf: [tParcial, tQuices])

        if tienePractica {
            let lab = Componente(esLaboratorio: true, peso: max(0, 100.0 - pesoTeoria), cortesVisibles: 1)
            lab.materia = self
            context.insert(lab)
            componentes.append(lab)

            let lCat = CategoriaNota(nombre: "Laboratorio", esLaboratorio: true, peso: 100, orden: 0)
            lCat.componente = lab
            lCat.materia = self
            context.insert(lCat)
            lab.categorias.append(lCat)
            categorias.append(lCat)
        }
    }
}