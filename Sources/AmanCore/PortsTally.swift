import Foundation
import DiskHealthCore

/// Comptage des ports USB-C testés, isolé du matériel : seuls les connecteurs du Mac lui-même, identifiés
/// par leur numéro de port USB-C, remplissent une case ; un périphérique derrière un concentrateur n'a pas
/// de numéro et ne compte pas.
public enum PortsTally {
    /// Numéros de port (1…total) effectivement vus, sans doublon, dans l'ordre.
    public static func filledSlots(portNumbers: [Int?], total: Int) -> [Int] {
        var seen: [Int] = []
        for case let n? in portNumbers where (1...max(total, 1)).contains(n) && !seen.contains(n) {
            seen.append(n)
        }
        return seen
    }

    /// Résultat du test des ports. Vert seulement si tous les ports USB-C attendus ont été vus ou, sur un Mac dont
    /// le nombre de ports n'est pas connu, au moins un port USB. Un casque seul ne dit rien des ports USB.
    /// `total` : ports USB-C du modèle, `nil` si inconnu ; `portNumbers` : un élément par périphérique vu (`nil` :
    /// port sans numéro) ; `directPorts` : ports du Mac vus sans concentrateur.
    public static func result(total: Int?, portNumbers: [Int?], directPorts: Int, otherConnectors: Int, noDevice: Bool,
                              tested: [String], untested: [String], notWorking: [String]) -> TestResult {
        let seen = total.map { filledSlots(portNumbers: portNumbers, total: $0).count } ?? directPorts
        let portsText = total.map { L("\(seen) of \($0) USB-C ports tested", "\(seen) ports USB-C sur \($0) testés") }
            ?? L("\(seen) port(s) tested", "\(seen) port(s) testé(s)")
        let summary = portsText + (otherConnectors > 0 ? " · " + L("\(otherConnectors) other connector(s)", "\(otherConnectors) autre(s) connecteur(s)") : "")
        var details = tested
        if !untested.isEmpty { details.append(L("Not tested: ", "Non testés : ") + untested.joined(separator: ", ")) }
        if !notWorking.isEmpty { details.append(L("Does not react: ", "Ne réagit pas : ") + notWorking.joined(separator: ", ")) }

        if !notWorking.isEmpty {
            return TestResult(test: .ports, outcome: .failed, provenance: .userObserved, summary: summary, details: details)
        }
        if seen == 0 && otherConnectors == 0 {
            return .notTested(.ports, reason: noDevice
                              ? L("No USB device available", "Aucun périphérique USB disponible")
                              : L("No connector tested", "Aucun connecteur testé"))
        }
        if seen == 0 || seen < (total ?? 0) {
            // Une partie seulement des ports du Mac a été vue, ou aucun : pas de vert avec un test partiel (B4.1).
            let partial = seen > 0 ? total.map { partialText(seen: seen, total: $0) + " " } : nil
            return TestResult(test: .ports, outcome: .passed, status: .watch, provenance: .measuredAuto,
                              summary: (partial ?? "") + summary, details: details)
        }
        // Un connecteur non testé n'est pas défectueux : il figure dans les détails, pas dans le verdict.
        return TestResult(test: .ports, outcome: .passed, provenance: .measuredAuto, summary: summary, details: details)
    }

    public static func partialText(seen: Int, total: Int) -> String {
        L("\(seen) of \(total) ports tested.", "\(seen) ports testés sur \(total).")
    }

    public static var hubHint: String {
        L("Plug the device directly into the Mac, without a hub.", "Branchez l'appareil directement sur le Mac, sans concentrateur.")
    }
}
