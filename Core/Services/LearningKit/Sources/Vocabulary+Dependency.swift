public import FactoryKit
import WordModelKit

extension Container {

    public var vocabulary: Factory<Vocabulary> {
        self { Vocabulary(database: self.database()) }
            .cached
    }

}
