import SwiftUI
import Lottie

// MARK: - Debug Logging

func dlog(_ message: @autoclosure () -> String) {
    #if DEBUG
    print(message())
    #endif
}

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
    static func logo(_ s: CGFloat) -> Font { .custom("Boogaloo", size: s) }
    static func bold(_ s: CGFloat) -> Font { .system(size: s, weight: .bold) }
    static func semi(_ s: CGFloat) -> Font { .system(size: s, weight: .semibold) }
    static func med(_ s: CGFloat)  -> Font { .system(size: s, weight: .medium) }
    static func reg(_ s: CGFloat)  -> Font { .system(size: s) }
    static func logoLight(_ s: CGFloat) -> Font { .system(size: s, weight: .light, design: .rounded) }
    static func logoBlack(_ s: CGFloat) -> Font { .system(size: s, weight: .black, design: .rounded) }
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

    var body: some View {
        LottieView(animation: .named("Mascot"))
            .playing(loopMode: .loop)
            .frame(width: 120, height: 120)
        
    }
}

struct Cat: View {
    var size: CGFloat = 72

    var body: some View {
        LottieView(animation: .named("Cat"))
            .playing(loopMode: .loop)
            .frame(width: 120, height: 120)
        
    }
}

struct Rabbit: View {
    var size: CGFloat = 72

    var body: some View {
        LottieView(animation: .named("Rabbit"))
            .playing(loopMode: .loop)
            .frame(width: 120, height: 120)
        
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
