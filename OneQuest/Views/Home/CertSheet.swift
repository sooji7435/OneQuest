import SwiftUI
import PhotosUI

struct CertSheet: View {
    @EnvironmentObject var questVM: QuestViewModel
    @EnvironmentObject var crewVM:  CrewViewModel
    @EnvironmentObject var authVM:  AuthViewModel
    @Environment(\.dismiss) var dismiss
    var onDone: () -> Void

    @State private var selectedImage: UIImage?
    @State private var note           = ""
    @State private var showSource     = false
    @State private var showPicker     = false
    @State private var showCamera     = false
    @State private var isSubmitting   = false
    @State private var submitError: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // 사진 영역
                Button { showSource = true } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(selectedImage != nil ? Color.clear : Color(hex: "F0EFE9"))
                            .frame(maxWidth: .infinity).frame(height: 220)
                        if let img = selectedImage {
                            Image(uiImage: img).resizable().scaledToFill()
                                .frame(maxWidth: .infinity).frame(height: 220)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        } else {
                            VStack(spacing: 8) {
                                Image(systemName: "camera.fill").font(.system(size: 32)).foregroundColor(.oqSub)
                                Text("사진 추가하기").font(F.med(14)).foregroundColor(.oqSub)
                                Text("카메라 또는 갤러리").font(F.reg(12)).foregroundColor(Color(hex: "C0BFBA"))
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("한 마디 남기기 (선택)").font(F.med(13)).foregroundColor(.oqSub)
                    TextField("오늘 느낀 점 한 줄...", text: $note, axis: .vertical)
                        .font(F.reg(14)).padding(12)
                        .background(Color(hex: "F0EFE9")).cornerRadius(10).lineLimit(3...5)
                }

                if let err = submitError {
                    Text(err).font(F.reg(12)).foregroundColor(.red)
                }

                Spacer()

                Button { Task { await submit() } } label: {
                    HStack {
                        if isSubmitting { ProgressView().tint(.white) }
                        Text(isSubmitting ? "업로드 중..." : "인증 완료! 🎉").font(F.semi(16)).foregroundColor(.white)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(Color.oqGreen).cornerRadius(14)
                }
                .disabled(isSubmitting)
            }
            .padding(20).background(Color.oqBg.ignoresSafeArea())
            .navigationTitle("퀘스트 인증").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }.foregroundColor(.oqSub)
                }
            }
            .confirmationDialog("사진 추가", isPresented: $showSource) {
                Button("카메라로 찍기")   { showCamera = true }
                Button("갤러리에서 선택") { showPicker = true }
                Button("취소", role: .cancel) {}
            }
            .sheet(isPresented: $showPicker) {
                PhotoPicker(selectedImage: $selectedImage, sourceType: .photoLibrary)
            }
            .sheet(isPresented: $showCamera) {
                PhotoPicker(selectedImage: $selectedImage, sourceType: .camera)
            }
        }
    }

    private func submit() async {
        guard selectedImage != nil else {
            submitError = "사진을 선택해야 인증할 수 있어요."
            return
        }
        guard let questId = questVM.todayQuest?.id,
              let userId  = authVM.currentUser?.id else { return }
        isSubmitting = true
        submitError  = nil
        do {
            try await crewVM.submitCertification(
                userId:   userId,
                questId:  questId,
                image:    selectedImage,
                note:     note,
                nickname: authVM.currentUser?.nickname ?? "크루원"
            )
            dismiss()
            onDone()
        } catch {
            submitError  = "인증 실패: \(error.localizedDescription)"
            isSubmitting = false
        }
    }
}

// MARK: - PhotoPicker

struct PhotoPicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    var sourceType: SourceType

    enum SourceType { case photoLibrary, camera }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIViewController {
        switch sourceType {
        case .photoLibrary:
            var config = PHPickerConfiguration()
            config.filter = .images; config.selectionLimit = 1
            let picker = PHPickerViewController(configuration: config)
            picker.delegate = context.coordinator
            return picker
        case .camera:
            let picker = UIImagePickerController()
            picker.sourceType = .camera; picker.allowsEditing = true
            picker.delegate = context.coordinator
            return picker
        }
    }

    func updateUIViewController(_ vc: UIViewController, context: Context) {}

    class Coordinator: NSObject, PHPickerViewControllerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: PhotoPicker
        init(_ p: PhotoPicker) { parent = p }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider,
                  provider.canLoadObject(ofClass: UIImage.self) else { return }
            provider.loadObject(ofClass: UIImage.self) { obj, _ in
                DispatchQueue.main.async { self.parent.selectedImage = obj as? UIImage }
            }
        }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            picker.dismiss(animated: true)
            parent.selectedImage = info[.editedImage] as? UIImage ?? info[.originalImage] as? UIImage
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}
