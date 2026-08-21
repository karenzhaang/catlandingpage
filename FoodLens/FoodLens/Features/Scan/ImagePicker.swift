import SwiftUI
import UIKit

/// A camera or photo library sheet.
///
/// UIImagePickerController rather than PhotosPicker because it covers both
/// sources with one type and returns a UIImage directly, which is what Vision
/// wants. Nothing is written to disk.
struct ImagePicker: UIViewControllerRepresentable {
    var source: UIImagePickerController.SourceType
    var onPicked: (UIImage) -> Void
    /// Called on both a pick and a cancel. The presenter closes the sheet, so
    /// this type does not reach for the environment's dismiss action, which is
    /// not yet populated when the coordinator is built.
    var onFinish: () -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let controller = UIImagePickerController()
        controller.sourceType = UIImagePickerController.isSourceTypeAvailable(source) ? source : .photoLibrary
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {
        context.coordinator.onPicked = onPicked
        context.coordinator.onFinish = onFinish
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onPicked: onPicked, onFinish: onFinish)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        var onPicked: (UIImage) -> Void
        var onFinish: () -> Void

        init(onPicked: @escaping (UIImage) -> Void, onFinish: @escaping () -> Void) {
            self.onPicked = onPicked
            self.onFinish = onFinish
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                onPicked(image)
            }
            onFinish()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onFinish()
        }
    }
}
