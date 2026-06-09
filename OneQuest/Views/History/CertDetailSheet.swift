import SwiftUI

struct CertDetailSheet: View {
    let cert: OQCertification

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                if let urlStr = cert.imageUrl, let url = URL(string: urlStr) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let img):
                            img.resizable().scaledToFit().frame(maxWidth: .infinity)
                        default:
                            Color.oqGreenLight.frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(cert.date)
                        .font(F.reg(13)).foregroundColor(.oqSub)
                    if let note = cert.note, !note.isEmpty {
                        Text(note)
                            .font(F.reg(15)).foregroundColor(.oqText)
                    }
                }
                .padding(16)
            }
        }
        .background(Color.oqBg.ignoresSafeArea())
        .presentationDetents([.medium, .large])
    }
}
