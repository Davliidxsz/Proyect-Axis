import Foundation

// Verificación manual (cortes 30/30/40, meta 3.0 -> umbral 2.95):
// - A (solo teórica; Parcial 60, Quices 40; sin cortes cerrados): C1 parcial 4.0 y quices 3.0; C2 parcial 2.0 y quices 3.5
//   -> acumulado 1.86, pesoEvaluado 0.6, promedioActual 3.10, enCurso con necesaria 2.725 ("2.73").
// - B (igual que A): C1 igual a A; C2 solo parcial 4.5 -> acumulado 1.89, pesoEvaluado 0.48, promedioActual 3.9375, enCurso con necesaria ~2.0385 ("2.04").
// - C (igual que A): C1 parcial 1.0 y quices 1.0; C2 parcial 0.5 y quices 0.5 -> acumulado 0.45, pesoEvaluado 0.6, imposible con necesaria 6.25.
// - D (teórica y práctica, pesoTeoria 60; Teoría: Parcial 60 y Quices 40; Lab: Informe 50 y Quiz 50; corte 1 cerrado):
//   C1 teoría solo parcial 4.0; C1 lab informe 3.0 y quiz 5.0 -> acumulado 1.20, pesoEvaluado 0.30, promedioActual 4.0, enCurso con necesaria 2.5.
// - E (igual que D, corte 1 cerrado): C1 solo teoría con parcial 4.0 y quices 4.0, sin notas de lab (lab excluido en C1)
//   -> T = 0.88, promedioActual 4.0, enCurso con necesaria 2.68.

enum EstadoMateria: Equatable {
    case sinNotas
    case enCurso(notaNecesaria: Double)
    case asegurada
    case imposible(notaNecesaria: Double)
    case finalizada(aprobada: Bool)
}

struct ResumenMateria {
    var acumulado: Double        // puntos sobre 5.0 de la definitiva (normalizado)
    var pesoEvaluado: Double     // 0...1 (normalizado)
    var pesoRestante: Double     // 0...1 (normalizado)
    var promedioActual: Double?  // acumulado / pesoEvaluado; nil si pesoEvaluado == 0
    var estado: EstadoMateria
}

extension Materia {
    func pesoDelCorte(_ corte: Int) -> Double {
        switch corte {
        case 1: return pesoCorte1
        case 2: return pesoCorte2
        case 3: return pesoCorte3
        default: return 0
        }
    }

    func corteCerrado(_ corte: Int) -> Bool {
        switch corte {
        case 1: return corte1Cerrado
        case 2: return corte2Cerrado
        case 3: return corte3Cerrado
        default: return false
        }
    }

    func pesoBloque(esLaboratorio: Bool) -> Double {
        if esLaboratorio {
            return tienePractica ? (100.0 - pesoTeoria) : 0.0
        } else {
            return tienePractica ? pesoTeoria : 100.0
        }
    }

    func categorias(esLaboratorio: Bool) -> [CategoriaNota] {
        if esLaboratorio && !tienePractica {
            return []
        }
        return categorias
            .filter { $0.esLaboratorio == esLaboratorio }
            .sorted { $0.orden < $1.orden }
    }

    func sumaPesosCategorias(esLaboratorio: Bool) -> Double {
        categorias(esLaboratorio: esLaboratorio).reduce(0.0) { $0 + $1.peso }
    }

    func sumaPesosCortes() -> Double {
        pesoCorte1 + pesoCorte2 + pesoCorte3
    }

    func promedioComponente(corte: Int, esLaboratorio: Bool) -> Double? {
        if esLaboratorio && !tienePractica {
            return nil
        }
        let cats = categorias(esLaboratorio: esLaboratorio)
        var sumaPonderada = 0.0
        var sumaPesos = 0.0

        for cat in cats {
            let notasCorte = cat.notas.filter { $0.corte == corte }
            if !notasCorte.isEmpty {
                let promedioSimple = notasCorte.reduce(0.0) { $0 + $1.valor } / Double(notasCorte.count)
                sumaPonderada += cat.peso * promedioSimple
                sumaPesos += cat.peso
            }
        }

        guard sumaPesos > 0 else { return nil }
        return sumaPonderada / sumaPesos
    }

    func promedioCorte(_ corte: Int) -> Double? {
        var sumaPonderada = 0.0
        var sumaPesos = 0.0

        for esLab in [false, true] {
            let pesoBloque = pesoBloque(esLaboratorio: esLab)
            if pesoBloque > 0, let promComp = promedioComponente(corte: corte, esLaboratorio: esLab) {
                sumaPonderada += pesoBloque * promComp
                sumaPesos += pesoBloque
            }
        }

        guard sumaPesos > 0 else { return nil }
        return sumaPonderada / sumaPesos
    }

    func calcularResumen() -> ResumenMateria {
        var acumuladoBruto = 0.0
        var evaluadoBruto = 0.0
        var restanteBruto = 0.0

        let cortes = [1, 2, 3]
        let bloques: [Bool] = tienePractica ? [false, true] : [false]

        for corte in cortes {
            let factorCorte = pesoDelCorte(corte) / 100.0
            if factorCorte <= 0 { continue }

            let cerrado = corteCerrado(corte)

            for esLab in bloques {
                let factorBloque = pesoBloque(esLaboratorio: esLab) / 100.0
                if factorBloque <= 0 { continue }

                let cats = categorias(esLaboratorio: esLab)

                if cerrado {
                    let tieneAlgunaNotaEnCorte = cats.contains { !$0.notas.filter { $0.corte == corte }.isEmpty }
                    if tieneAlgunaNotaEnCorte, let promComp = promedioComponente(corte: corte, esLaboratorio: esLab) {
                        let parte = factorBloque * factorCorte
                        evaluadoBruto += parte
                        acumuladoBruto += parte * promComp
                    }
                } else {
                    for cat in cats {
                        let parte = factorBloque * factorCorte * (cat.peso / 100.0)
                        if parte <= 0 { continue }

                        let notasCatCorte = cat.notas.filter { $0.corte == corte }
                        if !notasCatCorte.isEmpty {
                            let promCat = notasCatCorte.reduce(0.0) { $0 + $1.valor } / Double(notasCatCorte.count)
                            evaluadoBruto += parte
                            acumuladoBruto += parte * promCat
                        } else {
                            restanteBruto += parte
                        }
                    }
                }
            }
        }

        let total = evaluadoBruto + restanteBruto
        if evaluadoBruto == 0 || total == 0 {
            return ResumenMateria(
                acumulado: 0,
                pesoEvaluado: 0,
                pesoRestante: 0,
                promedioActual: nil,
                estado: .sinNotas
            )
        }

        let acumuladoNorm = acumuladoBruto / total
        let evaluadoNorm = evaluadoBruto / total
        let restanteNorm = restanteBruto / total
        let promedioActual = acumuladoNorm / evaluadoNorm
        let umbral = meta - 0.05

        let estado: EstadoMateria
        if restanteNorm < 0.0001 {
            estado = .finalizada(aprobada: acumuladoNorm >= umbral - 0.000001)
        } else {
            let necesaria = (umbral - acumuladoNorm) / restanteNorm
            if necesaria <= 0 {
                estado = .asegurada
            } else if necesaria > 5.0 {
                estado = .imposible(notaNecesaria: necesaria)
            } else {
                estado = .enCurso(notaNecesaria: necesaria)
            }
        }

        return ResumenMateria(
            acumulado: acumuladoNorm,
            pesoEvaluado: evaluadoNorm,
            pesoRestante: restanteNorm,
            promedioActual: promedioActual,
            estado: estado
        )
    }
}

enum NotasFormato {
    private static let posixLocale = Locale(identifier: "en_US_POSIX")

    static func redondearDefinitiva(_ x: Double) -> Double {
        ((x * 10.0) + 0.5 + 1e-9).rounded(.down) / 10.0
    }

    static func textoNota(_ x: Double) -> String {
        String(format: "%.2f", locale: posixLocale, x)
    }

    static func textoDefinitiva(_ x: Double) -> String {
        let redondeada = redondearDefinitiva(x)
        return String(format: "%.1f", locale: posixLocale, redondeada)
    }

    static func textoNecesaria(_ x: Double) -> String {
        let redondeada = ceil(x * 100.0 - 1e-9) / 100.0
        return String(format: "%.2f", locale: posixLocale, redondeada)
    }
}