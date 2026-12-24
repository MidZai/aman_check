import Foundation

/// Écriture des fichiers d'un export PDF : le PDF, et sa copie JSON à côté (spec §8.3).
public enum ReportExportFiles {

    /// Lève une erreur si le PDF n'a pas pu être écrit (aucun JSON n'est alors créé).
    /// Rend l'emplacement du JSON, ou l'erreur si seul le PDF est enregistré : à l'appelant de la montrer.
    public static func save(pdf: Data, json: () throws -> Data, to url: URL) throws -> Result<URL, Error> {
        try pdf.write(to: url)
        return Result {
            let target = freeJSONURL(nextTo: url)
            try json().write(to: target)
            return target
        }
    }

    /// `nom.json`, ou `nom-2.json`, `nom-3.json`… si le fichier existe déjà : un JSON présent n'est jamais écrasé.
    static func freeJSONURL(nextTo pdf: URL) -> URL {
        let base = pdf.deletingPathExtension()
        var candidate = base.appendingPathExtension("json")
        var n = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = base.deletingLastPathComponent().appendingPathComponent("\(base.lastPathComponent)-\(n)").appendingPathExtension("json")
            n += 1
        }
        return candidate
    }
}
