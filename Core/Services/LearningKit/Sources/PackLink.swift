public import Foundation
public import WordModelKit

public enum PackLink: Hashable, Sendable {
    case shared(String)
    case file(URL)

    public init?(_ url: URL) {
        if url.isFileURL, url.pathExtension.lowercased() == "wordpack" {
            self = .file(url)
            return
        }
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.port == nil,
              components.user == nil,
              components.password == nil else {
            return nil
        }
        let path = components.percentEncodedPath
        let id: String
        switch (components.scheme?.lowercased(), components.host?.lowercased()) {
        case ("https", "wordcache.app") where path.hasPrefix("/p/"): id = String(path.dropFirst(3))
        case ("wordcache", "p") where path.hasPrefix("/"): id = String(path.dropFirst())
        default: return nil
        }
        guard Self.valid(id) else {
            return nil
        }
        self = .shared(id)
    }

    static func valid(_ id: String) -> Bool {
        id.wholeMatch(of: /[a-zA-Z0-9]{10}/) != nil
    }

    @concurrent
    public static func read(_ url: URL) async throws -> WordPackDocument {
        guard case .file = PackLink(url) else {
            throw WordPackDocument.Failure.invalid
        }
        let scoped = url.startAccessingSecurityScopedResource()
        defer {
            if scoped {
                url.stopAccessingSecurityScopedResource()
            }
        }
        guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
            throw WordPackDocument.Failure.invalid
        }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        return try WordPackDocument.decode(file.read(upToCount: WordPackDocument.byteLimit + 1) ?? Data())
    }
}
