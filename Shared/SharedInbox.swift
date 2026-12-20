import Foundation

/// 공유 확장이 받은 이미지를 앱으로 넘기는 자리. 앱 그룹 폴더의 파일 하나를 쓴다.
enum SharedInbox {
    static let groupID = "group.com.leeo.movemark"
    static let openURL = URL(string: "movemark://shared")!

    private static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: groupID)?
            .appendingPathComponent("shared-image")
    }

    /// 확장 쪽: 받은 이미지를 놓아 둔다.
    static func store(_ data: Data) -> Bool {
        guard let fileURL else { return false }
        return (try? data.write(to: fileURL, options: .atomic)) != nil
    }

    /// 앱 쪽: 놓인 이미지를 꺼내고 자리를 비운다.
    static func take() -> Data? {
        guard let fileURL, let data = try? Data(contentsOf: fileURL) else { return nil }
        try? FileManager.default.removeItem(at: fileURL)
        return data
    }
}
