import SwiftUI
import PhotosUI

struct EditProfileSheet: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var nickname: String = ""
    @State private var profileImageUrl: String? = nil
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 28) {

                // 프로필 사진
                PhotosPicker(selection: $selectedItem, matching: .images) {
                    ZStack(alignment: .bottomTrailing) {
                        if let selectedImage {
                            Image(uiImage: selectedImage)
                                .resizable().scaledToFill()
                                .frame(width: 90, height: 90)
                                .clipShape(Circle())
                        } else if let url = profileImageUrl {
                            AsyncImage(url: URL(string: url)) { img in
                                img.resizable().scaledToFill()
                            } placeholder: {
                                Avatar(name: nickname, color: .oqGreen, size: 90)
                            }
                            .frame(width: 90, height: 90).clipShape(Circle())
                        } else {
                            Avatar(name: nickname, color: .oqGreen, size: 90)
                        }
                        Image(systemName: "camera.fill")
                            .font(.system(size: 13))
                            .foregroundColor(.white)
                            .padding(6)
                            .background(Color.oqGreen)
                            .clipShape(Circle())
                    }
                }
                .onChange(of: selectedItem) { _, item in
                    Task {
                        if let data = try? await item?.loadTransferable(type: Data.self),
                           let uiImage = UIImage(data: data) {
                            selectedImage = uiImage
                        }
                    }
                }

                // 닉네임
                VStack(alignment: .leading, spacing: 8) {
                    Text("닉네임").font(F.semi(13)).foregroundColor(.oqSub)
                    TextField("닉네임을 입력해주세요", text: $nickname)
                        .font(F.reg(16))
                        .padding(14)
                        .background(Color.oqHair)
                        .cornerRadius(12)
                }

                if let errorMessage {
                    Text(errorMessage).font(F.reg(12)).foregroundColor(.red)
                }

                Spacer()

                Button {
                    Task { await save() }
                } label: {
                    Group {
                        if isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Text("저장하기").font(F.semi(16)).foregroundColor(.white)
                        }
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(nickname.trimmingCharacters(in: .whitespaces).isEmpty ? Color.gray : Color.oqGreen)
                    .cornerRadius(14)
                }
                .disabled(nickname.trimmingCharacters(in: .whitespaces).isEmpty || isLoading)
            }
            .padding(24)
            .background(Color.oqBg.ignoresSafeArea())
            .navigationTitle("프로필 편집")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                        .foregroundColor(.oqSub)
                }
            }
        }
        .onAppear {
            nickname = authVM.currentUser?.nickname ?? ""
            profileImageUrl = authVM.currentUser?.profileImage
        }
    }

    private func save() async {
        let trimmed = nickname.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        do {
            try await authVM.updateProfile(nickname: trimmed, image: selectedImage)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
