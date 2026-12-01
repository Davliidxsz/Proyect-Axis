import Foundation
import SwiftData

@Model
final class Materia {
    var nombre: String = ""
    var tienePractica: Bool = false
    var pesoTeoria: Double = 100     // % de la materia que vale la teoría (100 si no hay práctica)
    var meta: Double = 3.0
    var pesoCorte1: Double = 30
    var pesoCorte2: Double = 30
    var pesoCorte3: Double = 40
    var corte1Cerrado: Bool = false
    var corte2Cerrado: Bool = false
    var corte3Cerrado: Bool = false
    var creadaEn: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \CategoriaNota.materia)
    var categorias: [CategoriaNota] = []

    init(nombre: String, tienePractica: Bool) {
        self.nombre = nombre
        self.tienePractica = tienePractica
        self.pesoTeoria = tienePractica ? 60 : 100
    }
}

@Model
final class CategoriaNota {
    var nombre: String = ""
    var esLaboratorio: Bool = false   // false = teoría, true = laboratorio
    var peso: Double = 0              // % dentro de su bloque (teoría o laboratorio), 0 a 100
    var orden: Int = 0
    var materia: Materia?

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
    // Categorías iniciales (sin asociar a ninguna materia): Teoría = Parcial 60 y "Quices / Talleres" 40.
    // Si tienePractica, agrega además "Laboratorio" 100 en el bloque de laboratorio.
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
}