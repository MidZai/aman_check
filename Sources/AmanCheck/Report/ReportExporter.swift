import SwiftUI
import AppKit
import UniformTypeIdentifiers
import AmanCore
import DiskHealthCore

/// Exports : PDF (rendu natif des pages A4), JSON du rapport, export de diagnostic (correctifs §7).
@MainActor
enum ReportExporter {
    /// `archive` : rapport publié (niveau 2) ; le PDF porte alors le QR code, le lien et l'empreinte.
    /// Un PDF exporté avant publication reste un PDF de niveau 1.
    static func exportPDF(_ report: ConditionReport, detailed: Bool, archive: PublishedReportArchive? = nil, logo: Data? = nil) {
        let report = archive?.report ?? report
        guard let url = savePanel(name: fileName(report, ext: "pdf"), type: .pdf) else { return }
        do {
            let pdf = try pdfData(report, detailed: detailed, publication: archive?.publication, logo: logo)
            var files = [url]
            // Archive locale à côté du PDF (spec §8.3) : le rapport, et le bloc `publication` s'il a été publié.
            if case .failure(let error) = try ReportExportFiles.save(pdf: pdf, json: { try archiveData(report, archive: archive) }, to: url),
               let json = offerJSONAfterFailure(error, report: report, archive: archive) {
                files.append(json)
            }
            NSWorkspace.shared.activateFileViewerSelecting(files)
        } catch {
            showError(error)
        }
    }

    /// Le PDF est enregistré, sa copie JSON non : on le dit, et on propose de l'enregistrer ailleurs.
    private static func offerJSONAfterFailure(_ error: Error, report: ConditionReport, archive: PublishedReportArchive?) -> URL? {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = L("The PDF is saved, but not its JSON copy.", "Le PDF est enregistré, mais pas sa copie JSON.")
        alert.informativeText = error.localizedDescription
        alert.addButton(withTitle: L("Export as JSON…", "Exporter en JSON…"))
        alert.addButton(withTitle: L("Close", "Fermer")).keyEquivalent = "\u{1b}"
        return alert.runModal() == .alertFirstButtonReturn ? saveJSON(report, archive: archive) : nil
    }

    private static func archiveData(_ report: ConditionReport, archive: PublishedReportArchive?) throws -> Data {
        if let archive { return try ReportCoding.encoder().encode(archive) }
        return try ReportCoding.encode(report)
    }

    static func writePDF(_ report: ConditionReport, detailed: Bool, publication: PublicationRecord? = nil, logo: Data? = nil, to url: URL) throws {
        try pdfData(report, detailed: detailed, publication: publication, logo: logo).write(to: url)
    }

    private static func pdfData(_ report: ConditionReport, detailed: Bool, publication: PublicationRecord?, logo: Data?) throws -> Data {
        try render(ReportPages.make(report, detailed: detailed, publication: publication, logo: logo), size: ReportPage.size,
                   title: L("Condition report — \(report.profile.displayName)", "Rapport d'état — \(report.profile.displayName)"),
                   appVersion: report.appVersion)
    }

    /// Fiche A5 pour les boutiques (offre Pro) : nom du Mac, 4 chiffres clés, QR code en grand.
    static func exportSheet(_ archive: PublishedReportArchive, logo: Data?) {
        let report = archive.report
        guard let url = savePanel(name: L("Sheet", "Fiche") + " – " + fileName(report, ext: "pdf"), type: .pdf) else { return }
        do {
            try writeSheet(archive, logo: logo, to: url)
            NSWorkspace.shared.activateFileViewerSelecting([url])
        } catch { showError(error) }
    }

    static func writeSheet(_ archive: PublishedReportArchive, logo: Data?, to url: URL) throws {
        try render([ShopSheetPage(report: archive.report, publication: archive.publication, logo: logo)], size: ShopSheetPage.size,
                   title: L("Sheet — \(archive.report.profile.displayName)", "Fiche — \(archive.report.profile.displayName)"),
                   appVersion: archive.report.appVersion).write(to: url)
    }

    /// Rendu en mémoire : écrit directement dans un fichier, CoreGraphics tronque le PDF sans erreur si le disque est plein.
    private static func render<Page: View>(_ pages: [Page], size: CGSize, title: String, appVersion: String) throws -> Data {
        let data = NSMutableData()
        var mediaBox = CGRect(origin: .zero, size: size)
        let info: [CFString: Any] = [kCGPDFContextTitle: title, kCGPDFContextCreator: "Aman Check \(appVersion)"]
        guard let consumer = CGDataConsumer(data: data),
              let context = CGContext(consumer: consumer, mediaBox: &mediaBox, info as CFDictionary) else {
            throw CocoaError(.fileWriteUnknown)
        }
        for page in pages {
            let renderer = ImageRenderer(content: page)
            renderer.proposedSize = ProposedViewSize(size)
            context.beginPDFPage(nil)
            renderer.render { _, draw in draw(context) }
            context.endPDFPage()
        }
        context.closePDF()
        return data as Data
    }

    static func exportJSON(_ report: ConditionReport, archive: PublishedReportArchive? = nil) {
        guard let url = saveJSON(report, archive: archive) else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    /// nil si la personne a annulé, ou si l'écriture a échoué (erreur déjà montrée).
    private static func saveJSON(_ report: ConditionReport, archive: PublishedReportArchive?) -> URL? {
        guard let url = savePanel(name: fileName(report, ext: "json"), type: .json) else { return nil }
        do {
            try archiveData(archive?.report ?? report, archive: archive).write(to: url)
            return url
        } catch {
            showError(error)
            return nil
        }
    }

    /// JSON brut de tout ce qui a été lu + journal des événements de test, pour les testeurs.
    /// Le numéro de série complet n'y figure jamais.
    static func exportDiagnostic(_ report: ConditionReport) {
        struct Diagnostic: Encodable {
            let report: ConditionReport
            let raw: [String: String]
            let events: [DiagnosticLog.Entry]
            let system: [String: String]
        }
        guard let url = savePanel(name: "AmanCheck-diagnostic-\(report.profile.modelIdentifier).json", type: .json) else { return }
        let (entries, raw) = DiagnosticLog.shared.snapshot()
        let v = ProcessInfo.processInfo.operatingSystemVersion
        let system = ["hw.model": SystemReader.modelIdentifier,
                      "macOS": "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)",
                      "build": SystemReader.sysctlString("kern.osversion") ?? "",
                      "arch": SystemReader.isAppleSilicon ? "arm64" : "x86_64"]
        do {
            try encoder().encode(Diagnostic(report: report, raw: raw, events: entries, system: system)).write(to: url)
            NSWorkspace.shared.activateFileViewerSelecting([url])
        } catch { showError(error) }
    }

    /// PDF à partager (AirDrop, Messages, Mail…) : écrit dans un dossier temporaire propre à l'app, sous le même
    /// nom qu'un export. Rien n'est envoyé tant que la personne n'a pas choisi un service et un destinataire.
    static func shareablePDF(_ report: ConditionReport, detailed: Bool, archive: PublishedReportArchive? = nil, logo: Data? = nil) -> URL? {
        let report = archive?.report ?? report
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("Aman Check – share", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(fileName(report, ext: "pdf"))
        do {
            try writePDF(report, detailed: detailed, publication: archive?.publication, logo: logo, to: url)
            return url
        } catch {
            showError(error)
            return nil
        }
    }

    /// Impression / aperçu avant impression via un PDF temporaire ouvert dans Aperçu.
    static func preview(_ report: ConditionReport, detailed: Bool, archive: PublishedReportArchive? = nil, logo: Data? = nil) {
        let report = archive?.report ?? report
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName(report, ext: "pdf"))
        do {
            try writePDF(report, detailed: detailed, publication: archive?.publication, logo: logo, to: url)
            NSWorkspace.shared.open(url)
        } catch { showError(error) }
    }

    private static func encoder() -> JSONEncoder { ReportCoding.encoder() }

    private static func fileName(_ report: ConditionReport, ext: String) -> String {
        let day = ISO8601DateFormatter.string(from: report.generatedAt, timeZone: .current, formatOptions: [.withFullDate])
        let model = report.profile.displayName.replacingOccurrences(of: "/", with: "-")
        return "\(L("Condition report", "Rapport d'état")) – \(model) – \(day).\(ext)"
    }

    private static func savePanel(name: String, type: UTType) -> URL? {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = name
        panel.allowedContentTypes = [type]
        panel.canCreateDirectories = true
        return panel.runModal() == .OK ? panel.url : nil
    }

    private static func showError(_ error: Error) {
        let alert = NSAlert(error: error)
        alert.runModal()
    }
}
