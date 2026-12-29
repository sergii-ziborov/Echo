import SwiftUI

/// A shared watch band above the town. Keep the right side free for the
/// system clock, even with 24-hour time on a small face.
struct RemoteHUD: View {
    static let height: CGFloat = 38
    let count: Int
    let total: Int
    let second: Int?
    let pause: () -> Void

    var body: some View {
        HStack(spacing: 3) {
            Button(action: pause) {
                Image(systemName: "pause.fill")
                    .frame(width: 26, height: 27)
                    .background(WatchPlaque(accent: true, radius: 15))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Winter.text("pause"))
            HStack(spacing: 2) {
                Winter.image("parcel").resizable().scaledToFit().frame(width: 14, height: 14)
                Text(verbatim: "\(count)/\(total)")
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Winter.text("deliveries"))
            .accessibilityValue("\(count)/\(total)")
            .foregroundStyle(Winter.gold)
            if let second, (0...50).contains(second) {
                Image(systemName: "\(second).circle")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(second <= 2 ? .orange : .white)
                    .accessibilityLabel(Winter.text("nextCopy"))
                    .accessibilityValue(String(second))
            }
            Spacer()
        }
        .font(.system(size: 11, weight: .bold, design: .rounded))
        .padding(.leading, 11)
        .frame(height: Self.height)
    }
}

struct WristHint: View {
    let city: City
    var body: some View {
        VStack(spacing: 2) {
            Text(Winter.city(city)).font(.system(.headline, design: .serif, weight: .bold))
                .foregroundStyle(Winter.gold)
            Text(Winter.text("drag")).font(.caption2).foregroundStyle(Winter.cream)
        }
        .lineLimit(1).minimumScaleFactor(0.8)
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(Winter.sky.opacity(0.9), in: RoundedRectangle(cornerRadius: 14))
        .allowsHitTesting(false)
    }
}
