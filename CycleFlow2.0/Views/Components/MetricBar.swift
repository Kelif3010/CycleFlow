import SwiftUI

struct MetricBar: View {
    let title: String
    let value: Int
    let accentColor: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animatedValue = 0.0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.medium))

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [accentColor, accentColor.opacity(0.45)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * animatedValue)
                }
            }
            .frame(height: 14)
            .accessibilityValue("\(value) %")
        }
        .accessibilityLabel(title)
        .onAppear {
            let target = Double(value) / 100.0
            if reduceMotion {
                animatedValue = target
            } else {
                withAnimation(.spring(duration: 0.9, bounce: 0.3)) {
                    animatedValue = target
                }
            }
        }
    }
}
