import Foundation
import Vision

/// A piece of text in a screenshot. Its frame is a share of the picture's size, measured from the lower-left corner.
nonisolated struct ScreenshotText: Sendable {
    let text: String
    let frame: CGRect
}

/// Reads the text in a picture. Vision does this on the phone.
nonisolated enum ScreenshotReader {
    static func texts(in image: Data) async throws -> [ScreenshotText] {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        // The only English that Vision offers.
        request.recognitionLanguages = [Locale.Language(identifier: "en-US")]
        // Correction swaps company names for dictionary words.
        request.usesLanguageCorrection = false
        return try await request.perform(on: image).compactMap { observation in
            observation.topCandidates(1).first.map {
                ScreenshotText(text: latin($0.string), frame: observation.boundingBox.cgRect)
            }
        }
    }

    /// Even when set to English, Vision can read a name such as Acme in Russian letters that look the same.
    private static func latin(_ text: String) -> String {
        String(text.map { lookalikes[$0] ?? $0 })
    }

    private static let lookalikes: [Character: Character] = Dictionary(
        uniqueKeysWithValues: zip("АВЕКМНОРСТУХІЅаекморстухіѕ", "ABEKMHOPCTYXISaekmopcmyxis")
    )
}
