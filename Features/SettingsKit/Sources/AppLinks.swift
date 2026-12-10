import Foundation

enum AppLinks {

    // swiftlint:disable force_unwrapping
    static let repository = URL(string: "https://github.com/ertembiyik/WordCache")!

    /// Feedback goes to the repository's issues: the app has no mail address of its own.
    static let feedback = URL(string: "https://github.com/ertembiyik/WordCache/issues/new/choose")!

    static let privacyPolicy = URL(string: "https://github.com/ertembiyik/WordCache/blob/main/PRIVACY.md")!
    // swiftlint:enable force_unwrapping

}
