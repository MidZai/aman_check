import Foundation
import DiskHealthCore

/// Ce que les tests audio enregistrent sur le périphérique utilisé : sa catégorie, jamais son nom
/// (« AirPods Pro de Karim » n'a rien à faire dans un rapport).
public enum AudioDeviceText {
    public static func category(isBuiltIn: Bool, input: Bool) -> String {
        switch (input, isBuiltIn) {
        case (true, true): return L("Built-in microphone", "Micro intégré")
        case (true, false): return L("External microphone", "Micro externe")
        case (false, true): return L("Built-in speakers", "Haut-parleurs intégrés")
        case (false, false): return L("External output", "Sortie externe")
        }
    }

    /// Haut-parleurs du Mac lui-même. La prise casque appartient au périphérique intégré : seule sa source la distingue.
    public static func isMacSpeakers(isBuiltIn: Bool, dataSource: UInt32?) -> Bool {
        isBuiltIn && dataSource != code("hdpn")
    }

    /// Micro du Mac lui-même, pas un micro branché sur la prise (« emic ») ni l'entrée ligne.
    public static func isMacMicrophone(isBuiltIn: Bool, dataSource: UInt32?) -> Bool {
        isBuiltIn && dataSource != code("emic") && dataSource != code("line")
    }

    /// Code Core Audio à quatre lettres.
    static func code(_ s: String) -> UInt32 { s.utf8.reduce(0) { ($0 << 8) | UInt32($1) } }

    /// Un périphérique externe ne permet pas d'enregistrer le test comme réussi pour ce Mac.
    public static var externalDeviceReason: String {
        L("An external audio device was in use: disconnect it and run the test again.",
          "Un périphérique audio externe était utilisé : débranchez-le et relancez le test.")
    }
}
