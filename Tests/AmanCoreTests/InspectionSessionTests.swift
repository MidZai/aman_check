import Testing
import Foundation
@testable import AmanCore

@Suite("Contrôle · relance et réinitialisation")
struct InspectionSessionTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func done(_ test: TestID, at offset: TimeInterval, outcome: TestOutcome = .passed) -> TestResult {
        TestResult(test: test, outcome: outcome, provenance: .userObserved, summary: "ok", completedAt: start.addingTimeInterval(offset))
    }

    @Test("Première analyse : les tests guidés déjà faits sont gardés")
    func firstAnalysisKeepsTests() {
        var session = InspectionSession()
        session.record(done(.keyboard, at: -600))
        session.beginAnalysis(now: start)
        #expect(session.reportedTests.map(\.test) == [.keyboard])
    }

    @Test("Relancer le contrôle efface tous les tests guidés, faits avant ou après la première analyse")
    func rerunClearsTests() {
        var session = InspectionSession()
        session.record(done(.keyboard, at: -600))
        session.beginAnalysis(now: start)
        session.record(done(.screen, at: 60))
        session.record(done(.camera, at: 90, outcome: .skipped))
        let firstID = session.reportID

        session.beginAnalysis(now: start.addingTimeInterval(300))

        #expect(session.results.isEmpty)
        #expect(session.reportedTests.isEmpty)
        #expect(session.reportID != firstID)
    }

    @Test("Les tests refaits après une relance entrent dans le nouveau rapport")
    func testsAfterRerunAreReported() {
        var session = InspectionSession()
        session.beginAnalysis(now: start)
        session.record(done(.screen, at: 60))
        session.beginAnalysis(now: start.addingTimeInterval(300))
        session.record(done(.speakers, at: 360))
        #expect(session.reportedTests.map(\.test) == [.speakers])
    }

    @Test("Réinitialiser les tests garde le contrôle en cours")
    func resetKeepsTheInspection() {
        var session = InspectionSession()
        session.beginAnalysis(now: start)
        session.record(done(.screen, at: 60))
        let id = session.reportID
        session.resetTests()
        #expect(session.results.isEmpty)
        #expect(session.reportID == id)
        session.record(done(.speakers, at: 120))
        #expect(session.reportedTests.map(\.test) == [.speakers])
    }
}
