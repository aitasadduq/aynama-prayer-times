import SwiftUI

/// Native glass and its selected-item tint must use the appearance of the surface beneath it.
struct NativeTabChrome {
    let scheme: ColorScheme
    init(surface: TimeOfDaySurface?, fallback: ColorScheme) {
        scheme = surface.map { $0.prefersLightForeground ? .dark : .light } ?? fallback
    }
    var tint: Color { scheme == .dark ? AynamaColor.parchmentMuted : AynamaColor.saffronInk }
}

struct NeutralPalette {
    let scheme: ColorScheme
    var background: Color { scheme == .dark ? AynamaColor.ink : AynamaColor.parchment }
    var foreground: Color { scheme == .dark ? AynamaColor.parchment : AynamaColor.ink }
    var muted: Color { scheme == .dark ? AynamaColor.parchmentMuted : AynamaColor.inkMuted }
    var accent: Color { scheme == .dark ? AynamaColor.saffron : AynamaColor.saffronInk }
    // DESIGN.md §3 "Colours outside the token set": system red fails AA on parchment.
    var destructive: Color {
        scheme == .dark ? Color(red: 0xFF / 255, green: 0x45 / 255, blue: 0x3A / 255)
            : Color(red: 0xB3 / 255, green: 0x26 / 255, blue: 0x1E / 255)
    }
}

private struct NeutralSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        let palette = NeutralPalette(scheme: scheme)
        content
            .font(AynamaFont.body)
            .foregroundStyle(palette.foreground)
            .tint(palette.accent)
            .scrollContentBackground(.hidden)
            .background(palette.background.ignoresSafeArea())
    }
}

private struct FieldBox: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        let palette = NeutralPalette(scheme: scheme)
        content
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(palette.foreground.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.muted, lineWidth: 1))
    }
}

extension View {
    func neutralSurface() -> some View { modifier(NeutralSurface()) }
    func adaptiveSheet(_ detents: Set<PresentationDetent>) -> some View { modifier(AdaptiveSheet(detents: detents)) }
    func fieldBox() -> some View { modifier(FieldBox()) }
}

extension EnvironmentValues {
    /// True on a regular-width window, such as the iPhone Duo's inner screen. Read from the
    /// window and passed down, because a sheet reports its own, narrower size class.
    @Entry var isWideLayout = false
}

/// On a wide window a bottom sheet at a medium detent is a short strip across a short screen,
/// so it becomes a centred form sheet at full height instead.
private struct AdaptiveSheet: ViewModifier {
    let detents: Set<PresentationDetent>
    @Environment(\.isWideLayout) private var isWide

    @ViewBuilder
    func body(content: Content) -> some View {
        if isWide {
            if #available(iOS 18.0, *) {
                content.presentationSizing(.form).presentationDetents([.large])
            } else {
                content.presentationDetents([.large])
            }
        } else {
            content.presentationDetents(detents)
        }
    }
}

struct AddProfileButton: View {
    var usesGlass = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(AynamaColor.ink)
                .frame(width: 56, height: 56)
                .modifier(AddButtonSurface(usesGlass: usesGlass))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("New profile")
    }
}

private struct AddButtonSurface: ViewModifier {
    let usesGlass: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ViewBuilder
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *), usesGlass, !reduceTransparency {
            content.glassEffect(.regular.tint(AynamaColor.saffron).interactive(), in: Circle())
        } else {
            content.background(AynamaColor.saffron, in: Circle())
        }
        #else
        content.background(AynamaColor.saffron, in: Circle())
        #endif
    }
}

struct ProfileRequiredView: View {
    let title: String
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isWideLayout) private var isWide
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(AynamaFont.displayMD)
            Text("Add a location in Prayers or Settings.")
                .font(AynamaFont.bodyLG)
                .foregroundStyle(NeutralPalette(scheme: scheme).muted)
        }
        .frame(maxWidth: 520, alignment: .leading)
        .padding(isWide ? 48 : 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .neutralSurface()
    }
}
