public import FactoryKit

extension Container {

    @MainActor
    public var pronouncer: Factory<Pronouncer> {
        self { @MainActor in Pronouncer() }
            .cached
    }

}
