import Foundation

/// Ce qui appartient à un contrôle : son identifiant de rapport et ses tests guidés.
/// Hors de l'interface pour être testé : la relance et la réinitialisation effacent des résultats.
public struct InspectionSession: Sendable {
    public private(set) var reportID = ConditionReport.makeID()
    public private(set) var results: [TestID: TestResult] = [:]
    /// Début du dernier contrôle : les tests terminés avant n'appartiennent pas au rapport.
    private var analysisStartedAt: Date?

    public init() {}

    /// La première analyse garde les tests guidés déjà faits. Une relance les efface : le nouveau rapport
    /// ne porte que des tests faits après elle.
    public mutating func beginAnalysis(now: Date = Date()) {
        if analysisStartedAt != nil { results = [:] }
        reportID = ConditionReport.makeID()
        analysisStartedAt = TestResult.analysisStart(keeping: Array(results.values), now: now)
    }

    public mutating func record(_ result: TestResult) {
        results[result.test] = result
    }

    public mutating func resetTests() {
        results = [:]
    }

    /// Tests à inscrire dans le rapport du contrôle en cours.
    public var reportedTests: [TestResult] {
        TestResult.belonging(toAnalysisStartedAt: analysisStartedAt, Array(results.values))
    }
}
