public import FactoryKit
import LearningKit

extension Container {
    @MainActor
    public var exampleQueue: Factory<ExampleQueue> {
        self { @MainActor in ExampleQueue(vocabulary: self.vocabulary()) }
            .singleton
    }
}
