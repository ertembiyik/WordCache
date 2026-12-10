public import FactoryKit
import WordModelKit

extension Container {

    public var cloudSync: Factory<CloudSync> {
        self { CloudSync(engine: self.syncEngine(), vocabulary: self.vocabulary()) }
    }

}
