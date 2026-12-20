import SwiftUI
import PhotosUI

struct HomeView: View {
    private enum Route: Identifiable {
        case camera
        case editor(UIImage)

        var id: String {
            switch self {
            case .camera: "camera"
            case .editor(let image): "editor-\(ObjectIdentifier(image).hashValue)"
            }
        }
    }

    @State private var route: Route?
    @State private var pickerItem: PhotosPickerItem?
    @State private var isLoading = false
    @Environment(\.scenePhase) private var scenePhase

    private func openSharedImage() {
        if let data = SharedInbox.take(), let image = UIImage(data: data) { route = .editor(image) }
    }

    private var cameraAvailable: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 28) {
                Spacer()

                VStack(spacing: 14) {
                    Image(systemName: "arrow.triangle.turn.up.right.circle.fill")
                        .font(.system(size: 72))
                        .foregroundStyle(Color.accentColor)
                    Text("찍고, 그어서, 보내세요")
                        .font(.title.bold())
                    Text("물건에서 놓을 자리까지 한 번 그으면\n'이걸 여기로' 지시가 완성돼요.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                Spacer()

                VStack(spacing: 12) {
                    if cameraAvailable {
                        Button {
                            route = .camera
                        } label: {
                            Label("사진 찍기", systemImage: "camera.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                    }

                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label("앨범에서 고르기", systemImage: "photo.on.rectangle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    Button {
                        if let image = UIPasteboard.general.image { route = .editor(image) }
                    } label: {
                        Label("복사한 이미지 붙여넣기", systemImage: "doc.on.clipboard")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .overlay {
                if isLoading { ProgressView().controlSize(.large) }
            }
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            isLoading = true
            Task {
                let data = try? await item.loadTransferable(type: Data.self)
                await MainActor.run {
                    isLoading = false
                    pickerItem = nil
                    if let data, let image = UIImage(data: data) { route = .editor(image) }
                }
            }
        }
        // 공유하기로 들어온 이미지: 앱이 열리거나 앞으로 나올 때 꺼내 바로 편집으로 간다.
        .onOpenURL { _ in openSharedImage() }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { openSharedImage() }
        }
        .fullScreenCover(item: $route) { route in
            switch route {
            case .camera:
                CameraPicker { image in
                    self.route = image.map { .editor($0) }
                }
                .ignoresSafeArea()
            case .editor(let image):
                EditorView(image: image)
            }
        }
    }
}
