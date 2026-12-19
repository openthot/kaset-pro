import SwiftUI

struct CassetteIcon: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: self.size * 0.2237, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.984, green: 0.361, blue: 0.455),
                            Color(red: 0.980, green: 0.137, blue: 0.231),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            Image(systemName: "music.note")
                .font(.system(size: self.size * 0.52, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: self.size, height: self.size)
    }
}
