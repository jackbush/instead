import SwiftUI

/// A sheet that explains access Instead needs before asking for it: why, any
/// steps to follow, each ticked once it's done, and at the bottom the buttons
/// to do it with and the privacy policy.
struct Interstitial<Actions: View>: View {
    struct Step {
        let done: Bool
        let text: LocalizedStringKey
    }

    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    let title: LocalizedStringKey
    let intro: LocalizedStringKey
    var steps: [Step] = []
    @ViewBuilder let actions: Actions

    var body: some View {
        NavigationStack {
            page
                .background { GradientBackground() }
                .sheetBar(dismiss: dismiss)
        }
        #if os(macOS)
        .frame(width: Brand.sheetSize.width, height: Brand.sheetSize.height)
        #endif
    }

    private var page: some View {
        // The buttons sit at the bottom of the sheet, or after the text when
        // it's too big for both to fit.
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 28) {
                        VStack(alignment: .leading, spacing: 12) {
                            PageTitle(title)
                            Text(intro)
                        }
                        VStack(alignment: .leading, spacing: 14) {
                            ForEach(steps.indices, id: \.self) { row(steps[$0]) }
                        }
                    }
                    .font(Brand.text(19))
                    // Scrolls rather than cutting lines short to fit.
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 28)
                    VStack(spacing: 12) {
                        actions
                        privacyPolicy
                    }
                    .frame(maxWidth: .infinity)
                }
                .frame(maxWidth: Brand.columnWidth, alignment: .leading)
                .padding(.horizontal, Brand.columnSide)
                .padding(.top, 24)
                .padding(.bottom, Brand.columnSide)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .foregroundStyle(palette.ink)
    }

    private var privacyPolicy: some View {
        Link(destination: AppModel.website.appending(path: "privacy.html")) {
            HStack(spacing: 8) {
                Text("Read the privacy policy")
                Icon(.arrowUpRight)
            }
            .font(Brand.text(17, .semibold, relativeTo: .headline))
            .padding(.vertical, 13)
        }
        .buttonStyle(.plain)
    }

    private func row(_ step: Step) -> some View {
        Label {
            Text(step.text)
        } icon: {
            Icon(step.done ? .checkCircle : .circle, size: 24)
        }
        .accessibilityValue(step.done ? "Done" : "Not done")
    }
}
