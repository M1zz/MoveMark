import UIKit
import UniformTypeIdentifiers

/// 화면 없이 이미지를 앱 그룹에 놓고 바로 앱을 연다. 편집은 앱에서 한다.
final class ShareViewController: UIViewController {
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Task { await handOff() }
    }

    private func handOff() async {
        let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? [])
            .flatMap { $0.attachments ?? [] }
        let imageType = UTType.image.identifier

        guard let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(imageType) }),
              let data = await loadData(from: provider, type: imageType),
              SharedInbox.store(data) else {
            extensionContext?.cancelRequest(withError: CocoaError(.fileReadUnknown))
            return
        }

        openApp()
        extensionContext?.completeRequest(returningItems: nil)
    }

    private func loadData(from provider: NSItemProvider, type: String) async -> Data? {
        await withCheckedContinuation { continuation in
            provider.loadDataRepresentation(forTypeIdentifier: type) { data, _ in
                continuation.resume(returning: data)
            }
        }
    }

    /// 확장에서는 UIApplication.shared 를 못 쓰므로 응답 체인에서 찾아 연다.
    /// 못 열어도 이미지는 놓여 있어서, 앱을 직접 열면 편집 화면이 뜬다.
    private func openApp() {
        var responder: UIResponder? = self
        while let current = responder {
            if let application = current as? UIApplication {
                application.open(SharedInbox.openURL, options: [:], completionHandler: nil)
                return
            }
            responder = current.next
        }
    }
}
