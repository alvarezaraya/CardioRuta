import Foundation

// MARK: - Tablas OMS 2019 — Región AMR-B ("Sur", incluye Chile)
// FUENTE: WHO CVD risk charts, Lancet Glob Health 2019; implementadas en CardioCal (OPS).
// ⚠️  TODOS LOS VALORES NUMÉRICOS SON PLACEHOLDER (0) — requieren extracción celda por celda
//     desde la publicación oficial antes de activarse clínicamente.

// MARK: Estructura de la tabla

/// Llave compuesta para lookup en tabla OMS 2019.
struct RiskTableKey: Hashable {
    let sex: Sex
    let hasDiabetes: Bool
    let smoker: Bool
    let ageBand: AgeBand
    let sbpBand: SBPBand
    let cholesterolBand: CholesterolBand?  // nil → tabla sin colesterol
}

/// Bandas de edad. [CONFIRMAR rango real de las tablas OMS 2019 en fuente]
enum AgeBand: Int, CaseIterable {
    case a40_44 = 0
    case a45_49 = 1
    case a50_54 = 2
    case a55_59 = 3
    case a60_64 = 4
    case a65_69 = 5
    case a70_74 = 6

    static func from(age: Int) -> AgeBand? {
        switch age {
        case 40..<45: return .a40_44
        case 45..<50: return .a45_49
        case 50..<55: return .a50_54
        case 55..<60: return .a55_59
        case 60..<65: return .a60_64
        case 65..<70: return .a65_69
        case 70..<75: return .a70_74
        default: return nil
        }
    }
}

/// Bandas de PAS (mmHg). [CONFIRMAR cortes en fuente OMS 2019]
enum SBPBand: Int, CaseIterable {
    case lt120 = 0     // <120
    case b120_139 = 1  // 120-139
    case b140_159 = 2  // 140-159
    case b160_179 = 3  // 160-179
    case ge180 = 4     // ≥180

    static func from(sbp: Int) -> SBPBand {
        switch sbp {
        case ..<120:  return .lt120
        case 120..<140: return .b120_139
        case 140..<160: return .b140_159
        case 160..<180: return .b160_179
        default:      return .ge180
        }
    }
}

/// Bandas de colesterol total (mg/dL). [CONFIRMAR cortes en fuente OMS 2019]
enum CholesterolBand: Int, CaseIterable {
    case lt155 = 0     // <155
    case b155_193 = 1  // 155-193
    case b194_232 = 2  // 194-232
    case b233_271 = 3  // 233-271
    case ge272 = 4     // ≥272

    static func from(mgdL: Int) -> CholesterolBand {
        switch mgdL {
        case ..<155:  return .lt155
        case 155..<194: return .b155_193
        case 194..<233: return .b194_232
        case 233..<272: return .b233_271
        default:      return .ge272
        }
    }
}

// MARK: - Carga de tablas

/// Motor de lookup. Los datos viven en risk_tables.json (Resources/).
final class RiskTables {

    static let shared = RiskTables()

    // Tabla principal: [RiskTableKey: Int]  (valor = % riesgo CV a 10 años)
    private var tableWithChol: [RiskTableKey: Int] = [:]
    private var tableWithoutChol: [RiskTableKey: Int] = [:]

    private init() {
        loadTables()
    }

    private func loadTables() {
        guard let url = Bundle.main.url(forResource: "risk_tables", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let json = try? JSONDecoder().decode(RiskTablesJSON.self, from: data)
        else {
            // En ausencia del JSON, las tablas quedan vacías → el calculador emitirá advertencia.
            return
        }
        for entry in json.withCholesterol {
            let key = RiskTableKey(
                sex: entry.sex == "M" ? .male : .female,
                hasDiabetes: entry.diabetes,
                smoker: entry.smoker,
                ageBand: AgeBand(rawValue: entry.ageBand)!,
                sbpBand: SBPBand(rawValue: entry.sbpBand)!,
                cholesterolBand: CholesterolBand(rawValue: entry.cholBand!)
            )
            tableWithChol[key] = entry.risk
        }
        for entry in json.withoutCholesterol {
            let key = RiskTableKey(
                sex: entry.sex == "M" ? .male : .female,
                hasDiabetes: entry.diabetes,
                smoker: entry.smoker,
                ageBand: AgeBand(rawValue: entry.ageBand)!,
                sbpBand: SBPBand(rawValue: entry.sbpBand)!,
                cholesterolBand: nil
            )
            tableWithoutChol[key] = entry.risk
        }
    }

    func lookup(
        sex: Sex,
        hasDiabetes: Bool,
        smoker: Bool,
        ageBand: AgeBand,
        sbpBand: SBPBand,
        cholesterolBand: CholesterolBand?
    ) -> Int? {
        let key = RiskTableKey(
            sex: sex,
            hasDiabetes: hasDiabetes,
            smoker: smoker,
            ageBand: ageBand,
            sbpBand: sbpBand,
            cholesterolBand: cholesterolBand
        )
        return cholesterolBand != nil ? tableWithChol[key] : tableWithoutChol[key]
    }
}

// MARK: - Codable para JSON

private struct RiskTablesJSON: Codable {
    let withCholesterol: [RiskEntry]
    let withoutCholesterol: [RiskEntry]
}

private struct RiskEntry: Codable {
    let sex: String       // "M" o "F"
    let diabetes: Bool
    let smoker: Bool
    let ageBand: Int
    let sbpBand: Int
    let cholBand: Int?    // nil en tabla sin colesterol
    let risk: Int         // % a 10 años
}
