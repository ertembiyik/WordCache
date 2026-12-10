public import FactoryKit
import LearningKit
import WordModelKit

extension Container {

    @MainActor
    public var mcpServer: Factory<MCPServer> {
        self { @MainActor in MCPServer(vocabulary: self.vocabulary(), database: self.database()) }
            .singleton
    }

}
