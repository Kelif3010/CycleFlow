import SwiftUI

struct MetricBar: View {
    let title: String
    let value: Int
    let accentColor: Color

    @State private var animatedValue = 0.0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text("\(value)%")
                    .font(.headline.weight(.bold))
            }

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
        }
        .onAppear {
            withAnimation(.spring(duration: 0.9, bounce: 0.3)) {
                animatedValue = Double(value) / 100.0
            }
        }
    }
}
