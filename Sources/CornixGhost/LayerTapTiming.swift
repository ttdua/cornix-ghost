/// Time-dependent parts of `LT` and `TT`: the `LT` hold threshold and `TT` tap counting. Pure, takes instants as input.
struct LayerTapTiming {
    typealias Instant = ContinuousClock.Instant

    static let threshold = Duration.milliseconds(200)
    static let toggleTaps = 5

    private struct TapChain {
        var count: Int
        var lastRelease: Instant
    }

    private var pendingLT: [MatrixPosition: Instant] = [:]
    private var ttPresses: [MatrixPosition: Instant] = [:]
    private var chains: [Int: TapChain] = [:]

    /// The instant the earliest pending `LT` becomes a hold, or nil. `TT` never contributes.
    var deadline: Instant? {
        pendingLT.values.min().map { $0 + Self.threshold }
    }

    /// `LT` keys still undecided (neither held long enough nor interrupted nor released), in matrix order.
    var pending: [MatrixPosition] { pendingLT.keys.sorted() }

    /// `LT` keys whose hold threshold has passed at `now`, in matrix order.
    func due(at now: Instant) -> [MatrixPosition] {
        pendingLT.filter { $0.value + Self.threshold <= now }.keys.sorted()
    }

    mutating func pressLT(_ position: MatrixPosition, at now: Instant) {
        pendingLT[position] = now
    }

    /// Drops the pending state of an `LT` key: it became a hold or it was released.
    mutating func settle(_ position: MatrixPosition) {
        pendingLT[position] = nil
    }

    mutating func pressTT(_ position: MatrixPosition, layer: Int, at now: Instant) {
        ttPresses[position] = now
        if let chain = chains[layer], now - chain.lastRelease > Self.threshold {
            chains[layer] = nil
        }
    }

    /// Returns true when this release completes the tap sequence that toggles `layer`.
    mutating func releaseTT(_ position: MatrixPosition, layer: Int, at now: Instant) -> Bool {
        guard let pressed = ttPresses.removeValue(forKey: position), now - pressed <= Self.threshold else {
            chains[layer] = nil
            return false
        }
        let count = (chains[layer]?.count ?? 0) + 1
        if count >= Self.toggleTaps {
            chains[layer] = nil
            return true
        }
        chains[layer] = TapChain(count: count, lastRelease: now)
        return false
    }

    mutating func reset() {
        self = LayerTapTiming()
    }
}
