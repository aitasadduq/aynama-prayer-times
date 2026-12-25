import SharedLogic
import SwiftUI

struct PrayerRibbon: View {
    let rows: [RibbonRow]
    let surface: TimeOfDaySurface
    let rowHeight: CGFloat
    let fontSize: CGFloat
    let scale: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            ForEach(rows) { row in
                rowView(row).accessibilityElement(children: .ignore)
                    .accessibilityLabel(accessibilityLabel(row))
                    .accessibilityIdentifier("home-row-\(title(row))")
            }
        }
    }

    private func rowView(_ row: RibbonRow) -> some View {
        HStack(spacing: 0) {
            Text(title(row)).font(AynamaFont.homeRowName(size: fontSize))
                .lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 4 * scale)
            Text(row.displayTime).font(AynamaFont.homeRowTime(size: fontSize))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
        }.foregroundStyle(color(row)).frame(maxWidth: .infinity).frame(height: rowHeight)
    }
    private func accessibilityLabel(_ row: RibbonRow) -> String {
        guard case let .prayer(_, _, _, state) = row else { return "\(title(row)) at \(row.displayTime)" }
        let spoken = switch state {
        case .current: "current"
        case .passed: "passed"
        case .upcoming: "upcoming"
        }
        return "\(title(row)) at \(row.displayTime), \(spoken)"
    }
    private func title(_ row: RibbonRow) -> String {
        switch row {
        case let .prayer(_, displayName, _, _): displayName
        case .sunrise: "Sunrise"
        case .imsak: "Imsak"
        }
    }
    private func color(_ row: RibbonRow) -> Color {
        switch row {
        case .prayer(_, _, _, .current): surface.activeForeground
        case .prayer(_, _, _, .passed), .sunrise, .imsak(_, true): surface.foregroundMuted
        default: surface.foreground
        }
    }
}
