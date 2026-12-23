import SwiftUI
import AppKit
import AmanCore
import AmanDesign
import DiskHealthCore

/// Touch Bar : l'app affiche des zones numérotées sur toute la largeur ; chaque zone touchée passe au vert.
/// Vérifie à la fois l'affichage (les zones apparaissent) et le toucher (chaque zone réagit), sans autorisation.
/// La partie droite de la barre appartient à la Control Strip (luminosité, volume, Siri). Pendant le test, l'app
/// prend toute la barre (`FullWidthTouchBar`), pour que chaque point soit touché ; la Control Strip revient ensuite.
/// Si macOS ne le permet pas, les zones tiennent dans la partie de l'app, et l'extrémité droite se teste par le
/// bouton volume de la Control Strip : l'app voit le volume changer.
@MainActor
final class TouchBarModel: ObservableObject {
    /// L'app occupe toute la barre, Control Strip comprise.
    @Published private(set) var fullWidth = FullWidthTouchBar.isAvailable
    var zoneCount: Int { fullWidth ? 12 : 10 }
    /// L'extrémité droite a sa propre étape (bouton volume) seulement si l'app ne peut pas la couvrir.
    var testsRightEnd: Bool { !fullWidth && volumeReadable }
    @Published private(set) var touched: Set<Int> = []
    @Published private(set) var barShown = false
    /// Extrémité droite : le volume (ou la sourdine) a changé depuis l'ouverture du test.
    @Published private(set) var rightEndResponded = false
    /// `false` si le volume de la sortie ne se lit pas : l'étape n'est pas proposée.
    @Published private(set) var volumeReadable = true
    private var startLevel: (volume: Float?, muted: Bool?) = (nil, nil)
    private var timer: Timer?

    /// macOS n'a pas affiché la barre complète : retour aux zones placées à côté de la Control Strip.
    func fallBackToAppRegion() {
        guard fullWidth else { return }
        DiagnosticLog.shared.log("touchbar", "barre complète non affichée par macOS : zones à côté de la Control Strip")
        fullWidth = false
        touched = []
        startWatchingVolume()
    }

    func startWatchingVolume() {
        guard !fullWidth else { return }
        startLevel = AudioDevices.outputLevel()
        volumeReadable = startLevel.volume != nil || startLevel.muted != nil
        guard volumeReadable, timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkVolume() }
        }
    }

    func stopWatchingVolume() {
        timer?.invalidate()
        timer = nil
    }

    private func checkVolume() {
        let now = AudioDevices.outputLevel()
        let volumeMoved = zip2(now.volume, startLevel.volume).map { abs($0 - $1) >= 0.02 } ?? false
        let muteToggled = zip2(now.muted, startLevel.muted).map { $0 != $1 } ?? false
        if volumeMoved || muteToggled {
            rightEndResponded = true
            stopWatchingVolume()
            DiagnosticLog.shared.log("touchbar", "extrémité droite : volume \(String(describing: startLevel.volume)) → \(String(describing: now.volume)), sourdine \(String(describing: now.muted))")
        }
    }

    private func zip2<A, B>(_ a: A?, _ b: B?) -> (A, B)? {
        guard let a, let b else { return nil }
        return (a, b)
    }

    func tap(_ index: Int) {
        touched.insert(index)
        DiagnosticLog.shared.log("touchbar", "zone \(index + 1) touchée")
    }

    func markShown() {
        guard !barShown else { return }
        barShown = true
        DiagnosticLog.shared.log("touchbar", "barre de l'app fournie au système")
    }

    func reset() {
        touched = []
        rightEndResponded = false
        stopWatchingVolume()
        startWatchingVolume()
    }
}

extension NSTouchBarItem.Identifier {
    static let amanZones = NSTouchBarItem.Identifier("com.aman.check.touchbar.zones")
}

/// Affichage sur toute la largeur de la Touch Bar, Control Strip comprise. macOS n'a pas d'interface publique pour
/// cela : méthodes privées de NSTouchBar, cherchées à l'exécution. Absentes : `isAvailable` est faux, rien n'est appelé.
@MainActor
enum FullWidthTouchBar {
    private static let presentSelector = NSSelectorFromString("presentSystemModalTouchBar:placement:systemTrayItemIdentifier:")
    private static let dismissSelector = NSSelectorFromString("dismissSystemModalTouchBar:")
    private typealias Present = @convention(c) (AnyClass, Selector, NSTouchBar, Int64, NSString?) -> Void

    static let isAvailable = NSTouchBar.responds(to: presentSelector) && NSTouchBar.responds(to: dismissSelector)

    static func present(_ bar: NSTouchBar) {
        guard isAvailable, let method = class_getClassMethod(NSTouchBar.self, presentSelector) else { return }
        // Placement 1 : toute la barre (0 : à côté de la Control Strip).
        unsafeBitCast(method_getImplementation(method), to: Present.self)(NSTouchBar.self, presentSelector, bar, 1, nil)
    }

    static func dismiss(_ bar: NSTouchBar) {
        guard isAvailable else { return }
        _ = (NSTouchBar.self as AnyObject).perform(dismissSelector, with: bar)
    }
}

/// Vue AppKit qui fournit la Touch Bar : elle doit être le premier répondeur de la fenêtre active.
final class TouchBarHostView: NSView, NSTouchBarDelegate {
    weak var model: TouchBarModel?
    private var buttons: [NSButton] = []
    /// Barre affichée sur toute la largeur, seulement pendant que l'app est au premier plan.
    private var fullBar: NSTouchBar?
    private var observers: [NSObjectProtocol] = []

    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let window else { return }
        window.makeFirstResponder(self)
        guard model?.fullWidth == true else {
            // Aussi sur la fenêtre : la barre reste affichée même si SwiftUI déplace le premier répondeur.
            window.touchBar = makeTouchBar()
            return
        }
        let center = NotificationCenter.default
        observers = [
            center.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.presentFullBar() }
            },
            // La barre complète cacherait aussi celle des autres apps.
            center.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.dismissFullBar() }
            }
        ]
        if NSApp.isActive { presentFullBar() }
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow == nil {
            observers.forEach(NotificationCenter.default.removeObserver)
            observers = []
            dismissFullBar()
            window?.touchBar = nil
        }
        super.viewWillMove(toWindow: newWindow)
    }

    private func presentFullBar() {
        guard fullBar == nil, model?.fullWidth == true, let bar = zonesBar() else { return }
        fullBar = bar
        FullWidthTouchBar.present(bar)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            // Barre remplacée ou retirée entre-temps : rien à conclure.
            guard let self, self.fullBar === bar, !bar.isVisible else { return }
            self.dismissFullBar()
            self.model?.fallBackToAppRegion()
            self.window?.touchBar = self.zonesBar()
        }
    }

    private func dismissFullBar() {
        guard let bar = fullBar else { return }
        FullWidthTouchBar.dismiss(bar)
        fullBar = nil
    }

    /// Barre de la fenêtre : seulement quand la barre complète n'est pas possible.
    override func makeTouchBar() -> NSTouchBar? {
        model?.fullWidth == true ? nil : zonesBar()
    }

    private func zonesBar() -> NSTouchBar? {
        let bar = NSTouchBar()
        bar.delegate = self
        bar.defaultItemIdentifiers = [.amanZones]
        model?.markShown()
        return bar
    }

    func touchBar(_ touchBar: NSTouchBar, makeItemForIdentifier identifier: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
        guard identifier == .amanZones, let model else { return nil }
        let item = NSCustomTouchBarItem(identifier: identifier)
        buttons = (0..<model.zoneCount).map { index in
            let button = NSButton(title: "\(index + 1)", target: self, action: #selector(tapped(_:)))
            button.tag = index
            return button
        }
        showTouched()
        let stack = NSStackView(views: buttons)
        stack.distribution = .fillEqually
        stack.spacing = 6
        // Largeur souple. Barre complète : tout ce que la barre offre. Sinon : au moins 520 points, jusqu'à 720 si la
        // place existe, sans passer sous la Control Strip.
        stack.widthAnchor.constraint(greaterThanOrEqualToConstant: 520).isActive = true
        let preferred = stack.widthAnchor.constraint(equalToConstant: model.fullWidth ? 2000 : 720)
        preferred.priority = .defaultLow
        preferred.isActive = true
        item.view = stack
        return item
    }

    /// Couleur des zones de la barre : vert si touchée, bleu sinon (aussi après « Recommencer »).
    func showTouched() {
        for button in buttons {
            button.bezelColor = model?.touched.contains(button.tag) == true
                ? .systemGreen : NSColor(srgbRed: 0.18, green: 0.62, blue: 0.84, alpha: 1)
        }
    }

    @objc private func tapped(_ sender: NSButton) {
        model?.tap(sender.tag)
        showTouched()
    }
}

private struct TouchBarHost: NSViewRepresentable {
    @ObservedObject var model: TouchBarModel
    func makeNSView(context: Context) -> TouchBarHostView {
        let view = TouchBarHostView()
        view.model = model
        return view
    }
    func updateNSView(_ nsView: TouchBarHostView, context: Context) {
        nsView.model = model
        nsView.showTouched()
    }
}

struct TouchBarTestView: View {
    let finish: (TestResult) -> Void
    @StateObject private var model = TouchBarModel()

    var body: some View {
        TestScaffold(title: "Touch Bar",
                     instruction: model.fullWidth
                         ? L("12 numbered zones fill the whole Touch Bar. Touch each one with a finger: it turns green, here and on the bar. The sound, brightness and Siri buttons come back after the test.",
                             "12 zones numérotées remplissent toute la Touch Bar. Touchez-les une à une avec un doigt : elles passent au vert, ici et sur la barre. Les boutons son, luminosité et Siri reviennent après le test.")
                         : L("10 numbered zones appear on the Touch Bar. Touch each one with a finger: it turns green, here and on the bar. Then test the right end with the volume button.",
                                    "10 zones numérotées s'affichent sur la Touch Bar. Touchez-les une à une avec un doigt : elles passent au vert, ici et sur la barre. Testez ensuite l'extrémité droite avec le bouton du volume.")) {
            VStack(spacing: 22) {
                ZStack {
                    TouchBarHost(model: model).frame(width: 1, height: 1).opacity(0)
                    HStack(spacing: 6) {
                        ForEach(0..<model.zoneCount, id: \.self) { index in
                            let on = model.touched.contains(index)
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(on ? Color.green : AmanPalette.water.opacity(0.85))
                                .overlay(Text("\(index + 1)").font(.callout.weight(.semibold)).foregroundStyle(.white))
                                .frame(height: 34)
                                .animation(.easeOut(duration: 0.15), value: on)
                        }
                        if model.testsRightEnd {
                            // Extrémité droite : la Control Strip (volume), testée par le changement de volume.
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(model.rightEndResponded ? Color.green : Color(white: 0.3))
                                .overlay(Image(systemName: "speaker.wave.2.fill").foregroundStyle(.white))
                                .frame(width: 70, height: 34)
                                .padding(.leading, 10)
                                .animation(.easeOut(duration: 0.15), value: model.rightEndResponded)
                        }
                    }
                    .padding(10)
                    .background(Color.black, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .frame(maxWidth: 820)
                }
                if model.testsRightEnd {
                    NumberedSteps(steps: [
                        .init(text: L("Right end of the bar (sound, brightness, Siri): touch the volume button, then slide your finger left or right. The app sees the volume change.",
                                      "Extrémité droite de la barre (son, luminosité, Siri) : touchez le bouton du volume, puis faites glisser le doigt vers la gauche ou la droite. L'app voit le volume changer."))
                    ])
                    .frame(maxWidth: 640)
                }
                Text(L("\(model.touched.count) of \(model.zoneCount) zones touched", "\(model.touched.count) zones sur \(model.zoneCount) touchées")
                     + (model.testsRightEnd ? (model.rightEndResponded ? L(" · right end responds", " · extrémité droite OK") : L(" · right end not tested yet", " · extrémité droite pas encore testée")) : ""))
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                HintRow(text: L("Nothing on the Touch Bar? In System Settings > Keyboard > Touch Bar Settings, choose “Touch Bar shows: App Controls”, then come back here.",
                                "Rien sur la Touch Bar ? Dans Réglages Système › Clavier › Réglages de la Touch Bar, choisissez « La Touch Bar affiche : Commandes de l'app », puis revenez ici."))
                HintRow(text: L("Also look at the bar itself: lines, dead areas or uneven light are defects even if every zone reacts.",
                                "Regardez aussi la barre elle-même : lignes, zones mortes ou lumière inégale sont des défauts, même si toutes les zones réagissent."))
            }
            .frame(maxWidth: 820)
        } actions: {
            Button(L("Start Over", "Recommencer")) { model.reset() }
            Button(L("The Bar Shows Nothing", "La barre n'affiche rien")) {
                finish(TestResult(test: .touchBar, outcome: .failed, provenance: .userObserved,
                                  summary: L("Nothing displayed on the Touch Bar", "Rien ne s'affiche sur la Touch Bar"),
                                  details: [L("Check the “App Controls” setting before concluding.", "Vérifier le réglage « Commandes de l'app » avant de conclure.")]))
            }
            Button(L("Finish", "Terminer")) { complete() }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
        }
        .onAppear { model.startWatchingVolume() }
        .onDisappear { model.stopWatchingVolume() }
    }

    private func complete() {
        let count = model.touched.count
        let total = model.zoneCount
        let summary = L("\(count) of \(total) zones respond", "\(count) zones sur \(total) réagissent")
        if count == 0 {
            finish(.notTested(.touchBar, reason: L("No zone touched", "Aucune zone touchée"), aborted: true))
            return
        }
        // Extrémité droite (Control Strip) : comptée seulement si elle a sa propre étape.
        let rightEndMissing = model.testsRightEnd && !model.rightEndResponded
        var details: [String] = []
        if count < total {
            let missing = (0..<total).filter { !model.touched.contains($0) }.map { "\($0 + 1)" }.joined(separator: ", ")
            details.append(L("Zones not touched: \(missing)", "Zones non touchées : \(missing)"))
        }
        if rightEndMissing {
            details.append(L("Right end (volume button) not tested", "Extrémité droite (bouton du volume) non testée"))
        } else if model.rightEndResponded {
            details.append(L("Right end responds (volume changed from the Touch Bar)", "L'extrémité droite répond (volume changé depuis la Touch Bar)"))
        }
        let fullSummary = summary + (model.rightEndResponded ? L(" · right end responds", " · extrémité droite OK") : "")
        if count == total && !rightEndMissing {
            finish(TestResult(test: .touchBar, outcome: .passed, provenance: .measuredAuto, summary: fullSummary, details: details))
        } else {
            finish(TestResult(test: .touchBar, outcome: .failed, status: .watch, provenance: .measuredAuto, summary: fullSummary, details: details))
        }
    }
}

/// Ligne d'aide discrète, avec l'icône « i ».
struct HintRow: View {
    let text: String
    var body: some View {
        Label {
            Text(text).fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "info.circle").foregroundStyle(AmanPalette.water)
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
