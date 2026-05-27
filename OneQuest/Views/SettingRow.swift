import SwiftUI

struct SettingRow: View {
    let icon: String; let label: String
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 16)).foregroundColor(.oqGreen).frame(width: 26)
            Text(label).font(F.reg(14)).foregroundColor(.oqText)
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(Color(hex: "C8C6C0"))
        }
        .padding(.horizontal, 16).padding(.vertical, 15)
    }
}

#Preview {
    SettingRow(icon: "bell", label: "알림 설정")
}
