import Foundation

extension Sequence {

    func unique<T: Hashable>(with resolver: (Element) -> T) -> [Element] {
        var seen: Set<T> = []

        return self.filter { element in
            let hashable = resolver(element)
            return seen.insert(hashable).inserted
        }
    }

}
