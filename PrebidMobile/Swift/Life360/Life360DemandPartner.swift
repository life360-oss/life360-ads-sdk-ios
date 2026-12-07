// Life360DemandPartner.swift

import Foundation

/// Decides which Prebid bidder a Life360 exchange bid is reported as.
///
/// Interim: the exchange has no partner field yet, so demand partners are recognised by the DSP that served the
/// bid. Remove once the Ad Server sends the bidder itself (MOB-88801).
enum Life360DemandPartner {

    /// The bidder reported for exchange demand that isn't from a known partner.
    static let defaultBidder = "nativo"

    private static let dspPartners: [String: String] = [
        "102078": "arity", // Arity prod
    ]

    /// The demand partner for a bid with this `crid` (for example `"arity"`), or nil for any other demand.
    static func partner(forCrid crid: String?) -> String? {
        dspId(fromCrid: crid).flatMap { dspPartners[$0] }
    }

    /// The DSP ID in an exchange `crid`, or nil when it has none.
    ///
    /// Programmatic demand uses `{dspId}_{externalCreativeId}`, so the ID is the all-digit part before the first
    /// `_`. Managed ads use `0-{adId}` and carry no DSP ID.
    static func dspId(fromCrid crid: String?) -> String? {
        guard let crid,
              let separator = crid.firstIndex(of: "_"),
              separator != crid.startIndex,
              crid.index(after: separator) != crid.endIndex else {
            return nil
        }
        let prefix = crid[..<separator]
        return prefix.allSatisfy { ("0"..."9").contains($0) } ? String(prefix) : nil
    }
}

extension Bid {

    /// The demand partner that served this bid (for example `"arity"`), or nil for any other demand.
    var life360DemandPartner: String? {
        Life360DemandPartner.partner(forCrid: bid.crid)
    }

    /// The bidder to report for this bid: its demand partner, or `nativo`.
    var life360Bidder: String {
        life360DemandPartner ?? Life360DemandPartner.defaultBidder
    }
}
