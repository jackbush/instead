import SwiftUI

/// A sheet that explains access Instead needs before asking for it: what to
/// allow and why, each ticked once it's done, the buttons to do it with, and
/// the privacy policy at the bottom.
struct Interstitial<Actions: View>: View {
    struct Step {
        let done: Bool
        let text: LocalizedStringKey
    }

    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    let title: LocalizedStringKey
    let intro: LocalizedStringKey
    let steps: [Step]
    @ViewBuilder let actions: Actions

    var body: some View {
        NavigationStack {
            page
                .background { GradientBackground() }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
        }
        // As InfoSheet: the background is light whatever the device's appearance.
        .preferredColorScheme(.light)
        #if os(macOS)
        .frame(width: 440, height: 600)
        #endif
    }

    private var page: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(title)
                            .font(Brand.display(56))
                            .accessibilityAddTraits(.isHeader)
                        Text(intro)
                            .font(Brand.text(19))
                    }
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(steps.indices, id: \.self) { row(steps[$0]) }
                    }
                    .font(Brand.text(19))
                    VStack(spacing: 12) { actions }
                }
                .column(top: 24)
            }
            // Outside the scrolling text, so it stays at the bottom.
            Link(destination: AppModel.website.appending(path: "privacy.html")) {
                HStack(spacing: 8) {
                    Text("Read the privacy policy")
                    Image(systemName: "arrow.up.right")
                }
                .font(Brand.text(17, .semibold, relativeTo: .headline))
                .padding(.vertical, 13)
            }
            .buttonStyle(.plain)
            .padding(.bottom, Brand.columnSide)
        }
        .foregroundStyle(palette.ink)
    }

    private func row(_ step: Step) -> some View {
        Label {
            Text(step.text)
        } icon: {
            Image(systemName: step.done ? "checkmark.circle.fill" : "circle")
        }
        .accessibilityValue(step.done ? "Done" : "Not done")
    }
}
