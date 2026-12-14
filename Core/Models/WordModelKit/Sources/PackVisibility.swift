public import Foundation
public import SQLiteData

/// Only an explicit change is uploaded, so installing the Watch app cannot overwrite the phone's preference.
@Table("packVisibility")
public struct PackVisibility: Identifiable, Sendable {
    public let id: UUID
    public let show: Bool

    public init(show: Bool) {
        self.id = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1))
        self.show = show
    }
}
