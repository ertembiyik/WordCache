import Foundation
import LearningKit
import MCP
import SQLiteData
import WordModelKit

extension WordToolCatalog {
    enum PackTool: String, CaseIterable {
        case list = "wordcache_list_packs"
        case read = "wordcache_read_pack"
        case create = "wordcache_create_pack"
        case update = "wordcache_update_pack"
        case add = "wordcache_add_cards"
        case edit = "wordcache_edit_card"
        case remove = "wordcache_remove_cards"
        case delete = "wordcache_delete_pack"
        case share = "wordcache_share_pack"
    }

    static let packDefinitions: [Tool] = {
        let id = Self.string("The pack UUID returned by wordcache_list_packs.")
        let text: Value = ["type": "string"]
        let presets = WordPack.Tint.presets.map(\.rawValue).joined(separator: "|")
        let color: Value = ["type": "string", "pattern": "^(?:\(presets)|#[0-9a-fA-F]{6})$"]
        let icon: Value = ["type": "string", "enum": .array(WordPack.Icon.allCases.map { .string($0.rawValue) })]
        let times: Value = ["type": "array", "items": text, "maxItems": 2]
        let card = Self.object(
            ["word": text, "translation": text, "example": text, "exampleTranslation": text],
            optional: ["example", "exampleTranslation"],
        )
        let cards: Value = ["type": "array", "items": card, "minItems": 1, "maxItems": 500]
        let doc = Self.object(
            [
                "wordcache": ["type": "integer", "const": 1],
                "title": text,
                "color": color,
                "icon": icon,
                "author": text,
                "learn": text,
                "speak": text,
                "cards": cards,
                "reminders": times,
            ],
            optional: ["author", "reminders", "color", "icon"],
        )
        let result = Self.object(["id": id])
        let summary = Self.object(["id": id, "title": text, "origin": text])
        let page = Self.object(
            [
                "packs": ["type": "array", "items": summary],
                "total": Self.integer("Total packs"),
                "has_more": ["type": "boolean"],
                "next_offset": Self.offset,
            ],
            optional: ["next_offset"],
        )
        func tool(_ name: PackTool,
                  _ description: String,
                  _ fields: [String: Value] = [:],
                  required: [String] = [],
                  output: Value? = nil) -> Tool {
            var properties = fields
            var keys = required
            if name != .list, name != .create {
                properties["pack_id"] = id
                keys.append("pack_id")
            }
            return Tool(
                name: name.rawValue,
                description: description,
                inputSchema: Self.schema(properties: properties, required: keys),
                annotations: .init(
                    readOnlyHint: name == .read || name == .list,
                    destructiveHint: name == .remove || name == .delete,
                    idempotentHint: name == .read || name == .list,
                    openWorldHint: name == .share,
                ),
                outputSchema: output ?? result,
            )
        }
        return [
            tool(.list, "List packs and their IDs, newest first.", ["limit": Self.limit, "offset": Self.offset], output: page),
            tool(.read, "Read a version 1 word pack. Card indexes start at zero.", output: doc),
            tool(
                .create,
                "Create an editable pack from a version 1 document. Suggested times are local HH:mm.",
                ["document": doc],
                required: ["document"],
            ),
            tool(
                .update,
                "Update an owned pack. Omit unchanged fields, use an empty author or times array to clear.",
                ["title": text, "author": text, "reminders": times, "color": color, "icon": icon],
            ),
            tool(.add, "Add cards to an owned pack, skipping duplicates.", ["cards": cards], required: ["cards"]),
            tool(
                .edit,
                "Replace an owned card by its zero-based index from read_pack.",
                ["index": Self.integer("Zero-based index"), "card": card],
                required: ["index", "card"],
            ),
            tool(
                .remove,
                "Detach cards by zero-based index, keeping the words. Requires confirmation.",
                ["indices": ["type": "array", "items": ["type": "integer"]]],
                required: ["indices"],
            ),
            tool(
                .delete,
                "Delete a pack, optionally deleting its words too. Requires confirmation. Revoke any published link in the app first.",
                ["delete_words": ["type": "boolean"]],
                required: ["delete_words"],
            ),
            tool(
                .share,
                "Get the public link, uploading the pack if needed. Requires confirmation.",
                output: Self.object(["url": text]),
            ),
        ]
    }()

    private struct Input: Decodable {
        let pack_id: UUID?
        let document: WordPackDocument?
        let color: WordPack.Tint?
        let icon: WordPack.Icon?
        let title: String?
        let author: String?
        let reminders: [String]?
        let cards: [WordPackDocument.Card]?
        let card: WordPackDocument.Card?
        let index: Int?
        let indices: [Int]?
        let delete_words: Bool?
        let limit: Int?
        let offset: Int?
    }

    private struct Summary: Codable {
        let id: UUID
        let title: String
        let origin: String
    }

    private struct Page: Codable {
        let packs: [Summary]
        let total: Int
        let has_more: Bool
        let next_offset: Int?
    }

    func callPack(_ tool: PackTool, _ parameters: CallTool.Parameters) async -> CallTool.Result {
        let vocabulary = self.tools.vocabulary
        let declined = Self.failure("The person declined this action.")
        do {
            let data = try JSONEncoder().encode(parameters.arguments ?? [:])
            guard data.count <= WordPackDocument.byteLimit + 1024 else {
                return Self.failure("Pack too large. Limit: 256 KB.")
            }
            let input = try JSONDecoder().decode(Input.self, from: data)
            if tool == .list {
                let offset = max(0, input.offset ?? 0)
                let limit = min(200, max(1, input.limit ?? 50))
                let page = try await self.tools.database.read { db in
                    let total = try WordPack.fetchCount(db)
                    let packs = try WordPack.order { $0.createdAt.desc() }.limit(limit).offset(offset).fetchAll(db)
                    let end = offset + packs.count
                    return Page(
                        packs: packs.map { Summary(id: $0.id, title: $0.title, origin: $0.origin.rawValue) },
                        total: total,
                        has_more: end < total,
                        next_offset: end < total ? end : nil,
                    )
                }
                return try Self.result(page)
            }
            if tool == .create {
                guard let document = input.document else {
                    return Self.failure("Supply document.")
                }
                let created = try await vocabulary.importPack(document)
                return try Self.result(["id": created.pack.id])
            }
            guard let id = input.pack_id else {
                return Self.failure("Supply pack_id from wordcache_list_packs.")
            }
            let snapshot = try await vocabulary.snapshot(id)
            let pack = snapshot.pack
            switch tool {
            case .list, .create: return Self.failure("Invalid action.")

            case .read: return try Self.result(snapshot.document())

            case .update:
                let author = input.author ?? pack.author
                try await vocabulary.updatePack(
                    snapshot,
                    title: input.title ?? pack.title,
                    author: author == "" ? nil : author,
                    times: input.reminders ?? pack.times,
                    color: input.color,
                    icon: input.icon,
                )

            case .add:
                guard let cards = input.cards,
                      (1...500).contains(cards.count) else {
                    return Self.failure("Supply 1 to 500 cards.")
                }
                try await vocabulary.updatePack(snapshot, title: pack.title, author: pack.author, times: pack.times, add: cards)

            case .edit:
                guard let index = input.index,
                      snapshot.words.indices.contains(index),
                      let card = input.card else {
                    return Self.failure("Supply a valid index and card.")
                }
                try await vocabulary.editCard(snapshot.words[index].id, in: snapshot, card: card)

            case .remove:
                guard let indices = input.indices,
                      !indices.isEmpty,
                      indices.allSatisfy(snapshot.words.indices.contains) else {
                    return Self.failure("Supply valid card indices.")
                }
                let ids = Set(indices.map { snapshot.words[$0].id })
                guard await self.confirm(.remove(title: pack.title, count: ids.count)), !Task.isCancelled else {
                    return declined
                }
                try await vocabulary.updatePack(snapshot, title: pack.title, author: pack.author, times: pack.times, remove: ids)

            case .delete:
                guard let delete = input.delete_words else {
                    return Self.failure("Supply delete_words.")
                }
                guard pack.deleteToken == nil else {
                    return Self.failure("Revoke the published link in WordCache first.")
                }
                guard await self.confirm(.delete(title: pack.title, words: delete ? snapshot.words.count : 0)),
                      !Task.isCancelled else {
                    return declined
                }
                try await vocabulary.deletePack(snapshot, deleteWords: delete)

            case .share:
                guard await self.confirm(.share(title: pack.title)), !Task.isCancelled else {
                    return declined
                }
                return try Self.result(["url": await vocabulary.share(snapshot, using: self.client).absoluteString])
            }
            return try Self.result(["id": id])
        } catch {
            return Self
                .failure(
                    "Could not complete \(tool.rawValue). Check the pack ID, ownership, format and card limits, then read the pack again."
                )
        }
    }
}
