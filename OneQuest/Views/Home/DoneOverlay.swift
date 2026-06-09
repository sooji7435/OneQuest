//
//  DoneOverlay.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct DoneOverlay: View {
    @Binding var isShowing: Bool
    @State private var sc: CGFloat = 0.7
    @State private var op: Double  = 0
    var body: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 16) {
                Text("🎉").font(.system(size: 68))
                Text("퀘스트 완료!").font(F.bold(26)).foregroundColor(.white)
                Text("오늘도 잘 했어요 👏").font(F.reg(15)).foregroundColor(.white.opacity(0.8))
            }
            .scaleEffect(sc).opacity(op)
            .onAppear {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) { sc = 1; op = 1 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { isShowing = false }
            }
        }
    }
}

#Preview {
    DoneOverlay(isShowing: .constant(true))
}
