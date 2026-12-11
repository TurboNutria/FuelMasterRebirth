import Foundation

/// A chain whose logo the app carries, recognised from a station's sign ("REPSOL", "E.LECLERC
/// ALCOBENDAS", "Bonàrea"). Signs the app has no logo for give no brand.
public enum Brand: String, CaseIterable, Sendable {
    case agla, alas, alcampo, autonet, avia, ballenoil, beroil, bonarea, bp, byEnergy, campsa, carrefour, cepsa
    case costco, disa, easygas, eleclerc, eni, eroski, esclatoil, galp, gasexpress, gmOil, ham, iberdoex
    case meroil, moeve, molgas, naturgy, nieves, petrocat, petromiralles, petronor, petroprix, plenoil
    case q8Truck, q8, repsol, shell, supeco, tamoil, valcarce

    /// Whole words (or runs of words) of the sign that name the chain, in capitals without accents.
    /// Matching whole words keeps "AVIA" out of "AUTOVIA" and "HAM" out of "GRAHAM".
    var signs: [[String]] {
        switch self {
        case .agla: [["AGLA"]]
        case .alas: [["ALAS"]]
        case .alcampo: [["ALCAMPO"]]
        case .autonet: [["AUTONET"], ["AUTONETOIL"]]
        case .avia: [["AVIA"]]
        case .ballenoil: [["BALLENOIL"]]
        case .beroil: [["BEROIL"]]
        case .bonarea: [["BONAREA"], ["BON", "AREA"]]
        case .bp: [["BP"]]
        case .byEnergy: [["BY", "ENERGY"], ["BYENERGY"]]
        case .campsa: [["CAMPSA"]]
        case .carrefour: [["CARREFOUR"]]
        case .cepsa: [["CEPSA"]]
        case .costco: [["COSTCO"]]
        case .disa: [["DISA"]]
        case .easygas: [["EASYGAS"], ["EASY", "GAS"]]
        case .eleclerc: [["E", "LECLERC"], ["LECLERC"]]
        case .eni: [["ENI"]]
        case .eroski: [["EROSKI"]]
        case .esclatoil: [["ESCLATOIL"], ["ESCLAT"]]
        case .galp: [["GALP"]]
        case .gasexpress: [["GASEXPRESS"], ["GAS", "EXPRESS"]]
        case .gmOil: [["GM", "OIL"], ["GMOIL"]]
        case .ham: [["HAM"]]
        case .iberdoex: [["IBERDOEX"]]
        case .meroil: [["MEROIL"]]
        case .moeve: [["MOEVE"]]
        case .molgas: [["MOLGAS"], ["MOL", "GAS"]]
        case .naturgy: [["NATURGY"]]
        case .nieves: [["NIEVES"]]
        case .petrocat: [["PETROCAT"]]
        case .petromiralles: [["PETROMIRALLES"]]
        case .petronor: [["PETRONOR"]]
        case .petroprix: [["PETROPRIX"]]
        case .plenoil: [["PLENERGY"], ["PLENOIL"]]
        case .q8Truck: [["Q8TRUCK"], ["Q8", "TRUCK"], ["IDS"]]
        case .q8: [["Q8"]]
        case .repsol: [["REPSOL"]]
        case .shell: [["SHELL"]]
        case .supeco: [["SUPECO"]]
        case .tamoil: [["TAMOIL"]]
        case .valcarce: [["VALCARCE"]]
        }
    }

    /// The first chain named in the sign, reading left to right.
    public init?(sign: String) {
        let words = sign
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es"))
            .uppercased()
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
        guard !words.isEmpty else { return nil }
        for start in words.indices {
            for brand in Self.allCases {
                for run in brand.signs where words[start...].starts(with: run) {
                    self = brand
                    return
                }
            }
        }
        return nil
    }
}

extension Station {
    /// The chain whose logo goes on this station's pin, if the app has one.
    public var brand: Brand? { Brand(sign: name) }
}
