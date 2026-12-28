import Foundation
import MLKitCommon
import MLKitTranslate

@MainActor
final class LocalGoogle {
    private lazy var translator = Translator.translator(options:
        TranslatorOptions(sourceLanguage: .english, targetLanguage: .russian))

    var isReady: Bool {
        ModelManager.modelManager().isModelDownloaded(
            TranslateRemoteModel.translateRemoteModel(language: .russian))
    }

    func download() async throws {
        let wifi = ModelDownloadConditions(allowsCellularAccess: false, allowsBackgroundDownloading: false)
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, Error>) in
            translator.downloadModelIfNeeded(with: wifi) { error in
                if let error { done.resume(throwing: error) }
                else { done.resume(returning: ()) }
            }
        }
    }

    func translate(_ text: String) async throws -> String {
        try await withCheckedThrowingContinuation { done in
            translator.translate(text) { value, error in
                if let error { done.resume(throwing: error) }
                else if let value { done.resume(returning: value) }
                else { done.resume(throwing: CocoaError(.coderInvalidValue)) }
            }
        }
    }
}
