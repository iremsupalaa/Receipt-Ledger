//
//  ReceiptCamera.swift
//  ReceiptLedger
//
//  Created by İremsu Pala on 29.12.2026.
//


import SwiftUI
import VisionKit

/// Apple's document camera. It finds the edges of the receipt and straightens the photo by itself.
struct ReceiptCamera: UIViewControllerRepresentable {
    /// `false` in the simulator, which has no camera.
    static var isAvailable: Bool { VNDocumentCameraViewController.isSupported }

    /// Gets the photo, or `nil` when the user cancels.
    let onFinish: (Result<Data?, any Error>) -> Void

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let camera = VNDocumentCameraViewController()
        camera.delegate = context.coordinator
        return camera
    }

    func updateUIViewController(_ camera: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        private let onFinish: (Result<Data?, any Error>) -> Void

        init(onFinish: @escaping (Result<Data?, any Error>) -> Void) {
            self.onFinish = onFinish
        }

        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController,
            didFinishWith scan: VNDocumentCameraScan
        ) {
            // One expense per receipt, so only the first page is read.
            let page = scan.pageCount > 0 ? scan.imageOfPage(at: 0) : nil
            onFinish(.success(page?.jpegData(compressionQuality: 0.9)))
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            onFinish(.success(nil))
        }

        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController,
            didFailWithError error: any Error
        ) {
            onFinish(.failure(error))
        }
    }
}