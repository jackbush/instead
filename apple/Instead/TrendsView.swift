import Charts
import SwiftUI
import UniformTypeIdentifiers

/// Asks before anything is recorded, the first time Trends is opened and again
/// once it's been stopped.
struct TurnOnTrendsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Interstitial(
            title: "Turn on patterns",
            intro: "Instead is completely private, but you can opt in to tracking your own data. It’ll be stored in your iCloud, you’re in control of it, and we’ll never see it."
        ) {
            Button {
                model.trends.turnOn()
                model.path = [.trends]
                dismiss()
            } label: {
                IconLabel("Turn on patterns", .check)
            }
            .buttonStyle(CutOutButtonStyle())
        }
    }
}

/// When Instead gets in the way and when it's waved through, and what the user
/// can do with that data.
struct TrendsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 27) {
                PageTitle("Patterns")

                VStack(alignment: .leading, spacing: 40) {
                    if let stats = model.trends.stats {
                        VStack(spacing: 16) {
                            DiversionsCard(diversions: stats.diversions)
                            AveragesCard(stats: stats)
                            HistoryCard(stats: stats)
                        }
                    }
                    ManageData()
                }
            }
            .foregroundStyle(palette.ink)
            .column(top: 16)
        }
        // The default style can draw a line under the bar.
        .scrollEdgeEffectStyle(.soft, for: .top)
    }
}

// MARK: Diversions

private struct DiversionsCard: View {
    let diversions: TrendStats.Diversions

    var body: some View {
        card {
            sectionHeading("Diversions")
            VStack(alignment: .leading, spacing: 8) {
                Text(diversions.total, format: .number)
                    .displayText(120)
                    .tracking(-2.4)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    // Digits don't use the room Gloock leaves for tails and accents.
                    .padding(.vertical, -20)
                    .contentTransition(.numericText(value: Double(diversions.total)))
                    .animation(.default, value: diversions.total)
                if let summary { Text(summary).font(Brand.text(17)) }
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// Nothing until the first interruption.
    private var summary: String? {
        guard diversions.average != nil else { return nil }
        guard let lastWeek = diversions.lastWeek else { return "No impulses in the last 7 days" }
        return "\(percent(lastWeek)) success in the last 7 days"
    }
}

private func percent(_ share: Double) -> String { share.formatted(.percent.precision(.fractionLength(0))) }

// MARK: Charts

private struct AveragesCard: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let stats: TrendStats
    @State private var average = TrendStats.Average.daily

    var body: some View {
        ChartCard(title: "Averages") {
            SegmentedBar(options: [(.daily, "Daily"), (.weekly, "Weekly")], selection: $average)
            let success = stats.diversions.average
            switch average {
            case .daily: TrendChart(empty: stats.events.isEmpty, slots: stats.averages(average), averageLines: success != nil, labelEvery: 6, format: .dateTime.hour())
            case .weekly: TrendChart(empty: stats.events.isEmpty, slots: stats.averages(average), averageLines: success != nil, labelEvery: 1, format: .weekday(at: textSize), spoken: .dateTime.weekday(.wide))
            }
            if let success {
                Text("\(percent(success)) diverted on average")
                    .font(Brand.text(17))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel("\(percent(success)) average successful diversions")
            }
        }
    }
}

private struct HistoryCard: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let stats: TrendStats
    @State private var range = TrendStats.Range.week

    var body: some View {
        ChartCard(title: "History") {
            SegmentedBar(options: [(.week, "Week"), (.month, "Month"), (.all, "All")], selection: $range)
            let slots = stats.history(range)
            // Half as many dates when the text is about twice as big.
            let spread = textSize.isAccessibilitySize ? 2 : 1
            switch range {
            case .week: TrendChart(empty: stats.events.isEmpty, slots: slots, labelEvery: 1, format: .weekday(at: textSize), spoken: .dateTime.weekday(.wide))
            case .month: TrendChart(empty: stats.events.isEmpty, slots: slots, labelEvery: 7 * spread, format: .dateTime.day().month(.abbreviated))
            case .all:
                let byMonth = stats.unit(of: .all) == .month
                TrendChart(empty: stats.events.isEmpty, slots: slots, labelsEndAtLatest: true, labelEvery: max(1, (slots.count + 3) / 4) * spread, format: byMonth ? .dateTime.month(.abbreviated).year(.twoDigits) : .dateTime.day().month(.abbreviated), spoken: .dateTime.day().month().year())
            }
        }
    }
}

private extension Date.FormatStyle {
    /// Mon, or M when the text is too big for seven of those in a row.
    static func weekday(at textSize: DynamicTypeSize) -> Self {
        .dateTime.weekday(textSize.isAccessibilitySize ? .narrow : .abbreviated)
    }
}

private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
    VStack(alignment: .leading, spacing: 14, content: content)
        .padding(20)
        .glassEffect(.regular, in: .rect(cornerRadius: 28))
}

/// The key goes across from the title, or under it when they don't both fit on
/// one line.
private struct ChartCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        card {
            ViewThatFits(in: .horizontal) {
                sectionHeading(title, accessory: ChartKey())
                VStack(alignment: .leading, spacing: 14) {
                    sectionHeading(title)
                    ChartKey()
                }
            }
            content
        }
    }
}

/// VoiceOver hears the names with each number instead.
private struct ChartKey: View {
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 16) {
            key("Impulses", palette.ink.opacity(0.3))
            key("Visits", palette.ink)
        }
        .font(Brand.text(15))
        .accessibilityHidden(true)
    }

    private func key(_ name: String, _ colour: Color) -> some View {
        HStack(spacing: 7) {
            RoundedRectangle(cornerRadius: 3).fill(colour).frame(width: 12, height: 12)
            Text(name).lineLimit(1).minimumScaleFactor(0.5)
        }
    }
}

/// Interruptions in light ink with the allowed ones over them in full ink.
/// Slots without data are left empty.
private struct TrendChart: View {
    @Environment(\.palette) private var palette
    /// Nothing has happened since it was turned on, as opposed to nothing in
    /// these slots.
    let empty: Bool
    let slots: [TrendStats.Slot]
    /// Dotted lines at the average of each kind of bar.
    var averageLines = false
    /// Labels count on from the first slot, or back from the latest.
    var labelsEndAtLatest = false
    let labelEvery: Int
    let format: Date.FormatStyle
    /// For VoiceOver, where it has to say more than the label does.
    var spoken: Date.FormatStyle?
    /// Room for the labels, which are drawn below the chart.
    @ScaledMetric private var labelHeight: CGFloat = 24

    var body: some View {
        Chart {
            ForEach(slots.indices, id: \.self) { i in
                if let value = slots[i].interruptions { bar(i, value, "Impulses", palette.ink.opacity(0.3)) }
            }
            ForEach(slots.indices, id: \.self) { i in
                if let value = slots[i].allows { bar(i, value, "Visits", palette.ink) }
            }
            if averageLines, let impulses = mean(\.interruptions), let visits = mean(\.allows) {
                averageLine(impulses, "Impulses", palette.ink.opacity(0.3))
                // Impulses are see-through, so their dots build up over their
                // bars. Visits are solid, so theirs need a shade of their own,
                // and more of it in light, where ink is nearly black.
                averageLine(visits, "Visits", palette.ink.mix(with: palette.plain, by: palette.dark ? 0.1 : 0.25))
            }
            // An axis label only ever starts at its point. This sits
            // under the middle of it.
            ForEach(labelled, id: \.self) { i in
                PointMark(x: .value("Time", i), y: .value("None", 0))
                    .opacity(0)
                    .annotation(position: .bottom, spacing: 4, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        Text(name(slots[i], as: format)).font(Brand.text(13)).fixedSize()
                    }
            }
        }
        .chartXScale(domain: -0.5...(Double(slots.count) - 0.5))
        .chartYScale(domain: 0...top)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(values: Array(stride(from: 0, through: top, by: step))) {
                AxisGridLine().foregroundStyle(palette.ink.opacity(0.2))
                if !empty {
                    AxisValueLabel(format: FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0))).font(Brand.text(13)).foregroundStyle(palette.ink)
                }
            }
        }
        .frame(height: 180)
        .overlay {
            if empty { Text("No data yet").font(Brand.text(17)).opacity(0.6) }
        }
        .padding(.bottom, labelHeight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Chart")
        .accessibilityValue(empty ? "No data yet" : slots.filter { $0.interruptions != nil }.map(described).formatted())
    }

    /// The average of the bars there are.
    private func mean(_ value: KeyPath<TrendStats.Slot, Double?>) -> Double? {
        let values = slots.compactMap { $0[keyPath: value] }
        return values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }

    private func averageLine(_ value: Double, _ name: String, _ colour: Color) -> some ChartContent {
        RuleMark(y: .value(name, value))
            .foregroundStyle(colour)
            // A dash of next to nothing with round ends is a dot.
            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, dash: [0.01, 5]))
    }

    /// From nought rather than stacked: the allowed ones are some of the
    /// interruptions.
    private func bar(_ i: Int, _ value: Double, _ name: String, _ colour: Color) -> some ChartContent {
        RectangleMark(xStart: .value("Time", Double(i) - 0.35), xEnd: .value("Time", Double(i) + 0.35), yStart: .value(name, 0), yEnd: .value(name, value))
            .foregroundStyle(colour)
            .cornerRadius(2)
    }

    private var labelled: [Int] {
        labelsEndAtLatest ? Array(stride(from: slots.count - 1, through: 0, by: -labelEvery)) : Array(stride(from: 0, to: slots.count, by: labelEvery))
    }

    /// The slots' times are in UTC, whatever the device's time zone.
    private func name(_ slot: TrendStats.Slot, as format: Date.FormatStyle) -> String {
        var format = format
        format.timeZone = .gmt
        return slot.start.formatted(format)
    }

    private func described(_ slot: TrendStats.Slot) -> String {
        "\(name(slot, as: spoken ?? format)): impulses \(rounded(slot.interruptions)), visits \(rounded(slot.allows))"
    }

    private func rounded(_ value: Double?) -> String { (value ?? 0).formatted(.number.precision(.fractionLength(0...1))) }

    /// At least one, so an empty chart still has an axis.
    private var top: Double { max(1, slots.compactMap(\.interruptions).max() ?? 0, slots.compactMap(\.allows).max() ?? 0) }

    /// The smallest of 1, 2, 5, 10, 20, 50 and so on that needs four grid
    /// lines or fewer above nought. You can't be interrupted half a time.
    private var step: Double {
        var step = 1.0, next = [2, 2.5, 2]
        while top / step > 4 {
            step *= next[0]
            next.append(next.removeFirst())
        }
        return step
    }
}

// MARK: Manage data

private struct ManageData: View {
    @Environment(AppModel.self) private var model
    @State private var explaining = false
    @State private var stopping = false
    @State private var resetting = false
    #if os(macOS)
    @State private var saving = false
    #endif

    var body: some View {
        section("Manage data", help: "You’re in control of this data. It’s all stored in your iCloud, and we never see it.", accessory: InfoButton(label: "How your data works") { explaining = true }) {
            VStack(spacing: 12) {
                // Side by side, or one above the other when the text is too big.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) { exportAndReset }
                    VStack(spacing: 12) { exportAndReset }
                }
                Button { stopping = true } label: { IconLabel("Turn off patterns", .prohibit) }
            }
            .buttonStyle(GlassPillButtonStyle())
        }
        .sheet(isPresented: $explaining) { TrendsInfo() }
        .alert("Turn off patterns?", isPresented: $stopping) {
            Button("Turn off and delete", role: .destructive) { model.trends.stop() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes all your data, on every device. It can’t be undone.")
        }
        .alert("Reset all data?", isPresented: $resetting) {
            Button("Reset", role: .destructive) { model.trends.reset() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes all your data, on every device, and starts again from now. It can’t be undone.")
        }
    }

    @ViewBuilder private var exportAndReset: some View {
        export
        Button { resetting = true } label: { label("Reset", .arrowCounterClockwise) }
    }

    /// The share sheet has nowhere to save a file to on the Mac.
    @ViewBuilder private var export: some View {
        let file = TrendFile(events: model.trends.events)
        #if os(macOS)
        Button { saving = true } label: { label("Export", .export) }
            .fileExporter(isPresented: $saving, item: file, contentTypes: [.commaSeparatedText], defaultFilename: TrendFile.name) { _ in }
        #else
        ShareLink(item: file, preview: SharePreview(TrendFile.name)) { label("Export", .export) }
        #endif
    }

    private func label(_ title: LocalizedStringKey, _ icon: ImageResource) -> some View {
        HStack(spacing: 8) {
            Text(title)
            Icon(icon)
        }
    }
}

nonisolated private struct TrendFile: Transferable {
    /// The device's own date, as YY-MM-DD.
    static var name: String {
        let date = Date.VerbatimFormatStyle(format: "\(year: .twoDigits)-\(month: .twoDigits)-\(day: .twoDigits)", timeZone: .current, calendar: Calendar(identifier: .gregorian))
        return "Instead patterns \(Date.now.formatted(date)).csv"
    }

    let events: [TrendEvent]

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { TrendCSV.data($0.events) }
            .suggestedFileName { _ in name }
    }
}

private struct TrendsInfo: View {
    var body: some View {
        InfoSheet(title: "Your data") {
            section("What’s saved") {
                BulletList([
                    "The site or app, and when you tried to open it",
                    "Whether you went there anyway",
                    "Which kind of device you were on",
                ])
                Text("It never saves which page you were going to.")
            }
            section("What’s counted") {
                BulletList([
                    "Sites in Safari",
                    "Apps you’ve blocked on iPhone and iPad",
                    "Every device that’s signed in to your iCloud and has Instead",
                ])
            }
            section("What isn’t") {
                BulletList([
                    "Instead in Chrome, Firefox or any other browser",
                    "Private windows in Safari",
                    "Anything from before you turned on patterns",
                ])
            }
            section("Where it’s kept") {
                Text("On your devices and in your own iCloud, where we can’t see it. If you’re not signed in to iCloud, it stays on this device.")
                Text("Each device sends its data when you open Instead on it, so the others can be a bit behind.")
            }
        }
        .font(Brand.text(17))
    }
}
