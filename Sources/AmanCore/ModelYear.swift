import Foundation

/// Date de fabrication inscrite dans un numéro de série Apple d'avant 2021 (année et semaine).
/// Les numéros aléatoires (2021 et plus) n'en portent pas.
struct SerialDate: Equatable, Sendable {
    let year: Int
    let week: Int

    /// Nombre de semaines, pour comparer deux dates. Une semaine d'erreur en fin d'année est couverte par les marges.
    var index: Int { year * 52 + week }

    /// Dates possibles : la notation se répète tous les dix ans, le modèle permet ensuite de choisir.
    static func candidates(_ serial: String) -> [SerialDate] {
        let c = Array(serial)
        switch c.count {
        case 12:
            // 4e caractère : semestre (C = 1er semestre 2010, D = 2e…). 5e : semaine dans le semestre.
            guard let half = Array("CDFGHJKLMNPQRSTVWXYZ").firstIndex(of: c[3]),
                  let week = Array("123456789CDFGHJKLMNPQRTVWXY").firstIndex(of: c[4]) else { return [] }
            let first = SerialDate(year: 2010 + half / 2, week: week + 1 + (half % 2) * 26)
            return half < 2 ? [first, SerialDate(year: first.year + 10, week: first.week)] : [first]
        case 11:
            // Ancien format : 3e caractère = dernier chiffre de l'année, 4e et 5e = semaine.
            guard c[2...4].allSatisfy({ $0.isASCII && $0.isNumber }), let digit = Int(String(c[2])),
                  let week = Int(String(c[3...4])), (1...53).contains(week) else { return [] }
            return [SerialDate(year: 2000 + digit, week: week), SerialDate(year: 2010 + digit, week: week)]
        default:
            return []
        }
    }
}

/// Année d'un modèle dont l'identifiant a été vendu sous deux années.
///
/// Deux preuves, lues sur le Mac et sans réseau : le processeur d'origine et la date de fabrication.
/// Si elles ne suffisent pas ou se contredisent, il n'y a pas d'année : on n'affiche jamais une supposition.
///
/// Sources (vérifiées le 23 décembre 2026) : pages Apple « Identifier votre modèle » 108052, 102869, 108054, 102887 ;
/// processeurs et dates de vente : EveryMac et Wikipédia.
enum ModelYear {
    enum Processor {
        case soldered   // portables : il fait partie de la carte mère
        case socketed   // iMac : il a pu être changé, il ne suffit jamais seul
        case ignored    // Mac Pro : changé très souvent
    }

    struct Rule {
        var processor: Processor = .soldered
        /// Processeurs vendus seulement la première année, seulement la seconde, ou les deux.
        var earlier: Set<String> = []
        var later: Set<String> = []
        var shared: Set<String> = []
        /// Lancement des deux modèles, et dernière année de fabrication.
        let launched: SerialDate
        let relaunched: SerialDate
        let lastYear: Int
        /// Le premier modèle n'était plus fabriqué après le second lancement.
        var earlierStopped = true
    }

    static let rules: [String: Rule] = {
        let retina15 = Rule(earlier: ["i7-4750hq", "i7-4850hq", "i7-4960hq"], later: ["i7-4770hq", "i7-4870hq", "i7-4980hq"],
                            launched: .init(year: 2013, week: 43), relaunched: .init(year: 2014, week: 31), lastYear: 2015)
        let touchBar15 = Rule(earlier: ["i7-8750h", "i7-8850h", "i9-8950hk"], later: ["i7-9750h", "i9-9880h", "i9-9980hk"],
                              launched: .init(year: 2018, week: 28), relaunched: .init(year: 2019, week: 21), lastYear: 2020)
        let air2013 = Rule(earlier: ["i5-4250u"], later: ["i5-4260u"], shared: ["i7-4650u"],
                           launched: .init(year: 2013, week: 24), relaunched: .init(year: 2014, week: 18), lastYear: 2015)
        return [
            "MacBookPro10,1": Rule(earlier: ["i7-3615qm", "i7-3720qm", "i7-3820qm"], later: ["i7-3635qm", "i7-3740qm", "i7-3840qm"],
                                   launched: .init(year: 2012, week: 24), relaunched: .init(year: 2013, week: 7), lastYear: 2013),
            // La référence MD212 (i5-3210M) figure chez Apple sous 2012 et sous 2013 : seule une fabrication
            // antérieure au second lancement prouve 2012.
            "MacBookPro10,2": Rule(later: ["i5-3230m", "i7-3540m"], shared: ["i5-3210m", "i7-3520m"],
                                   launched: .init(year: 2012, week: 43), relaunched: .init(year: 2013, week: 7), lastYear: 2013,
                                   earlierStopped: false),
            "MacBookPro11,1": Rule(earlier: ["i5-4258u", "i5-4288u", "i7-4558u"], later: ["i5-4278u", "i5-4308u", "i7-4578u"],
                                   launched: .init(year: 2013, week: 43), relaunched: .init(year: 2014, week: 31), lastYear: 2015),
            "MacBookPro11,2": retina15,
            "MacBookPro11,3": retina15,
            "MacBookPro15,1": touchBar15,
            "MacBookPro15,3": touchBar15,
            "MacBookPro15,2": Rule(earlier: ["i5-8259u", "i7-8559u"], later: ["i5-8279u", "i7-8569u"],
                                   launched: .init(year: 2018, week: 28), relaunched: .init(year: 2019, week: 21), lastYear: 2020),
            "MacBookAir6,1": air2013,
            "MacBookAir6,2": air2013,
            "MacBookAir7,2": Rule(earlier: ["i5-5250u"], later: ["i5-5350u"], shared: ["i7-5650u"],
                                  launched: .init(year: 2015, week: 11), relaunched: .init(year: 2017, week: 23), lastYear: 2019),
            // 2013 : modèle réservé à l'éducation.
            "iMac13,1": Rule(processor: .socketed, later: ["i3-3225"],
                             launched: .init(year: 2012, week: 48), relaunched: .init(year: 2013, week: 10), lastYear: 2014),
            "iMac15,1": Rule(processor: .socketed, later: ["i5-4590"],
                             launched: .init(year: 2014, week: 42), relaunched: .init(year: 2015, week: 21), lastYear: 2015),
            // Un Mac Pro 2009 (MacPro4,1) modifié s'annonce aussi « MacPro5,1 » : début fixé après la fin de sa
            // fabrication (semaine 44, moins la marge).
            "MacPro5,1": Rule(processor: .ignored,
                              launched: .init(year: 2010, week: 44), relaunched: .init(year: 2012, week: 24), lastYear: 2013)
        ]
    }()

    /// Un modèle est fabriqué quelques semaines avant d'être vendu, et l'ancien peut l'être encore un peu après.
    private static let weeksBefore = 8, weeksAfter = 4

    /// Modèle avec son année tranchée ; inchangé si rien ne la prouve.
    static func resolve(_ model: MacModel, identifier: String, cpuBrand: String?, serial: String?) -> MacModel {
        guard let alsoYear = model.alsoYear, let rule = rules[identifier],
              let isLater = isLater(rule, cpuBrand: cpuBrand, serial: serial) else { return model }
        var resolved = model
        resolved.year = isLater ? alsoYear : model.year
        resolved.alsoYear = nil
        return resolved
    }

    /// `true` : seconde année, `false` : première, `nil` : pas de preuve suffisante.
    private static func isLater(_ rule: Rule, cpuBrand: String?, serial: String?) -> Bool? {
        let built = SerialDate.candidates(serial ?? "").first {
            $0.index >= rule.launched.index - weeksBefore && $0.year <= rule.lastYear
        }
        let builtBefore = built.map { $0.index < rule.relaunched.index - weeksBefore } ?? false
        let builtAfter = built.map { $0.index > rule.relaunched.index + weeksAfter } ?? false

        let words = Set((cpuBrand ?? "").lowercased().split { $0.isWhitespace || $0 == "@" }.map(String.init))
        let isEarlierCPU = !words.isDisjoint(with: rule.earlier)
        let isLaterCPU = !words.isDisjoint(with: rule.later)
        let isSharedCPU = !words.isDisjoint(with: rule.shared)

        switch rule.processor {
        case .ignored:
            return builtBefore ? false : (builtAfter ? true : nil)
        case .socketed:
            // Fabriqué avant le second lancement : première année, sauf si le processeur dit le contraire.
            if builtBefore { return isLaterCPU ? nil : false }
            return builtAfter && isLaterCPU ? true : nil
        case .soldered:
            guard [isEarlierCPU, isLaterCPU, isSharedCPU].filter({ $0 }).count == 1 else { return nil }
            if isEarlierCPU { return false }
            if isLaterCPU { return builtBefore ? nil : true }
            return builtBefore ? false : (builtAfter && rule.earlierStopped ? true : nil)
        }
    }
}
