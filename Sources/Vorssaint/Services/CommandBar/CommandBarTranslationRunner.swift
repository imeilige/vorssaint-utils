import Foundation

final class CommandBarTranslationRunner {
    typealias Translate = (String, @escaping (YouDaoTranslationResult) -> Void) -> (() -> Void)
    static let debounce: TimeInterval = 0.35
    var onResult: (() -> Void)?

    private let translate: Translate
    private var cache: [String: YouDaoTranslationResult] = [:]
    private var pending: DispatchWorkItem?
    private var cancelRequest: (() -> Void)?
    private var activeQuery: String?
    private var requestID = UUID()

    init(translate: @escaping Translate = { query, completion in
        YouDaoTranslationService().translate(query, completion: completion)
    }) {
        self.translate = translate
    }

    var isAwaiting: Bool { pending != nil || activeQuery != nil }

    func cachedResult(for query: String) -> YouDaoTranslationResult? { cache[query] }

    func reset() {
        cancelPending()
        cache.removeAll()
    }

    func cancelPending() {
        pending?.cancel()
        pending = nil
        requestID = UUID()
        cancelRequest?()
        cancelRequest = nil
        activeQuery = nil
    }

    func schedule(query: String) {
        if activeQuery == query { return }
        cancelPending()
        guard cache[query] == nil else { return }
        let token = requestID
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.requestID == token else { return }
            self.pending = nil
            self.activeQuery = query
            self.cancelRequest = self.translate(query) { [weak self] result in
                DispatchQueue.main.async {
                    guard let self, self.requestID == token else { return }
                    self.cancelRequest = nil
                    self.activeQuery = nil
                    if self.cache.count >= 128 { self.cache.removeAll() }
                    self.cache[query] = result
                    self.onResult?()
                }
            }
        }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.debounce, execute: work)
    }
}
