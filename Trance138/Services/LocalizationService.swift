import Foundation
import Observation

@MainActor
@Observable
final class LocalizationService {
  private(set) var language: AppLanguage
  private(set) var bundle: Bundle

  init(language: AppLanguage) {
    self.language = language
    self.bundle = .main
    apply(language)
  }

  var locale: Locale {
    switch resolvedCode { case "ru": Locale(identifier: "ru_RU"); default: Locale(identifier: "en_US") }
  }

  var resolvedCode: String {
    if language != .system { return language.rawValue }
    let pref = Locale.preferredLanguages.first ?? "en"
    return pref.hasPrefix("ru") ? "ru" : "en"
  }

  func apply(_ lang: AppLanguage) {
    language = lang
    let code = resolvedCode
    if let path = Bundle.main.path(forResource: code, ofType: "lproj"), let b = Bundle(path: path) {
      bundle = b
    } else { bundle = .main }
  }

  func t(_ key: String) -> String {
    NSLocalizedString(key, tableName: nil, bundle: bundle, value: key, comment: "")
  }
}
