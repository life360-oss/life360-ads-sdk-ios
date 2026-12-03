// Life360Bid+AdType.swift

import Foundation

// Interim: the exchange has no partner field yet, so demand partners are recognised by the DSP that
// served the bid. Remove once the Ad Server sends the bidder itself (MOB-88801).
private let life360DspPartners: [String: String] = [
    "102078": "arity", // Arity prod
]

public extension Bid {

    /// The demand partner that served this bid (for example `"arity"`), or nil for any other demand.
    /// Looked up from the DSP ID in the bid's `crid`; see `life360DspId(fromCrid:)`.
    var life360DemandPartner: String? {
        Bid.life360DspId(fromCrid: bid.crid).flatMap { life360DspPartners[$0] }
    }

    /// The DSP ID in an exchange `crid`, or nil when it has none.
    ///
    /// Programmatic demand uses `{dspId}_{externalCreativeId}`, so the ID is the all-digit part before the
    /// first `_`. Managed ads use `0-{adId}` and carry no DSP ID.
    static func life360DspId(fromCrid crid: String?) -> String? {
        guard let crid,
              let separator = crid.firstIndex(of: "_"),
              separator != crid.startIndex,
              crid.index(after: separator) != crid.endIndex else {
            return nil
        }
        let prefix = crid[..<separator]
        return prefix.allSatisfy { ("0"..."9").contains($0) } ? String(prefix) : nil
    }

    @objc var life360AdType: Life360AdType {
        bid.ext?.nativo?.adType ?? .unknown
    }

    /// Whether Life360's renderer expands this creative to fill its container instead of leaving it at the
    /// fixed bid size a standard banner uses.
    var usesLife360Rendering: Bool {
        if life360AdType != .unknown {
            // Standard display is the one Life360 type that renders as an ordinary fixed-size banner.
            return life360AdType != .standardDisplay
        }
        return adm?.range(of: "load.js", options: .caseInsensitive) != nil
    }
}
