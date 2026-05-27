import SwiftUI

// MARK: - Colors

extension Color {
    init(hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var n: UInt64 = 0
        Scanner(string: h).scanHexInt64(&n)
        self.init(
            red:   Double((n >> 16) & 0xFF) / 255,
            green: Double((n >> 8)  & 0xFF) / 255,
            blue:  Double(n         & 0xFF) / 255
        )
    }

    static let oqBg         = Color(hex: "F5F3EE")   // 크림 배경
    static let oqCard       = Color.white
    static let oqGreen      = Color(hex: "5BBB6A")   // 메인 그린
    static let oqGreenLight = Color(hex: "E4F4E7")   // 연한 그린
    static let oqYellow     = Color(hex: "FDF5C0")   // 퀘스트 카드 배경
    static let oqMint       = Color(hex: "D8F0E8")   // 크루 카드 헤더
    static let oqText       = Color(hex: "1C1C1C")   // 본문
    static let oqSub        = Color(hex: "9A9A9A")   // 서브 텍스트
    static let oqHair       = Color(hex: "E4E2DC")   // 구분선
}

// MARK: - Fonts

enum F {
    static func logo(_ s: CGFloat) -> Font { .custom("Georgia", size: s) }
    static func bold(_ s: CGFloat) -> Font { .system(size: s, weight: .bold) }
    static func semi(_ s: CGFloat) -> Font { .system(size: s, weight: .semibold) }
    static func med(_ s: CGFloat)  -> Font { .system(size: s, weight: .medium) }
    static func reg(_ s: CGFloat)  -> Font { .system(size: s) }
}

// MARK: - Card

struct Card<C: View>: View {
    let content: C
    init(@ViewBuilder _ content: () -> C) { self.content = content() }
    var body: some View {
        content
            .background(Color.oqCard)
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Avatar

struct Avatar: View {
    let name: String
    let color: Color
    let size: CGFloat
    var done: Bool = false

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.2))
                .frame(width: size, height: size)
            Text(String(name.prefix(1)))
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundColor(color)
            if done {
                Circle()
                    .fill(Color.oqGreen)
                    .frame(width: size * 0.35, height: size * 0.35)
                    .overlay(
                        Image(systemName: "checkmark")
                            .font(.system(size: size * 0.17, weight: .bold))
                            .foregroundColor(.white)
                    )
                    .offset(x: size * 0.28, y: size * 0.28)
            }
        }
    }
}

// MARK: - Mascot

struct Mascot: View {
    var size: CGFloat = 72
    @State private var up = false

    var body: some View {
        ZStack {
            // 몸통
            RoundedRectangle(cornerRadius: size * 0.30)
                .fill(Color.oqGreen)
                .frame(width: size * 0.68, height: size * 0.76)
            // 배
            Ellipse()
                .fill(Color(hex: "8FD49A"))
                .frame(width: size * 0.38, height: size * 0.35)
                .offset(y: size * 0.14)
            // 눈 흰자
            Circle().fill(Color.white)
                .frame(width: size * 0.16, height: size * 0.16)
                .offset(x: -size * 0.13, y: -size * 0.11)
            Circle().fill(Color.white)
                .frame(width: size * 0.16, height: size * 0.16)
                .offset(x:  size * 0.13, y: -size * 0.11)
            // 눈동자
            Circle().fill(Color(hex: "1C1C1C"))
                .frame(width: size * 0.08, height: size * 0.08)
                .offset(x: -size * 0.11, y: -size * 0.10)
            Circle().fill(Color(hex: "1C1C1C"))
                .frame(width: size * 0.08, height: size * 0.08)
                .offset(x:  size * 0.15, y: -size * 0.10)
            // 입
            Path { p in
                p.move(to: CGPoint(x: -size * 0.09, y: size * 0.04))
                p.addQuadCurve(
                    to:      CGPoint(x:  size * 0.09, y: size * 0.04),
                    control: CGPoint(x:  0,            y: size * 0.12)
                )
            }
            .stroke(Color.white, style: StrokeStyle(lineWidth: size * 0.025, lineCap: .round))
            // 팔
            RoundedRectangle(cornerRadius: 3).fill(Color.oqGreen)
                .frame(width: size * 0.13, height: size * 0.28)
                .rotationEffect(.degrees(18))
                .offset(x: -size * 0.38, y: size * 0.10)
            RoundedRectangle(cornerRadius: 3).fill(Color.oqGreen)
                .frame(width: size * 0.13, height: size * 0.28)
                .rotationEffect(.degrees(-18))
                .offset(x:  size * 0.38, y: size * 0.10)
        }
        .offset(y: up ? -5 : 0)
        .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: up)
        .onAppear { up = true }
    }
}

// MARK: - Rounded Corner Helper

extension View {
    func roundedCorners(_ r: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCornerShape(radius: r, corners: corners))
    }
}

struct RoundedCornerShape: Shape {
    var radius: CGFloat
    var corners: UIRectCorner
    func path(in rect: CGRect) -> Path {
        Path(UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        ).cgPath)
    }
}
