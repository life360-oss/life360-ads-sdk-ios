/*   Copyright 2018-2021 Prebid.org, Inc.
 
  Licensed under the Apache License, Version 2.0 (the "License");
  you may not use this file except in compliance with the License.
  You may obtain a copy of the License at
 
  http://www.apache.org/licenses/LICENSE-2.0
 
  Unless required by applicable law or agreed to in writing, software
  distributed under the License is distributed on an "AS IS" BASIS,
  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
  See the License for the specific language governing permissions and
  limitations under the License.
  */

import XCTest

@testable import Life360AdsSDK

class BidTest: XCTestCase {
    
    override func tearDown() {
        super.tearDown()
        
        Prebid.reset()
    }
    
    func testWinningBidMarkers_hb_pb_noWinningBid() {
        let bid = RawWinningBidFabricator.makeWinningBid(price: nil, bidder: "some bidder", cacheID: nil)
        XCTAssertFalse(bid.isWinning)
    }
    
    func testWinningBidMarkers_hb_bidder_noWinningBid() {
        let bid = RawWinningBidFabricator.makeWinningBid(price: 0.75, bidder: nil, cacheID: nil)
        XCTAssertFalse(bid.isWinning)
    }

    // Rendering API doesn't require cache id by default.
    // But publisher can set useCacheForReportingWithRenderingAPI to true
    // in order to add hb_cache_id to winning bid markers.
    func testWinningBid_without_hb_cache_id() {
        let bid = RawWinningBidFabricator.makeWinningBid(price: 0.75, bidder: "some bidder", cacheID: nil)
        XCTAssertTrue(bid.isWinning)
    }
    
    func testNoWinningBid_hb_cache_id() {
        Prebid.shared.useCacheForReportingWithRenderingAPI = true
        let bid = RawWinningBidFabricator.makeWinningBid(price: 0.75, bidder: "some bidder", cacheID: nil)
        XCTAssertFalse(bid.isWinning)
    }
    
    func testWinningBid_with_hb_cache_id() {
        Prebid.shared.useCacheForReportingWithRenderingAPI = true
        let bid = RawWinningBidFabricator.makeWinningBid(price: 0.75, bidder: "some bidder", cacheID: "cache/id")
        XCTAssertTrue(bid.isWinning)
    }
    
    // No hb_cache_id = no winning bid in Original API
    func testWinningBidMarkers_NoWinningBid_OriginalApi() {
        let _ = AdUnit(configId: "configID", size: CGSize(width: 300, height: 250), adFormats: [.banner])
        
        let bid = RawWinningBidFabricator.makeWinningBid(price: 0.75, bidder: "some bidder", cacheID: nil)
        XCTAssertFalse(bid.isWinning)
    }
    
    func testWinningBidMarkers_WinningBid_OriginalApi() {
        let _ = AdUnit(configId: "configID", size: CGSize(width: 300, height: 250), adFormats: [.banner])
        
        let bid = RawWinningBidFabricator.makeWinningBid(price: 0.75, bidder: "some bidder", cacheID: "cache/id")
        XCTAssertTrue(bid.isWinning)
    }
    
    func testBidExp() {
        let rawBid = RawWinningBidFabricator.makeRawWinningBid(price: 0.75, bidder: "some bidder", cacheID: "cache/id")
        rawBid.exp = 42
        
        let bid = Bid(bid: rawBid)
        
        XCTAssertEqual(bid.exp, 42)
    }
    
    func testBidExpNilWhenRawBidHasNoExpiration() {
        let rawBid = RawWinningBidFabricator.makeRawWinningBid(price: 0.75, bidder: "some bidder", cacheID: "cache/id")
        
        let bid = Bid(bid: rawBid)
        
        XCTAssertNil(bid.exp)
    }

    // MARK: Life360: tracking URLs with macros the SDK doesn't fill in

    // From a MobileFuse bid: `${AUCTION_MIN_TO_WIN}` stays in the URL after the SDK fills in `${AUCTION_PRICE}`.
    func testNurlWithUnresolvedMacroIsEncodedSoItCanBeSent() {
        let rawBid = RawWinningBidFabricator.makeRawWinningBid(price: 23.394, bidder: "mobilefuse", cacheID: nil)
        rawBid.nurl = "https://mfx-us-east-1.mobilefuse.com/nurl?i=0ad5_0&price=${AUCTION_PRICE}&min_to_win=${AUCTION_MIN_TO_WIN}"

        let bid = Bid(bid: rawBid)

        XCTAssertEqual(bid.nurl, "https://mfx-us-east-1.mobilefuse.com/nurl?i=0ad5_0&price=23.394&min_to_win=$%7BAUCTION_MIN_TO_WIN%7D")
        XCTAssertNotNil(URL.urlWithoutEncoding(from: bid.nurl))
    }

    func testBurlWithUnresolvedMacroIsEncodedSoItCanBeSent() {
        let rawBid = RawWinningBidFabricator.makeRawWinningBid(price: 0.75, bidder: "some bidder", cacheID: nil)
        rawBid.burl = "https://example.com/burl?auction=${AUCTION_ID}&code=[ERRORCODE]"

        let bid = Bid(bid: rawBid)

        XCTAssertEqual(bid.burl, "https://example.com/burl?auction=$%7BAUCTION_ID%7D&code=%5BERRORCODE%5D")
        XCTAssertNotNil(URL.urlWithoutEncoding(from: bid.burl))
    }

    func testValidTrackingURLsAreUnchanged() {
        let rawBid = RawWinningBidFabricator.makeRawWinningBid(price: 0.75, bidder: "some bidder", cacheID: nil)
        rawBid.nurl = "https://example.com/nurl?price=${AUCTION_PRICE}&already=%7Bescaped%7D"
        rawBid.burl = "https://example.com/burl?t=imp&b=01a2"

        let bid = Bid(bid: rawBid)

        XCTAssertEqual(bid.nurl, "https://example.com/nurl?price=0.75&already=%7Bescaped%7D")
        XCTAssertEqual(bid.burl, "https://example.com/burl?t=imp&b=01a2")
    }

    func testPercentThatDoesNotStartAnEscapeIsEncoded() {
        XCTAssertEqual(
            Life360Utils.encodingInvalidURLCharacters(in: "https://example.com/e?m=%%PATTERN:hb_pb%%&ok=%20"),
            "https://example.com/e?m=%25%25PATTERN:hb_pb%25%25&ok=%20"
        )
    }

    func testAdmMacrosAreNotPercentEncoded() {
        let rawBid = RawWinningBidFabricator.makeRawWinningBid(price: 0.75, bidder: "some bidder", cacheID: nil)
        rawBid.adm = "<script>const s = `${value}`;</script>"

        let bid = Bid(bid: rawBid)

        XCTAssertEqual(bid.adm, "<script>const s = `${value}`;</script>")
    }
}
