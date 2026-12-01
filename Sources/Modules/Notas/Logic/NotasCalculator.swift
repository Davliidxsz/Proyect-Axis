import Foundation

// Verificación manual:
// Con cortes 30/30/40, meta 3.0, Parcial 60 y Quices 40:
// C1 parcial 4.0 y quices 3.0 (0.3 * 3.6 = 1.08), C2 parcial 2.0 y quices 3.5 (0.3 * 2.6 = 0.78) -> acumulado = 1.86.
// C3 quices = 3.0 (0.4 * 0.4 * 3.0 = 0.48), pendiente parcial C3: s = 0.4 * 0.6 = 0.24, otros = 0, T = 1.0.
// Nota necesaria en parcial C3 para 3.0: (3.0 * 1.0 - (1.86 + 0.48) - 0) / 0.24 = 0.66 / 0.24 = 2.75.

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

extension Componente {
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

    func categoriasOrdenadas() -> [CategoriaNota] {
        categorias.sorted { $0.orden < $1.orden }
    }

    func sumaPesosCategorias() -> Double {
        categoriasOrdenadas().reduce(0.0) { $0 + $1.peso }
    }

    func sumaPesosCortes() -> Double {
        pesoCorte1 + pesoCorte2 + pesoCorte3
    }

    func promedioCorte(_ corte: Int) -> Double? {
        var sumaPonderada = 0.0
        var sumaPesos = 0.0

        for cat in categoriasOrdenadas() {
            let notasCat = cat.notas.filter { $0.corte == corte }
            if !notasCat.isEmpty {
                let prom = notasCat.reduce(0.0) { $0 + $1.valor } / Double(notasCat.count)
                sumaPonderada += cat.peso * prom
                sumaPesos += cat.peso
            }
        }

        guard sumaPesos > 0 else { return nil }
        return sumaPonderada / sumaPesos
    }

    func tieneNotasEnCorte(_ corte: Int) -> Bool {
        categoriasOrdenadas().contains { cat in
            !cat.notas.filter { $0.corte == corte }.isEmpty
        }
    }
}

extension Materia {
    func componenteTeoria() -> Componente? {
        componentes.first { !$0.esLaboratorio }
    }

    func componenteLaboratorio() -> Componente? {
        guard tienePractica else { return nil }
        return componentes.first { $0.esLaboratorio }
    }

    func componentesActivos() -> [Componente] {
        if tienePractica {
            var lista: [Componente] = []
            if let t = componenteTeoria() { lista.append(t) }
            if let l = componenteLaboratorio() { lista.append(l) }
            return lista
        } else {
            if let t = componenteTeoria() { return [t] }
            return []
        }
    }

    func pesoDelCorte(_ corte: Int) -> Double {
        componenteTeoria()?.pesoDelCorte(corte) ?? {
            switch corte {
            case 1: return pesoCorte1
            case 2: return pesoCorte2
            case 3: return pesoCorte3
            default: return 0
            }
        }()
    }

    func corteCerrado(_ corte: Int) -> Bool {
        componenteTeoria()?.corteCerrado(corte) ?? {
            switch corte {
            case 1: return corte1Cerrado
            case 2: return corte2Cerrado
            case 3: return corte3Cerrado
            default: return false
            }
        }()
    }

    func pesoBloque(esLaboratorio: Bool) -> Double {
        if esLaboratorio {
            guard tienePractica else { return 0 }
            return componenteLaboratorio()?.peso ?? max(0, 100.0 - pesoTeoria)
        } else {
            return componenteTeoria()?.peso ?? (tienePractica ? pesoTeoria : 100.0)
        }
    }

    func categorias(esLaboratorio: Bool) -> [CategoriaNota] {
        if esLaboratorio && !tienePractica {
            return []
        }
        if let comp = esLaboratorio ? componenteLaboratorio() : componenteTeoria() {
            return comp.categoriasOrdenadas()
        }
        return categorias
            .filter { $0.esLaboratorio == esLaboratorio }
            .sorted { $0.orden < $1.orden }
    }

    func sumaPesosCategorias(esLaboratorio: Bool) -> Double {
        categorias(esLaboratorio: esLaboratorio).reduce(0.0) { $0 + $1.peso }
    }

    func sumaPesosCortes() -> Double {
        componenteTeoria()?.sumaPesosCortes() ?? (pesoCorte1 + pesoCorte2 + pesoCorte3)
    }

    func promedioComponente(corte: Int, esLaboratorio: Bool) -> Double? {
        if esLaboratorio && !tienePractica {
            return nil
        }
        if let comp = esLaboratorio ? componenteLaboratorio() : componenteTeoria() {
            return comp.promedioCorte(corte)
        }
        let cats = categorias(esLaboratorio: esLaboratorio)
        var sumaPonderada = 0.0
        var sumaPesos = 0.0
        for cat in cats {
            let notasCorte = cat.notas.filter { $0.corte == corte }
            if !notasCorte.isEmpty {
                let prom = notasCorte.reduce(0.0) { $0 + $1.valor } / Double(notasCorte.count)
                sumaPonderada += cat.peso * prom
                sumaPesos += cat.peso
            }
        }
        guard sumaPesos > 0 else { return nil }
        return sumaPonderada / sumaPesos
    }

    func promedioCorte(_ corte: Int) -> Double? {
        var sumaPonderada = 0.0
        var sumaPesos = 0.0

        for comp in componentesActivos() {
            if comp.peso > 0, let prom = comp.promedioCorte(corte) {
                sumaPonderada += comp.peso * prom
                sumaPesos += comp.peso
            }
        }

        guard sumaPesos > 0 else { return nil }
        return sumaPonderada / sumaPesos
    }

    func notaNecesariaParaCorte(_ corte: Int, componente: Componente) -> Double? {
        let cats = componente.categoriasOrdenadas()
        var conocido = 0.0
        var pendiente = 0.0

        for cat in cats {
            let factorCat = cat.peso / 100.0
            let notasCorte = cat.notas.filter { $0.corte == corte }
            if !notasCorte.isEmpty {
                let prom = notasCorte.reduce(0.0) { $0 + $1.valor } / Double(notasCorte.count)
                conocido += factorCat * prom
            } else {
                pendiente += factorCat
            }
        }

        guard pendiente > 0.000001 else { return nil }
        return (meta - conocido) / pendiente
    }

    func notaNecesariaEnTipoParaMateria(corte: Int, categoria: CategoriaNota) -> Double? {
        guard let comp = categoria.componente else { return nil }
        guard !comp.corteCerrado(corte) else { return nil }
        guard categoria.notas.filter({ $0.corte == corte }).isEmpty else { return nil }

        let s = (comp.peso / 100.0) * (comp.pesoDelCorte(corte) / 100.0) * (categoria.peso / 100.0)
        guard s > 0.000001 else { return nil }

        let bruto = calcularBrutoMateria()
        let total = bruto.evaluado + bruto.restante
        guard total > 0.000001 else { return nil }

        if bruto.evaluado <= 0.000001 {
            return meta
        }

        let promedioActual = bruto.acumulado / bruto.evaluado
        let otros = max(0.0, bruto.restante - s)
        return (meta * total - bruto.acumulado - otros * promedioActual) / s
    }

    func calcularResumen(componente: Componente) -> ResumenMateria {
        var acumuladoBruto = 0.0
        var evaluadoBruto = 0.0
        var restanteBruto = 0.0

        let factorComp = componente.peso / 100.0
        if factorComp > 0 {
            for corte in [1, 2, 3] {
                let factorCorte = componente.pesoDelCorte(corte) / 100.0
                if factorCorte <= 0 { continue }

                let cats = componente.categoriasOrdenadas()
                if componente.corteCerrado(corte) {
                    if componente.tieneNotasEnCorte(corte), let promCorte = componente.promedioCorte(corte) {
                        let parte = factorComp * factorCorte
                        evaluadoBruto += parte
                        acumuladoBruto += parte * promCorte
                    }
                } else {
                    for cat in cats {
                        let parte = factorComp * factorCorte * (cat.peso / 100.0)
                        if parte <= 0 { continue }

                        let notasCat = cat.notas.filter { $0.corte == corte }
                        if !notasCat.isEmpty {
                            let promCat = notasCat.reduce(0.0) { $0 + $1.valor } / Double(notasCat.count)
                            evaluadoBruto += parte
                            acumuladoBruto += parte * promCat
                        } else {
                            restanteBruto += parte
                        }
                    }
                }
            }
        }

        return armarResumen(
            acumuladoBruto: acumuladoBruto,
            evaluadoBruto: evaluadoBruto,
            restanteBruto: restanteBruto
        )
    }

    func calcularResumen() -> ResumenMateria {
        let bruto = calcularBrutoMateria()
        return armarResumen(
            acumuladoBruto: bruto.acumulado,
            evaluadoBruto: bruto.evaluado,
            restanteBruto: bruto.restante
        )
    }

    private func calcularBrutoMateria() -> (acumulado: Double, evaluado: Double, restante: Double) {
        let comps = componentesActivos()
        var acumuladoBruto = 0.0
        var evaluadoBruto = 0.0
        var restanteBruto = 0.0

        for comp in comps {
            let factorComp = comp.peso / 100.0
            if factorComp <= 0 { continue }

            for corte in [1, 2, 3] {
                let factorCorte = comp.pesoDelCorte(corte) / 100.0
                if factorCorte <= 0 { continue }

                let cats = comp.categoriasOrdenadas()
                if comp.corteCerrado(corte) {
                    if comp.tieneNotasEnCorte(corte), let promCorte = comp.promedioCorte(corte) {
                        let parte = factorComp * factorCorte
                        evaluadoBruto += parte
                        acumuladoBruto += parte * promCorte
                    }
                } else {
                    for cat in cats {
                        let parte = factorComp * factorCorte * (cat.peso / 100.0)
                        if parte <= 0 { continue }

                        let notasCat = cat.notas.filter { $0.corte == corte }
                        if !notasCat.isEmpty {
                            let promCat = notasCat.reduce(0.0) { $0 + $1.valor } / Double(notasCat.count)
                            evaluadoBruto += parte
                            acumuladoBruto += parte * promCat
                        } else {
                            restanteBruto += parte
                        }
                    }
                }
            }
        }

        return (acumuladoBruto, evaluadoBruto, restanteBruto)
    }

    private func armarResumen(
        acumuladoBruto: Double,
        evaluadoBruto: Double,
        restanteBruto: Double
    ) -> ResumenMateria {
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

        let estado: EstadoMateria
        if restanteNorm < 0.0001 {
            estado = .finalizada(aprobada: NotasFormato.redondearDefinitiva(acumuladoNorm) >= meta - 0.000001)
        } else {
            let necesaria = (meta - acumuladoNorm) / restanteNorm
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

    static func interpretarNota(_ texto: String) -> Double? {
        let limpio = texto
            .replacingOccurrences(of: " ", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")

        guard !limpio.isEmpty else { return nil }

        let valor: Double
        if limpio.contains(".") {
            guard let parsed = Double(limpio) else { return nil }
            valor = parsed
        } else {
            guard limpio.allSatisfy({ $0.isNumber }), let entero = Double(limpio) else {
                return nil
            }
            let divisor = pow(10.0, Double(max(0, limpio.count - 1)))
            valor = entero / divisor
        }

        guard valor.isFinite, valor >= 0.0, valor <= 5.0 else {
            return nil
        }
        return valor
    }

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