public import FactoryKit

extension Container {
    public var packClient: Factory<PackClient> {
        self { PackClient() }
    }
}
