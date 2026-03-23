import SwiftUI

struct BodyWeightContextCard: View {
    let summary: BodyMetricAnalyzer.Summary

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(accentColor.opacity(0.14))
                        .frame(width: 42, height: 42)

                    Image(systemName: "scalemass.fill")
                        .foregroundStyle(accentColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "body.weight.summary.title", defaultValue: "Gewichts-Kontext"))
                        .font(.headline)

                    Text(summary.latestMetric.source.localizedName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }

            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(summary.latestWeight, format: .number.precision(.fractionLength(1)))
                    .font(.system(size: 28, weight: .bold, design: .rounded))

                Text(String(localized: "body.weight.log.unit", defaultValue: "kg"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                if let deltaText {
                    Text(deltaText)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(accentColor.opacity(0.1), in: Capsule())
                }
            }

            Text(contextMessage)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(accentColor.opacity(0.12), lineWidth: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    private var accentColor: Color {
        switch summary.retentionContext {
        case .likelyLutealRetention, .possibleLutealRetention:
            return CyclePhase.luteal.accentColor
        case .possiblePeriodFluctuation:
            return CyclePhase.menstruation.accentColor
        case .neutral:
            return summary.latestMetric.phase?.accentColor ?? .blue
        }
    }

    private var deltaText: String? {
        guard let deltaKg = summary.deltaKg else {
            return nil
        }

        return String(
            format: String(
                localized: "body.weight.summary.deltaFormat",
                defaultValue: "%+.1f kg in %lld Tagen"
            ),
            locale: .current,
            deltaKg,
            summary.windowDays
        )
    }

    private var contextMessage: String {
        switch summary.retentionContext {
        case .likelyLutealRetention:
            return String(
                localized: "body.weight.context.retention.luteal",
                defaultValue: "Die aktuelle Kombination aus Lutealphase und Völlegefühl passt oft eher zu Wassereinlagerung als zu echter Gewichtszunahme."
            )
        case .possibleLutealRetention:
            return String(
                localized: "body.weight.context.retention.possibleLuteal",
                defaultValue: "Die aktuelle Schwankung kann in der Lutealphase mit Wasser zusammenhängen. Beobachte lieber den Verlauf als einen Einzelwert."
            )
        case .possiblePeriodFluctuation:
            return String(
                localized: "body.weight.context.retention.period",
                defaultValue: "Rund um die Periode sind Gewichtsschwankungen nicht ungewöhnlich. Etwas Kontext nimmt oft Druck aus dem Einzelwert."
            )
        case .neutral:
            return String(
                localized: "body.weight.context.retention.neutral",
                defaultValue: "Der letzte Wert ist als Kontext hilfreich, aber wichtiger bleibt der Trend über mehrere Tage."
            )
        }
    }

    private var accessibilityLabel: String {
        let latestValue = String(
            format: "%@ %@",
            summary.latestWeight.formatted(.number.precision(.fractionLength(1))),
            String(localized: "body.weight.log.unit", defaultValue: "kg")
        )

        if let deltaText {
            return [
                String(localized: "body.weight.summary.title", defaultValue: "Gewichts-Kontext"),
                latestValue,
                summary.latestMetric.source.localizedName,
                deltaText,
                contextMessage
            ].joined(separator: ", ")
        }

        return [
            String(localized: "body.weight.summary.title", defaultValue: "Gewichts-Kontext"),
            latestValue,
            summary.latestMetric.source.localizedName,
            contextMessage
        ].joined(separator: ", ")
    }
}
