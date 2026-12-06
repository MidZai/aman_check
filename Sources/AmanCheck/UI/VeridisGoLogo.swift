import SwiftUI
import AppKit
import DiskHealthCore

// Veridis Go logo, from the studio's brand guide (veridisgo-site-charte, img/logo-inline.svg).
// It reads “VERIDIS▮GO”: a green cursor stands where the space would be. Brand rules: never redraw the cursor
// or change the spacing, no frame or shadow, never set it as text, 12 pt minimum height, and keep clear space
// around it at least as tall as a letter.
// The paths below are copied verbatim from the SVG (M, L and Z only): do not edit them by hand.
// This file is identical in Aman Check and Aman Disk.

/// “VERIDIS▮GO” logo drawn as vectors: the ink follows light/dark mode, the cursor is green.
struct VeridisGoLogo: View {
    /// Logo height in points. The brand guide sets 12 as the minimum.
    var height: CGFloat

    init(height: CGFloat = 12) {
        self.height = max(12, height)
    }

    var body: some View {
        ZStack {
            VeridisGoLogoShape(part: .ink).fill(VeridisGoPalette.ink)
            VeridisGoLogoShape(part: .cursor).fill(VeridisGoPalette.cursor)
        }
        .frame(width: height * VeridisGoLogoShape.aspectRatio, height: height)
        // Otherwise SwiftUI mirrors the drawing in right-to-left languages (Arabic).
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement()
        .accessibilityLabel("Veridis Go")
        .accessibilityAddTraits(.isImage)
    }
}

/// The studio behind the app.
enum VeridisGo {
    static let websiteURL = URL(string: "https://veridisgo.com")!
}

/// “Made by VERIDIS▮GO”: a quiet signature that opens the studio's website (replaced the Ko-fi button).
struct MadeByVeridisGo: View {
    /// Logo height (12 pt minimum, brand guide).
    var logoHeight: CGFloat = 12
    @State private var isHovered = false

    var body: some View {
        Button {
            NSWorkspace.shared.open(VeridisGo.websiteURL)
        } label: {
            // Too narrow for the text (Aman Disk's sidebar at its minimum width, long languages): the logo alone.
            ViewThatFits(in: .horizontal) {
                // Clear space between the text and the logo: at least the height of a letter (brand guide).
                HStack(alignment: .firstTextBaseline, spacing: logoHeight) {
                    Text(L("Made by", "Conçu par"))
                        .font(.caption)
                        .lineLimit(1)
                        .foregroundStyle(isHovered ? .primary : .secondary)
                    VeridisGoLogo(height: logoHeight)
                        // Baseline of the logo's letters: y = 100 of 107 in the SVG (the V dips below it).
                        .alignmentGuide(.firstTextBaseline) { $0.height * VeridisGoLogoShape.baseline }
                }
                VeridisGoLogo(height: logoHeight)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .help(L("Veridis Go, software studio in Béjaïa. Opens veridisgo.com in your browser.",
                "Veridis Go, software studio à Béjaïa. Ouvre veridisgo.com dans votre navigateur."))
        .accessibilityLabel(L("Made by Veridis Go", "Conçu par Veridis Go"))
        .onHover { hovering in
            isHovered = hovering
            // set() rather than push()/pop(): an interrupted hover doesn't leave the pointing-hand cursor stuck.
            (hovering ? NSCursor.pointingHand : NSCursor.arrow).set()
        }
    }
}

/// Brand colors: the “Scène” theme (cream, charcoal ink) in light mode, “Coulisses” (charcoal, cream ink) in dark mode.
enum VeridisGoPalette {
    /// `ink`: #0C0E0D in light mode, #F4F1EA in dark mode.
    static let ink = dynamic(light: 0x0C0E0D, dark: 0xF4F1EA)
    /// `cursor`: #1E5945 in light mode (scene-cursor), #3FA37C in dark mode.
    static let cursor = dynamic(light: 0x1E5945, dark: 0x3FA37C)

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return rgb(isDark ? dark : light)
        })
    }

    private static func rgb(_ hex: UInt32) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1)
    }
}

/// One of the two parts of the logo (the letters or the cursor), scaled to the frame.
struct VeridisGoLogoShape: Shape {
    enum Part { case ink, cursor }

    static let viewBox = CGSize(width: 1043, height: 107)
    static let aspectRatio = viewBox.width / viewBox.height
    /// Baseline of the letters, as a fraction of the height.
    static let baseline: CGFloat = 100 / viewBox.height

    var part: Part

    func path(in rect: CGRect) -> Path {
        let source = part == .ink ? Self.inkPath : Self.cursorPath
        let transform = CGAffineTransform(translationX: rect.minX, y: rect.minY)
            .scaledBy(x: rect.width / Self.viewBox.width, y: rect.height / Self.viewBox.height)
        return source.applying(transform)
    }

    private static let inkPath = parse(inkData)
    private static let cursorPath = parse(cursorData)

    /// Reads an SVG path made only of M x,y / L x,y / Z (absolute coordinates).
    static func parse(_ data: String) -> Path {
        var path = Path()
        var command: Character = "M"
        var number = ""
        var pending: [CGFloat] = []

        func flushNumber() {
            if let value = Double(number) { pending.append(CGFloat(value)) }
            number = ""
            guard pending.count == 2 else { return }
            let point = CGPoint(x: pending[0], y: pending[1])
            pending.removeAll()
            if command == "M" {
                path.move(to: point)
                command = "L"  // in SVG, pairs that follow an M are L commands
            } else {
                path.addLine(to: point)
            }
        }

        for character in data {
            switch character {
            case "M", "L":
                flushNumber()
                command = character
            case "Z":
                flushNumber()
                path.closeSubpath()
            case ",", " ", "\n":
                flushNumber()
            default:
                number.append(character)
            }
        }
        flushNumber()
        return path
    }

    private static let inkData = """
        M48.8,70.2L78.2,0L97.8,0L48.8,105.5L0,0L19.4,0Z M193,100L148.7,100L142.5,100L132.1,100L132.1,0L142.5,0L148.7,0
        L193,0L193,14.8L148.7,14.8L148.7,39.1L190.1,39.1L190.1,53.7L148.7,53.7L148.7,85.1L193,85.1Z M304.4,100L284,100
        L258.8,62.1L248.4,62.1L248.4,100L231.5,100L231.5,0L241.5,0L248.4,0L262.4,0L265.5,0L268.4,0.3L271.3,0.7L274,1.2
        L276.6,1.9L279.1,2.8L281.4,3.8L283.6,5L285.7,6.3L287.6,7.7L289.4,9.2L291,10.9L292.5,12.7L293.9,14.6L295.1,16.6
        L296.1,18.8L296.9,21L297.6,23.3L298,25.8L298.3,28.3L298.4,31L298.3,33.6L298,36.1L297.6,38.6L296.9,40.9
        L296.1,43.2L295.1,45.3L293.9,47.4L292.5,49.3L291,51.1L289.4,52.8L287.6,54.4L285.7,55.8L283.6,57.1L281.4,58.2
        L279.1,59.3L276.6,60.1L276.1,60.3ZM261.7,48.1L263.3,48.1L264.9,47.9L266.4,47.7L267.9,47.5L269.3,47.1
        L270.6,46.7L271.8,46.2L273,45.6L274.1,44.9L275.2,44.2L276.1,43.4L277,42.5L277.8,41.5L278.5,40.5L279.2,39.3
        L279.7,38.2L280.2,36.9L280.5,35.6L280.8,34.3L280.9,32.9L281,31.4L280.9,29.9L280.8,28.4L280.5,27L280.2,25.7
        L279.7,24.5L279.2,23.3L278.5,22.2L277.8,21.2L277,20.3L276.1,19.4L275.2,18.6L274.1,17.8L273,17.1L271.8,16.5
        L270.6,16L269.3,15.5L267.9,15.2L266.4,14.9L264.9,14.7L263.3,14.6L261.7,14.5L248.4,14.5L248.4,48.1Z M342.3,0
        L359.5,0L359.5,100L342.3,100Z M419.9,0L426.8,0L441.8,0L446.1,0.1L450.2,0.5L454.2,1.1L458,2L461.7,3.1L465.3,4.5
        L468.6,6.2L471.8,8L474.8,10.1L477.6,12.4L480.2,14.9L482.6,17.6L484.7,20.5L486.7,23.6L488.4,26.9L489.9,30.3
        L491.1,33.9L492,37.7L492.7,41.6L493.1,45.7L493.2,50L493.1,54.2L492.7,58.3L492,62.2L491.1,66L489.9,69.6
        L488.4,73L486.7,76.3L484.7,79.4L482.6,82.3L480.2,85L477.6,87.5L474.8,89.8L471.8,91.9L468.6,93.7L465.3,95.4
        L461.7,96.8L458,97.9L454.2,98.8L450.2,99.4L446.1,99.8L441.8,100L426.8,100L419.9,100L409.5,100L409.5,0Z
        M426.8,84.1L441.3,84.1L443.4,84.1L445.5,83.9L447.5,83.7L449.5,83.4L451.4,83L453.2,82.5L455.1,81.9L456.8,81.2
        L458.5,80.5L460.1,79.6L461.7,78.7L463.2,77.7L464.6,76.6L466,75.5L467.3,74.2L468.5,72.9L469.6,71.4L470.6,69.9
        L471.6,68.3L472.5,66.6L473.3,64.8L474,62.9L474.6,61L475.1,58.9L475.4,56.8L475.7,54.6L475.9,52.3L475.9,50
        L475.9,47.6L475.7,45.3L475.4,43.1L475.1,41L474.6,38.9L474,37L473.3,35.1L472.5,33.3L471.6,31.6L470.6,30
        L469.6,28.5L468.5,27L467.3,25.7L466,24.4L464.6,23.2L463.2,22.1L461.7,21.1L460.1,20.2L458.5,19.4L456.8,18.6
        L455.1,18L453.2,17.4L451.4,16.9L449.5,16.5L447.5,16.2L445.5,16L443.4,15.9L441.3,15.8L426.8,15.8Z M534.9,0
        L552.1,0L552.1,100L534.9,100Z M609.6,76.6L610.6,77.8L611.7,79L612.9,80.1L614,81.1L615.2,82.1L616.5,83
        L617.7,83.8L619.1,84.5L620.4,85.2L621.8,85.7L623.2,86.2L624.7,86.5L626.2,86.8L627.7,86.9L629.3,87L631.2,86.9
        L633,86.7L634.7,86.3L636.3,85.7L637.8,85.1L639.1,84.2L640.4,83.2L641.6,82.1L642.5,80.9L643.3,79.6L643.9,78.2
        L644.4,76.8L644.6,75.2L644.7,73.5L644.6,72L644.5,70.6L644.2,69.3L643.8,68L643.4,66.8L642.8,65.7L642.1,64.7
        L641.3,63.8L640.4,62.9L639.4,62L638.3,61.2L637.2,60.5L635.9,59.7L634.6,59L633.1,58.4L631.7,57.7L630.1,57
        L628.5,56.4L626.9,55.7L625.2,55L623.4,54.4L622.3,54L621.2,53.6L620.1,53.1L618.9,52.6L617.7,52.1L616.4,51.5
        L615.1,50.9L613.8,50.2L612.6,49.5L611.3,48.8L610,48L608.8,47.1L607.6,46.2L606.4,45.3L605.3,44.3L604.2,43.3
        L603.1,42.1L602.1,41L601.2,39.7L600.4,38.4L599.6,37L598.8,35.6L598.2,34L597.7,32.4L597.3,30.7L597.1,28.9
        L596.9,27.1L596.8,25.1L596.9,22.9L597.2,20.7L597.6,18.6L598.2,16.6L599,14.7L599.9,12.8L601,11L602.2,9.3
        L603.6,7.8L605.1,6.3L606.7,5L608.4,3.7L610.2,2.6L612.2,1.5L614.3,0.6L616.4,-0.1L618.6,-0.7L620.9,-1.2
        L623.3,-1.5L625.7,-1.7L628.3,-1.8L630.8,-1.7L633.1,-1.5L635.4,-1.2L637.6,-0.8L639.8,-0.2L641.8,0.5L643.7,1.3
        L645.5,2.3L647.3,3.3L649,4.4L650.6,5.5L652.1,6.7L653.5,8L654.8,9.4L656.1,10.8L657.3,12.2L658.4,13.6L659.4,15.1
        L660.3,16.5L661.1,18L661.8,19.5L661.8,19.5L661.8,19.5L661.8,19.5L661.8,19.5L661.8,19.5L661.8,19.5L661.8,19.5
        L661.8,19.5L661.8,19.5L661.8,19.5L661.8,19.5L661.8,19.5L661.8,19.5L661.8,19.5L661.9,19.5L661.9,19.5L661.9,19.5
        L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4
        L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4L663.6,23.4
        L663.6,23.4L655.1,23.4L655.1,23.4L655.1,23.4L655.1,23.4L655.1,23.4L655.1,23.4L655.1,23.4L655.1,23.4L655.1,23.4
        L655.1,23.4L655.1,23.4L655.1,23.4L655.1,23.4L655.1,23.4L655.1,23.4L655.1,23.4L655.1,23.4L655.1,23.4L645.9,23.4
        L645.7,23.2L645,22.2L644.2,21.2L643.4,20.3L642.6,19.4L641.7,18.6L640.8,17.8L639.8,17.1L638.9,16.4L637.8,15.7
        L636.8,15.2L635.7,14.7L634.5,14.2L633.3,13.9L632,13.6L630.7,13.4L629.4,13.3L628,13.2L626.1,13.3L624.3,13.5
        L622.7,13.8L621.2,14.3L619.9,14.9L618.7,15.6L617.7,16.5L616.8,17.4L616.1,18.4L615.5,19.4L615,20.5L614.7,21.6
        L614.5,22.8L614.4,24L614.5,25L614.6,26.1L614.8,27.1L615.2,28.1L615.6,29.1L616.1,30L616.8,30.9L617.5,31.8
        L618.3,32.6L619.3,33.5L620.3,34.3L621.5,35.1L622.8,35.9L624.1,36.7L625.6,37.4L627.2,38.2L629,39L630.8,39.8
        L632.8,40.6L634.9,41.4L637.1,42.2L638.4,42.7L639.7,43.2L641,43.7L642.3,44.3L643.6,44.9L644.9,45.6L646.2,46.2
        L647.5,47L648.7,47.7L649.9,48.5L651.1,49.4L652.2,50.3L653.3,51.2L654.3,52.2L655.4,53.3L656.3,54.4L657.2,55.6
        L658.1,56.8L658.9,58L659.6,59.4L660.3,60.7L660.9,62.2L661.4,63.7L661.8,65.3L662.1,66.9L662.4,68.6L662.5,70.4
        L662.6,72.2L662.5,74.2L662.3,76.1L662,78L661.6,79.8L661.1,81.5L660.5,83.2L659.8,84.8L658.9,86.4L658,87.9
        L657,89.3L656,90.6L654.8,91.9L653.6,93.1L652.3,94.2L650.9,95.2L649.5,96.2L648,97.1L646.5,97.9L644.9,98.7
        L643.3,99.4L641.6,100L639.9,100.6L638.2,101L636.5,101.4L634.7,101.7L632.9,101.9L631.1,102.1L629.3,102.1
        L626.8,102L624.4,101.8L622,101.5L619.7,101L617.4,100.3L615.2,99.5L613.1,98.6L611,97.5L608.9,96.4L607,95.2
        L605.1,93.8L603.3,92.4L601.6,90.9L599.9,89.2L598.4,87.5L596.9,85.8L595.5,84L594.2,82.2L593.1,80.4L592,78.5
        L591,76.5L591,76.5L591,76.5L591,76.5L591,76.5L591,76.5L591,76.5L591,76.5L591,76.5L591,76.5L591,76.5L591,76.5
        L591,76.5L591,76.5L591,76.5L591,76.5L591,76.5L591,76.5L588.9,72.1L588.9,72.1L588.9,72.1L588.9,72.1L588.9,72.1
        L588.9,72.1L588.9,72.1L588.9,72.1L588.9,72.1L588.9,72.1L588.9,72.1L588.9,72.1L588.9,72.1L588.9,72.1L588.9,72.1
        L588.9,72.1L588.9,72.1L588.9,72.1L588.9,72.1L588.9,72.1L588.9,72.1L588.9,72.1L597.3,72.1L597.3,72.1L597.3,72.1
        L597.3,72.1L597.3,72.1L597.3,72.1L597.3,72.1L597.3,72.1L597.3,72.1L597.3,72.1L597.3,72.1L597.3,72.1L597.3,72.1
        L597.3,72.1L597.3,72.1L597.3,72.1L597.3,72.1L597.3,72.1L606.3,72.1L606.5,72.4L607.5,73.9L608.5,75.2Z 
        M908.6,47.7L908.6,50.8L908.4,53.9L908.2,56.9L907.8,59.8L907.2,62.8L906.5,65.6L905.7,68.5L904.7,71.2L903.6,73.9
        L902.4,76.4L901.1,78.9L899.6,81.3L898,83.6L896.3,85.8L894.4,87.9L892.4,89.9L890.3,91.7L888.1,93.4L885.8,95
        L883.3,96.4L880.7,97.7L878,98.9L875.2,99.9L872.2,100.7L869.2,101.3L866.1,101.7L862.8,102L859.4,102.1L856.2,102
        L853.1,101.8L850.1,101.4L847.1,100.9L844.2,100.2L841.3,99.3L838.6,98.3L835.9,97.2L833.3,95.9L830.8,94.5
        L828.4,92.9L826.2,91.3L824,89.5L821.9,87.5L820,85.5L818.1,83.3L816.4,81.1L814.9,78.7L813.5,76.2L812.2,73.6
        L811,71L810,68.2L809.1,65.3L808.4,62.4L807.8,59.4L807.4,56.3L807.2,53.2L807.1,50L807.2,46.7L807.5,43.6
        L807.9,40.5L808.4,37.5L809.1,34.6L810,31.8L811.1,29L812.2,26.4L813.6,23.8L815,21.4L816.6,19L818.3,16.8
        L820.2,14.6L822.1,12.6L824.2,10.7L826.4,8.9L828.7,7.2L831.1,5.7L833.6,4.3L836.2,3L838.8,1.9L841.6,0.9L844.5,0
        L847.4,-0.6L850.3,-1.1L853.4,-1.5L856.5,-1.7L859.7,-1.8L862.5,-1.8L865.2,-1.6L867.8,-1.3L870.4,-0.9L872.9,-0.4
        L875.3,0.1L877.6,0.8L879.9,1.6L882.1,2.5L884.2,3.5L886.3,4.6L888.2,5.8L890.2,7.1L892,8.5L893.7,9.9L895.4,11.4
        L897,13.1L898.6,14.8L900,16.6L901.4,18.4L902.7,20.4L902.7,20.4L902.7,20.4L902.7,20.4L902.7,20.4L902.7,20.4
        L902.7,20.4L902.7,20.4L902.7,20.4L902.7,20.4L902.7,20.4L902.7,20.4L902.7,20.4L902.7,20.4L902.7,20.4L902.7,20.4
        L902.7,20.4L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25
        L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25L905.6,25
        L895.8,25L895.8,25L895.8,25L895.8,25L895.8,25L895.8,25L895.8,25L895.8,25L895.8,25L895.8,25L895.8,25L895.8,25
        L895.8,25L895.8,25L895.8,25L895.8,25L895.8,25L895.8,25L885.7,25L884.8,23.9L883.2,22.3L881.4,20.8L879.5,19.4
        L877.5,18.1L875.3,17L873,16L870.6,15.2L868.1,14.6L865.4,14.2L862.6,13.9L859.7,13.8L857,13.9L854.4,14.2
        L851.8,14.6L849.3,15.3L846.9,16.1L844.5,17.1L842.2,18.3L840,19.7L837.9,21.2L836,22.8L834.2,24.6L832.6,26.6
        L831,28.7L829.6,30.9L828.4,33.2L827.4,35.7L826.5,38.3L825.8,41.1L825.4,43.9L825.1,46.9L825,50L825.1,53
        L825.4,55.9L825.8,58.8L826.5,61.5L827.3,64.1L828.3,66.6L829.6,69L830.9,71.3L832.4,73.4L834.1,75.4L835.9,77.2
        L837.8,78.9L839.8,80.4L842,81.8L844.3,83L846.6,84.1L849.1,84.9L851.6,85.5L854.2,86L856.9,86.3L859.7,86.4
        L861.6,86.3L863.4,86.2L865.2,86L866.9,85.8L868.6,85.4L870.2,85L871.7,84.5L873.2,84L874.6,83.3L876,82.6
        L877.3,81.9L878.5,81.1L879.7,80.2L880.8,79.2L881.9,78.2L882.9,77.2L883.9,76.1L884.8,75L885.7,73.8L886.5,72.6
        L887.3,71.4L888,70.1L888.6,68.8L889.2,67.5L889.8,66.1L890.3,64.8L890.7,63.4L891.1,62L860.4,62L860.4,47.7Z 
        M938.8,46.8L939,43.7L939.4,40.6L939.9,37.7L940.6,34.8L941.5,32L942.5,29.2L943.7,26.6L945,24.1L946.4,21.6
        L948,19.3L949.7,17L951.5,14.9L953.5,12.9L955.5,11L957.7,9.2L960,7.5L962.3,5.9L964.8,4.5L967.4,3.2L970,2
        L972.8,1L975.6,0.1L978.5,-0.5L981.4,-1.1L984.4,-1.5L987.4,-1.7L990.5,-1.8L993.7,-1.7L996.8,-1.5L999.9,-1.1
        L1002.8,-0.5L1005.7,0.1L1008.5,1L1011.3,2L1013.9,3.2L1016.4,4.5L1018.9,5.9L1021.3,7.5L1023.5,9.2L1025.7,11
        L1027.8,12.9L1029.7,14.9L1031.5,17L1033.2,19.3L1034.8,21.6L1036.2,24.1L1037.5,26.6L1038.7,29.2L1039.7,32
        L1040.6,34.8L1041.3,37.7L1041.8,40.6L1042.2,43.7L1042.5,46.8L1042.5,50L1042.5,53.1L1042.2,56.2L1041.8,59.2
        L1041.3,62.2L1040.6,65.1L1039.7,67.9L1038.7,70.7L1037.5,73.4L1036.2,75.9L1034.8,78.4L1033.2,80.8L1031.6,83
        L1029.8,85.2L1027.8,87.2L1025.8,89.2L1023.6,91L1021.4,92.7L1019,94.2L1016.6,95.7L1014,97L1011.4,98.2
        L1008.7,99.2L1005.8,100.1L1002.9,100.8L1000,101.4L996.9,101.8L993.8,102L990.5,102.1L987.4,102L984.3,101.8
        L981.3,101.4L978.3,100.8L975.5,100.1L972.6,99.2L969.9,98.2L967.2,97L964.7,95.7L962.2,94.2L959.9,92.7L957.6,91
        L955.4,89.2L953.4,87.2L951.5,85.2L949.7,83L948,80.8L946.4,78.4L945,75.9L943.7,73.4L942.5,70.7L941.5,67.9
        L940.6,65.1L939.9,62.2L939.4,59.2L939,56.2L938.8,53.1L938.7,50ZM956.6,52.8L956.9,55.6L957.4,58.4L958,61
        L958.8,63.5L959.8,65.9L961,68.2L962.3,70.5L963.8,72.5L965.4,74.5L967.1,76.3L968.9,78L970.9,79.5L973,80.9
        L975.3,82.1L977.6,83.2L980,84L982.5,84.7L985.1,85.1L987.8,85.4L990.5,85.5L993.3,85.4L996.1,85.1L998.7,84.7
        L1001.2,84L1003.6,83.2L1005.9,82.1L1008.2,80.9L1010.3,79.5L1012.3,78L1014.1,76.3L1015.8,74.5L1017.4,72.5
        L1018.9,70.5L1020.2,68.2L1021.3,65.9L1022.3,63.5L1023.1,61L1023.7,58.4L1024.2,55.6L1024.4,52.8L1024.5,50
        L1024.5,47.1L1024.2,44.3L1023.8,41.5L1023.1,38.9L1022.4,36.4L1021.4,33.9L1020.3,31.6L1019,29.4L1017.5,27.3
        L1016,25.3L1014.3,23.5L1012.4,21.9L1010.4,20.3L1008.3,19L1006.1,17.7L1003.8,16.7L1001.3,15.9L998.8,15.2
        L996.1,14.8L993.4,14.5L990.5,14.4L987.8,14.5L985.1,14.8L982.5,15.2L980,15.9L977.6,16.7L975.3,17.7L973,19
        L970.9,20.3L968.9,21.9L967.1,23.5L965.4,25.3L963.8,27.3L962.3,29.4L961,31.6L959.8,33.9L958.8,36.4L958,38.9
        L957.4,41.5L956.9,44.3L956.6,47.1L956.5,50Z
        """

    private static let cursorData = "M760.3,100L760.3,0L708.8,0L708.8,100Z"
}
