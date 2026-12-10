import Foundation

extension Bundle {

    var marketingVersion: String {
        self.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }

    var buildNumber: String {
        self.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–"
    }

}
