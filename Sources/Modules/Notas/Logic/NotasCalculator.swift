import Foundation

// Verificación (solo teórica, cortes 30/30/40, Parcial 60 y Quices 40, meta 3.0):
// - C1: parcial 0.5, quices 4.0 y 4.6. C2: parcial 3.7, quices 4.0 y 2.0. C3: quices 2.0 y 5.0, sin parcial
//   -> promedios de corte 2.02 y 3.42; acumulado 2.192; evaluado 0.76; promedioActual ≈ 2.884; enCurso con necesaria 3.3667 (parcial del C3).
// - Con parcial C3 = 3.4 -> acumulado 3.008, finalizada, aprobada.
// - Con parcial C3 = 3.0 -> acumulado 2.912, finalizada, reprobada (se redondea a 2.9).
// - Verificación notaDelCorte (Parcial 60 y Quices 40):
//   quices 4.0 y 2.5 sin parcial -> nota del corte 1.30; si se agrega parcial 2.0 -> 2.50; corte sin notas -> 0.00.
// - Verificación formato sin redondeo (2 decimales truncados):
//   2.192 -> "2.19", 3.36666 -> "3.36", 3.25 -> "3.25", 1.3 -> "1.30", 2.3 -> "2.30", 0 -> "0.00".

enum EstadoMateria: Equatable {
    case sinNotas
    case enCurso(notaNecesaria: Double)
    case asegurada
    case imposible(notaNecesaria: Double)
    case finalizada(aprobada: Bool)
}

struct ResumenMateria {
    var acumulado: Double        // puntos acumulados sobre 5.0 (T = 1)
    var pesoEvaluado: Double     // 0...1
    var pesoRestante: Double     // 0...1
    var promedioActual: Double?  // acumulado / evaluado; nil si evaluado == 0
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
        // obsoleto: ya no se usa en cálculos
        return false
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
        // obsoleto: ya no se usa en cálculos
        return false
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

    func notaDelCorte(_ corte: Int, componente: Componente) -> Double {
        guard componente.tieneNotasEnCorte(corte) else { return 0.0 }

        var total = 0.0
        for cat in componente.categoriasOrdenadas() {
            let notasCat = cat.notas.filter { $0.corte == corte }
            if !notasCat.isEmpty {
                let prom = notasCat.reduce(0.0) { $0 + $1.valor } / Double(notasCat.count)
                total += (cat.peso / 100.0) * prom
            }
        }
        return total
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
        guard categoria.notas.filter({ $0.corte == corte }).isEmpty else { return nil }

        let s = (comp.peso / 100.0) * (comp.pesoDelCorte(corte) / 100.0) * (categoria.peso / 100.0)
        guard s > 0.000001 else { return nil }

        let bruto = calcularBrutoMateria()
        if bruto.evaluado <= 0.000001 {
            return meta
        }

        let promedioActual = bruto.acumulado / bruto.evaluado
        let otros = max(0.0, bruto.restante - s)
        return (meta - bruto.acumulado - otros * promedioActual) / s
    }

    func calcularResumen(componente: Componente) -> ResumenMateria {
        var acumulado = 0.0
        var evaluado = 0.0
        var restante = 0.0

        for corte in [1, 2, 3] {
            let factorCorte = componente.pesoDelCorte(corte) / 100.0
            for cat in componente.categoriasOrdenadas() {
                let parte = factorCorte * (cat.peso / 100.0)
                let notasCat = cat.notas.filter { $0.corte == corte }
                if !notasCat.isEmpty {
                    let prom = notasCat.reduce(0.0) { $0 + $1.valor } / Double(notasCat.count)
                    evaluado += parte
                    acumulado += parte * prom
                } else {
                    restante += parte
                }
            }
        }

        return armarResumen(acumulado: acumulado, evaluado: evaluado, restante: restante)
    }

    func calcularResumen() -> ResumenMateria {
        let bruto = calcularBrutoMateria()
        return armarResumen(
            acumulado: bruto.acumulado,
            evaluado: bruto.evaluado,
            restante: bruto.restante
        )
    }

    private func calcularBrutoMateria() -> (acumulado: Double, evaluado: Double, restante: Double) {
        var acumulado = 0.0
        var evaluado = 0.0
        var restante = 0.0

        for comp in componentesActivos() {
            let factorComp = comp.peso / 100.0
            for corte in [1, 2, 3] {
                let factorCorte = comp.pesoDelCorte(corte) / 100.0
                for cat in comp.categoriasOrdenadas() {
                    let parte = factorComp * factorCorte * (cat.peso / 100.0)
                    let notasCat = cat.notas.filter { $0.corte == corte }
                    if !notasCat.isEmpty {
                        let prom = notasCat.reduce(0.0) { $0 + $1.valor } / Double(notasCat.count)
                        evaluado += parte
                        acumulado += parte * prom
                    } else {
                        restante += parte
                    }
                }
            }
        }

        return (acumulado, evaluado, restante)
    }

    private func armarResumen(
        acumulado: Double,
        evaluado: Double,
        restante: Double
    ) -> ResumenMateria {
        if evaluado == 0 {
            return ResumenMateria(
                acumulado: 0,
                pesoEvaluado: 0,
                pesoRestante: restante,
                promedioActual: nil,
                estado: .sinNotas
            )
        }

        let promedioActual = acumulado / evaluado
        let estado: EstadoMateria

        if restante < 0.0001 {
            estado = .finalizada(aprobada: NotasFormato.redondearDefinitiva(acumulado) >= meta - 0.000001)
        } else {
            let necesaria = (meta - acumulado) / restante
            if necesaria <= 0 {
                estado = .asegurada
            } else if necesaria > 5.0 {
                estado = .imposible(notaNecesaria: necesaria)
            } else {
                estado = .enCurso(notaNecesaria: necesaria)
            }
        }

        return ResumenMateria(
            acumulado: acumulado,
            pesoEvaluado: evaluado,
            pesoRestante: restante,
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

    private static func cortarDosDecimales(_ x: Double) -> String {
        let cortado = floor(x * 100.0 + 1e-9) / 100.0
        return String(format: "%.2f", locale: posixLocale, cortado)
    }

    static func textoNota(_ x: Double) -> String {
        cortarDosDecimales(x)
    }

    static func textoDefinitiva(_ x: Double) -> String {
        cortarDosDecimales(x)
    }

    static func textoNecesaria(_ x: Double) -> String {
        cortarDosDecimales(x)
    }
}