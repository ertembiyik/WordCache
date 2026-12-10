public import FactoryKit
import WordModelKit

extension Container {

    public var reminders: Factory<Reminders> {
        self { Reminders(database: self.database()) }
            .cached
    }

}
