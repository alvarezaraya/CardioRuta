import Foundation

// MARK: - Calculadora de Riesgo Cardiovascular PSCV (Framingham adaptado a Chile)
//
// FUENTE: OT PSCV MINSAL 2017, ANEXO 9 — "Tablas de Framingham para la estimación
//         del riesgo coronario a 10 años adaptadas a la población chilena"
//         (Enfoque de riesgo para la prevención de ECV, Consenso 2014; PIFRECV/Icaza).
//
// Esta calculadora es el método NATIVO del PSCV chileno (paralela a la de HEARTS/OPS).
// Cubre la parte del algoritmo del Anexo 9 que NO resuelve la pesquisa prioritaria:
//
//   · ESTIMACIÓN del riesgo coronario a 10 años por las tablas de Framingham-Chile.
//   · MODIFICADORES que suben una categoría (ECV prematura familiar, síndrome metabólico).
//   · CATEGORÍA final (Bajo / Moderado / Alto) y metas según RCV.
//
// El CRIBADO de criterios independientes de alto riesgo (fase 1 del Anexo 9) vive en
// `RiskCalculator` (pesquisa prioritaria) — no se duplica aquí.
//
// La tabla se indexa por: [sexo][fumador][banda edad][banda PA][banda colesterol].
//   sexo:        0 = mujer, 1 = hombre
//   fumador:     0 = no,    1 = sí
//   banda edad:  1 = 35-44, 2 = 45-54, 3 = 55-64, 4 = 65-74   (tablas válidas 35-74 años)
//   banda PA:    1 = <120/80, 2 = 120-129/80-84, 3 = 130-139/85-89, 4 = 140-159/90-99, 5 = ≥160/100
//   banda col:   1 = <160, 2 = 160-199, 3 = 200-239, 4 = 240-279, 5 = ≥280  (mg/dL)

enum PSCVSex { case male, female }

struct PSCVResult {
    /// Riesgo coronario a 10 años (%).
    let riskPercent: Int
    /// Categoría estimada por la tabla, antes de aplicar modificadores.
    let baseCategory: RiskCategory
    /// Categoría final (tras modificadores). Es la que se usa para las metas.
    let category: RiskCategory
    /// true si un modificador subió la categoría respecto a la estimada por la tabla.
    let bumpedByModifier: Bool
}

final class PSCVCalculator {

    static let shared = PSCVCalculator()
    private init() {}

    // MARK: - Bandas de las variables

    /// Banda de edad. `nil` fuera del rango validado por las tablas (35-74 años).
    static func ageBand(_ age: Int) -> Int? {
        switch age {
        case 35..<45: return 1
        case 45..<55: return 2
        case 55..<65: return 3
        case 65..<75: return 4
        default:      return nil   // <35 o ≥75: la tabla no aplica
        }
    }

    /// Banda de presión arterial combinando PAS y PAD: se toma la categoría más alta.
    /// FUENTE: Anexo 9 — filas rotuladas por PAS/PAD (≥160/100, 140-159/90-99, …).
    static func bpBand(sbp: Int, dbp: Int) -> Int {
        let s: Int
        switch sbp {
        case ..<120:    s = 1
        case 120..<130: s = 2
        case 130..<140: s = 3
        case 140..<160: s = 4
        default:        s = 5
        }
        let d: Int
        switch dbp {
        case ..<80:   d = 1
        case 80..<85: d = 2
        case 85..<90: d = 3
        case 90..<100: d = 4
        default:      d = 5
        }
        return max(s, d)
    }

    /// Banda de colesterol total (mg/dL).
    static func cholBand(_ chol: Double) -> Int {
        switch chol {
        case ..<160:    return 1
        case 160..<200: return 2
        case 200..<240: return 3
        case 240..<280: return 4
        default:        return 5
        }
    }

    // MARK: - Cálculo principal

    /// Estima el riesgo coronario a 10 años por las tablas de Framingham-Chile.
    /// Devuelve `nil` cuando la edad está fuera del rango validado (35-74 años).
    func calculate(
        sex: PSCVSex,
        age: Int,
        smoker: Bool,
        sbp: Int,
        dbp: Int,
        cholesterolMgdl: Double,
        hdlMgdl: Double?,
        prematureFamilyCVD: Bool = false,
        metabolicSyndrome: Bool = false
    ) -> PSCVResult? {
        guard let a = PSCVCalculator.ageBand(age) else { return nil }

        let s = sex == .male ? 1 : 0
        let k = smoker ? 1 : 0
        let p = PSCVCalculator.bpBand(sbp: sbp, dbp: dbp)
        let c = PSCVCalculator.cholBand(cholesterolMgdl)
        let key = s * 10_000 + k * 1_000 + a * 100 + p * 10 + c

        var risk = Double(PSCVLookupTables.framinghamChile[key] ?? 0)

        // Ajuste por HDL. FUENTE: Anexo 9 (pie de las tablas):
        //   HDL < 35 mg/dL → riesgo real = riesgo × 1,5
        //   HDL ≥ 60 mg/dL → riesgo real = riesgo × 0,5
        if let hdl = hdlMgdl {
            if hdl < 35 { risk *= 1.5 }
            else if hdl >= 60 { risk *= 0.5 }
        }
        let riskPercent = max(1, Int(risk.rounded()))

        let base = PSCVCalculator.categorize(riskPercent)
        let hasModifier = prematureFamilyCVD || metabolicSyndrome
        let final = hasModifier ? PSCVCalculator.bumpedUp(base) : base

        return PSCVResult(
            riskPercent: riskPercent,
            baseCategory: base,
            category: final,
            bumpedByModifier: hasModifier && final != base
        )
    }

    // Nota: el CRIBADO de criterios independientes de alto riesgo del Anexo 9 (ECV, DM, ERC
    // avanzada, HTA refractaria, Col-LDL >190) NO vive aquí: es la pesquisa prioritaria de
    // `RiskCalculator`, única fuente de verdad. Esta calculadora cubre solo la estimación por
    // tabla + modificadores, que es lo que falta cuando no hay condición de alto riesgo.

    // MARK: - Clasificación según % de riesgo a 10 años
    // FUENTE: Anexo 9 (leyenda de las tablas): Bajo <5%, Moderado 5-9%, Alto ≥10%.

    static func categorize(_ risk: Int) -> RiskCategory {
        switch risk {
        case ..<5:   return .bajo
        case 5..<10: return .moderado
        default:     return .alto
        }
    }

    /// Sube una categoría (el Alto se mantiene). FUENTE: Anexo 9, fase "Categorizar".
    static func bumpedUp(_ c: RiskCategory) -> RiskCategory {
        switch c {
        case .bajo:     return .moderado
        case .moderado: return .alto
        case .alto:     return .alto
        }
    }
}

// MARK: - Tabla de lookup Framingham adaptada a Chile (Anexo 9)
// FUENTE: OT PSCV 2017, Anexo 9 (pág. 51). Valores transcritos celda a celda.
// Key = [sexo][fumador][edad][PA][colesterol]; valor = riesgo coronario a 10 años (%).

enum PSCVLookupTables {

    static let framinghamChile: [Int: Int] = [

        // ───────────────────────── MUJERES · NO FUMADORAS (sexo 0, fumador 0) ─────────────────────────
        // Edad 35-44
        111: 1, 112: 1, 113: 1, 114: 1, 115: 1,
        121: 1, 122: 1, 123: 1, 124: 1, 125: 1,
        131: 1, 132: 1, 133: 1, 134: 1, 135: 1,
        141: 1, 142: 1, 143: 1, 144: 1, 145: 1,
        151: 1, 152: 1, 153: 1, 154: 1, 155: 2,
        // Edad 45-54
        211: 1, 212: 1, 213: 1, 214: 1, 215: 1,
        221: 1, 222: 1, 223: 2, 224: 2, 225: 2,
        231: 1, 232: 1, 233: 2, 234: 2, 235: 2,
        241: 1, 242: 2, 243: 2, 244: 2, 245: 3,
        251: 2, 252: 2, 253: 2, 254: 2, 255: 3,
        // Edad 55-64
        311: 1, 312: 1, 313: 2, 314: 2, 315: 2,
        321: 2, 322: 2, 323: 2, 324: 2, 325: 3,
        331: 2, 332: 2, 333: 2, 334: 2, 335: 3,
        341: 2, 342: 2, 343: 3, 344: 3, 345: 4,
        351: 2, 352: 3, 353: 3, 354: 4, 355: 5,
        // Edad 65-74
        411: 1, 412: 1, 413: 2, 414: 2, 415: 2,
        421: 2, 422: 2, 423: 2, 424: 2, 425: 3,
        431: 2, 432: 2, 433: 2, 434: 2, 435: 3,
        441: 2, 442: 2, 443: 3, 444: 3, 445: 4,
        451: 2, 452: 3, 453: 3, 454: 4, 455: 5,

        // ───────────────────────── MUJERES · FUMADORAS (sexo 0, fumador 1) ─────────────────────────
        // Edad 35-44
        1111: 1, 1112: 1, 1113: 1, 1114: 1, 1115: 1,
        1121: 1, 1122: 1, 1123: 1, 1124: 1, 1125: 1,
        1131: 1, 1132: 1, 1133: 1, 1134: 1, 1135: 1,
        1141: 1, 1142: 1, 1143: 1, 1144: 1, 1145: 2,
        1151: 1, 1152: 1, 1153: 1, 1154: 2, 1155: 2,
        // Edad 45-54
        1211: 1, 1212: 1, 1213: 1, 1214: 1, 1215: 2,
        1221: 2, 1222: 2, 1223: 2, 1224: 2, 1225: 3,
        1231: 2, 1232: 2, 1233: 2, 1234: 2, 1235: 3,
        1241: 2, 1242: 2, 1243: 3, 1244: 3, 1245: 3,
        1251: 2, 1252: 3, 1253: 3, 1254: 3, 1255: 4,
        // Edad 55-64
        1311: 1, 1312: 2, 1313: 2, 1314: 2, 1315: 2,
        1321: 2, 1322: 2, 1323: 3, 1324: 3, 1325: 4,
        1331: 2, 1332: 2, 1333: 3, 1334: 3, 1335: 4,
        1341: 2, 1342: 3, 1343: 4, 1344: 4, 1345: 5,
        1351: 3, 1352: 4, 1353: 4, 1354: 5, 1355: 6,
        // Edad 65-74
        1411: 1, 1412: 2, 1413: 2, 1414: 2, 1415: 2,
        1421: 2, 1422: 2, 1423: 3, 1424: 3, 1425: 4,
        1431: 2, 1432: 2, 1433: 3, 1434: 3, 1435: 4,
        1441: 2, 1442: 3, 1443: 4, 1444: 4, 1445: 5,
        1451: 3, 1452: 4, 1453: 4, 1454: 5, 1455: 6,

        // ───────────────────────── HOMBRES · NO FUMADORES (sexo 1, fumador 0) ─────────────────────────
        // Edad 35-44
        10111: 1, 10112: 1, 10113: 1, 10114: 2, 10115: 2,
        10121: 1, 10122: 1, 10123: 1, 10124: 2, 10125: 2,
        10131: 1, 10132: 1, 10133: 2, 10134: 2, 10135: 2,
        10141: 1, 10142: 2, 10143: 2, 10144: 2, 10145: 3,
        10151: 1, 10152: 2, 10153: 2, 10154: 3, 10155: 3,
        // Edad 45-54
        10211: 1, 10212: 2, 10213: 2, 10214: 2, 10215: 3,
        10221: 1, 10222: 2, 10223: 2, 10224: 2, 10225: 3,
        10231: 1, 10232: 2, 10233: 2, 10234: 3, 10235: 3,
        10241: 1, 10242: 2, 10243: 3, 10244: 4, 10245: 4,
        10251: 2, 10252: 3, 10253: 3, 10254: 4, 10255: 4,
        // Edad 55-64
        10311: 1, 10312: 2, 10313: 3, 10314: 3, 10315: 4,
        10321: 1, 10322: 2, 10323: 3, 10324: 3, 10325: 4,
        10331: 2, 10332: 3, 10333: 3, 10334: 4, 10335: 5,
        10341: 2, 10342: 3, 10343: 4, 10344: 5, 10345: 6,
        10351: 2, 10352: 4, 10353: 4, 10354: 6, 10355: 7,
        // Edad 65-74
        10411: 2, 10412: 3, 10413: 4, 10414: 5, 10415: 6,
        10421: 2, 10422: 3, 10423: 4, 10424: 5, 10425: 6,
        10431: 2, 10432: 4, 10433: 5, 10434: 7, 10435: 8,
        10441: 3, 10442: 5, 10443: 6, 10444: 8, 10445: 9,
        10451: 3, 10452: 6, 10453: 7, 10454: 9, 10455: 10,

        // ───────────────────────── HOMBRES · FUMADORES (sexo 1, fumador 1) ─────────────────────────
        // Edad 35-44
        11111: 1, 11112: 2, 11113: 2, 11114: 2, 11115: 3,
        11121: 1, 11122: 2, 11123: 2, 11124: 2, 11125: 3,
        11131: 1, 11132: 2, 11133: 2, 11134: 3, 11135: 3,
        11141: 1, 11142: 2, 11143: 3, 11144: 4, 11145: 4,
        11151: 2, 11152: 3, 11153: 3, 11154: 4, 11155: 5,
        // Edad 45-54
        11211: 1, 11212: 2, 11213: 3, 11214: 4, 11215: 4,
        11221: 1, 11222: 2, 11223: 3, 11224: 4, 11225: 4,
        11231: 2, 11232: 3, 11233: 3, 11234: 5, 11235: 5,
        11241: 2, 11242: 4, 11243: 4, 11244: 6, 11245: 6,
        11251: 2, 11252: 4, 11253: 5, 11254: 6, 11255: 7,
        // Edad 55-64
        11311: 2, 11312: 3, 11313: 4, 11314: 5, 11315: 6,
        11321: 2, 11322: 3, 11323: 4, 11324: 5, 11325: 6,
        11331: 3, 11332: 4, 11333: 5, 11334: 7, 11335: 8,
        11341: 3, 11342: 5, 11343: 6, 11344: 9, 11345: 10,
        11351: 3, 11352: 6, 11353: 7, 11354: 9, 11355: 11,
        // Edad 65-74
        11411: 3, 11412: 5, 11413: 6, 11414: 8, 11415: 9,
        11421: 3, 11422: 5, 11423: 6, 11424: 8, 11425: 9,
        11431: 4, 11432: 7, 11433: 8, 11434: 11, 11435: 12,
        11441: 5, 11442: 8, 11443: 10, 11444: 13, 11445: 15,
        11451: 5, 11452: 9, 11453: 11, 11454: 14, 11455: 17,
    ]
}
