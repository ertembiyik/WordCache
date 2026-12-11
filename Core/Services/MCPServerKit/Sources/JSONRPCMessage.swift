import Foundation

/// The one thing the router reads from a message itself: which method it calls.
enum JSONRPCMessage {

    static func method(of body: Data) -> String? {
        guard let message = try? JSONSerialization.jsonObject(with: body) as? [String: Any] else {
            return nil
        }

        return message["method"] as? String
    }

}
