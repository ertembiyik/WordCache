#if os(macOS)
import ComponentKit
import FactoryKit
import MCPServerKit
import SwiftUI

/// The Mac's MCP server: off until switched on here, then its address and the command that adds it to Claude Code.
struct MCPSettingsView: View {

    @Injected(\Container.mcpServer) private var server

    var body: some View {
        SettingsForm {
            Section {
                Toggle(SettingsKitStrings.Mcp.title, isOn: Binding {
                    self.server.isEnabled
                } set: { isEnabled in
                    self.server.setEnabled(isEnabled)
                })
            } footer: {
                Text(SettingsKitStrings.Mcp.footer)
            }

            switch self.server.state {
            case .stopped:
                EmptyView()

            case .starting:
                Section {
                    ProgressView()
                        .controlSize(.small)
                        .frame(maxWidth: .infinity)
                }

            case .running(let port):
                let address = "http://127.0.0.1:\(port)/mcp"
                Section {
                    self.copyable(address, title: SettingsKitStrings.Mcp.address)
                }
                Section {
                    self.copyable(
                        "claude mcp add --transport http wordcache \(address)",
                        title: SettingsKitStrings.Mcp.Connect.title,
                    )
                } footer: {
                    Text(SettingsKitStrings.Mcp.Connect.footer)
                }

            case .failed:
                Section {
                    Label(SettingsKitStrings.Mcp.failed, systemImage: "exclamationmark.triangle")
                        .labelStyle(.titleAndIcon)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .animation(.default, value: self.server.state)
    }

    /// A title over text to select or copy whole, never translated: an address or a command.
    private func copyable(_ text: String, title: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                Text(verbatim: text)
                    .font(.callout.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    // An address reads left to right in every language.
                    .environment(\.layoutDirection, .leftToRight)
            }

            Spacer(minLength: 0)

            Button(SettingsKitStrings.Mcp.copy) {
                Pasteboard.copy(text)
            }
        }
    }

}
#endif
