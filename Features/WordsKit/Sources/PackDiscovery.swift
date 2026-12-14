import Foundation
import LearningKit
import WordModelKit

struct PackDiscovery {
    let featured: [StarterPack]
    let remaining: [StarterPack]

    init(learn: Locale.Language, speak: Locale.Language, rows: [PacksRequest.Row], following: UUID? = nil) {
        let catalog = StarterPack.discover(learn: learn, speak: speak)
        var owned = Set<String>()
        var interest = [String: Int]()
        for row in rows {
            guard let key = row.pack.starterKey,
                  StarterPack.matches(row.pack, key: key, learn: learn.id, speak: speak.id) else {
                continue
            }
            owned.insert(key)
            guard row.total > 0 else {
                continue
            }
            let practice = 1 + (row.total - row.fresh + row.mastered) * 5 / row.total
            if let topic = StarterPack.topic(for: key) {
                for pack in catalog where pack.topic == topic {
                    interest[pack.id, default: 0] += row.pack.id == following ? 50 : 1
                }
            }
            for (index, related) in (Self.followUps[key] ?? []).enumerated() {
                interest[related, default: 0] += practice * (3 - index)
                if row.pack.id == following {
                    interest[related, default: 0] += 100 * (3 - index)
                }
            }
        }

        let available = catalog.filter { !owned.contains($0.id) }
        let picks = available.sorted { left, right in
            let lhs = interest[left.id, default: 0]
            let rhs = interest[right.id, default: 0]
            if lhs != rhs {
                return lhs > rhs
            }
            return Self.priority(left) < Self.priority(right)
        }.prefix(3)
        self.featured = Array(picks)
        self.remaining = available.filter { !picks.contains($0) }
    }

    static func next(after id: UUID, rows: [PacksRequest.Row]) -> StarterPack? {
        guard let row = rows.first(where: { $0.pack.id == id }), row.total > 0, row.fresh == 0 else {
            return nil
        }
        return Self(
            learn: .init(identifier: row.pack.learn),
            speak: .init(identifier: row.pack.speak),
            rows: rows,
            following: id,
        ).featured.first
    }

    private static func priority(_ pack: StarterPack) -> Int {
        switch pack.id {
        case "concert": 0
        case "messages": 1
        case "cafe": 2
        default: pack.level == .starter ? 4 : 3
        }
    }

    private static let followUps = [
        "everyday": ["friends", "cafe", "plans"],
        "food": ["cooking", "cafe", "market"],
        "travel": ["lost", "outdoors", "market"],
        "home": ["cooking", "secondhand", "friends"],
        "work": ["pitch", "nuance", "boundaries"],
        "feelings": ["support", "friends", "boundaries"],
        "plans": ["concert", "messages", "cafe"],
        "reactions": ["messages", "humor", "film"],
        "nuance": ["boundaries", "pitch", "support"],
        "idioms": ["stories", "humor", "pitch"],
        "cafe": ["friends", "cooking", "market"],
        "concert": ["film", "friends", "stories"],
        "lost": ["outdoors", "market", "cafe"],
        "friends": ["plans", "messages", "support"],
        "cooking": ["market", "cafe", "friends"],
        "film": ["stories", "concert", "humor"],
        "messages": ["reactions", "humor", "plans"],
        "market": ["secondhand", "cooking", "lost"],
        "outdoors": ["lost", "stories", "plans"],
        "stories": ["humor", "idioms", "film"],
        "boundaries": ["nuance", "support", "pitch"],
        "pitch": ["nuance", "idioms", "boundaries"],
        "support": ["boundaries", "nuance", "friends"],
        "humor": ["idioms", "reactions", "stories"],
        "secondhand": ["market", "pitch", "messages"],
    ]
}
