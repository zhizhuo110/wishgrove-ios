import SwiftUI
#if canImport(UIKit)
import UIKit

/// 系统分享面板：用于把 JSON 备份保存到“文件”、AirDrop 或其他位置。
struct ActivityShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
#endif
