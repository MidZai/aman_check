import Foundation
import Testing
@testable import AmanCore

/// Export PDF et sa copie JSON : ce qui est écrit, et ce qui est signalé quand une écriture échoue.
@Suite("Fichiers d'un export")
struct ReportExportFilesTests {

    private struct EncodingFailure: Error {}

    private func withFolder(_ body: (URL) throws -> Void) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("aman-export-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path)
            try? FileManager.default.removeItem(at: folder)
        }
        try body(folder)
    }

    @Test("Les deux fichiers sont écrits, le JSON à côté du PDF")
    func bothWritten() throws {
        try withFolder { folder in
            let pdf = folder.appendingPathComponent("Rapport.pdf")
            let saved = try ReportExportFiles.save(pdf: Data("pdf".utf8), json: { Data("json".utf8) }, to: pdf)
            let json = try saved.get()
            #expect(json.lastPathComponent == "Rapport.json")
            #expect(try Data(contentsOf: pdf) == Data("pdf".utf8))
            #expect(try Data(contentsOf: json) == Data("json".utf8))
        }
    }

    @Test("Un JSON déjà présent n'est jamais écrasé")
    func existingJSONKept() throws {
        try withFolder { folder in
            let existing = folder.appendingPathComponent("Rapport.json")
            try Data("ancien".utf8).write(to: existing)
            try Data("ancien 2".utf8).write(to: folder.appendingPathComponent("Rapport-2.json"))
            let json = try ReportExportFiles.save(pdf: Data("pdf".utf8), json: { Data("json".utf8) },
                                                  to: folder.appendingPathComponent("Rapport.pdf")).get()
            #expect(json.lastPathComponent == "Rapport-3.json")
            #expect(try Data(contentsOf: existing) == Data("ancien".utf8))
        }
    }

    @Test("JSON impossible à écrire : le PDF est gardé et l'échec est rendu à l'appelant")
    func jsonFailureIsReported() throws {
        try withFolder { folder in
            // Dossier en lecture seule, PDF déjà présent : le remplacer est permis, créer le JSON ne l'est pas.
            let pdf = folder.appendingPathComponent("Rapport.pdf")
            try Data("ancien".utf8).write(to: pdf)
            try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder.path)
            let saved = try ReportExportFiles.save(pdf: Data("pdf".utf8), json: { Data("json".utf8) }, to: pdf)
            #expect(throws: CocoaError.self) { try saved.get() }
            #expect(try Data(contentsOf: pdf) == Data("pdf".utf8))
            #expect(!FileManager.default.fileExists(atPath: folder.appendingPathComponent("Rapport.json").path))
        }
    }

    @Test("JSON impossible à encoder : le PDF est gardé et l'échec est rendu à l'appelant")
    func jsonEncodingFailureIsReported() throws {
        try withFolder { folder in
            let pdf = folder.appendingPathComponent("Rapport.pdf")
            let saved = try ReportExportFiles.save(pdf: Data("pdf".utf8), json: { throw EncodingFailure() }, to: pdf)
            #expect(throws: EncodingFailure.self) { try saved.get() }
            #expect(FileManager.default.fileExists(atPath: pdf.path))
        }
    }

    @Test("PDF impossible à écrire : erreur, et aucun JSON seul")
    func pdfFailureThrows() throws {
        try withFolder { folder in
            try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder.path)
            #expect(throws: CocoaError.self) {
                _ = try ReportExportFiles.save(pdf: Data("pdf".utf8), json: { Data("json".utf8) }, to: folder.appendingPathComponent("Rapport.pdf"))
            }
            #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty)
        }
    }
}
