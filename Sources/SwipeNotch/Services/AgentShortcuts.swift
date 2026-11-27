enum AgentShortcuts {
    private static let keys = Array("1234567890]").map(String.init)

    static func key(at index: Int) -> String? {
        keys.indices.contains(index) ? keys[index] : nil
    }

    static func index(for key: String, count: Int) -> Int? {
        guard let index = keys.firstIndex(of: key), index < count else { return nil }
        return index
    }
}
