import SwiftUI

class TranslationState: ObservableObject {
    @Published var sourceText: String = ""
    @Published var translatedText: String? = nil
    @Published var isTranslating: Bool = false
    @Published var targetLanguage: String = "English"

    let supportedLanguages = [
        "English", "Japanese", "Japanese(easy)",
        "Chinese", "Taiwanese", "Korean",
        "Arabic", "Italian", "Indonesian", "Dutch",
        "Spanish", "Thai", "German", "French",
        "Vietnamese", "Russian"
    ]
}
