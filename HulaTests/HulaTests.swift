//
//  HulaTests.swift
//  HulaTests
//
//  Created by Star on 3/8/17.
//  Copyright © 2017 star. All rights reserved.
//

import XCTest
import CoreLocation
@testable import Hula

class HulaTests: XCTestCase {
    
    override func setUp() {
        super.setUp()
    }
    
    override func tearDown() {
        super.tearDown()
    }
    
    private func assertLocation(_ location: CLLocation, latitude: CLLocationDegrees, longitude: CLLocationDegrees, file: StaticString = #file, line: UInt = #line) {
        XCTAssertEqual(location.coordinate.latitude, latitude, accuracy: 0.000000001, file: file, line: line)
        XCTAssertEqual(location.coordinate.longitude, longitude, accuracy: 0.000000001, file: file, line: line)
    }
    
    func testProductPopulateAcceptsPreciseNumericLocationPayloads() {
        let product = HulaProduct()

        product.populate(with: [
            "location": [
                NSNumber(value: 41.387123456),
                NSNumber(value: 2.168987654)
            ]
        ])

        assertLocation(product.productLocation, latitude: 41.387123456, longitude: 2.168987654)
    }

    func testProductPopulateAcceptsBridgedNSArrayLocationPayloads() {
        let product = HulaProduct()

        product.populate(with: [
            "location": NSArray(array: [
                NSNumber(value: 12.5),
                NSNumber(value: -70.25)
            ])
        ])

        assertLocation(product.productLocation, latitude: 12.5, longitude: -70.25)
    }

    func testProductPopulateAcceptsMixedNumericLocationPayloads() {
        let product = HulaProduct()

        product.populate(with: [
            "location": [Float(51.5074), -1] as [Any]
        ])

        XCTAssertEqual(product.productLocation.coordinate.latitude, 51.5074, accuracy: 0.0001)
        XCTAssertEqual(product.productLocation.coordinate.longitude, -1.0, accuracy: 0.000000001)
    }

    func testProductPopulatePreservesLocationForMalformedPayloads() {
        let product = HulaProduct()
        product.productLocation = CLLocation(latitude: 10.25, longitude: -20.5)

        product.populate(with: ["location": [NSNumber(value: 99.0)]])
        assertLocation(product.productLocation, latitude: 10.25, longitude: -20.5)

        product.populate(with: ["location": [true, NSNumber(value: -30.0)]])
        assertLocation(product.productLocation, latitude: 10.25, longitude: -20.5)

        product.populate(with: ["location": "not coordinates"])
        assertLocation(product.productLocation, latitude: 10.25, longitude: -20.5)
    }

    func testProductPopulateSkipsEmptyImageURLs() {
        let product = HulaProduct()
        product.arrProductPhotoLink = ["stale.jpg"]

        product.populate(with: [
            "images": ["https://hula.trading/a.jpg", "", "https://hula.trading/b.jpg"]
        ])

        XCTAssertEqual(product.arrProductPhotoLink, [
            "https://hula.trading/a.jpg",
            "https://hula.trading/b.jpg"
        ])
    }

    func testUserPopulateAcceptsPreciseNumericLocationPayloads() {
        let user = HulaUser()

        user.populate(with: [
            "location": [
                NSNumber(value: -33.865143),
                NSNumber(value: 151.2099)
            ]
        ])

        assertLocation(user.location, latitude: -33.865143, longitude: 151.2099)
    }

    func testUserPopulatePreservesLocationForMalformedPayloads() {
        let user = HulaUser()
        user.location = CLLocation(latitude: 1.5, longitude: 2.5)

        user.populate(with: ["location": [] as [Any]])
        assertLocation(user.location, latitude: 1.5, longitude: 2.5)

        user.populate(with: ["location": [NSNumber(value: true), NSNumber(value: 4.0)]])
        assertLocation(user.location, latitude: 1.5, longitude: 2.5)

        user.populate(with: ["location": ["north", "west"]])
        assertLocation(user.location, latitude: 1.5, longitude: 2.5)
    }

    func testUserLoginAndFeedbackHelpers() {
        let user = HulaUser()
        XCTAssertFalse(user.isUserLoggedIn())
        XCTAssertEqual(user.getFeedback(), "-")

        user.userId = "user-1"
        user.token = "token-1"
        XCTAssertTrue(user.isUserLoggedIn())

        user.feedback_count = 4
        user.feedback_points = 3
        XCTAssertEqual(user.getFeedback(), "75%")
    }

    func testUserIncompleteProfileRequiresCoreFields() {
        let user = HulaUser()
        XCTAssertTrue(user.isIncompleteProfile())

        user.userName = "Ada"
        user.userNick = "ada"
        user.userBio = "Swaps gear"
        user.userPhotoURL = "https://hula.trading/ada.jpg"
        XCTAssertFalse(user.isIncompleteProfile())

        user.userBio = ""
        XCTAssertTrue(user.isIncompleteProfile())
    }

    func testTradeLoadFromHandlesEmptyBidsWithoutStaleDiffs() {
        let trade = HulaTrade()
        trade.num_bids = 2
        trade.last_bid_diff = ["stale-owner", "stale-other"]

        trade.loadFrom(dict: ["bids": [] as [Any]])

        XCTAssertEqual(trade.num_bids, 0)
        XCTAssertTrue(trade.last_bid_diff.isEmpty)
    }

    func testTradeLoadFromClearsBidStateWhenBidsAreAbsent() {
        let trade = HulaTrade()
        trade.num_bids = 1
        trade.last_bid_diff = ["stale"]

        trade.loadFrom(dict: NSDictionary())

        XCTAssertEqual(trade.num_bids, 0)
        XCTAssertTrue(trade.last_bid_diff.isEmpty)
    }

    func testTradeLoadFromUsesLatestBidDiffs() {
        let trade = HulaTrade()

        trade.loadFrom(dict: [
            "bids": [
                [
                    "owner_diff": ["old-owner"],
                    "other_diff": ["old-other"]
                ],
                [
                    "owner_diff": ["owner-a", "owner-b"],
                    "other_diff": ["other-a"]
                ]
            ]
        ])

        XCTAssertEqual(trade.num_bids, 2)
        XCTAssertEqual(trade.last_bid_diff, ["owner-a", "owner-b", "other-a"])
    }

    func testTradeLoadFromIgnoresUnparsableDates() {
        let trade = HulaTrade()
        let originalDate = trade.date
        let originalLastUpdate = trade.last_update

        trade.loadFrom(dict: [
            "date": "not-a-date",
            "last_update": "2026-07-24T15:00:00Z"
        ] as NSDictionary)

        XCTAssertEqual(trade.date.timeIntervalSince1970, originalDate.timeIntervalSince1970, accuracy: 0.001)
        XCTAssertEqual(trade.last_update.timeIntervalSince1970, originalLastUpdate.timeIntervalSince1970, accuracy: 0.001)
    }

    func testTradeLoadFromAcceptsFractionalISO8601Dates() {
        let trade = HulaTrade()
        trade.loadFrom(dict: [
            "date": "2026-07-24T15:00:00.000Z",
            "last_update": "2026-07-24T16:30:00.123Z"
        ] as NSDictionary)

        XCTAssertEqual(trade.date.iso8601, "2026-07-24T15:00:00.000Z")
        XCTAssertEqual(trade.last_update.iso8601, "2026-07-24T16:30:00.123Z")
    }

    func testFloatFromJSONAcceptsWholeNumberIntegers() {
        let intValue: Any = NSNumber(value: 50)
        XCTAssertEqual(CommonUtils.floatFromJSON(intValue), 50)
        XCTAssertEqual(CommonUtils.floatFromJSON(50 as Int), 50)
    }

    func testFloatFromJSONAcceptsFloatingPointNumbers() {
        XCTAssertEqual(CommonUtils.floatFromJSON(NSNumber(value: 12.5)), 12.5)
        XCTAssertEqual(CommonUtils.floatFromJSON(7.25 as Double), 7.25)
        XCTAssertEqual(CommonUtils.floatFromJSON(Float(3.5)), 3.5)
    }

    func testFloatFromJSONRejectsBooleans() {
        XCTAssertNil(CommonUtils.floatFromJSON(true))
        XCTAssertNil(CommonUtils.floatFromJSON(false))
        XCTAssertNil(CommonUtils.floatFromJSON(NSNumber(value: true)))
    }

    func testTradeLoadFromParsesIntegerCashAmounts() {
        let trade = HulaTrade()
        trade.loadFrom(dict: [
            "owner_money": 50,
            "other_money": 25
        ] as NSDictionary)

        XCTAssertEqual(trade.owner_money, 50)
        XCTAssertEqual(trade.other_money, 25)
    }

    func testTradeLoadFromParsesFloatingCashAmounts() {
        let trade = HulaTrade()
        trade.loadFrom(dict: [
            "owner_money": NSNumber(value: 12.5),
            "other_money": NSNumber(value: 0.0)
        ] as NSDictionary)

        XCTAssertEqual(trade.owner_money, 12.5)
        XCTAssertEqual(trade.other_money, 0)
    }

    func testTradeLoadFromIgnoresBooleanCashAmounts() {
        let trade = HulaTrade()
        trade.owner_money = 9
        trade.other_money = 8
        trade.loadFrom(dict: [
            "owner_money": true,
            "other_money": false
        ] as NSDictionary)

        XCTAssertEqual(trade.owner_money, 9)
        XCTAssertEqual(trade.other_money, 8)
    }

    func testFormEncodedValueEncodesPlusAmpersandAndEquals() {
        let email = CommonUtils.formEncodedValue("user+tag@gmail.com")
        XCTAssertEqual(email, "user%2Btag@gmail.com")
        XCTAssertFalse(email.contains("+"))

        let password = CommonUtils.formEncodedValue("a&b=c+d")
        XCTAssertEqual(password, "a%26b%3Dc%2Bd")
        XCTAssertFalse(password.contains("&"))
        XCTAssertFalse(password.contains("="))
        XCTAssertFalse(password.contains("+"))
    }

    func testFormEncodedValueLeavesDelimitersToCaller() {
        let body = "email=" + CommonUtils.formEncodedValue("a+b@c.com")
            + "&pass=" + CommonUtils.formEncodedValue("x&y=z")
        XCTAssertTrue(body.hasPrefix("email="))
        XCTAssertTrue(body.contains("&pass="))
        XCTAssertTrue(body.contains("email=a%2Bb@c.com"))
        XCTAssertTrue(body.contains("pass=x%26y%3Dz"))
        XCTAssertFalse(body.contains("email=a+b@c.com"))
        XCTAssertFalse(body.contains("&pass=x&y=z"))
    }

    func testProductPostStringEncodesFormDelimiters() {
        let product = HulaProduct()
        product.productName = "Salt & Pepper"
        product.productDescription = "a=b"
        product.productCondition = "good"
        product.productCategory = "Kitchen"
        product.productCategoryId = "cat-1"
        product.productImage = "https://example.com/img.jpg"
        product.productOwner = "owner-1"
        product.arrProductPhotoLink = ["https://example.com/a.jpg"]

        let body = product.getPostString()
        XCTAssertTrue(body.contains("title=Salt%20%26%20Pepper"))
        XCTAssertTrue(body.contains("description=a%3Db"))
        XCTAssertFalse(body.contains("title=Salt & Pepper"))
        XCTAssertFalse(body.contains("&description=a=b&"))
    }

    func testUserPostStringEncodesFormDelimiters() {
        let user = HulaUser()
        user.userEmail = "a+b@c.com"
        user.userName = "Ann & Bob"
        user.userBio = "likes A&B"
        user.userNick = "ann"
        user.userPhotoURL = "https://example.com/u.jpg?x=1&y=2"
        user.twToken = ""
        user.liToken = ""
        user.fbToken = ""
        user.deviceId = "device-1"
        user.zip = "10001"
        user.maxTrades = 3

        let body = user.getPostString()
        XCTAssertTrue(body.contains("email=a%2Bb@c.com"))
        XCTAssertTrue(body.contains("name=Ann%20%26%20Bob"))
        XCTAssertTrue(body.contains("bio=likes%20A%26B"))
        XCTAssertTrue(body.contains("image=https://example.com/u.jpg?x%3D1%26y%3D2"))
        XCTAssertFalse(body.contains("email=a+b@c.com"))
        XCTAssertFalse(body.contains("name=Ann & Bob"))
        XCTAssertFalse(body.contains("&bio=likes A&B&"))
    }

    func testCommonUtilsThumbAndDistanceHelpers() {
        let utils = CommonUtils.sharedInstance

        XCTAssertEqual(utils.getThumbFor(url: ""), HulaConstants.noProductThumb)
        XCTAssertEqual(utils.getThumbFor(url: HulaConstants.transparentImg), HulaConstants.transparentImg)
        XCTAssertEqual(
            utils.getThumbFor(url: "https://hula.trading/files/product/photo.jpg"),
            "https://hula.trading/files/product/tm_photo.jpg"
        )

        XCTAssertTrue(utils.inUSA(CLLocation(latitude: 40.7, longitude: -74.0)))
        XCTAssertFalse(utils.inUSA(CLLocation(latitude: 41.4, longitude: 2.2)))

        let previousLocation = HulaUser.sharedInstance.location
        HulaUser.sharedInstance.location = CLLocation(latitude: 0, longitude: 0)
        XCTAssertEqual(utils.getDistanceFrom(loc: CLLocation(latitude: 40.7, longitude: -74.0)), "-")

        // Non-zero user location: USA → miles, Europe → kilometers.
        HulaUser.sharedInstance.location = CLLocation(latitude: 40.7128, longitude: -74.0060) // NYC
        let nycToPhilly = utils.getDistanceFrom(loc: CLLocation(latitude: 39.9526, longitude: -75.1652))
        XCTAssertTrue(nycToPhilly.contains(NSLocalizedString("miles", comment: "")), nycToPhilly)
        XCTAssertFalse(nycToPhilly.contains("-"))
        XCTAssertNotEqual(nycToPhilly, "0 miles")

        HulaUser.sharedInstance.location = CLLocation(latitude: 41.3874, longitude: 2.1686) // Barcelona
        let bcnToMadrid = utils.getDistanceFrom(loc: CLLocation(latitude: 40.4168, longitude: -3.7038))
        XCTAssertTrue(bcnToMadrid.contains(NSLocalizedString("kilometers", comment: "")), bcnToMadrid)
        XCTAssertFalse(bcnToMadrid.contains("-"))

        HulaUser.sharedInstance.location = previousLocation
    }

    func testPublicSocialCredentialPlaceholdersRemainSanitized() {
        XCTAssertEqual(HulaConstants.twitterKey, "")
        XCTAssertEqual(HulaConstants.twitterSecret, "")
        XCTAssertEqual(HulaConstants.linkedInClientId, "")
        XCTAssertEqual(HulaConstants.linkedInClientSecret, "")
        XCTAssertEqual(HulaConstants.linkedInState, "")
        XCTAssertEqual(HulaConstants.linkedInRedirectURL, "https://hula.trading/")
    }

    func testUserPopulateParsesIntegerFeedbackCounts() {
        let user = HulaUser()
        user.populate(with: [
            "feedback_count": 4,
            "feedback_points": 3,
            "trades_started": 2,
            "trades_finished": 1,
            "trades_closed": 0
        ] as NSDictionary)

        XCTAssertEqual(user.feedback_count, 4)
        XCTAssertEqual(user.feedback_points, 3)
        XCTAssertEqual(user.getFeedback(), "75%")
        XCTAssertEqual(user.trades_started, 2)
        XCTAssertEqual(user.trades_finished, 1)
        XCTAssertEqual(user.trades_closed, 0)
    }

    func testUserPopulateIgnoresBooleanFeedbackCounts() {
        let user = HulaUser()
        user.feedback_count = 5
        user.feedback_points = 4
        user.trades_started = 3

        user.populate(with: [
            "feedback_count": true,
            "feedback_points": false,
            "trades_started": true
        ] as NSDictionary)

        XCTAssertEqual(user.feedback_count, 5)
        XCTAssertEqual(user.feedback_points, 4)
        XCTAssertEqual(user.trades_started, 3)
        XCTAssertEqual(user.getFeedback(), "80%")
    }

    func testTradePostStringJoinsProductIdsAndEncodesDelimiters() {
        let trade = HulaTrade()
        trade.product_id = "prod&1"
        trade.owner_id = "owner=1"
        trade.other_id = "other+1"
        trade.next_bid = "owner"
        trade.status = "pending"
        trade.turn_user_id = "owner=1"
        trade.owner_products = ["p1", "p2"]
        trade.other_products = ["o1"]
        trade.owner_money = 10
        trade.other_money = 5

        let body = trade.get_post_string()
        XCTAssertTrue(body.contains("product_id=prod%261"))
        XCTAssertTrue(body.contains("owner_id=owner%3D1"))
        XCTAssertTrue(body.contains("other_id=other%2B1"))
        XCTAssertTrue(body.contains("owner_products=p1,p2"))
        XCTAssertTrue(body.contains("other_products=o1"))
        XCTAssertFalse(body.contains("owner_products=p1p2"))
        XCTAssertFalse(body.contains("product_id=prod&1"))
        XCTAssertFalse(body.contains("&owner_id=owner=1&"))
    }

    func testTradeMoneyForSideDependsOnViewerRole() {
        let trade = HulaTrade()
        trade.owner_money = 40
        trade.other_money = 15

        XCTAssertEqual(trade.money(forSide: "other", viewerIsOwner: true), 15)
        XCTAssertEqual(trade.money(forSide: "owner", viewerIsOwner: true), 40)
        XCTAssertEqual(trade.money(forSide: "other", viewerIsOwner: false), 40)
        XCTAssertEqual(trade.money(forSide: "owner", viewerIsOwner: false), 15)
    }

    func testProductApplyUploadedImagePadsSlotsAndTrimsTrailingEmpties() {
        let product = HulaProduct()
        product.arrProductPhotoLink = []
        product.productImage = ""

        product.applyUploadedImage(path: "c.jpg", pos: 3)
        XCTAssertEqual(product.arrProductPhotoLink, ["", "", "c.jpg"])
        // First slot is still empty, so hero image stays unset until slot 1 is filled
        // or a later upload finds a non-empty first entry.
        XCTAssertEqual(product.productImage, "")

        product.applyUploadedImage(path: "a.jpg", pos: 1)
        XCTAssertEqual(product.arrProductPhotoLink, ["a.jpg", "", "c.jpg"])
        XCTAssertEqual(product.productImage, "a.jpg")

        product.applyUploadedImage(path: "b.jpg", pos: 2)
        XCTAssertEqual(product.arrProductPhotoLink, ["a.jpg", "b.jpg", "c.jpg"])

        product.applyUploadedImage(path: "ignored.jpg", pos: 0)
        XCTAssertEqual(product.arrProductPhotoLink, ["a.jpg", "b.jpg", "c.jpg"])

        let emptyHero = HulaProduct()
        emptyHero.productImage = ""
        emptyHero.arrProductPhotoLink = []
        emptyHero.applyUploadedImage(path: "solo.jpg", pos: 2)
        XCTAssertEqual(emptyHero.arrProductPhotoLink, ["", "solo.jpg"])
        XCTAssertEqual(emptyHero.productImage, "")
        emptyHero.applyUploadedImage(path: "hero.jpg", pos: 1)
        XCTAssertEqual(emptyHero.productImage, "hero.jpg")
    }

    func testClassifyTradeBucketsCurrentPastAndHidden() {
        let viewer = "me"

        XCTAssertEqual(
            HLDataManager.classifyTrade(
                status: HulaConstants.pending_status,
                ownerId: viewer,
                turnUserId: viewer,
                viewerId: viewer,
                ownerAccepted: false,
                otherAccepted: false,
                otherAgree: true
            ),
            .current
        )

        XCTAssertEqual(
            HLDataManager.classifyTrade(
                status: HulaConstants.pending_status,
                ownerId: viewer,
                turnUserId: "someone-else",
                viewerId: viewer,
                ownerAccepted: false,
                otherAccepted: false,
                otherAgree: true
            ),
            .hidden
        )

        XCTAssertEqual(
            HLDataManager.classifyTrade(
                status: "active",
                ownerId: "other-owner",
                turnUserId: viewer,
                viewerId: viewer,
                ownerAccepted: false,
                otherAccepted: false,
                otherAgree: false
            ),
            .hidden
        )

        XCTAssertEqual(
            HLDataManager.classifyTrade(
                status: HulaConstants.end_status,
                ownerId: viewer,
                turnUserId: viewer,
                viewerId: viewer,
                ownerAccepted: true,
                otherAccepted: true,
                otherAgree: true
            ),
            .past
        )

        XCTAssertEqual(
            HLDataManager.classifyTrade(
                status: HulaConstants.review_status,
                ownerId: "other-owner",
                turnUserId: viewer,
                viewerId: viewer,
                ownerAccepted: false,
                otherAccepted: true,
                otherAgree: true
            ),
            .past
        )

        XCTAssertEqual(
            HLDataManager.classifyTrade(
                status: HulaConstants.cancel_status,
                ownerId: viewer,
                turnUserId: viewer,
                viewerId: viewer,
                ownerAccepted: false,
                otherAccepted: false,
                otherAgree: true
            ),
            .hidden
        )

        XCTAssertEqual(
            HLDataManager.classifyTrade(
                status: "active",
                ownerId: nil,
                turnUserId: viewer,
                viewerId: viewer,
                ownerAccepted: false,
                otherAccepted: false,
                otherAgree: true
            ),
            .hidden
        )
    }

    func testChatDateSectionKeyHandlesShortAndFullDates() {
        XCTAssertNil(CommonUtils.chatDateSectionKey(""))
        XCTAssertEqual(CommonUtils.chatDateSectionKey("2026-07"), "2026-07")
        XCTAssertEqual(
            CommonUtils.chatDateSectionKey("2026-07-27T10:15:00.000Z"),
            "2026-07-27T10"
        )
    }

    func testLocationDisplayNameHandlesMissingParts() {
        XCTAssertEqual(CommonUtils.locationDisplayName(city: nil, country: nil), "")
        XCTAssertEqual(CommonUtils.locationDisplayName(city: "", country: ""), "")
        XCTAssertEqual(CommonUtils.locationDisplayName(city: "Barcelona", country: nil), "Barcelona")
        XCTAssertEqual(CommonUtils.locationDisplayName(city: nil, country: "Spain"), "Spain")
        XCTAssertEqual(CommonUtils.locationDisplayName(city: "Barcelona", country: "Spain"), "Barcelona, Spain")
    }

    func testResetMailPathComponentEncodesUnsafeEmailCharacters() {
        XCTAssertNil(CommonUtils.resetMailPathComponent("a@b"))
        XCTAssertNil(CommonUtils.resetMailPathComponent("   "))
        XCTAssertEqual(
            CommonUtils.resetMailPathComponent("  user+tag@example.com "),
            "user+tag@example.com".addingPercentEncoding(withAllowedCharacters: .urlPathAllowed)
        )
        let spaced = CommonUtils.resetMailPathComponent("user name@example.com")
        XCTAssertNotNil(spaced)
        XCTAssertFalse(spaced!.contains(" "))
    }

    // MARK: - #96 baseline helpers

    func testRelativeDateLabelReturnsEmptyForMissingOrBlankDate() {
        let utils = CommonUtils.sharedInstance
        XCTAssertEqual(utils.relativeDateLabel(fromISO: nil), "")
        XCTAssertEqual(utils.relativeDateLabel(fromISO: ""), "")
    }

    func testRelativeDateLabelReturnsNonEmptyForValidISODate() {
        let utils = CommonUtils.sharedInstance
        let label = utils.relativeDateLabel(fromISO: "2026-07-27T12:00:00.000Z", numericDates: true)
        XCTAssertFalse(label.isEmpty)
    }

    func testClampedTradeIndexPreventsOutOfBounds() {
        let utils = CommonUtils.sharedInstance
        XCTAssertNil(utils.clampedTradeIndex(0, tradeCount: 0))
        XCTAssertEqual(utils.clampedTradeIndex(-1, tradeCount: 3), 0)
        XCTAssertEqual(utils.clampedTradeIndex(0, tradeCount: 3), 0)
        XCTAssertEqual(utils.clampedTradeIndex(2, tradeCount: 3), 2)
        XCTAssertEqual(utils.clampedTradeIndex(9, tradeCount: 3), 2)
    }

    func testProductIdentityPreventsDuplicateCreateTracking() {
        // Mirrors HLMyProductsViewController.newPostModeDesign re-entry guard:
        // complete-profile Done must not append/upload a second product for the same instance.
        var arrayProducts: [HulaProduct] = []
        let newProduct = HulaProduct()
        arrayProducts.append(newProduct)

        let existingIndex = arrayProducts.index(where: { $0 === newProduct })
        XCTAssertEqual(existingIndex, 0)

        let wouldStartSecondCreate = existingIndex == nil
        XCTAssertFalse(wouldStartSecondCreate)
    }

    // MARK: - Novel coverage beyond #95/#96

    func testSearchUserProductSoftParsesMissingOptionalFields() {
        XCTAssertNil(CommonUtils.searchUserProduct(from: ["name": "Ada"] as NSDictionary))

        let partial = CommonUtils.searchUserProduct(from: [
            "_id": "u42",
            "name": "Ada"
        ] as NSDictionary)
        XCTAssertNotNil(partial)
        XCTAssertEqual(partial?.productId, "u42")
        XCTAssertEqual(partial?.productCategoryId, "xx_user")
        XCTAssertEqual(partial?.productDescription, "")
        XCTAssertEqual(partial?.productImage, "")
        XCTAssertTrue(partial!.productName.contains("Ada"))
        XCTAssertTrue(partial!.productName.contains("()"))

        let full = CommonUtils.searchUserProduct(from: [
            "_id": "u7",
            "name": "Grace",
            "nick": "hopper",
            "image": "https://hula.trading/u7.jpg"
        ] as NSDictionary)
        XCTAssertEqual(full?.productDescription, "hopper")
        XCTAssertEqual(full?.productImage, "https://hula.trading/u7.jpg")
        XCTAssertTrue(full!.productName.contains("hopper"))
    }

    func testFeedbackPostStringEncodesDelimitersInComments() {
        let body = CommonUtils.feedbackPostString(
            tradeId: "t+1",
            userId: "u&2",
            comments: "great=deal & more+",
            points: 5
        )
        XCTAssertTrue(body.hasPrefix("trade_id="))
        XCTAssertTrue(body.contains("&user_id="))
        XCTAssertTrue(body.contains("&comments="))
        XCTAssertTrue(body.hasSuffix("&val=5"))
        XCTAssertFalse(body.contains("comments=great=deal & more+"))
        XCTAssertTrue(body.contains(CommonUtils.formEncodedValue("great=deal & more+")))
        XCTAssertTrue(body.contains(CommonUtils.formEncodedValue("t+1")))
        XCTAssertTrue(body.contains(CommonUtils.formEncodedValue("u&2")))
    }

    func testAgreeResponseSucceededGatesOnOkAndObjectBody() {
        XCTAssertFalse(CommonUtils.agreeResponseSucceeded(ok: false, json: ["ok": true]))
        XCTAssertFalse(CommonUtils.agreeResponseSucceeded(ok: true, json: nil))
        XCTAssertFalse(CommonUtils.agreeResponseSucceeded(ok: true, json: "ok"))
        XCTAssertFalse(CommonUtils.agreeResponseSucceeded(ok: true, json: [1, 2]))
        XCTAssertTrue(CommonUtils.agreeResponseSucceeded(ok: true, json: ["status": "ok"] as [String: Any]))
    }

    func testBarterProductIdentityDefaultsMissingTitle() {
        XCTAssertNil(CommonUtils.barterProductIdentity(from: ["title": "Bike"]))
        XCTAssertNil(CommonUtils.barterProductIdentity(from: ["_id": ""]))

        let untitled = CommonUtils.barterProductIdentity(from: ["_id": "p9"])
        XCTAssertEqual(untitled?.id, "p9")
        XCTAssertEqual(untitled?.title, NSLocalizedString("Untitled product", comment: ""))

        let titled = CommonUtils.barterProductIdentity(from: ["_id": "p1", "title": "Lamp"])
        XCTAssertEqual(titled?.id, "p1")
        XCTAssertEqual(titled?.title, "Lamp")
    }

    func testPlayableVideoURLRejectsMissingBlankAndMalformed() {
        XCTAssertNil(CommonUtils.playableVideoURL(videoURLs: [:], tradeId: "t1"))
        XCTAssertNil(CommonUtils.playableVideoURL(videoURLs: ["t1": ""], tradeId: "t1"))
        XCTAssertNil(CommonUtils.playableVideoURL(videoURLs: ["other": "https://hula.trading/v.mp4"], tradeId: "t1"))

        let url = CommonUtils.playableVideoURL(
            videoURLs: ["t1": "https://hula.trading/files/video.mp4"],
            tradeId: "t1"
        )
        XCTAssertEqual(url?.absoluteString, "https://hula.trading/files/video.mp4")
    }

    // MARK: - Novel coverage beyond #97/#98

    func testProductPostStringUsesProductLocationNotUserGPS() {
        let product = HulaProduct()
        product.productId = "prod-1"
        product.productName = "Lamp"
        product.productDescription = "Desk lamp"
        product.productCondition = "good"
        product.productCategory = "Home"
        product.productCategoryId = "cat-1"
        product.productImage = "https://example.com/lamp.jpg"
        product.productOwner = "owner-1"
        product.arrProductPhotoLink = ["https://example.com/lamp.jpg"]
        product.productLocation = CLLocation(latitude: 40.7128, longitude: -74.0060)

        let previousUserLocation = HulaUser.sharedInstance.location
        HulaUser.sharedInstance.location = CLLocation(latitude: 37.7749, longitude: -122.4194)
        defer { HulaUser.sharedInstance.location = previousUserLocation }

        let body = product.getPostString()
        XCTAssertTrue(body.contains("lat=40.7128"), "Edit PUT must keep product lat; got \(body)")
        XCTAssertTrue(body.contains("lng=-74.006"), "Edit PUT must keep product lng; got \(body)")
        XCTAssertFalse(body.contains("lat=37.7749"), "Must not overwrite with user GPS; got \(body)")
        XCTAssertFalse(body.contains("lng=-122.4194"), "Must not overwrite with user GPS; got \(body)")
    }

    func testProductPostStringOmitsZeroCoordinates() {
        let product = HulaProduct()
        product.productName = "Untitled"
        product.productDescription = ""
        product.productCondition = ""
        product.productCategory = ""
        product.productCategoryId = ""
        product.productImage = ""
        product.productOwner = ""
        product.arrProductPhotoLink = []
        product.productLocation = CLLocation(latitude: 0, longitude: 0)

        let previousUserLocation = HulaUser.sharedInstance.location
        HulaUser.sharedInstance.location = CLLocation(latitude: 51.5074, longitude: -0.1278)
        defer { HulaUser.sharedInstance.location = previousUserLocation }

        let body = product.getPostString()
        XCTAssertFalse(body.contains("&lat="), "Unset product location must not send lat; got \(body)")
        XCTAssertFalse(body.contains("&lng="), "Unset product location must not send lng; got \(body)")
    }

    func testSyncFeaturedImageClearsWhenPhotosEmpty() {
        let product = HulaProduct()
        product.productImage = "https://example.com/old.jpg"
        product.arrProductPhotoLink = []
        product.syncFeaturedImageFromPhotos()
        XCTAssertEqual(product.productImage, "")

        let body = product.getPostString()
        XCTAssertTrue(body.contains("image_url="), body)
        XCTAssertFalse(
            body.contains("image_url=" + CommonUtils.formEncodedValue("https://example.com/old.jpg")),
            "Deleted photo must not remain as featured image_url; got \(body)"
        )

        product.arrProductPhotoLink = ["https://example.com/new.jpg"]
        product.syncFeaturedImageFromPhotos()
        XCTAssertEqual(product.productImage, "https://example.com/new.jpg")
    }

    func testIntFromJSONAcceptsWholeAndBridgedNumbers() {
        XCTAssertEqual(CommonUtils.intFromJSON(3), 3)
        XCTAssertEqual(CommonUtils.intFromJSON(NSNumber(value: 7)), 7)
        XCTAssertEqual(CommonUtils.intFromJSON(4.0), 4)
        XCTAssertEqual(CommonUtils.intFromJSON(Float(2)), 2)
        XCTAssertNil(CommonUtils.intFromJSON(true))
        XCTAssertNil(CommonUtils.intFromJSON(false))
        XCTAssertNil(CommonUtils.intFromJSON("3"))
        XCTAssertNil(CommonUtils.intFromJSON(nil))
    }

    func testTradeLoadFromParsesBridgedUnreadCounts() {
        let trade = HulaTrade()
        trade.loadFrom(dict: [
            "_id": "t1",
            "owner_unread": NSNumber(value: 2),
            "other_unread": 5.0
        ] as NSDictionary)
        XCTAssertEqual(trade.owner_unread, 2)
        XCTAssertEqual(trade.other_unread, 5)

        trade.loadFrom(dict: [
            "_id": "t2",
            "owner_unread": true,
            "other_unread": "1"
        ] as NSDictionary)
        XCTAssertEqual(trade.owner_unread, 0)
        XCTAssertEqual(trade.other_unread, 0)
    }

    // MARK: - Novel coverage beyond #99/#100

    /// Profile/settings PUT must not send blank optional credentials after cold start.
    func testUserPostStringOmitsEmptyOptionalCredentials() {
        let user = HulaUser()
        user.userEmail = "a@b.com"
        user.userName = "Ann"
        user.userBio = ""
        user.userNick = "ann"
        user.userPhotoURL = ""
        user.twToken = ""
        user.liToken = ""
        user.fbToken = ""
        user.deviceId = ""
        user.zip = ""
        user.maxTrades = 2

        let body = user.getPostString()
        XCTAssertTrue(body.contains("email=a@b.com"), body)
        XCTAssertTrue(body.contains("max_trades=2"), body)
        XCTAssertFalse(body.contains("twtoken="), "Empty twtoken must be omitted; got \(body)")
        XCTAssertFalse(body.contains("litoken="), "Empty litoken must be omitted; got \(body)")
        XCTAssertFalse(body.contains("fbtoken="), "Empty fbtoken must be omitted; got \(body)")
        XCTAssertFalse(body.contains("push_device_id="), "Empty push id must be omitted; got \(body)")
        XCTAssertFalse(body.contains("&zip="), "Empty zip must be omitted; got \(body)")
        XCTAssertFalse(body.contains("&image="), "Empty image must be omitted; got \(body)")
    }

    func testUserPostStringIncludesNonEmptyOptionalCredentials() {
        let user = HulaUser()
        user.userEmail = "a@b.com"
        user.userName = "Ann"
        user.userBio = "hi"
        user.userNick = "ann"
        user.userPhotoURL = "https://example.com/u.jpg"
        user.twToken = "tw"
        user.liToken = "li"
        user.fbToken = "fb"
        user.deviceId = "device-9"
        user.zip = "10001"
        user.maxTrades = 3

        let body = user.getPostString()
        XCTAssertTrue(body.contains("twtoken=tw"), body)
        XCTAssertTrue(body.contains("litoken=li"), body)
        XCTAssertTrue(body.contains("fbtoken=fb"), body)
        XCTAssertTrue(body.contains("push_device_id=device-9"), body)
        XCTAssertTrue(body.contains("zip=10001"), body)
        XCTAssertTrue(body.contains("image=" + CommonUtils.formEncodedValue("https://example.com/u.jpg")), body)
    }

    func testUserPopulateAcceptsAlternateTokenAndPushKeys() {
        let user = HulaUser()
        user.populate(with: [
            "_id": "u1",
            "fbtoken": "fb-alt",
            "twtoken": "tw-alt",
            "litoken": "li-alt",
            "push_device_id": "push-1",
            "zip": "90210"
        ] as NSDictionary)
        XCTAssertEqual(user.fbToken, "fb-alt")
        XCTAssertEqual(user.twToken, "tw-alt")
        XCTAssertEqual(user.liToken, "li-alt")
        XCTAssertEqual(user.deviceId, "push-1")
        XCTAssertEqual(user.zip, "90210")
    }

    func testBoolFromJSONAcceptsBoolAndZeroOne() {
        XCTAssertEqual(CommonUtils.boolFromJSON(true), true)
        XCTAssertEqual(CommonUtils.boolFromJSON(false), false)
        XCTAssertEqual(CommonUtils.boolFromJSON(NSNumber(value: true)), true)
        XCTAssertEqual(CommonUtils.boolFromJSON(NSNumber(value: false)), false)
        XCTAssertEqual(CommonUtils.boolFromJSON(NSNumber(value: 1)), true)
        XCTAssertEqual(CommonUtils.boolFromJSON(NSNumber(value: 0)), false)
        XCTAssertEqual(CommonUtils.boolFromJSON(1), true)
        XCTAssertEqual(CommonUtils.boolFromJSON(0), false)
        XCTAssertNil(CommonUtils.boolFromJSON(NSNumber(value: 2)))
        XCTAssertNil(CommonUtils.boolFromJSON(NSNumber(value: -1)))
        XCTAssertNil(CommonUtils.boolFromJSON("true"))
        XCTAssertNil(CommonUtils.boolFromJSON(nil))
    }

    func testTradeLoadFromParsesBridgedAcceptanceFlags() {
        let trade = HulaTrade()
        trade.loadFrom(dict: [
            "_id": "t1",
            "owner_accepted": NSNumber(value: 1),
            "other_accepted": 0,
            "other_agree": true,
            "owner_ready": NSNumber(value: false),
            "other_ready": NSNumber(value: 1)
        ] as NSDictionary)
        XCTAssertTrue(trade.owner_accepted)
        XCTAssertFalse(trade.other_accepted)
        XCTAssertTrue(trade.other_agree)
        XCTAssertFalse(trade.owner_ready)
        XCTAssertTrue(trade.other_ready)

        trade.loadFrom(dict: [
            "_id": "t2",
            "owner_accepted": NSNumber(value: 2),
            "other_accepted": "yes",
            "other_agree": NSNumber(value: -1)
        ] as NSDictionary)
        XCTAssertFalse(trade.owner_accepted)
        XCTAssertFalse(trade.other_accepted)
        // malformed other_agree leaves prior value unchanged (same soft-parse pattern as money)
        XCTAssertTrue(trade.other_agree)
    }

    func testNotificationAtIndexIsBoundsSafe() {
        let manager = HLDataManager.sharedInstance
        let previous = manager.arrNotifications
        defer { manager.arrNotifications = previous }

        manager.arrNotifications = NSMutableArray()
        XCTAssertNil(manager.notification(at: 0))
        XCTAssertNil(manager.notification(at: -1))

        manager.arrNotifications.add(["_id": "n1", "type": "start"] as NSDictionary)
        XCTAssertNotNil(manager.notification(at: 0))
        XCTAssertNil(manager.notification(at: 1))
        XCTAssertEqual(manager.notification(at: 0)?["_id"] as? String, "n1")
    }

    // MARK: - Novel coverage beyond #101/#100/#102

    /// getTrades must soft-parse 0/1 acceptance flags and skip malformed rows without crashing.
    func testPartitionTradesHidesAcceptedRoomsWithBridgedBoolFlags() {
        let me = "me"
        let trades: [NSDictionary] = [
            [
                "_id": "active-open",
                "status": "active",
                "owner_id": me,
                "turn_user_id": me,
                "owner_accepted": 0,
                "other_accepted": 0,
                "other_agree": 1
            ],
            [
                "_id": "owner-accepted",
                "status": "active",
                "owner_id": me,
                "turn_user_id": me,
                "owner_accepted": NSNumber(value: 1),
                "other_accepted": 0,
                "other_agree": true
            ],
            [
                "_id": "other-declined",
                "status": "active",
                "owner_id": "seller",
                "turn_user_id": me,
                "owner_accepted": false,
                "other_accepted": 0,
                "other_agree": NSNumber(value: 0)
            ],
            [
                "_id": "ended",
                "status": HulaConstants.end_status,
                "owner_id": me,
                "turn_user_id": me,
                "owner_accepted": true,
                "other_accepted": true,
                "other_agree": true
            ],
            [
                "_id": "malformed-owner",
                "status": "active",
                "owner_id": NSNull(),
                "turn_user_id": me
            ]
        ]

        let partitioned = HLDataManager.partitionTrades(trades, userId: me)
        XCTAssertEqual(partitioned.all.count, 5)
        XCTAssertEqual(partitioned.current.count, 1)
        XCTAssertEqual(partitioned.current.first?.object(forKey: "_id") as? String, "active-open")
        XCTAssertEqual(partitioned.past.count, 1)
        XCTAssertEqual(partitioned.past.first?.object(forKey: "_id") as? String, "ended")
    }

    func testMyRoomsFullUsesPublishedCurrentCount() {
        let user = HulaUser.sharedInstance
        let previousMax = user.maxTrades
        let previousId = user.userId
        let dm = HLDataManager.sharedInstance
        let previousAll = dm.arrTrades
        let previousCurrent = dm.arrCurrentTrades
        let previousPast = dm.arrPastTrades
        defer {
            user.maxTrades = previousMax
            user.userId = previousId
            dm.arrTrades = previousAll
            dm.arrCurrentTrades = previousCurrent
            dm.arrPastTrades = previousPast
        }

        user.userId = "me"
        user.maxTrades = 2
        let trades: [NSDictionary] = [
            [
                "_id": "r1",
                "status": "active",
                "owner_id": "me",
                "turn_user_id": "me",
                "owner_accepted": false,
                "other_accepted": false,
                "other_agree": true
            ],
            [
                "_id": "r2",
                "status": "active",
                "owner_id": "me",
                "turn_user_id": "me",
                "owner_accepted": false,
                "other_accepted": false,
                "other_agree": true
            ]
        ]
        let partitioned = HLDataManager.partitionTrades(trades, userId: "me")
        dm.arrTrades = partitioned.all
        dm.arrCurrentTrades = partitioned.current
        dm.arrPastTrades = partitioned.past
        XCTAssertTrue(dm.myRoomsFull())

        dm.arrCurrentTrades = Array(partitioned.current.prefix(1))
        XCTAssertFalse(dm.myRoomsFull())
    }

    func testAmITradingWithSoftParsesParticipantIds() {
        let dm = HLDataManager.sharedInstance
        let previous = dm.arrCurrentTrades
        defer { dm.arrCurrentTrades = previous }

        dm.arrCurrentTrades = [
            [
                "_id": "t1",
                "owner_id": "alice",
                "other_id": NSNull()
            ] as NSDictionary,
            [
                "_id": "t2",
                "owner_id": "bob",
                "other_id": "carol"
            ] as NSDictionary
        ]
        XCTAssertTrue(dm.amITradingWith("alice"))
        XCTAssertTrue(dm.amITradingWith("carol"))
        XCTAssertFalse(dm.amITradingWith("dave"))
    }

    /// UserData.plist must round-trip optional credentials across cold start.
    func testUserSessionCredentialSnapshotIncludesOptionalFields() {
        let user = HulaUser()
        user.zip = "10001"
        user.fbToken = "fb"
        user.twToken = "tw"
        user.liToken = "li"
        user.deviceId = "device-1"
        user.status = "active"

        let snapshot = HLDataManager.userSessionCredentialSnapshot(from: user)
        XCTAssertEqual(snapshot["zip"], "10001")
        XCTAssertEqual(snapshot["fbToken"], "fb")
        XCTAssertEqual(snapshot["twToken"], "tw")
        XCTAssertEqual(snapshot["liToken"], "li")
        XCTAssertEqual(snapshot["deviceId"], "device-1")
        XCTAssertEqual(snapshot["status"], "active")
    }

    func testApplyUserSessionCredentialsAcceptsAlternateKeys() {
        let user = HulaUser()
        HLDataManager.applyUserSessionCredentials(to: user, from: [
            "zip": "90210",
            "status": "verified",
            "fbtoken": "fb-alt",
            "tw_token": "tw-alt",
            "litoken": "li-alt",
            "push_device_id": "push-9"
        ] as NSDictionary)
        XCTAssertEqual(user.zip, "90210")
        XCTAssertEqual(user.status, "verified")
        XCTAssertEqual(user.fbToken, "fb-alt")
        XCTAssertEqual(user.twToken, "tw-alt")
        XCTAssertEqual(user.liToken, "li-alt")
        XCTAssertEqual(user.deviceId, "push-9")
    }

    func testResolvedFacebookTokenFallsBackToLoginToken() {
        XCTAssertEqual(
            HLDataManager.resolvedFacebookToken(currentFbToken: "kept", loginToken: "login"),
            "kept"
        )
        XCTAssertEqual(
            HLDataManager.resolvedFacebookToken(currentFbToken: "", loginToken: "login-fb"),
            "login-fb"
        )
    }

    func testUpdateUserFromDictRestoresCredentialsAndSoftMaxTrades() {
        let user = HulaUser.sharedInstance
        let previousZip = user.zip
        let previousFb = user.fbToken
        let previousTw = user.twToken
        let previousLi = user.liToken
        let previousDevice = user.deviceId
        let previousStatus = user.status
        let previousMax = user.maxTrades
        let previousNum = user.numProducts
        let previousId = user.userId
        defer {
            user.zip = previousZip
            user.fbToken = previousFb
            user.twToken = previousTw
            user.liToken = previousLi
            user.deviceId = previousDevice
            user.status = previousStatus
            user.maxTrades = previousMax
            user.numProducts = previousNum
            user.userId = previousId
        }

        user.logout()
        HLDataManager.sharedInstance.updateUserFromDict(dict: [
            "_id": "user-42",
            "max_trades": NSNumber(value: 5.0),
            "numProducts": 7,
            "zip": "30301",
            "fb_token": "fb-from-api",
            "twtoken": "tw-from-api",
            "liToken": "li-from-api",
            "deviceId": "dev-from-plist",
            "status": "ok"
        ] as NSDictionary)

        XCTAssertEqual(user.userId, "user-42")
        XCTAssertEqual(user.maxTrades, 5)
        XCTAssertEqual(user.numProducts, 7)
        XCTAssertEqual(user.zip, "30301")
        XCTAssertEqual(user.fbToken, "fb-from-api")
        XCTAssertEqual(user.twToken, "tw-from-api")
        XCTAssertEqual(user.liToken, "li-from-api")
        XCTAssertEqual(user.deviceId, "dev-from-plist")
        XCTAssertEqual(user.status, "ok")

        // Bool must not collapse into max_trades=1.
        let maxBeforeBool = user.maxTrades
        HLDataManager.sharedInstance.updateUserFromDict(dict: [
            "max_trades": true
        ] as NSDictionary)
        XCTAssertEqual(user.maxTrades, maxBeforeBool)
    }

    // MARK: - Beyond #103/#104: categories, session clear, room count, soft trade lookup

    func testCategoriesFromJSONBuildsNewArray() {
        let json: [Any] = [
            ["name": "CLOTHING", "icon": "icon_cat_clothing", "num_products": 3],
            ["name": "SPORTS", "icon": "icon_cat_sport", "num_products": 1]
        ]
        let categories = HLDataManager.categories(from: json)
        XCTAssertEqual(categories.count, 2)
        let first = categories.object(at: 0) as? [String: Any]
        XCTAssertEqual(first?["name"] as? String, "CLOTHING")
    }

    func testCategoriesFromNilOrMalformedIsEmpty() {
        XCTAssertEqual(HLDataManager.categories(from: nil).count, 0)
        XCTAssertEqual(HLDataManager.categories(from: ["not": "an array"]).count, 0)
        XCTAssertEqual(HLDataManager.categories(from: "string").count, 0)
    }

    func testClearSessionCachesDropsTradesAndNotifications() {
        let dm = HLDataManager.sharedInstance
        let previousTrades = dm.arrTrades
        let previousCurrent = dm.arrCurrentTrades
        let previousPast = dm.arrPastTrades
        let previousNotes = dm.arrNotifications
        let previousPending = dm.numNotificationsPending
        let previousLoading = dm.isLoadingNotifications
        let previousSwap = dm.isInSwapVC
        defer {
            dm.arrTrades = previousTrades
            dm.arrCurrentTrades = previousCurrent
            dm.arrPastTrades = previousPast
            dm.arrNotifications = previousNotes
            dm.numNotificationsPending = previousPending
            dm.isLoadingNotifications = previousLoading
            dm.isInSwapVC = previousSwap
        }

        dm.arrTrades = [["_id": "t1"] as NSDictionary]
        dm.arrCurrentTrades = [["_id": "t1", "owner_id": "u1", "other_id": "u2"] as NSDictionary]
        dm.arrPastTrades = [["_id": "t0"] as NSDictionary]
        dm.arrNotifications = [["_id": "n1"] as NSDictionary]
        dm.numNotificationsPending = 4
        dm.isLoadingNotifications = true
        dm.isInSwapVC = true

        dm.clearSessionCaches()

        XCTAssertEqual(dm.arrTrades.count, 0)
        XCTAssertEqual(dm.arrCurrentTrades.count, 0)
        XCTAssertEqual(dm.arrPastTrades.count, 0)
        XCTAssertEqual(dm.arrNotifications.count, 0)
        XCTAssertEqual(dm.numNotificationsPending, 0)
        XCTAssertFalse(dm.isLoadingNotifications)
        XCTAssertFalse(dm.isInSwapVC)
        XCTAssertFalse(dm.amITradingWith("u1"))
        XCTAssertFalse(dm.myRoomsFull())
    }

    func testTradeRoomCountNilSafe() {
        XCTAssertEqual(HLDashboardViewController.tradeRoomCount(tradeCount: nil, maxTrades: 3), 3)
        XCTAssertEqual(HLDashboardViewController.tradeRoomCount(tradeCount: 0, maxTrades: 3), 3)
        XCTAssertEqual(HLDashboardViewController.tradeRoomCount(tradeCount: 5, maxTrades: 3), 5)
        XCTAssertEqual(HLDashboardViewController.tradeRoomCount(tradeCount: 2, maxTrades: 0), 2)
    }

    /// Malformed participant/_id rows must not crash when opening an existing room.
    func testGetTradeWithSoftParsesParticipantIdsAndAgreeFlags() {
        let dm = HLDataManager.sharedInstance
        let user = HulaUser.sharedInstance
        let previousCurrent = dm.arrCurrentTrades
        let previousAll = dm.arrTrades
        let previousId = user.userId
        defer {
            dm.arrCurrentTrades = previousCurrent
            dm.arrTrades = previousAll
            user.userId = previousId
        }
        user.userId = "me"

        dm.arrCurrentTrades = [
            [
                "_id": "cur-1",
                "owner_id": NSNull(),
                "other_id": "carol"
            ] as NSDictionary,
            [
                "_id": "cur-2",
                "owner_id": "alice",
                "other_id": "bob"
            ] as NSDictionary
        ]
        dm.arrTrades = [
            [
                "_id": "offer-1",
                "owner_id": "dave",
                "other_id": "me",
                "other_agree": 0,
                "status": HulaConstants.sent_status
            ] as NSDictionary,
            [
                "_id": "offer-bad",
                "owner_id": "erin",
                "other_id": "me",
                "other_agree": true,
                "status": HulaConstants.sent_status
            ] as NSDictionary,
            [
                "_id": NSNull(),
                "owner_id": "frank",
                "other_id": "me",
                "other_agree": 0,
                "status": HulaConstants.pending_status
            ] as NSDictionary
        ]

        XCTAssertEqual(dm.getTradeWith("carol"), "cur-1")
        XCTAssertEqual(dm.getTradeWith("alice"), "cur-2")
        XCTAssertEqual(dm.getTradeWith("dave"), "offer-1")
        XCTAssertEqual(dm.getTradeWith("erin"), "")
        XCTAssertEqual(dm.getTradeWith("frank"), "")
        XCTAssertEqual(dm.getTradeWith("missing"), "")
    }

    /// Offered-trade detection must tolerate NSNull ids and require live status + other_id.
    func testAmIOfferedToTradeWithSoftParsesStatusAndAgreeFlags() {
        let dm = HLDataManager.sharedInstance
        let user = HulaUser.sharedInstance
        let previousCurrent = dm.arrCurrentTrades
        let previousAll = dm.arrTrades
        let previousId = user.userId
        defer {
            dm.arrCurrentTrades = previousCurrent
            dm.arrTrades = previousAll
            user.userId = previousId
        }
        user.userId = "me"

        dm.arrCurrentTrades = [
            [
                "_id": "cur-pending",
                "other_id": "peer-a",
                "status": HulaConstants.pending_status
            ] as NSDictionary,
            [
                "_id": "cur-null",
                "other_id": NSNull(),
                "status": HulaConstants.pending_status
            ] as NSDictionary
        ]
        dm.arrTrades = [
            [
                "_id": "offer-open",
                "owner_id": "peer-b",
                "other_id": "me",
                "other_agree": 0,
                "status": HulaConstants.pending_status
            ] as NSDictionary,
            [
                "_id": "offer-closed",
                "owner_id": "peer-c",
                "other_id": "me",
                "other_agree": 1,
                "status": HulaConstants.pending_status
            ] as NSDictionary,
            [
                "_id": "offer-nostatus",
                "owner_id": "peer-d",
                "other_agree": 0
            ] as NSDictionary
        ]

        XCTAssertTrue(dm.amIOfferedToTradeWith("peer-a"))
        XCTAssertTrue(dm.amIOfferedToTradeWith("peer-b"))
        XCTAssertFalse(dm.amIOfferedToTradeWith("peer-c"))
        XCTAssertFalse(dm.amIOfferedToTradeWith("peer-d"))
        XCTAssertFalse(dm.amIOfferedToTradeWith("nobody"))
    }

    // MARK: - Beyond #105/#106: notifications, profile expiry, push gate, duplicate trade, search

    func testNotificationsLoadingFlagClearsOnSuccess() {
        XCTAssertFalse(HLDataManager.isLoadingNotifications(afterResponseReceived: true))
    }

    func testNotificationsLoadingFlagClearsOnFailure() {
        // Previously only the success path cleared the flag, so a failed GET left
        // isLoadingNotifications == true and checkIfNotificationsLoaded looped forever.
        XCTAssertFalse(HLDataManager.isLoadingNotifications(afterResponseReceived: false))
    }

    func testNotificationsPayloadFiltersDeletedAndCountsUnread() {
        let json: [Any] = [
            ["_id": "1", "status": "active", "is_read": 0],
            ["_id": "2", "status": "deleted", "is_read": 0],
            ["_id": "3", "status": "active", "is_read": 1],
            ["_id": "4", "status": "active", "is_read": NSNumber(value: 0)]
        ]
        let payload = HLDataManager.notificationsPayload(from: json)
        XCTAssertEqual(payload.items.count, 3)
        XCTAssertEqual(payload.pending, 2)
    }

    func testNotificationsPayloadHandlesNilAndMalformed() {
        let empty = HLDataManager.notificationsPayload(from: nil)
        XCTAssertEqual(empty.items.count, 0)
        XCTAssertEqual(empty.pending, 0)

        let bad = HLDataManager.notificationsPayload(from: ["not": "an array"])
        XCTAssertEqual(bad.items.count, 0)
        XCTAssertEqual(bad.pending, 0)
    }

    func testCanPublishLiveBarterRequiresBothFetches() {
        XCTAssertFalse(HLBarterScreenViewController.canPublishLiveBarter(
            ownerFetchFinished: false, otherFetchFinished: false))
        XCTAssertFalse(HLBarterScreenViewController.canPublishLiveBarter(
            ownerFetchFinished: true, otherFetchFinished: false))
        XCTAssertFalse(HLBarterScreenViewController.canPublishLiveBarter(
            ownerFetchFinished: false, otherFetchFinished: true))
        XCTAssertTrue(HLBarterScreenViewController.canPublishLiveBarter(
            ownerFetchFinished: true, otherFetchFinished: true))
    }

    func testProductIdsForLivePublishFallsBackWhenFetchFailed() {
        let local = ["local-a"]
        let fallback = ["trade-a", "trade-b", ""]
        let ids = HLBarterScreenViewController.productIdsForLivePublish(
            fetchSucceeded: false,
            localProductIds: local,
            fallbackTradeIds: fallback
        )
        XCTAssertEqual(ids, ["trade-a", "trade-b"])
    }

    func testProductIdsForLivePublishUsesLocalWhenFetchSucceeded() {
        let local = ["local-a", "local-b"]
        let fallback = ["trade-a"]
        let ids = HLBarterScreenViewController.productIdsForLivePublish(
            fetchSucceeded: true,
            localProductIds: local,
            fallbackTradeIds: fallback
        )
        XCTAssertEqual(ids, ["local-a", "local-b"])
    }

    func testExpiredTokenAlertOnlyForMissingUserOnSuccess() {
        XCTAssertTrue(HLProfileViewController.shouldPresentExpiredTokenAlert(
            httpOk: true, hasUserObject: false))
        XCTAssertFalse(HLProfileViewController.shouldPresentExpiredTokenAlert(
            httpOk: true, hasUserObject: true))
        XCTAssertFalse(HLProfileViewController.shouldPresentExpiredTokenAlert(
            httpOk: false, hasUserObject: false))
        XCTAssertFalse(HLProfileViewController.shouldPresentExpiredTokenAlert(
            httpOk: false, hasUserObject: true))
    }

    func testAddToTradeNextStepPrefersExistingRoomOverBlankButtonTitle() {
        // Options sheet calls addToTradeAction(UIButton()) with no title — must still
        // open the existing room when already trading instead of posting a duplicate.
        let openExisting = HLProductDetailViewController.addToTradeNextStep(
            isLoggedIn: true,
            alreadyTradingWithOwner: true,
            pendingInboundOffer: false,
            numProducts: 2,
            roomsFull: false
        )
        if case .openExistingTrade = openExisting {} else {
            XCTFail("expected openExistingTrade when already trading")
        }

        let confirm = HLProductDetailViewController.addToTradeNextStep(
            isLoggedIn: true,
            alreadyTradingWithOwner: false,
            pendingInboundOffer: false,
            numProducts: 2,
            roomsFull: false
        )
        if case .alertConfirmNewTrade = confirm {} else {
            XCTFail("expected alertConfirmNewTrade for a new trade")
        }

        let login = HLProductDetailViewController.addToTradeNextStep(
            isLoggedIn: false,
            alreadyTradingWithOwner: false,
            pendingInboundOffer: false,
            numProducts: 0,
            roomsFull: false
        )
        if case .requireLogin = login {} else {
            XCTFail("expected requireLogin when logged out")
        }

        let noProducts = HLProductDetailViewController.addToTradeNextStep(
            isLoggedIn: true,
            alreadyTradingWithOwner: false,
            pendingInboundOffer: false,
            numProducts: 0,
            roomsFull: false
        )
        if case .alertNoProducts = noProducts {} else {
            XCTFail("expected alertNoProducts when inventory is empty")
        }

        let roomsFull = HLProductDetailViewController.addToTradeNextStep(
            isLoggedIn: true,
            alreadyTradingWithOwner: false,
            pendingInboundOffer: false,
            numProducts: 1,
            roomsFull: true
        )
        if case .alertRoomsFull = roomsFull {} else {
            XCTFail("expected alertRoomsFull when rooms are capped")
        }
    }

    func testPortraitNavigationControllerFindsNestedPortraitShell() {
        let app = AppDelegate()
        let portrait = HulaPortraitNavigationController()
        let tab = UITabBarController()
        tab.viewControllers = [UINavigationController(rootViewController: UIViewController()), portrait]
        tab.selectedIndex = 1

        XCTAssertTrue(app.portraitNavigationController(from: portrait) === portrait)
        XCTAssertTrue(app.portraitNavigationController(from: tab) === portrait)
        XCTAssertNil(app.portraitNavigationController(from: nil))
        XCTAssertNil(app.portraitNavigationController(from: UIViewController()))
    }

    func testAutocompleteKeywordsSoftParsesAndSeeds() {
        let json: [String: Any] = [
            "keywords": [
                ["keyword": "bike"],
                ["keyword": "bike"], // duplicate of seed skipped below via seed check after first
                ["keyword": "bicycle"],
                ["not_a_keyword": true],
                "string-row",
                ["keyword": NSNull()]
            ]
        ]
        let keywords = CommonUtils.autocompleteKeywords(from: json, seed: "bike")
        XCTAssertEqual(keywords, ["bike", "bicycle"])

        XCTAssertEqual(CommonUtils.autocompleteKeywords(from: nil, seed: "hat"), ["hat"])
        XCTAssertEqual(CommonUtils.autocompleteKeywords(from: ["keywords": "bad"], seed: "hat"), ["hat"])
    }

    func testProductPopulateParsesBridgedTradingCount() {
        let product = HulaProduct()
        product.populate(with: [
            "trading_count": NSNumber(value: 4)
        ] as NSDictionary)
        XCTAssertEqual(product.trading_count, 4)

        let before = product.trading_count
        product.populate(with: [
            "trading_count": true
        ] as NSDictionary)
        XCTAssertEqual(product.trading_count, before)
    }

    // MARK: - Beyond #107/#108: camera main-thread hops, album soft-parse, Facebook deep-link

    func testCustomCameraUIUpdateRunsInlineOnMainThread() {
        var ran = false
        HLCustomCameraViewController.performCameraUIUpdate {
            XCTAssertTrue(Thread.isMainThread)
            ran = true
        }
        XCTAssertTrue(ran)
    }

    func testPictureSelectUIUpdateRunsInlineOnMainThread() {
        var ran = false
        HLPictureSelectViewController.performCameraUIUpdate {
            XCTAssertTrue(Thread.isMainThread)
            ran = true
        }
        XCTAssertTrue(ran)
    }

    func testProductPictureEditUIUpdateRunsInlineOnMainThread() {
        var ran = false
        HLProductPictureEditViewController.performCameraUIUpdate {
            XCTAssertTrue(Thread.isMainThread)
            ran = true
        }
        XCTAssertTrue(ran)
    }

    func testCameraUIUpdateHopsFromBackgroundThread() {
        let expectation = self.expectation(description: "camera UI hops to main")
        DispatchQueue.global(qos: .userInitiated).async {
            HLCustomCameraViewController.performCameraUIUpdate {
                XCTAssertTrue(Thread.isMainThread)
                expectation.fulfill()
            }
        }
        waitForExpectations(timeout: 2.0, handler: nil)
    }

    func testPhotoLibraryImageMediaTypesAreImagesOnly() {
        let types = CommonUtils.photoLibraryImageMediaTypes()
        XCTAssertEqual(types, ["public.image"])
        XCTAssertFalse(types.contains("public.movie"))
    }

    func testPickedOriginalImageSoftParsesInfoDictionary() {
        XCTAssertNil(CommonUtils.pickedOriginalImage(from: [:]))
        XCTAssertNil(CommonUtils.pickedOriginalImage(from: [
            UIImagePickerControllerOriginalImage: "not-an-image"
        ]))
        let image = UIImage()
        let picked = CommonUtils.pickedOriginalImage(from: [
            UIImagePickerControllerOriginalImage: image
        ])
        XCTAssertTrue(picked === image)
    }

    func testFacebookSourceApplicationSoftReadsOptions() {
        XCTAssertNil(AppDelegate.facebookSourceApplication(from: [:]))
        let source = AppDelegate.facebookSourceApplication(from: [
            .sourceApplication: "com.facebook.Facebook"
        ])
        XCTAssertEqual(source, "com.facebook.Facebook")
    }

    // MARK: - Product form body and complete-profile title wipe (#110)

    func testProductFormPostStringDoesNotSplitOnAmpersandInTitle() {
        let body = CommonUtils.productFormPostString(
            title: "Toys & Games",
            description: "Fun=stuff",
            condition: "used",
            categoryId: "cat-1",
            imagesCSV: "a.jpg,b.jpg",
            latitude: 1.5,
            longitude: -2.5
        )

        // A naive split on '&' must still yield exactly the expected keys.
        let pairs = body.components(separatedBy: "&")
        XCTAssertEqual(pairs.count, 7)
        XCTAssertTrue(pairs[0].hasPrefix("title="))
        XCTAssertTrue(pairs[1].hasPrefix("description="))
        XCTAssertTrue(pairs[2].hasPrefix("condition="))
        XCTAssertTrue(pairs[3].hasPrefix("category_id="))
        XCTAssertTrue(pairs[4].hasPrefix("images="))
        XCTAssertEqual(pairs[5], "lat=1.5")
        XCTAssertEqual(pairs[6], "lng=-2.5")

        // urlHostAllowed would leave the title ampersand unescaped and create a bogus field.
        XCTAssertFalse(body.contains("title=Toys "))
        XCTAssertTrue(body.contains("%26"))
    }

    func testResolvedProductFieldsKeepsExistingTitleWhenFieldBlank() {
        let resolved = HLCompleteProductProfileViewController.resolvedProductFields(
            titleField: "",
            descriptionField: "Still a great item",
            existingTitle: "Untitled product",
            existingDescription: ""
        )
        XCTAssertEqual(resolved.title, "Untitled product")
        XCTAssertEqual(resolved.description, "Still a great item")
    }

    func testResolvedProductFieldsUsesTypedTitle() {
        let resolved = HLCompleteProductProfileViewController.resolvedProductFields(
            titleField: "  Bike  ",
            descriptionField: "  lightly used  ",
            existingTitle: "Untitled product",
            existingDescription: "old"
        )
        XCTAssertEqual(resolved.title, "Bike")
        XCTAssertEqual(resolved.description, "lightly used")
    }

    func testResolvedProductFieldsFallsBackToUntitledWhenNoTitleAnywhere() {
        let resolved = HLCompleteProductProfileViewController.resolvedProductFields(
            titleField: nil,
            descriptionField: "desc",
            existingTitle: nil,
            existingDescription: nil
        )
        XCTAssertEqual(resolved.title, NSLocalizedString("Untitled product", comment: ""))
        XCTAssertEqual(resolved.description, "desc")
    }

    // MARK: - Trade chat segue configuration (#110)

    func testChatConfigurationSetsTradeIdWhenChatMissing() {
        let config = HLSwappViewController.chatConfiguration(from: [
            "_id": "trade-abc"
        ] as NSDictionary)
        XCTAssertEqual(config.tradeId, "trade-abc")
        XCTAssertEqual(config.chat.count, 0)
    }

    func testChatConfigurationSetsTradeIdWhenChatNullTyped() {
        let config = HLSwappViewController.chatConfiguration(from: [
            "_id": "trade-xyz",
            "chat": NSNull()
        ] as NSDictionary)
        XCTAssertEqual(config.tradeId, "trade-xyz")
        XCTAssertEqual(config.chat.count, 0)
    }

    func testChatConfigurationPreservesExistingMessages() {
        let message: NSDictionary = ["user_id": "u1", "message": "hi", "date": "2026-01-01T00:00:00.000Z"]
        let config = HLSwappViewController.chatConfiguration(from: [
            "_id": "trade-1",
            "chat": [message]
        ] as NSDictionary)
        XCTAssertEqual(config.tradeId, "trade-1")
        XCTAssertEqual(config.chat.count, 1)
        XCTAssertEqual(config.chat[0].object(forKey: "message") as? String, "hi")
    }

    // MARK: - Soft network JSON and chat/feedback guards (beyond #109/#110)

    func testJsonObjectParsesValidPayload() {
        let data = "{\"ok\":true,\"n\":2}".data(using: .utf8)!
        let json = HLDataManager.jsonObject(from: data) as? [String: Any]
        XCTAssertEqual(json?["ok"] as? Bool, true)
        XCTAssertEqual(json?["n"] as? Int, 2)
    }

    func testJsonObjectRejectsHTMLAndEmptyBodies() {
        let html = "<html>gateway timeout</html>".data(using: .utf8)!
        XCTAssertNil(HLDataManager.jsonObject(from: html))
        XCTAssertNil(HLDataManager.jsonObject(from: Data()))
        let truncated = "{not-json".data(using: .utf8)!
        XCTAssertNil(HLDataManager.jsonObject(from: truncated))
    }

    func testChatRequestURLRejectsBlankTradeId() {
        XCTAssertNil(ChatViewController.chatRequestURL(apiBase: "https://hula.trading/api/", tradeId: ""))
        XCTAssertNil(ChatViewController.chatRequestURL(apiBase: "https://hula.trading/api/", tradeId: "   "))
        XCTAssertEqual(
            ChatViewController.chatRequestURL(apiBase: "https://hula.trading/api/", tradeId: " trade-1 "),
            "https://hula.trading/api/trades/trade-1/chat"
        )
        XCTAssertEqual(
            ChatViewController.chatRequestURL(apiBase: "https://hula.trading/api/", tradeId: "t&1/2"),
            "https://hula.trading/api/trades/t%261%2F2/chat"
        )
    }

    func testFeedbackTradeRateLabelAcceptsBridgedIntegerScores() {
        // Whole-number JSON bridges as Int/NSNumber; `as? Float` would yield "-" here.
        XCTAssertEqual(
            CommonUtils.feedbackTradeRateLabel(points: 9 as Int, count: 10 as Int),
            "90%"
        )
        XCTAssertEqual(
            CommonUtils.feedbackTradeRateLabel(points: NSNumber(value: 3), count: NSNumber(value: 4)),
            "75%"
        )
        XCTAssertEqual(CommonUtils.feedbackTradeRateLabel(points: 1, count: 0), "-")
        XCTAssertEqual(CommonUtils.feedbackTradeRateLabel(points: nil, count: 2), "-")
        XCTAssertEqual(CommonUtils.feedbackTradeRateLabel(points: true, count: 1), "-")
    }

    func testDeliverUserProductsOnMainRunsInlineOnMainThread() {
        var delivered: [HulaProduct]?
        let product = HulaProduct(id: "p1", name: "Lamp", image: "")
        HLBarterScreenViewController.deliverUserProductsOnMain([product]) { products in
            delivered = products
        }
        XCTAssertEqual(delivered?.count, 1)
        XCTAssertEqual(delivered?.first?.productId, "p1")
    }

    func testDeliverUserProductsOnMainHopsFromBackgroundThread() {
        let expectation = self.expectation(description: "inventory delivered on main")
        DispatchQueue.global(qos: .userInitiated).async {
            HLBarterScreenViewController.deliverUserProductsOnMain([]) { _ in
                XCTAssertTrue(Thread.isMainThread)
                expectation.fulfill()
            }
        }
        waitForExpectations(timeout: 2.0, handler: nil)
    }

    // MARK: - Beyond #111/#112: cash sync, reputation, soft unread, session strings

    func testTradeOfferChangedDetectsEqualOffsetCashIncrease() {
        let current = HulaTrade()
        current.owner_products = ["p1"]
        current.other_products = ["p2"]
        current.owner_money = 0
        current.other_money = 0

        let incoming = HulaTrade()
        incoming.owner_products = ["p1"]
        incoming.other_products = ["p2"]
        incoming.owner_money = 10
        incoming.other_money = 10

        // Net difference is unchanged (0), but each side moved — must detect.
        XCTAssertTrue(HLBarterScreenViewController.tradeOfferChanged(from: current, to: incoming))
    }

    func testTradeOfferChangedIgnoresIdenticalCashAndProducts() {
        let current = HulaTrade()
        current.owner_products = ["p1"]
        current.other_products = ["p2"]
        current.owner_money = 5
        current.other_money = 2

        let incoming = HulaTrade()
        incoming.owner_products = ["p1"]
        incoming.other_products = ["p2"]
        incoming.owner_money = 5
        incoming.other_money = 2

        XCTAssertFalse(HLBarterScreenViewController.tradeOfferChanged(from: current, to: incoming))
    }

    func testTradeOfferChangedDetectsSingleSideCashChange() {
        let current = HulaTrade()
        current.owner_money = 0
        current.other_money = 0

        let incoming = HulaTrade()
        incoming.owner_money = 25
        incoming.other_money = 0

        XCTAssertTrue(HLBarterScreenViewController.tradeOfferChanged(from: current, to: incoming))
    }

    func testSellerMeetsReputationAllowsAllWhenFilterIsZero() {
        XCTAssertTrue(HLSearchResultViewController.sellerMeetsReputation(nil, minimumPercent: 0))
    }

    func testSellerMeetsReputationRejectsMissingSellerWhenThresholdSet() {
        XCTAssertFalse(HLSearchResultViewController.sellerMeetsReputation(nil, minimumPercent: 80))
    }

    func testSellerMeetsReputationUsesFeedbackRatioWithBridgedIntegers() {
        // Whole-number JSON bridges as Int/NSNumber; `as? Float` would empty results.
        let strong: NSDictionary = [
            "feedback_points": 9 as Int,
            "feedback_count": 10 as Int
        ]
        let weak: NSDictionary = [
            "feedback_points": NSNumber(value: 5),
            "feedback_count": NSNumber(value: 10)
        ]
        let floatPayload: NSDictionary = [
            "feedback_points": Float(9),
            "feedback_count": Float(10)
        ]
        XCTAssertTrue(HLSearchResultViewController.sellerMeetsReputation(strong, minimumPercent: 80))
        XCTAssertFalse(HLSearchResultViewController.sellerMeetsReputation(weak, minimumPercent: 80))
        XCTAssertTrue(HLSearchResultViewController.sellerMeetsReputation(floatPayload, minimumPercent: 90))
    }

    func testSellerMeetsReputationRejectsZeroFeedbackCountAndBooleans() {
        let zeroCount: NSDictionary = [
            "feedback_points": Float(0),
            "feedback_count": Float(0)
        ]
        let boolNoise: NSDictionary = [
            "feedback_points": true,
            "feedback_count": 10 as Int
        ]
        XCTAssertFalse(HLSearchResultViewController.sellerMeetsReputation(zeroCount, minimumPercent: 80))
        XCTAssertFalse(HLSearchResultViewController.sellerMeetsReputation(boolNoise, minimumPercent: 80))
    }

    func testReputationFilterTagPreservesNinetyNinePercent() {
        let filterVC = HLFilterViewController()
        XCTAssertEqual(filterVC.getTagForRep(99), 11)
        XCTAssertEqual(filterVC.getRepForTag(11), 99)
        XCTAssertEqual(filterVC.getTagForRep(95), 10)
        XCTAssertEqual(filterVC.getRepForTag(10), 95)
    }

    func testPeerChatContextUsesOwnerUnreadWhenViewerIsOwner() {
        let trade: NSDictionary = [
            "owner_id": "me",
            "other_id": "peer",
            "owner_unread": NSNumber(value: 3),
            "other_unread": 9 as Int
        ]
        let ctx = HLSwappViewController.peerChatContext(from: trade, viewerId: "me")
        XCTAssertEqual(ctx.peerId, "peer")
        XCTAssertEqual(ctx.unread, 3)
    }

    func testPeerChatContextUsesOtherUnreadWhenViewerIsPeer() {
        let trade: NSDictionary = [
            "owner_id": "owner",
            "other_id": "me",
            "owner_unread": 2 as Int,
            "other_unread": NSNumber(value: 4.0)
        ]
        let ctx = HLSwappViewController.peerChatContext(from: trade, viewerId: "me")
        XCTAssertEqual(ctx.peerId, "owner")
        XCTAssertEqual(ctx.unread, 4)
    }

    func testPeerChatContextDefaultsMissingUnreadAndRejectsBool() {
        let missing: NSDictionary = [
            "owner_id": "me",
            "other_id": "peer"
        ]
        XCTAssertEqual(HLSwappViewController.peerChatContext(from: missing, viewerId: "me").unread, 0)

        let boolUnread: NSDictionary = [
            "owner_id": "me",
            "other_id": "peer",
            "owner_unread": true
        ]
        XCTAssertEqual(HLSwappViewController.peerChatContext(from: boolUnread, viewerId: "me").unread, 0)
    }

    func testStringFieldPicksFirstPresentAlternateKey() {
        let dict: NSDictionary = [
            "nick": "handle",
            "name": "Full Name"
        ]
        XCTAssertEqual(HLDataManager.stringField(dict, keys: ["userNick", "nick"]), "handle")
        XCTAssertEqual(HLDataManager.stringField(dict, keys: ["userName", "name"]), "Full Name")
        XCTAssertNil(HLDataManager.stringField(dict, keys: ["token", "missing"]))
        XCTAssertNil(HLDataManager.stringField(["token": 1] as NSDictionary, keys: ["token"]))
    }

    func testUpdateUserFromDictUsesAlternateStringKeysWithoutForceCast() {
        let user = HulaUser.sharedInstance
        let previousId = user.userId
        let previousNick = user.userNick
        let previousName = user.userName
        let previousEmail = user.userEmail
        let previousBio = user.userBio
        let previousPhoto = user.userPhotoURL
        let previousLocationName = user.userLocationName
        defer {
            user.userId = previousId
            user.userNick = previousNick
            user.userName = previousName
            user.userEmail = previousEmail
            user.userBio = previousBio
            user.userPhotoURL = previousPhoto
            user.userLocationName = previousLocationName
        }

        user.logout()
        HLDataManager.sharedInstance.updateUserFromDict(dict: [
            "_id": "alt-user",
            "nick": "n1",
            "name": "Ada",
            "email": "ada@example.com",
            "bio": "builder",
            "image": "https://cdn.example/ada.jpg",
            "location_name": "Atlanta"
        ] as NSDictionary)

        XCTAssertEqual(user.userId, "alt-user")
        XCTAssertEqual(user.userNick, "n1")
        XCTAssertEqual(user.userName, "Ada")
        XCTAssertEqual(user.userEmail, "ada@example.com")
        XCTAssertEqual(user.userBio, "builder")
        XCTAssertEqual(user.userPhotoURL, "https://cdn.example/ada.jpg")
        XCTAssertEqual(user.userLocationName, "Atlanta")
    }

    // MARK: - Beyond #113/#114: pending-offer gates + session location soft-parse

    func testShouldOfferStartTradeWhenIdle() {
        XCTAssertTrue(HLDataManager.shouldOfferStartTradeAction(
            tradingWith: false,
            pendingInboundOffer: false
        ))
    }

    func testShouldNotOfferStartTradeWhenAlreadyTrading() {
        XCTAssertFalse(HLDataManager.shouldOfferStartTradeAction(
            tradingWith: true,
            pendingInboundOffer: false
        ))
    }

    func testShouldNotOfferStartTradeWhenPendingInboundOffer() {
        // Options → "Trade with this user" must not POST a second room while Accept/Decline is showing.
        XCTAssertFalse(HLDataManager.shouldOfferStartTradeAction(
            tradingWith: false,
            pendingInboundOffer: true
        ))
    }

    func testShouldNotOfferStartTradeWhenBothTradingAndPending() {
        XCTAssertFalse(HLDataManager.shouldOfferStartTradeAction(
            tradingWith: true,
            pendingInboundOffer: true
        ))
    }

    func testAddToTradeNextStepIgnoresPendingInboundOffer() {
        // Product-detail Options / Trade CTA must not burn a second room while seller
        // Accept/Decline is still the active inbound offer.
        let pending = HLProductDetailViewController.addToTradeNextStep(
            isLoggedIn: true,
            alreadyTradingWithOwner: false,
            pendingInboundOffer: true,
            numProducts: 2,
            roomsFull: false
        )
        if case .ignorePendingInboundOffer = pending {} else {
            XCTFail("expected ignorePendingInboundOffer when inbound offer is pending")
        }

        // Active rooms still win over pending-inbound so the existing room opens.
        let openExisting = HLProductDetailViewController.addToTradeNextStep(
            isLoggedIn: true,
            alreadyTradingWithOwner: true,
            pendingInboundOffer: true,
            numProducts: 2,
            roomsFull: false
        )
        if case .openExistingTrade = openExisting {} else {
            XCTFail("expected openExistingTrade to prefer an active room")
        }
    }

    func testLocationFromJSONAcceptsBridgedNumberArrays() {
        let fromNSNumber = CommonUtils.location(fromJSON: [
            NSNumber(value: 33.749),
            NSNumber(value: -84.388)
        ])
        XCTAssertNotNil(fromNSNumber)
        XCTAssertEqual(fromNSNumber!.coordinate.latitude, 33.749, accuracy: 0.000001)
        XCTAssertEqual(fromNSNumber!.coordinate.longitude, -84.388, accuracy: 0.000001)

        let fromNSArray = CommonUtils.location(fromJSON: NSArray(array: [
            NSNumber(value: 40.7128),
            NSNumber(value: -74.006)
        ]))
        XCTAssertNotNil(fromNSArray)
        XCTAssertEqual(fromNSArray!.coordinate.latitude, 40.7128, accuracy: 0.000001)
        XCTAssertEqual(fromNSArray!.coordinate.longitude, -74.006, accuracy: 0.000001)
    }

    func testLocationFromJSONRejectsBoolAndMalformedPayloads() {
        XCTAssertNil(CommonUtils.location(fromJSON: nil))
        XCTAssertNil(CommonUtils.location(fromJSON: [NSNumber(value: 1.0)]))
        XCTAssertNil(CommonUtils.location(fromJSON: [true, NSNumber(value: -84.0)]))
        XCTAssertNil(CommonUtils.location(fromJSON: ["north", "west"]))
        XCTAssertNil(CommonUtils.location(fromJSON: "not coordinates"))
    }

    func testUpdateUserFromDictSoftParsesUserLocationArrays() {
        let user = HulaUser.sharedInstance
        let previousLocation = user.location
        defer { user.location = previousLocation }

        user.location = CLLocation(latitude: 0, longitude: 0)
        HLDataManager.sharedInstance.updateUserFromDict(dict: [
            "userLocation": [
                NSNumber(value: 41.3874),
                NSNumber(value: 2.1686)
            ]
        ] as NSDictionary)
        assertLocation(user.location, latitude: 41.3874, longitude: 2.1686)

        // API-shaped `location` key is accepted when userLocation is absent.
        user.location = CLLocation(latitude: 0, longitude: 0)
        HLDataManager.sharedInstance.updateUserFromDict(dict: [
            "location": NSArray(array: [
                NSNumber(value: -33.865143),
                NSNumber(value: 151.2099)
            ])
        ] as NSDictionary)
        assertLocation(user.location, latitude: -33.865143, longitude: 151.2099)

        // Malformed payloads must not wipe a good session location.
        user.location = CLLocation(latitude: 10.5, longitude: -20.25)
        HLDataManager.sharedInstance.updateUserFromDict(dict: [
            "userLocation": [true, NSNumber(value: 1.0)]
        ] as NSDictionary)
        assertLocation(user.location, latitude: 10.5, longitude: -20.25)
    }

    // MARK: - Complete-profile Done inventory index (#116)

    func testIndexOfProductFindsNonLastIncompleteProduct() {
        let a = HulaProduct(id: "a", name: "A", image: "")
        let b = HulaProduct(id: "b", name: "Untitled product", image: "")
        let c = HulaProduct(id: "c", name: "C", image: "")
        let products = [a, b, c]
        XCTAssertEqual(HLMyProductsViewController.indexOfProduct(withId: "b", in: products), 1)
        XCTAssertNotEqual(HLMyProductsViewController.indexOfProduct(withId: "b", in: products), products.count - 1)
    }

    func testIndexOfProductMissingIdReturnsNil() {
        let a = HulaProduct(id: "a", name: "A", image: "")
        XCTAssertNil(HLMyProductsViewController.indexOfProduct(withId: "missing", in: [a]))
        XCTAssertNil(HLMyProductsViewController.indexOfProduct(withId: "", in: [a]))
    }

    // MARK: - My Products payload / false session expiry (#116)

    func testProductsListPayloadAcceptsArray() {
        XCTAssertTrue(HLMyProductsViewController.isProductsListPayload([]))
        XCTAssertTrue(HLMyProductsViewController.isProductsListPayload([["_id": "1"]]))
    }

    func testProductsListPayloadRejectsErrorObject() {
        // httpGet treats any JSON as ok=true; error objects must not force re-login.
        XCTAssertFalse(HLMyProductsViewController.isProductsListPayload(["message": "Unauthorized"]))
        XCTAssertFalse(HLMyProductsViewController.isProductsListPayload(nil))
        XCTAssertFalse(HLMyProductsViewController.isProductsListPayload("bad"))
    }

    // MARK: - Home category num_products soft parse (#116)

    func testCategoryProductCountSoftParsesMissingAndNumberTypes() {
        XCTAssertEqual(HLHomeViewController.categoryProductCount(from: [:]), 0)
        XCTAssertEqual(HLHomeViewController.categoryProductCount(from: ["num_products": 12]), 12)
        XCTAssertEqual(HLHomeViewController.categoryProductCount(from: ["num_products": NSNumber(value: 7)]), 7)
        XCTAssertEqual(HLHomeViewController.categoryProductCount(from: ["num_products": 3.0]), 3)
    }

    // MARK: - Shared image URL loader (#116)

    func testResolvedImageURLFallsBackForMalformedString() {
        let malformed = "https://hula.trading/files/user/photo with spaces.jpg"
        let resolved = UIImageView.resolvedImageURL(from: malformed)
        XCTAssertNotNil(resolved)
        XCTAssertEqual(resolved?.absoluteString, HulaConstants.noProductThumb)
    }

    func testResolvedImageURLAcceptsValidAndEmpty() {
        let valid = UIImageView.resolvedImageURL(from: "https://hula.trading/files/user/ok.jpg")
        XCTAssertEqual(valid?.absoluteString, "https://hula.trading/files/user/ok.jpg")
        let empty = UIImageView.resolvedImageURL(from: "")
        XCTAssertEqual(empty?.absoluteString, HulaConstants.noProductThumb)
    }

    // MARK: - Live-barter inventory fetch-failure placeholders (#106 wiring)

    func testPlaceholderTradedProductsKeepIdsAndAreNotDeleted() {
        let placeholders = HLBarterScreenViewController.placeholderTradedProducts(from: ["p1", "", "p2"])
        XCTAssertEqual(placeholders.map { $0.productId }, ["p1", "p2"])
        for product in placeholders {
            XCTAssertNotEqual(product.productStatus, "deleted")
        }
        // generateProductArray strips only deleted/xmoney — placeholders must survive publish.
        let vc = HLBarterScreenViewController()
        XCTAssertEqual(vc.generateProductArray(from: placeholders), ["p1", "p2"])
    }

    func testProductIdsForLivePublishFallbackSurvivesEmptyLocalArrays() {
        // Failed inventory leaves local arrays empty; Accept/live_barter must keep trade IDs.
        let ids = HLBarterScreenViewController.productIdsForLivePublish(
            fetchSucceeded: false,
            localProductIds: [],
            fallbackTradeIds: ["keep-a", "keep-b"]
        )
        XCTAssertEqual(ids, ["keep-a", "keep-b"])
        XCTAssertFalse(ids.isEmpty)
    }

    // MARK: - Upload slot / picture-edit position soft parse

    func testUploadSlotIndexAcceptsInRangePositions() {
        XCTAssertEqual(HLMyProductsViewController.uploadSlotIndex(from: "0"), 0)
        XCTAssertEqual(HLMyProductsViewController.uploadSlotIndex(from: "3"), 3)
    }

    func testUploadSlotIndexAcceptsStringAndNumericJSON() {
        XCTAssertEqual(HLMyProductsViewController.uploadSlotIndex(from: "0"), 0)
        XCTAssertEqual(HLMyProductsViewController.uploadSlotIndex(from: "2"), 2)
        XCTAssertEqual(HLMyProductsViewController.uploadSlotIndex(from: 1), 1)
        XCTAssertEqual(HLMyProductsViewController.uploadSlotIndex(from: NSNumber(value: 3)), 3)
        XCTAssertNil(HLMyProductsViewController.uploadSlotIndex(from: "4"))
        XCTAssertNil(HLMyProductsViewController.uploadSlotIndex(from: -1))
        XCTAssertNil(HLMyProductsViewController.uploadSlotIndex(from: true))
        XCTAssertNil(HLMyProductsViewController.uploadSlotIndex(from: nil))
    }

    func testUploadSlotIndexRejectsBlankNonNumericAndOutOfRange() {
        XCTAssertNil(HLMyProductsViewController.uploadSlotIndex(from: nil))
        XCTAssertNil(HLMyProductsViewController.uploadSlotIndex(from: ""))
        XCTAssertNil(HLMyProductsViewController.uploadSlotIndex(from: "x"))
        XCTAssertNil(HLMyProductsViewController.uploadSlotIndex(from: "4"))
        XCTAssertNil(HLMyProductsViewController.uploadSlotIndex(from: "-1"))
    }

    func testUploadedImagePositionAcceptsOneBasedSlots() {
        XCTAssertEqual(HLProductPictureEditViewController.uploadedImagePosition(from: "1"), 1)
        XCTAssertEqual(HLProductPictureEditViewController.uploadedImagePosition(from: "4"), 4)
        XCTAssertEqual(HLProductPictureEditViewController.uploadedImagePosition(from: 2), 2)
        XCTAssertEqual(HLProductPictureEditViewController.uploadedImagePosition(from: NSNumber(value: 3)), 3)
        XCTAssertNil(HLProductPictureEditViewController.uploadedImagePosition(from: "0"))
        XCTAssertNil(HLProductPictureEditViewController.uploadedImagePosition(from: 0))
        XCTAssertNil(HLProductPictureEditViewController.uploadedImagePosition(from: "bad"))
        XCTAssertNil(HLProductPictureEditViewController.uploadedImagePosition(from: true))
        XCTAssertNil(HLProductPictureEditViewController.uploadedImagePosition(from: nil))
    }

    // MARK: - Swapp remaining-time soft parse

    func testRemainingResponseHoursLabelRejectsMissingOrMalformed() {
        XCTAssertNil(HLSwappViewController.remainingResponseHoursLabel(lastUpdate: nil))
        XCTAssertNil(HLSwappViewController.remainingResponseHoursLabel(lastUpdate: ""))
        XCTAssertNil(HLSwappViewController.remainingResponseHoursLabel(lastUpdate: NSNumber(value: 1)))
        XCTAssertNil(HLSwappViewController.remainingResponseHoursLabel(lastUpdate: "not-a-date"))
    }

    func testRemainingResponseHoursLabelReturnsNonNegativeHours() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let lastUpdate = now.addingTimeInterval(-2 * 60 * 60).iso8601
        let label = HLSwappViewController.remainingResponseHoursLabel(
            lastUpdate: lastUpdate,
            now: now,
            courtesyHours: 72
        )
        XCTAssertNotNil(label)
        XCTAssertFalse(label?.hasPrefix("-") ?? true)
        XCTAssertNotEqual(label, "")

        let expired = HLSwappViewController.remainingResponseHoursLabel(
            lastUpdate: now.addingTimeInterval(-100 * 60 * 60).iso8601,
            now: now,
            courtesyHours: 72
        )
        XCTAssertEqual(expired, "0")
    }

    // MARK: - Feedback history score bridging (#118)

    func testFeedbackScorePercentAcceptsIntegerStarValues() {
        XCTAssertEqual(HLFeedbackHistoryViewController.feedbackScorePercent(from: 5), "100%")
        XCTAssertEqual(HLFeedbackHistoryViewController.feedbackScorePercent(from: 4), "80%")
        XCTAssertEqual(HLFeedbackHistoryViewController.feedbackScorePercent(from: 1), "20%")
        XCTAssertEqual(HLFeedbackHistoryViewController.feedbackScorePercent(from: NSNumber(value: 3)), "60%")
    }

    func testFeedbackScorePercentAcceptsFloatingStarValues() {
        XCTAssertEqual(HLFeedbackHistoryViewController.feedbackScorePercent(from: 4.5 as Double), "90%")
        XCTAssertEqual(HLFeedbackHistoryViewController.feedbackScorePercent(from: Float(2)), "40%")
        XCTAssertEqual(HLFeedbackHistoryViewController.feedbackScorePercent(from: CGFloat(5)), "100%")
    }

    func testFeedbackScorePercentRejectsBoolAndMissing() {
        XCTAssertNil(HLFeedbackHistoryViewController.feedbackScorePercent(from: true))
        XCTAssertNil(HLFeedbackHistoryViewController.feedbackScorePercent(from: false))
        XCTAssertNil(HLFeedbackHistoryViewController.feedbackScorePercent(from: nil))
        XCTAssertNil(HLFeedbackHistoryViewController.feedbackScorePercent(from: "5"))
    }

    // MARK: - Product create image attach race (#118)

    func testShouldAttachUploadedImagesWaitsForProductId() {
        XCTAssertFalse(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: "",
            imagesToUpload: 2,
            imagesAlreadyUploaded: 2
        ))
        XCTAssertFalse(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: nil,
            imagesToUpload: 1,
            imagesAlreadyUploaded: 1
        ))
        XCTAssertTrue(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: "abc123",
            imagesToUpload: 2,
            imagesAlreadyUploaded: 2
        ))
    }

    func testShouldAttachUploadedImagesWaitsForAllUploads() {
        XCTAssertFalse(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: "abc123",
            imagesToUpload: 3,
            imagesAlreadyUploaded: 1
        ))
        XCTAssertTrue(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: "abc123",
            imagesToUpload: 0,
            imagesAlreadyUploaded: 0
        ))
    }

    // MARK: - Chat message validation (no silent truncation) (#118)

    func testValidatedChatMessageRejectsOverLimitWithoutTruncating() {
        // Swift 3: repeating takes Character (String overload is Swift 4+).
        let long = String(repeating: Character("a"), count: ChatViewController.maxChatMessageLength + 1)
        XCTAssertNil(ChatViewController.validatedChatMessage(long))
    }

    func testValidatedChatMessageAcceptsBoundaryAndTrims() {
        let exact = String(repeating: Character("b"), count: ChatViewController.maxChatMessageLength)
        XCTAssertEqual(ChatViewController.validatedChatMessage(exact), exact)
        XCTAssertEqual(ChatViewController.validatedChatMessage("  hello  "), "hello")
        XCTAssertNil(ChatViewController.validatedChatMessage("   "))
        XCTAssertNil(ChatViewController.validatedChatMessage(nil))
    }

    // MARK: - Category name/icon/_id soft parse

    func testCategoryPresentationRequiresNonEmptyName() {
        let ok = HLHomeViewController.categoryPresentation(from: [
            "name": "Electronics",
            "icon": "cat_electronics"
        ])
        XCTAssertEqual(ok?.name, "Electronics")
        XCTAssertEqual(ok?.icon, "cat_electronics")

        XCTAssertNil(HLHomeViewController.categoryPresentation(from: ["icon": "x"]))
        XCTAssertNil(HLHomeViewController.categoryPresentation(from: ["name": ""]))
        let missingIcon = HLHomeViewController.categoryPresentation(from: ["name": "Books"])
        XCTAssertEqual(missingIcon?.name, "Books")
        XCTAssertEqual(missingIcon?.icon, "")
    }

    func testCategorySelectionRequiresNameAndId() {
        let ok = HLHomeViewController.categorySelection(from: [
            "name": "Sports",
            "_id": "cat-9"
        ])
        XCTAssertEqual(ok?.name, "Sports")
        XCTAssertEqual(ok?.id, "cat-9")
        XCTAssertNil(HLHomeViewController.categorySelection(from: ["name": "Sports"]))
        XCTAssertNil(HLHomeViewController.categorySelection(from: ["_id": "cat-9"]))
        XCTAssertNil(HLHomeViewController.categorySelection(from: ["name": "", "_id": "cat-9"]))
    }

    // MARK: - Close Deal / donation: stay in room until network completes (#120)

    func testShouldNotReturnToLobbyAfterCloseDealConfirmation() {
        XCTAssertFalse(HLSwappViewController.shouldReturnToLobbyAfterAlert(trigger: "doit", response: "ok"))
        XCTAssertFalse(HLSwappViewController.shouldReturnToLobbyAfterAlert(trigger: "doit", response: "cancel"))
    }

    func testShouldNotReturnToLobbyAfterDonationConfirmation() {
        XCTAssertFalse(HLSwappViewController.shouldReturnToLobbyAfterAlert(trigger: "donation", response: "ok"))
        XCTAssertFalse(HLSwappViewController.shouldReturnToLobbyAfterAlert(trigger: "donation", response: "cancel"))
    }

    func testShouldNotReturnToLobbyForTradeFailureAlert() {
        XCTAssertFalse(HLSwappViewController.shouldReturnToLobbyAfterAlert(trigger: "notrade", response: "ok"))
    }

    func testShouldReturnToLobbyAfterSuccessAcknowledged() {
        XCTAssertTrue(HLSwappViewController.shouldReturnToLobbyAfterAlert(trigger: "deal_review", response: "ok"))
        XCTAssertTrue(HLSwappViewController.shouldReturnToLobbyAfterAlert(trigger: "deal_closed", response: "ok"))
        XCTAssertTrue(HLSwappViewController.shouldReturnToLobbyAfterAlert(trigger: "feedback_sent", response: "ok"))
        XCTAssertTrue(HLSwappViewController.shouldReturnToLobbyAfterAlert(trigger: "", response: "ok"))
    }

    // MARK: - Chat: no portrait poll auto-dismiss (#120)

    func testChatShouldNotAutoDismissOnPortraitOrientation() {
        XCTAssertFalse(ChatViewController.shouldAutoDismissForOrientation(.portrait))
        XCTAssertFalse(ChatViewController.shouldAutoDismissForOrientation(.portraitUpsideDown))
        XCTAssertFalse(ChatViewController.shouldAutoDismissForOrientation(.landscapeLeft))
        XCTAssertFalse(ChatViewController.shouldAutoDismissForOrientation(.faceUp))
        XCTAssertFalse(ChatViewController.shouldAutoDismissForOrientation(.unknown))
    }

    // MARK: - Search autocomplete keyword soft-read

    func testKeywordAtIndexSoftReadsStringRows() {
        let rows: NSArray = ["bike", "board", NSNumber(value: 3)]
        XCTAssertEqual(HLHomeViewController.keyword(at: 0, in: rows), "bike")
        XCTAssertEqual(HLHomeViewController.keyword(at: 1, in: rows), "board")
        XCTAssertNil(HLHomeViewController.keyword(at: 2, in: rows))
        XCTAssertNil(HLHomeViewController.keyword(at: -1, in: rows))
        XCTAssertNil(HLHomeViewController.keyword(at: 99, in: rows))
    }

    // MARK: - Camera album selection index soft-parse

    func testIndexOfSelectedAlbumItemAcceptsBridgedNumbers() {
        let selected: NSArray = [NSNumber(value: 2), 5, "7"]
        XCTAssertEqual(HLCustomCameraViewController.indexOfSelectedAlbumItem(matching: 2, in: selected), 0)
        XCTAssertEqual(HLCustomCameraViewController.indexOfSelectedAlbumItem(matching: 5, in: selected), 1)
        XCTAssertEqual(HLCustomCameraViewController.indexOfSelectedAlbumItem(matching: 7, in: selected), -1)
        XCTAssertEqual(HLCustomCameraViewController.indexOfSelectedAlbumItem(matching: 9, in: selected), -1)
    }

    func testIndexOfSelectedAlbumItemRejectsBool() {
        let selected: NSArray = [true, false]
        XCTAssertEqual(HLCustomCameraViewController.indexOfSelectedAlbumItem(matching: 1, in: selected), -1)
        XCTAssertEqual(HLCustomCameraViewController.indexOfSelectedAlbumItem(matching: 0, in: selected), -1)
    }

    // MARK: - Auth notification soft-parse

    func testLoginResultMessageRequiresString() {
        XCTAssertEqual(HLLogInViewController.loginResultMessage(from: "ok"), "ok")
        XCTAssertEqual(HLLogInViewController.loginResultMessage(from: "bad password"), "bad password")
        XCTAssertNil(HLLogInViewController.loginResultMessage(from: true))
        XCTAssertNil(HLLogInViewController.loginResultMessage(from: NSNumber(value: 1)))
        XCTAssertNil(HLLogInViewController.loginResultMessage(from: nil))
    }

    func testSignupAuthNotificationSucceededSoftParsesBoolFlags() {
        XCTAssertTrue(HLSignUpViewController.authNotificationSucceeded(true))
        XCTAssertFalse(HLSignUpViewController.authNotificationSucceeded(false))
        XCTAssertTrue(HLSignUpViewController.authNotificationSucceeded(NSNumber(value: true)))
        XCTAssertTrue(HLSignUpViewController.authNotificationSucceeded(1))
        XCTAssertFalse(HLSignUpViewController.authNotificationSucceeded(0))
        XCTAssertFalse(HLSignUpViewController.authNotificationSucceeded(2))
        XCTAssertFalse(HLSignUpViewController.authNotificationSucceeded("ok"))
        XCTAssertFalse(HLSignUpViewController.authNotificationSucceeded(nil))
    }

    func testFacebookAuthNotificationSucceededSoftParsesBoolFlags() {
        XCTAssertTrue(HLIdentificationViewController.authNotificationSucceeded(true))
        XCTAssertFalse(HLIdentificationViewController.authNotificationSucceeded(false))
        XCTAssertFalse(HLIdentificationViewController.authNotificationSucceeded("ok"))
        XCTAssertFalse(HLIdentificationViewController.authNotificationSucceeded(nil))
    }

    // MARK: - Barter cash chip drag-out (#122)

    /// Dragging an `xmoney` chip out of a trade tray must zero the matching cash field.
    func testMoneyAfterRemovingCashChipClearsMatchingSide() {
        let ownerMine = HLBarterScreenViewController.moneyAfterRemovingCashChip(
            productId: "xmoney",
            trayIsMySide: true,
            amITradeOwner: true,
            ownerMoney: 25,
            otherMoney: 10
        )
        XCTAssertEqual(ownerMine.ownerMoney, 0)
        XCTAssertEqual(ownerMine.otherMoney, 10)

        let ownerPeer = HLBarterScreenViewController.moneyAfterRemovingCashChip(
            productId: "xmoney",
            trayIsMySide: false,
            amITradeOwner: true,
            ownerMoney: 25,
            otherMoney: 10
        )
        XCTAssertEqual(ownerPeer.ownerMoney, 25)
        XCTAssertEqual(ownerPeer.otherMoney, 0)

        let otherMine = HLBarterScreenViewController.moneyAfterRemovingCashChip(
            productId: "xmoney",
            trayIsMySide: true,
            amITradeOwner: false,
            ownerMoney: 25,
            otherMoney: 10
        )
        XCTAssertEqual(otherMine.ownerMoney, 25)
        XCTAssertEqual(otherMine.otherMoney, 0)

        let otherPeer = HLBarterScreenViewController.moneyAfterRemovingCashChip(
            productId: "xmoney",
            trayIsMySide: false,
            amITradeOwner: false,
            ownerMoney: 25,
            otherMoney: 10
        )
        XCTAssertEqual(otherPeer.ownerMoney, 0)
        XCTAssertEqual(otherPeer.otherMoney, 10)
    }

    /// Removing a normal product must not touch cash fields.
    func testMoneyAfterRemovingCashChipIgnoresNormalProducts() {
        let result = HLBarterScreenViewController.moneyAfterRemovingCashChip(
            productId: "abc123",
            trayIsMySide: true,
            amITradeOwner: true,
            ownerMoney: 40,
            otherMoney: 5
        )
        XCTAssertEqual(result.ownerMoney, 40)
        XCTAssertEqual(result.otherMoney, 5)

        let nilId = HLBarterScreenViewController.moneyAfterRemovingCashChip(
            productId: nil,
            trayIsMySide: true,
            amITradeOwner: true,
            ownerMoney: 40,
            otherMoney: 5
        )
        XCTAssertEqual(nilId.ownerMoney, 40)
        XCTAssertEqual(nilId.otherMoney, 5)
    }

    // MARK: - Onboarding tip index safety (#123)

    func testTipIndexInvalidWhenFinishedTutorial() {
        // showNextTip sets currentTip = -1 after the last tip while the dim
        // overlay can still receive taps for ~0.5s.
        XCTAssertFalse(CommonUtils.isValidTipIndex(-1, count: 3))
        XCTAssertFalse(CommonUtils.isValidTipIndex(-1, count: 0))
    }

    func testTipIndexValidOnlyInsideBounds() {
        XCTAssertTrue(CommonUtils.isValidTipIndex(0, count: 1))
        XCTAssertTrue(CommonUtils.isValidTipIndex(2, count: 3))
        XCTAssertFalse(CommonUtils.isValidTipIndex(3, count: 3))
        XCTAssertFalse(CommonUtils.isValidTipIndex(0, count: 0))
    }

    // MARK: - Profile avatar upload JSON (#123)

    func testProfileImageURLFromPathIgnoresMissingPosition() {
        // Former code required position as String; API often returns a number,
        // which left the camera UI stuck after stopSession().
        let json: [String: Any] = ["path": "uploads/avatar.jpg", "position": 10]
        let url = HLPictureSelectViewController.profileImageURL(fromUploadJSON: json)
        XCTAssertEqual(url, HulaConstants.staticServerURL + "uploads/avatar.jpg")
    }

    func testProfileImageURLFromPathWithStringPosition() {
        let json: [String: Any] = ["path": "uploads/avatar.jpg", "position": "10"]
        let url = HLPictureSelectViewController.profileImageURL(fromUploadJSON: json)
        XCTAssertEqual(url, HulaConstants.staticServerURL + "uploads/avatar.jpg")
    }

    func testProfileImageURLNilWithoutPath() {
        XCTAssertNil(HLPictureSelectViewController.profileImageURL(fromUploadJSON: ["position": 10]))
        XCTAssertNil(HLPictureSelectViewController.profileImageURL(fromUploadJSON: nil))
        XCTAssertNil(HLPictureSelectViewController.profileImageURL(fromUploadJSON: ["path": ""]))
    }

    func testShouldDismissAfterProfileUploadIgnoresAppliedFlag() {
        // Camera path (shouldDismiss true) must leave the screen even when
        // the upload payload is unusable. Album path already dismissed.
        XCTAssertTrue(HLPictureSelectViewController.shouldDismissAfterProfileUpload(shouldDismiss: true, appliedPhoto: false))
        XCTAssertTrue(HLPictureSelectViewController.shouldDismissAfterProfileUpload(shouldDismiss: true, appliedPhoto: true))
        XCTAssertFalse(HLPictureSelectViewController.shouldDismissAfterProfileUpload(shouldDismiss: false, appliedPhoto: false))
        XCTAssertFalse(HLPictureSelectViewController.shouldDismissAfterProfileUpload(shouldDismiss: false, appliedPhoto: true))
    }

    // MARK: - Auth transport-failure publish

    func testEmailLoginPublishesConnectionErrorWhenTransportFails() {
        let connectionError = HLDataManager.publishedEmailLoginResult(httpOk: false, parsed: "")
        XCTAssertFalse(connectionError.isEmpty)
        XCTAssertNotEqual(connectionError, "ok")
        XCTAssertEqual(
            HLDataManager.publishedEmailLoginResult(httpOk: false, parsed: "ok"),
            connectionError
        )
        XCTAssertEqual(HLDataManager.publishedEmailLoginResult(httpOk: true, parsed: "ok"), "ok")
        XCTAssertEqual(
            HLDataManager.publishedEmailLoginResult(httpOk: true, parsed: "bad password"),
            "bad password"
        )
    }

    func testBoolAuthResultIsFalseWhenTransportFails() {
        XCTAssertTrue(HLDataManager.publishedBoolAuthResult(httpOk: true, parsed: true))
        XCTAssertFalse(HLDataManager.publishedBoolAuthResult(httpOk: true, parsed: false))
        XCTAssertFalse(HLDataManager.publishedBoolAuthResult(httpOk: false, parsed: true))
        XCTAssertFalse(HLDataManager.publishedBoolAuthResult(httpOk: false, parsed: false))
    }

    // MARK: - Capture session input soft-filter

    func testCaptureDeviceInputsSkipsNonDeviceInputs() {
        XCTAssertEqual(CommonUtils.captureDeviceInputs(from: []).count, 0)
        XCTAssertEqual(CommonUtils.captureDeviceInputs(from: nil).count, 0)
        XCTAssertEqual(CommonUtils.captureDeviceInputs(from: ["not-input", 1, true]).count, 0)
    }

    // MARK: - Blocking load spinner / expiry (#125)

    func testBlockingLoadAlwaysHidesSpinnerWhenRequestFinishes() {
        let transportFailure = BlockingNetworkLoadUI.outcome(ok: false, payloadUsable: false)
        XCTAssertTrue(transportFailure.hideSpinner)
        XCTAssertFalse(transportFailure.applyPayload)
        XCTAssertFalse(transportFailure.treatAsExpiredSession)

        let unexpectedJSON = BlockingNetworkLoadUI.outcome(ok: true, payloadUsable: false)
        XCTAssertTrue(unexpectedJSON.hideSpinner)
        XCTAssertFalse(unexpectedJSON.applyPayload)
        XCTAssertTrue(unexpectedJSON.treatAsExpiredSession)

        let success = BlockingNetworkLoadUI.outcome(ok: true, payloadUsable: true)
        XCTAssertTrue(success.hideSpinner)
        XCTAssertTrue(success.applyPayload)
        XCTAssertFalse(success.treatAsExpiredSession)
    }

    func testBlockingLoadTransportFailureNeverAppliesOrExpires() {
        // A parsed body sitting next to ok == false is still a transport/HTTP failure.
        // Home/Search used to leave the spinner up; Profile used to treat this as logout.
        let leftoverPayload = BlockingNetworkLoadUI.outcome(ok: false, payloadUsable: true)
        XCTAssertTrue(leftoverPayload.hideSpinner)
        XCTAssertFalse(leftoverPayload.applyPayload)
        XCTAssertFalse(leftoverPayload.treatAsExpiredSession)
        XCTAssertFalse(HLProfileViewController.shouldPresentExpiredTokenAlert(
            httpOk: false, hasUserObject: true))
        XCTAssertEqual(
            leftoverPayload.treatAsExpiredSession,
            HLProfileViewController.shouldPresentExpiredTokenAlert(
                httpOk: false, hasUserObject: true)
        )
        XCTAssertEqual(
            BlockingNetworkLoadUI.outcome(ok: true, payloadUsable: false).treatAsExpiredSession,
            HLProfileViewController.shouldPresentExpiredTokenAlert(
                httpOk: true, hasUserObject: false)
        )
    }

    // MARK: - Start-trade overlay (#125)

    func testStartTradeOverlayWaitsForSuccessfulPost() {
        XCTAssertFalse(StartTradeUIPolicy.shouldExpandOverlay(postCompleted: false, postSucceeded: false))
        XCTAssertFalse(StartTradeUIPolicy.shouldExpandOverlay(postCompleted: false, postSucceeded: true))
        XCTAssertFalse(StartTradeUIPolicy.shouldExpandOverlay(postCompleted: true, postSucceeded: false))
        XCTAssertTrue(StartTradeUIPolicy.shouldExpandOverlay(postCompleted: true, postSucceeded: true))

        XCTAssertFalse(StartTradeUIPolicy.shouldOpenSwapView(postSucceeded: false))
        XCTAssertTrue(StartTradeUIPolicy.shouldOpenSwapView(postSucceeded: true))
    }

    // MARK: - Video proof uniqueness (#125)

    func testVideoProofUsesUniqueFileAndSkipsFailedWrites() {
        let name = VideoProofUploadPolicy.fileName(productId: "abc/def", tradeId: "trade:1")
        XCTAssertEqual(name, "videoproof_abc_def_trade_1.mov")
        XCTAssertFalse(name.contains("testvideo.mov"))
        XCTAssertFalse(name.contains("/"))
        XCTAssertFalse(name.contains(":"))

        let parentEscape = VideoProofUploadPolicy.fileName(productId: "../x", tradeId: "a..b")
        XCTAssertEqual(parentEscape, "videoproof_.x_a_b.mov")
        XCTAssertFalse(parentEscape.contains(".."))

        XCTAssertFalse(VideoProofUploadPolicy.shouldUpload(dataAvailable: false, writeSucceeded: false))
        XCTAssertFalse(VideoProofUploadPolicy.shouldUpload(dataAvailable: true, writeSucceeded: false))
        XCTAssertFalse(VideoProofUploadPolicy.shouldUpload(dataAvailable: false, writeSucceeded: true))
        XCTAssertTrue(VideoProofUploadPolicy.shouldUpload(dataAvailable: true, writeSucceeded: true))
    }

    // MARK: - Complete-profile category unwrap (#125)

    func testCompleteProfileHidesConditionOnlyForServiceCategory() {
        XCTAssertTrue(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: CompleteProductProfilePolicy.serviceCategoryId))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: nil))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: ""))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: "other"))
    }

    // MARK: - Calculator cash keypad overflow

    func testCalculatorDigitTagTenIsZero() {
        XCTAssertEqual(CalculatorAmountPolicy.digit(fromTag: 10), 0)
        XCTAssertEqual(CalculatorAmountPolicy.digit(fromTag: 0), 0)
        XCTAssertEqual(CalculatorAmountPolicy.digit(fromTag: 7), 7)
    }

    func testCalculatorAppendingDigitPreservesLeadingZeroConcatenation() {
        XCTAssertEqual(CalculatorAmountPolicy.appendingDigit(5, to: 0), 5)
        XCTAssertEqual(CalculatorAmountPolicy.appendingDigit(0, to: 0), 0)
        XCTAssertEqual(CalculatorAmountPolicy.appendingDigit(9, to: 12), 129)
    }

    func testCalculatorAppendingDigitDoesNotCrashOnOverflow() {
        XCTAssertEqual(CalculatorAmountPolicy.appendingDigit(1, to: Int.max), Int.max)
        XCTAssertEqual(CalculatorAmountPolicy.appendingDigit(9, to: Int.max), Int.max)
    }

    func testCalculatorRemovingLastDigit() {
        XCTAssertEqual(CalculatorAmountPolicy.removingLastDigit(from: 0), 0)
        XCTAssertEqual(CalculatorAmountPolicy.removingLastDigit(from: 7), 0)
        XCTAssertEqual(CalculatorAmountPolicy.removingLastDigit(from: 10), 1)
        XCTAssertEqual(CalculatorAmountPolicy.removingLastDigit(from: 129), 12)
    }

    func testCalculatorAddingShortcutsDoNotOverflow() {
        XCTAssertEqual(CalculatorAmountPolicy.adding(1, to: 12), 13)
        XCTAssertEqual(CalculatorAmountPolicy.adding(5, to: 10), 15)
        XCTAssertEqual(CalculatorAmountPolicy.adding(10, to: 0), 10)
        XCTAssertEqual(CalculatorAmountPolicy.adding(1, to: Int.max), Int.max)
        XCTAssertEqual(CalculatorAmountPolicy.adding(10, to: Int.max - 3), Int.max - 3)
        XCTAssertEqual(CalculatorAmountPolicy.adding(0, to: 8), 8)
        XCTAssertEqual(CalculatorAmountPolicy.adding(-4, to: 8), 8)
    }

    // MARK: - Password change validation and transport hang

    func testPasswordChangeRejectsShortNewPasswordBeforeCurrent() {
        let message = PasswordChangePolicy.validationMessage(
            current: "ab",
            newPassword: "abcd",
            confirmation: "abcd"
        )
        XCTAssertEqual(message, NSLocalizedString("Your new password is too short.", comment: ""))
    }

    func testPasswordChangeRejectsShortCurrentAndMismatch() {
        XCTAssertEqual(
            PasswordChangePolicy.validationMessage(current: "abc", newPassword: "abcde", confirmation: "abcde"),
            NSLocalizedString("Your previous password is too short.", comment: "")
        )
        XCTAssertEqual(
            PasswordChangePolicy.validationMessage(current: "abcd", newPassword: "abcde", confirmation: "abcdf"),
            NSLocalizedString("Passwords do not match.", comment: "")
        )
        XCTAssertNil(PasswordChangePolicy.validationMessage(
            current: "abcd",
            newPassword: "abcde",
            confirmation: "abcde"
        ))
        XCTAssertEqual(
            PasswordChangePolicy.validationMessage(current: nil, newPassword: "abcde", confirmation: "abcde"),
            NSLocalizedString("Your previous password is too short.", comment: "")
        )
    }

    func testPasswordChangePostStringEncodesDelimiters() {
        let body = PasswordChangePolicy.postString(current: "a&b=c+d", newPassword: "p=q&r")
        XCTAssertTrue(body.hasPrefix("current_pass="))
        XCTAssertTrue(body.contains("&new_pass="))
        XCTAssertFalse(body.contains("a&b"))
        XCTAssertEqual(body, "current_pass=a%26b%3Dc%2Bd&new_pass=p%3Dq%26r")
    }

    func testPasswordChangeResetPathRequiresUserId() {
        XCTAssertNil(PasswordChangePolicy.resetPath(userId: nil))
        XCTAssertNil(PasswordChangePolicy.resetPath(userId: ""))
        XCTAssertEqual(
            PasswordChangePolicy.resetPath(userId: "user-1"),
            HulaConstants.apiURL + "users/resetpass/user-1"
        )
        XCTAssertNil(PasswordChangePolicy.resetPath(userId: "  ", apiBase: "https://hula.trading/api/"))
        XCTAssertEqual(
            PasswordChangePolicy.resetPath(userId: "u&1", apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/users/resetpass/u%261"
        )
    }

    func testPasswordChangePopsOnlyOnOkMessage() {
        XCTAssertTrue(PasswordChangePolicy.shouldPop(httpOk: true, json: ["message": "ok"]))
        XCTAssertFalse(PasswordChangePolicy.shouldPop(httpOk: true, json: ["message": "wrong password"]))
        XCTAssertFalse(PasswordChangePolicy.shouldPop(httpOk: false, json: ["message": "ok"]))
        XCTAssertFalse(PasswordChangePolicy.shouldPop(httpOk: true, json: "ok"))
        XCTAssertFalse(PasswordChangePolicy.shouldPop(httpOk: true, json: nil))
    }

    func testPasswordChangeSurfacesTransportFailure() {
        let connectionError = PasswordChangePolicy.serverMessage(httpOk: false, json: ["message": "ok"])
        XCTAssertEqual(connectionError, NSLocalizedString("Connection error. Please try again.", comment: ""))
        XCTAssertEqual(
            PasswordChangePolicy.serverMessage(httpOk: true, json: ["message": "wrong password"]),
            "wrong password"
        )
        XCTAssertNil(PasswordChangePolicy.serverMessage(httpOk: true, json: ["message": "ok"]))
        XCTAssertNil(PasswordChangePolicy.serverMessage(httpOk: true, json: nil))
    }

    // MARK: - ZIP geocode races and missing locality

    func testZipGeocodeSkipsBlankQueries() {
        XCTAssertFalse(ZipGeocodePolicy.shouldGeocode(zipCode: ""))
        XCTAssertFalse(ZipGeocodePolicy.shouldGeocode(zipCode: "   "))
        XCTAssertTrue(ZipGeocodePolicy.shouldGeocode(zipCode: "10001"))
        XCTAssertTrue(ZipGeocodePolicy.shouldGeocode(zipCode: " 10001 "))
    }

    func testZipForwardUpdateRequiresLocality() {
        XCTAssertEqual(
            ZipGeocodePolicy.forwardLocationName(locality: "Austin", country: "USA"),
            "Austin, USA"
        )
        XCTAssertEqual(
            ZipGeocodePolicy.forwardLocationName(locality: "Austin", country: nil),
            "Austin"
        )
        XCTAssertNil(ZipGeocodePolicy.forwardLocationName(locality: nil, country: "USA"))
        XCTAssertNil(ZipGeocodePolicy.forwardLocationName(locality: "", country: "USA"))
    }

    func testZipReverseUpdateAllowsCityOrCountry() {
        XCTAssertEqual(
            ZipGeocodePolicy.reverseLocationName(city: "Austin", country: "USA"),
            "Austin, USA"
        )
        XCTAssertEqual(ZipGeocodePolicy.reverseLocationName(city: nil, country: "USA"), "USA")
        XCTAssertNil(ZipGeocodePolicy.reverseLocationName(city: nil, country: nil))
        XCTAssertNil(ZipGeocodePolicy.reverseLocationName(city: "", country: ""))
    }

    // MARK: - Category row dictionary soft-read

    func testCategoryDictionarySoftReadsRows() {
        let rows: NSArray = [
            ["name": "Electronics", "_id": "c1"],
            "not-a-dict",
            NSNumber(value: 3)
        ]
        XCTAssertEqual(HLHomeViewController.categoryDictionary(at: 0, in: rows)?["_id"] as? String, "c1")
        XCTAssertNil(HLHomeViewController.categoryDictionary(at: 1, in: rows))
        XCTAssertNil(HLHomeViewController.categoryDictionary(at: 2, in: rows))
        XCTAssertNil(HLHomeViewController.categoryDictionary(at: -1, in: rows))
        XCTAssertNil(HLHomeViewController.categoryDictionary(at: 99, in: rows))
        XCTAssertNil(HLHomeViewController.categoryDictionary(at: 0, in: nil))
    }

    // MARK: - Seller inventory tap crash

    func testSellerProductDictionarySoftReadsRows() {
        let rows: NSArray = [
            ["_id": "p1", "title": "Bike", "status": "available"],
            "broken",
            NSNull()
        ]
        XCTAssertEqual(
            HLProductDetailViewController.sellerProductDictionary(at: 0, in: rows)?["_id"] as? String,
            "p1"
        )
        XCTAssertNil(HLProductDetailViewController.sellerProductDictionary(at: 1, in: rows))
        XCTAssertNil(HLProductDetailViewController.sellerProductDictionary(at: 2, in: rows))
        XCTAssertNil(HLProductDetailViewController.sellerProductDictionary(at: -1, in: rows))
        XCTAssertNil(HLProductDetailViewController.sellerProductDictionary(at: 0, in: nil))
    }

    func testShouldOpenSellerProductSkipsTraded() {
        let available = HulaProduct()
        available.productStatus = "available"
        XCTAssertTrue(HLProductDetailViewController.shouldOpenSellerProduct(available))

        let traded = HulaProduct()
        traded.productStatus = "traded"
        XCTAssertFalse(HLProductDetailViewController.shouldOpenSellerProduct(traded))
    }

    // MARK: - Push token and alert payload

    func testDeviceTokenHexEncodesBytes() {
        let bytes: [UInt8] = [0x0A, 0xFF, 0x00, 0x10]
        let token = AppDelegate.deviceTokenHex(NSData(bytes: bytes, length: bytes.count) as Data)
        XCTAssertEqual(token, "0aff0010")
        XCTAssertEqual(AppDelegate.deviceTokenHex(Data()), "")
    }

    func testPushAlertTextRequiresStringAlert() {
        XCTAssertEqual(
            AppDelegate.pushAlertText(from: ["aps": ["alert": "New offer"]]),
            "New offer"
        )
        XCTAssertNil(AppDelegate.pushAlertText(from: ["aps": ["badge": 1]]))
        XCTAssertNil(AppDelegate.pushAlertText(from: ["aps": "not-a-dict"]))
        XCTAssertNil(AppDelegate.pushAlertText(from: [:]))
        XCTAssertNil(AppDelegate.pushAlertText(from: ["aps": ["alert": ""]]))
    }

    // MARK: - Beyond #127/#128: pending-offer lookup, filter maps, photo slots, session path

    func pendingOfferTrade(id: String, owner: String, other: String, status: String, agreed: Any) -> [String: Any] {
        return [
            "_id": id,
            "owner_id": owner,
            "other_id": other,
            "status": status,
            "other_agree": agreed
        ]
    }

    func testClosedOfferIsNotTreatedAsLiveIncomingOffer() {
        let me = "user-bob"
        let alice = "user-alice"
        let closed = pendingOfferTrade(
            id: "trade-old",
            owner: alice,
            other: me,
            status: HulaConstants.cancel_status,
            agreed: false
        )

        XCTAssertFalse(PendingOfferPolicy.isPendingIncomingOffer(closed, fromUser: alice, currentUserId: me))
        XCTAssertFalse(PendingOfferPolicy.isOffered(
            withUser: alice,
            currentUserId: me,
            currentTrades: [],
            allTrades: [closed as NSDictionary]
        ))
        XCTAssertEqual(
            PendingOfferPolicy.tradeId(
                withUser: alice,
                currentUserId: me,
                currentTrades: [],
                allTrades: [closed as NSDictionary]
            ),
            ""
        )
        XCTAssertFalse(PendingOfferPolicy.shouldRunOfferAction(tradeId: ""))
    }

    func testPendingIncomingOfferIsFoundAndActionable() {
        let me = "user-bob"
        let alice = "user-alice"
        let pending = pendingOfferTrade(
            id: "trade-new",
            owner: alice,
            other: me,
            status: HulaConstants.pending_status,
            agreed: 0
        )

        XCTAssertTrue(PendingOfferPolicy.isPendingIncomingOffer(pending, fromUser: alice, currentUserId: me))
        XCTAssertTrue(PendingOfferPolicy.isOffered(
            withUser: alice,
            currentUserId: me,
            currentTrades: [],
            allTrades: [pending as NSDictionary]
        ))
        XCTAssertEqual(
            PendingOfferPolicy.tradeId(
                withUser: alice,
                currentUserId: me,
                currentTrades: [],
                allTrades: [pending as NSDictionary]
            ),
            "trade-new"
        )
        XCTAssertTrue(PendingOfferPolicy.shouldRunOfferAction(tradeId: "trade-new"))
    }

    func testEndedAndForeignOffersDoNotBlockTrading() {
        let me = "user-bob"
        let alice = "user-alice"
        let charlie = "user-charlie"
        let ended = pendingOfferTrade(
            id: "trade-ended",
            owner: alice,
            other: me,
            status: HulaConstants.end_status,
            agreed: false
        )
        let foreign = pendingOfferTrade(
            id: "trade-foreign",
            owner: alice,
            other: charlie,
            status: HulaConstants.pending_status,
            agreed: false
        )
        let sent = pendingOfferTrade(
            id: "trade-sent",
            owner: alice,
            other: me,
            status: HulaConstants.sent_status,
            agreed: NSNumber(value: 0)
        )

        XCTAssertFalse(PendingOfferPolicy.isOffered(
            withUser: alice,
            currentUserId: me,
            currentTrades: [],
            allTrades: [ended as NSDictionary, foreign as NSDictionary]
        ))
        XCTAssertEqual(
            PendingOfferPolicy.tradeId(
                withUser: alice,
                currentUserId: me,
                currentTrades: [],
                allTrades: [ended as NSDictionary, foreign as NSDictionary]
            ),
            ""
        )
        XCTAssertTrue(PendingOfferPolicy.isOffered(
            withUser: alice,
            currentUserId: me,
            currentTrades: [],
            allTrades: [sent as NSDictionary]
        ))
        XCTAssertEqual(
            PendingOfferPolicy.tradeId(
                withUser: alice,
                currentUserId: me,
                currentTrades: [],
                allTrades: [sent as NSDictionary]
            ),
            "trade-sent"
        )
        XCTAssertFalse(PendingOfferPolicy.isPendingIncomingOffer(
            sent,
            fromUser: alice,
            currentUserId: ""
        ))
    }

    func testCurrentTradeIdIsPreferredOverStaleAllTrades() {
        let me = "user-bob"
        let alice = "user-alice"
        let current = pendingOfferTrade(
            id: "trade-live",
            owner: me,
            other: alice,
            status: HulaConstants.sent_status,
            agreed: true
        )
        let stale = pendingOfferTrade(
            id: "trade-stale",
            owner: alice,
            other: me,
            status: HulaConstants.cancel_status,
            agreed: false
        )

        XCTAssertEqual(
            PendingOfferPolicy.tradeId(
                withUser: alice,
                currentUserId: me,
                currentTrades: [current as NSDictionary],
                allTrades: [stale as NSDictionary, current as NSDictionary]
            ),
            "trade-live"
        )
    }

    func testDistanceAndConditionFilterTagsRoundTrip() {
        let filterVC = HLFilterViewController()
        XCTAssertEqual(filterVC.getTagForDistance(CGFloat(5)), 1)
        XCTAssertEqual(filterVC.getDistanceForTag(1), 5)
        XCTAssertEqual(filterVC.getTagForDistance(CGFloat(10)), 2)
        XCTAssertEqual(filterVC.getDistanceForTag(2), 10)
        XCTAssertEqual(filterVC.getTagForDistance(CGFloat(20)), 3)
        XCTAssertEqual(filterVC.getDistanceForTag(3), 20)
        XCTAssertEqual(filterVC.getTagForDistance(CGFloat(50)), 4)
        XCTAssertEqual(filterVC.getDistanceForTag(4), 50)
        XCTAssertEqual(filterVC.getTagForDistance(CGFloat(0)), 5)
        XCTAssertEqual(filterVC.getDistanceForTag(5), 0)
        XCTAssertEqual(filterVC.getTagForDistance(CGFloat(999)), 5)
        XCTAssertEqual(filterVC.getDistanceForTag(99), 0)

        XCTAssertEqual(filterVC.getTagForCond("new"), 12)
        XCTAssertEqual(filterVC.getCondForTag(12), "new")
        XCTAssertEqual(filterVC.getTagForCond("used"), 13)
        XCTAssertEqual(filterVC.getCondForTag(13), "used")
        XCTAssertEqual(filterVC.getTagForCond("all"), 14)
        XCTAssertEqual(filterVC.getCondForTag(14), "all")
        XCTAssertEqual(filterVC.getTagForCond("unknown"), 14)
        XCTAssertEqual(filterVC.getCondForTag(0), "all")
    }

    func testProductPhotoSlotSoftReadsNonImages() {
        let photos: NSMutableArray = [NSNull(), "https://hula.trading/p.jpg"]
        XCTAssertNil(CommonUtils.uiImage(at: 0, in: photos))
        XCTAssertNil(CommonUtils.uiImage(at: 1, in: photos))
        XCTAssertNil(CommonUtils.uiImage(at: -1, in: photos))
        XCTAssertNil(CommonUtils.uiImage(at: 2, in: photos))
        XCTAssertNil(CommonUtils.uiImage(at: 0, in: nil))
        XCTAssertNil(CommonUtils.uiImage(at: 0, in: []))
    }

    func testDocumentsDirectoryPathRejectsEmptySearchResults() {
        XCTAssertNil(CommonUtils.documentsDirectoryPath(from: []))
        XCTAssertNil(CommonUtils.documentsDirectoryPath(from: [""]))
        XCTAssertEqual(CommonUtils.documentsDirectoryPath(from: ["/tmp/docs"]), "/tmp/docs")
        XCTAssertNil(CommonUtils.sessionFilePath(fileName: "UserData.plist", documentsDirectory: ""))
        XCTAssertNil(CommonUtils.sessionFilePath(fileName: "", documentsDirectory: "/tmp/docs"))
        XCTAssertEqual(
            CommonUtils.sessionFilePath(fileName: "UserData.plist", documentsDirectory: "/tmp/docs"),
            "/tmp/docs/UserData.plist"
        )
        XCTAssertEqual(
            CommonUtils.sessionFilePath(fileName: "videoproof_a_b.mov", documentsDirectory: "/tmp/docs"),
            "/tmp/docs/videoproof_a_b.mov"
        )
    }

    // MARK: - Beyond #129: APNS dict alerts, star rating, tab login, create photo slots

    func testPushAlertTextReadsDictionaryBodyTitleAndSubtitle() {
        XCTAssertEqual(
            AppDelegate.pushAlertText(from: ["aps": ["alert": ["body": "Offer received"]]]),
            "Offer received"
        )
        XCTAssertEqual(
            AppDelegate.pushAlertText(from: ["aps": ["alert": ["title": "Hula", "body": "Your turn"]]]),
            "Your turn"
        )
        XCTAssertEqual(
            AppDelegate.pushAlertText(from: ["aps": ["alert": ["title": "Title only"]]]),
            "Title only"
        )
        XCTAssertEqual(
            AppDelegate.pushAlertText(from: ["aps": ["alert": ["subtitle": "Subtitle only"]]]),
            "Subtitle only"
        )
        XCTAssertNil(AppDelegate.pushAlertText(from: ["aps": ["alert": ["body": ""]]]))
        XCTAssertEqual(
            AppDelegate.pushAlertText(from: ["aps": ["alert": ["loc-key": "OFFER"]]]),
            "OFFER"
        )
        XCTAssertEqual(AppDelegate.nonEmptyAlertText("plain"), "plain")
        XCTAssertNil(AppDelegate.nonEmptyAlertText(""))
        XCTAssertNil(AppDelegate.nonEmptyAlertText(1))
    }

    func testStarRatingIgnoresNonButtonsAndOutOfRangeTags() {
        XCTAssertNil(StarRatingPolicy.rating(from: nil))
        XCTAssertNil(StarRatingPolicy.rating(from: UIView()))
        XCTAssertNil(StarRatingPolicy.rating(fromSenderTag: 10))
        XCTAssertNil(StarRatingPolicy.rating(fromSenderTag: 16))
        XCTAssertNil(StarRatingPolicy.rating(fromSenderTag: 0))

        let oneStar = UIButton(type: .custom)
        oneStar.tag = 11
        XCTAssertEqual(StarRatingPolicy.rating(from: oneStar), 1)

        let fiveStar = UIButton(type: .custom)
        fiveStar.tag = 15
        XCTAssertEqual(StarRatingPolicy.rating(from: fiveStar), 5)

        XCTAssertTrue(StarRatingPolicy.shouldFillStar(tag: 1, rating: 3))
        XCTAssertTrue(StarRatingPolicy.shouldFillStar(tag: 3, rating: 3))
        XCTAssertFalse(StarRatingPolicy.shouldFillStar(tag: 4, rating: 3))
        XCTAssertFalse(StarRatingPolicy.shouldFillStar(tag: 0, rating: 5))
        XCTAssertFalse(StarRatingPolicy.shouldAdvancePastRatingStep(points: 0))
        XCTAssertTrue(StarRatingPolicy.shouldAdvancePastRatingStep(points: 1))
        XCTAssertEqual(StarRatingPolicy.alertResponse(points: 0), "ok")
        XCTAssertEqual(StarRatingPolicy.alertResponse(points: 4), "4")
    }

    func testFeedbackReasonAppendSkipsMissingAndUnselectedChips() {
        XCTAssertEqual(
            FeedbackReasonPolicy.appended(existing: "", isSelected: nil, title: "Fair deal"),
            ""
        )
        XCTAssertEqual(
            FeedbackReasonPolicy.appended(existing: "", isSelected: false, title: "Fair deal"),
            ""
        )
        XCTAssertEqual(
            FeedbackReasonPolicy.appended(existing: "", isSelected: true, title: "Fair deal"),
            " Fair deal"
        )
        XCTAssertEqual(
            FeedbackReasonPolicy.appended(existing: " Fair deal", isSelected: true, title: "Fast delivery"),
            " Fair deal Fast delivery"
        )
        XCTAssertEqual(
            FeedbackReasonPolicy.appended(existing: " Fair deal", isSelected: true, title: nil),
            " Fair deal "
        )
    }

    func testTabLoginRequiresTenCharacterTokenAndGatesProtectedTabs() {
        XCTAssertFalse(TabLoginPolicy.isLoggedIn(token: nil))
        XCTAssertFalse(TabLoginPolicy.isLoggedIn(token: ""))
        XCTAssertFalse(TabLoginPolicy.isLoggedIn(token: String(repeating: Character("a"), count: 9)))
        XCTAssertTrue(TabLoginPolicy.isLoggedIn(token: String(repeating: Character("a"), count: 10)))
        XCTAssertTrue(TabLoginPolicy.isLoggedIn(token: String(repeating: Character("a"), count: 11)))

        XCTAssertTrue(TabLoginPolicy.shouldAllowTab(itemTag: 0, loggedIn: false))
        XCTAssertFalse(TabLoginPolicy.shouldAllowTab(itemTag: 1, loggedIn: false))
        XCTAssertFalse(TabLoginPolicy.shouldAllowTab(itemTag: 2, loggedIn: false))
        XCTAssertFalse(TabLoginPolicy.shouldAllowTab(itemTag: 3, loggedIn: false))
        XCTAssertTrue(TabLoginPolicy.shouldAllowTab(itemTag: 1, loggedIn: true))
        XCTAssertTrue(TabLoginPolicy.shouldAllowTab(itemTag: 0, loggedIn: true))

        XCTAssertNil(TabLoginPolicy.tabItem(at: 0, in: nil))
        XCTAssertNil(TabLoginPolicy.tabItem(at: 0, in: []))
        let home = UITabBarItem()
        let alerts = UITabBarItem()
        XCTAssertTrue(TabLoginPolicy.tabItem(at: 0, in: [home, alerts]) === home)
        XCTAssertTrue(TabLoginPolicy.tabItem(at: 1, in: [home, alerts]) === alerts)
        XCTAssertNil(TabLoginPolicy.tabItem(at: 2, in: [home, alerts]))
        XCTAssertNil(TabLoginPolicy.tabItem(at: -1, in: [home, alerts]))

        let homeVC = UIViewController()
        let alertsVC = UIViewController()
        XCTAssertEqual(TabLoginPolicy.itemTag(for: homeVC, in: [homeVC, alertsVC]), 0)
        XCTAssertEqual(TabLoginPolicy.itemTag(for: alertsVC, in: [homeVC, alertsVC]), 1)
        XCTAssertNil(TabLoginPolicy.itemTag(for: UIViewController(), in: [homeVC, alertsVC]))
        XCTAssertNil(TabLoginPolicy.itemTag(for: homeVC, in: nil))
        XCTAssertNil(TabLoginPolicy.itemTag(for: homeVC, in: []))
    }

    func testCreatePhotoSlotViewsSkipMismatchedAndNonViewEntries() {
        let image = UIImageView()
        let camera = UIButton(type: .custom)
        let delete = UIButton(type: .custom)
        let frame = UIView()
        let images: NSArray = [image]
        let cameras: NSArray = [camera]
        let deletes: NSArray = [delete]
        let frames: NSArray = [frame]

        let slot = HLPostProductViewController.photoSlotViews(
            at: 0,
            images: images,
            cameras: cameras,
            deletes: deletes,
            frames: frames
        )
        XCTAssertTrue(slot?.image === image)
        XCTAssertTrue(slot?.camera === camera)
        XCTAssertTrue(slot?.delete === delete)
        XCTAssertTrue(slot?.frame === frame)

        XCTAssertNil(HLPostProductViewController.photoSlotViews(
            at: 1,
            images: images,
            cameras: cameras,
            deletes: deletes,
            frames: frames
        ))
        XCTAssertNil(HLPostProductViewController.photoSlotViews(
            at: 0,
            images: [NSNull()],
            cameras: cameras,
            deletes: deletes,
            frames: frames
        ))
        XCTAssertNil(HLPostProductViewController.photoSlotViews(
            at: 0,
            images: images,
            cameras: ["not-a-button"],
            deletes: deletes,
            frames: frames
        ))
        XCTAssertNil(HLPostProductViewController.photoSlotViews(
            at: 0,
            images: images,
            cameras: cameras,
            deletes: deletes,
            frames: nil
        ))
        XCTAssertNil(HLPostProductViewController.controlTag(from: nil))
        XCTAssertNil(HLPostProductViewController.controlTag(from: UIView()))
        camera.tag = 2
        XCTAssertEqual(HLPostProductViewController.controlTag(from: camera), 2)
        XCTAssertEqual(ControlSenderPolicy.tag(from: camera), 2)
    }

    private func seededLiveBarterTrade() -> HulaTrade {
        let trade = HulaTrade()
        trade.tradeId = "trade-abc"
        trade.owner_id = "owner-1"
        trade.other_id = "other-2"
        trade.owner_products = ["prod-owner"]
        trade.other_products = ["prod-other"]
        trade.owner_money = 25
        trade.other_money = 10
        trade.owner_ready = true
        trade.other_ready = true
        trade.other_agree = true
        trade.num_bids = 3
        trade.last_bid_diff = ["prod-owner"]
        trade.owner_unread = 2
        return trade
    }

    func testLiveBarterSparsePayloadKeepsIdentityAndProducts() {
        let current = seededLiveBarterTrade()
        let payload: NSDictionary = [
            "ok": 1,
            "_id": "livebarter-oid-not-the-trade"
        ]
        let merged = HLBarterScreenViewController.mergingLiveBarterPayload(payload, into: current)
        XCTAssertEqual(merged.tradeId, "trade-abc")
        XCTAssertEqual(merged.owner_id, "owner-1")
        XCTAssertEqual(merged.other_id, "other-2")
        XCTAssertEqual(merged.owner_products, ["prod-owner"])
        XCTAssertEqual(merged.other_products, ["prod-other"])
        XCTAssertEqual(merged.owner_money, 25)
        XCTAssertEqual(merged.other_money, 10)
        XCTAssertTrue(merged.owner_ready)
        XCTAssertTrue(merged.other_ready)
        XCTAssertEqual(merged.num_bids, 3)
        XCTAssertEqual(merged.last_bid_diff, ["prod-owner"])
        XCTAssertEqual(merged.owner_unread, 2)
    }

    func testLiveBarterExplicitProductsApplyWithoutBlankingOwner() {
        let current = seededLiveBarterTrade()
        let payload: NSDictionary = [
            "owner_products": ["new-owner"],
            "other_products": ["new-other"],
            "owner_money": Float(5),
            "other_money": Float(0)
        ]
        let merged = HLBarterScreenViewController.mergingLiveBarterPayload(payload, into: current)
        XCTAssertEqual(merged.tradeId, "trade-abc")
        XCTAssertEqual(merged.owner_id, "owner-1")
        XCTAssertEqual(merged.owner_products, ["new-owner"])
        XCTAssertEqual(merged.other_products, ["new-other"])
        XCTAssertEqual(merged.owner_money, 5)
        XCTAssertEqual(merged.other_money, 0)
        XCTAssertTrue(merged.owner_ready)
        XCTAssertTrue(merged.other_ready)
    }

    func testLiveBarterEmptyProductArrayIsApplied() {
        let current = seededLiveBarterTrade()
        let payload: NSDictionary = [
            "owner_products": [] as [String],
            "other_products": ["kept-other"]
        ]
        let merged = HLBarterScreenViewController.mergingLiveBarterPayload(payload, into: current)
        XCTAssertEqual(merged.owner_products, [])
        XCTAssertEqual(merged.other_products, ["kept-other"])
        XCTAssertEqual(merged.tradeId, "trade-abc")
        XCTAssertEqual(merged.owner_id, "owner-1")
    }

    func testLiveBarterIntegerCashAndZeroOneReadyApply() {
        let current = seededLiveBarterTrade()
        let payload: NSDictionary = [
            "owner_money": 12,
            "other_money": 0,
            "owner_ready": 0,
            "other_ready": 1
        ]
        let merged = HLBarterScreenViewController.mergingLiveBarterPayload(payload, into: current)
        XCTAssertEqual(merged.owner_money, 12)
        XCTAssertEqual(merged.other_money, 0)
        XCTAssertFalse(merged.owner_ready)
        XCTAssertTrue(merged.other_ready)
        XCTAssertEqual(merged.tradeId, "trade-abc")
        XCTAssertEqual(merged.owner_products, ["prod-owner"])
    }

    func testLiveBarterBooleanCashDoesNotWipeAmounts() {
        let current = seededLiveBarterTrade()
        let payload: NSDictionary = [
            "owner_money": true,
            "other_money": false
        ]
        let merged = HLBarterScreenViewController.mergingLiveBarterPayload(payload, into: current)
        XCTAssertEqual(merged.owner_money, 25)
        XCTAssertEqual(merged.other_money, 10)
    }

    func testTradeRoomOptionsSnapshotIgnoresLaterCellReuse() {
        let presented = HLTradesCollectionViewCell.actionSnapshot(tradeId: "trade-B", userId: "user-B", status: "current")
        XCTAssertEqual(presented?.tradeId, "trade-B")
        XCTAssertEqual(presented?.userId, "user-B")

        let reused = HLTradesCollectionViewCell.actionSnapshot(tradeId: "trade-C", userId: "user-C", status: "current")
        XCTAssertEqual(reused?.tradeId, "trade-C")
        XCTAssertEqual(presented?.tradeId, "trade-B")
        XCTAssertEqual(presented?.userId, "user-B")

        XCTAssertNil(HLTradesCollectionViewCell.actionSnapshot(tradeId: "", userId: "user-B", status: "current"))
        XCTAssertNil(HLTradesCollectionViewCell.actionSnapshot(tradeId: "trade-B", userId: "user-B", status: "past"))
    }

    func testControlSenderTagSoftReadsButtons() {
        XCTAssertNil(ControlSenderPolicy.tag(from: nil))
        XCTAssertNil(ControlSenderPolicy.tag(from: UIView()))
        XCTAssertNil(ControlSenderPolicy.tag(from: "not-a-control"))

        let button = UIButton(type: .custom)
        button.tag = 25
        XCTAssertEqual(ControlSenderPolicy.tag(from: button), 25)

        let control = UIControl()
        control.tag = 4
        XCTAssertEqual(ControlSenderPolicy.tag(from: control), 4)
    }

    // MARK: - In-flight create callbacks pin to captured listing (#133)

    func testCreateCallbackDoesNotRetargetReplacementProduct() {
        let original = HulaProduct()
        let replacement = HulaProduct()
        original.productName = "Camera"
        replacement.productName = "Bike"

        ProductCreateSession.applyCreatedProductId("id-original", to: original)

        XCTAssertEqual(original.productId, "id-original")
        XCTAssertEqual(replacement.productId, "")
        XCTAssertEqual(replacement.productName, "Bike")
    }

    func testCreatePhotoCallbackWritesCapturedProductOnly() {
        let original = HulaProduct()
        let replacement = HulaProduct()
        original.arrProductPhotoLink = ProductCreateSession.preparedPhotoSlots()
        replacement.arrProductPhotoLink = ProductCreateSession.preparedPhotoSlots()

        let applied = ProductCreateSession.applyPhotoLink("https://hula.trading/a.jpg", at: 0, to: original)

        XCTAssertTrue(applied)
        XCTAssertTrue(ProductCreateSession.applyPhotoLink("https://hula.trading/d.jpg", at: 3, to: original))
        XCTAssertEqual(original.arrProductPhotoLink[0], "https://hula.trading/a.jpg")
        XCTAssertEqual(original.arrProductPhotoLink[3], "https://hula.trading/d.jpg")
        XCTAssertEqual(original.productImage, "https://hula.trading/a.jpg")
        XCTAssertEqual(replacement.arrProductPhotoLink[0], "")
        XCTAssertEqual(replacement.arrProductPhotoLink[3], "")
        XCTAssertEqual(replacement.productImage, "")
    }

    func testCreatePhotoCallbackRejectsOutOfRangeSlot() {
        let product = HulaProduct()
        product.arrProductPhotoLink = ProductCreateSession.preparedPhotoSlots()

        XCTAssertFalse(ProductCreateSession.applyPhotoLink("https://hula.trading/x.jpg", at: -1, to: product))
        XCTAssertFalse(ProductCreateSession.applyPhotoLink("https://hula.trading/x.jpg", at: 4, to: product))
        XCTAssertEqual(product.arrProductPhotoLink[0], "")
        XCTAssertEqual(product.productImage, "")
    }

    func testCompleteProfilePresentationRequiresSameTargetAndIdleModal() {
        let creating = HulaProduct()
        let other = HulaProduct()

        XCTAssertTrue(ProductCreateSession.shouldPresentCompleteProfile(
            captured: creating, current: creating, alreadyPresenting: false
        ))
        XCTAssertFalse(ProductCreateSession.shouldPresentCompleteProfile(
            captured: creating, current: other, alreadyPresenting: false
        ))
        XCTAssertFalse(ProductCreateSession.shouldPresentCompleteProfile(
            captured: creating, current: creating, alreadyPresenting: true
        ))
    }

    func testFirstLocalPhotoMissingDoesNotForceUnwrap() {
        let empty = HulaProduct()
        XCTAssertNil(ProductCreateSession.firstLocalPhoto(on: empty))

        let withNull = HulaProduct()
        withNull.arrProductPhotos.add(NSNull())
        XCTAssertNil(ProductCreateSession.firstLocalPhoto(on: withNull))

        let withPhoto = HulaProduct()
        withPhoto.arrProductPhotos.add(UIImage())
        XCTAssertNotNil(ProductCreateSession.firstLocalPhoto(on: withPhoto))
    }

    func testEmptyProductIdIsNotApplied() {
        let product = HulaProduct()
        product.productId = "keep-me"
        ProductCreateSession.applyCreatedProductId("", to: product)
        XCTAssertEqual(product.productId, "keep-me")
    }

    func testAttachGateUsesCapturedProductIdNotReplacement() {
        let captured = HulaProduct()
        captured.productId = ""
        let replacement = HulaProduct()
        replacement.productId = "id-replacement"

        XCTAssertFalse(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: captured.productId,
            imagesToUpload: 1,
            imagesAlreadyUploaded: 1
        ))
        ProductCreateSession.applyCreatedProductId("id-captured", to: captured)
        XCTAssertTrue(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: captured.productId,
            imagesToUpload: 1,
            imagesAlreadyUploaded: 1
        ))
        XCTAssertEqual(captured.productId, "id-captured")
        XCTAssertEqual(replacement.productId, "id-replacement")
    }

    func testCreateUploadProgressIsIsolatedPerSession() {
        let listingA = ProductCreateUploadProgress()
        let listingB = ProductCreateUploadProgress()
        listingA.toUpload = 2
        listingA.uploaded = 2
        listingB.toUpload = 3
        listingB.uploaded = 1

        XCTAssertTrue(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: "id-a",
            imagesToUpload: listingA.toUpload,
            imagesAlreadyUploaded: listingA.uploaded
        ))
        XCTAssertFalse(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: "id-b",
            imagesToUpload: listingB.toUpload,
            imagesAlreadyUploaded: listingB.uploaded
        ))

        listingB.uploaded = 3
        XCTAssertTrue(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: "id-b",
            imagesToUpload: listingB.toUpload,
            imagesAlreadyUploaded: listingB.uploaded
        ))
        XCTAssertEqual(listingA.uploaded, 2)
    }

    func testCreateFormBodyUsesCapturedProductNotReplacement() {
        let original = HulaProduct()
        original.productName = "Camera & Lens"
        original.productDescription = "mint"
        original.arrProductPhotoLink = ["https://hula.trading/a.jpg", "", "", ""]
        let replacement = HulaProduct()
        replacement.productName = "Bike"
        replacement.productDescription = "other"

        let body = HLMyProductsViewController.productFormPostString(
            for: original,
            latitude: 1.5,
            longitude: -2.25
        )
        XCTAssertTrue(body.contains("Camera"))
        XCTAssertFalse(body.contains("Bike"))
        XCTAssertFalse(body.contains("other"))
        XCTAssertTrue(body.contains("lat=1.5"))
        XCTAssertTrue(body.contains("lng=-2.25"))
    }

    // MARK: - Offer / live_barter / start-trade safety

    func testStringArrayFromJSONKeepsValidIdsWhenMixedWithNull() {
        XCTAssertEqual(CommonUtils.stringArrayFromJSON(["a", "b"]), ["a", "b"])
        XCTAssertEqual(CommonUtils.stringArrayFromJSON([] as [Any]), [] as [String])

        let mixed: NSArray = ["keep-me", NSNull(), "also"]
        XCTAssertEqual(CommonUtils.stringArrayFromJSON(mixed), ["keep-me", "also"])

        XCTAssertNil(CommonUtils.stringArrayFromJSON(nil))
        XCTAssertNil(CommonUtils.stringArrayFromJSON("not-an-array"))
        XCTAssertNil(CommonUtils.stringArrayFromJSON(true))
        XCTAssertNil(CommonUtils.stringArrayFromJSON([1, 2]))
    }

    func testNonEmptyTrimmedRejectsBlankIdentifiers() {
        XCTAssertNil(CommonUtils.nonEmptyTrimmed(nil))
        XCTAssertNil(CommonUtils.nonEmptyTrimmed(""))
        XCTAssertNil(CommonUtils.nonEmptyTrimmed("   "))
        XCTAssertEqual(CommonUtils.nonEmptyTrimmed(" trade-1 "), "trade-1")
    }

    func testTradeLoadFromAppliesMixedProductIdArrays() {
        let trade = HulaTrade()
        trade.owner_products = ["stale-owner"]
        trade.other_products = ["stale-other"]

        let ownerMixed: NSArray = ["prod-a", NSNull(), "prod-b"]
        trade.loadFrom(dict: [
            "owner_products": ownerMixed,
            "other_products": [1, 2]
        ] as NSDictionary)

        XCTAssertEqual(trade.owner_products, ["prod-a", "prod-b"])
        XCTAssertEqual(trade.other_products, ["stale-other"])
    }

    func testTradeLoadFromAppliesMixedBidDiffs() {
        let trade = HulaTrade()
        let ownerDiff: NSArray = ["keep", NSNull(), "me"]
        trade.loadFrom(dict: [
            "bids": [
                [
                    "owner_diff": ownerDiff,
                    "other_diff": [9, 8]
                ]
            ]
        ] as NSDictionary)

        XCTAssertEqual(trade.num_bids, 1)
        XCTAssertEqual(trade.last_bid_diff, ["keep", "me"])
    }

    func testLiveBarterMixedProductArrayAppliesWithoutWipingIdentity() {
        let current = seededLiveBarterTrade()
        let mixed: NSArray = ["new-a", NSNull(), "new-b"]
        let payload: NSDictionary = [
            "_id": "livebarter-oid-not-the-trade",
            "owner_products": mixed
        ]
        let merged = HLBarterScreenViewController.mergingLiveBarterPayload(payload, into: current)
        XCTAssertEqual(merged.tradeId, "trade-abc")
        XCTAssertEqual(merged.owner_id, "owner-1")
        XCTAssertEqual(merged.other_id, "other-2")
        XCTAssertEqual(merged.owner_products, ["new-a", "new-b"])
        XCTAssertEqual(merged.other_products, ["prod-other"])
    }

    func testLiveBarterUnparsableProductArrayKeepsCurrentIds() {
        let current = seededLiveBarterTrade()
        let payload: NSDictionary = [
            "owner_products": [1, 2]
        ]
        let merged = HLBarterScreenViewController.mergingLiveBarterPayload(payload, into: current)
        XCTAssertEqual(merged.owner_products, ["prod-owner"])
        XCTAssertEqual(merged.other_products, ["prod-other"])
    }

    func testOfferPathsRejectBlankTradeIdAndEncodeProductIds() {
        XCTAssertNil(HLSwappViewController.sanitizedTradeId(nil))
        XCTAssertNil(HLSwappViewController.sanitizedTradeId(""))
        XCTAssertNil(HLSwappViewController.sanitizedTradeId("   "))
        XCTAssertEqual(HLSwappViewController.sanitizedTradeId(" trade-1 "), "trade-1")
        XCTAssertEqual(
            HLSwappViewController.offerReadyURL(apiBase: "https://hula.trading/api/", tradeId: "t1"),
            "https://hula.trading/api/trades/t1/ready"
        )
        XCTAssertEqual(
            HLSwappViewController.offerUpdateURL(apiBase: "https://hula.trading/api/", tradeId: "t1"),
            "https://hula.trading/api/trades/t1"
        )
        XCTAssertNil(HLSwappViewController.offerReadyURL(apiBase: "https://hula.trading/api/", tradeId: ""))
        XCTAssertNil(HLSwappViewController.offerUpdateURL(apiBase: "https://hula.trading/api/", tradeId: "   "))
        XCTAssertEqual(
            HLSwappViewController.offerReadyURL(apiBase: "https://hula.trading/api/", tradeId: "t&1"),
            "https://hula.trading/api/trades/t%261/ready"
        )
        XCTAssertEqual(
            HLSwappViewController.offerUpdateURL(apiBase: "https://hula.trading/api/", tradeId: "t=1"),
            "https://hula.trading/api/trades/t%3D1"
        )

        let body = HLSwappViewController.offerPostString(
            status: HulaConstants.sent_status,
            ownerProducts: ["id&1", "id=2"],
            otherProducts: ["id+3"],
            ownerMoney: 10.9,
            otherMoney: 0,
            accepted: false
        )
        XCTAssertEqual(body.components(separatedBy: "&").count, 6)
        XCTAssertTrue(body.contains("owner_products=id%261,id%3D2"))
        XCTAssertTrue(body.contains("other_products=id%2B3"))
        XCTAssertTrue(body.contains("owner_money=10"))
        XCTAssertTrue(body.contains("other_money=0"))
        XCTAssertTrue(body.contains("accepted=false"))
        XCTAssertFalse(body.contains("id&1"))
    }

    func testLiveBarterPublishRejectsBlankTradeIdAndEncodesProductIds() {
        XCTAssertNil(HLBarterScreenViewController.liveBarterRequestURL(
            apiBase: "https://hula.trading/api/",
            tradeId: nil
        ))
        XCTAssertNil(HLBarterScreenViewController.liveBarterRequestURL(
            apiBase: "https://hula.trading/api/",
            tradeId: ""
        ))
        XCTAssertNil(HLBarterScreenViewController.liveBarterRequestURL(
            apiBase: "https://hula.trading/api/",
            tradeId: "   "
        ))
        XCTAssertEqual(
            HLBarterScreenViewController.liveBarterRequestURL(
                apiBase: "https://hula.trading/api/",
                tradeId: " t1 "
            ),
            "https://hula.trading/api/live_barter/t1"
        )
        XCTAssertEqual(
            HLBarterScreenViewController.liveBarterRequestURL(
                apiBase: "https://hula.trading/api/",
                tradeId: "t&1"
            ),
            "https://hula.trading/api/live_barter/t%261"
        )

        let body = HLBarterScreenViewController.liveBarterPostString(
            ownerIds: ["id&1"],
            otherIds: ["id=2"],
            ownerMoney: 5.5,
            otherMoney: 1.0
        )
        XCTAssertEqual(body.components(separatedBy: "&").count, 4)
        XCTAssertTrue(body.contains("owner_products=id%261"))
        XCTAssertTrue(body.contains("other_products=id%3D2"))
        XCTAssertTrue(body.contains("owner_money=5.5"))
        XCTAssertTrue(body.contains("other_money=1.0"))
    }

    func testStartTradePostStringRequiresOtherIdAndEncodesDelimiters() {
        XCTAssertNil(StartTradeUIPolicy.postString(productId: "p", otherId: nil))
        XCTAssertNil(StartTradeUIPolicy.postString(productId: "p", otherId: ""))
        XCTAssertNil(StartTradeUIPolicy.postString(productId: "p", otherId: "   "))

        let body = StartTradeUIPolicy.postString(productId: "p&1", otherId: "u=2")
        XCTAssertEqual(body, "product_id=p%261&other_id=u%3D2")

        let seller = StartTradeUIPolicy.postString(productId: "", otherId: "seller-9")
        XCTAssertEqual(seller, "product_id=&other_id=seller-9")
    }

    func testNestedChildViewControllersSkipMissingHierarchy() {
        XCTAssertEqual(HLSwappViewController.nestedChildViewControllers(from: nil).count, 0)
        XCTAssertEqual(HLSwappViewController.nestedChildViewControllers(from: UIViewController()).count, 0)
    }

    func testGestureViewTagSoftReadsMissingView() {
        XCTAssertNil(ControlSenderPolicy.viewTag(from: nil))

        let tap = UITapGestureRecognizer()
        XCTAssertNil(ControlSenderPolicy.viewTag(from: tap))

        let view = UIView()
        view.tag = 3
        view.addGestureRecognizer(tap)
        XCTAssertEqual(ControlSenderPolicy.viewTag(from: tap), 3)
    }

    func testTabImagesSkipMissingCatalogAssets() {
        XCTAssertNil(TabLoginPolicy.tabImages(from: nil))

        let image = UIImage()
        let images = TabLoginPolicy.tabImages(from: image)
        XCTAssertNotNil(images)
        XCTAssertEqual(images?.normal.renderingMode, .alwaysOriginal)
    }

    func testShouldTrimNavigationRootRequiresStack() {
        XCTAssertFalse(TabLoginPolicy.shouldTrimNavigationRoot(stackCount: nil))
        XCTAssertFalse(TabLoginPolicy.shouldTrimNavigationRoot(stackCount: 0))
        XCTAssertFalse(TabLoginPolicy.shouldTrimNavigationRoot(stackCount: 1))
        XCTAssertTrue(TabLoginPolicy.shouldTrimNavigationRoot(stackCount: 2))
    }

    // MARK: - Path-safe API URLs / page-control catalog

    func testEncodedPathSegmentRejectsBlankAndEncodesReservedCharacters() {
        XCTAssertNil(CommonUtils.encodedPathSegment(nil))
        XCTAssertNil(CommonUtils.encodedPathSegment(""))
        XCTAssertNil(CommonUtils.encodedPathSegment("   "))
        XCTAssertEqual(CommonUtils.encodedPathSegment(" trade-1 "), "trade-1")
        XCTAssertEqual(CommonUtils.encodedPathSegment("user_name.1"), "user_name.1")
        XCTAssertEqual(CommonUtils.encodedPathSegment("a/b"), "a%2Fb")
        XCTAssertEqual(CommonUtils.encodedPathSegment("a&b=c"), "a%26b%3Dc")
        XCTAssertEqual(CommonUtils.encodedPathSegment("a+b"), "a%2Bb")
        XCTAssertEqual(CommonUtils.encodedPathSegment("camera lens"), "camera%20lens")
        XCTAssertEqual(CommonUtils.encodedPathSegment("q?x#y"), "q%3Fx%23y")
        XCTAssertNil(CommonUtils.apiResourceURL(apiBase: "https://hula.trading/api/", path: []))
        XCTAssertNil(CommonUtils.apiResourceURL(apiBase: "https://hula.trading/api/", path: ["trades", nil]))
        XCTAssertEqual(
            CommonUtils.apiResourceURL(apiBase: "https://hula.trading/api", path: ["trades", "t1", "ready"]),
            "https://hula.trading/api/trades/t1/ready"
        )
    }

    func testSearchAndAutocompleteURLsRejectBlankAndEncodeKeywords() {
        XCTAssertNil(HLSearchResultViewController.productsSearchURL(
            apiBase: "https://hula.trading/api/",
            keyword: nil
        ))
        XCTAssertNil(HLSearchResultViewController.productsSearchURL(
            apiBase: "https://hula.trading/api/",
            keyword: "   "
        ))
        XCTAssertEqual(
            HLSearchResultViewController.productsSearchURL(
                apiBase: "https://hula.trading/api/",
                keyword: "camera & lens"
            ),
            "https://hula.trading/api/products/search/camera%20%26%20lens"
        )
        XCTAssertNil(HLSearchResultViewController.productsCategoryURL(
            apiBase: "https://hula.trading/api/",
            categoryId: nil
        ))
        XCTAssertNil(HLSearchResultViewController.productsCategoryURL(
            apiBase: "https://hula.trading/api/",
            categoryId: ""
        ))
        XCTAssertEqual(
            HLSearchResultViewController.productsCategoryURL(
                apiBase: "https://hula.trading/api/",
                categoryId: "cat-9"
            ),
            "https://hula.trading/api/products/category/cat-9"
        )
        XCTAssertNil(HLHomeViewController.autocompleteRequestURL(
            apiBase: "https://hula.trading/api/",
            keyword: ""
        ))
        XCTAssertEqual(
            HLHomeViewController.autocompleteRequestURL(
                apiBase: "https://hula.trading/api/",
                keyword: "bike/part"
            ),
            "https://hula.trading/api/search/auto/bike%2Fpart"
        )
    }

    func testValidateNickURLRejectsBlankAndKeepsHyphens() {
        XCTAssertNil(HLSignUpViewController.validateNickURL(
            apiBase: "https://hula.trading/api/",
            nick: nil
        ))
        XCTAssertNil(HLSignUpViewController.validateNickURL(
            apiBase: "https://hula.trading/api/",
            nick: "  "
        ))
        XCTAssertEqual(
            HLSignUpViewController.validateNickURL(
                apiBase: "https://hula.trading/api/",
                nick: "user-name"
            ),
            "https://hula.trading/api/users/validatenick/user-name"
        )
        XCTAssertEqual(
            HLSignUpViewController.validateNickURL(
                apiBase: "https://hula.trading/api/",
                nick: "user name"
            ),
            "https://hula.trading/api/users/validatenick/user%20name"
        )
    }

    func testReportAndRequestVideoURLsRejectBlankIdsAndEncodeDelimiters() {
        XCTAssertNil(HLSellerInfoViewController.reportUserURL(
            apiBase: "https://hula.trading/api/",
            userId: nil
        ))
        XCTAssertNil(HLDashboardViewController.reportUserURL(
            apiBase: "https://hula.trading/api/",
            userId: ""
        ))
        XCTAssertEqual(
            HLSellerInfoViewController.reportUserURL(
                apiBase: "https://hula.trading/api/",
                userId: "u&1"
            ),
            "https://hula.trading/api/users/report/u%261"
        )
        XCTAssertEqual(
            HLDashboardViewController.reportUserURL(
                apiBase: "https://hula.trading/api/",
                userId: "u1"
            ),
            "https://hula.trading/api/users/report/u1"
        )
        XCTAssertNil(HLProductDetailViewController.reportProductURL(
            apiBase: "https://hula.trading/api/",
            productId: "   "
        ))
        XCTAssertEqual(
            HLProductDetailViewController.reportProductURL(
                apiBase: "https://hula.trading/api/",
                productId: "p=2"
            ),
            "https://hula.trading/api/products/report/p%3D2"
        )
        XCTAssertNil(HLProductModalViewController.requestVideoURL(
            apiBase: "https://hula.trading/api/",
            productId: nil,
            tradeId: "t1"
        ))
        XCTAssertNil(HLProductModalViewController.requestVideoURL(
            apiBase: "https://hula.trading/api/",
            productId: "p1",
            tradeId: ""
        ))
        XCTAssertEqual(
            HLProductModalViewController.requestVideoURL(
                apiBase: "https://hula.trading/api/",
                productId: "p/1",
                tradeId: "t&2"
            ),
            "https://hula.trading/api/products/p%2F1/requestvideo/t%262"
        )
    }

    func testTradeAndNotificationURLsRejectBlankIds() {
        XCTAssertNil(HLNotificationsViewController.tradeUpdateURL(
            apiBase: "https://hula.trading/api/",
            tradeId: nil
        ))
        XCTAssertNil(HLNotificationsViewController.tradeAgreeURL(
            apiBase: "https://hula.trading/api/",
            tradeId: "  "
        ))
        XCTAssertEqual(
            HLNotificationsViewController.tradeAgreeURL(
                apiBase: "https://hula.trading/api/",
                tradeId: "t&9"
            ),
            "https://hula.trading/api/trades/t%269/agree"
        )
        XCTAssertEqual(
            HLDashboardViewController.tradeUpdateURL(
                apiBase: "https://hula.trading/api/",
                tradeId: "t1"
            ),
            "https://hula.trading/api/trades/t1"
        )
        XCTAssertNil(HLNotificationsViewController.notificationDeleteURL(
            apiBase: "https://hula.trading/api/",
            notificationId: ""
        ))
        XCTAssertEqual(
            HLNotificationsViewController.notificationReadURL(
                apiBase: "https://hula.trading/api/",
                notificationId: "n/1"
            ),
            "https://hula.trading/api/notifications/n%2F1"
        )
        XCTAssertEqual(
            HLNotificationsViewController.notificationDeleteURL(
                apiBase: "https://hula.trading/api/",
                notificationId: "n1"
            ),
            "https://hula.trading/api/notifications/delete/n1"
        )
    }

    func testUploadRequestURLRejectsBlankResource() {
        XCTAssertNil(HLDataManager.uploadRequestURL(apiBase: "https://hula.trading/api/", resource: nil))
        XCTAssertNil(HLDataManager.uploadRequestURL(apiBase: "https://hula.trading/api/", resource: ""))
        XCTAssertEqual(
            HLDataManager.uploadRequestURL(apiBase: "https://hula.trading/api/", resource: "image")?.absoluteString,
            "https://hula.trading/api/upload/image"
        )
        XCTAssertEqual(
            HLDataManager.uploadRequestURL(apiBase: "https://hula.trading/api/", resource: "video")?.absoluteString,
            "https://hula.trading/api/upload/video"
        )
    }

    func testFeedbackPostStringEncodesStringValDelimiters() {
        let body = CommonUtils.feedbackPostString(
            tradeId: "t1",
            userId: "u1",
            comments: "thanks&more",
            val: "3=stars"
        )
        XCTAssertEqual(body.components(separatedBy: "&").count, 4)
        XCTAssertTrue(body.contains("comments=thanks%26more"))
        XCTAssertTrue(body.contains("val=3%3Dstars"))
        XCTAssertFalse(body.contains("val=3=stars"))
    }

    func testPageControlCatalogImagesRequireAllFourAssets() {
        XCTAssertNil(PageControlPolicy.catalogImages(
            home: nil,
            homeSelected: UIImage(),
            page: UIImage(),
            pageSelected: UIImage()
        ))
        XCTAssertNil(PageControlPolicy.catalogImages(
            home: UIImage(),
            homeSelected: nil,
            page: UIImage(),
            pageSelected: UIImage()
        ))
        XCTAssertNil(PageControlPolicy.catalogImages(
            home: UIImage(),
            homeSelected: UIImage(),
            page: nil,
            pageSelected: UIImage()
        ))
        XCTAssertNil(PageControlPolicy.catalogImages(
            home: UIImage(),
            homeSelected: UIImage(),
            page: UIImage(),
            pageSelected: nil
        ))
        let images = PageControlPolicy.catalogImages(
            home: UIImage(),
            homeSelected: UIImage(),
            page: UIImage(),
            pageSelected: UIImage()
        )
        XCTAssertNotNil(images)
    }

    // MARK: - Remaining ID path encoding / nick display

    func testUserAndProductImageURLsRejectBlankAndEncodeIds() {
        XCTAssertNil(CommonUtils.userImageURL(apiBase: "https://hula.trading/api/", userId: nil))
        XCTAssertNil(CommonUtils.userImageURL(apiBase: "https://hula.trading/api/", userId: ""))
        XCTAssertNil(CommonUtils.userImageURL(apiBase: "https://hula.trading/api/", userId: "   "))
        XCTAssertEqual(
            CommonUtils.userImageURL(apiBase: "https://hula.trading/api/", userId: "u&1"),
            "https://hula.trading/api/users/u%261/image"
        )
        XCTAssertEqual(
            HLProductDetailViewController.sellerImageURL(
                apiBase: "https://hula.trading/api/",
                ownerId: "owner/1"
            ),
            "https://hula.trading/api/users/owner%2F1/image"
        )
        XCTAssertNil(CommonUtils.productImageURL(apiBase: "https://hula.trading/api/", productId: nil))
        XCTAssertEqual(
            CommonUtils.productImageURL(apiBase: "https://hula.trading/api/", productId: "p=2"),
            "https://hula.trading/api/products/p%3D2/image"
        )
        XCTAssertEqual(
            HLNotificationsViewController.userImageURL(
                apiBase: "https://hula.trading/api/",
                userId: "from+id"
            ),
            "https://hula.trading/api/users/from%2Bid/image"
        )
        XCTAssertEqual(
            CommonUtils.sharedInstance.userImageURL(userId: ""),
            ""
        )
        XCTAssertEqual(
            CommonUtils.sharedInstance.productImageURL(productId: "p1"),
            HulaConstants.apiURL + "products/p1/image"
        )
    }

    func testProductAndUserResourceURLsRejectBlankAndEncodeIds() {
        XCTAssertNil(HLDataManager.productURL(apiBase: "https://hula.trading/api/", productId: nil))
        XCTAssertNil(HLDataManager.productURL(apiBase: "https://hula.trading/api/", productId: "  "))
        XCTAssertEqual(
            HLDataManager.productURL(apiBase: "https://hula.trading/api/", productId: "p/1"),
            "https://hula.trading/api/products/p%2F1"
        )
        XCTAssertEqual(
            HulaProduct.updateURL(apiBase: "https://hula.trading/api/", productId: "p&1"),
            "https://hula.trading/api/products/p%261"
        )
        XCTAssertEqual(
            HLPastTradeViewController.productURL(apiBase: "https://hula.trading/api/", productId: "p1"),
            "https://hula.trading/api/products/p1"
        )
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: "https://hula.trading/api/", userId: ""))
        XCTAssertEqual(
            HLDataManager.userProfileURL(apiBase: "https://hula.trading/api/", userId: "u=9"),
            "https://hula.trading/api/users/u%3D9"
        )
        XCTAssertEqual(
            HulaUser.updateURL(apiBase: "https://hula.trading/api/", userId: "u1"),
            "https://hula.trading/api/users/u1"
        )
        XCTAssertNil(HulaUser.resendValidationURL(apiBase: "https://hula.trading/api/", userId: nil))
        XCTAssertEqual(
            HulaUser.resendValidationURL(apiBase: "https://hula.trading/api/", userId: "u/2"),
            "https://hula.trading/api/users/resend/u%2F2"
        )
        XCTAssertNil(HulaTrade.resourceURL(apiBase: "https://hula.trading/api/", tradeId: ""))
        XCTAssertEqual(
            HulaTrade.resourceURL(apiBase: "https://hula.trading/api/", tradeId: "t&9"),
            "https://hula.trading/api/trades/t%269"
        )
        XCTAssertEqual(
            HLSellerInfoViewController.tradeUpdateURL(apiBase: "https://hula.trading/api/", tradeId: "t1"),
            "https://hula.trading/api/trades/t1"
        )
        XCTAssertEqual(
            HLSellerInfoViewController.tradeAgreeURL(apiBase: "https://hula.trading/api/", tradeId: "t=2"),
            "https://hula.trading/api/trades/t%3D2/agree"
        )
    }

    func testInventoryNearDeleteAndNickURLsRejectBlankAndEncodeIds() {
        XCTAssertNil(HLMyProductsViewController.userProductsURL(
            apiBase: "https://hula.trading/api/",
            userId: nil
        ))
        XCTAssertNil(HLBarterScreenViewController.userProductsURL(
            apiBase: "https://hula.trading/api/",
            userId: "   "
        ))
        XCTAssertEqual(
            HLMyProductsViewController.userProductsURL(
                apiBase: "https://hula.trading/api/",
                userId: "u&1"
            ),
            "https://hula.trading/api/products/user/u%261"
        )
        XCTAssertEqual(
            HLHomeViewController.productsNearURL(
                apiBase: "https://hula.trading/api/",
                latitude: 37.5,
                longitude: -122.25
            ),
            "https://hula.trading/api/products/near/37.5/-122.25"
        )
        XCTAssertNil(HLEditProductMainViewController.productDeleteURL(
            apiBase: "https://hula.trading/api/",
            productId: ""
        ))
        XCTAssertEqual(
            HLEditProductMainViewController.productDeleteURL(
                apiBase: "https://hula.trading/api/",
                productId: "p/del"
            ),
            "https://hula.trading/api/products/p%2Fdel/delete"
        )
        XCTAssertNil(HLSwappViewController.userNickURL(
            apiBase: "https://hula.trading/api/",
            userId: nil
        ))
        XCTAssertEqual(
            HLSwappViewController.userNickURL(
                apiBase: "https://hula.trading/api/",
                userId: "peer&id"
            ),
            "https://hula.trading/api/users/peer%26id/nick"
        )
    }

    func testTradeWithButtonTitleSkipsMissingNickWithoutCrashing() {
        XCTAssertEqual(CommonUtils.displayNick(nil), "")
        XCTAssertEqual(CommonUtils.displayNick("   "), "")
        XCTAssertEqual(CommonUtils.displayNick(" Alice "), "Alice")

        let trading = CommonUtils.tradeWithButtonTitle(currentlyTrading: true, nick: "Ada")
        XCTAssertEqual(trading, NSLocalizedString("Currently trading with", comment: "") + " Ada")
        let idleMissing = CommonUtils.tradeWithButtonTitle(currentlyTrading: false, nick: nil)
        XCTAssertEqual(idleMissing, NSLocalizedString("Trade with", comment: ""))
        let idleBlank = CommonUtils.tradeWithButtonTitle(currentlyTrading: false, nick: "  ")
        XCTAssertEqual(idleBlank, NSLocalizedString("Trade with", comment: ""))
        let tradingBlank = CommonUtils.tradeWithButtonTitle(currentlyTrading: true, nick: "")
        XCTAssertEqual(tradingBlank, NSLocalizedString("Currently trading with", comment: ""))
    }

    // MARK: - Collection endpoints, auth form bodies, legal URLs, debug description

    func testApiCollectionURLRejectsBlankAndEncodesResource() {
        XCTAssertNil(CommonUtils.apiCollectionURL(apiBase: "https://hula.trading/api/", resource: nil))
        XCTAssertNil(CommonUtils.apiCollectionURL(apiBase: "https://hula.trading/api/", resource: ""))
        XCTAssertNil(CommonUtils.apiCollectionURL(apiBase: "https://hula.trading/api/", resource: "   "))
        XCTAssertEqual(
            CommonUtils.apiCollectionURL(apiBase: "https://hula.trading/api/", resource: "categories"),
            "https://hula.trading/api/categories"
        )
        XCTAssertEqual(
            CommonUtils.apiCollectionURL(apiBase: "https://hula.trading/api/", resource: "foo/bar"),
            "https://hula.trading/api/foo%2Fbar"
        )
        XCTAssertEqual(
            CommonUtils.apiCollectionURL(
                apiBase: "https://hula.trading/api/",
                resource: "products",
                trailingSlash: true
            ),
            "https://hula.trading/api/products/"
        )
        XCTAssertEqual(
            CommonUtils.apiCollectionURL(
                apiBase: "https://hula.trading/api/",
                resource: "trades",
                trailingSlash: false
            ),
            "https://hula.trading/api/trades"
        )
    }

    func testAuthAndListCollectionURLsRejectBlankBaseResource() {
        XCTAssertEqual(
            HLDataManager.categoriesURL(apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/categories"
        )
        XCTAssertEqual(
            HLDataManager.tradesCollectionURL(apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/trades"
        )
        XCTAssertEqual(
            HulaTrade.createURL(apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/trades"
        )
        XCTAssertEqual(
            HLDataManager.authenticateURL(apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/authenticate"
        )
        XCTAssertEqual(
            HLDataManager.facebookAuthURL(apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/fbauth"
        )
        XCTAssertEqual(
            HLDataManager.signupURL(apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/signup"
        )
        XCTAssertEqual(
            HLDataManager.notificationsURL(apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/notifications"
        )
        XCTAssertEqual(
            HLProfileViewController.meURL(apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/me"
        )
        XCTAssertEqual(
            HLSwappViewController.feedbackURL(apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/feedback"
        )
        XCTAssertEqual(
            HLFinalFeedbackViewController.feedbackURL(apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/feedback"
        )
    }

    func testCreateCollectionURLsKeepHistoricalTrailingSlash() {
        XCTAssertEqual(
            HLMyProductsViewController.productsCreateURL(apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/products/"
        )
        XCTAssertEqual(
            HLSellerInfoViewController.tradesCreateURL(apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/trades/"
        )
        XCTAssertEqual(
            HLProductDetailViewController.tradesCreateURL(apiBase: "https://hula.trading/api/"),
            "https://hula.trading/api/trades/"
        )
        XCTAssertNotEqual(
            HLSellerInfoViewController.tradesCreateURL(apiBase: "https://hula.trading/api/"),
            HulaTrade.createURL(apiBase: "https://hula.trading/api/")
        )
    }

    func testLoginSignupAndFacebookPostStringsEncodeDelimiters() {
        let login = HLDataManager.loginPostString(email: "a+b@c.com", pass: "p&q=r")
        XCTAssertEqual(login, "email=a%2Bb@c.com&pass=p%26q%3Dr")
        XCTAssertFalse(login.contains("email=a+b"))
        XCTAssertEqual(login.components(separatedBy: "&").count, 2)

        let signup = HLDataManager.signupPostString(email: "e=mail@x.com", nick: "n&ick", pass: "p+w")
        XCTAssertTrue(signup.contains("email=e%3Dmail@x.com"))
        XCTAssertTrue(signup.contains("pass=p%2Bw"))
        XCTAssertTrue(signup.contains("name=n%26ick"))
        XCTAssertTrue(signup.contains("nick=n%26ick"))
        XCTAssertEqual(signup.components(separatedBy: "&").count, 4)

        let fb = HLDataManager.facebookAuthPostString(token: "tok&en=1+2")
        XCTAssertEqual(fb, "fbtoken=tok%26en%3D1%2B2")
    }

    func testUserDebugDescriptionSkipsNilIdentityWithoutCrashing() {
        let empty = HulaUser.debugDescriptionText(userId: nil, nick: nil, location: nil)
        XCTAssertTrue(empty.contains("User id: "))
        XCTAssertTrue(empty.contains("nick:"))
        XCTAssertFalse(empty.contains("nil"))

        let filled = HulaUser.debugDescriptionText(
            userId: "u1",
            nick: "Ada",
            location: CLLocation(latitude: 1.5, longitude: -2.25)
        )
        XCTAssertTrue(filled.contains("User id: u1"))
        XCTAssertTrue(filled.contains("Ada"))
        XCTAssertTrue(filled.contains("1.5"))
        XCTAssertTrue(filled.contains("-2.25"))

        let user = HulaUser()
        user.userId = nil
        user.userNick = nil
        user.location = nil
        let rendered = user.description
        XCTAssertTrue(rendered.contains("User id: "))
    }

    func testOpenableURLRejectsBlankAndBuildsLegalHelpLinks() {
        XCTAssertNil(CommonUtils.openableURL(nil))
        XCTAssertNil(CommonUtils.openableURL(""))
        XCTAssertNil(CommonUtils.openableURL("   "))
        XCTAssertNil(CommonUtils.openableURL("not a url"))
        XCTAssertEqual(
            CommonUtils.openableURL("https://hula.trading/legal.html"),
            URL(string: "https://hula.trading/legal.html")
        )
        XCTAssertEqual(
            HLSignUpViewController.legalURL(),
            URL(string: "https://hula.trading/legal.html")
        )
        XCTAssertEqual(
            HLIdentificationViewController.legalURL(),
            URL(string: "https://hula.trading/legal.html")
        )
        XCTAssertEqual(
            HLSettingViewController.helpURL(),
            URL(string: "https://hula.trading/")
        )
    }

    // MARK: - Auth fields, splash token, remaining share/chat/reset URLs

    func testAuthFormPolicyRejectsNilAndShortCredentials() {
        XCTAssertEqual(AuthFormPolicy.fieldText(nil), "")
        XCTAssertEqual(AuthFormPolicy.fieldText(" ada "), " ada ")
        XCTAssertFalse(AuthFormPolicy.shouldEnableNext(text: nil))
        XCTAssertFalse(AuthFormPolicy.shouldEnableNext(text: ""))
        XCTAssertFalse(AuthFormPolicy.shouldEnableNext(text: String(repeating: Character("a"), count: 4)))
        XCTAssertTrue(AuthFormPolicy.shouldEnableNext(text: String(repeating: Character("a"), count: 5)))
        XCTAssertFalse(AuthFormPolicy.shouldEnableLogin(
            email: "a@b.c",
            password: String(repeating: Character("p"), count: 4)
        ))
        XCTAssertFalse(AuthFormPolicy.shouldEnableLogin(email: nil, password: "password"))
        XCTAssertNil(AuthFormPolicy.loginCredentials(email: nil, password: "password"))
        XCTAssertNil(AuthFormPolicy.loginCredentials(email: "user@x.com", password: "ab"))
        let creds = AuthFormPolicy.loginCredentials(email: "user@x.com", password: "secret")
        XCTAssertEqual(creds?.email, "user@x.com")
        XCTAssertEqual(creds?.password, "secret")
        XCTAssertFalse(AuthFormPolicy.shouldAdvanceSignup(fieldText: nil))
        XCTAssertFalse(AuthFormPolicy.shouldAdvanceSignup(fieldText: ""))
        XCTAssertTrue(AuthFormPolicy.shouldAdvanceSignup(fieldText: " "))
        XCTAssertTrue(AuthFormPolicy.shouldAdvanceSignup(fieldText: "nick"))
    }

    func testSplashSkipUsesLoginTokenGateWithoutUnwrapping() {
        XCTAssertFalse(HLMainViewController.shouldSkipSplashVideo(token: nil))
        XCTAssertFalse(HLMainViewController.shouldSkipSplashVideo(token: ""))
        XCTAssertFalse(HLMainViewController.shouldSkipSplashVideo(
            token: String(repeating: Character("a"), count: 9)
        ))
        XCTAssertTrue(HLMainViewController.shouldSkipSplashVideo(
            token: String(repeating: Character("a"), count: 10)
        ))
        XCTAssertEqual(
            HLMainViewController.shouldSkipSplashVideo(token: String(repeating: Character("a"), count: 10)),
            TabLoginPolicy.isLoggedIn(token: String(repeating: Character("a"), count: 10))
        )
    }

    func testResetMailURLRejectsShortEmailAndPreservesAtPlus() {
        XCTAssertNil(CommonUtils.resetMailURL(apiBase: "https://hula.trading/api/", email: nil))
        XCTAssertNil(CommonUtils.resetMailURL(apiBase: "https://hula.trading/api/", email: ""))
        XCTAssertNil(CommonUtils.resetMailURL(apiBase: "https://hula.trading/api/", email: "a@b"))
        XCTAssertNil(HLResetPassViewController.resetMailURL(
            apiBase: "https://hula.trading/api/",
            email: "   "
        ))
        XCTAssertEqual(
            HLResetPassViewController.resetMailURL(
                apiBase: "https://hula.trading/api/",
                email: "  user+tag@example.com "
            ),
            "https://hula.trading/api/users/resetmail/" +
                ("user+tag@example.com".addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? "")
        )
        let encoded = CommonUtils.resetMailURL(
            apiBase: "https://hula.trading/api",
            email: "user+tag@example.com"
        )
        XCTAssertNotNil(encoded)
        XCTAssertTrue(encoded?.contains("user+tag@example.com") ?? false)
        XCTAssertFalse(encoded?.contains("user%2Btag") ?? true)
        XCTAssertEqual(
            CommonUtils.encodedPathSegment("user+tag@example.com"),
            "user%2Btag%40example.com"
        )
    }

    func testFacebookAppInviteURLsSkipBlankAndBuildPlaceholders() {
        XCTAssertNil(FacebookInvitePolicy.inviteURLs(appLink: nil))
        XCTAssertNil(FacebookInvitePolicy.inviteURLs(appLink: ""))
        XCTAssertNil(FacebookInvitePolicy.inviteURLs(appLink: "   "))
        XCTAssertNil(FacebookInvitePolicy.inviteURLs(appLink: "not a url"))
        let urls = FacebookInvitePolicy.inviteURLs()
        XCTAssertEqual(urls?.appLink, URL(string: "https://fb.me/YOUR_FACEBOOK_APP_ID"))
        XCTAssertEqual(urls?.previewImageURL, URL(string: "https://hula.trading/img/logo-big.png"))
        let previewMissing = FacebookInvitePolicy.inviteURLs(previewImage: "")
        XCTAssertEqual(previewMissing?.appLink, URL(string: "https://fb.me/YOUR_FACEBOOK_APP_ID"))
        XCTAssertNil(previewMissing?.previewImageURL)
        XCTAssertEqual(
            HLSettingViewController.facebookAppInviteURLs()?.appLink,
            HLSwappViewController.facebookAppInviteURLs()?.appLink
        )
    }

    func testProductDebugDescriptionSkipsNilIdentityWithoutCrashing() {
        let empty = HulaProduct.debugDescriptionText(productId: nil, name: nil, distance: nil)
        XCTAssertTrue(empty.contains("Product id: "))
        XCTAssertTrue(empty.contains("name:"))
        XCTAssertTrue(empty.contains("dist:   0"))
        XCTAssertFalse(empty.contains("nil"))

        let filled = HulaProduct.debugDescriptionText(productId: "p1", name: "Bike", distance: 12.5)
        XCTAssertTrue(filled.contains("Product id: p1"))
        XCTAssertTrue(filled.contains("Bike"))
        XCTAssertTrue(filled.contains("12.5"))

        XCTAssertNil(HulaProduct.debugDistance(productLocation: nil, userLocation: CLLocation(latitude: 0, longitude: 0)))
        XCTAssertNil(HulaProduct.debugDistance(
            productLocation: CLLocation(latitude: 0, longitude: 0),
            userLocation: nil
        ))
        let dist = HulaProduct.debugDistance(
            productLocation: CLLocation(latitude: 0, longitude: 0),
            userLocation: CLLocation(latitude: 0, longitude: 0)
        )
        XCTAssertNotNil(dist)
        XCTAssertEqual(dist!, 0.0)

        let product = HulaProduct()
        product.productId = nil
        product.productName = nil
        product.productLocation = nil
        let rendered = product.description
        XCTAssertTrue(rendered.contains("Product id: "))
    }

    func testChatPostStringEncodesMessageDelimiters() {
        let body = ChatViewController.chatPostString(message: "hi&there=ok+1")
        XCTAssertEqual(body, "message=hi%26there%3Dok%2B1")
        XCTAssertEqual(body.components(separatedBy: "&").count, 1)
        XCTAssertFalse(body.contains("hi&there"))
    }

    func testTradeStatusPostStringEncodesDelimiters() {
        XCTAssertEqual(
            CommonUtils.tradeStatusPostString(status: HulaConstants.cancel_status),
            "status=closed"
        )
        let encoded = CommonUtils.tradeStatusPostString(status: "closed&x=1+2")
        XCTAssertEqual(encoded, "status=closed%26x%3D1%2B2")
        XCTAssertEqual(encoded.components(separatedBy: "&").count, 1)
    }

    func testBarterResolvedProductImageFallsBackWithoutForceUnwrap() {
        XCTAssertEqual(
            HLBarterScreenViewController.resolvedProductImage(
                from: ["image_url": "https://cdn.example/p.jpg"],
                productId: "p1"
            ),
            "https://cdn.example/p.jpg"
        )
        XCTAssertEqual(
            HLBarterScreenViewController.resolvedProductImage(
                from: ["image_url": ""],
                productId: "p1"
            ),
            ""
        )
        let fallback = HLBarterScreenViewController.resolvedProductImage(
            from: [:],
            productId: "p1"
        )
        XCTAssertEqual(fallback, CommonUtils.sharedInstance.productImageURL(productId: "p1"))
        XCTAssertEqual(
            HLBarterScreenViewController.resolvedProductImage(
                from: [:],
                productId: "p&1"
            ),
            CommonUtils.sharedInstance.productImageURL(productId: "p&1")
        )
    }

    func testMultipleDealsLabelRequiresCountGreaterThanOne() {
        XCTAssertNil(HLProductModalViewController.multipleDealsLabelText(tradingCount: nil))
        XCTAssertNil(HLProductModalViewController.multipleDealsLabelText(tradingCount: 0))
        XCTAssertNil(HLProductModalViewController.multipleDealsLabelText(tradingCount: 1))
        let text = HLProductModalViewController.multipleDealsLabelText(tradingCount: 2)
        XCTAssertEqual(text, "2 " + NSLocalizedString("trades", comment: ""))
        XCTAssertEqual(
            HLProductModalViewController.multipleDealsLabelText(tradingCount: 9),
            "9 " + NSLocalizedString("trades", comment: "")
        )
    }

    func testShareRewardExtraRoomCapsAtFifty() {
        XCTAssertTrue(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 3))
        XCTAssertTrue(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 49))
        XCTAssertFalse(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 50))
        XCTAssertFalse(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 51))
    }

    func testSettingsAlertThumbnailSkipsMissingAsset() {
        XCTAssertFalse(HLSettingViewController.shouldShowAlertThumbnail(nil))
        XCTAssertTrue(HLSettingViewController.shouldShowAlertThumbnail(UIImage()))
    }

    // MARK: - Label metrics, search keywords, description height

    func testLabelMetricsTextTreatsNilAsEmpty() {
        XCTAssertEqual(LabelMetricsPolicy.text(nil), "")
        XCTAssertEqual(LabelMetricsPolicy.text(""), "")
        XCTAssertEqual(LabelMetricsPolicy.text(" bike "), " bike ")
        XCTAssertEqual(HLHomeViewController.searchKeyword(from: nil), "")
        XCTAssertEqual(HLHomeViewController.searchKeyword(from: "camera"), "camera")
        XCTAssertEqual(HLPostProductViewController.publishTitle(nil), "")
        XCTAssertEqual(HLPostProductViewController.publishTitle("Bike"), "Bike")
        XCTAssertEqual(HLCompleteProductProfileViewController.descriptionFieldText(nil), "")
        XCTAssertEqual(HLEditFieldViewController.savedFieldText(nil), "")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(nil), "")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(" Used "), " Used ")
    }

    func testLabelMetricsLayoutHeightUsesSystemFontWhenFontMissing() {
        let font = UIFont.systemFont(ofSize: LabelMetricsPolicy.defaultFontSize)
        let withFont = LabelMetricsPolicy.layoutHeight(width: 200, font: font, text: "Hello")
        let withoutFont = LabelMetricsPolicy.layoutHeight(width: 200, font: nil, text: "Hello")
        XCTAssertEqual(withFont, withoutFont)
        XCTAssertGreaterThan(withFont, 0)

        let empty = LabelMetricsPolicy.layoutHeight(width: 200, font: font, text: nil)
        let emptyString = LabelMetricsPolicy.layoutHeight(width: 200, font: font, text: "")
        XCTAssertEqual(empty, emptyString)

        let measured = LabelMetricsPolicy.layoutHeight(width: 200, font: font, text: "desc")
        XCTAssertEqual(
            HLProductDetailViewController.descriptionLayoutHeight(width: 200, font: font, text: "desc"),
            measured + 30
        )
        XCTAssertEqual(
            HLProductModalViewController.descriptionLayoutHeight(width: 200, font: font, text: "desc"),
            measured + 30
        )

        let chatMeasured = LabelMetricsPolicy.layoutHeight(width: 200, font: font, text: "hi")
        XCTAssertEqual(
            ChatViewController.messageRowHeight(width: 200, font: font, message: "hi"),
            chatMeasured * 1.3 + 30
        )
        XCTAssertEqual(
            ChatViewController.messageRowHeight(width: 200, font: nil, message: "hi"),
            ChatViewController.messageRowHeight(width: 200, font: font, message: "hi")
        )
        XCTAssertEqual(
            ChatViewController.messageRowHeight(width: 200, font: font, message: NSNull()),
            ChatViewController.messageRowHeight(width: 200, font: font, message: nil)
        )

        let editorMeasured = LabelMetricsPolicy.layoutHeight(width: 200, font: font, text: "x")
        XCTAssertEqual(
            HLProductEditTextViewController.editorLayoutHeight(width: 200, font: font, text: "x"),
            editorMeasured + 40
        )
        XCTAssertEqual(
            HLEditFieldViewController.editorLayoutHeight(width: 200, font: font, text: "x"),
            LabelMetricsPolicy.layoutHeight(width: 200, font: font, text: "x", extra: 50, suffix: "mmmm")
        )
        XCTAssertEqual(
            HLMyProductsViewController.productTitleHeight(width: 200, font: nil, text: nil),
            LabelMetricsPolicy.layoutHeight(width: 200, font: nil, text: nil, extra: 0)
        )
    }

    func testLabelMetricsTruncationAndClampedDescription() {
        XCTAssertEqual(LabelMetricsPolicy.truncated(nil, maxLength: 5), "")
        XCTAssertEqual(LabelMetricsPolicy.truncated("abc", maxLength: 5), "abc")
        XCTAssertEqual(LabelMetricsPolicy.truncated("abcdef", maxLength: 5), "abcde")
        XCTAssertEqual(LabelMetricsPolicy.truncated("ab", maxLength: 0), "")

        let empty = HLCompleteProductProfileViewController.clampedDescription(nil)
        XCTAssertEqual(empty.text, "")
        XCTAssertEqual(empty.remaining, 200)

        let short = HLCompleteProductProfileViewController.clampedDescription("hello")
        XCTAssertEqual(short.text, "hello")
        XCTAssertEqual(short.remaining, 195)

        let long = String(repeating: Character("a"), count: 250)
        let clamped = HLCompleteProductProfileViewController.clampedDescription(long)
        XCTAssertEqual(clamped.text.characters.count, 200)
        XCTAssertEqual(clamped.remaining, 0)
        XCTAssertEqual(clamped.text, String(repeating: Character("a"), count: 200))
    }

    func testKernedTabTitleSkipsNilWithoutCrashing() {
        let empty = HLHomeViewController.kernedTabTitle(nil)
        XCTAssertEqual(empty.string, "")
        let titled = HLHomeViewController.kernedTabTitle("NEAR YOU")
        XCTAssertEqual(titled.string, "NEAR YOU")
        XCTAssertEqual(titled.length, 8)
    }

    func testSpacedTitleAcceptsNilText() {
        let empty = CommonUtils.sharedInstance.attributedStringWithTextSpacing(nil, 2.33)
        XCTAssertEqual(empty.string, "")
        let titled = CommonUtils.sharedInstance.attributedStringWithTextSpacing("title", 2.33)
        XCTAssertEqual(titled.string, "TITLE")
    }

    func testProductModalDisplayDescriptionFallsBackWhenBlank() {
        XCTAssertEqual(
            HLProductModalViewController.displayDescription(nil),
            NSLocalizedString("No product description provided.", comment: "")
        )
        XCTAssertEqual(
            HLProductModalViewController.displayDescription(""),
            NSLocalizedString("No product description provided.", comment: "")
        )
        XCTAssertEqual(HLProductModalViewController.displayDescription("Nice bike"), "Nice bike")
        XCTAssertEqual(HLProductDetailViewController.localizedCategory(nil), NSLocalizedString("", comment: ""))
        XCTAssertEqual(
            HLProductModalViewController.localizedCondition("used"),
            NSLocalizedString("used", comment: "")
        )
        XCTAssertEqual(
            HLProductDetailViewController.localizedCondition("used"),
            NSLocalizedString("used", comment: "").capitalized
        )
    }

    func testEditFieldEmailValidationSkipsNilEmail() {
        XCTAssertEqual(
            HLEditFieldViewController.emailValidationMessage(email: nil),
            "We have just sent you an email to . Please follow the instructions provided on that message."
        )
        XCTAssertEqual(
            HLEditFieldViewController.emailValidationMessage(email: "ada@hula.trading"),
            "We have just sent you an email to ada@hula.trading. Please follow the instructions provided on that message."
        )
    }

    // MARK: - Catalog fonts, image crop, localized push, category search title

    func testCatalogFontFallsBackWhenNameMissing() {
        let system13 = UIFont.systemFont(ofSize: 13)
        XCTAssertEqual(CatalogFontPolicy.font(named: nil, size: 13), system13)
        XCTAssertEqual(CatalogFontPolicy.font(named: "", size: 13), system13)
        XCTAssertEqual(CatalogFontPolicy.font(named: "   ", size: 13), system13)
        XCTAssertEqual(
            CatalogFontPolicy.font(named: "DefinitelyMissingFont-xyz", size: 13),
            system13
        )

        let helvetica = UIFont(name: "HelveticaNeue", size: 12)
        let resolved = CatalogFontPolicy.font(named: "HelveticaNeue", size: 12)
        if let helvetica = helvetica {
            XCTAssertEqual(resolved, helvetica)
        } else {
            XCTAssertEqual(resolved, UIFont.systemFont(ofSize: 12))
        }

        XCTAssertEqual(
            HLHomeViewController.catalogTipFont(),
            CatalogFontPolicy.font(named: "Helvetica Neue", size: 13)
        )
        XCTAssertEqual(
            HLHomeViewController.sectionHeaderFont(),
            CatalogFontPolicy.font(named: "HelveticaNeue", size: 12)
        )
        XCTAssertEqual(
            ChatViewController.sectionHeaderFont(),
            CatalogFontPolicy.font(named: "HelveticaNeue", size: 12)
        )
        XCTAssertEqual(
            HLNotificationsViewController.rowFont(isUnread: true),
            CatalogFontPolicy.font(named: HulaConstants.regular_font, size: 15.0)
        )
        XCTAssertEqual(
            HLNotificationsViewController.rowFont(isUnread: false),
            CatalogFontPolicy.font(named: HulaConstants.light_font, size: 15.0)
        )
        XCTAssertEqual(
            HLDashboardViewController.cashThumbFont(),
            CatalogFontPolicy.font(named: HulaConstants.regular_font, size: 10.0)
        )
    }

    func testImageCropAreaRejectsZeroSizeAndMatchesHistoricalRatios() {
        XCTAssertNil(ImageCropPolicy.cropArea(
            imageSize: CGSize.zero,
            targetSize: HulaConstants.product_image_thumb_size
        ))
        XCTAssertNil(ImageCropPolicy.cropArea(
            imageSize: CGSize(width: 800, height: 800),
            targetSize: CGSize.zero
        ))
        XCTAssertNil(ImageCropPolicy.cropArea(
            imageSize: CGSize(width: -10, height: 800),
            targetSize: HulaConstants.product_image_thumb_size
        ))

        let square = ImageCropPolicy.cropArea(
            imageSize: CGSize(width: 800, height: 800),
            targetSize: CGSize(width: 800, height: 800)
        )
        XCTAssertEqual(square?.origin.x, 0)
        XCTAssertEqual(square?.origin.y, 0)
        XCTAssertEqual(square?.size.width, 800)
        XCTAssertEqual(square?.size.height, 800)

        let wide = ImageCropPolicy.cropArea(
            imageSize: CGSize(width: 1600, height: 800),
            targetSize: CGSize(width: 800, height: 800)
        )
        XCTAssertEqual(wide?.origin.x, -400)
        XCTAssertEqual(wide?.origin.y, 0)
        XCTAssertEqual(wide?.size.width, 1600)
        XCTAssertEqual(wide?.size.height, 800)

        let tall = ImageCropPolicy.cropArea(
            imageSize: CGSize(width: 800, height: 1600),
            targetSize: CGSize(width: 800, height: 800)
        )
        XCTAssertEqual(tall?.origin.x, 0)
        XCTAssertEqual(tall?.origin.y, -400)
        XCTAssertEqual(tall?.size.width, 800)
        XCTAssertEqual(tall?.size.height, 1600)
    }

    func testCroppedImageSkipsNilAndKeepsEmptyUIImage() {
        XCTAssertNil(ImageCropPolicy.croppedImage(nil, targetSize: HulaConstants.product_image_thumb_size))
        XCTAssertNil(CommonUtils.sharedInstance.cropImage(nil, HulaConstants.product_image_thumb_size))

        let empty = UIImage()
        let kept = ImageCropPolicy.croppedImage(empty, targetSize: HulaConstants.product_image_thumb_size)
        XCTAssertNotNil(kept)
        XCTAssertEqual(kept?.size, empty.size)
        XCTAssertNotNil(CommonUtils.sharedInstance.cropImage(empty, nil))
    }

    func testPushAlertTextResolvesLocKeyAndArgs() {
        XCTAssertEqual(
            AppDelegate.pushAlertText(from: ["aps": ["alert": ["loc-key": "OFFER"]]]),
            "OFFER"
        )
        XCTAssertEqual(
            AppDelegate.pushAlertText(from: [
                "aps": ["alert": ["loc-key": "%@ sent an offer", "loc-args": ["Ada"]]]
            ]),
            "Ada sent an offer"
        )
        XCTAssertEqual(
            AppDelegate.pushAlertText(from: [
                "aps": ["alert": [
                    "loc-key": "%@ and %@",
                    "loc-args": NSArray(array: ["Ada", NSNumber(value: 2)])
                ]]
            ]),
            "Ada and 2"
        )
        XCTAssertEqual(
            AppDelegate.pushAlertText(from: [
                "aps": ["alert": ["title-loc-key": "HULA_TITLE"]]
            ]),
            "HULA_TITLE"
        )
        XCTAssertEqual(
            AppDelegate.pushAlertText(from: [
                "aps": ["alert": ["subtitle-loc-key": "HULA_SUB", "subtitle-loc-args": ["x"]]]
            ]),
            "HULA_SUB"
        )
        XCTAssertEqual(
            AppDelegate.pushAlertText(from: [
                "aps": ["alert": ["body": "Offer received", "loc-key": "OFFER"]]
            ]),
            "Offer received"
        )
        XCTAssertNil(AppDelegate.localizedAlertText(locKey: nil, locArgs: ["Ada"]))
        XCTAssertNil(AppDelegate.localizedAlertText(locKey: "", locArgs: nil))
        XCTAssertEqual(AppDelegate.stringLocArgs(from: nil).count, 0)
        XCTAssertEqual(AppDelegate.stringLocArgs(from: true).count, 0)
        XCTAssertEqual(AppDelegate.stringLocArgs(from: ["Ada", true, 3] as [Any]), ["Ada", "3"])
        XCTAssertEqual(
            AppDelegate.substitutingFormatArgs("%@ sent %@", args: ["Ada"]),
            "Ada sent %@"
        )
        XCTAssertEqual(
            AppDelegate.substitutingFormatArgs("plain", args: ["Ada"]),
            "plain"
        )
    }

    func testCategorySearchTitleFallsBackWhenNameMissing() {
        XCTAssertEqual(
            HLSearchResultViewController.categorySearchTitle(from: nil),
            NSLocalizedString("Category search", comment: "")
        )
        XCTAssertEqual(
            HLSearchResultViewController.categorySearchTitle(from: [:]),
            NSLocalizedString("Category search", comment: "")
        )
        XCTAssertEqual(
            HLSearchResultViewController.categorySearchTitle(from: ["name": ""]),
            NSLocalizedString("Category search", comment: "")
        )
        XCTAssertEqual(
            HLSearchResultViewController.categorySearchTitle(from: ["name": "  "]),
            NSLocalizedString("Category search", comment: "")
        )
        XCTAssertEqual(
            HLSearchResultViewController.categorySearchTitle(from: ["name": "Bikes"]),
            NSLocalizedString("Bikes", comment: "")
        )
        XCTAssertEqual(
            HLSearchResultViewController.resultsTitle(
                searchByCategory: true,
                category: ["name": "Bikes"],
                keyword: "ignored"
            ),
            NSLocalizedString("Bikes", comment: "")
        )
        XCTAssertEqual(
            HLSearchResultViewController.resultsTitle(
                searchByCategory: false,
                category: ["name": "Bikes"],
                keyword: "camera"
            ),
            "camera"
        )
        XCTAssertEqual(
            HLSearchResultViewController.resultsTitle(
                searchByCategory: false,
                category: nil,
                keyword: nil
            ),
            ""
        )
    }

    // MARK: - Relative dates, notification age, barter drag indices

    func testRelativeDatePolicyParsesFractionalAndWholeSecondISO() {
        XCTAssertNil(RelativeDatePolicy.parseISO(nil))
        XCTAssertNil(RelativeDatePolicy.parseISO(""))
        XCTAssertNil(RelativeDatePolicy.parseISO("not-a-date"))
        XCTAssertNil(RelativeDatePolicy.parseISO("2026-07-24"))

        let fractional = RelativeDatePolicy.parseISO("2026-07-24T15:00:00.000Z")
        XCTAssertNotNil(fractional)
        XCTAssertEqual(fractional?.iso8601, "2026-07-24T15:00:00.000Z")

        let wholeSecond = RelativeDatePolicy.parseISO("2026-07-24T15:30:00Z")
        XCTAssertNotNil(wholeSecond)
        XCTAssertEqual(wholeSecond?.iso8601, "2026-07-24T15:30:00.000Z")

        let fromUtils = CommonUtils.sharedInstance.isoDateToNSDate(date: "2026-07-24T15:00:00Z")
        XCTAssertEqual((fromUtils as Date).iso8601, "2026-07-24T15:00:00.000Z")

        let fallback = CommonUtils.sharedInstance.isoDateToNSDate(date: "not-a-date")
        XCTAssertEqual(fallback.timeIntervalSinceNow, 0, accuracy: 2)
    }

    func testTimeAgoLabelCoversAllBucketsWithoutUnwrapping() {
        XCTAssertEqual(RelativeDatePolicy.component(nil), 0)
        XCTAssertEqual(RelativeDatePolicy.component(4), 4)

        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 2, month: 0, weekOfYear: 0, day: 0, hour: 0, minute: 0, second: 0, numericDates: true),
            "2 " + NSLocalizedString("years ago", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 1, month: 0, weekOfYear: 0, day: 0, hour: 0, minute: 0, second: 0, numericDates: true),
            NSLocalizedString("1 year ago", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 1, month: 0, weekOfYear: 0, day: 0, hour: 0, minute: 0, second: 0, numericDates: false),
            NSLocalizedString("Last year", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 0, month: 3, weekOfYear: 0, day: 0, hour: 0, minute: 0, second: 0, numericDates: true),
            "3 " + NSLocalizedString("months ago", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 0, month: 1, weekOfYear: 0, day: 0, hour: 0, minute: 0, second: 0, numericDates: false),
            NSLocalizedString("Last month", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 0, month: 0, weekOfYear: 2, day: 0, hour: 0, minute: 0, second: 0, numericDates: true),
            "2 " + NSLocalizedString("weeks ago", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 0, month: 0, weekOfYear: 1, day: 0, hour: 0, minute: 0, second: 0, numericDates: false),
            NSLocalizedString("Last week", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 0, month: 0, weekOfYear: 0, day: 4, hour: 0, minute: 0, second: 0, numericDates: true),
            "4 " + NSLocalizedString("days ago", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 0, month: 0, weekOfYear: 0, day: 1, hour: 0, minute: 0, second: 0, numericDates: false),
            NSLocalizedString("Yesterday", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 0, month: 0, weekOfYear: 0, day: 0, hour: 5, minute: 0, second: 0, numericDates: true),
            "5 " + NSLocalizedString("hours ago", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 0, month: 0, weekOfYear: 0, day: 0, hour: 1, minute: 0, second: 0, numericDates: false),
            NSLocalizedString("An hour ago", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 0, month: 0, weekOfYear: 0, day: 0, hour: 0, minute: 8, second: 0, numericDates: true),
            "8 " + NSLocalizedString("minutes ago", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 0, month: 0, weekOfYear: 0, day: 0, hour: 0, minute: 1, second: 0, numericDates: false),
            NSLocalizedString("A minute ago", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 0, month: 0, weekOfYear: 0, day: 0, hour: 0, minute: 0, second: 9, numericDates: true),
            "9 seconds ago" + NSLocalizedString("seconds ago", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 0, month: 0, weekOfYear: 0, day: 0, hour: 0, minute: 0, second: 2, numericDates: true),
            NSLocalizedString("Just now", comment: "")
        )
        XCTAssertEqual(
            RelativeDatePolicy.timeAgoLabel(year: 0, month: 0, weekOfYear: 0, day: 0, hour: 0, minute: 0, second: 0, numericDates: true),
            NSLocalizedString("Just now", comment: "")
        )
    }

    func testTimeAgoFromDatesUsesSafeComponents() {
        let calendar = Calendar(identifier: .gregorian)
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 9
        comps.day = 6
        comps.hour = 12
        comps.minute = 0
        comps.second = 0
        let now = calendar.date(from: comps)!

        comps.year = 2024
        let twoYears = calendar.date(from: comps)!
        XCTAssertEqual(
            RelativeDatePolicy.timeAgo(from: twoYears, now: now, numericDates: true, calendar: calendar),
            "2 " + NSLocalizedString("years ago", comment: "")
        )

        comps.year = 2026
        comps.day = 5
        comps.hour = 10
        let twoHours = calendar.date(from: comps)!
        XCTAssertEqual(
            RelativeDatePolicy.timeAgo(from: twoHours, now: now, numericDates: true, calendar: calendar),
            "2 " + NSLocalizedString("hours ago", comment: "")
        )

        let viaUtils = CommonUtils.sharedInstance.timeAgoSinceDate(date: now as NSDate, numericDates: true)
        XCTAssertEqual(viaUtils, NSLocalizedString("Just now", comment: ""))
    }

    func testNotificationAgeUsesSafeDayComponent() {
        let calendar = Calendar(identifier: .gregorian)
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 9
        comps.day = 6
        let end = calendar.date(from: comps)!
        comps.day = 2
        let start = calendar.date(from: comps)!

        XCTAssertEqual(RelativeDatePolicy.daysBetween(from: start, to: end, calendar: calendar), 4)
        XCTAssertEqual(HLNotificationsViewController.daysBetween(start: start, end: start), 0)
        XCTAssertFalse(HLNotificationsViewController.isOldNotification(daysSince: 3))
        XCTAssertFalse(RelativeDatePolicy.isOldNotification(daysSince: 0))
        XCTAssertTrue(HLNotificationsViewController.isOldNotification(daysSince: 4))
    }

    func testBarterDragIndexAndMoveAreBoundsSafe() {
        let bike = HulaProduct(id: "bike", name: "Bike", image: "")
        let camera = HulaProduct(id: "cam", name: "Camera", image: "")
        let cash = HulaProduct(id: "xmoney", name: "Cash", image: "")
        let products = [bike, camera, cash]

        XCTAssertEqual(HLBarterScreenViewController.indexOfMatchingProduct(camera, in: products), 1)
        XCTAssertNil(HLBarterScreenViewController.indexOfMatchingProduct(
            HulaProduct(id: "cam", name: "Camera", image: ""),
            in: products
        ))
        XCTAssertNil(HLBarterScreenViewController.indexOfMatchingProduct(bike, in: []))

        XCTAssertEqual(HLBarterScreenViewController.product(at: 0, in: products)?.productId, "bike")
        XCTAssertNil(HLBarterScreenViewController.product(at: -1, in: products))
        XCTAssertNil(HLBarterScreenViewController.product(at: 3, in: products))
        XCTAssertNil(HLBarterScreenViewController.product(at: 0, in: []))

        XCTAssertEqual(HLBarterScreenViewController.clampedInsertionIndex(0, count: 0), 0)
        XCTAssertEqual(HLBarterScreenViewController.clampedInsertionIndex(-2, count: 2), 0)
        XCTAssertEqual(HLBarterScreenViewController.clampedInsertionIndex(2, count: 2), 2)
        XCTAssertEqual(HLBarterScreenViewController.clampedInsertionIndex(9, count: 2), 2)

        XCTAssertNil(HLBarterScreenViewController.movingProducts(products, from: -1, to: 0))
        XCTAssertNil(HLBarterScreenViewController.movingProducts(products, from: 3, to: 0))
        let movedUp = HLBarterScreenViewController.movingProducts(products, from: 0, to: 2)
        XCTAssertEqual(movedUp?.count, 3)
        XCTAssertEqual(movedUp?[0].productId, "cam")
        XCTAssertEqual(movedUp?[1].productId, "xmoney")
        XCTAssertEqual(movedUp?[2].productId, "bike")
        let movedDown = HLBarterScreenViewController.movingProducts(products, from: 2, to: 0)
        XCTAssertEqual(movedDown?.count, 3)
        XCTAssertEqual(movedDown?[0].productId, "xmoney")
        XCTAssertEqual(movedDown?[1].productId, "bike")
        XCTAssertEqual(movedDown?[2].productId, "cam")
    }

    // MARK: - Beyond #142: distance IUOs, video-proof maps, drag snapshot, chat sections

    func testProductDistanceSkipsNilLocationsWithoutCrashing() {
        let product = HulaProduct()
        let previous = HulaUser.sharedInstance.location
        defer { HulaUser.sharedInstance.location = previous }

        product.productLocation = nil
        HulaUser.sharedInstance.location = CLLocation(latitude: 40.7, longitude: -74.0)
        XCTAssertEqual(product.distance, 0.0)

        product.productLocation = CLLocation(latitude: 40.7, longitude: -74.0)
        HulaUser.sharedInstance.location = nil
        XCTAssertEqual(product.distance, 0.0)

        product.productLocation = nil
        HulaUser.sharedInstance.location = nil
        XCTAssertEqual(product.distance, 0.0)

        product.productLocation = CLLocation(latitude: 0, longitude: 0)
        HulaUser.sharedInstance.location = CLLocation(latitude: 0, longitude: 0)
        XCTAssertEqual(product.distance, 0.0)
    }

    func testDistanceLabelsSkipNilProductAndUserLocations() {
        let utils = CommonUtils.sharedInstance
        let previous = HulaUser.sharedInstance.location
        defer { HulaUser.sharedInstance.location = previous }

        HulaUser.sharedInstance.location = CLLocation(latitude: 40.7128, longitude: -74.0060)
        XCTAssertEqual(utils.getDistanceFrom(loc: nil), "-")
        XCTAssertEqual(Double(utils.getCGDistanceFrom(loc: nil)), 0.0, accuracy: 0.0001)

        HulaUser.sharedInstance.location = nil
        XCTAssertEqual(
            utils.getDistanceFrom(loc: CLLocation(latitude: 40.7, longitude: -74.0)),
            "-"
        )
        XCTAssertEqual(
            Double(utils.getCGDistanceFrom(loc: CLLocation(latitude: 40.7, longitude: -74.0))),
            0.0,
            accuracy: 0.0001
        )
    }

    func testProductPostStringOmitsNilLocation() {
        let product = HulaProduct()
        product.productName = "Untitled"
        product.productDescription = ""
        product.productCondition = ""
        product.productCategory = ""
        product.productCategoryId = ""
        product.productImage = ""
        product.productOwner = ""
        product.arrProductPhotoLink = []
        product.productLocation = nil

        let body = product.getPostString()
        XCTAssertFalse(body.contains("&lat="), "Nil product location must not send lat; got \(body)")
        XCTAssertFalse(body.contains("&lng="), "Nil product location must not send lng; got \(body)")
    }

    func testBoolMapFromJSONAcceptsBridgedZeroOneAndKeepsPartial() {
        let typed = CommonUtils.boolMapFromJSON(["t1": true, "t2": false])
        XCTAssertEqual(typed?["t1"], true)
        XCTAssertEqual(typed?["t2"], false)

        let mixed: [String: Any] = [
            "a": NSNumber(value: true),
            "b": NSNumber(value: 0),
            "c": 1,
            "d": "nope"
        ]
        let parsed = CommonUtils.boolMapFromJSON(mixed)
        XCTAssertEqual(parsed?["a"], true)
        XCTAssertEqual(parsed?["b"], false)
        XCTAssertEqual(parsed?["c"], true)
        XCTAssertNil(parsed?["d"])

        XCTAssertEqual(CommonUtils.boolMapFromJSON([:] as [String: Any])?.count, 0)
        XCTAssertNil(CommonUtils.boolMapFromJSON(nil))
        XCTAssertNil(CommonUtils.boolMapFromJSON(["x": 2, "y": "no"]))
        XCTAssertNil(CommonUtils.boolMapFromJSON("not-a-dict"))
    }

    func testStringMapFromJSONKeepsValidURLsWhenMixedWithNull() {
        let typed = CommonUtils.stringMapFromJSON(["t1": "https://cdn.example/v.mov"])
        XCTAssertEqual(typed?["t1"], "https://cdn.example/v.mov")

        let mixed: [String: Any] = [
            "keep": "https://cdn.example/keep.mov",
            "pending": "",
            "drop": NSNull()
        ]
        let parsed = CommonUtils.stringMapFromJSON(mixed)
        XCTAssertEqual(parsed?["keep"], "https://cdn.example/keep.mov")
        XCTAssertEqual(parsed?["pending"], "")
        XCTAssertNil(parsed?["drop"])

        XCTAssertEqual(CommonUtils.stringMapFromJSON([:] as [String: Any])?.count, 0)
        XCTAssertNil(CommonUtils.stringMapFromJSON(nil))
        XCTAssertNil(CommonUtils.stringMapFromJSON(["x": 1, "y": NSNull()]))
    }

    func testProductPopulateSoftParsesVideoMapsAndMixedImageArrays() {
        let product = HulaProduct()
        product.video_requested = ["stale": true]
        product.video_url = ["stale": "https://old.example/v.mov"]
        product.arrProductPhotoLink = ["stale.jpg"]

        product.populate(with: [
            "video_requested": [
                "live": NSNumber(value: 1),
                "done": NSNumber(value: 0)
            ] as [String: Any],
            "video_url": [
                "live": "https://cdn.example/live.mov",
                "gone": NSNull()
            ] as [String: Any],
            "images": ["keep.jpg", NSNull(), "", "also.jpg"] as [Any]
        ])

        XCTAssertEqual(product.video_requested["live"], true)
        XCTAssertEqual(product.video_requested["done"], false)
        XCTAssertNil(product.video_requested["stale"])
        XCTAssertEqual(product.video_url["live"], "https://cdn.example/live.mov")
        XCTAssertNil(product.video_url["gone"])
        XCTAssertNil(product.video_url["stale"])
        XCTAssertEqual(product.arrProductPhotoLink, ["keep.jpg", "also.jpg"])

        product.populate(with: [
            "video_requested": ["bad": 4],
            "video_url": ["bad": NSNull()],
            "images": [NSNull(), true] as [Any]
        ])
        XCTAssertEqual(product.video_requested["live"], true)
        XCTAssertEqual(product.video_url["live"], "https://cdn.example/live.mov")
        XCTAssertEqual(product.arrProductPhotoLink, ["keep.jpg", "also.jpg"])
    }

    func testVideoProofLookupSkipsNilMapsAndBlankTradeIds() {
        XCTAssertFalse(HulaProduct.isVideoRequested(nil, forTradeId: "t1"))
        XCTAssertFalse(HulaProduct.isVideoRequested(["t1": true], forTradeId: nil))
        XCTAssertFalse(HulaProduct.isVideoRequested(["t1": true], forTradeId: "  "))
        XCTAssertFalse(HulaProduct.isVideoRequested(["t1": true], forTradeId: "other"))
        XCTAssertTrue(HulaProduct.isVideoRequested(["t1": true], forTradeId: "t1"))
        XCTAssertFalse(HulaProduct.isVideoRequested(["t1": false], forTradeId: "t1"))

        XCTAssertEqual(HulaProduct.videoURL(nil, forTradeId: "t1"), "")
        XCTAssertEqual(HulaProduct.videoURL(["t1": "https://v"], forTradeId: nil), "")
        XCTAssertEqual(HulaProduct.videoURL(["t1": "https://v"], forTradeId: ""), "")
        XCTAssertEqual(HulaProduct.videoURL(["t1": "https://v"], forTradeId: "t1"), "https://v")
        XCTAssertEqual(HulaProduct.videoURL(["t1": ""], forTradeId: "t1"), "")
    }

    func testViewSnapshotPolicyRejectsMissingAndZeroSizeViews() {
        XCTAssertFalse(ViewSnapshotPolicy.canSnapshot(size: CGSize.zero))
        XCTAssertFalse(ViewSnapshotPolicy.canSnapshot(size: CGSize(width: 10, height: 0)))
        XCTAssertFalse(ViewSnapshotPolicy.canSnapshot(size: CGSize(width: 0, height: 10)))
        XCTAssertFalse(ViewSnapshotPolicy.canSnapshot(size: CGSize(width: -1, height: 8)))
        XCTAssertTrue(ViewSnapshotPolicy.canSnapshot(size: CGSize(width: 10, height: 8)))
        XCTAssertNil(ViewSnapshotPolicy.snapshotImage(from: nil))
        XCTAssertNil(ViewSnapshotPolicy.snapshotImage(from: UIView(frame: CGRect.zero)))
    }

    func testDragAndDropPolicySoftCastsMissingDataSourceAndViews() {
        XCTAssertNil(DragAndDropPolicy.dataSource(from: nil))
        XCTAssertNil(DragAndDropPolicy.draggable(nil))
        XCTAssertNil(DragAndDropPolicy.draggable(UIView()))
        XCTAssertNil(DragAndDropPolicy.droppable(nil))
        XCTAssertNil(DragAndDropPolicy.droppable(UIView()))
    }

    func testChatCommentsLookupIsBoundsSafe() {
        let sorted = NSMutableDictionary()
        sorted.setValue([
            ["message": "hi", "user_id": "u1"] as NSDictionary,
            ["message": "yo", "user_id": "u2"] as NSDictionary
        ], forKey: "2026-09-07")
        let keys = ["2026-09-07"]

        XCTAssertEqual(ChatViewController.sectionKey(keys, section: 0), "2026-09-07")
        XCTAssertNil(ChatViewController.sectionKey(keys, section: 1))
        XCTAssertNil(ChatViewController.sectionKey(keys, section: -1))
        XCTAssertNil(ChatViewController.sectionKey([], section: 0))

        XCTAssertEqual(
            ChatViewController.comments(in: sorted, sectionKeys: keys, section: 0)?.count,
            2
        )
        XCTAssertNil(ChatViewController.comments(in: sorted, sectionKeys: keys, section: 1))
        XCTAssertEqual(
            ChatViewController.comment(in: sorted, sectionKeys: keys, section: 0, row: 0)?.object(forKey: "message") as? String,
            "hi"
        )
        XCTAssertEqual(
            ChatViewController.comment(in: sorted, sectionKeys: keys, section: 0, row: 1)?.object(forKey: "user_id") as? String,
            "u2"
        )
        XCTAssertNil(ChatViewController.comment(in: sorted, sectionKeys: keys, section: 0, row: 2))
        XCTAssertNil(ChatViewController.comment(in: sorted, sectionKeys: keys, section: 0, row: -1))
        XCTAssertNil(ChatViewController.comment(in: sorted, sectionKeys: keys, section: 4, row: 0))
    }

    // MARK: - Beyond #144: feedback 1x1 color, empty GPS updates, featured photo swaps

    func testSolidColorImagePolicyRejectsMissingColorAndZeroSize() {
        XCTAssertFalse(SolidColorImagePolicy.canDraw(size: CGSize.zero))
        XCTAssertFalse(SolidColorImagePolicy.canDraw(size: CGSize(width: 1, height: 0)))
        XCTAssertFalse(SolidColorImagePolicy.canDraw(size: CGSize(width: 0, height: 1)))
        XCTAssertFalse(SolidColorImagePolicy.canDraw(size: CGSize(width: -1, height: 8)))
        XCTAssertTrue(SolidColorImagePolicy.canDraw(size: CGSize(width: 1, height: 1)))
        XCTAssertNil(SolidColorImagePolicy.image(color: nil))
        XCTAssertNil(SolidColorImagePolicy.image(color: UIColor.white, size: CGSize.zero))
        XCTAssertNil(SolidColorImagePolicy.image(color: UIColor.red, size: CGSize(width: 1, height: 0)))
    }

    func testLocationUpdatePolicySkipsEmptyCallbacks() {
        XCTAssertNil(LocationUpdatePolicy.firstLocation(from: nil))
        XCTAssertNil(LocationUpdatePolicy.firstLocation(from: []))
        XCTAssertNil(HLMyProductsViewController.firstUpdatedLocation(from: []))
        XCTAssertNil(HLEditFieldViewController.firstUpdatedLocation(from: []))

        let first = CLLocation(latitude: 40.7, longitude: -74.0)
        let second = CLLocation(latitude: 41.0, longitude: -73.0)
        let picked = LocationUpdatePolicy.firstLocation(from: [first, second])
        XCTAssertEqual(picked?.coordinate.latitude ?? 0, 40.7, accuracy: 0.0001)
        XCTAssertEqual(picked?.coordinate.longitude ?? 0, -74.0, accuracy: 0.0001)
        let viaInventory = HLMyProductsViewController.firstUpdatedLocation(from: [first])
        XCTAssertEqual(viaInventory?.coordinate.latitude ?? 0, 40.7, accuracy: 0.0001)
        let viaEditor = HLEditFieldViewController.firstUpdatedLocation(from: [second])
        XCTAssertEqual(viaEditor?.coordinate.longitude ?? 0, -73.0, accuracy: 0.0001)
    }

    func testFeaturedPhotoPolicyPromoteAndRemoveAreBoundsSafe() {
        XCTAssertFalse(FeaturedPhotoPolicy.canPromote(index: 0, count: 3))
        XCTAssertFalse(FeaturedPhotoPolicy.canPromote(index: 3, count: 3))
        XCTAssertFalse(FeaturedPhotoPolicy.canPromote(index: -1, count: 3))
        XCTAssertFalse(FeaturedPhotoPolicy.canPromote(index: 1, count: 0))
        XCTAssertTrue(FeaturedPhotoPolicy.canPromote(index: 2, count: 3))

        XCTAssertNil(FeaturedPhotoPolicy.swappedLinks(["a", "b", "c"], promoting: 0))
        XCTAssertNil(FeaturedPhotoPolicy.swappedLinks(["a", "b"], promoting: 2))
        XCTAssertNil(FeaturedPhotoPolicy.swappedLinks([], promoting: 1))
        let swapped = FeaturedPhotoPolicy.swappedLinks(["a", "b", "c"], promoting: 2)
        XCTAssertEqual(swapped?.count, 3)
        XCTAssertEqual(swapped?[0], "c")
        XCTAssertEqual(swapped?[1], "b")
        XCTAssertEqual(swapped?[2], "a")
        let viaEditor = HLEditProductMainViewController.swappedFeaturedLinks(["hero", "two"], promoting: 1)
        XCTAssertEqual(viaEditor?[0], "two")
        XCTAssertEqual(viaEditor?[1], "hero")

        let photos: NSMutableArray = ["p0", "p1", "p2"]
        XCTAssertFalse(FeaturedPhotoPolicy.promoteObject(in: photos, at: 0))
        XCTAssertEqual(photos.object(at: 0) as? String, "p0")
        XCTAssertEqual(photos.object(at: 2) as? String, "p2")
        XCTAssertTrue(FeaturedPhotoPolicy.promoteObject(in: photos, at: 2))
        XCTAssertEqual(photos.object(at: 0) as? String, "p2")
        XCTAssertEqual(photos.object(at: 1) as? String, "p1")
        XCTAssertEqual(photos.object(at: 2) as? String, "p0")
        XCTAssertFalse(FeaturedPhotoPolicy.promoteObject(in: NSMutableArray(), at: 1))

        let toDelete: NSMutableArray = ["keep", "drop", "tail"]
        XCTAssertFalse(FeaturedPhotoPolicy.removeObject(in: toDelete, at: -1))
        XCTAssertFalse(FeaturedPhotoPolicy.removeObject(in: toDelete, at: 3))
        XCTAssertTrue(FeaturedPhotoPolicy.removeObject(in: toDelete, at: 1))
        XCTAssertEqual(toDelete.count, 2)
        XCTAssertEqual(toDelete.object(at: 0) as? String, "keep")
        XCTAssertEqual(toDelete.object(at: 1) as? String, "tail")

        XCTAssertNil(FeaturedPhotoPolicy.removingLink(["a", "b"], at: -1))
        XCTAssertNil(FeaturedPhotoPolicy.removingLink(["a", "b"], at: 2))
        let remaining = FeaturedPhotoPolicy.removingLink(["a", "b", "c"], at: 0)
        XCTAssertEqual(remaining?.count, 2)
        XCTAssertEqual(remaining?[0], "b")
        XCTAssertEqual(remaining?[1], "c")

        XCTAssertNil(FeaturedPhotoPolicy.firstURL(nil))
        XCTAssertNil(FeaturedPhotoPolicy.firstURL([]))
        XCTAssertNil(FeaturedPhotoPolicy.firstURL([""]))
        XCTAssertNil(FeaturedPhotoPolicy.firstURL(["   "]))
        XCTAssertEqual(
            FeaturedPhotoPolicy.firstURL(["https://cdn.example/a.jpg", "b.jpg"]),
            "https://cdn.example/a.jpg"
        )
    }

    func testMotionUpdatePolicyFallsBackToMainQueue() {
        XCTAssertTrue(MotionUpdatePolicy.updatesQueue(nil) === OperationQueue.main)
        XCTAssertTrue(HLSwappViewController.accelerometerUpdatesQueue(nil) === OperationQueue.main)
        let custom = OperationQueue()
        XCTAssertTrue(MotionUpdatePolicy.updatesQueue(custom) === custom)
        XCTAssertTrue(HLSwappViewController.accelerometerUpdatesQueue(custom) === custom)
    }

    // MARK: - Beyond #145/#146: barter inventory traded-id removal

    /// Opening a trade room with 3+ listings used to trap when the traded item was first
    /// in inventory: `remove(at: 0)` then the `0...count-1` loop still indexed the old last slot.
    func testBarterInventoryRemoveDoesNotTrapWhenTradedItemIsFirstOfMany() {
        let inventory = [
            HulaProduct(id: "p0", name: "First", image: ""),
            HulaProduct(id: "p1", name: "Second", image: ""),
            HulaProduct(id: "p2", name: "Third", image: ""),
            HulaProduct(id: "p3", name: "Fourth", image: "")
        ]
        let remaining = BarterInventoryPolicy.removingTraded(from: inventory, tradedIds: ["p0"])
        XCTAssertEqual(remaining.count, 3)
        XCTAssertEqual(remaining[0].productId, "p1")
        XCTAssertEqual(remaining[1].productId, "p2")
        XCTAssertEqual(remaining[2].productId, "p3")
        let viaScreen = HLBarterScreenViewController.removingTradedProducts(
            from: inventory,
            tradedIds: ["p0"]
        )
        XCTAssertEqual(viaScreen.count, 3)
        XCTAssertEqual(viaScreen[0].productId, "p1")
    }

    func testBarterInventoryRemovesMultipleTradedIdsAndKeepsOrder() {
        let inventory = [
            HulaProduct(id: "a", name: "A", image: ""),
            HulaProduct(id: "b", name: "B", image: ""),
            HulaProduct(id: "c", name: "C", image: ""),
            HulaProduct(id: "d", name: "D", image: "")
        ]
        let remaining = BarterInventoryPolicy.removingTraded(from: inventory, tradedIds: ["a", "c"])
        XCTAssertEqual(remaining.count, 2)
        XCTAssertEqual(remaining[0].productId, "b")
        XCTAssertEqual(remaining[1].productId, "d")
    }

    func testBarterInventoryUnmatchedIdsLeaveInventoryIntact() {
        let inventory = [
            HulaProduct(id: "a", name: "A", image: ""),
            HulaProduct(id: "b", name: "B", image: "")
        ]
        let remaining = BarterInventoryPolicy.removingTraded(from: inventory, tradedIds: ["missing"])
        XCTAssertEqual(remaining.count, 2)
        XCTAssertEqual(remaining[0].productId, "a")
        XCTAssertEqual(remaining[1].productId, "b")
    }

    func testBarterInventoryEmptyAndEmptyTradeList() {
        let empty = BarterInventoryPolicy.removingTraded(from: [], tradedIds: ["a"])
        XCTAssertEqual(empty.count, 0)
        let inventory = [HulaProduct(id: "a", name: "A", image: "")]
        let unchanged = BarterInventoryPolicy.removingTraded(from: inventory, tradedIds: [])
        XCTAssertEqual(unchanged.count, 1)
        XCTAssertEqual(unchanged[0].productId, "a")
        XCTAssertTrue(unchanged[0] === inventory[0])
    }

    func testBarterInventoryRemovesDuplicateIdsInsteadOfSkippingShiftedNeighbors() {
        let first = HulaProduct(id: "dup", name: "One", image: "")
        let second = HulaProduct(id: "dup", name: "Two", image: "")
        let keep = HulaProduct(id: "keep", name: "Keep", image: "")
        let remaining = BarterInventoryPolicy.removingTraded(
            from: [first, second, keep],
            tradedIds: ["dup"]
        )
        XCTAssertEqual(remaining.count, 1)
        XCTAssertEqual(remaining[0].productId, "keep")
        XCTAssertTrue(remaining[0] === keep)
    }

    func testBarterInventoryKeepsBlankIdsUnlessExplicitlyTraded() {
        let blank = HulaProduct()
        let keep = HulaProduct(id: "keep", name: "Keep", image: "")
        let remaining = BarterInventoryPolicy.removingTraded(from: [blank, keep], tradedIds: ["p0"])
        XCTAssertEqual(remaining.count, 2)
        XCTAssertEqual(remaining[1].productId, "keep")
        let stripped = BarterInventoryPolicy.removingTraded(from: [blank, keep], tradedIds: [""])
        XCTAssertEqual(stripped.count, 1)
        XCTAssertEqual(stripped[0].productId, "keep")
    }

    func lobbyTrade(_ id: String, status: String = "pending") -> NSDictionary {
        return ["_id": id, "status": status] as NSDictionary
    }

    /// Tapping Trade Room #3 while getTrades drops that room used to index
    /// `arrTrades[2]` after the 0.2s animation delay and trap. A bounds re-check
    /// still opens a neighbor if the list only reordered.
    func testDashboardTapDoesNotUseStaleIndexAfterListShrinks() {
        let before = [lobbyTrade("t0"), lobbyTrade("t1"), lobbyTrade("t2")]
        XCTAssertNotNil(DashboardTradeSelection.trade(at: 2, in: before))
        XCTAssertEqual(DashboardTradeSelection.tradeId(from: before[2]), "t2")

        let after = [lobbyTrade("t0"), lobbyTrade("t1")]
        XCTAssertNil(DashboardTradeSelection.resolveAfterRefresh(tappedTradeId: "t2", trades: after))
        XCTAssertNil(DashboardTradeSelection.trade(at: 2, in: after))
    }

    /// A new trade inserted at row 0 used to make the delayed handler open
    /// the neighbor room (Accept/Close Deal on the wrong negotiation).
    func testDashboardTapFollowsTradeIdWhenListReorders() {
        let after = [lobbyTrade("new"), lobbyTrade("t0"), lobbyTrade("t1")]
        guard let resolved = DashboardTradeSelection.resolveAfterRefresh(tappedTradeId: "t1", trades: after) else {
            XCTFail("expected t1 to still be in the refreshed lobby")
            return
        }
        XCTAssertEqual(resolved.index, 2)
        XCTAssertEqual(DashboardTradeSelection.tradeId(from: resolved.trade), "t1")
    }

    func testDashboardTapAbortsWhenTradeLeavesTheList() {
        XCTAssertNil(DashboardTradeSelection.resolveAfterRefresh(tappedTradeId: "gone", trades: [lobbyTrade("t0")]))
        XCTAssertNil(DashboardTradeSelection.resolveAfterRefresh(tappedTradeId: "", trades: [lobbyTrade("t0")]))
        XCTAssertNil(DashboardTradeSelection.resolveAfterRefresh(tappedTradeId: nil, trades: [lobbyTrade("t0")]))
        XCTAssertNil(DashboardTradeSelection.resolveAfterRefresh(tappedTradeId: "t0", trades: []))
        XCTAssertNil(DashboardTradeSelection.trade(at: -1, in: [lobbyTrade("t0")]))
        XCTAssertNil(DashboardTradeSelection.trade(at: 0, in: []))
    }

    func testDashboardIndexOfTradeIdReturnsFirstMatch() {
        let trades = [lobbyTrade("dup"), lobbyTrade("keep"), lobbyTrade("dup")]
        XCTAssertEqual(DashboardTradeSelection.index(ofTradeId: "dup", in: trades), 0)
        XCTAssertEqual(DashboardTradeSelection.index(ofTradeId: "keep", in: trades), 1)
        XCTAssertNil(DashboardTradeSelection.index(ofTradeId: "missing", in: trades))
        XCTAssertNil(DashboardTradeSelection.tradeId(from: ["status": "pending"]))
    }

    func testResolvedTradePrefersSnapshotIdOverStaleIndex() {
        let snapshot = lobbyTrade("t1")
        let trades = [lobbyTrade("t0"), lobbyTrade("t1"), lobbyTrade("t2")]
        guard let resolved = DashboardTradeSelection.resolvedTrade(currentTrade: snapshot, currentIndex: 0, trades: trades) else {
            XCTFail("expected snapshot id t1")
            return
        }
        XCTAssertEqual(DashboardTradeSelection.tradeId(from: resolved), "t1")
        XCTAssertFalse(resolved === snapshot)
        XCTAssertTrue(resolved === trades[1])
    }

    func testResolvedTradeKeepsSnapshotIfTradeLeftPublishedList() {
        let snapshot = lobbyTrade("opened")
        guard let resolved = DashboardTradeSelection.resolvedTrade(currentTrade: snapshot, currentIndex: 9, trades: [lobbyTrade("t0")]) else {
            XCTFail("expected to keep the opened snapshot")
            return
        }
        XCTAssertEqual(DashboardTradeSelection.tradeId(from: resolved), "opened")
        XCTAssertTrue(resolved === snapshot)
    }

    func testResolvedTradeBoundsChecksIndexWhenNoSnapshot() {
        XCTAssertNil(DashboardTradeSelection.resolvedTrade(currentTrade: nil, currentIndex: 2, trades: [lobbyTrade("t0")]))
        XCTAssertNil(DashboardTradeSelection.resolvedTrade(currentTrade: nil, currentIndex: -1, trades: [lobbyTrade("t0")]))
        guard let resolved = DashboardTradeSelection.resolvedTrade(currentTrade: nil, currentIndex: 0, trades: [lobbyTrade("t0")]) else {
            XCTFail("expected index 0")
            return
        }
        XCTAssertEqual(DashboardTradeSelection.tradeId(from: resolved), "t0")
    }

    /// Chat seed must still come from the resolved room, including when `chat`
    /// is missing, so the segue cannot hit `trades//chat`.
    func testChatConfigurationUsesResolvedTradeIdentity() {
        let snapshot: NSDictionary = ["_id": "t1", "status": "pending"]
        let trades: [NSDictionary] = [
            ["_id": "new", "status": "pending"] as NSDictionary,
            ["_id": "t1", "status": "pending"] as NSDictionary
        ]
        guard let resolved = DashboardTradeSelection.resolvedTrade(currentTrade: snapshot, currentIndex: 0, trades: trades) else {
            XCTFail("expected t1 after lobby insert")
            return
        }
        XCTAssertEqual(DashboardTradeSelection.tradeId(from: resolved), "t1")
        let config = HLSwappViewController.chatConfiguration(from: resolved)
        XCTAssertEqual(config.tradeId, "t1")
        XCTAssertEqual(config.chat.count, 0)
    }

    // MARK: - Beyond #149: live_barter GET vs POST generation, past-trade snapshot, animation frames

    /// GET every 2s and POST on drag both merged into thisTrade. A GET issued
    /// before a publish that finished afterwards used to apply a stale snapshot
    /// and wipe the user's latest offer.
    func testLiveBarterRemoteSnapshotSkipsWhenPublishIsInFlight() {
        XCTAssertFalse(LiveBarterWritePolicy.shouldApplyRemoteSnapshot(
            inFlightAtStart: 1,
            inFlightAtApply: 0,
            fetchGeneration: 1,
            currentGeneration: 1
        ))
        XCTAssertFalse(HLBarterScreenViewController.shouldApplyLiveBarterRemoteSnapshot(
            inFlightAtStart: 0,
            inFlightAtApply: 1,
            fetchGeneration: 1,
            currentGeneration: 1
        ))
        XCTAssertTrue(LiveBarterWritePolicy.shouldApplyRemoteSnapshot(
            inFlightAtStart: 0,
            inFlightAtApply: 0,
            fetchGeneration: 2,
            currentGeneration: 2
        ))
        XCTAssertTrue(LiveBarterWritePolicy.shouldApplyRemoteSnapshot(
            inFlightAtStart: 0,
            inFlightAtApply: 0,
            fetchGeneration: 0,
            currentGeneration: 0
        ))
    }

    func testLiveBarterRemoteSnapshotSkipsWhenGenerationMoved() {
        XCTAssertFalse(LiveBarterWritePolicy.shouldApplyRemoteSnapshot(
            inFlightAtStart: 0,
            inFlightAtApply: 0,
            fetchGeneration: 1,
            currentGeneration: 2
        ))
        XCTAssertFalse(LiveBarterWritePolicy.shouldApplyRemoteSnapshot(
            inFlightAtStart: 0,
            inFlightAtApply: 0,
            fetchGeneration: 2,
            currentGeneration: 1
        ))
    }

    func testLiveBarterLocalPublishAppliesOnlyLatestToken() {
        let first = LiveBarterWritePolicy.beginningPublish(inFlight: 0, generation: 0)
        XCTAssertEqual(first.inFlight, 1)
        XCTAssertEqual(first.generation, 1)
        XCTAssertEqual(first.token, 1)
        let second = HLBarterScreenViewController.beginningLiveBarterPublish(
            inFlight: first.inFlight,
            generation: first.generation
        )
        XCTAssertEqual(second.inFlight, 2)
        XCTAssertEqual(second.generation, 2)
        XCTAssertEqual(second.token, 2)

        XCTAssertFalse(LiveBarterWritePolicy.shouldApplyLocalPublish(
            publishToken: first.token,
            currentGeneration: second.generation
        ))
        XCTAssertTrue(HLBarterScreenViewController.shouldApplyLiveBarterLocalPublish(
            publishToken: second.token,
            currentGeneration: second.generation
        ))

        let afterFirst = LiveBarterWritePolicy.finishingPublish(inFlight: second.inFlight)
        XCTAssertEqual(afterFirst, 1)
        XCTAssertEqual(HLBarterScreenViewController.finishingLiveBarterPublish(inFlight: afterFirst), 0)
        XCTAssertEqual(LiveBarterWritePolicy.finishingPublish(inFlight: 0), 0)
        XCTAssertEqual(LiveBarterWritePolicy.finishingPublish(inFlight: -1), 0)
    }

    func testLiveBarterGenerationWrapsAtIntMax() {
        XCTAssertEqual(LiveBarterWritePolicy.nextGeneration(Int.max), 1)
        XCTAssertEqual(LiveBarterWritePolicy.nextGeneration(0), 1)
        XCTAssertEqual(LiveBarterWritePolicy.nextGeneration(8), 9)
    }

    /// Past Trades used `currTrade!` in loadProductsArrays. A missing snapshot
    /// after lobby navigation crashed the completed-deal screen.
    func testPastTradeSnapshotSkipsNilAndLoadsIdentity() {
        XCTAssertNil(HLPastTradeViewController.tradeSnapshot(nil))
        let snapshot: NSDictionary = [
            "_id": "past-1",
            "owner_id": "owner-1",
            "other_id": "other-2",
            "status": HulaConstants.end_status
        ]
        XCTAssertTrue(HLPastTradeViewController.tradeSnapshot(snapshot) === snapshot)

        let trade = HulaTrade()
        trade.loadFrom(dict: snapshot)
        XCTAssertEqual(trade.tradeId, "past-1")
        XCTAssertEqual(trade.owner_id, "owner-1")
        XCTAssertEqual(trade.other_id, "other-2")
    }

    func testPastTradeProductLookupIsBoundsSafe() {
        let bike = HulaProduct(id: "bike", name: "Bike", image: "")
        let camera = HulaProduct(id: "cam", name: "Camera", image: "")
        let products = [bike, camera]
        XCTAssertEqual(HLPastTradeViewController.product(at: 1, in: products)?.productId, "cam")
        XCTAssertTrue(HLPastTradeViewController.product(at: 0, in: products) === bike)
        XCTAssertNil(HLPastTradeViewController.product(at: -1, in: products))
        XCTAssertNil(HLPastTradeViewController.product(at: 2, in: products))
        XCTAssertNil(HLPastTradeViewController.product(at: 0, in: []))
    }

    /// Add/remove fly-in used `(cell?.frame)!` and superview origin unwraps.
    /// Missing cell/superview must fall back so re-enabling the path cannot crash.
    func testBarterAnimationFramesSkipMissingCellAndSuperview() {
        XCTAssertNil(BarterAnimationPolicy.addedProductFrame(
            cellFrame: nil,
            collectionFrame: CGRect(x: 10, y: 20, width: 100, height: 80),
            superviewOrigin: CGPoint(x: 3, y: 4)
        ))
        XCTAssertNil(BarterAnimationPolicy.addedProductFrame(
            cellFrame: CGRect(x: 1, y: 2, width: 30, height: 40),
            collectionFrame: CGRect(x: 10, y: 20, width: 100, height: 80),
            superviewOrigin: nil
        ))
        XCTAssertNil(BarterAnimationPolicy.removedProductFrame(cellFrame: nil))

        let added = BarterAnimationPolicy.addedProductFrame(
            cellFrame: CGRect(x: 1, y: 2, width: 30, height: 40),
            collectionFrame: CGRect(x: 10, y: 20, width: 100, height: 80),
            superviewOrigin: CGPoint(x: 3, y: 4)
        )
        XCTAssertEqual(added?.origin.x, 19)
        XCTAssertEqual(added?.origin.y, 31)
        XCTAssertEqual(added?.size.width, 20)
        XCTAssertEqual(added?.size.height, 30)

        let removed = BarterAnimationPolicy.removedProductFrame(
            cellFrame: CGRect(x: 8, y: 9, width: 12, height: 13)
        )
        XCTAssertEqual(removed?.origin.x, 8)
        XCTAssertEqual(removed?.origin.y, 9)
        XCTAssertEqual(removed?.size.width, 12)
        XCTAssertEqual(removed?.size.height, 13)
    }

    // MARK: - Beyond #150/#151: signup nick-check in-flight increment

    /// Overlapping validatenick successes each did `currentStep += 1`. A third
    /// available response indexed `descriptions[3]` (only 0...2) and crashed.
    /// Two taps skipped the email step and signed up with `email=""`.
    func testSignupNickCheckIgnoresTapsWhileInFlight() {
        XCTAssertTrue(SignupNickCheckPolicy.canStartNickCheck(currentStep: 0, nickCheckInFlight: false))
        XCTAssertFalse(SignupNickCheckPolicy.canStartNickCheck(currentStep: 0, nickCheckInFlight: true))
        XCTAssertFalse(SignupNickCheckPolicy.canStartNickCheck(currentStep: 1, nickCheckInFlight: false))
        XCTAssertFalse(HLSignUpViewController.canStartNickCheck(currentStep: 2, nickCheckInFlight: false))
        XCTAssertTrue(HLSignUpViewController.canStartNickCheck(currentStep: 0, nickCheckInFlight: false))
    }

    func testSignupNickCheckAppliesOnlyLatestStepZeroResponse() {
        XCTAssertTrue(SignupNickCheckPolicy.shouldApplyNickCheckResponse(currentStep: 0, requestId: 2, expectedRequestId: 2))
        XCTAssertFalse(SignupNickCheckPolicy.shouldApplyNickCheckResponse(currentStep: 0, requestId: 1, expectedRequestId: 2))
        XCTAssertFalse(SignupNickCheckPolicy.shouldApplyNickCheckResponse(currentStep: 1, requestId: 2, expectedRequestId: 2))
        XCTAssertFalse(HLSignUpViewController.shouldApplyNickCheckResponse(currentStep: 0, requestId: 3, expectedRequestId: 4))
        XCTAssertTrue(HLSignUpViewController.shouldApplyNickCheckResponse(currentStep: 0, requestId: 4, expectedRequestId: 4))
    }

    func testSignupNickCheckLandsOnEmailStepNotIncrement() {
        XCTAssertEqual(SignupNickCheckPolicy.stepAfterNickAvailable(), 1)
        XCTAssertEqual(HLSignUpViewController.stepAfterNickAvailable(), SignupNickCheckPolicy.emailStep)
        XCTAssertTrue(SignupNickCheckPolicy.isValidDisplayStep(0))
        XCTAssertTrue(SignupNickCheckPolicy.isValidDisplayStep(2))
        XCTAssertFalse(SignupNickCheckPolicy.isValidDisplayStep(3))
        XCTAssertFalse(SignupNickCheckPolicy.isValidDisplayStep(-1))
        XCTAssertFalse(HLSignUpViewController.isValidDisplayStep(3))
        XCTAssertTrue(HLSignUpViewController.isValidDisplayStep(1))
    }

    // MARK: - Beyond #152: hung live_barter POST recovery and notification row is_read

    /// A POST whose callback never arrives left inFlight > 0, so every 2s GET
    /// stayed skipped and the room never merged the peer's latest offer.
    func testLiveBarterHungPublishRecoversAfterTimeout() {
        let started = Date(timeIntervalSince1970: 1_000)
        let beforeTimeout = Date(timeIntervalSince1970: 1_014)
        let atTimeout = Date(timeIntervalSince1970: 1_015)
        let afterTimeout = Date(timeIntervalSince1970: 1_020)

        XCTAssertFalse(LiveBarterWritePolicy.shouldRecoverHungPublish(
            inFlight: 1,
            lastStartedAt: started,
            now: beforeTimeout
        ))
        XCTAssertTrue(LiveBarterWritePolicy.shouldRecoverHungPublish(
            inFlight: 1,
            lastStartedAt: started,
            now: atTimeout
        ))
        XCTAssertTrue(HLBarterScreenViewController.shouldRecoverHungLiveBarterPublish(
            inFlight: 2,
            lastStartedAt: started,
            now: afterTimeout
        ))
    }

    func testLiveBarterHungPublishDoesNotRecoverWhenStillFreshOrIdle() {
        let started = Date(timeIntervalSince1970: 1_000)
        let now = Date(timeIntervalSince1970: 1_030)

        XCTAssertFalse(LiveBarterWritePolicy.shouldRecoverHungPublish(
            inFlight: 0,
            lastStartedAt: started,
            now: now
        ))
        XCTAssertFalse(LiveBarterWritePolicy.shouldRecoverHungPublish(
            inFlight: 1,
            lastStartedAt: nil,
            now: now
        ))
        XCTAssertFalse(HLBarterScreenViewController.shouldRecoverHungLiveBarterPublish(
            inFlight: 1,
            lastStartedAt: started,
            now: Date(timeIntervalSince1970: 1_001)
        ))
    }

    /// Recovery must bump generation so a late hung-POST callback cannot apply
    /// after GET polls resume, and inFlight must return to 0 so the next GET
    /// can merge.
    func testLiveBarterHungPublishRecoveryClearsInFlightAndInvalidatesToken() {
        let started = LiveBarterWritePolicy.beginningPublish(inFlight: 0, generation: 3)
        XCTAssertEqual(started.inFlight, 1)
        XCTAssertEqual(started.generation, 4)
        XCTAssertEqual(started.token, 4)

        let recovered = LiveBarterWritePolicy.recoveredPublishState(
            currentGeneration: started.generation
        )
        XCTAssertEqual(recovered.inFlight, 0)
        XCTAssertEqual(recovered.generation, 5)
        let viaVC = HLBarterScreenViewController.recoveredLiveBarterPublishState(
            currentGeneration: started.generation
        )
        XCTAssertEqual(viaVC.inFlight, 0)
        XCTAssertEqual(viaVC.generation, 5)

        XCTAssertFalse(LiveBarterWritePolicy.shouldApplyLocalPublish(
            publishToken: started.token,
            currentGeneration: recovered.generation
        ))
        XCTAssertTrue(LiveBarterWritePolicy.shouldApplyRemoteSnapshot(
            inFlightAtStart: recovered.inFlight,
            inFlightAtApply: recovered.inFlight,
            fetchGeneration: recovered.generation,
            currentGeneration: recovered.generation
        ))
    }

    func testLiveBarterHungPublishRecoveryWrapsGenerationAtIntMax() {
        let recovered = LiveBarterWritePolicy.recoveredPublishState(currentGeneration: Int.max)
        XCTAssertEqual(recovered.inFlight, 0)
        XCTAssertEqual(recovered.generation, 1)
    }

    /// Badge already counted unread via intFromJSON 0/1. The cell gated Accept
    /// / Decline and unread styling on `as? Bool`, so numeric or missing flags
    /// hid incoming start-offer actions.
    func testNotificationRowTreatsBridgedZeroOneAndMissingAsUnread() {
        XCTAssertFalse(NotificationRowPolicy.isRead(0))
        XCTAssertFalse(NotificationRowPolicy.isRead(NSNumber(value: 0)))
        XCTAssertFalse(NotificationRowPolicy.isRead(false))
        XCTAssertFalse(NotificationRowPolicy.isRead(nil))
        XCTAssertFalse(HLNotificationsViewController.isNotificationRead("no"))
        XCTAssertTrue(NotificationRowPolicy.isRead(1))
        XCTAssertTrue(NotificationRowPolicy.isRead(NSNumber(value: 1)))
        XCTAssertTrue(HLNotificationsViewController.isNotificationRead(true))
    }

    func testNotificationRowShowsStartActionsWithoutRequiringBoolIsRead() {
        XCTAssertTrue(NotificationRowPolicy.shouldShowStartActions(type: "start"))
        XCTAssertTrue(HLNotificationsViewController.shouldShowStartActions(type: "start"))
        XCTAssertFalse(NotificationRowPolicy.shouldShowStartActions(type: "chat"))
        XCTAssertFalse(NotificationRowPolicy.shouldShowStartActions(type: "trade"))
        XCTAssertFalse(NotificationRowPolicy.shouldShowStartActions(type: nil))
        XCTAssertFalse(HLNotificationsViewController.shouldShowStartActions(type: ""))
    }

    // MARK: - Beyond #153: reset-sent login pop, cash-chip pan, dashboard itemSize

    /// Reset-sent "Go to login" indexed `count - 3` on `navigationController!`.
    /// Login, ResetPass, ResetSent (count 3) lands on login; a shorter stack
    /// (modal / already popped) must not OOB-crash.
    func testResetSentLoginIndexSkipsResetPassOnHistoricalStack() {
        XCTAssertEqual(ResetSentNavigationPolicy.loginStackIndex(count: 3), 0)
        XCTAssertEqual(ResetSentNavigationPolicy.loginStackIndex(count: 4), 1)
        XCTAssertEqual(HLResetSentViewController.loginStackIndex(count: 5), 2)
    }

    func testResetSentLoginIndexRejectsShortOrEmptyStacks() {
        XCTAssertNil(ResetSentNavigationPolicy.loginStackIndex(count: 0))
        XCTAssertNil(ResetSentNavigationPolicy.loginStackIndex(count: 1))
        XCTAssertNil(ResetSentNavigationPolicy.loginStackIndex(count: 2))
        XCTAssertNil(HLResetSentViewController.loginStackIndex(count: 2))
        XCTAssertNil(ResetSentNavigationPolicy.loginStackIndex(count: -1))
    }

    /// Cash chips used `initialPoint!` and `dragStartPositionRelativeToCenter!`.
    /// Ending a pan without an origin, or `.changed` without `.began`, must
    /// skip instead of crashing and leaving trade cash stuck.
    func testCashChipDragRelativeOffsetAndMoveMatchHistoricalMath() {
        let relative = CashChipDragPolicy.relativeOffset(
            location: CGPoint(x: 40, y: 25),
            center: CGPoint(x: 10, y: 5)
        )
        XCTAssertEqual(relative.x, 30)
        XCTAssertEqual(relative.y, 20)

        let viaImage = HLDragableImage.relativeOffset(
            location: CGPoint(x: 40, y: 25),
            center: CGPoint(x: 10, y: 5)
        )
        XCTAssertEqual(viaImage.x, 30)
        XCTAssertEqual(viaImage.y, 20)

        let moved = CashChipDragPolicy.movedCenter(
            location: CGPoint(x: 50, y: 40),
            relativeToCenter: relative
        )
        XCTAssertEqual(moved?.x, 20)
        XCTAssertEqual(moved?.y, 20)
        XCTAssertNil(CashChipDragPolicy.movedCenter(
            location: CGPoint(x: 50, y: 40),
            relativeToCenter: nil
        ))
        XCTAssertNil(HLDragableImage.movedCenter(
            location: CGPoint(x: 1, y: 1),
            relativeToCenter: nil
        ))
    }

    func testCashChipDragSnapBackAndDropSkipMissingOrigin() {
        XCTAssertTrue(CashChipDragPolicy.shouldSnapBack(isEnded: true, alpha: 1))
        XCTAssertTrue(CashChipDragPolicy.shouldSnapBack(isEnded: false, alpha: 0))
        XCTAssertFalse(CashChipDragPolicy.shouldSnapBack(isEnded: false, alpha: 1))
        XCTAssertTrue(HLDragableImage.shouldSnapBack(isEnded: true, alpha: 0.5))

        let origin = CGPoint(x: 8, y: 9)
        XCTAssertEqual(CashChipDragPolicy.snapBackCenter(initialPoint: origin)?.x, 8)
        XCTAssertEqual(CashChipDragPolicy.snapBackCenter(initialPoint: origin)?.y, 9)
        XCTAssertNil(CashChipDragPolicy.snapBackCenter(initialPoint: nil))
        XCTAssertNil(HLDragableImage.snapBackCenter(initialPoint: nil))

        XCTAssertFalse(CashChipDragPolicy.shouldDrop(
            center: CGPoint(x: 20, y: 0),
            initialPoint: CGPoint(x: 10, y: 0)
        ))
        XCTAssertFalse(CashChipDragPolicy.shouldDrop(
            center: CGPoint(x: 25, y: 0),
            initialPoint: CGPoint(x: 10, y: 0)
        ))
        XCTAssertTrue(CashChipDragPolicy.shouldDrop(
            center: CGPoint(x: 26, y: 0),
            initialPoint: CGPoint(x: 10, y: 0)
        ))
        XCTAssertFalse(CashChipDragPolicy.shouldDrop(
            center: CGPoint(x: 100, y: 0),
            initialPoint: nil
        ))
        XCTAssertFalse(HLDragableImage.shouldDrop(
            center: CGPoint(x: 100, y: 0),
            initialPoint: nil
        ))
    }

    /// Dashboard `itemSize` used `collectionView!.frame` while viewDidLoad
    /// assigns a fresh layout. Missing collection bounds must not crash the
    /// trade lobby; attached sizes keep the historical max(w,h) - margin math.
    func testDashboardPortraitItemWidthUsesMaxSideMinusMargin() {
        XCTAssertEqual(
            DashboardItemSizePolicy.portraitItemWidth(
                collectionWidth: 320,
                collectionHeight: 200,
                hMargin: 1
            ),
            319
        )
        XCTAssertEqual(
            DashboardItemSizePolicy.portraitItemWidth(
                collectionWidth: 200,
                collectionHeight: 400,
                hMargin: 60
            ),
            340
        )
        XCTAssertEqual(
            HLDashboardNormalViewFlowLayout.portraitItemWidth(
                collectionWidth: 320,
                collectionHeight: 200,
                hMargin: 1
            ),
            319
        )
    }

    func testDashboardItemWidthSkipsMissingCollectionView() {
        XCTAssertEqual(
            DashboardItemSizePolicy.portraitItemWidth(
                collectionWidth: nil,
                collectionHeight: nil,
                hMargin: 1
            ),
            -1
        )
        XCTAssertEqual(
            DashboardItemSizePolicy.expandedItemWidth(collectionWidth: nil),
            0
        )
        XCTAssertEqual(
            DashboardItemSizePolicy.expandedItemWidth(collectionWidth: 320),
            160
        )
        XCTAssertEqual(
            HLDashboardExpandedViewFlowLayout.expandedItemWidth(collectionWidth: nil),
            0
        )
        XCTAssertEqual(
            HLDashboardExpandedViewFlowLayout.expandedItemWidth(collectionWidth: 200),
            100
        )
    }

    // MARK: - Beyond #154: trade ready checkmarks, page-control dots, filter chips

    /// Accept / Close Deal used `trade!` after a nil test. Owner-ready when the
    /// viewer is owner (other-ready when the viewer is the peer) is "I accepted";
    /// the inverse still promotes the button to Close Deal.
    func testTradeReadyViewerIsOwnerWhenOwnerFlagIsSet() {
        XCTAssertTrue(TradeReadyPolicy.viewerIsReady(
            ownerId: "me",
            otherId: "peer",
            ownerReady: true,
            otherReady: false,
            viewerId: "me"
        ))
        XCTAssertFalse(TradeReadyPolicy.peerIsReady(
            ownerId: "me",
            otherId: "peer",
            ownerReady: true,
            otherReady: false,
            viewerId: "me"
        ))
        XCTAssertFalse(TradeReadyPolicy.viewerIsReady(
            ownerId: "me",
            otherId: "peer",
            ownerReady: true,
            otherReady: false,
            viewerId: "peer"
        ))
        XCTAssertTrue(HLSwappViewController.peerIsReady(
            trade: tradeReadyFixture(
                ownerId: "me",
                otherId: "peer",
                ownerReady: true,
                otherReady: false
            ),
            viewerId: "peer"
        ))
    }

    func testTradeReadyPeerFlagPromotesCloseDealForOwner() {
        XCTAssertFalse(TradeReadyPolicy.viewerIsReady(
            ownerId: "me",
            otherId: "peer",
            ownerReady: false,
            otherReady: true,
            viewerId: "me"
        ))
        XCTAssertTrue(TradeReadyPolicy.peerIsReady(
            ownerId: "me",
            otherId: "peer",
            ownerReady: false,
            otherReady: true,
            viewerId: "me"
        ))
        XCTAssertTrue(HLSwappViewController.viewerIsReady(
            trade: tradeReadyFixture(
                ownerId: "me",
                otherId: "peer",
                ownerReady: false,
                otherReady: true
            ),
            viewerId: "peer"
        ))
        XCTAssertFalse(HLSwappViewController.peerIsReady(
            trade: tradeReadyFixture(
                ownerId: "me",
                otherId: "peer",
                ownerReady: false,
                otherReady: true
            ),
            viewerId: "peer"
        ))
    }

    func testTradeReadyBothFlagsKeepHistoricalOwnerMapping() {
        XCTAssertTrue(TradeReadyPolicy.viewerIsReady(
            ownerId: "me",
            otherId: "peer",
            ownerReady: true,
            otherReady: true,
            viewerId: "me"
        ))
        XCTAssertTrue(TradeReadyPolicy.peerIsReady(
            ownerId: "me",
            otherId: "peer",
            ownerReady: true,
            otherReady: true,
            viewerId: "me"
        ))
        XCTAssertTrue(TradeReadyPolicy.viewerIsReady(
            ownerId: "me",
            otherId: "peer",
            ownerReady: true,
            otherReady: true,
            viewerId: "peer"
        ))
        XCTAssertTrue(TradeReadyPolicy.peerIsReady(
            ownerId: "me",
            otherId: "peer",
            ownerReady: true,
            otherReady: true,
            viewerId: "peer"
        ))
    }

    func testTradeReadySkipsNilTradeAndUnknownViewer() {
        XCTAssertFalse(TradeReadyPolicy.viewerIsReady(trade: nil, viewerId: "me"))
        XCTAssertFalse(TradeReadyPolicy.peerIsReady(trade: nil, viewerId: "me"))
        XCTAssertFalse(HLSwappViewController.viewerIsReady(trade: nil, viewerId: "me"))
        XCTAssertFalse(HLSwappViewController.peerIsReady(trade: nil, viewerId: nil))
        XCTAssertFalse(TradeReadyPolicy.viewerIsReady(
            ownerId: "me",
            otherId: "peer",
            ownerReady: true,
            otherReady: true,
            viewerId: nil
        ))
        XCTAssertFalse(TradeReadyPolicy.peerIsReady(
            ownerId: "me",
            otherId: "peer",
            ownerReady: true,
            otherReady: true,
            viewerId: "stranger"
        ))
        XCTAssertFalse(TradeReadyPolicy.viewerIsReady(
            ownerId: "me",
            otherId: "peer",
            ownerReady: false,
            otherReady: false,
            viewerId: "me"
        ))
    }

    /// Empty participant ids still match empty viewer ids (historical `==`).
    func testTradeReadyEmptyIdsStillMatchEmptyViewer() {
        XCTAssertTrue(TradeReadyPolicy.viewerIsReady(
            ownerId: "",
            otherId: "peer",
            ownerReady: true,
            otherReady: false,
            viewerId: ""
        ))
        XCTAssertFalse(TradeReadyPolicy.viewerIsReady(
            ownerId: "",
            otherId: "peer",
            ownerReady: true,
            otherReady: false,
            viewerId: "me"
        ))
    }

    /// Page-control dots used `imageView!` after creating the view. Index 0 is
    /// the house icon; later indexes are page circles.
    func testPageControlDotImageUsesHomeIconsAtIndexZero() {
        let home = UIImage()
        let homeSel = UIImage()
        let page = UIImage()
        let pageSel = UIImage()
        XCTAssertTrue(
            PageControlPolicy.dotImage(
                index: 0,
                currentPage: 0,
                homeIcon: home,
                homeSelIcon: homeSel,
                pageCircle: page,
                pageSelCircle: pageSel
            ) === homeSel
        )
        XCTAssertTrue(
            HLPageControl.dotImage(
                index: 0,
                currentPage: 2,
                homeIcon: home,
                homeSelIcon: homeSel,
                pageCircle: page,
                pageSelCircle: pageSel
            ) === home
        )
    }

    func testPageControlDotImageUsesPageCirclesAfterHome() {
        let home = UIImage()
        let homeSel = UIImage()
        let page = UIImage()
        let pageSel = UIImage()
        XCTAssertTrue(
            PageControlPolicy.dotImage(
                index: 2,
                currentPage: 2,
                homeIcon: home,
                homeSelIcon: homeSel,
                pageCircle: page,
                pageSelCircle: pageSel
            ) === pageSel
        )
        XCTAssertTrue(
            HLPageControl.dotImage(
                index: 1,
                currentPage: 0,
                homeIcon: home,
                homeSelIcon: homeSel,
                pageCircle: page,
                pageSelCircle: pageSel
            ) === page
        )
        XCTAssertTrue(
            PageControlPolicy.dotImage(
                index: -1,
                currentPage: -1,
                homeIcon: home,
                homeSelIcon: homeSel,
                pageCircle: page,
                pageSelCircle: pageSel
            ) === pageSel
        )
    }

    func testPageControlResolvedDotReusesExistingAndCreatesWhenMissing() {
        let existing = UIImageView()
        XCTAssertTrue(PageControlPolicy.resolvedDotImageView(existing: existing) === existing)
        XCTAssertTrue(HLPageControl.resolvedDotImageView(existing: existing) === existing)
        let created = PageControlPolicy.resolvedDotImageView(existing: nil)
        XCTAssertFalse(created === existing)
        let viaControl = HLPageControl.resolvedDotImageView(existing: nil)
        XCTAssertFalse(viaControl === existing)
    }

    /// Filter chips stored `viewWithTag as? UIButton` in `UIButton!`. Missing
    /// tags and non-button views must skip so discovery filters cannot crash.
    func testTaggedControlPolicySkipsMissingAndNonButtonViews() {
        XCTAssertNil(TaggedControlPolicy.button(in: nil, tag: 1))
        XCTAssertNil(TaggedControlPolicy.button(in: UIView(), tag: 1))
        XCTAssertNil(HLFilterViewController.filterButton(in: nil, tag: 6))

        let host = UIView()
        let chip = UIButton(type: .custom)
        chip.tag = 3
        host.addSubview(chip)
        XCTAssertTrue(TaggedControlPolicy.button(in: host, tag: 3) === chip)
        XCTAssertTrue(HLFilterViewController.filterButton(in: host, tag: 3) === chip)
        XCTAssertNil(TaggedControlPolicy.button(in: host, tag: 1))

        let label = UILabel()
        label.tag = 12
        host.addSubview(label)
        XCTAssertNil(HLFilterViewController.filterButton(in: host, tag: 12))
    }

    // MARK: - Beyond #156: loaded fullscreen images, camera slots, gallery paging

    /// Settings/edit-product used `image!` after a nil test. A still-
    /// downloading avatar must skip fullscreen instead of crashing.
    func testLoadedImagePresentationSkipsNilAndReusesLoadedImage() {
        XCTAssertNil(LoadedImagePolicy.imageForPresentation(nil))
        XCTAssertNil(HLSettingViewController.fullscreenImage(nil))
        XCTAssertNil(HLEditProductMainViewController.fullscreenImage(nil))
        XCTAssertNil(HLProfileViewController.fullscreenImage(nil))

        let image = UIImage()
        XCTAssertTrue(LoadedImagePolicy.imageForPresentation(image) === image)
        XCTAssertTrue(HLSettingViewController.fullscreenImage(image) === image)
        XCTAssertTrue(HLEditProductMainViewController.fullscreenImage(image) === image)
        XCTAssertTrue(HLProfileViewController.fullscreenImage(image) === image)
    }

    /// Camera capture rebuilt listing photos with `imageView.image!`. Empty
    /// slots must be omitted so the array stays dense and ordered.
    func testLoadedCapturePhotosSkipEmptySlotsAndKeepOrder() {
        XCTAssertEqual(LoadedImagePolicy.loadedPhotos([]).count, 0)
        XCTAssertEqual(LoadedImagePolicy.loadedPhotos([nil, nil]).count, 0)
        XCTAssertEqual(HLCustomCameraViewController.loadedCapturePhotos([nil]).count, 0)

        let first = UIImage()
        let third = UIImage()
        let loaded = LoadedImagePolicy.loadedPhotos([first, nil, third, nil])
        XCTAssertEqual(loaded.count, 2)
        XCTAssertTrue(loaded[0] === first)
        XCTAssertTrue(loaded[1] === third)

        let viaCamera = HLCustomCameraViewController.loadedCapturePhotos([nil, first, nil, third])
        XCTAssertEqual(viaCamera.count, 2)
        XCTAssertTrue(viaCamera[0] === first)
        XCTAssertTrue(viaCamera[1] === third)
    }

    /// Product detail paging truncated `offset / width`. A zero-width frame
    /// must not convert Inf to Int.
    func testGalleryPageIndexTruncatesAndSkipsZeroWidth() {
        XCTAssertEqual(
            ScrollPagePolicy.truncatedPageIndex(offset: 100, pageWidth: 0),
            0
        )
        XCTAssertEqual(
            ScrollPagePolicy.truncatedPageIndex(offset: 100, pageWidth: -320),
            0
        )
        XCTAssertEqual(
            ScrollPagePolicy.truncatedPageIndex(offset: CGFloat.nan, pageWidth: 320),
            0
        )
        XCTAssertEqual(
            HLProductDetailViewController.galleryPageIndex(offset: 160, pageWidth: 320),
            0
        )
        XCTAssertEqual(
            HLProductDetailViewController.galleryPageIndex(offset: 319, pageWidth: 320),
            0
        )
        XCTAssertEqual(
            ScrollPagePolicy.truncatedPageIndex(offset: 320, pageWidth: 320),
            1
        )
        XCTAssertEqual(
            HLProductDetailViewController.galleryPageIndex(offset: 480, pageWidth: 320),
            1
        )
        XCTAssertEqual(
            ScrollPagePolicy.truncatedPageIndex(offset: 640, pageWidth: 320),
            2
        )
    }

    /// Product modal and intro paging used `Int(round(offset / width))`.
    /// Half-pages round away from zero; missing layout still returns page 0.
    func testGalleryPageIndexRoundsAndSkipsZeroWidth() {
        XCTAssertEqual(
            ScrollPagePolicy.roundedPageIndex(offset: 100, pageWidth: 0),
            0
        )
        XCTAssertEqual(
            HLProductModalViewController.galleryPageIndex(offset: 0, pageWidth: 0),
            0
        )
        XCTAssertEqual(
            HLIntroViewController.introPageIndex(offset: 50, pageWidth: 0),
            0
        )
        XCTAssertEqual(
            HLProductModalViewController.galleryPageIndex(offset: 160, pageWidth: 320),
            1
        )
        XCTAssertEqual(
            HLIntroViewController.introPageIndex(offset: 159, pageWidth: 320),
            0
        )
        XCTAssertEqual(
            ScrollPagePolicy.roundedPageIndex(offset: 320, pageWidth: 320),
            1
        )
        XCTAssertEqual(
            HLProductModalViewController.galleryPageIndex(offset: 480, pageWidth: 320),
            2
        )
        XCTAssertEqual(
            HLIntroViewController.introPageIndex(offset: 640, pageWidth: 320),
            2
        )
    }

    // MARK: - Beyond #157: inventory reverse index, trade-room pager, listing IUOs

    /// Inventory listed newest-first as `count - row - 1`, then clamped empty
    /// arrays to 0. A reload that empties the list must skip instead of crashing.
    func testInventoryReverseIndexSkipsEmptyAndOutOfRangeRows() {
        XCTAssertNil(InventoryRowPolicy.reversedIndex(row: 0, count: 0))
        XCTAssertNil(InventoryRowPolicy.reversedIndex(row: -1, count: 3))
        XCTAssertNil(InventoryRowPolicy.reversedIndex(row: 3, count: 3))
        XCTAssertNil(HLMyProductsViewController.reversedProductIndex(row: 0, count: 0))
        XCTAssertNil(HLMyProductsViewController.product(atRow: 0, in: []))
        XCTAssertNil(HLMyProductsViewController.product(at: 0, in: []))

        XCTAssertEqual(InventoryRowPolicy.reversedIndex(row: 0, count: 1), 0)
        XCTAssertEqual(HLMyProductsViewController.reversedProductIndex(row: 0, count: 3), 2)
        XCTAssertEqual(InventoryRowPolicy.reversedIndex(row: 1, count: 3), 1)
        XCTAssertEqual(HLMyProductsViewController.reversedProductIndex(row: 2, count: 3), 0)

        let oldest = HulaProduct(id: "old", name: "Old", image: "")
        let newest = HulaProduct(id: "new", name: "New", image: "")
        let products = [oldest, newest]
        XCTAssertTrue(HLMyProductsViewController.product(atRow: 0, in: products) === newest)
        XCTAssertTrue(InventoryRowPolicy.product(atRow: 1, in: products) === oldest)
        XCTAssertNil(InventoryRowPolicy.product(atRow: 2, in: products))
        XCTAssertTrue(HLMyProductsViewController.product(at: 0, in: products) === oldest)
        XCTAssertNil(HLMyProductsViewController.product(at: -1, in: products))
    }

    /// `goTo(page:)` only checked `page < count`. Negative pages and replacing
    /// `orderedViewControllers[1]` on a short stack must no-op.
    func testTradeRoomPageIndexRejectsNegativeAndMissingSlots() {
        XCTAssertNil(TradeRoomPagePolicy.pageIndex(-1, count: 2))
        XCTAssertNil(TradeRoomPagePolicy.pageIndex(0, count: 0))
        XCTAssertNil(HLSwappPageViewController.pageIndex(2, count: 2))
        XCTAssertEqual(TradeRoomPagePolicy.pageIndex(0, count: 2), 0)
        XCTAssertEqual(HLSwappPageViewController.pageIndex(1, count: 2), 1)
        XCTAssertEqual(TradeRoomPagePolicy.tradeRoomPage, 1)

        let lobby = UIViewController()
        let barter = UIViewController()
        let past = UIViewController()
        let original = [lobby, barter]
        let updated = HLSwappPageViewController.replacingControllers(original, at: 1, with: past)
        XCTAssertTrue(updated[0] === lobby)
        XCTAssertTrue(updated[1] === past)
        XCTAssertEqual(updated.count, 2)

        let skipped = TradeRoomPagePolicy.replacing(original, at: -1, with: past)
        XCTAssertTrue(skipped[0] === lobby)
        XCTAssertTrue(skipped[1] === barter)
        XCTAssertEqual(TradeRoomPagePolicy.replacing([], at: 0, with: past).count, 0)
        XCTAssertEqual(
            HLSwappPageViewController.replacingControllers([lobby], at: 1, with: past).count,
            1
        )
    }

    /// Home / search / inventory compared IUO `trading_count` and force-converted
    /// `productOwner`. Missing values must hide the badge and skip avatar lookup.
    func testProductListingPolicyTreatsNilOwnerAndCountAsEmpty() {
        XCTAssertFalse(ProductListingPolicy.showsMultipleTrades(nil))
        XCTAssertFalse(HLHomeViewController.showsMultipleTrades(0))
        XCTAssertFalse(HLSearchResultViewController.showsMultipleTrades(1))
        XCTAssertTrue(HLMyProductsViewController.showsMultipleTrades(2))
        XCTAssertTrue(ProductListingPolicy.showsMultipleTrades(9))

        XCTAssertEqual(ProductListingPolicy.ownerId(nil), "")
        XCTAssertEqual(HLHomeViewController.listingOwnerId(nil), "")
        XCTAssertEqual(HLSearchResultViewController.listingOwnerId("owner-1"), "owner-1")
        XCTAssertEqual(ProductListingPolicy.imageURL(nil), "")
        XCTAssertEqual(HLMyProductsViewController.listingImageURL(nil), "")
        XCTAssertEqual(HLHomeViewController.listingImageURL("https://cdn.example/p.jpg"), "https://cdn.example/p.jpg")

        let product = HulaProduct()
        product.trading_count = nil
        product.productOwner = nil
        product.productImage = nil
        XCTAssertFalse(HLHomeViewController.showsMultipleTrades(product.trading_count))
        XCTAssertEqual(HLSearchResultViewController.listingOwnerId(product.productOwner), "")
        XCTAssertEqual(HLMyProductsViewController.listingImageURL(product.productImage), "")
    }

    /// Multipart `appendString` used `data!`. Form chunks must encode as UTF-8
    /// without unwrapping a failed conversion.
    func testUTF8DataPolicyEncodesMultipartChunks() {
        let encoded = UTF8DataPolicy.data(from: "hi&there=ok+1")
        XCTAssertNotNil(encoded)
        if let encoded = encoded, let text = String(data: encoded, encoding: String.Encoding.utf8) {
            XCTAssertEqual(text, "hi&there=ok+1")
        }
        let empty = HLDataManager.utf8Data(from: "")
        XCTAssertNotNil(empty)
        if let empty = empty {
            XCTAssertEqual(empty.count, 0)
        }
        let body = NSMutableData()
        body.appendString("name=bike")
        if let text = String(data: body as Data, encoding: String.Encoding.utf8) {
            XCTAssertEqual(text, "name=bike")
        }
        let chunk = "name=bike&x=1"
        XCTAssertEqual(
            UTF8DataPolicy.data(from: chunk)?.count,
            chunk.data(using: String.Encoding.utf8, allowLossyConversion: false)?.count
        )
    }

    // MARK: - Beyond #158: listing index, GPS IUO, session plist identity

    /// Home Near You and search used `productArray[indexPath.row]` /
    /// `filteredList[indexPath.row]` after a reload could shrink the list.
    func testListingIndexPolicySkipsEmptyAndOutOfRangeRows() {
        XCTAssertNil(ListingIndexPolicy.product(at: 0, in: []))
        XCTAssertNil(HLHomeViewController.product(at: -1, in: [HulaProduct()]))
        XCTAssertNil(HLSearchResultViewController.product(at: 1, in: [HulaProduct()]))
        XCTAssertNil(ListingIndexPolicy.product(at: 2, in: [HulaProduct()]))

        let first = HulaProduct(id: "a", name: "A", image: "")
        let second = HulaProduct(id: "b", name: "B", image: "")
        let products = [first, second]
        XCTAssertTrue(ListingIndexPolicy.product(at: 0, in: products) === first)
        XCTAssertTrue(HLHomeViewController.product(at: 1, in: products) === second)
        XCTAssertTrue(HLSearchResultViewController.product(at: 0, in: products) === first)
        XCTAssertNil(HLHomeViewController.product(at: 2, in: products))
    }

    /// Search filters used `object(forKey: productOwner)` with an IUO owner.
    /// A nil key must not crash; missing owners skip reputation lookup.
    func testListingSellerLookupSkipsNilUsersAndMissingOwners() {
        XCTAssertNil(ProductListingPolicy.seller(in: nil, ownerId: "u1"))
        let users: NSDictionary = ["u1": ["nick": "Ann"] as NSDictionary]
        XCTAssertNil(HLSearchResultViewController.seller(in: users, ownerId: nil))
        XCTAssertNil(ProductListingPolicy.seller(in: users, ownerId: "missing"))
        XCTAssertEqual(
            ProductListingPolicy.seller(in: users, ownerId: "u1")?.object(forKey: "nick") as? String,
            "Ann"
        )
        XCTAssertEqual(
            HLSearchResultViewController.seller(in: users, ownerId: "u1")?.object(forKey: "nick") as? String,
            "Ann"
        )
    }

    /// Home Near You, profile PUT, inventory update, and session plist used
    /// `location.coordinate` on a `CLLocation!`. Nil/zero GPS must not crash.
    func testUserCoordinatePolicySkipsNilAndZeroFixes() {
        XCTAssertNil(UserCoordinatePolicy.coordinates(nil))
        XCTAssertNil(HLHomeViewController.viewerCoordinates(nil))
        XCTAssertNil(HulaUser.usableCoordinates(nil))
        XCTAssertNil(UserCoordinatePolicy.usableCoordinates(CLLocation(latitude: 0, longitude: 0)))
        XCTAssertNil(HulaUser.usableCoordinates(CLLocation(latitude: 0, longitude: 1)))
        XCTAssertNil(UserCoordinatePolicy.usableCoordinates(CLLocation(latitude: 1, longitude: 0)))

        let nyc = CLLocation(latitude: 40.7, longitude: -74.0)
        let coords = HLHomeViewController.viewerCoordinates(nyc)
        XCTAssertEqual(coords?.latitude ?? 0, 40.7, accuracy: 0.0001)
        XCTAssertEqual(coords?.longitude ?? 0, -74.0, accuracy: 0.0001)
        let usable = HulaUser.usableCoordinates(nyc)
        XCTAssertEqual(usable?.latitude ?? 0, 40.7, accuracy: 0.0001)
        XCTAssertEqual(usable?.longitude ?? 0, -74.0, accuracy: 0.0001)

        let zeroPlist = CommonUtils.location(fromJSON: HLDataManager.plistCoordinates(nil) as NSArray)
        XCTAssertEqual(zeroPlist?.coordinate.latitude ?? 99, 0, accuracy: 0.0001)
        XCTAssertEqual(zeroPlist?.coordinate.longitude ?? 99, 0, accuracy: 0.0001)

        let form = HLMyProductsViewController.formCoordinates(nil)
        XCTAssertEqual(form.latitude, 0, accuracy: 0.0001)
        XCTAssertEqual(form.longitude, 0, accuracy: 0.0001)

        let nycPlist = CommonUtils.location(
            fromJSON: UserCoordinatePolicy.plistCoordinates(nyc) as NSArray
        )
        XCTAssertEqual(nycPlist?.coordinate.latitude ?? 0, 40.7, accuracy: 0.0001)
        XCTAssertEqual(nycPlist?.coordinate.longitude ?? 0, -74.0, accuracy: 0.0001)
    }

    /// UserData.plist `setObject` used IUO strings and `location.coordinate`.
    /// Nil identity after a partial restore must persist empty strings and 0,0.
    func testSessionWritePolicyCoalescesNilIdentityFields() {
        let user = HulaUser()
        user.token = nil
        user.userId = nil
        user.userNick = nil
        user.userName = nil
        user.userEmail = nil
        user.userLocationName = nil
        user.userPhotoURL = nil
        user.userBio = nil
        user.location = nil
        user.maxTrades = 4
        user.numProducts = 2

        XCTAssertEqual(SessionWritePolicy.stringValue(nil), "")
        XCTAssertEqual(HLDataManager.sessionStringValue(nil), "")
        XCTAssertEqual(HulaUser.sessionStringValue("kept"), "kept")

        let fields = HLDataManager.sessionIdentityDictionary(from: user)
        XCTAssertEqual(fields.object(forKey: "token") as? String, "")
        XCTAssertEqual(fields.object(forKey: "userId") as? String, "")
        XCTAssertEqual(fields.object(forKey: "userNick") as? String, "")
        XCTAssertEqual(fields.object(forKey: "userName") as? String, "")
        XCTAssertEqual(fields.object(forKey: "userEmail") as? String, "")
        XCTAssertEqual(fields.object(forKey: "userLocationName") as? String, "")
        XCTAssertEqual(fields.object(forKey: "userPhotoURL") as? String, "")
        XCTAssertEqual(fields.object(forKey: "userBio") as? String, "")
        XCTAssertEqual(CommonUtils.intFromJSON(fields.object(forKey: "max_trades")), 4)
        XCTAssertEqual(CommonUtils.intFromJSON(fields.object(forKey: "numProducts")), 2)
        let loc = CommonUtils.location(fromJSON: fields.object(forKey: "userLocation"))
        XCTAssertEqual(loc?.coordinate.latitude ?? 99, 0, accuracy: 0.0001)
        XCTAssertEqual(loc?.coordinate.longitude ?? 99, 0, accuracy: 0.0001)

        let body = user.getPostString()
        XCTAssertTrue(body.contains("email="), body)
        XCTAssertFalse(body.contains("&lat="), "Nil GPS must omit lat; got \(body)")
        XCTAssertFalse(body.contains("&lng="), "Nil GPS must omit lng; got \(body)")
        XCTAssertFalse(body.contains("&image="), "Nil photo must omit image; got \(body)")
    }

    /// Usable GPS still encodes lat/lng on the profile PUT.
    func testUserPostStringIncludesUsableCoordinates() {
        let user = HulaUser()
        user.userEmail = "a@b.com"
        user.userName = "Ann"
        user.userBio = ""
        user.userNick = "ann"
        user.userPhotoURL = ""
        user.twToken = ""
        user.liToken = ""
        user.fbToken = ""
        user.deviceId = ""
        user.zip = ""
        user.userLocationName = "NYC"
        user.location = CLLocation(latitude: 40.7, longitude: -74.0)

        let body = user.getPostString()
        XCTAssertTrue(body.contains("&lat="), body)
        XCTAssertTrue(body.contains("&lng="), body)
        XCTAssertTrue(body.contains("location_name=NYC"), body)
        XCTAssertFalse(body.contains("&image="), body)
    }

    // MARK: - Beyond #159: IUO identity string length / login / HTTP token

    /// Login, HTTP, inventory, and profile used IUO `.count` / `==`.
    /// Nil must count as empty instead of crashing a partial session restore.
    func testUserIdentityPolicyTreatsNilAsEmpty() {
        XCTAssertEqual(UserIdentityPolicy.characterCount(nil), 0)
        XCTAssertEqual(UserIdentityPolicy.characterCount(""), 0)
        XCTAssertEqual(UserIdentityPolicy.characterCount("ab"), 2)
        XCTAssertFalse(UserIdentityPolicy.hasNonEmptyValue(nil))
        XCTAssertFalse(UserIdentityPolicy.hasUserId(nil))
        XCTAssertFalse(HulaUser.hasUserId(""))
        XCTAssertTrue(HLMyProductsViewController.hasUserId("u1"))
        XCTAssertTrue(HLBarterScreenViewController.hasUserId("u1"))
        XCTAssertTrue(HLPastTradeViewController.hasUserId("u1"))
        XCTAssertTrue(HLProductDetailViewController.hasUserId("u1"))
        XCTAssertTrue(HLSellerInfoViewController.hasUserId("u1"))
        XCTAssertTrue(HLDataManager.hasUserId("u1"))
    }

    /// `isUserLoggedIn` required both IUO userId and token `.count > 0`.
    func testUserIdentityPolicyLoginRequiresBothNonEmptyFields() {
        XCTAssertFalse(UserIdentityPolicy.isLoggedIn(userId: nil, token: nil))
        XCTAssertFalse(HulaUser.isLoggedIn(userId: nil, token: "token"))
        XCTAssertFalse(UserIdentityPolicy.isLoggedIn(userId: "u1", token: nil))
        XCTAssertFalse(HulaUser.isLoggedIn(userId: "", token: "token"))
        XCTAssertFalse(UserIdentityPolicy.isLoggedIn(userId: "u1", token: ""))
        XCTAssertTrue(HulaUser.isLoggedIn(userId: "u1", token: "t"))

        let user = HulaUser()
        user.userId = nil
        user.token = nil
        XCTAssertFalse(user.isUserLoggedIn())
        user.userId = "u1"
        user.token = nil
        XCTAssertFalse(user.isUserLoggedIn())
        user.token = "t"
        XCTAssertTrue(user.isUserLoggedIn())
    }

    /// HTTP and identification used `token.count > 10`. Tab login uses `>= 10`.
    /// A 10-char token must stay on identification and skip the auth header.
    func testAccessTokenGateIsStrictlyLongerThanTen() {
        let nine = String(repeating: Character("a"), count: 9)
        let ten = String(repeating: Character("a"), count: 10)
        let eleven = String(repeating: Character("a"), count: 11)

        XCTAssertFalse(UserIdentityPolicy.hasAccessToken(nil))
        XCTAssertFalse(UserIdentityPolicy.hasAccessToken(""))
        XCTAssertFalse(UserIdentityPolicy.hasAccessToken(nine))
        XCTAssertFalse(UserIdentityPolicy.hasAccessToken(ten))
        XCTAssertTrue(UserIdentityPolicy.hasAccessToken(eleven))

        XCTAssertFalse(TabLoginPolicy.isLoggedIn(token: nine))
        XCTAssertTrue(TabLoginPolicy.isLoggedIn(token: ten))
        XCTAssertTrue(TabLoginPolicy.isLoggedIn(token: eleven))

        XCTAssertNil(UserIdentityPolicy.accessTokenHeaderValue(nil))
        XCTAssertNil(HLDataManager.accessTokenHeaderValue(ten))
        XCTAssertEqual(HLDataManager.accessTokenHeaderValue(eleven), eleven)

        XCTAssertFalse(HLIdentificationViewController.shouldSkipIdentification(token: nil))
        XCTAssertFalse(HLIdentificationViewController.shouldSkipIdentification(token: ten))
        XCTAssertTrue(HLIdentificationViewController.shouldSkipIdentification(token: eleven))
    }

    /// Settings/seller used `.count>1`. One-character fields stay placeholders.
    func testUserIdentityDisplayAndSocialGates() {
        XCTAssertFalse(UserIdentityPolicy.hasDisplayValue(nil))
        XCTAssertFalse(HLSettingViewController.hasDisplayValue(""))
        XCTAssertFalse(HLSellerInfoViewController.hasDisplayValue("A"))
        XCTAssertFalse(HLSellerHorizontalViewController.hasDisplayValue("B"))
        XCTAssertTrue(HulaUser.hasDisplayValue("AB"))
        XCTAssertTrue(HLSettingViewController.hasDisplayValue("Ada"))

        XCTAssertTrue(UserIdentityPolicy.isSocialTokenMissing(nil))
        XCTAssertTrue(HLProfileViewController.isSocialTokenMissing(""))
        XCTAssertFalse(HulaUser.isSocialTokenMissing("tok"))

        XCTAssertFalse(UserIdentityPolicy.isEmailVerified(nil))
        XCTAssertFalse(HLProfileViewController.isEmailVerified(""))
        XCTAssertFalse(HLSellerInfoViewController.isEmailVerified("pending"))
        XCTAssertTrue(HulaUser.isEmailVerified("verified"))
        XCTAssertTrue(HLSellerHorizontalViewController.isEmailVerified("verified"))
    }

    /// Complete-profile compared IUO fields to `""`. Nil must be incomplete.
    func testIncompleteProfileTreatsNilFieldsAsIncomplete() {
        XCTAssertTrue(UserIdentityPolicy.isIncompleteProfile(
            name: nil,
            nick: "ada",
            bio: "bio",
            photoURL: "https://hula.trading/a.jpg"
        ))
        XCTAssertTrue(HulaUser.isIncompleteProfile(
            name: "Ada",
            nick: nil,
            bio: "bio",
            photoURL: "https://hula.trading/a.jpg"
        ))
        XCTAssertTrue(UserIdentityPolicy.isIncompleteProfile(
            name: "Ada",
            nick: "ada",
            bio: nil,
            photoURL: "https://hula.trading/a.jpg"
        ))
        XCTAssertTrue(HulaUser.isIncompleteProfile(
            name: "Ada",
            nick: "ada",
            bio: "bio",
            photoURL: nil
        ))
        XCTAssertFalse(UserIdentityPolicy.isIncompleteProfile(
            name: "Ada",
            nick: "ada",
            bio: "bio",
            photoURL: "https://hula.trading/a.jpg"
        ))

        let user = HulaUser()
        user.userName = nil
        user.userNick = "ada"
        user.userBio = "bio"
        user.userPhotoURL = "https://hula.trading/a.jpg"
        XCTAssertTrue(user.isIncompleteProfile())
    }

    // MARK: - Beyond #160: IUO product/trade form fields and seller rows

    /// Product/trade PUT used `formEncodedValue` on IUO strings and `.joined`
    /// on a nil photo array. Nil must encode as empty instead of crashing save.
    func testFormFieldPolicyEncodesNilAsEmpty() {
        XCTAssertEqual(FormFieldPolicy.encoded(nil), "")
        XCTAssertEqual(FormFieldPolicy.encoded(""), "")
        XCTAssertEqual(FormFieldPolicy.joined(nil), "")
        XCTAssertEqual(FormFieldPolicy.csv(nil), "")
        XCTAssertEqual(FormFieldPolicy.csv(["p1", "p2"]), "p1,p2")
        XCTAssertEqual(FormFieldPolicy.joined(["a&b"]), "a%26b")
        XCTAssertEqual(ProductIdentityPolicy.photoLinksCSV(nil), "")
        XCTAssertEqual(ProductIdentityPolicy.photoLinksCSV(["a.jpg", "b.jpg"]), "a.jpg,b.jpg")
    }

    /// Listing edit PUT crashed on nil IUO title/owner/photos after a partial populate.
    func testProductPostStringSurvivesNilIUOFields() {
        let product = HulaProduct()
        product.productName = nil
        product.productDescription = nil
        product.productCondition = nil
        product.productCategory = nil
        product.productCategoryId = nil
        product.productImage = nil
        product.productOwner = nil
        product.arrProductPhotoLink = nil
        product.productLocation = nil

        let body = product.getPostString()
        XCTAssertTrue(body.contains("title="), body)
        XCTAssertTrue(body.contains("&owner_id="), body)
        XCTAssertTrue(body.contains("&images="), body)
        XCTAssertFalse(body.contains("&lat="), "Nil GPS must omit lat; got \(body)")
        XCTAssertFalse(body.contains("&lng="), "Nil GPS must omit lng; got \(body)")

        let inventory = HLMyProductsViewController.productFormPostString(
            for: product,
            latitude: 0,
            longitude: 0
        )
        XCTAssertTrue(inventory.contains("title="), inventory)
        XCTAssertTrue(inventory.contains("&images="), inventory)
    }

    /// Trade PUT crashed on nil IUO product_id/status and tradeId.count.
    func testTradePostStringSurvivesNilIUOFields() {
        XCTAssertFalse(ProductIdentityPolicy.hasIdentifier(nil))
        XCTAssertFalse(HulaTrade.hasTradeId(nil))
        XCTAssertFalse(HulaTrade.hasTradeId(""))
        XCTAssertTrue(HulaTrade.hasTradeId("t1"))
        XCTAssertFalse(HulaProduct.hasProductId(nil))
        XCTAssertTrue(HulaProduct.hasProductId("p1"))

        let trade = HulaTrade()
        trade.tradeId = nil
        trade.product_id = nil
        trade.owner_id = nil
        trade.other_id = nil
        trade.next_bid = nil
        trade.status = nil
        trade.turn_user_id = nil

        XCTAssertFalse(HulaTrade.hasTradeId(trade.tradeId))
        let body = trade.get_post_string()
        XCTAssertTrue(body.contains("product_id="), body)
        XCTAssertTrue(body.contains("&status="), body)
        XCTAssertTrue(body.contains("&owner_products="), body)
        XCTAssertTrue(body.contains("&other_products="), body)
    }

    /// Camera slot upload used IUO `arrProductPhotoLink.count` / `productImage.isEmpty`.
    func testApplyUploadedImageSurvivesNilPhotoArray() {
        let product = HulaProduct()
        product.arrProductPhotoLink = nil
        product.productImage = nil
        product.applyUploadedImage(path: "c.jpg", pos: 3)
        XCTAssertEqual(product.arrProductPhotoLink, ["", "", "c.jpg"])
        XCTAssertTrue(ProductIdentityPolicy.featuredImageIsEmpty(product.productImage))

        product.applyUploadedImage(path: "a.jpg", pos: 1)
        XCTAssertEqual(product.arrProductPhotoLink, ["a.jpg", "", "c.jpg"])
        XCTAssertEqual(product.productImage, "a.jpg")

        let stale = HulaProduct()
        stale.arrProductPhotoLink = nil
        stale.productImage = "old.jpg"
        stale.syncFeaturedImageFromPhotos()
        XCTAssertEqual(stale.productImage, "")
    }

    /// Seller inventory and feedback history used unbounded `array[indexPath.row]`.
    func testDictionaryRowPolicyBoundsAndSoftCast() {
        let rows: NSArray = [
            ["_id": "p1", "title": "Bike"],
            "broken",
            NSNull()
        ]
        XCTAssertEqual(
            DictionaryRowPolicy.dictionary(at: 0, in: rows)?["_id"] as? String,
            "p1"
        )
        XCTAssertEqual(
            HLSellerInfoViewController.productDictionary(at: 0, in: rows)?["title"] as? String,
            "Bike"
        )
        XCTAssertNil(HLSellerInfoViewController.productDictionary(at: 1, in: rows))
        XCTAssertNil(HLFeedbackHistoryViewController.feedbackDictionary(at: 2, in: rows))
        XCTAssertNil(HLFeedbackHistoryViewController.feedbackDictionary(at: -1, in: rows))
        XCTAssertNil(HLProductDetailViewController.sellerProductDictionary(at: 99, in: rows))
        XCTAssertNil(DictionaryRowPolicy.dictionary(at: 0, in: nil))
    }

    /// Product detail treated nil IUO status as not traded; seller tap must stay open.
    func testShouldOpenSellerProductTreatsNilStatusAsAvailable() {
        XCTAssertFalse(HulaProduct.isTraded(nil))
        XCTAssertFalse(HulaProduct.isDeleted(nil))
        XCTAssertTrue(HulaProduct.isTraded("traded"))
        XCTAssertTrue(HulaProduct.isDeleted("deleted"))

        let unset = HulaProduct()
        unset.productStatus = nil
        XCTAssertTrue(HLProductDetailViewController.shouldOpenSellerProduct(unset))
    }

    /// Accept/live_barter id lists used IUO `!= "xmoney"` / `!= "deleted"` then
    /// appended productId. Nil must not crash; cash chips and deleted stay out.
    func testLivePublishIdsSkipCashChipDeletedAndNilSafeIds() {
        XCTAssertTrue(ProductIdentityPolicy.isCashChip("xmoney"))
        XCTAssertFalse(ProductIdentityPolicy.isCashChip(nil))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertFalse(ProductIdentityPolicy.identifiersMatch(nil, "a"))

        let cash = HulaProduct()
        cash.productId = "xmoney"
        let deleted = HulaProduct()
        deleted.productId = "gone"
        deleted.productStatus = "deleted"
        let nilId = HulaProduct()
        nilId.productId = nil
        nilId.productStatus = nil
        let keep = HulaProduct()
        keep.productId = "keep-1"

        XCTAssertEqual(
            HLBarterScreenViewController.livePublishIds(from: [cash, deleted, nilId, keep]),
            ["", "keep-1"]
        )
        let vc = HLBarterScreenViewController()
        XCTAssertEqual(vc.generateProductArray(from: [cash, keep]), ["keep-1"])
    }

    /// Inventory lookup compared IUO productId after a partial create.
    func testIndexOfProductMatchesNilSafeIdentifiers() {
        let missing = HulaProduct()
        missing.productId = nil
        let listed = HulaProduct(id: "a", name: "A", image: "")
        XCTAssertNil(HLMyProductsViewController.indexOfProduct(withId: nil, in: [listed, missing]))
        XCTAssertNil(HLMyProductsViewController.indexOfProduct(withId: "a", in: [missing]))
        XCTAssertEqual(HLMyProductsViewController.indexOfProduct(withId: "a", in: [missing, listed]), 1)
        XCTAssertFalse(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: nil,
            imagesToUpload: 1,
            imagesAlreadyUploaded: 1
        ))
    }

    // MARK: - Beyond #161: IUO photo gallery slots and capture album count

    /// Edit-product and the barter modal used IUO `arrProductPhotoLink.count`.
    /// Nil must be an empty gallery instead of crashing picture count / paging.
    func testPhotoGalleryPolicyTreatsNilLinksAsEmpty() {
        XCTAssertEqual(PhotoGalleryPolicy.count(nil), 0)
        XCTAssertEqual(PhotoGalleryPolicy.links(nil).count, 0)
        XCTAssertEqual(PhotoGalleryPolicy.pictureCountText(nil), "0")
        XCTAssertNil(PhotoGalleryPolicy.url(at: 0, in: nil))
        XCTAssertNil(PhotoGalleryPolicy.nonEmptyURL(at: 0, in: nil))
        XCTAssertNil(PhotoGalleryPolicy.nonEmptyURL(at: 0, in: [""]))
        XCTAssertNil(PhotoGalleryPolicy.nonEmptyURL(at: 1, in: ["a.jpg"]))
        XCTAssertEqual(
            PhotoGalleryPolicy.nonEmptyURL(at: 1, in: ["a.jpg", "b.jpg"]),
            "b.jpg"
        )

        let product = HulaProduct()
        product.arrProductPhotoLink = nil
        XCTAssertEqual(HLEditProductMainViewController.pictureCountText(product.arrProductPhotoLink), "0")
        XCTAssertNil(HLEditProductMainViewController.photoURL(at: 0, in: product.arrProductPhotoLink))
        XCTAssertEqual(HLProductModalViewController.galleryPhotoLinks(product.arrProductPhotoLink).count, 0)
        XCTAssertNil(HLProductModalViewController.galleryPhotoURL(at: 0, in: product.arrProductPhotoLink))
        XCTAssertEqual(HLProductDetailViewController.galleryPhotoLinks(nil).count, 0)
        XCTAssertNil(HLProductDetailViewController.galleryPhotoURL(at: 0, in: ["", "ok.jpg"]))
        XCTAssertEqual(
            HLProductDetailViewController.galleryPhotoURL(at: 1, in: ["", "ok.jpg"]),
            "ok.jpg"
        )
    }

    /// The 4th editor slot is the add-camera chip until four photos exist.
    func testLastEditorSlotOpensCameraWhenGalleryIsShort() {
        XCTAssertTrue(PhotoGalleryPolicy.shouldOpenCameraForLastSlot(slotIndex: 3, linkCount: 0))
        XCTAssertTrue(HLEditProductMainViewController.shouldOpenCameraForLastSlot(slotIndex: 3, linkCount: 3))
        XCTAssertFalse(PhotoGalleryPolicy.shouldOpenCameraForLastSlot(slotIndex: 3, linkCount: 4))
        XCTAssertFalse(PhotoGalleryPolicy.shouldOpenCameraForLastSlot(slotIndex: 2, linkCount: 0))
        XCTAssertTrue(
            HLEditProductMainViewController.shouldOpenCameraForLastSlot(
                slotIndex: 3,
                linkCount: PhotoGalleryPolicy.count(nil)
            )
        )
    }

    /// Set-as-featured / delete used IUO photo arrays. Nil must no-op.
    func testFeaturedPhotoPolicySurvivesNilPhotoArrays() {
        XCTAssertNil(FeaturedPhotoPolicy.swappedLinks(nil, promoting: 1))
        XCTAssertNil(HLEditProductMainViewController.swappedFeaturedLinks(nil, promoting: 1))
        XCTAssertNil(FeaturedPhotoPolicy.removingLink(nil, at: 0))
        XCTAssertFalse(FeaturedPhotoPolicy.promoteObject(in: nil, at: 1))
        XCTAssertFalse(FeaturedPhotoPolicy.removeObject(in: nil, at: 0))

        let product = HulaProduct()
        product.arrProductPhotoLink = nil
        product.arrProductPhotos = nil
        XCTAssertNil(FeaturedPhotoPolicy.swappedLinks(product.arrProductPhotoLink, promoting: 1))
        XCTAssertFalse(FeaturedPhotoPolicy.removeObject(in: product.arrProductPhotos, at: 0))
        XCTAssertNil(FeaturedPhotoPolicy.removingLink(product.arrProductPhotoLink, at: 0))
    }

    /// Create-flow / camera / inventory used IUO `arrProductPhotos.count`.
    func testLocalPhotoAlbumPolicyTreatsNilAlbumAsEmpty() {
        XCTAssertEqual(LocalPhotoAlbumPolicy.count(nil), 0)
        XCTAssertFalse(LocalPhotoAlbumPolicy.hasPhotos(nil))
        XCTAssertNil(LocalPhotoAlbumPolicy.image(at: 0, in: nil))
        XCTAssertEqual(HLPostProductViewController.localPhotoCount(nil), 0)
        XCTAssertNil(HLPostProductViewController.localPhoto(at: 0, in: nil))
        XCTAssertEqual(HLCustomCameraViewController.localPhotoCount(nil), 0)
        XCTAssertNil(HLMyProductsViewController.localPhoto(at: 0, in: nil))

        let product = HulaProduct()
        product.arrProductPhotos = nil
        XCTAssertEqual(HLPostProductViewController.localPhotoCount(product.arrProductPhotos), 0)
        XCTAssertNil(HLCustomCameraViewController.localPhoto(at: 0, in: product.arrProductPhotos))

        let photos = NSMutableArray()
        photos.add(UIImage())
        photos.add(NSNull())
        XCTAssertEqual(LocalPhotoAlbumPolicy.count(photos), 2)
        XCTAssertTrue(LocalPhotoAlbumPolicy.hasPhotos(photos))
        XCTAssertNotNil(LocalPhotoAlbumPolicy.image(at: 0, in: photos))
        XCTAssertNil(LocalPhotoAlbumPolicy.image(at: 1, in: photos))
        XCTAssertNil(LocalPhotoAlbumPolicy.image(at: 2, in: photos))
        let onlyNull = NSMutableArray()
        onlyNull.add(NSNull())
        XCTAssertNil(HLPostProductViewController.localPhoto(at: 0, in: onlyNull))
    }

    // MARK: - Beyond #162: IUO session lists, inventory thumbs, Close Deal bids

    /// Home/post/edit category tables used IUO `arrCategories.count`.
    /// Nil must be zero rows instead of crashing before categories load.
    func testSessionListPolicyTreatsNilCategoryArrayAsEmpty() {
        XCTAssertEqual(SessionListPolicy.count(nil as NSArray?), 0)
        XCTAssertTrue(SessionListPolicy.isEmpty(nil as NSArray?))
        XCTAssertFalse(SessionListPolicy.hasItems(nil as NSArray?))
        XCTAssertEqual(HLHomeViewController.categoryCount(nil), 0)

        let categories: NSArray = [
            ["name": "SERVICES", "icon": "icon_cat_service"],
            ["name": "SPORTS", "icon": "icon_cat_sport"]
        ]
        XCTAssertEqual(SessionListPolicy.count(categories), 2)
        XCTAssertEqual(HLHomeViewController.categoryCount(categories), 2)
        XCTAssertFalse(SessionListPolicy.isEmpty(categories))
    }

    /// Notifications empty-state and row count used IUO `arrNotifications.count`.
    /// Nil must look empty and skip Accept/Decline lookup.
    func testSessionListPolicyTreatsNilNotificationsAsEmpty() {
        XCTAssertEqual(HLNotificationsViewController.notificationCount(nil), 0)
        XCTAssertTrue(HLNotificationsViewController.isNotificationsEmpty(nil))
        XCTAssertFalse(HLNotificationsViewController.hasNotifications(nil))

        let dm = HLDataManager.sharedInstance
        let previous = dm.arrNotifications
        defer { dm.arrNotifications = previous }

        dm.arrNotifications = nil
        XCTAssertNil(dm.notification(at: 0))
        XCTAssertEqual(HLNotificationsViewController.notificationCount(dm.arrNotifications), 0)

        let items = NSMutableArray()
        items.add(["_id": "n1", "status": "active", "is_read": 0])
        dm.arrNotifications = items
        XCTAssertEqual(HLNotificationsViewController.notificationCount(dm.arrNotifications), 1)
        XCTAssertEqual(dm.notification(at: 0)?["_id"] as? String, "n1")
        XCTAssertNil(dm.notification(at: 1))
    }

    /// Dashboard lobby and room-cap used IUO `arrCurrentTrades.count`.
    /// Nil must be an empty roster and never count as rooms-full by itself.
    func testSessionListPolicyTreatsNilTradeRosterAsEmpty() {
        XCTAssertEqual(SessionListPolicy.count(nil as [NSDictionary]?), 0)
        XCTAssertTrue(SessionListPolicy.isEmpty(nil as [NSDictionary]?))
        XCTAssertEqual(SessionListPolicy.trades(nil).count, 0)
        XCTAssertFalse(SessionListPolicy.roomsFull(currentCount: 0, maxTrades: 2))
        XCTAssertTrue(SessionListPolicy.roomsFull(currentCount: 2, maxTrades: 2))

        let dm = HLDataManager.sharedInstance
        let user = HulaUser.sharedInstance
        let previousCurrent = dm.arrCurrentTrades
        let previousMax = user.maxTrades
        defer {
            dm.arrCurrentTrades = previousCurrent
            user.maxTrades = previousMax
        }

        user.maxTrades = 2
        dm.arrCurrentTrades = nil
        XCTAssertFalse(dm.myRoomsFull())
        XCTAssertFalse(dm.amITradingWith("peer"))

        dm.arrCurrentTrades = [
            ["_id": "r1", "owner_id": "peer", "other_id": "me"]
        ]
        XCTAssertTrue(dm.amITradingWith("peer"))
        XCTAssertFalse(dm.myRoomsFull())
        dm.arrCurrentTrades = [
            ["_id": "r1", "owner_id": "a", "other_id": "me"],
            ["_id": "r2", "owner_id": "me", "other_id": "b"]
        ]
        XCTAssertTrue(dm.myRoomsFull())
    }

    /// Inventory blank-image thumbs read the create-flow draft album.
    /// Each row must use its own listing photos instead.
    func testInventoryListingThumbUsesListingPhotosNotDraft() {
        XCTAssertNil(InventoryListingThumbPolicy.localFallbackPhoto(listingPhotos: nil))
        XCTAssertNil(HLMyProductsViewController.localFallbackPhoto(listingPhotos: nil))

        let listingPhotos = NSMutableArray()
        listingPhotos.add(UIImage())
        let draftPhotos = NSMutableArray()
        draftPhotos.add(NSNull())

        let listingThumb = HLMyProductsViewController.localFallbackPhoto(listingPhotos: listingPhotos)
        XCTAssertNotNil(listingThumb)
        XCTAssertNil(HLMyProductsViewController.localPhoto(at: 0, in: draftPhotos))
        XCTAssertTrue(
            listingThumb === InventoryListingThumbPolicy.localFallbackPhoto(listingPhotos: listingPhotos)
        )
    }

    /// Close Deal after multiple bids required NSArray bids and a non-nil
    /// mutation flag. Missing bids or a nil flag must keep Close Deal off.
    func testTradeCloseEligibilityRequiresMultipleBidsAndUnmutatedTray() {
        XCTAssertEqual(TradeCloseEligibilityPolicy.bidCount(from: nil), 0)
        XCTAssertFalse(TradeCloseEligibilityPolicy.canClose(bidCount: 2, isMutated: nil))
        XCTAssertFalse(TradeCloseEligibilityPolicy.canClose(bidCount: 1, isMutated: false))
        XCTAssertFalse(TradeCloseEligibilityPolicy.canClose(bidCount: 2, isMutated: true))
        XCTAssertTrue(TradeCloseEligibilityPolicy.canClose(bidCount: 2, isMutated: false))

        let trade: NSDictionary = [
            "bids": [
                ["owner_diff": ["a"]],
                ["owner_diff": ["b"]]
            ]
        ]
        XCTAssertEqual(TradeCloseEligibilityPolicy.bidCount(from: trade), 2)
        XCTAssertTrue(TradeCloseEligibilityPolicy.canClose(trade: trade, isMutated: false))
        XCTAssertFalse(TradeCloseEligibilityPolicy.canClose(trade: trade, isMutated: true))

        let nsBids = NSMutableArray()
        nsBids.add(["owner_diff": ["a"]])
        nsBids.add(["owner_diff": ["b"]])
        nsBids.add(["owner_diff": ["c"]])
        let nsTrade: NSDictionary = ["bids": nsBids]
        XCTAssertEqual(TradeCloseEligibilityPolicy.bidCount(from: nsTrade), 3)

        let vc = HLSwappViewController()
        XCTAssertFalse(vc.tradeCanBeClosed(["bids": [] as [Any]]))
        XCTAssertFalse(vc.tradeCanBeClosed(trade))
    }

    /// Last-bid diffs arrived as NSDictionary; `as? [String:Any]` dropped them
    /// and left Close Deal / renegotiation UI without the latest changes.
    func testTradeLoadFromAcceptsNSDictionaryLastBid() {
        let trade = HulaTrade()
        let lastBid = NSMutableDictionary()
        lastBid.setObject(["owner-x"], forKey: "owner_diff" as NSString)
        lastBid.setObject(["other-y"], forKey: "other_diff" as NSString)
        let bids = NSMutableArray()
        bids.add(["owner_diff": ["old"], "other_diff": ["old"]])
        bids.add(lastBid)

        trade.loadFrom(dict: ["bids": bids])

        XCTAssertEqual(trade.num_bids, 2)
        XCTAssertEqual(trade.last_bid_diff, ["owner-x", "other-y"])
    }

    // MARK: - Beyond #163: IUO onboarding tutorial maps

    /// Dashboard, product modal, and barter asked `onboardingTutorials.object(forKey:)`
    /// on an IUO dictionary. Nil must still show the tip and persist a placeholder.
    func testOnboardingTutorialPolicyTreatsNilMapAsUnseen() {
        XCTAssertTrue(OnboardingTutorialPolicy.shouldShow(named: "dashboard_mix", in: nil))
        XCTAssertTrue(HLDashboardViewController.shouldShowDashboardMixTutorial(nil))
        XCTAssertTrue(HLProductModalViewController.shouldShowProductModalTutorial(nil))
        XCTAssertTrue(HLBarterScreenViewController.shouldShowBarterTutorial(nil))

        let persisted = HLDataManager.persistableOnboardingTutorials(nil)
        XCTAssertEqual(
            persisted.object(forKey: OnboardingTutorialPolicy.placeholderKey) as? String,
            OnboardingTutorialPolicy.placeholderValue
        )
        XCTAssertTrue(HLDashboardViewController.shouldShowDashboardMixTutorial(persisted))
        XCTAssertTrue(HLProductModalViewController.shouldShowProductModalTutorial(persisted))
        XCTAssertTrue(HLBarterScreenViewController.shouldShowBarterTutorial(persisted))

        let plist = NSMutableDictionary()
        plist.setObject(persisted, forKey: "onboardingTutorials" as NSCopying)
        let stored = plist.object(forKey: "onboardingTutorials") as? NSDictionary
        XCTAssertEqual(
            stored?.object(forKey: "XInitializerItem") as? String,
            "DoNotEverChangeMe"
        )
    }

    /// The historical gate was `as? String == nil`. Numbers and NSNull still
    /// show the tip. Any string, including empty, counts as already recorded.
    func testOnboardingTutorialPolicyShowsOnlyWhenValueIsNotAString() {
        let tutorials = NSMutableDictionary()
        tutorials.setObject(NSNull(), forKey: "dashboard_mix" as NSCopying)
        tutorials.setObject(1, forKey: "product_modal" as NSCopying)
        tutorials.setObject("done", forKey: "barter_any_turn" as NSCopying)
        tutorials.setObject("", forKey: "other_tip" as NSCopying)

        XCTAssertTrue(HLDashboardViewController.shouldShowDashboardMixTutorial(tutorials))
        XCTAssertTrue(HLProductModalViewController.shouldShowProductModalTutorial(tutorials))
        XCTAssertFalse(HLBarterScreenViewController.shouldShowBarterTutorial(tutorials))
        XCTAssertFalse(OnboardingTutorialPolicy.shouldShow(named: "other_tip", in: tutorials))
        XCTAssertTrue(OnboardingTutorialPolicy.shouldShow(named: "missing_tip", in: tutorials))
    }

    /// Finishing a tip `setObject`ed `"done"` on a possibly nil map. The prior
    /// dictionary must stay unchanged, and a second completion must keep the first.
    func testApplyCompletedTutorialSurvivesNilOnboardingMap() {
        let original = NSMutableDictionary()
        original.setObject("keep", forKey: "other" as NSCopying)
        let updated = OnboardingTutorialPolicy.markingComplete(named: "dashboard_mix", in: original)
        XCTAssertNil(original.object(forKey: "dashboard_mix"))
        XCTAssertEqual(updated.object(forKey: "dashboard_mix") as? String, "done")
        XCTAssertEqual(updated.object(forKey: "other") as? String, "keep")
        updated.setObject("mutated", forKey: "other" as NSCopying)
        XCTAssertEqual(original.object(forKey: "other") as? String, "keep")

        let dm = HLDataManager.sharedInstance
        let previous = dm.onboardingTutorials
        defer { dm.onboardingTutorials = previous }

        dm.onboardingTutorials = nil
        dm.applyCompletedTutorial("dashboard_mix")
        XCTAssertEqual(dm.onboardingTutorials.object(forKey: "dashboard_mix") as? String, "done")
        XCTAssertEqual(
            dm.onboardingTutorials.object(forKey: "XInitializerItem") as? String,
            "DoNotEverChangeMe"
        )
        XCTAssertFalse(HLDashboardViewController.shouldShowDashboardMixTutorial(dm.onboardingTutorials))
        XCTAssertTrue(HLBarterScreenViewController.shouldShowBarterTutorial(dm.onboardingTutorials))

        dm.applyCompletedTutorial("barter_any_turn")
        XCTAssertEqual(dm.onboardingTutorials.object(forKey: "dashboard_mix") as? String, "done")
        XCTAssertEqual(dm.onboardingTutorials.object(forKey: "barter_any_turn") as? String, "done")
        XCTAssertFalse(HLBarterScreenViewController.shouldShowBarterTutorial(dm.onboardingTutorials))
    }

    // MARK: - Beyond #164: send-offer donation gate and review status

    /// An empty product side, including Close Deal, must hit the donation gate.
    /// A full tray only confirms when the button is Close Deal.
    func testOfferSendRouteKeepsEmptyTraysOutOfCloseDeal() {
        let vc = HLSwappViewController()
        XCTAssertEqual(
            HLSwappViewController.offerSendRoute(
                ownerProductCount: 0,
                otherProductCount: 1,
                buttonTag: vc.kTagCloseDeal,
                closeDealTag: vc.kTagCloseDeal
            ),
            OfferSubmissionPolicy.needsDonationCheck
        )
        XCTAssertEqual(
            OfferSubmissionPolicy.sendOfferRoute(
                ownerProductCount: 2,
                otherProductCount: 0,
                buttonTag: vc.kTagProductsReceived,
                closeDealTag: vc.kTagCloseDeal
            ),
            OfferSubmissionPolicy.needsDonationCheck
        )
        XCTAssertEqual(
            HLSwappViewController.offerSendRoute(
                ownerProductCount: 1,
                otherProductCount: 1,
                buttonTag: vc.kTagCloseDeal,
                closeDealTag: vc.kTagCloseDeal
            ),
            OfferSubmissionPolicy.confirmClose
        )
        XCTAssertEqual(
            HLSwappViewController.offerSendRoute(
                ownerProductCount: 1,
                otherProductCount: 1,
                buttonTag: vc.kTagJustAccept,
                closeDealTag: vc.kTagCloseDeal
            ),
            OfferSubmissionPolicy.proceed
        )
        XCTAssertEqual(
            HLSwappViewController.offerSendRoute(
                ownerProductCount: 1,
                otherProductCount: 1,
                buttonTag: vc.kTagProductsReceived,
                closeDealTag: vc.kTagCloseDeal
            ),
            OfferSubmissionPolicy.proceed
        )
    }

    /// Cash on the empty side is a real offer. Cash on both sides with zero
    /// products is still blocked. A free giveaway must be confirmed.
    func testOfferDonationDecisionTreatsCashAndEmptySidesSeparately() {
        XCTAssertEqual(
            HLSwappViewController.offerDonationDecision(
                ownerProductCount: 0,
                otherProductCount: 0,
                ownerMoney: 10,
                otherMoney: 10,
                ownerId: "me",
                viewerId: "me"
            ),
            OfferSubmissionPolicy.blockNoItems
        )
        XCTAssertEqual(
            OfferSubmissionPolicy.donationDecision(
                ownerProductCount: 0,
                otherProductCount: 2,
                ownerMoney: 0,
                otherMoney: 0,
                ownerId: "me",
                viewerId: "me"
            ),
            OfferSubmissionPolicy.blockViewerEmpty
        )
        XCTAssertEqual(
            HLSwappViewController.offerDonationDecision(
                ownerProductCount: 0,
                otherProductCount: 2,
                ownerMoney: 5,
                otherMoney: 0,
                ownerId: "me",
                viewerId: "me"
            ),
            OfferSubmissionPolicy.proceed
        )
        XCTAssertEqual(
            HLSwappViewController.offerDonationDecision(
                ownerProductCount: 1,
                otherProductCount: 0,
                ownerMoney: 0,
                otherMoney: 0,
                ownerId: "me",
                viewerId: "me"
            ),
            OfferSubmissionPolicy.confirmGiveaway
        )
        XCTAssertEqual(
            HLSwappViewController.offerDonationDecision(
                ownerProductCount: 1,
                otherProductCount: 0,
                ownerMoney: 0,
                otherMoney: Float(0.01),
                ownerId: "me",
                viewerId: "me"
            ),
            OfferSubmissionPolicy.proceed
        )
        XCTAssertEqual(
            HLSwappViewController.offerDonationDecision(
                ownerProductCount: 2,
                otherProductCount: 0,
                ownerMoney: 0,
                otherMoney: 0,
                ownerId: "owner",
                viewerId: "peer"
            ),
            OfferSubmissionPolicy.blockViewerEmpty
        )
        XCTAssertEqual(
            HLSwappViewController.offerDonationDecision(
                ownerProductCount: 0,
                otherProductCount: 1,
                ownerMoney: 0,
                otherMoney: 4,
                ownerId: "owner",
                viewerId: "peer"
            ),
            OfferSubmissionPolicy.confirmGiveaway
        )
        XCTAssertEqual(
            HLSwappViewController.offerDonationDecision(
                ownerProductCount: 0,
                otherProductCount: 1,
                ownerMoney: 3,
                otherMoney: 0,
                ownerId: "owner",
                viewerId: "peer"
            ),
            OfferSubmissionPolicy.proceed
        )
        XCTAssertFalse(OfferSubmissionPolicy.viewerIsOwner(ownerId: nil, viewerId: "me"))
        XCTAssertFalse(OfferSubmissionPolicy.viewerIsOwner(ownerId: "me", viewerId: nil))
        XCTAssertTrue(OfferSubmissionPolicy.viewerIsOwner(ownerId: "", viewerId: ""))
        XCTAssertEqual(
            HLSwappViewController.offerDonationDecision(
                ownerProductCount: 1,
                otherProductCount: 0,
                ownerMoney: 0,
                otherMoney: 0,
                ownerId: nil,
                viewerId: "me"
            ),
            OfferSubmissionPolicy.blockViewerEmpty
        )
    }

    /// Accept stays offer_sent. Close Deal is review without accepted.
    /// Products Received is review and accepted.
    func testOfferSubmittedFieldsMapButtonTagsToStatus() {
        let vc = HLSwappViewController()
        let accept = HLSwappViewController.offerSubmittedFields(
            buttonTag: vc.kTagJustAccept,
            closeDealTag: vc.kTagCloseDeal,
            productsReceivedTag: vc.kTagProductsReceived
        )
        XCTAssertEqual(accept.status, HulaConstants.sent_status)
        XCTAssertFalse(accept.accepted)

        let close = OfferSubmissionPolicy.submittedFields(
            buttonTag: vc.kTagCloseDeal,
            closeDealTag: vc.kTagCloseDeal,
            productsReceivedTag: vc.kTagProductsReceived
        )
        XCTAssertEqual(close.status, HulaConstants.review_status)
        XCTAssertFalse(close.accepted)

        let received = HLSwappViewController.offerSubmittedFields(
            buttonTag: vc.kTagProductsReceived,
            closeDealTag: vc.kTagCloseDeal,
            productsReceivedTag: vc.kTagProductsReceived
        )
        XCTAssertEqual(received.status, HulaConstants.review_status)
        XCTAssertTrue(received.accepted)

        let unknown = HLSwappViewController.offerSubmittedFields(
            buttonTag: 0,
            closeDealTag: vc.kTagCloseDeal,
            productsReceivedTag: vc.kTagProductsReceived
        )
        XCTAssertEqual(unknown.status, HulaConstants.sent_status)
        XCTAssertFalse(unknown.accepted)
    }

    /// Feedback is filed against the other person. A nil id must not crash.
    func testOfferCounterpartyIdUsesTheOtherParticipant() {
        XCTAssertEqual(
            HLSwappViewController.offerCounterpartyId(ownerId: "me", otherId: "peer", viewerId: "me"),
            "peer"
        )
        XCTAssertEqual(
            OfferSubmissionPolicy.counterpartyId(ownerId: "owner", otherId: "peer", viewerId: "peer"),
            "owner"
        )
        XCTAssertEqual(
            HLSwappViewController.offerCounterpartyId(ownerId: "", otherId: "peer", viewerId: ""),
            "peer"
        )
        XCTAssertEqual(
            HLSwappViewController.offerCounterpartyId(ownerId: nil, otherId: "peer", viewerId: "me"),
            ""
        )
        XCTAssertEqual(
            HLSwappViewController.offerCounterpartyId(ownerId: "owner", otherId: nil, viewerId: "owner"),
            ""
        )
    }

    func testGiveawayAlertMessageDiffersForOwnerAndPeer() {
        XCTAssertEqual(
            HLSwappViewController.giveawayAlertMessage(viewerIsOwner: true),
            "Are you giving your stuff away for free? If not, choose the item you want to exchange it with."
        )
        XCTAssertEqual(
            HLSwappViewController.giveawayAlertMessage(viewerIsOwner: false),
            "Are you giving your stuff away for free? If not, choose something you want to exchange it with."
        )
    }

    // MARK: - Beyond #165: calculator cash writes the matching offer field

    /// Confirming a cash amount must update only the tray's field. The other
    /// side's cash stays, and a non-"owner" side string is the peer tray.
    func testMoneyAfterSelectingAmountWritesOnlyTheMatchingSide() {
        let ownerMine = HLBarterScreenViewController.moneyAfterSelectingAmount(
            amount: 12,
            side: "owner",
            amITradeOwner: true,
            ownerMoney: 25,
            otherMoney: 10
        )
        XCTAssertEqual(ownerMine.ownerMoney, 12)
        XCTAssertEqual(ownerMine.otherMoney, 10)

        let ownerPeer = HLBarterScreenViewController.moneyAfterSelectingAmount(
            amount: 7,
            side: "other",
            amITradeOwner: true,
            ownerMoney: 25,
            otherMoney: 10
        )
        XCTAssertEqual(ownerPeer.ownerMoney, 25)
        XCTAssertEqual(ownerPeer.otherMoney, 7)

        let otherMine = HLBarterScreenViewController.moneyAfterSelectingAmount(
            amount: 4,
            side: "owner",
            amITradeOwner: false,
            ownerMoney: 25,
            otherMoney: 10
        )
        XCTAssertEqual(otherMine.ownerMoney, 25)
        XCTAssertEqual(otherMine.otherMoney, 4)

        let otherPeer = HLBarterScreenViewController.moneyAfterSelectingAmount(
            amount: 9,
            side: "other",
            amITradeOwner: false,
            ownerMoney: 25,
            otherMoney: 10
        )
        XCTAssertEqual(otherPeer.ownerMoney, 9)
        XCTAssertEqual(otherPeer.otherMoney, 10)

        let unknownSide = HLBarterScreenViewController.moneyAfterSelectingAmount(
            amount: 3,
            side: "peer",
            amITradeOwner: true,
            ownerMoney: 25,
            otherMoney: 10
        )
        XCTAssertEqual(unknownSide.ownerMoney, 25)
        XCTAssertEqual(unknownSide.otherMoney, 3)
    }

    /// Zero and negative calculator values clear that field. They must not
    /// zero the other side or treat a negative as cash.
    func testMoneyAfterSelectingAmountClearsOnZeroOrNegative() {
        let zero = HLBarterScreenViewController.moneyAfterSelectingAmount(
            amount: 0,
            side: "owner",
            amITradeOwner: true,
            ownerMoney: 25,
            otherMoney: 10
        )
        XCTAssertEqual(zero.ownerMoney, 0)
        XCTAssertEqual(zero.otherMoney, 10)

        let negative = HLBarterScreenViewController.moneyAfterSelectingAmount(
            amount: -1,
            side: "other",
            amITradeOwner: false,
            ownerMoney: 25,
            otherMoney: 10
        )
        XCTAssertEqual(negative.ownerMoney, 0)
        XCTAssertEqual(negative.otherMoney, 10)
    }

    /// The calculator opens on the same field OK will write. Fractional cash
    /// truncates toward zero so 10.9 is shown as 10, not rounded to 11.
    func testCalculatorSeedAmountMatchesTheFieldThatWillBeWritten() {
        XCTAssertEqual(
            HLBarterScreenViewController.calculatorSeedAmount(
                side: "owner",
                amITradeOwner: true,
                ownerMoney: 10.9,
                otherMoney: 4.2
            ),
            10
        )
        XCTAssertEqual(
            HLBarterScreenViewController.calculatorSeedAmount(
                side: "owner",
                amITradeOwner: false,
                ownerMoney: 10.9,
                otherMoney: 4.2
            ),
            4
        )
        XCTAssertEqual(
            HLBarterScreenViewController.calculatorSeedAmount(
                side: "other",
                amITradeOwner: true,
                ownerMoney: 10.9,
                otherMoney: 4.2
            ),
            4
        )
        XCTAssertEqual(
            HLBarterScreenViewController.calculatorSeedAmount(
                side: "other",
                amITradeOwner: false,
                ownerMoney: 10.9,
                otherMoney: 4.2
            ),
            10
        )
        XCTAssertEqual(
            HLBarterScreenViewController.calculatorSeedAmount(
                side: "",
                amITradeOwner: true,
                ownerMoney: 8,
                otherMoney: 2
            ),
            2
        )
    }

    // MARK: - Beyond #166: media upload must finish when bytes are missing

    /// Nil JPEG or video-file bytes used to skip the callback. An empty but
    /// present payload still uploads; only a missing payload reports failure.
    func testMediaUploadReportsFailureWhenPayloadIsMissing() {
        XCTAssertTrue(HLDataManager.MediaUploadPolicy.shouldReportMissingPayload(dataAvailable: false))
        XCTAssertFalse(HLDataManager.MediaUploadPolicy.shouldReportMissingPayload(dataAvailable: true))
    }

    /// Success is an ok response with a string path, including "". Numbers,
    /// null, and a failed request must not mark the proof playable.
    func testMediaUploadSuccessRequiresStringPath() {
        let uploaded = ["path": "proofs/a.mp4"] as [String: Any]
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.uploadPath(from: uploaded), "proofs/a.mp4")
        XCTAssertTrue(HLDataManager.MediaUploadPolicy.isSuccessfulUpload(ok: true, path: "proofs/a.mp4"))
        XCTAssertEqual(
            HLDataManager.MediaUploadPolicy.videoButtonState(ok: true, path: "proofs/a.mp4"),
            HLDataManager.MediaUploadPolicy.showUploaded
        )

        let emptyPath = ["path": ""] as [String: Any]
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.uploadPath(from: emptyPath), "")
        XCTAssertTrue(HLDataManager.MediaUploadPolicy.isSuccessfulUpload(ok: true, path: ""))
        XCTAssertEqual(
            HLDataManager.MediaUploadPolicy.videoButtonState(ok: true, path: ""),
            HLDataManager.MediaUploadPolicy.showUploaded
        )

        let numericPath = ["path": 12] as [String: Any]
        XCTAssertNil(HLDataManager.MediaUploadPolicy.uploadPath(from: numericPath))
        XCTAssertFalse(HLDataManager.MediaUploadPolicy.isSuccessfulUpload(ok: true, path: nil))
        XCTAssertEqual(
            HLDataManager.MediaUploadPolicy.videoButtonState(ok: true, path: nil),
            HLDataManager.MediaUploadPolicy.showRecord
        )

        let nullPath = ["path": NSNull()] as NSDictionary
        XCTAssertNil(HLDataManager.MediaUploadPolicy.uploadPath(from: nullPath))

        let bridged = ["path": "proofs/b.mp4"] as NSDictionary
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.uploadPath(from: bridged), "proofs/b.mp4")

        let blankPath = ["path": " "] as [String: Any]
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.uploadPath(from: blankPath), " ")
        XCTAssertTrue(HLDataManager.MediaUploadPolicy.isSuccessfulUpload(ok: true, path: " "))

        XCTAssertNil(HLDataManager.MediaUploadPolicy.uploadPath(from: nil))
        XCTAssertNil(HLDataManager.MediaUploadPolicy.uploadPath(from: "proofs/a.mp4"))
        XCTAssertNil(HLDataManager.MediaUploadPolicy.uploadPath(from: ["other": "x"] as [String: Any]))
        XCTAssertFalse(HLDataManager.MediaUploadPolicy.isSuccessfulUpload(ok: false, path: "proofs/a.mp4"))
        XCTAssertEqual(
            HLDataManager.MediaUploadPolicy.videoButtonState(ok: false, path: "proofs/a.mp4"),
            HLDataManager.MediaUploadPolicy.showRecord
        )
    }

    // MARK: - Beyond #167: create-image count and Twitter login nil error

    /// `uploaded` advances only for an ok body with a string path and an in-range
    /// slot. Empty and blank paths still count. Failure, a numeric path, NSNull,
    /// a missing position, and an out-of-range slot must not.
    func testProductImageUploadCountAdvancesOnlyForUsableSuccess() {
        let ok = ["path": "img/a.jpg", "position": 0] as [String: Any]
        let counted = ProductImageUploadCountPolicy.countableUpload(ok: true, json: ok)
        XCTAssertEqual(counted?.path, "img/a.jpg")
        XCTAssertEqual(counted?.slot, 0)

        let emptyPath = ["path": "", "position": "1"] as [String: Any]
        XCTAssertEqual(ProductImageUploadCountPolicy.countableUpload(ok: true, json: emptyPath)?.path, "")
        XCTAssertEqual(ProductImageUploadCountPolicy.countableUpload(ok: true, json: emptyPath)?.slot, 1)

        let blankPath = ["path": " ", "position": 2] as [String: Any]
        XCTAssertEqual(ProductImageUploadCountPolicy.countableUpload(ok: true, json: blankPath)?.path, " ")
        XCTAssertEqual(ProductImageUploadCountPolicy.countableUpload(ok: true, json: blankPath)?.slot, 2)

        XCTAssertNil(ProductImageUploadCountPolicy.countableUpload(ok: false, json: ok))
        XCTAssertNil(ProductImageUploadCountPolicy.countableUpload(ok: true, json: nil))
        XCTAssertNil(ProductImageUploadCountPolicy.countableUpload(ok: true, json: "img/a.jpg"))
        XCTAssertNil(ProductImageUploadCountPolicy.countableUpload(
            ok: true,
            json: ["path": 3, "position": 0] as [String: Any]
        ))
        XCTAssertNil(ProductImageUploadCountPolicy.countableUpload(
            ok: true,
            json: ["path": NSNull(), "position": 0] as [String: Any]
        ))
        XCTAssertNil(ProductImageUploadCountPolicy.countableUpload(
            ok: true,
            json: ["position": 0] as [String: Any]
        ))
        XCTAssertNil(ProductImageUploadCountPolicy.countableUpload(
            ok: true,
            json: ["path": "img/a.jpg"] as [String: Any]
        ))
        XCTAssertNil(ProductImageUploadCountPolicy.countableUpload(
            ok: true,
            json: ["path": "img/a.jpg", "position": 4] as [String: Any]
        ))
        XCTAssertNil(ProductImageUploadCountPolicy.countableUpload(
            ok: true,
            json: ["path": "img/a.jpg", "position": -1] as [String: Any]
        ))
        XCTAssertNil(ProductImageUploadCountPolicy.countableUpload(
            ok: true,
            json: ["path": "img/a.jpg", "position": true] as [String: Any]
        ))
    }

    /// One failed image in a two-image create must not reach `toUpload`, so the
    /// listing is not PUT with a partial album. The second success still attaches.
    func testFailedImageUploadLeavesAttachBlockedUntilEveryImageCounts() {
        let progress = ProductCreateUploadProgress()
        progress.toUpload = 2
        if ProductImageUploadCountPolicy.countableUpload(
            ok: true,
            json: ["path": "a.jpg", "position": 0] as [String: Any]
        ) != nil {
            progress.uploaded += 1
        }
        if ProductImageUploadCountPolicy.countableUpload(ok: false, json: nil) != nil {
            progress.uploaded += 1
        }
        XCTAssertEqual(progress.uploaded, 1)
        XCTAssertFalse(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: "pid",
            imagesToUpload: progress.toUpload,
            imagesAlreadyUploaded: progress.uploaded
        ))
        XCTAssertFalse(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: "",
            imagesToUpload: 1,
            imagesAlreadyUploaded: 1
        ))

        if ProductImageUploadCountPolicy.countableUpload(
            ok: true,
            json: ["path": "b.jpg", "position": "1"] as [String: Any]
        ) != nil {
            progress.uploaded += 1
        }
        XCTAssertEqual(progress.uploaded, 2)
        XCTAssertTrue(HLMyProductsViewController.shouldAttachUploadedImages(
            productId: "pid",
            imagesToUpload: progress.toUpload,
            imagesAlreadyUploaded: progress.uploaded
        ))
    }

    /// A nil Twitter error used to trap on `error!`. A present session stores its
    /// token, including "" and whitespace; a nil authToken stores "" instead of
    /// crashing. No session stores nothing, and a nil error has nothing to log.
    func testTwitterLoginNilErrorDoesNotStoreTokenOrCrash() {
        XCTAssertEqual(TwitterLoginPolicy.tokenToStore(hasSession: true, authToken: "tw-1"), "tw-1")
        XCTAssertEqual(TwitterLoginPolicy.tokenToStore(hasSession: true, authToken: ""), "")
        XCTAssertEqual(TwitterLoginPolicy.tokenToStore(hasSession: true, authToken: "  "), "  ")
        XCTAssertEqual(TwitterLoginPolicy.tokenToStore(hasSession: true, authToken: nil), "")
        XCTAssertNil(TwitterLoginPolicy.tokenToStore(hasSession: false, authToken: "tw-1"))
        XCTAssertNil(TwitterLoginPolicy.tokenToStore(hasSession: false, authToken: nil))

        XCTAssertNil(TwitterLoginPolicy.failureMessage(hasSession: true, errorDescription: "nope"))
        XCTAssertNil(TwitterLoginPolicy.failureMessage(hasSession: true, errorDescription: nil))
        XCTAssertEqual(
            TwitterLoginPolicy.failureMessage(hasSession: false, errorDescription: "cancelled"),
            "cancelled"
        )
        XCTAssertEqual(TwitterLoginPolicy.failureMessage(hasSession: false, errorDescription: ""), "")
        XCTAssertNil(TwitterLoginPolicy.failureMessage(hasSession: false, errorDescription: nil))
    }

    /// Accept compared IUO turn and viewer ids before `&& false`, so a nil turn
    /// crashed even though the gate never blocks. Nil does not match. Empty
    /// strings still do. Products Received stays exempt if the gate is enabled.
    func testTradeTurnNilIdsDoNotCrashAndGateStaysOff() {
        let vc = HLSwappViewController()
        let trade = HulaTrade()
        trade.turn_user_id = nil

        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, nil))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, "me"))
        XCTAssertFalse(TradeTurnPolicy.idsMatch("me", nil))
        XCTAssertTrue(TradeTurnPolicy.idsMatch("", ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(" me", "me"))
        XCTAssertTrue(TradeTurnPolicy.isViewersTurn(turnUserId: "me", viewerId: "me"))
        XCTAssertFalse(TradeTurnPolicy.isViewersTurn(turnUserId: trade.turn_user_id, viewerId: nil))

        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: trade.turn_user_id,
            viewerId: nil,
            buttonTag: vc.kTagJustAccept,
            productsReceivedTag: vc.kTagProductsReceived,
            turnGateEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: vc.kTagCloseDeal,
            productsReceivedTag: vc.kTagProductsReceived,
            turnGateEnabled: false
        ))
        XCTAssertTrue(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: vc.kTagCloseDeal,
            productsReceivedTag: vc.kTagProductsReceived,
            turnGateEnabled: true
        ))
        XCTAssertTrue(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "me",
            buttonTag: vc.kTagJustAccept,
            productsReceivedTag: vc.kTagProductsReceived,
            turnGateEnabled: true
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "me",
            viewerId: "me",
            buttonTag: vc.kTagJustAccept,
            productsReceivedTag: vc.kTagProductsReceived,
            turnGateEnabled: true
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "",
            viewerId: "",
            buttonTag: vc.kTagJustAccept,
            productsReceivedTag: vc.kTagProductsReceived,
            turnGateEnabled: true
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: vc.kTagProductsReceived,
            productsReceivedTag: vc.kTagProductsReceived,
            turnGateEnabled: true
        ))
    }

    /// Review hides both lobby arrows only when turn_user_id is a string.
    /// A missing, numeric, or NSNull turn stays "my turn", including review.
    /// End/cancel rooms are list status "past" and do not pick a badge.
    func testLobbyTurnBadgeKeepsMissingTurnOnMyTurn() {
        XCTAssertNil(TradeTurnPolicy.lobbyBadge(
            listStatus: "past",
            tradeStatus: HulaConstants.review_status,
            turnValue: "me",
            viewerId: "me"
        ))
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: "current",
                tradeStatus: HulaConstants.review_status,
                turnValue: "peer",
                viewerId: "me"
            ),
            TradeTurnPolicy.badgeInReview
        )
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: "current",
                tradeStatus: HulaConstants.review_status,
                turnValue: nil,
                viewerId: "me"
            ),
            TradeTurnPolicy.badgeMyTurn
        )
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: "current",
                tradeStatus: HulaConstants.review_status,
                turnValue: NSNull(),
                viewerId: "me"
            ),
            TradeTurnPolicy.badgeMyTurn
        )
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: "current",
                tradeStatus: "pending",
                turnValue: NSNumber(value: 1),
                viewerId: "me"
            ),
            TradeTurnPolicy.badgeMyTurn
        )
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: "current",
                tradeStatus: "pending",
                turnValue: "me",
                viewerId: "me"
            ),
            TradeTurnPolicy.badgeMyTurn
        )
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: "current",
                tradeStatus: "pending",
                turnValue: "",
                viewerId: ""
            ),
            TradeTurnPolicy.badgeMyTurn
        )
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: "current",
                tradeStatus: "pending",
                turnValue: "peer",
                viewerId: "me"
            ),
            TradeTurnPolicy.badgeOtherTurn
        )
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: "current",
                tradeStatus: "pending",
                turnValue: "me",
                viewerId: nil
            ),
            TradeTurnPolicy.badgeOtherTurn
        )
    }

    /// The first bid dims chat only when that turn id matches the viewer.
    /// A missing bids payload must not change alpha, and a nil viewer must not crash.
    func testFirstBidChatAlphaSkipsMissingBidsAndNilViewer() {
        XCTAssertNil(TradeTurnPolicy.chatButtonAlpha(bids: nil, turnValue: "me", viewerId: "me"))
        XCTAssertNil(TradeTurnPolicy.chatButtonAlpha(bids: "nope", turnValue: "me", viewerId: "me"))
        XCTAssertNil(TradeTurnPolicy.chatButtonAlpha(bids: NSNull(), turnValue: "me", viewerId: "me"))
        XCTAssertNil(TradeTurnPolicy.chatButtonAlpha(bids: NSNumber(value: 1), turnValue: "me", viewerId: "me"))

        let dimmed = TradeTurnPolicy.chatButtonAlpha(
            bids: ["only"] as [Any],
            turnValue: "me",
            viewerId: "me"
        )
        XCTAssertEqual(Double(dimmed ?? -1), Double(TradeTurnPolicy.chatDimmedAlpha), accuracy: 0.0001)

        let emptyIds = TradeTurnPolicy.chatButtonAlpha(
            bids: ["only"] as [Any],
            turnValue: "",
            viewerId: ""
        )
        XCTAssertEqual(Double(emptyIds ?? -1), Double(TradeTurnPolicy.chatDimmedAlpha), accuracy: 0.0001)

        let otherTurn = TradeTurnPolicy.chatButtonAlpha(
            bids: ["only"] as [Any],
            turnValue: "peer",
            viewerId: "me"
        )
        XCTAssertEqual(Double(otherTurn ?? -1), Double(TradeTurnPolicy.chatFullAlpha), accuracy: 0.0001)

        let nilTurn = TradeTurnPolicy.chatButtonAlpha(
            bids: ["only"] as [Any],
            turnValue: nil,
            viewerId: "me"
        )
        XCTAssertEqual(Double(nilTurn ?? -1), Double(TradeTurnPolicy.chatFullAlpha), accuracy: 0.0001)

        let nilViewer = TradeTurnPolicy.chatButtonAlpha(
            bids: ["only"] as [Any],
            turnValue: "me",
            viewerId: nil
        )
        XCTAssertEqual(Double(nilViewer ?? -1), Double(TradeTurnPolicy.chatFullAlpha), accuracy: 0.0001)

        let laterBid = TradeTurnPolicy.chatButtonAlpha(
            bids: ["a", "b"] as [Any],
            turnValue: "me",
            viewerId: "me"
        )
        XCTAssertEqual(Double(laterBid ?? -1), Double(TradeTurnPolicy.chatFullAlpha), accuracy: 0.0001)

        let noBids = TradeTurnPolicy.chatButtonAlpha(
            bids: [] as [Any],
            turnValue: "me",
            viewerId: "me"
        )
        XCTAssertEqual(Double(noBids ?? -1), Double(TradeTurnPolicy.chatFullAlpha), accuracy: 0.0001)
    }

    /// Seller Accept force-unwrapped a nil success body, then required an object
    /// before opening Trade Rooms. NSDictionary is a JSON object; NSNull is not.
    func testSellerAgreeDoesNotOpenTradeRoomsForNilOrNonObjectBody() {
        XCTAssertFalse(TradeAgreeNavigationPolicy.shouldOpenTradeRooms(
            ok: false,
            json: ["status": "ok"] as [String: Any]
        ))
        XCTAssertFalse(TradeAgreeNavigationPolicy.shouldOpenTradeRooms(ok: true, json: nil))
        XCTAssertFalse(TradeAgreeNavigationPolicy.shouldOpenTradeRooms(ok: true, json: NSNull()))
        XCTAssertFalse(TradeAgreeNavigationPolicy.shouldOpenTradeRooms(ok: true, json: "ok"))
        XCTAssertFalse(TradeAgreeNavigationPolicy.shouldOpenTradeRooms(ok: true, json: [1, 2] as [Any]))
        XCTAssertFalse(TradeAgreeNavigationPolicy.shouldOpenTradeRooms(ok: true, json: NSNumber(value: 1)))
        XCTAssertTrue(TradeAgreeNavigationPolicy.shouldOpenTradeRooms(ok: true, json: [:] as [String: Any]))
        XCTAssertTrue(TradeAgreeNavigationPolicy.shouldOpenTradeRooms(
            ok: true,
            json: ["status": "ok"] as [String: Any]
        ))

        let nsBody = NSMutableDictionary()
        nsBody.setObject("ok", forKey: "status" as NSString)
        XCTAssertTrue(TradeAgreeNavigationPolicy.shouldOpenTradeRooms(ok: true, json: nsBody))
        XCTAssertFalse(TradeAgreeNavigationPolicy.shouldOpenTradeRooms(ok: false, json: nsBody))
    }

    /// Alert ack "ok" and "cancel" must not POST feedback. A nil success body
    /// must not be force-unwrapped. "OK" and padded "ok" still post.
    func testQuickFeedbackSkipsAckAndNilSuccessBody() {
        XCTAssertFalse(FeedbackSubmitPolicy.shouldPost(response: "ok"))
        XCTAssertFalse(FeedbackSubmitPolicy.shouldPost(response: "cancel"))
        XCTAssertTrue(FeedbackSubmitPolicy.shouldPost(response: "5"))
        XCTAssertTrue(FeedbackSubmitPolicy.shouldPost(response: ""))
        XCTAssertTrue(FeedbackSubmitPolicy.shouldPost(response: "OK"))
        XCTAssertTrue(FeedbackSubmitPolicy.shouldPost(response: "ok "))
        XCTAssertTrue(FeedbackSubmitPolicy.shouldPost(response: " cancel"))

        XCTAssertNil(FeedbackSubmitPolicy.successLogText(ok: true, json: nil))
        XCTAssertNil(FeedbackSubmitPolicy.successLogText(ok: false, json: nil))
        XCTAssertNil(FeedbackSubmitPolicy.successLogText(
            ok: false,
            json: ["saved": true] as [String: Any]
        ))
        XCTAssertEqual(FeedbackSubmitPolicy.successLogText(ok: true, json: "saved"), "saved")
        XCTAssertNotNil(FeedbackSubmitPolicy.successLogText(ok: true, json: NSNull()))
        XCTAssertNotNil(FeedbackSubmitPolicy.successLogText(
            ok: true,
            json: ["saved": true] as [String: Any]
        ))
    }

    /// The bartering bar compared `turn != userId` before `&& false`. A nil
    /// viewer crashed even though waiting chrome never shows. The gate stays
    /// off. Empty strings still match when it is enabled. Do not trim.
    func testWaitingTurnLabelStaysOffForNilViewer() {
        let trade = HulaTrade()
        trade.turn_user_id = nil
        let viewer = HulaUser()
        viewer.userId = nil

        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: trade.turn_user_id,
            viewerId: viewer.userId,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: " me",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "me",
            viewerId: "me",
            waitingTurnEnabled: true
        ))
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "",
            viewerId: "",
            waitingTurnEnabled: true
        ))
        XCTAssertTrue(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: true
        ))
        XCTAssertTrue(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: nil,
            waitingTurnEnabled: true
        ))
        XCTAssertTrue(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: " me",
            viewerId: "me",
            waitingTurnEnabled: true
        ))
        XCTAssertTrue(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: nil,
            viewerId: "me",
            waitingTurnEnabled: true
        ))
    }

    /// Chat cells compared `user_id == userId`. A nil viewer crashed on every
    /// row. Missing authors stay "" and still match an empty viewer. A nil
    /// viewer is not the author of that empty id. Do not trim.
    func testChatRowOwnershipSkipsNilViewer() {
        let viewer = HulaUser()
        viewer.userId = nil

        XCTAssertEqual(ChatMessageOwnershipPolicy.authorId(nil), "")
        XCTAssertEqual(ChatMessageOwnershipPolicy.authorId(NSNull()), "")
        XCTAssertEqual(ChatMessageOwnershipPolicy.authorId(NSNumber(value: 4)), "")
        XCTAssertEqual(ChatMessageOwnershipPolicy.authorId("me"), "me")
        XCTAssertEqual(ChatMessageOwnershipPolicy.authorId(" "), " ")

        XCTAssertFalse(ChatMessageOwnershipPolicy.isOwnMessage(authorId: "", viewerId: viewer.userId))
        XCTAssertFalse(ChatMessageOwnershipPolicy.isOwnMessage(authorId: "me", viewerId: nil))
        XCTAssertFalse(ChatMessageOwnershipPolicy.isOwnMessage(authorId: nil, viewerId: nil))
        XCTAssertTrue(ChatMessageOwnershipPolicy.isOwnMessage(authorId: "", viewerId: ""))
        XCTAssertTrue(ChatMessageOwnershipPolicy.isOwnMessage(authorId: "me", viewerId: "me"))
        XCTAssertFalse(ChatMessageOwnershipPolicy.isOwnMessage(authorId: " me", viewerId: "me"))
        XCTAssertFalse(ChatMessageOwnershipPolicy.isOwnMessage(authorId: "peer", viewerId: "me"))
        XCTAssertTrue(ChatMessageOwnershipPolicy.isOwnMessage(
            authorId: ChatMessageOwnershipPolicy.authorId(NSNull()),
            viewerId: ""
        ))
    }

    /// Live barter publish, calculator cash, and chip removal compared IUO
    /// `owner_id` with `userId`. Nil is not the owner, including nil == nil, so
    /// the viewer's tray publishes as the other side and both cash writers
    /// update `other_money`. Empty strings still match. Do not trim.
    func testNilViewerDoesNotPublishOrCashAsTradeOwner() {
        let trade = HulaTrade()
        trade.owner_id = nil
        let viewer = HulaUser()
        viewer.userId = nil

        XCTAssertFalse(TradeViewerSidePolicy.viewerIsOwner(ownerId: trade.owner_id, viewerId: viewer.userId))
        XCTAssertFalse(TradeViewerSidePolicy.viewerIsOwner(ownerId: nil, viewerId: "me"))
        XCTAssertFalse(TradeViewerSidePolicy.viewerIsOwner(ownerId: "me", viewerId: nil))
        XCTAssertFalse(TradeViewerSidePolicy.viewerIsOwner(ownerId: " me", viewerId: "me"))
        XCTAssertTrue(TradeViewerSidePolicy.viewerIsOwner(ownerId: "", viewerId: ""))
        XCTAssertTrue(TradeViewerSidePolicy.viewerIsOwner(ownerId: "me", viewerId: "me"))
        XCTAssertTrue(TradeViewerSidePolicy.viewerIsOwner(ownerId: " ", viewerId: " "))

        let swapped = TradeViewerSidePolicy.livePublishSides(
            viewerIsOwner: TradeViewerSidePolicy.viewerIsOwner(ownerId: nil, viewerId: nil),
            myProductIds: ["mine"],
            peerProductIds: ["peer"],
            myFetchSucceeded: true,
            peerFetchSucceeded: false
        )
        XCTAssertEqual(swapped.ownerProductIds, ["peer"])
        XCTAssertEqual(swapped.otherProductIds, ["mine"])
        XCTAssertFalse(swapped.ownerFetchSucceeded)
        XCTAssertTrue(swapped.peerFetchSucceeded)

        let kept = TradeViewerSidePolicy.livePublishSides(
            viewerIsOwner: true,
            myProductIds: ["mine"],
            peerProductIds: ["peer"],
            myFetchSucceeded: true,
            peerFetchSucceeded: false
        )
        XCTAssertEqual(kept.ownerProductIds, ["mine"])
        XCTAssertEqual(kept.otherProductIds, ["peer"])
        XCTAssertTrue(kept.ownerFetchSucceeded)
        XCTAssertFalse(kept.peerFetchSucceeded)

        let owns = TradeViewerSidePolicy.viewerIsOwner(ownerId: nil, viewerId: nil)
        let selected = HLBarterScreenViewController.moneyAfterSelectingAmount(
            amount: 12,
            side: "owner",
            amITradeOwner: owns,
            ownerMoney: 3,
            otherMoney: 4
        )
        XCTAssertEqual(selected.ownerMoney, 3)
        XCTAssertEqual(selected.otherMoney, 12)
        let removed = HLBarterScreenViewController.moneyAfterRemovingCashChip(
            productId: "xmoney",
            trayIsMySide: true,
            amITradeOwner: owns,
            ownerMoney: 3,
            otherMoney: 4
        )
        XCTAssertEqual(removed.ownerMoney, 3)
        XCTAssertEqual(removed.otherMoney, 0)
        XCTAssertEqual(HLBarterScreenViewController.calculatorSeedAmount(
            side: "owner",
            amITradeOwner: owns,
            ownerMoney: 10.9,
            otherMoney: 4.2
        ), 4)

        let ownerSelected = HLBarterScreenViewController.moneyAfterSelectingAmount(
            amount: 12,
            side: "owner",
            amITradeOwner: true,
            ownerMoney: 3,
            otherMoney: 4
        )
        XCTAssertEqual(ownerSelected.ownerMoney, 12)
        XCTAssertEqual(ownerSelected.otherMoney, 4)
        let ownerRemoved = HLBarterScreenViewController.moneyAfterRemovingCashChip(
            productId: "xmoney",
            trayIsMySide: true,
            amITradeOwner: true,
            ownerMoney: 3,
            otherMoney: 4
        )
        XCTAssertEqual(ownerRemoved.ownerMoney, 0)
        XCTAssertEqual(ownerRemoved.otherMoney, 4)
    }

    /// Past Trades assigned trays and closed checkmarks with IUO `owner_id == userId`.
    /// A nil viewer is the other party: their products are `other_products`, the
    /// counterparty id is the owner (or ""), and the owner's check is on the other side.
    func testPastTradeSidesSkipNilOwner() {
        let ownerView = TradeViewerSidePolicy.viewerTrays(
            ownerId: "owner",
            otherId: "peer",
            ownerProducts: ["o"],
            otherProducts: ["p"],
            viewerId: "owner"
        )
        XCTAssertEqual(ownerView.myProductIds, ["o"])
        XCTAssertEqual(ownerView.otherProductIds, ["p"])
        XCTAssertEqual(ownerView.counterpartyId, "peer")

        let peerView = TradeViewerSidePolicy.viewerTrays(
            ownerId: "owner",
            otherId: "peer",
            ownerProducts: ["o"],
            otherProducts: ["p"],
            viewerId: "peer"
        )
        XCTAssertEqual(peerView.myProductIds, ["p"])
        XCTAssertEqual(peerView.otherProductIds, ["o"])
        XCTAssertEqual(peerView.counterpartyId, "owner")

        let nilBoth = TradeViewerSidePolicy.viewerTrays(
            ownerId: nil,
            otherId: "peer",
            ownerProducts: ["o"],
            otherProducts: ["p"],
            viewerId: nil
        )
        XCTAssertEqual(nilBoth.myProductIds, ["p"])
        XCTAssertEqual(nilBoth.otherProductIds, ["o"])
        XCTAssertEqual(nilBoth.counterpartyId, "")

        let nilViewer = TradeViewerSidePolicy.viewerTrays(
            ownerId: "owner",
            otherId: nil,
            ownerProducts: ["o"],
            otherProducts: ["p"],
            viewerId: nil
        )
        XCTAssertEqual(nilViewer.myProductIds, ["p"])
        XCTAssertEqual(nilViewer.counterpartyId, "owner")

        let emptyIds = TradeViewerSidePolicy.viewerTrays(
            ownerId: "",
            otherId: "peer",
            ownerProducts: ["o"],
            otherProducts: ["p"],
            viewerId: ""
        )
        XCTAssertEqual(emptyIds.myProductIds, ["o"])
        XCTAssertEqual(emptyIds.counterpartyId, "peer")

        let ownerMarks = TradeViewerSidePolicy.pastTradeClosedMarks(
            ownerId: "owner",
            viewerId: "owner",
            ownerAccepted: true,
            otherAccepted: false
        )
        XCTAssertTrue(ownerMarks.showMine)
        XCTAssertFalse(ownerMarks.showOther)

        let peerMarks = TradeViewerSidePolicy.pastTradeClosedMarks(
            ownerId: "owner",
            viewerId: "peer",
            ownerAccepted: true,
            otherAccepted: false
        )
        XCTAssertFalse(peerMarks.showMine)
        XCTAssertTrue(peerMarks.showOther)

        let nilMarks = TradeViewerSidePolicy.pastTradeClosedMarks(
            ownerId: nil,
            viewerId: nil,
            ownerAccepted: true,
            otherAccepted: false
        )
        XCTAssertFalse(nilMarks.showMine)
        XCTAssertTrue(nilMarks.showOther)
    }

    /// Product detail and the modal compared IUO `productOwner` with `userId`.
    /// Nil is not the viewer's listing, so Add to Trade stays available, start-trade
    /// confirm stays open, and video chrome stays on the request path. Empty
    /// strings still match. A blank owner still does not POST.
    func testNilProductOwnerIsNotTheViewer() {
        let product = HulaProduct()
        product.productOwner = nil
        let viewer = HulaUser()
        viewer.userId = nil

        XCTAssertFalse(TradeViewerSidePolicy.isViewersProduct(
            productOwnerId: product.productOwner,
            viewerId: viewer.userId
        ))
        XCTAssertFalse(TradeViewerSidePolicy.isViewersProduct(productOwnerId: "owner", viewerId: nil))
        XCTAssertFalse(TradeViewerSidePolicy.isViewersProduct(productOwnerId: nil, viewerId: "me"))
        XCTAssertFalse(TradeViewerSidePolicy.isViewersProduct(productOwnerId: " me", viewerId: "me"))
        XCTAssertTrue(TradeViewerSidePolicy.isViewersProduct(productOwnerId: "", viewerId: ""))
        XCTAssertTrue(TradeViewerSidePolicy.isViewersProduct(productOwnerId: "me", viewerId: "me"))
        XCTAssertTrue(TradeViewerSidePolicy.isViewersProduct(productOwnerId: " ", viewerId: " "))

        XCTAssertTrue(TradeViewerSidePolicy.canConfirmStartTrade(productOwnerId: nil, viewerId: nil))
        XCTAssertTrue(TradeViewerSidePolicy.canConfirmStartTrade(productOwnerId: "owner", viewerId: "me"))
        XCTAssertFalse(TradeViewerSidePolicy.canConfirmStartTrade(productOwnerId: "me", viewerId: "me"))
        XCTAssertFalse(TradeViewerSidePolicy.canConfirmStartTrade(productOwnerId: "", viewerId: ""))
        XCTAssertNil(StartTradeUIPolicy.postString(productId: "pid", otherId: nil))
    }

    /// Seller profile hid the trade bar and skipped start-trade with IUO
    /// `userId ==` / `!=`. Nil is not the seller, including nil compared with
    /// nil, so the bar stays up and the confirm path stays open. Empty strings
    /// still match. A blank profile id still does not POST.
    func testNilSellerProfileIsNotTheViewer() {
        let seller = HulaUser()
        seller.userId = nil
        let viewer = HulaUser()
        viewer.userId = nil

        XCTAssertFalse(SellerProfileTradePolicy.hidesTradeButtons(
            profileId: seller.userId,
            viewerId: viewer.userId
        ))
        XCTAssertFalse(SellerProfileTradePolicy.hidesTradeButtons(profileId: "seller", viewerId: nil))
        XCTAssertFalse(SellerProfileTradePolicy.hidesTradeButtons(profileId: nil, viewerId: "me"))
        XCTAssertFalse(SellerProfileTradePolicy.hidesTradeButtons(profileId: " me", viewerId: "me"))
        XCTAssertTrue(SellerProfileTradePolicy.hidesTradeButtons(profileId: "", viewerId: ""))
        XCTAssertTrue(SellerProfileTradePolicy.hidesTradeButtons(profileId: "me", viewerId: "me"))
        XCTAssertTrue(SellerProfileTradePolicy.hidesTradeButtons(profileId: " ", viewerId: " "))

        XCTAssertTrue(SellerProfileTradePolicy.shouldAttemptStartTrade(profileId: nil, viewerId: nil))
        XCTAssertTrue(SellerProfileTradePolicy.shouldAttemptStartTrade(profileId: "seller", viewerId: "me"))
        XCTAssertTrue(SellerProfileTradePolicy.shouldAttemptStartTrade(
            profileId: seller.userId,
            viewerId: "me"
        ))
        XCTAssertFalse(SellerProfileTradePolicy.shouldAttemptStartTrade(profileId: "me", viewerId: "me"))
        XCTAssertFalse(SellerProfileTradePolicy.shouldAttemptStartTrade(profileId: "", viewerId: ""))
        XCTAssertFalse(SellerProfileTradePolicy.shouldAttemptStartTrade(profileId: " ", viewerId: " "))
        XCTAssertNil(StartTradeUIPolicy.postString(productId: "", otherId: nil))
        XCTAssertNil(StartTradeUIPolicy.postString(productId: "", otherId: ""))
        XCTAssertNil(StartTradeUIPolicy.postString(productId: "", otherId: " "))
    }

    /// Profile, My Products, and Notifications compared `last_logged_user`
    /// (String, default "") with IUO `userId` and assigned it back. A nil
    /// viewer crashed both. Nil becomes "" so it matches the initial stored
    /// id and does not reload. `idsMatch` would treat that nil as a switch.
    /// Empty strings still match. Whitespace is kept.
    func testNilViewerDoesNotReloadLastLoggedUser() {
        let viewer = HulaUser()
        viewer.userId = nil

        XCTAssertEqual(LoggedUserSwitchPolicy.storedId(viewer.userId), "")
        XCTAssertEqual(LoggedUserSwitchPolicy.storedId(nil), "")
        XCTAssertEqual(LoggedUserSwitchPolicy.storedId(" "), " ")
        XCTAssertEqual(LoggedUserSwitchPolicy.storedId(" me"), " me")
        XCTAssertEqual(SessionWritePolicy.stringValue(nil), LoggedUserSwitchPolicy.storedId(nil))

        XCTAssertFalse(LoggedUserSwitchPolicy.shouldReload(lastLoggedUser: "", userId: nil))
        XCTAssertFalse(LoggedUserSwitchPolicy.shouldReload(lastLoggedUser: "", userId: viewer.userId))
        XCTAssertFalse(LoggedUserSwitchPolicy.shouldReload(lastLoggedUser: "", userId: ""))
        XCTAssertFalse(LoggedUserSwitchPolicy.shouldReload(lastLoggedUser: "me", userId: "me"))
        XCTAssertFalse(LoggedUserSwitchPolicy.shouldReload(lastLoggedUser: " ", userId: " "))

        XCTAssertTrue(LoggedUserSwitchPolicy.shouldReload(lastLoggedUser: "", userId: "me"))
        XCTAssertTrue(LoggedUserSwitchPolicy.shouldReload(lastLoggedUser: "me", userId: nil))
        XCTAssertTrue(LoggedUserSwitchPolicy.shouldReload(lastLoggedUser: "me", userId: ""))
        XCTAssertTrue(LoggedUserSwitchPolicy.shouldReload(lastLoggedUser: "me", userId: " me"))
        XCTAssertTrue(LoggedUserSwitchPolicy.shouldReload(lastLoggedUser: " me", userId: "me"))

        XCTAssertFalse(TradeTurnPolicy.idsMatch("", nil))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, nil))
    }

    /// Profile stores `current_image_url` as String default "". viewWillAppear,
    /// viewDidAppear, the /me payload, settings, and fullscreen compared or
    /// passed IUO `userPhotoURL` into String. A nil photo crashed before the
    /// image load. Nil becomes "" so it matches the initial stored url and
    /// shows the placeholder instead of looking like a photo change.
    /// Whitespace is kept. Settings still uses the >1 display gate.
    func testNilProfilePhotoDoesNotLookLikeAChange() {
        let user = HulaUser()
        user.userPhotoURL = nil

        XCTAssertEqual(ProfilePhotoPolicy.storedURL(user.userPhotoURL), "")
        XCTAssertEqual(ProfilePhotoPolicy.storedURL(nil), "")
        XCTAssertEqual(ProfilePhotoPolicy.storedURL(" "), " ")
        XCTAssertEqual(ProfilePhotoPolicy.storedURL(" https://hula.trading/a.jpg "), " https://hula.trading/a.jpg ")
        XCTAssertEqual(SessionWritePolicy.stringValue(nil), ProfilePhotoPolicy.storedURL(nil))

        XCTAssertFalse(ProfilePhotoPolicy.showsRemotePhoto(nil))
        XCTAssertFalse(ProfilePhotoPolicy.showsRemotePhoto(user.userPhotoURL))
        XCTAssertFalse(ProfilePhotoPolicy.showsRemotePhoto(""))
        XCTAssertTrue(ProfilePhotoPolicy.showsRemotePhoto(" "))
        XCTAssertTrue(ProfilePhotoPolicy.showsRemotePhoto("A"))
        XCTAssertTrue(ProfilePhotoPolicy.showsRemotePhoto("https://hula.trading/a.jpg"))

        XCTAssertFalse(ProfilePhotoPolicy.shouldRefresh(currentURL: "", photoURL: nil))
        XCTAssertFalse(ProfilePhotoPolicy.shouldRefresh(currentURL: "", photoURL: user.userPhotoURL))
        XCTAssertFalse(ProfilePhotoPolicy.shouldRefresh(currentURL: "", photoURL: ""))
        XCTAssertFalse(ProfilePhotoPolicy.shouldRefresh(currentURL: "https://hula.trading/a.jpg", photoURL: "https://hula.trading/a.jpg"))
        XCTAssertFalse(ProfilePhotoPolicy.shouldRefresh(currentURL: " ", photoURL: " "))
        XCTAssertFalse(ProfilePhotoPolicy.shouldRefresh(currentURL: "https://hula.trading/a.jpg", photoURL: nil))
        XCTAssertFalse(ProfilePhotoPolicy.shouldRefresh(currentURL: "https://hula.trading/a.jpg", photoURL: ""))

        XCTAssertTrue(ProfilePhotoPolicy.shouldRefresh(currentURL: "", photoURL: "https://hula.trading/a.jpg"))
        XCTAssertTrue(ProfilePhotoPolicy.shouldRefresh(currentURL: "https://hula.trading/a.jpg", photoURL: "https://hula.trading/b.jpg"))
        XCTAssertTrue(ProfilePhotoPolicy.shouldRefresh(currentURL: "", photoURL: " "))
        XCTAssertTrue(ProfilePhotoPolicy.shouldRefresh(currentURL: "https://hula.trading/a.jpg", photoURL: " https://hula.trading/a.jpg"))
        XCTAssertTrue(ProfilePhotoPolicy.shouldRefresh(currentURL: " https://hula.trading/a.jpg", photoURL: "https://hula.trading/a.jpg"))

        XCTAssertEqual(ProfilePhotoPolicy.loadURL(nil), "")
        XCTAssertEqual(ProfilePhotoPolicy.loadURL(user.userPhotoURL), "")
        XCTAssertEqual(ProfilePhotoPolicy.loadURL(""), "")
        XCTAssertEqual(ProfilePhotoPolicy.loadURL(" "), " ")
        XCTAssertEqual(ProfilePhotoPolicy.loadURL("https://hula.trading/a.jpg"), "https://hula.trading/a.jpg")

        XCTAssertEqual(ProfilePhotoPolicy.thumbURL(nil), HulaConstants.noProductThumb)
        XCTAssertEqual(ProfilePhotoPolicy.thumbURL(""), HulaConstants.noProductThumb)
        XCTAssertEqual(ProfilePhotoPolicy.thumbURL(HulaConstants.transparentImg), HulaConstants.transparentImg)
        XCTAssertEqual(
            ProfilePhotoPolicy.thumbURL("https://hula.trading/files/user/ada.jpg"),
            "https://hula.trading/files/user/tm_ada.jpg"
        )
        XCTAssertEqual(ProfilePhotoPolicy.thumbURL(" "), CommonUtils.sharedInstance.getThumbFor(url: " "))

        XCTAssertFalse(HLSettingViewController.hasDisplayValue(nil))
        XCTAssertFalse(HLSettingViewController.hasDisplayValue(user.userPhotoURL))
        XCTAssertFalse(HLSettingViewController.hasDisplayValue(""))
        XCTAssertFalse(HLSettingViewController.hasDisplayValue("A"))
        XCTAssertTrue(HLSettingViewController.hasDisplayValue("AB"))
        XCTAssertFalse(UserIdentityPolicy.hasNonEmptyValue(ProfilePhotoPolicy.storedURL(nil)))
        XCTAssertTrue(UserIdentityPolicy.hasNonEmptyValue(ProfilePhotoPolicy.storedURL("A")))
        XCTAssertTrue(UserIdentityPolicy.hasNonEmptyValue(ProfilePhotoPolicy.storedURL(" ")))
    }

    /// Seller info and the horizontal seller sheet passed IUO `userPhotoURL`
    /// into `getThumbFor(url: String)`. A nil photo crashed before the image
    /// load. Both screens reuse ProfilePhotoPolicy.thumbURL. Nil and "" become
    /// the placeholder. Whitespace is kept. Transparent stays transparent.
    func testNilSellerPhotoUsesPlaceholderThumb() {
        let seller = HulaUser()
        seller.userPhotoURL = nil

        XCTAssertEqual(HLSellerInfoViewController.profileThumbURL(seller.userPhotoURL), HulaConstants.noProductThumb)
        XCTAssertEqual(HLSellerHorizontalViewController.profileThumbURL(seller.userPhotoURL), HulaConstants.noProductThumb)
        XCTAssertEqual(HLSellerInfoViewController.profileThumbURL(nil), HulaConstants.noProductThumb)
        XCTAssertEqual(HLSellerHorizontalViewController.profileThumbURL(nil), HulaConstants.noProductThumb)
        XCTAssertEqual(HLSellerInfoViewController.profileThumbURL(""), HulaConstants.noProductThumb)
        XCTAssertEqual(HLSellerHorizontalViewController.profileThumbURL(""), HulaConstants.noProductThumb)

        XCTAssertEqual(
            HLSellerInfoViewController.profileThumbURL(HulaConstants.transparentImg),
            HulaConstants.transparentImg
        )
        XCTAssertEqual(
            HLSellerHorizontalViewController.profileThumbURL(HulaConstants.transparentImg),
            HulaConstants.transparentImg
        )

        XCTAssertEqual(
            HLSellerInfoViewController.profileThumbURL("https://hula.trading/files/user/ada.jpg"),
            "https://hula.trading/files/user/tm_ada.jpg"
        )
        XCTAssertEqual(
            HLSellerHorizontalViewController.profileThumbURL("https://hula.trading/files/user/ada.jpg"),
            "https://hula.trading/files/user/tm_ada.jpg"
        )
        XCTAssertEqual(
            HLSellerInfoViewController.profileThumbURL("https://hula.trading/files/user/ada.jpg"),
            ProfilePhotoPolicy.thumbURL("https://hula.trading/files/user/ada.jpg")
        )
        XCTAssertEqual(
            HLSellerHorizontalViewController.profileThumbURL(seller.userPhotoURL),
            ProfilePhotoPolicy.thumbURL(nil)
        )

        XCTAssertEqual(HLSellerInfoViewController.profileThumbURL(" "), CommonUtils.sharedInstance.getThumbFor(url: " "))
        XCTAssertEqual(
            HLSellerHorizontalViewController.profileThumbURL(" "),
            HLSellerInfoViewController.profileThumbURL(" ")
        )
        XCTAssertNotEqual(HLSellerInfoViewController.profileThumbURL(" "), HulaConstants.noProductThumb)
        XCTAssertNotEqual(HLSellerInfoViewController.profileThumbURL(" "), "")
        XCTAssertEqual(
            HLSellerInfoViewController.profileThumbURL(" https://hula.trading/a.jpg "),
            CommonUtils.sharedInstance.getThumbFor(url: " https://hula.trading/a.jpg ")
        )
        XCTAssertEqual(
            HLSellerHorizontalViewController.profileThumbURL(" https://hula.trading/a.jpg "),
            HLSellerInfoViewController.profileThumbURL(" https://hula.trading/a.jpg ")
        )
    }

    /// Seller info and product detail passed IUO `user.userId` into
    /// `amITradingWith`, `amIOfferedToTradeWith`, and `getTradeWith` (`String`).
    /// A nil id crashed after the photo line and again on Trade, Accept, and
    /// Decline. Nil becomes "" so an empty owner or other id still matches.
    /// Whitespace is kept. `idsMatch` would treat that nil as nobody.
    func testNilSellerIdMatchesEmptyTradeParticipant() {
        let dm = HLDataManager.sharedInstance
        let previousCurrent = dm.arrCurrentTrades
        let previousAll = dm.arrTrades
        let previousUserId = HulaUser.sharedInstance.userId
        defer {
            dm.arrCurrentTrades = previousCurrent
            dm.arrTrades = previousAll
            HulaUser.sharedInstance.userId = previousUserId
        }

        let seller = HulaUser()
        seller.userId = nil

        XCTAssertEqual(SellerTradeLookupPolicy.userId(seller.userId), "")
        XCTAssertEqual(SellerTradeLookupPolicy.userId(nil), "")
        XCTAssertEqual(SellerTradeLookupPolicy.userId(""), "")
        XCTAssertEqual(SellerTradeLookupPolicy.userId(" "), " ")
        XCTAssertEqual(SellerTradeLookupPolicy.userId(" me"), " me")
        XCTAssertEqual(SessionWritePolicy.stringValue(nil), SellerTradeLookupPolicy.userId(nil))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(seller.userId, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, nil))

        dm.arrTrades = []
        dm.arrCurrentTrades = [
            [
                "_id": "empty-owner",
                "owner_id": "",
                "other_id": "peer",
                "status": "active"
            ] as NSDictionary,
            [
                "_id": "space-owner",
                "owner_id": " ",
                "other_id": "x",
                "status": "active"
            ] as NSDictionary,
            [
                "_id": "real",
                "owner_id": "alice",
                "other_id": "bob",
                "status": "active"
            ] as NSDictionary,
            [
                "_id": "null-owner",
                "owner_id": NSNull(),
                "other_id": NSNull(),
                "status": "active"
            ] as NSDictionary
        ]

        XCTAssertTrue(dm.amITradingWith(seller.userId))
        XCTAssertTrue(dm.amITradingWith(nil))
        XCTAssertTrue(dm.amITradingWith(""))
        XCTAssertTrue(dm.amITradingWith(" "))
        XCTAssertTrue(dm.amITradingWith("alice"))
        XCTAssertTrue(dm.amITradingWith("bob"))
        XCTAssertTrue(dm.amITradingWith("peer"))
        XCTAssertFalse(dm.amITradingWith("dave"))
        XCTAssertFalse(dm.amITradingWith(" me"))
        XCTAssertFalse(dm.amITradingWith("alice "))

        XCTAssertEqual(dm.getTradeWith(seller.userId), "empty-owner")
        XCTAssertEqual(dm.getTradeWith(nil), "empty-owner")
        XCTAssertEqual(dm.getTradeWith(""), "empty-owner")
        XCTAssertEqual(dm.getTradeWith(" "), "space-owner")
        XCTAssertEqual(dm.getTradeWith("alice"), "real")
        XCTAssertEqual(dm.getTradeWith("bob"), "real")
        XCTAssertEqual(dm.getTradeWith("dave"), "")
        XCTAssertEqual(dm.getTradeWith(" me"), "")

        dm.arrCurrentTrades = [
            [
                "_id": "pend-empty",
                "owner_id": "me",
                "other_id": "",
                "status": "pending"
            ] as NSDictionary,
            [
                "_id": "pend-space",
                "owner_id": "me",
                "other_id": " ",
                "status": "pending"
            ] as NSDictionary,
            [
                "_id": "pend-alice",
                "owner_id": "me",
                "other_id": "alice",
                "status": "active"
            ] as NSDictionary
        ]
        XCTAssertTrue(dm.amIOfferedToTradeWith(seller.userId))
        XCTAssertTrue(dm.amIOfferedToTradeWith(nil))
        XCTAssertTrue(dm.amIOfferedToTradeWith(""))
        XCTAssertTrue(dm.amIOfferedToTradeWith(" "))
        XCTAssertFalse(dm.amIOfferedToTradeWith("alice"))
        XCTAssertFalse(dm.amIOfferedToTradeWith(" me"))
        XCTAssertEqual(dm.getTradeWith(seller.userId), "pend-empty")
        XCTAssertEqual(dm.getTradeWith(" "), "pend-space")
        XCTAssertEqual(dm.getTradeWith("alice"), "pend-alice")

        HulaUser.sharedInstance.userId = "me"
        dm.arrCurrentTrades = []
        dm.arrTrades = [
            [
                "_id": "incoming-empty",
                "owner_id": "",
                "other_id": "me",
                "status": "pending",
                "other_agree": false
            ] as NSDictionary,
            [
                "_id": "incoming-alice",
                "owner_id": "alice",
                "other_id": "me",
                "status": "pending",
                "other_agree": false
            ] as NSDictionary
        ]
        XCTAssertFalse(dm.amIOfferedToTradeWith(seller.userId))
        XCTAssertFalse(dm.amIOfferedToTradeWith(nil))
        XCTAssertFalse(dm.amIOfferedToTradeWith(""))
        XCTAssertFalse(dm.amIOfferedToTradeWith(" "))
        XCTAssertEqual(dm.getTradeWith(nil), "")
        XCTAssertEqual(dm.getTradeWith(""), "")
        XCTAssertTrue(dm.amIOfferedToTradeWith("alice"))
        XCTAssertEqual(dm.getTradeWith("alice"), "incoming-alice")
        XCTAssertFalse(dm.amIOfferedToTradeWith(" me"))
    }

    /// Barter cells and Past Trades passed IUO `productImage` into
    /// `getThumbFor(url: String)`. A nil image crashed before the thumb loaded.
    /// Both screens reuse ProfilePhotoPolicy.thumbURL. Nil and "" become the
    /// placeholder. Whitespace is kept. Home, search, and My Products already
    /// go through listingImageURL and are left alone.
    func testNilProductImageUsesPlaceholderThumbOnBarterAndPastTrades() {
        let product = HulaProduct()
        product.productImage = nil

        XCTAssertEqual(HLBarterScreenViewController.productThumbURL(product.productImage), HulaConstants.noProductThumb)
        XCTAssertEqual(HLPastTradeViewController.productThumbURL(product.productImage), HulaConstants.noProductThumb)
        XCTAssertEqual(HLBarterScreenViewController.productThumbURL(nil), HulaConstants.noProductThumb)
        XCTAssertEqual(HLPastTradeViewController.productThumbURL(nil), HulaConstants.noProductThumb)
        XCTAssertEqual(HLBarterScreenViewController.productThumbURL(""), HulaConstants.noProductThumb)
        XCTAssertEqual(HLPastTradeViewController.productThumbURL(""), HulaConstants.noProductThumb)
        XCTAssertEqual(
            HLBarterScreenViewController.productThumbURL(HulaConstants.transparentImg),
            HulaConstants.transparentImg
        )
        XCTAssertEqual(
            HLPastTradeViewController.productThumbURL(HulaConstants.transparentImg),
            HulaConstants.transparentImg
        )
        XCTAssertEqual(
            HLBarterScreenViewController.productThumbURL("https://hula.trading/files/products/lamp.jpg"),
            "https://hula.trading/files/products/tm_lamp.jpg"
        )
        XCTAssertEqual(
            HLPastTradeViewController.productThumbURL("https://hula.trading/files/products/lamp.jpg"),
            HLBarterScreenViewController.productThumbURL("https://hula.trading/files/products/lamp.jpg")
        )
        XCTAssertEqual(
            HLBarterScreenViewController.productThumbURL("https://hula.trading/files/products/lamp.jpg"),
            ProfilePhotoPolicy.thumbURL("https://hula.trading/files/products/lamp.jpg")
        )
        XCTAssertEqual(
            HLPastTradeViewController.productThumbURL(product.productImage),
            ProfilePhotoPolicy.thumbURL(nil)
        )

        XCTAssertEqual(HLBarterScreenViewController.productThumbURL(" "), CommonUtils.sharedInstance.getThumbFor(url: " "))
        XCTAssertEqual(
            HLPastTradeViewController.productThumbURL(" "),
            HLBarterScreenViewController.productThumbURL(" ")
        )
        XCTAssertNotEqual(HLBarterScreenViewController.productThumbURL(" "), HulaConstants.noProductThumb)
        XCTAssertNotEqual(HLBarterScreenViewController.productThumbURL(" "), "")
        XCTAssertEqual(
            HLBarterScreenViewController.productThumbURL(" https://hula.trading/a.jpg "),
            CommonUtils.sharedInstance.getThumbFor(url: " https://hula.trading/a.jpg ")
        )
        XCTAssertEqual(
            HLPastTradeViewController.productThumbURL(" https://hula.trading/a.jpg "),
            HLBarterScreenViewController.productThumbURL(" https://hula.trading/a.jpg ")
        )
        XCTAssertEqual(
            HLMyProductsViewController.listingImageURL(product.productImage),
            ""
        )
    }

    /// Dashboard lobby cells passed IUO `HulaUser.userId` into
    /// `userImageURL(userId: String)`. A nil viewer id crashed before `myImage`
    /// loaded. The instance builder now takes `String?` and maps a missing id
    /// to "". Whitespace-only ids stay empty because path encoding already
    /// rejects them. Do not add a second trim. Chat still passes `authorId`.
    func testNilViewerIdDoesNotCrashDashboardAvatarURL() {
        let viewer = HulaUser()
        viewer.userId = nil
        let encoded = HulaConstants.apiURL + "users/u%261/image"

        XCTAssertEqual(CommonUtils.sharedInstance.userImageURL(userId: nil), "")
        XCTAssertEqual(CommonUtils.sharedInstance.userImageURL(userId: viewer.userId), "")
        XCTAssertEqual(HLDashboardViewController.viewerImageURL(nil), "")
        XCTAssertEqual(HLDashboardViewController.viewerImageURL(viewer.userId), "")
        XCTAssertEqual(HLDashboardViewController.viewerImageURL(""), "")
        XCTAssertEqual(HLDashboardViewController.viewerImageURL("   "), "")
        XCTAssertEqual(
            HLDashboardViewController.viewerImageURL("   "),
            CommonUtils.sharedInstance.userImageURL(userId: "   ")
        )
        XCTAssertEqual(
            CommonUtils.sharedInstance.userImageURL(userId: "   "),
            CommonUtils.userImageURL(apiBase: HulaConstants.apiURL, userId: "   ") ?? ""
        )

        XCTAssertEqual(CommonUtils.sharedInstance.userImageURL(userId: "u&1"), encoded)
        XCTAssertEqual(HLDashboardViewController.viewerImageURL("u&1"), encoded)
        XCTAssertEqual(
            HLDashboardViewController.viewerImageURL(" u&1 "),
            CommonUtils.userImageURL(apiBase: HulaConstants.apiURL, userId: " u&1 ") ?? ""
        )
        XCTAssertEqual(
            CommonUtils.sharedInstance.userImageURL(userId: " u&1 "),
            HLDashboardViewController.viewerImageURL(" u&1 ")
        )
        XCTAssertNotEqual(HLDashboardViewController.viewerImageURL(" "), encoded)
        XCTAssertEqual(HLDashboardViewController.viewerImageURL(" "), "")

        XCTAssertEqual(
            CommonUtils.sharedInstance.userImageURL(userId: ChatMessageOwnershipPolicy.authorId(nil)),
            ""
        )
        XCTAssertEqual(ChatMessageOwnershipPolicy.authorId(NSNull()), "")
    }

    /// Complete-profile loads the in-progress product image when the local
    /// capture is nil. IUO `productImage` was passed into
    /// `loadImageFromURL(urlString: String)` and crashed. The helper returns
    /// the full URL. Nil and "" become "". Whitespace is kept. Do not route
    /// through `getThumbFor` or `productThumbURL`. Home, search, and My
    /// Products listing thumbs stay on listingImageURL. Instance
    /// `productImageURL(productId:)` stays `String`.
    func testNilProductImageUsesFullURLOnCompleteProfile() {
        let product = HulaProduct()
        product.productImage = nil
        let full = "https://hula.trading/files/products/lamp.jpg"

        XCTAssertEqual(HLCompleteProductProfileViewController.referenceImageURL(product.productImage), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.referenceImageURL(nil), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.referenceImageURL(""), "")
        XCTAssertEqual(
            UIImageView.resolvedImageURL(from: HLCompleteProductProfileViewController.referenceImageURL(nil))?.absoluteString,
            HulaConstants.noProductThumb
        )
        XCTAssertEqual(
            UIImageView.resolvedImageURL(from: HLCompleteProductProfileViewController.referenceImageURL(""))?.absoluteString,
            HulaConstants.noProductThumb
        )

        XCTAssertEqual(HLCompleteProductProfileViewController.referenceImageURL(full), full)
        XCTAssertNotEqual(
            HLCompleteProductProfileViewController.referenceImageURL(full),
            HLBarterScreenViewController.productThumbURL(full)
        )
        XCTAssertNotEqual(
            HLCompleteProductProfileViewController.referenceImageURL(nil),
            HLPastTradeViewController.productThumbURL(nil)
        )
        XCTAssertEqual(
            HLCompleteProductProfileViewController.referenceImageURL(HulaConstants.transparentImg),
            HulaConstants.transparentImg
        )
        XCTAssertEqual(HLCompleteProductProfileViewController.referenceImageURL(" "), " ")
        XCTAssertNotEqual(HLCompleteProductProfileViewController.referenceImageURL(" "), "")
        XCTAssertNotEqual(
            HLCompleteProductProfileViewController.referenceImageURL(" "),
            HulaConstants.noProductThumb
        )
        XCTAssertEqual(
            HLCompleteProductProfileViewController.referenceImageURL(" https://hula.trading/a.jpg "),
            " https://hula.trading/a.jpg "
        )
        XCTAssertNotEqual(
            HLCompleteProductProfileViewController.referenceImageURL(" https://hula.trading/a.jpg "),
            CommonUtils.sharedInstance.getThumbFor(url: " https://hula.trading/a.jpg ")
        )

        XCTAssertEqual(HLMyProductsViewController.listingImageURL(product.productImage), "")
        XCTAssertEqual(HLHomeViewController.listingImageURL(nil), "")
        XCTAssertEqual(HLSearchResultViewController.listingImageURL(" kept"), " kept")
        XCTAssertEqual(
            CommonUtils.sharedInstance.productImageURL(productId: "p1"),
            CommonUtils.productImageURL(apiBase: HulaConstants.apiURL, productId: "p1") ?? ""
        )
        XCTAssertNotEqual(
            CommonUtils.sharedInstance.productImageURL(productId: "p1"),
            HLCompleteProductProfileViewController.referenceImageURL("p1")
        )
    }

    /// Settings copies nick, email, full name, bio, and zip into the field
    /// editor's non-optional previous value. Those fields are implicitly
    /// unwrapped, so a nil value crashed before the editor opened. Nil and
    /// "" become "". Whitespace is kept. A one-character field is still the
    /// previous value, but `hasDisplayValue` stays false until count > 1.
    func testNilSettingsFieldDoesNotCrashEditorPreviousValue() {
        let user = HulaUser()
        user.userNick = nil
        user.userEmail = nil
        user.userName = nil
        user.userBio = nil
        user.zip = nil

        XCTAssertEqual(HLSettingViewController.editorPreviousValue(user.userNick), "")
        XCTAssertEqual(HLSettingViewController.editorPreviousValue(user.userEmail), "")
        XCTAssertEqual(HLSettingViewController.editorPreviousValue(user.userName), "")
        XCTAssertEqual(HLSettingViewController.editorPreviousValue(user.userBio), "")
        XCTAssertEqual(HLSettingViewController.editorPreviousValue(user.zip), "")
        XCTAssertEqual(HLSettingViewController.editorPreviousValue(nil), "")
        XCTAssertEqual(HLSettingViewController.editorPreviousValue(""), "")
        XCTAssertEqual(
            HLSettingViewController.editorPreviousValue(user.userNick),
            SessionWritePolicy.stringValue(user.userNick)
        )
        XCTAssertEqual(HLSettingViewController.editorPreviousValue(nil).characters.count, 0)

        XCTAssertEqual(HLSettingViewController.editorPreviousValue(" "), " ")
        XCTAssertNotEqual(HLSettingViewController.editorPreviousValue(" "), "")
        XCTAssertEqual(HLSettingViewController.editorPreviousValue(" ").characters.count, 1)
        XCTAssertEqual(HLSettingViewController.editorPreviousValue(" 94107 "), " 94107 ")
        XCTAssertEqual(HLSettingViewController.editorPreviousValue("  nick"), "  nick")
        XCTAssertEqual(HLSettingViewController.editorPreviousValue("a"), "a")
        XCTAssertFalse(HLSettingViewController.hasDisplayValue("a"))
        XCTAssertFalse(HLSettingViewController.hasDisplayValue(nil))
        XCTAssertFalse(HLSettingViewController.hasDisplayValue(""))
        XCTAssertFalse(HLSettingViewController.hasDisplayValue(" "))
        XCTAssertFalse(UserIdentityPolicy.hasDisplayValue("a"))
        XCTAssertTrue(HLSettingViewController.hasDisplayValue("ab"))
        XCTAssertTrue(HLSettingViewController.hasDisplayValue("ok"))

        XCTAssertEqual(HLSettingViewController.editorPreviousValue("ada"), "ada")
        XCTAssertEqual(HLSettingViewController.editorPreviousValue("ada@hula.trading"), "ada@hula.trading")
        XCTAssertEqual(HLSettingViewController.editorPreviousValue("Ada Lovelace"), "Ada Lovelace")
        XCTAssertEqual(HLSettingViewController.editorPreviousValue("trades plants"), "trades plants")
        XCTAssertEqual(HLSettingViewController.editorPreviousValue("94107"), "94107")
    }

    /// Product detail passed IUO `productOwner` and search user rows passed
    /// IUO `productId` into `getUserProfile(userId: String)`. A nil id crashed
    /// before the request. Nil, blank, and whitespace-only ids skip without a
    /// callback. Path encoding is unchanged, including its existing trim.
    /// Product modal `getProduct` is also `String?`. Past-trade `getProduct`
    /// stays `String`.
    func testNilUserIdSkipsProfileRequestWithoutCallback() {
        let detailProduct = HulaProduct()
        detailProduct.productOwner = nil
        let searchUser = HulaProduct()
        searchUser.productId = nil
        searchUser.productCategoryId = "xx_user"
        let base = "https://hula.trading/api/"
        var callbacks = 0
        let manager = HLDataManager.sharedInstance

        manager.getUserProfile(userId: detailProduct.productOwner) { _, _, _ in
            callbacks += 1
        }
        manager.getUserProfile(userId: searchUser.productId) { _, _, _ in
            callbacks += 1
        }
        manager.getUserProfile(userId: nil) { _, _, _ in
            callbacks += 1
        }
        manager.getUserProfile(userId: "") { _, _, _ in
            callbacks += 1
        }
        manager.getUserProfile(userId: "   ") { _, _, _ in
            callbacks += 1
        }
        manager.getUserProfile(userId: "\n") { _, _, _ in
            callbacks += 1
        }
        XCTAssertEqual(callbacks, 0)

        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: detailProduct.productOwner))
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: searchUser.productId))
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: nil))
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: ""))
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: "   "))
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: "\n"))
        XCTAssertNil(CommonUtils.userResourceURL(apiBase: base, userId: "   "))

        XCTAssertEqual(
            HLDataManager.userProfileURL(apiBase: base, userId: "u&1"),
            "https://hula.trading/api/users/u%261"
        )
        XCTAssertEqual(
            HLDataManager.userProfileURL(apiBase: base, userId: "u&1"),
            CommonUtils.userResourceURL(apiBase: base, userId: "u&1")
        )
        XCTAssertEqual(
            HLDataManager.userProfileURL(apiBase: base, userId: " u&1 "),
            CommonUtils.userResourceURL(apiBase: base, userId: " u&1 ")
        )
        XCTAssertEqual(
            HLDataManager.userProfileURL(apiBase: base, userId: " u&1 "),
            "https://hula.trading/api/users/u%261"
        )
        XCTAssertNotEqual(
            HLDataManager.userProfileURL(apiBase: base, userId: " u&1 "),
            "https://hula.trading/api/users/%20u%261%20"
        )

        detailProduct.productOwner = "owner/1"
        XCTAssertEqual(
            HLDataManager.userProfileURL(apiBase: base, userId: detailProduct.productOwner),
            "https://hula.trading/api/users/owner%2F1"
        )
        searchUser.productId = "user=9"
        XCTAssertEqual(
            HLDataManager.userProfileURL(apiBase: base, userId: searchUser.productId),
            "https://hula.trading/api/users/user%3D9"
        )

        XCTAssertNil(HLDataManager.productURL(apiBase: base, productId: nil))
        XCTAssertEqual(
            HLDataManager.productURL(apiBase: base, productId: "p&1"),
            "https://hula.trading/api/products/p%261"
        )
    }

    /// Product modal `refreshProduct` passed IUO `product.productId` into
    /// `getProduct(productId: String)`. A nil id crashed before the request.
    /// Nil, blank, and whitespace-only ids skip without a callback. Path
    /// encoding is unchanged, including its existing trim. Past-trade
    /// `getProduct` stays `String`: a missing URL still callbacks an empty
    /// product when the viewer has an id, and stays silent when they do not.
    func testNilProductIdSkipsProductRequestWithoutCallback() {
        let modalProduct = HulaProduct()
        modalProduct.productId = nil
        let base = "https://hula.trading/api/"
        var callbacks = 0
        let manager = HLDataManager.sharedInstance

        manager.getProduct(productId: modalProduct.productId) { _ in
            callbacks += 1
        }
        manager.getProduct(productId: nil) { _ in
            callbacks += 1
        }
        manager.getProduct(productId: "") { _ in
            callbacks += 1
        }
        manager.getProduct(productId: "   ") { _ in
            callbacks += 1
        }
        manager.getProduct(productId: "\n") { _ in
            callbacks += 1
        }
        XCTAssertEqual(callbacks, 0)

        XCTAssertNil(HLDataManager.productURL(apiBase: base, productId: modalProduct.productId))
        XCTAssertNil(HLDataManager.productURL(apiBase: base, productId: nil))
        XCTAssertNil(HLDataManager.productURL(apiBase: base, productId: ""))
        XCTAssertNil(HLDataManager.productURL(apiBase: base, productId: "   "))
        XCTAssertNil(HLDataManager.productURL(apiBase: base, productId: "\n"))
        XCTAssertNil(CommonUtils.productResourceURL(apiBase: base, productId: "   "))
        XCTAssertNil(CommonUtils.productResourceURL(apiBase: base, productId: modalProduct.productId))

        XCTAssertEqual(
            HLDataManager.productURL(apiBase: base, productId: "p&1"),
            "https://hula.trading/api/products/p%261"
        )
        XCTAssertEqual(
            HLDataManager.productURL(apiBase: base, productId: "p&1"),
            CommonUtils.productResourceURL(apiBase: base, productId: "p&1")
        )
        XCTAssertEqual(
            HLDataManager.productURL(apiBase: base, productId: " p&1 "),
            CommonUtils.productResourceURL(apiBase: base, productId: " p&1 ")
        )
        XCTAssertEqual(
            HLDataManager.productURL(apiBase: base, productId: " p&1 "),
            "https://hula.trading/api/products/p%261"
        )
        XCTAssertNotEqual(
            HLDataManager.productURL(apiBase: base, productId: " p&1 "),
            "https://hula.trading/api/products/%20p%261%20"
        )

        modalProduct.productId = "prod/1"
        XCTAssertEqual(
            HLDataManager.productURL(apiBase: base, productId: modalProduct.productId),
            "https://hula.trading/api/products/prod%2F1"
        )
        XCTAssertEqual(
            HLDataManager.productURL(apiBase: base, productId: modalProduct.productId),
            CommonUtils.productResourceURL(apiBase: base, productId: "prod/1")
        )

        XCTAssertNil(HLPastTradeViewController.productURL(apiBase: base, productId: nil))
        XCTAssertNil(HLPastTradeViewController.productURL(apiBase: base, productId: ""))
        XCTAssertNil(HLPastTradeViewController.productURL(apiBase: base, productId: "   "))
        XCTAssertEqual(
            HLPastTradeViewController.productURL(apiBase: base, productId: "p&1"),
            "https://hula.trading/api/products/p%261"
        )
        XCTAssertEqual(
            HLPastTradeViewController.productURL(apiBase: base, productId: "p&1"),
            HLDataManager.productURL(apiBase: base, productId: "p&1")
        )

        let previousUserId = HulaUser.sharedInstance.userId
        defer {
            HulaUser.sharedInstance.userId = previousUserId
        }
        let past = HLPastTradeViewController()
        var pastCallbacks = 0
        HulaUser.sharedInstance.userId = nil
        past.getProduct(productId: "") { _ in
            pastCallbacks += 1
        }
        past.getProduct(productId: "   ") { _ in
            pastCallbacks += 1
        }
        XCTAssertEqual(pastCallbacks, 0)

        HulaUser.sharedInstance.userId = "viewer"
        past.getProduct(productId: "") { product in
            pastCallbacks += 1
            XCTAssertEqual(product.productId, "")
            XCTAssertEqual(product.productName, "")
        }
        past.getProduct(productId: "   ") { product in
            pastCallbacks += 1
            XCTAssertEqual(product.productId, "")
        }
        past.getProduct(productId: "\n") { product in
            pastCallbacks += 1
            XCTAssertEqual(product.productId, "")
        }
        XCTAssertEqual(pastCallbacks, 3)
    }

    /// Product modal video upload passed IUO `product.productId` into
    /// `uploadVideo(productId: String)`. A nil id was interpolated as the
    /// literal "nil" in multipart `product_id`. Nil callbacks failure before
    /// the body is built, including when the video file is present. Do not
    /// trim. `""` and `" "` still upload as themselves and are not
    /// percent-encoded. `requestVideoURL` still encodes its path. Product
    /// fetch still skips nil with no callback. Past-trade `getProduct` stays
    /// `String`.
    func testNilProductIdFailsVideoUploadBeforeMultipartBody() {
        let modalProduct = HulaProduct()
        modalProduct.productId = nil
        XCTAssertNil(HLDataManager.MediaUploadPolicy.productIdField(modalProduct.productId))
        XCTAssertNil(HLDataManager.MediaUploadPolicy.productIdField(nil))
        XCTAssertNil(HLDataManager.MediaUploadPolicy.videoFormFields(productId: nil, tradeId: "t1"))
        XCTAssertNil(HLDataManager.MediaUploadPolicy.videoFormFields(productId: modalProduct.productId, tradeId: ""))

        XCTAssertEqual(HLDataManager.MediaUploadPolicy.productIdField(""), "")
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.productIdField(" "), " ")
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.productIdField("   "), "   ")
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.productIdField("\n"), "\n")
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.productIdField(" p&1 "), " p&1 ")
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.productIdField("prod/1"), "prod/1")
        XCTAssertNotEqual(HLDataManager.MediaUploadPolicy.productIdField(" p&1 "), "p&1")
        XCTAssertNotEqual(HLDataManager.MediaUploadPolicy.productIdField(" p&1 "), "p%261")
        XCTAssertNotEqual(HLDataManager.MediaUploadPolicy.productIdField("prod/1"), "prod_1")

        let emptyFields = HLDataManager.MediaUploadPolicy.videoFormFields(productId: "", tradeId: "t1")
        XCTAssertEqual(emptyFields?["product_id"], "")
        XCTAssertEqual(emptyFields?["trade_id"], "t1")
        let spaceFields = HLDataManager.MediaUploadPolicy.videoFormFields(productId: " ", tradeId: " ")
        XCTAssertEqual(spaceFields?["product_id"], " ")
        XCTAssertEqual(spaceFields?["trade_id"], " ")
        let paddedFields = HLDataManager.MediaUploadPolicy.videoFormFields(productId: " p&1 ", tradeId: "t&2")
        XCTAssertEqual(paddedFields?["product_id"], " p&1 ")
        XCTAssertEqual(paddedFields?["trade_id"], "t&2")

        XCTAssertEqual(
            VideoProofUploadPolicy.fileName(productId: "prod/1", tradeId: "t:1"),
            "videoproof_prod_1_t_1.mov"
        )
        XCTAssertNil(HLProductModalViewController.requestVideoURL(
            apiBase: "https://hula.trading/api/",
            productId: nil,
            tradeId: "t1"
        ))
        XCTAssertEqual(
            HLProductModalViewController.requestVideoURL(
                apiBase: "https://hula.trading/api/",
                productId: "p/1",
                tradeId: "t&2"
            ),
            "https://hula.trading/api/products/p%2F1/requestvideo/t%262"
        )

        let manager = HLDataManager.sharedInstance
        guard let fields = paddedFields else {
            XCTFail("padded product id must still be posted")
            return
        }
        let raw: [UInt8] = [0x01, 0x02]
        let payload = NSData(bytes: raw, length: raw.count) as Data
        let body = manager.createBody(
            parameters: fields,
            boundary: "BOUND",
            data: payload,
            mimeType: "video/mp4",
            filename: "video.mp4"
        )
        guard let text = String(data: body, encoding: .utf8) else {
            XCTFail("multipart body was not UTF-8")
            return
        }
        XCTAssertTrue(text.contains("name=\"product_id\"\r\n\r\n p&1 \r\n"))
        XCTAssertTrue(text.contains("name=\"trade_id\"\r\n\r\nt&2\r\n"))
        XCTAssertFalse(text.contains("name=\"product_id\"\r\n\r\nnil\r\n"))
        XCTAssertFalse(text.contains("name=\"product_id\"\r\n\r\np%261\r\n"))
        XCTAssertFalse(text.contains("name=\"product_id\"\r\n\r\np&1\r\n"))

        guard let empty = emptyFields else {
            XCTFail("empty product id must still be posted")
            return
        }
        let emptyBody = manager.createBody(
            parameters: empty,
            boundary: "BOUND",
            data: payload,
            mimeType: "video/mp4",
            filename: "video.mp4"
        )
        guard let emptyText = String(data: emptyBody, encoding: .utf8) else {
            XCTFail("empty multipart body was not UTF-8")
            return
        }
        XCTAssertTrue(emptyText.contains("name=\"product_id\"\r\n\r\n\r\n"))
        XCTAssertFalse(emptyText.contains("name=\"product_id\"\r\n\r\nnil\r\n"))

        var productCallbacks = 0
        manager.getProduct(productId: nil) { _ in
            productCallbacks += 1
        }
        XCTAssertEqual(productCallbacks, 0)

        var callbacks = 0
        manager.uploadVideo("/no/such/hula-video-proof.mp4", productId: modalProduct.productId, tradeId: "t1") { ok, json in
            callbacks += 1
            XCTAssertFalse(ok)
            XCTAssertNil(json)
        }
        manager.uploadVideo("/no/such/hula-video-proof.mp4", productId: "prod-1", tradeId: "t1") { ok, json in
            callbacks += 1
            XCTAssertFalse(ok)
            XCTAssertNil(json)
        }
        XCTAssertEqual(callbacks, 2)

        let path = (NSTemporaryDirectory() as NSString).appendingPathComponent("hula-nil-product-video-proof.mp4")
        let fileBytes = NSData(bytes: raw, length: raw.count)
        XCTAssertTrue(fileBytes.write(toFile: path, atomically: true))
        defer {
            if FileManager.default.fileExists(atPath: path) {
                do {
                    try FileManager.default.removeItem(atPath: path)
                } catch {
                    XCTFail("could not remove temp video")
                }
            }
        }
        var presentFileCallbacks = 0
        manager.uploadVideo(path, productId: modalProduct.productId, tradeId: "trade-1") { ok, json in
            presentFileCallbacks += 1
            XCTAssertFalse(ok)
            XCTAssertNil(json)
        }
        manager.uploadVideo(path, productId: nil, tradeId: "") { ok, json in
            presentFileCallbacks += 1
            XCTAssertFalse(ok)
            XCTAssertNil(json)
        }
        XCTAssertEqual(presentFileCallbacks, 2)
    }

    /// Barter product selection assigned IUO `thisTrade.tradeId` (`String!`) to
    /// `HLProductModalViewController.currentTradeId` (`String`, default "").
    /// A nil trade id crashed before the modal was presented. Nil maps to "".
    /// Do not trim. `liveBarterRequestURL` still skips a blank id.
    /// `isVideoRequested` / `videoURL` still trim-reject blank. `uploadVideo`
    /// still takes a non-optional trade id and posts it untrimmed.
    /// `other_agree` / `isTradeAgreed` stay non-optional Bool defaults false.
    func testNilTradeIdDoesNotCrashProductModalSelection() {
        let trade = HulaTrade()
        trade.tradeId = nil
        XCTAssertFalse(trade.other_agree)

        let modal = HLProductModalViewController()
        XCTAssertEqual(modal.currentTradeId, "")
        XCTAssertFalse(modal.isTradeAgreed)

        modal.currentTradeId = HLBarterScreenViewController.modalTradeId(trade.tradeId)
        modal.isTradeAgreed = trade.other_agree
        XCTAssertEqual(modal.currentTradeId, "")
        XCTAssertEqual(modal.currentTradeId.characters.count, 0)
        XCTAssertFalse(modal.isTradeAgreed)

        XCTAssertEqual(HLBarterScreenViewController.modalTradeId(nil), "")
        XCTAssertEqual(HLBarterScreenViewController.modalTradeId(""), "")
        XCTAssertEqual(HLBarterScreenViewController.modalTradeId(" "), " ")
        XCTAssertNotEqual(HLBarterScreenViewController.modalTradeId(" "), "")
        XCTAssertEqual(HLBarterScreenViewController.modalTradeId(" ").characters.count, 1)
        XCTAssertEqual(HLBarterScreenViewController.modalTradeId("   "), "   ")
        XCTAssertEqual(HLBarterScreenViewController.modalTradeId("\n"), "\n")
        XCTAssertEqual(HLBarterScreenViewController.modalTradeId(" t1 "), " t1 ")
        XCTAssertNotEqual(HLBarterScreenViewController.modalTradeId(" t1 "), "t1")
        XCTAssertEqual(HLBarterScreenViewController.modalTradeId("t1"), "t1")

        trade.tradeId = " t1 "
        trade.other_agree = true
        modal.currentTradeId = HLBarterScreenViewController.modalTradeId(trade.tradeId)
        modal.isTradeAgreed = trade.other_agree
        XCTAssertEqual(modal.currentTradeId, " t1 ")
        XCTAssertTrue(modal.isTradeAgreed)

        trade.tradeId = ""
        modal.currentTradeId = HLBarterScreenViewController.modalTradeId(trade.tradeId)
        XCTAssertEqual(modal.currentTradeId, "")

        let base = "https://hula.trading/api/"
        XCTAssertNil(HLBarterScreenViewController.liveBarterRequestURL(apiBase: base, tradeId: nil))
        XCTAssertNil(HLBarterScreenViewController.liveBarterRequestURL(apiBase: base, tradeId: ""))
        XCTAssertNil(HLBarterScreenViewController.liveBarterRequestURL(apiBase: base, tradeId: " "))
        XCTAssertNil(HLBarterScreenViewController.liveBarterRequestURL(apiBase: base, tradeId: "   "))
        XCTAssertNil(HLBarterScreenViewController.liveBarterRequestURL(apiBase: base, tradeId: "\n"))
        XCTAssertEqual(
            HLBarterScreenViewController.liveBarterRequestURL(apiBase: base, tradeId: " t1 "),
            "https://hula.trading/api/live_barter/t1"
        )
        XCTAssertEqual(
            HLBarterScreenViewController.liveBarterRequestURL(apiBase: base, tradeId: "t&1"),
            "https://hula.trading/api/live_barter/t%261"
        )
        XCTAssertNotEqual(
            HLBarterScreenViewController.modalTradeId(" t1 "),
            "t1"
        )

        XCTAssertFalse(HulaProduct.isVideoRequested(["t1": true], forTradeId: nil))
        XCTAssertFalse(HulaProduct.isVideoRequested(["t1": true], forTradeId: ""))
        XCTAssertFalse(HulaProduct.isVideoRequested(["t1": true], forTradeId: " "))
        XCTAssertFalse(HulaProduct.isVideoRequested(["t1": true], forTradeId: "\n"))
        XCTAssertFalse(HulaProduct.isVideoRequested(nil, forTradeId: "t1"))
        XCTAssertTrue(HulaProduct.isVideoRequested(["t1": true], forTradeId: " t1 "))
        XCTAssertFalse(HulaProduct.isVideoRequested([" t1 ": true], forTradeId: " t1 "))
        XCTAssertEqual(HulaProduct.videoURL(["t1": "http://v"], forTradeId: nil), "")
        XCTAssertEqual(HulaProduct.videoURL(["t1": "http://v"], forTradeId: " "), "")
        XCTAssertEqual(HulaProduct.videoURL(nil, forTradeId: "t1"), "")
        XCTAssertEqual(HulaProduct.videoURL(["t1": "http://v"], forTradeId: " t1 "), "http://v")
        XCTAssertEqual(HulaProduct.videoURL([" t1 ": "http://v"], forTradeId: " t1 "), "")

        let paddedFields = HLDataManager.MediaUploadPolicy.videoFormFields(productId: "p1", tradeId: " t1 ")
        XCTAssertEqual(paddedFields?["product_id"], "p1")
        XCTAssertEqual(paddedFields?["trade_id"], " t1 ")
        XCTAssertNil(HLDataManager.MediaUploadPolicy.videoFormFields(productId: nil, tradeId: " t1 "))
        XCTAssertEqual(
            VideoProofUploadPolicy.fileName(productId: "p", tradeId: HLBarterScreenViewController.modalTradeId(nil)),
            "videoproof_p_.mov"
        )
        XCTAssertEqual(
            VideoProofUploadPolicy.fileName(productId: "p", tradeId: HLBarterScreenViewController.modalTradeId(" t/1 ")),
            "videoproof_p_ t_1 .mov"
        )
        XCTAssertEqual(HLBarterScreenViewController.modalTradeId(" t/1 "), " t/1 ")
    }

    /// Barter inventory load and `updateProductsFromTrade` passed IUO
    /// `HulaUser.sharedInstance.userId` (`String!`) into
    /// `getUserProducts(user: String)`. A nil viewer crashed at the call
    /// before `hasUserId` could `taskCallback(false, [])`. Nil and empty
    /// viewers take that callback and do not fetch, even when the argument
    /// is a real id. A signed-in viewer still skips nil, blank, and
    /// whitespace-only ids through `userProductsURL`. Do not trim. `" u&1 "`
    /// still encodes as `u%261`. `otherUserId` stays `""` until a trade
    /// assigns a counterparty.
    func testNilViewerIdCallbacksFailedBarterInventoryWithoutFetch() {
        let screen = HLBarterScreenViewController()
        XCTAssertEqual(screen.otherUserId, "")
        XCTAssertEqual(screen.otherUserId.characters.count, 0)

        let previousUserId = HulaUser.sharedInstance.userId
        defer {
            HulaUser.sharedInstance.userId = previousUserId
        }

        var callbacks = 0
        HulaUser.sharedInstance.userId = nil
        screen.getUserProducts(user: HulaUser.sharedInstance.userId) { ok, products in
            callbacks += 1
            XCTAssertFalse(ok)
            XCTAssertEqual(products.count, 0)
        }
        screen.getUserProducts(user: nil) { ok, products in
            callbacks += 1
            XCTAssertFalse(ok)
            XCTAssertEqual(products.count, 0)
        }
        screen.getUserProducts(user: "u1") { ok, products in
            callbacks += 1
            XCTAssertFalse(ok)
            XCTAssertEqual(products.count, 0)
        }
        HulaUser.sharedInstance.userId = ""
        screen.getUserProducts(user: HulaUser.sharedInstance.userId) { ok, products in
            callbacks += 1
            XCTAssertFalse(ok)
            XCTAssertEqual(products.count, 0)
        }
        XCTAssertEqual(callbacks, 4)

        HulaUser.sharedInstance.userId = "viewer"
        screen.otherUserId = ""
        screen.getUserProducts(user: screen.otherUserId) { ok, products in
            callbacks += 1
            XCTAssertFalse(ok)
            XCTAssertEqual(products.count, 0)
        }
        screen.getUserProducts(user: nil) { ok, products in
            callbacks += 1
            XCTAssertFalse(ok)
            XCTAssertEqual(products.count, 0)
        }
        screen.getUserProducts(user: "") { ok, products in
            callbacks += 1
            XCTAssertFalse(ok)
            XCTAssertEqual(products.count, 0)
        }
        screen.getUserProducts(user: " ") { ok, products in
            callbacks += 1
            XCTAssertFalse(ok)
            XCTAssertEqual(products.count, 0)
        }
        screen.getUserProducts(user: "   ") { ok, products in
            callbacks += 1
            XCTAssertFalse(ok)
            XCTAssertEqual(products.count, 0)
        }
        screen.getUserProducts(user: "\n") { ok, products in
            callbacks += 1
            XCTAssertFalse(ok)
            XCTAssertEqual(products.count, 0)
        }
        XCTAssertEqual(callbacks, 10)
        XCTAssertEqual(screen.otherUserId, "")

        XCTAssertFalse(HLBarterScreenViewController.hasUserId(nil))
        XCTAssertFalse(HLBarterScreenViewController.hasUserId(""))
        XCTAssertTrue(HLBarterScreenViewController.hasUserId(" "))
        XCTAssertTrue(HLBarterScreenViewController.hasUserId("viewer"))

        let base = "https://hula.trading/api/"
        XCTAssertNil(HLBarterScreenViewController.userProductsURL(apiBase: base, userId: nil))
        XCTAssertNil(HLBarterScreenViewController.userProductsURL(apiBase: base, userId: ""))
        XCTAssertNil(HLBarterScreenViewController.userProductsURL(apiBase: base, userId: " "))
        XCTAssertNil(HLBarterScreenViewController.userProductsURL(apiBase: base, userId: "   "))
        XCTAssertNil(HLBarterScreenViewController.userProductsURL(apiBase: base, userId: "\n"))
        XCTAssertEqual(
            HLBarterScreenViewController.userProductsURL(apiBase: base, userId: "u&1"),
            "https://hula.trading/api/products/user/u%261"
        )
        XCTAssertEqual(
            HLBarterScreenViewController.userProductsURL(apiBase: base, userId: " u&1 "),
            "https://hula.trading/api/products/user/u%261"
        )
        XCTAssertEqual(
            HLBarterScreenViewController.userProductsURL(apiBase: base, userId: " u&1 "),
            HLBarterScreenViewController.userProductsURL(apiBase: base, userId: "u&1")
        )
        XCTAssertNotEqual(
            HLBarterScreenViewController.userProductsURL(apiBase: base, userId: " u&1 "),
            "https://hula.trading/api/products/user/%20u%261%20"
        )
        XCTAssertEqual(
            HLBarterScreenViewController.userProductsURL(apiBase: base, userId: "u/1"),
            "https://hula.trading/api/products/user/u%2F1"
        )
    }

    /// Edit-product title (tag 10) and description (tag 40) assigned IUO
    /// `product.productName` / `product.productDescription` (`String!`) to
    /// local `previous: String`. A nil field crashed before the text editor
    /// was pushed. Both now use `editorPreviousText` (`LabelMetricsPolicy.text`):
    /// nil becomes `""`, and whitespace is kept. Category and condition already
    /// used that helper on label text. Label assignments stay `UILabel.text`
    /// (`String?`). `FormFieldPolicy.encoded` remains the separate PUT path
    /// and must not replace the editor seed (`"a&b"` stays `"a&b"` here).
    func testNilProductTitleAndDescriptionSeedEditorAsEmptyWithoutTrim() {
        let product = HulaProduct()
        product.productName = nil
        product.productDescription = nil
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productName), "")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productDescription), "")
        XCTAssertEqual(
            HLEditProductMainViewController.editorPreviousText(product.productName).characters.count,
            0
        )
        XCTAssertEqual(
            HLEditProductMainViewController.editorPreviousText(product.productDescription).characters.count,
            0
        )

        product.productName = ""
        product.productDescription = ""
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productName), "")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productDescription), "")

        product.productName = " "
        product.productDescription = "   "
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productName), " ")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productDescription), "   ")
        XCTAssertNotEqual(HLEditProductMainViewController.editorPreviousText(product.productName), "")
        XCTAssertNotEqual(HLEditProductMainViewController.editorPreviousText(product.productDescription), "")
        XCTAssertEqual(
            HLEditProductMainViewController.editorPreviousText(product.productName).characters.count,
            1
        )
        XCTAssertEqual(
            HLEditProductMainViewController.editorPreviousText(product.productDescription).characters.count,
            3
        )

        product.productName = "\n"
        product.productDescription = " \n "
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productName), "\n")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productDescription), " \n ")
        XCTAssertNotEqual(HLEditProductMainViewController.editorPreviousText(product.productName), "")

        product.productName = "a"
        product.productDescription = " bike "
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productName), "a")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productDescription), " bike ")
        XCTAssertNotEqual(
            HLEditProductMainViewController.editorPreviousText(product.productDescription),
            "bike"
        )

        product.productName = " t&1 "
        product.productDescription = " line\n2 "
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productName), " t&1 ")
        XCTAssertEqual(
            HLEditProductMainViewController.editorPreviousText(product.productDescription),
            " line\n2 "
        )
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText("a&b"), "a&b")
        XCTAssertNotEqual(FormFieldPolicy.encoded("a&b"), "a&b")
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertEqual(
            LabelMetricsPolicy.text(product.productName),
            HLEditProductMainViewController.editorPreviousText(product.productName)
        )

        product.productName = nil
        product.productDescription = " "
        XCTAssertEqual(FormFieldPolicy.encoded(product.productName), "")
        XCTAssertEqual(FormFieldPolicy.encoded(product.productDescription), FormFieldPolicy.encoded(" "))
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productDescription), " ")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(nil), "")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(" Used "), " Used ")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(" "), " ")
    }

    /// `HLProductEditTextViewController.viewDidLoad` compared IUO
    /// `product.productCondition` (`String!`) to `"new"`. A nil condition
    /// crashed while loading the title, description, category, and condition
    /// editors. `selectsNewCondition` treats nil as not new, so the existing
    /// else branch selects used. Exact `"new"` stays selected. Do not trim.
    /// `"New"`, `" new "`, `""`, `" "`, `"\n"`, and `"used"` stay on the used
    /// branch. `saveAction` still assigns `editableTextView.text` onto
    /// `productName` / `productDescription`. Category selection is unchanged.
    /// Detail and modal `localizedCondition` stay a separate display path.
    func testNilProductConditionSelectsUsedInTextEditorWithoutTrim() {
        func stored(_ raw: String?) -> String? {
            return raw
        }

        let product = HulaProduct()
        product.productName = " bike "
        product.productDescription = " line\n2 "
        product.productCondition = nil
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(product.productCondition))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(nil))
        XCTAssertNil(stored(product.productCondition))
        XCTAssertEqual(stored(product.productName), stored(" bike "))
        XCTAssertEqual(stored(product.productDescription), stored(" line\n2 "))

        product.productCondition = ""
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(product.productCondition))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(""))
        XCTAssertEqual(stored(product.productCondition), stored(""))

        product.productCondition = " "
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(product.productCondition))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(" "))
        XCTAssertNotEqual(stored(product.productCondition), stored(""))
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productCondition).characters.count, 1)

        product.productCondition = "   "
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(product.productCondition))
        XCTAssertEqual(stored(product.productCondition), stored("   "))
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(product.productCondition).characters.count, 3)

        product.productCondition = "\n"
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(product.productCondition))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition("\n"))
        XCTAssertEqual(stored(product.productCondition), stored("\n"))

        product.productCondition = " \n "
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(product.productCondition))
        XCTAssertEqual(stored(product.productCondition), stored(" \n "))

        product.productCondition = "New"
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(product.productCondition))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition("New"))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition("NEW"))
        XCTAssertEqual(stored(product.productCondition), stored("New"))

        product.productCondition = " new "
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(product.productCondition))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(" new "))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition("new "))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(" new"))
        XCTAssertEqual(stored(product.productCondition), stored(" new "))
        XCTAssertEqual(
            HLEditProductMainViewController.editorPreviousText(product.productCondition),
            " new "
        )
        XCTAssertNotEqual(
            HLEditProductMainViewController.editorPreviousText(product.productCondition),
            "new"
        )

        product.productCondition = "used"
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(product.productCondition))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition("used"))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition("Used"))
        XCTAssertEqual(stored(product.productCondition), stored("used"))

        product.productCondition = "new"
        XCTAssertTrue(HLProductEditTextViewController.selectsNewCondition(product.productCondition))
        XCTAssertTrue(HLProductEditTextViewController.selectsNewCondition("new"))
        XCTAssertEqual(stored(product.productCondition), stored("new"))
        XCTAssertEqual(stored(product.productName), stored(" bike "))
        XCTAssertEqual(stored(product.productDescription), stored(" line\n2 "))

        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition("a&b"))
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded("new"), "new")
        XCTAssertNotEqual(FormFieldPolicy.encoded("a&b"), "new")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(nil), "")
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(
            HLEditProductMainViewController.editorPreviousText(nil)
        ))
    }

    /// `HLSearchResultViewController.getFilteredList` compared IUO
    /// `hprod.productCondition` (`String!`) to `filterCondition` (`String`,
    /// default `"all"`). When the filter is not `"all"`, a nil condition
    /// crashed before the row was classified. `conditionMatchesFilter` treats
    /// nil as not equal to the filter, so the condition stays invalid.
    /// Filter `"all"` still accepts every condition, including nil, `""`, and
    /// `" new "`. Exact match stays valid. Do not trim. `"new"` matches
    /// `"new"`. `"New"`, `" new "`, `""`, `" "`, `"\n"`, and `"used"` do not
    /// match `"new"`. Reputation, distance, and owner exclusion are unchanged.
    /// Editor `selectsNewCondition` and detail/modal `localizedCondition` stay
    /// separate paths.
    func testNilProductConditionDoesNotMatchSearchFilterWithoutTrim() {
        func stored(_ raw: String?) -> String? {
            return raw
        }

        let product = HulaProduct()
        product.productName = " bike "
        product.productDescription = " line\n2 "
        product.productCondition = nil
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(nil, filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(nil, filter: "used"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(nil, filter: ""))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "all"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(nil, filter: "all"))
        XCTAssertNil(stored(product.productCondition))
        XCTAssertEqual(stored(product.productName), stored(" bike "))
        XCTAssertEqual(stored(product.productDescription), stored(" line\n2 "))

        product.productCondition = ""
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter("", filter: "new"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter("", filter: ""))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "all"))
        XCTAssertEqual(stored(product.productCondition), stored(""))

        product.productCondition = " "
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(" ", filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(" ", filter: ""))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(" ", filter: " "))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "all"))
        XCTAssertNotEqual(stored(product.productCondition), stored(""))
        XCTAssertEqual((product.productCondition ?? "").characters.count, 1)

        product.productCondition = "   "
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "new"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "all"))
        XCTAssertEqual(stored(product.productCondition), stored("   "))
        XCTAssertEqual((product.productCondition ?? "").characters.count, 3)

        product.productCondition = "\n"
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter("\n", filter: "new"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "all"))
        XCTAssertEqual(stored(product.productCondition), stored("\n"))

        product.productCondition = " \n "
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "new"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "all"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(" \n ", filter: " \n "))
        XCTAssertEqual(stored(product.productCondition), stored(" \n "))

        product.productCondition = "New"
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter("New", filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter("NEW", filter: "new"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter("New", filter: "New"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "all"))
        XCTAssertEqual(stored(product.productCondition), stored("New"))

        product.productCondition = " new "
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(" new ", filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter("new ", filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(" new", filter: "new"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(" new ", filter: " new "))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter("new", filter: " new "))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "all"))
        XCTAssertEqual(stored(product.productCondition), stored(" new "))
        XCTAssertEqual(
            HLEditProductMainViewController.editorPreviousText(product.productCondition),
            " new "
        )
        XCTAssertNotEqual(
            HLEditProductMainViewController.editorPreviousText(product.productCondition),
            "new"
        )

        product.productCondition = "used"
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter("used", filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter("Used", filter: "used"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "used"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter("used", filter: "used"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "all"))
        XCTAssertEqual(stored(product.productCondition), stored("used"))

        product.productCondition = "new"
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "new"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter("new", filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter("new", filter: "used"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter("new", filter: "All"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "all"))
        XCTAssertEqual(stored(product.productCondition), stored("new"))
        XCTAssertEqual(stored(product.productName), stored(" bike "))
        XCTAssertEqual(stored(product.productDescription), stored(" line\n2 "))

        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter("a&b", filter: "new"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter("a%26b", filter: "a&b"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter("a&b", filter: "a&b"))
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded("new"), "new")
        XCTAssertNotEqual(FormFieldPolicy.encoded("a&b"), "new")

        XCTAssertTrue(HLProductEditTextViewController.selectsNewCondition("new"))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(nil))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(" new "))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(
            HLEditProductMainViewController.editorPreviousText(nil)
        ))
        XCTAssertEqual(HLProductDetailViewController.localizedCondition("new"), "New")
        XCTAssertEqual(HLProductModalViewController.localizedCondition("new"), "New")
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(
            HLProductDetailViewController.localizedCondition("new"),
            filter: "new"
        ))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(
            HLProductDetailViewController.localizedCondition("new"),
            filter: "all"
        ))

        XCTAssertTrue(HLSearchResultViewController.sellerMeetsReputation(nil, minimumPercent: 0))
        XCTAssertFalse(HLSearchResultViewController.sellerMeetsReputation(nil, minimumPercent: 80))
        XCTAssertEqual(HLSearchResultViewController.listingOwnerId(nil), "")
        XCTAssertEqual(HLSearchResultViewController.listingOwnerId(""), "")
        XCTAssertEqual(HLSearchResultViewController.listingOwnerId(" me "), " me ")
        XCTAssertNotEqual(HLSearchResultViewController.listingOwnerId(" me "), "me")
        XCTAssertEqual(
            HLSearchResultViewController.listingOwnerId(nil),
            HLSearchResultViewController.listingOwnerId("")
        )
    }

    /// `HLSearchResultViewController` `cellForRow` and `didSelectRowAt` compared
    /// IUO `product.productCategoryId` (`String!`) to `"xx_user"`. A nil category
    /// crashed before the row was classified as a user hit or a product.
    /// `isUserSearchRow` treats nil as not a user row, so product chrome stays
    /// and selection still pushes product detail. Exact `"xx_user"` stays a user
    /// row. Do not trim. `"XX_user"`, `" xx_user "`, `"xx_user "`, `""`, `" "`,
    /// `"\n"`, and `"xx_users"` stay product rows. `searchUserProduct` still
    /// writes `"xx_user"`. Do not change `getUserProfile`. Do not change
    /// condition filtering, reputation, distance, or owner exclusion. Do not
    /// change label assignments (`cell.productName.text = product.productName`).
    /// Do not enable the turn gate or `waitingTurnEnabled`.
    func testNilCategoryIdIsNotASearchUserRowWithoutTrim() {
        func stored(_ raw: String?) -> String? {
            return raw
        }

        let product = HulaProduct()
        product.productName = " bike "
        product.productDescription = " line\n2 "
        product.productId = "p&1"
        product.productCategoryId = nil
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(nil))
        XCTAssertNil(stored(product.productCategoryId))
        XCTAssertEqual(stored(product.productName), stored(" bike "))
        XCTAssertEqual(stored(product.productDescription), stored(" line\n2 "))
        XCTAssertEqual(stored(product.productId), stored("p&1"))

        product.productCategoryId = ""
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(""))
        XCTAssertEqual(stored(product.productCategoryId), stored(""))

        product.productCategoryId = " "
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(" "))
        XCTAssertNotEqual(stored(product.productCategoryId), stored(""))
        XCTAssertEqual((product.productCategoryId ?? "").characters.count, 1)

        product.productCategoryId = "   "
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertEqual(stored(product.productCategoryId), stored("   "))
        XCTAssertEqual((product.productCategoryId ?? "").characters.count, 3)

        product.productCategoryId = "\n"
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow("\n"))
        XCTAssertEqual(stored(product.productCategoryId), stored("\n"))

        product.productCategoryId = " \n "
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertEqual(stored(product.productCategoryId), stored(" \n "))

        product.productCategoryId = "XX_user"
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow("XX_user"))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow("Xx_user"))
        XCTAssertEqual(stored(product.productCategoryId), stored("XX_user"))

        product.productCategoryId = " xx_user "
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(" xx_user "))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow("xx_user "))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(" xx_user"))
        XCTAssertTrue(HLSearchResultViewController.isUserSearchRow("xx_user"))
        XCTAssertEqual(stored(product.productCategoryId), stored(" xx_user "))
        XCTAssertEqual((product.productCategoryId ?? "").characters.count, 9)
        XCTAssertNotEqual(stored(product.productCategoryId), stored("xx_user"))

        product.productCategoryId = "xx_users"
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow("xx_users"))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow("xx_user\n"))
        XCTAssertEqual(stored(product.productCategoryId), stored("xx_users"))

        product.productCategoryId = "a&b"
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow("a%26b"))
        XCTAssertEqual(stored(product.productCategoryId), stored("a&b"))
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded("xx_user"), "xx_user")
        XCTAssertNotEqual(FormFieldPolicy.encoded("a&b"), "xx_user")

        product.productCategoryId = "xx_user"
        XCTAssertTrue(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertTrue(HLSearchResultViewController.isUserSearchRow("xx_user"))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow("XX_user"))
        XCTAssertEqual(stored(product.productCategoryId), stored("xx_user"))
        XCTAssertEqual(stored(product.productName), stored(" bike "))
        XCTAssertEqual(stored(product.productDescription), stored(" line\n2 "))
        XCTAssertEqual(stored(product.productId), stored("p&1"))

        XCTAssertNil(CommonUtils.searchUserProduct(from: ["name": "Ada"] as NSDictionary))
        let built = CommonUtils.searchUserProduct(from: [
            "_id": " u&1 ",
            "name": "Ada",
            "nick": "ada",
            "image": " http://img "
        ] as NSDictionary)
        XCTAssertEqual(built?.productCategoryId, "xx_user")
        XCTAssertTrue(HLSearchResultViewController.isUserSearchRow(built?.productCategoryId))
        XCTAssertEqual(built?.productId, " u&1 ")
        XCTAssertNotEqual(built?.productId, "u&1")
        XCTAssertEqual(built?.productImage, " http://img ")
        let spacedId = CommonUtils.searchUserProduct(from: ["_id": " "] as NSDictionary)
        XCTAssertEqual(spacedId?.productCategoryId, "xx_user")
        XCTAssertTrue(HLSearchResultViewController.isUserSearchRow(spacedId?.productCategoryId))
        XCTAssertEqual(spacedId?.productId, " ")

        product.productCondition = nil
        product.productCategoryId = nil
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "new"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "all"))
        product.productCategoryId = "xx_user"
        product.productCondition = " new "
        XCTAssertTrue(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "new"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(product.productCondition, filter: "all"))
        XCTAssertEqual(stored(product.productCondition), stored(" new "))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: product.productCategoryId))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: nil))
        XCTAssertTrue(CompleteProductProfilePolicy.shouldHideConditionGroup(
            categoryId: CompleteProductProfilePolicy.serviceCategoryId
        ))

        let base = "https://hula.trading/api/"
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: nil))
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: ""))
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: " "))
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: "\n"))
        XCTAssertEqual(
            HLDataManager.userProfileURL(apiBase: base, userId: product.productId),
            "https://hula.trading/api/users/p%261"
        )
        XCTAssertEqual(
            HLDataManager.userProfileURL(apiBase: base, userId: " u&1 "),
            "https://hula.trading/api/users/u%261"
        )

        XCTAssertTrue(HLSearchResultViewController.sellerMeetsReputation(nil, minimumPercent: 0))
        XCTAssertFalse(HLSearchResultViewController.sellerMeetsReputation(nil, minimumPercent: 80))
        XCTAssertEqual(HLSearchResultViewController.listingOwnerId(nil), "")
        XCTAssertEqual(HLSearchResultViewController.listingOwnerId(""), "")
        XCTAssertEqual(HLSearchResultViewController.listingOwnerId(" me "), " me ")
        XCTAssertNotEqual(HLSearchResultViewController.listingOwnerId(" me "), "me")
        XCTAssertTrue(HLProductEditTextViewController.selectsNewCondition("new"))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(nil))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition("xx_user"))
        XCTAssertEqual(HLProductDetailViewController.localizedCondition("new"), "New")
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: "xx_user",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "xx_user",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// `HLBarterScreenViewController.refreshProductsArrays` compared IUO
    /// `productId` (`String!`) to another IUO `productId` in the traded and
    /// available columns. `populateTradedProducts` compared IUO `pr.productId`
    /// to a non-optional traded id. A nil id crashed before video fields were
    /// copied, or before a traded id was recognized, so a real listing could be
    /// treated as deleted. `sameListedProduct` treats nil as a match for nobody,
    /// including another nil and `""`. Exact `"p1"` matches `"p1"`. Do not trim.
    /// `" p1 "` does not match `"p1"`. `"P1"` does not match `"p1"`. Do not use
    /// `ProductIdentityPolicy.identifiersMatch` (nil becomes `""`, so nil would
    /// match `""`). Do not change `removingTradedProducts`. Do not change the
    /// `video_url` / `video_requested` writes. Do not change `getUserProducts`.
    /// Do not change `isUserSearchRow`. Do not enable the turn gate.
    func testNilProductIdDoesNotMatchBarterListingOrCopyVideo() {
        func stored(_ raw: String?) -> String? {
            return raw
        }

        let nilId = HulaProduct()
        nilId.productId = nil
        nilId.productName = "nil row"
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nilId.productId, nilId.productId))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nil, nil))
        XCTAssertFalse(BarterProductMatchPolicy.sameProduct(nil, nil))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nil, ""))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct("", nil))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nil, "p1"))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct("p1", nil))
        XCTAssertNil(stored(nilId.productId))
        XCTAssertEqual(stored(nilId.productName), stored("nil row"))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, nil))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nilId.productId, ""))

        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct("", ""))
        XCTAssertTrue(BarterProductMatchPolicy.sameProduct("", ""))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct("", "p1"))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(" ", ""))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(" ", "p1"))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct(" ", " "))
        XCTAssertEqual((" " as String).characters.count, 1)
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct("   ", "p1"))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct("   ", "   "))
        XCTAssertEqual(("   " as String).characters.count, 3)
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct("\n", "p1"))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct("\n", "\n"))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(" \n ", "p1"))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct(" \n ", " \n "))

        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct("p1", "p1"))
        XCTAssertTrue(BarterProductMatchPolicy.sameProduct("p1", "p1"))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct("P1", "p1"))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct("p1", "P1"))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(" p1 ", "p1"))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct("p1 ", "p1"))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(" p1", "p1"))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct(" p1 ", " p1 "))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct("p1\n", "p1"))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct("p1\n", "p1\n"))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct("a&b", "a%26b"))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct("a&b", "a&b"))
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded("p1"), "p1")
        XCTAssertNotEqual(FormFieldPolicy.encoded("a&b"), "p1")

        let spaced = HulaProduct(id: " p1 ", name: "spaced", image: " spaced-img ")
        let upper = HulaProduct(id: "P1", name: "upper", image: "")
        let first = HulaProduct(id: "p1", name: "first", image: "img")
        first.productDescription = " line\n2 "
        let second = HulaProduct(id: "p1", name: "second", image: "")
        let empty = HulaProduct()
        empty.productId = ""
        empty.productName = "empty"
        let newline = HulaProduct(id: "p1\n", name: "newline", image: "")
        let inventory = [nilId, spaced, upper, first, empty, newline, second]

        let matches = HLBarterScreenViewController.listedProducts(matching: "p1", in: inventory)
        XCTAssertEqual(matches.count, 2)
        XCTAssertTrue(matches[0] === first)
        XCTAssertTrue(matches[1] === second)
        XCTAssertEqual(stored(matches[0].productName), stored("first"))
        XCTAssertEqual(stored(matches[0].productDescription), stored(" line\n2 "))
        XCTAssertEqual(stored(matches[0].productId), stored("p1"))
        let viaPolicy = BarterProductMatchPolicy.listedProducts(matching: "p1", in: inventory)
        XCTAssertEqual(viaPolicy.count, 2)
        XCTAssertTrue(viaPolicy[0] === first)
        XCTAssertTrue(viaPolicy[1] === second)

        let spacedMatches = HLBarterScreenViewController.listedProducts(matching: " p1 ", in: inventory)
        XCTAssertEqual(spacedMatches.count, 1)
        XCTAssertTrue(spacedMatches[0] === spaced)
        XCTAssertEqual(stored(spacedMatches[0].productImage), stored(" spaced-img "))
        XCTAssertEqual(HLBarterScreenViewController.listedProducts(matching: "P1", in: inventory).count, 1)
        XCTAssertTrue(HLBarterScreenViewController.listedProducts(matching: "P1", in: inventory)[0] === upper)
        let emptyMatches = HLBarterScreenViewController.listedProducts(matching: "", in: inventory)
        XCTAssertEqual(emptyMatches.count, 1)
        XCTAssertTrue(emptyMatches[0] === empty)
        XCTAssertEqual(HLBarterScreenViewController.listedProducts(matching: "p1", in: [nilId]).count, 0)
        XCTAssertEqual(HLBarterScreenViewController.listedProducts(matching: "", in: [nilId]).count, 0)
        XCTAssertEqual(HLBarterScreenViewController.listedProducts(matching: "p1", in: [newline]).count, 0)
        XCTAssertEqual(HLBarterScreenViewController.listedProducts(matching: "p1\n", in: [newline]).count, 1)
        XCTAssertEqual(HLBarterScreenViewController.listedProducts(matching: "a&b", in: [first]).count, 0)

        let nilRow = HulaProduct()
        nilRow.productId = nil
        nilRow.productName = "nil row"
        nilRow.productDescription = " keep "
        nilRow.video_url = ["t": "keep-url"]
        nilRow.video_requested = ["t": false]
        let row = HulaProduct(id: "p1", name: "Bike", image: "img")
        row.productDescription = " line\n2 "
        row.video_url = ["t": "old"]
        row.video_requested = ["t": false]
        let nilFresh = HulaProduct()
        nilFresh.productId = nil
        nilFresh.productName = "fresh nil"
        nilFresh.video_url = ["t": "nil-video"]
        nilFresh.video_requested = ["t": true]
        let realFresh = HulaProduct(id: "p1", name: "Renamed", image: "other")
        realFresh.productDescription = "nope"
        realFresh.video_url = ["t": "http://v"]
        realFresh.video_requested = ["t": true]
        HLBarterScreenViewController.copyingListedVideoFields(from: [nilFresh, realFresh], onto: [nilRow, row])
        BarterProductMatchPolicy.copyingVideoFields(from: [nilFresh, realFresh], onto: [nilRow, row])
        XCTAssertEqual(nilRow.video_url["t"], "keep-url")
        XCTAssertEqual(nilRow.video_requested["t"], false)
        XCTAssertEqual(stored(nilRow.productName), stored("nil row"))
        XCTAssertEqual(stored(nilRow.productDescription), stored(" keep "))
        XCTAssertNil(stored(nilRow.productId))
        XCTAssertEqual(row.video_url["t"], "http://v")
        XCTAssertEqual(row.video_requested["t"], true)
        XCTAssertEqual(stored(row.productName), stored("Bike"))
        XCTAssertEqual(stored(row.productDescription), stored(" line\n2 "))
        XCTAssertEqual(stored(row.productId), stored("p1"))
        XCTAssertEqual(stored(row.productImage), stored("img"))

        let spacedRow = HulaProduct(id: " p1 ", name: "spaced", image: "")
        spacedRow.video_url = ["t": "spaced-old"]
        spacedRow.video_requested = ["t": false]
        let upperRow = HulaProduct(id: "P1", name: "upper", image: "")
        upperRow.video_url = ["t": "upper-old"]
        upperRow.video_requested = ["t": false]
        HLBarterScreenViewController.copyingListedVideoFields(from: [realFresh], onto: [spacedRow, upperRow])
        XCTAssertEqual(spacedRow.video_url["t"], "spaced-old")
        XCTAssertEqual(spacedRow.video_requested["t"], false)
        XCTAssertEqual(upperRow.video_url["t"], "upper-old")
        XCTAssertEqual(upperRow.video_requested["t"], false)
        XCTAssertEqual(stored(spacedRow.productId), stored(" p1 "))
        XCTAssertEqual(stored(upperRow.productId), stored("P1"))

        let older = HulaProduct(id: "p1", name: "older", image: "")
        older.video_url = ["t": "one"]
        older.video_requested = ["t": false]
        let newer = HulaProduct(id: "p1", name: "newer", image: "")
        newer.video_url = ["t": "two"]
        newer.video_requested = ["t": true]
        let lastWins = HulaProduct(id: "p1", name: "row", image: "")
        lastWins.video_url = ["t": "before"]
        lastWins.video_requested = ["t": false]
        HLBarterScreenViewController.copyingListedVideoFields(from: [older, newer], onto: [lastWins])
        XCTAssertEqual(lastWins.video_url["t"], "two")
        XCTAssertEqual(lastWins.video_requested["t"], true)
        XCTAssertEqual(stored(lastWins.productName), stored("row"))

        let twinA = HulaProduct(id: "p1", name: "A", image: "")
        let twinB = HulaProduct(id: "p1", name: "B", image: "")
        twinA.video_url = ["t": "old"]
        twinB.video_url = ["t": "old"]
        twinA.video_requested = ["t": false]
        twinB.video_requested = ["t": false]
        HLBarterScreenViewController.copyingListedVideoFields(from: [realFresh], onto: [twinA, twinB])
        XCTAssertEqual(twinA.video_url["t"], "http://v")
        XCTAssertEqual(twinB.video_url["t"], "http://v")
        XCTAssertEqual(twinA.video_requested["t"], true)
        XCTAssertEqual(twinB.video_requested["t"], true)
        XCTAssertEqual(stored(twinA.productName), stored("A"))
        XCTAssertEqual(stored(twinB.productName), stored("B"))

        let emptyRow = HulaProduct()
        emptyRow.productId = ""
        emptyRow.productName = "empty"
        emptyRow.video_url = ["t": "empty-old"]
        emptyRow.video_requested = ["t": false]
        let emptyFresh = HulaProduct()
        emptyFresh.productId = ""
        emptyFresh.video_url = ["t": "empty-new"]
        emptyFresh.video_requested = ["t": true]
        let nilNeighbor = HulaProduct()
        nilNeighbor.productId = nil
        nilNeighbor.video_url = ["t": "nil-old"]
        nilNeighbor.video_requested = ["t": false]
        HLBarterScreenViewController.copyingListedVideoFields(from: [emptyFresh], onto: [emptyRow, nilNeighbor])
        XCTAssertEqual(emptyRow.video_url["t"], "empty-new")
        XCTAssertEqual(emptyRow.video_requested["t"], true)
        XCTAssertEqual(nilNeighbor.video_url["t"], "nil-old")
        XCTAssertEqual(nilNeighbor.video_requested["t"], false)
        XCTAssertEqual(stored(emptyRow.productName), stored("empty"))

        let cleared = HulaProduct(id: "p1", name: "Bike", image: "img")
        cleared.video_url = ["t": "old"]
        cleared.video_requested = ["t": true]
        let nilFields = HulaProduct(id: "p1", name: "other", image: "")
        nilFields.video_url = nil
        nilFields.video_requested = nil
        HLBarterScreenViewController.copyingListedVideoFields(from: [nilFields], onto: [cleared])
        XCTAssertNil(cleared.video_url)
        XCTAssertNil(cleared.video_requested)
        XCTAssertEqual(stored(cleared.productName), stored("Bike"))
        XCTAssertEqual(stored(cleared.productImage), stored("img"))

        let untouched = HulaProduct(id: "p1", name: "Bike", image: "")
        untouched.video_url = ["t": "stay"]
        untouched.video_requested = ["t": false]
        HLBarterScreenViewController.copyingListedVideoFields(from: [], onto: [untouched])
        HLBarterScreenViewController.copyingListedVideoFields(from: [realFresh], onto: [])
        XCTAssertEqual(untouched.video_url["t"], "stay")
        XCTAssertEqual(untouched.video_requested["t"], false)

        let keep = HulaProduct(id: "p1", name: "Bike", image: "")
        let stripped = BarterInventoryPolicy.removingTraded(from: [nilId, keep], tradedIds: [""])
        XCTAssertEqual(stripped.count, 1)
        XCTAssertEqual(stripped[0].productId, "p1")
        XCTAssertTrue(stripped[0] === keep)
        let viaScreen = HLBarterScreenViewController.removingTradedProducts(from: [nilId, keep], tradedIds: ["p1"])
        XCTAssertEqual(viaScreen.count, 1)
        XCTAssertNil(viaScreen[0].productId)
        XCTAssertTrue(viaScreen[0] === nilId)
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nilId.productId, ""))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nilId.productId, "p1"))

        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(nil))
        XCTAssertTrue(HLSearchResultViewController.isUserSearchRow("xx_user"))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(" p1 "))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(nil, filter: "new"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(nil, filter: "all"))
        XCTAssertTrue(HLBarterScreenViewController.hasUserId(" "))
        XCTAssertFalse(HLBarterScreenViewController.hasUserId(nil))
        XCTAssertFalse(HLBarterScreenViewController.hasUserId(""))
        let base = "https://hula.trading/api/"
        XCTAssertNil(HLBarterScreenViewController.userProductsURL(apiBase: base, userId: nil))
        XCTAssertNil(HLBarterScreenViewController.userProductsURL(apiBase: base, userId: ""))
        XCTAssertNil(HLBarterScreenViewController.userProductsURL(apiBase: base, userId: " "))
        XCTAssertNil(HLBarterScreenViewController.userProductsURL(apiBase: base, userId: "   "))
        XCTAssertNil(HLBarterScreenViewController.userProductsURL(apiBase: base, userId: "\n"))
        XCTAssertEqual(
            HLBarterScreenViewController.userProductsURL(apiBase: base, userId: " u&1 "),
            "https://hula.trading/api/products/user/u%261"
        )
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: "p1",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "p1",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// `HLMyProductsViewController.didSelectRowAt` compared IUO `product.productName`
    /// (`String!`) to `NSLocalizedString("Untitled product", comment: "")`. A nil
    /// name crashed before the row chose complete-profile vs edit. `isUntitledProduct`
    /// treats nil as not untitled, so the existing else branch opens the editor.
    /// Exact `"Untitled product"` stays the incomplete path. Do not trim.
    /// `" Untitled product "`, `"Untitled product "`, `" Untitled product"`,
    /// `"untitled product"`, `"UNTITLED PRODUCT"`, `""`, `" "`, `"\n"`, and
    /// `" \n "` stay on the edit path. Do not change
    /// `cell.productDescription.text = product.productName`. Do not change
    /// `listingImageURL`, `showsMultipleTrades`, or `reversedProductIndex`.
    /// Do not change `sameListedProduct` or `removingTraded`. Do not enable the
    /// turn gate.
    func testNilProductNameDoesNotOpenCompleteProfileWithoutTrim() {
        func stored(_ raw: String?) -> String? {
            return raw
        }

        let untitled = NSLocalizedString("Untitled product", comment: "")
        let nilName = HulaProduct()
        nilName.productName = nil
        nilName.productId = "p1"
        nilName.productDescription = " keep "
        nilName.productImage = " img "
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(nilName.productName))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(nil))
        XCTAssertNil(stored(nilName.productName))
        XCTAssertEqual(stored(nilName.productId), stored("p1"))
        XCTAssertEqual(stored(nilName.productDescription), stored(" keep "))
        XCTAssertEqual(stored(nilName.productImage), stored(" img "))
        XCTAssertFalse(ProductIdentityPolicy.identifiersMatch(nilName.productName, untitled))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nilName.productName, ""))

        let empty = HulaProduct()
        empty.productName = ""
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(empty.productName))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(""))
        XCTAssertEqual(stored(empty.productName), stored(""))
        XCTAssertEqual(("" as String).characters.count, 0)

        let space = HulaProduct()
        space.productName = " "
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(space.productName))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(" "))
        XCTAssertEqual((" " as String).characters.count, 1)
        XCTAssertEqual(stored(space.productName), stored(" "))

        let spaces = HulaProduct()
        spaces.productName = "   "
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(spaces.productName))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct("   "))
        XCTAssertEqual(("   " as String).characters.count, 3)

        let newline = HulaProduct()
        newline.productName = "\n"
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(newline.productName))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct("\n"))
        XCTAssertEqual(stored(newline.productName), stored("\n"))

        let spacedNewline = HulaProduct()
        spacedNewline.productName = " \n "
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(spacedNewline.productName))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(" \n "))
        XCTAssertEqual(stored(spacedNewline.productName), stored(" \n "))

        let padded = HulaProduct()
        padded.productName = " Untitled product "
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(padded.productName))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(" Untitled product "))
        XCTAssertEqual(stored(padded.productName), stored(" Untitled product "))

        let trailing = HulaProduct()
        trailing.productName = "Untitled product "
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(trailing.productName))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct("Untitled product "))
        XCTAssertEqual(stored(trailing.productName), stored("Untitled product "))

        let leading = HulaProduct()
        leading.productName = " Untitled product"
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(leading.productName))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(" Untitled product"))
        XCTAssertEqual(stored(leading.productName), stored(" Untitled product"))

        let lower = HulaProduct()
        lower.productName = "untitled product"
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(lower.productName))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct("untitled product"))
        XCTAssertEqual(stored(lower.productName), stored("untitled product"))

        let upper = HulaProduct()
        upper.productName = "UNTITLED PRODUCT"
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(upper.productName))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct("UNTITLED PRODUCT"))
        XCTAssertEqual(stored(upper.productName), stored("UNTITLED PRODUCT"))

        let withNewline = HulaProduct()
        withNewline.productName = "Untitled product\n"
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(withNewline.productName))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct("Untitled product\n"))
        XCTAssertEqual(stored(withNewline.productName), stored("Untitled product\n"))

        let encoded = HulaProduct()
        encoded.productName = "a&b"
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(encoded.productName))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct("a%26b"))
        XCTAssertEqual(stored(encoded.productName), stored("a&b"))
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertNotEqual(FormFieldPolicy.encoded("a&b"), untitled)

        let exact = HulaProduct(id: "p1", name: untitled, image: "img")
        exact.productDescription = " line\n2 "
        XCTAssertTrue(HLMyProductsViewController.isUntitledProduct(exact.productName))
        XCTAssertTrue(HLMyProductsViewController.isUntitledProduct(untitled))
        XCTAssertEqual(stored(exact.productName), stored(untitled))
        XCTAssertEqual(stored(exact.productDescription), stored(" line\n2 "))
        XCTAssertEqual(stored(exact.productId), stored("p1"))
        XCTAssertEqual(stored(exact.productImage), stored("img"))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct("Untitled"))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct("product"))

        XCTAssertEqual(HLMyProductsViewController.listingImageURL(nilName.productImage), " img ")
        XCTAssertEqual(HLMyProductsViewController.listingImageURL(nil), "")
        XCTAssertEqual(HLMyProductsViewController.listingImageURL(" kept"), " kept")
        XCTAssertFalse(HLMyProductsViewController.showsMultipleTrades(nil))
        XCTAssertFalse(HLMyProductsViewController.showsMultipleTrades(0))
        XCTAssertFalse(HLMyProductsViewController.showsMultipleTrades(1))
        XCTAssertTrue(HLMyProductsViewController.showsMultipleTrades(2))
        XCTAssertNil(HLMyProductsViewController.reversedProductIndex(row: 0, count: 0))
        XCTAssertEqual(HLMyProductsViewController.reversedProductIndex(row: 0, count: 2), 1)
        XCTAssertEqual(HLMyProductsViewController.reversedProductIndex(row: 1, count: 2), 0)
        let newest = HLMyProductsViewController.product(atRow: 0, in: [exact, nilName])
        XCTAssertNotNil(newest)
        if let newest = newest {
            XCTAssertTrue(newest === nilName)
            XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(newest.productName))
            XCTAssertNil(stored(newest.productName))
        }
        let older = HLMyProductsViewController.product(atRow: 1, in: [exact, nilName])
        XCTAssertNotNil(older)
        if let older = older {
            XCTAssertTrue(older === exact)
            XCTAssertTrue(HLMyProductsViewController.isUntitledProduct(older.productName))
            XCTAssertEqual(stored(older.productName), stored(untitled))
        }

        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nil, nil))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nil, ""))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct("p1", "p1"))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(" p1 ", "p1"))
        let kept = HulaProduct(id: "p1", name: untitled, image: "")
        let stripped = HLBarterScreenViewController.removingTradedProducts(from: [nilName, kept], tradedIds: [""])
        XCTAssertEqual(stripped.count, 2)
        XCTAssertTrue(stripped[0] === nilName)
        XCTAssertTrue(stripped[1] === kept)
        let nilId = HulaProduct()
        nilId.productId = nil
        nilId.productName = untitled
        let removed = HLBarterScreenViewController.removingTradedProducts(from: [nilId, kept], tradedIds: [""])
        XCTAssertEqual(removed.count, 1)
        XCTAssertTrue(removed[0] === kept)
        XCTAssertTrue(HLMyProductsViewController.isUntitledProduct(nilId.productName))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nilId.productId, ""))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(nil))
        XCTAssertTrue(HLSearchResultViewController.isUserSearchRow("xx_user"))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(nil, filter: "new"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(nil, filter: "all"))
        XCTAssertTrue(HLProductEditTextViewController.selectsNewCondition("new"))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(nil))
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(nil), "")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(" bike "), " bike ")
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: untitled,
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: untitled,
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// `HLHomeViewController.initView` compared IUO `HulaUser.userName`
    /// (`String!`) to `""`. A nil name crashed even though the profile alert
    /// is commented out. `userNameEqualsEmpty` treats nil as not equal to
    /// `""`, so the if stays false and the alert stays skipped. Exact `""`
    /// still enters the if. Do not trim. `" "`, `"   "`, `"\n"`, `" \n "`,
    /// `" a "`, and `"a"` stay outside the if. Do not use
    /// `UserIdentityPolicy.isIncompleteProfile` (nil becomes `""`, and nick,
    /// bio, and photo also count). Do not use `hasDisplayValue` or
    /// `hasUserId`. Do not uncomment the alert. Do not change
    /// `isUntitledProduct`, search keyword, or Near You URLs.
    func testNilUserNameDoesNotEnterHomeProfileAlertWithoutTrim() {
        func stored(_ raw: String?) -> String? {
            return raw
        }

        let untitled = NSLocalizedString("Untitled product", comment: "")
        let user = HulaUser()
        user.userNick = "nick"
        user.userBio = "bio"
        user.userPhotoURL = "http://photo"
        user.userName = nil
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(user.userName))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(nil))
        XCTAssertNil(stored(user.userName))
        XCTAssertEqual(stored(user.userNick), stored("nick"))
        XCTAssertEqual(stored(user.userBio), stored("bio"))
        XCTAssertEqual(stored(user.userPhotoURL), stored("http://photo"))
        XCTAssertTrue(user.isIncompleteProfile())
        XCTAssertTrue(HulaUser.isIncompleteProfile(
            name: nil,
            nick: "nick",
            bio: "bio",
            photoURL: "http://photo"
        ))
        XCTAssertFalse(HulaUser.hasDisplayValue(user.userName))
        XCTAssertFalse(HulaUser.hasDisplayValue(nil))
        XCTAssertFalse(HulaUser.hasUserId(user.userName))
        XCTAssertFalse(HulaUser.hasUserId(nil))
        XCTAssertEqual(HLHomeViewController.searchKeyword(from: nil), "")
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(nil))

        user.userName = ""
        XCTAssertTrue(HLHomeViewController.userNameEqualsEmpty(user.userName))
        XCTAssertTrue(HLHomeViewController.userNameEqualsEmpty(""))
        XCTAssertEqual(stored(user.userName), stored(""))
        XCTAssertEqual(("" as String).characters.count, 0)
        XCTAssertTrue(HulaUser.isIncompleteProfile(
            name: "",
            nick: "nick",
            bio: "bio",
            photoURL: "http://photo"
        ))
        XCTAssertFalse(HulaUser.hasDisplayValue(""))
        XCTAssertFalse(HulaUser.hasUserId(""))
        XCTAssertEqual(HLHomeViewController.searchKeyword(from: ""), "")

        user.userName = " "
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(user.userName))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(" "))
        XCTAssertEqual((" " as String).characters.count, 1)
        XCTAssertEqual(stored(user.userName), stored(" "))
        XCTAssertFalse(HulaUser.isIncompleteProfile(
            name: " ",
            nick: "nick",
            bio: "bio",
            photoURL: "http://photo"
        ))
        XCTAssertFalse(HulaUser.hasDisplayValue(" "))
        XCTAssertTrue(HulaUser.hasUserId(" "))

        user.userName = "   "
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(user.userName))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty("   "))
        XCTAssertEqual(("   " as String).characters.count, 3)
        XCTAssertEqual(stored(user.userName), stored("   "))
        XCTAssertTrue(HulaUser.hasDisplayValue("   "))

        user.userName = "\n"
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(user.userName))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty("\n"))
        XCTAssertEqual(("\n" as String).characters.count, 1)
        XCTAssertEqual(stored(user.userName), stored("\n"))

        user.userName = " \n "
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(user.userName))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(" \n "))
        XCTAssertEqual((" \n " as String).characters.count, 3)
        XCTAssertEqual(stored(user.userName), stored(" \n "))

        user.userName = " a "
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(user.userName))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(" a "))
        XCTAssertEqual(stored(user.userName), stored(" a "))
        XCTAssertEqual(HLHomeViewController.searchKeyword(from: " a "), " a ")
        XCTAssertTrue(HulaUser.hasDisplayValue(" a "))

        user.userName = "a"
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(user.userName))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty("a"))
        XCTAssertEqual(("a" as String).characters.count, 1)
        XCTAssertEqual(stored(user.userName), stored("a"))
        XCTAssertFalse(HulaUser.hasDisplayValue("a"))
        XCTAssertTrue(HulaUser.hasUserId("a"))
        XCTAssertFalse(HulaUser.isIncompleteProfile(
            name: "a",
            nick: "nick",
            bio: "bio",
            photoURL: "http://photo"
        ))
        XCTAssertTrue(HulaUser.isIncompleteProfile(
            name: "a",
            nick: "",
            bio: "bio",
            photoURL: "http://photo"
        ))

        user.userName = "a&b"
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(user.userName))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty("a%26b"))
        XCTAssertEqual(stored(user.userName), stored("a&b"))
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertNotEqual(FormFieldPolicy.encoded("a&b"), "")

        let loggedOut = HulaUser()
        loggedOut.userName = "Ada"
        loggedOut.logout()
        XCTAssertTrue(HLHomeViewController.userNameEqualsEmpty(loggedOut.userName))
        XCTAssertEqual(stored(loggedOut.userName), stored(""))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty("Ada"))

        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(nil))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(""))
        XCTAssertTrue(HLMyProductsViewController.isUntitledProduct(untitled))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(untitled))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(" Untitled product "))
        XCTAssertEqual(
            HLHomeViewController.productsNearURL(
                apiBase: "https://hula.trading/api/",
                latitude: 37.5,
                longitude: -122.25
            ),
            "https://hula.trading/api/products/near/37.5/-122.25"
        )
        XCTAssertEqual(HLHomeViewController.searchKeyword(from: "camera"), "camera")
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nil, ""))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct("p1", "p1"))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(nil))
        XCTAssertTrue(HLSearchResultViewController.isUserSearchRow("xx_user"))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: "",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// `HLCompleteProductProfileViewController.initView` interpolated IUO
    /// `productCategoryId` and `productCategory` (`String!`) inside
    /// `print("Cat: \(...)")`. A nil category id or name crashed before
    /// `shouldHideConditionGroup`. `categoryPrintText` returns the raw string
    /// for that print only. Nil becomes `""`. Do not trim. `" "`, `"   "`,
    /// `"\n"`, `" \n "`, and a padded service id stay themselves. Exact
    /// `59124d47a0716d0938e9276c` still hides the condition group. Do not
    /// route the print through `isUserSearchRow` or `FormFieldPolicy.encoded`.
    /// Do not rewrite the stored category id or name. Do not change name,
    /// description, or condition prefill. Do not change `userNameEqualsEmpty`.
    /// Do not enable the turn gate or `waitingTurnEnabled`.
    func testNilCategoryPrintTextDoesNotCrashCompleteProfileWithoutTrim() {
        func stored(_ raw: String?) -> String? {
            return raw
        }

        let serviceId = CompleteProductProfilePolicy.serviceCategoryId
        let untitled = NSLocalizedString("Untitled product", comment: "")
        let product = HulaProduct()
        product.productName = " bike "
        product.productDescription = " line\n2 "
        product.productCondition = " used "
        product.productImage = " http://img "
        product.productCategoryId = nil
        product.productCategory = nil
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategoryId), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategory), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(nil), "")
        XCTAssertEqual(
            "Cat: \(HLCompleteProductProfileViewController.categoryPrintText(product.productCategoryId))",
            "Cat: "
        )
        XCTAssertEqual(
            "Cat: \(HLCompleteProductProfileViewController.categoryPrintText(product.productCategory))",
            "Cat: "
        )
        XCTAssertNil(stored(product.productCategoryId))
        XCTAssertNil(stored(product.productCategory))
        XCTAssertEqual(stored(product.productName), stored(" bike "))
        XCTAssertEqual(stored(product.productDescription), stored(" line\n2 "))
        XCTAssertEqual(stored(product.productCondition), stored(" used "))
        XCTAssertEqual(stored(product.productImage), stored(" http://img "))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: product.productCategoryId))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: nil))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertEqual((product.productName ?? "").characters.count, 6)
        XCTAssertNotEqual(product.productName ?? "", untitled)
        XCTAssertEqual(HLCompleteProductProfileViewController.referenceImageURL(product.productImage), " http://img ")
        XCTAssertNotEqual(HLCompleteProductProfileViewController.referenceImageURL(product.productImage), "")

        product.productCategoryId = ""
        product.productCategory = ""
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategoryId), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategory), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(""), "")
        XCTAssertEqual(stored(product.productCategoryId), stored(""))
        XCTAssertEqual(stored(product.productCategory), stored(""))
        XCTAssertEqual(("" as String).characters.count, 0)
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: ""))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: product.productCategoryId))

        product.productCategoryId = " "
        product.productCategory = " "
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategoryId), " ")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategory), " ")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(" "), " ")
        XCTAssertNotEqual(HLCompleteProductProfileViewController.categoryPrintText(" "), "")
        XCTAssertEqual((" " as String).characters.count, 1)
        XCTAssertEqual(stored(product.productCategoryId), stored(" "))
        XCTAssertEqual(stored(product.productCategory), stored(" "))
        XCTAssertNil(CommonUtils.nonEmptyTrimmed(" "))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: " "))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(" "))

        product.productCategoryId = "   "
        product.productCategory = "   "
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategoryId), "   ")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText("   "), "   ")
        XCTAssertEqual(("   " as String).characters.count, 3)
        XCTAssertEqual(stored(product.productCategoryId), stored("   "))
        XCTAssertEqual(stored(product.productCategory), stored("   "))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: "   "))

        product.productCategoryId = "\n"
        product.productCategory = "\n"
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategoryId), "\n")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategory), "\n")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText("\n"), "\n")
        XCTAssertEqual(("\n" as String).characters.count, 1)
        XCTAssertEqual(stored(product.productCategoryId), stored("\n"))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: "\n"))

        product.productCategoryId = " \n "
        product.productCategory = " \n "
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategoryId), " \n ")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategory), " \n ")
        XCTAssertEqual((" \n " as String).characters.count, 3)
        XCTAssertEqual(stored(product.productCategoryId), stored(" \n "))
        XCTAssertEqual(stored(product.productCategory), stored(" \n "))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: " \n "))
        XCTAssertNil(CommonUtils.nonEmptyTrimmed(" \n "))

        let paddedService = " \(serviceId) "
        product.productCategoryId = paddedService
        product.productCategory = paddedService
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategoryId), paddedService)
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategory), paddedService)
        XCTAssertEqual((paddedService as String).characters.count, 26)
        XCTAssertNotEqual(HLCompleteProductProfileViewController.categoryPrintText(paddedService), serviceId)
        XCTAssertNotEqual(HLCompleteProductProfileViewController.categoryPrintText(paddedService), "")
        XCTAssertEqual(stored(product.productCategoryId), stored(paddedService))
        XCTAssertEqual(stored(product.productCategory), stored(paddedService))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: paddedService))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: " \(serviceId)"))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: "\(serviceId) "))
        XCTAssertNotEqual(FormFieldPolicy.encoded(paddedService), paddedService)
        XCTAssertNotEqual(FormFieldPolicy.encoded(paddedService), serviceId)
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: FormFieldPolicy.encoded(paddedService)))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(paddedService))

        let upperService = "59124D47A0716D0938E9276C"
        product.productCategoryId = upperService
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategoryId), upperService)
        XCTAssertEqual(stored(product.productCategoryId), stored(upperService))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: upperService))
        XCTAssertNotEqual(upperService, serviceId)

        product.productCategoryId = "a&b"
        product.productCategory = "a&b"
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategoryId), "a&b")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategory), "a&b")
        XCTAssertNotEqual(HLCompleteProductProfileViewController.categoryPrintText("a&b"), "a%26b")
        XCTAssertEqual(stored(product.productCategoryId), stored("a&b"))
        XCTAssertEqual(stored(product.productCategory), stored("a&b"))
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded(nil), "")
        XCTAssertNotEqual(FormFieldPolicy.encoded("a&b"), "")
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: "a&b"))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: "a%26b"))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow("a&b"))

        product.productCategoryId = "xx_user"
        product.productCategory = "Services"
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategoryId), "xx_user")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategory), "Services")
        XCTAssertTrue(HLSearchResultViewController.isUserSearchRow("xx_user"))
        XCTAssertTrue(HLSearchResultViewController.isUserSearchRow(product.productCategoryId))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow("XX_user"))
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(nil))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: "xx_user"))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: "Services"))
        XCTAssertEqual(stored(product.productCategoryId), stored("xx_user"))
        XCTAssertEqual(stored(product.productCategory), stored("Services"))
        XCTAssertEqual(HLProductDetailViewController.localizedCategory("xx_user"), "xx_user")
        XCTAssertEqual(
            HLProductDetailViewController.localizedCategory(nil),
            NSLocalizedString("", comment: "")
        )
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(" bike "), " bike ")
        XCTAssertNotEqual(HLCompleteProductProfileViewController.categoryPrintText(" bike "), "bike")

        product.productCategoryId = serviceId
        product.productCategory = "Services"
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategoryId), serviceId)
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(product.productCategory), "Services")
        XCTAssertEqual(
            "Cat: \(HLCompleteProductProfileViewController.categoryPrintText(product.productCategoryId))",
            "Cat: \(serviceId)"
        )
        XCTAssertEqual(stored(product.productCategoryId), stored(serviceId))
        XCTAssertEqual(stored(product.productCategory), stored("Services"))
        XCTAssertTrue(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: product.productCategoryId))
        XCTAssertTrue(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: serviceId))
        XCTAssertEqual(FormFieldPolicy.encoded(serviceId), serviceId)
        XCTAssertFalse(HLSearchResultViewController.isUserSearchRow(serviceId))
        XCTAssertEqual(stored(product.productName), stored(" bike "))
        XCTAssertEqual(stored(product.productDescription), stored(" line\n2 "))
        XCTAssertEqual(stored(product.productCondition), stored(" used "))

        let kept = HLCompleteProductProfileViewController.resolvedProductFields(
            titleField: nil,
            descriptionField: "  ",
            existingTitle: product.productName,
            existingDescription: product.productDescription
        )
        XCTAssertEqual(kept.title, " bike ")
        XCTAssertEqual(kept.description, " line\n2 ")
        let trimmedFields = HLCompleteProductProfileViewController.resolvedProductFields(
            titleField: " Bike ",
            descriptionField: " desc ",
            existingTitle: " bike ",
            existingDescription: " line\n2 "
        )
        XCTAssertEqual(trimmedFields.title, "Bike")
        XCTAssertEqual(trimmedFields.description, "desc")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(" Bike "), " Bike ")
        XCTAssertEqual(HLCompleteProductProfileViewController.descriptionFieldText(nil), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.descriptionFieldText(" line\n2 "), " line\n2 ")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(nil), "")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(" bike "), " bike ")
        XCTAssertEqual(HLCompleteProductProfileViewController.referenceImageURL(nil), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.referenceImageURL(" http://img "), " http://img ")

        product.productName = nil
        XCTAssertEqual((product.productName ?? "").characters.count, 0)
        XCTAssertEqual(HLHomeViewController.searchKeyword(from: nil), "")
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(nil))
        XCTAssertTrue(HLHomeViewController.userNameEqualsEmpty(""))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(" "))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(nil))
        XCTAssertTrue(HLMyProductsViewController.isUntitledProduct(untitled))
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(""))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(nil))
        XCTAssertTrue(HLProductEditTextViewController.selectsNewCondition("new"))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition("used"))
        XCTAssertFalse(HLProductEditTextViewController.selectsNewCondition(" used "))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(nil, filter: "new"))
        XCTAssertTrue(HLSearchResultViewController.conditionMatchesFilter(nil, filter: "all"))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nil, ""))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct(serviceId, serviceId))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: serviceId,
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: serviceId,
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// `HLEditProductMainViewController` delete-image interpolated IUO
    /// `dataManager.newProduct.arrProductPhotos` (`NSMutableArray!`) inside
    /// `print("self.dataManager.newProduct.arrProductPhotos \(...)")` before
    /// `FeaturedPhotoPolicy.removeObject`. A nil draft album crashed the
    /// delete path. `draftAlbumPrintText` returns the print string only. Nil
    /// becomes `""`. A non-nil array keeps `description`. Do not trim that
    /// description. The print reads the draft album. Removal still uses
    /// `product.arrProductPhotos`. Do not switch those albums. Do not change
    /// `removeObject`, `removingLink`, `canPromote`, or `promoteObject`.
    /// Index 0 still deletes. `canPromote` still rejects index 0. Do not
    /// change `categoryPrintText`. Do not enable the turn gate.
    func testNilDraftAlbumPrintTextDoesNotCrashEditProductDeleteWithoutTrim() {
        func printed(_ photos: NSMutableArray?) -> String {
            return HLEditProductMainViewController.draftAlbumPrintText(photos)
        }
        func storedAlbum(_ photos: NSMutableArray?) -> NSMutableArray? {
            return photos
        }

        let serviceId = CompleteProductProfilePolicy.serviceCategoryId
        let untitled = NSLocalizedString("Untitled product", comment: "")

        XCTAssertEqual(printed(nil), "")
        XCTAssertEqual(
            "self.dataManager.newProduct.arrProductPhotos \(printed(nil))",
            "self.dataManager.newProduct.arrProductPhotos "
        )
        XCTAssertFalse(FeaturedPhotoPolicy.removeObject(in: nil, at: 0))
        XCTAssertFalse(FeaturedPhotoPolicy.removeObject(in: nil, at: -1))
        XCTAssertNil(FeaturedPhotoPolicy.removingLink(nil, at: 0))
        XCTAssertFalse(FeaturedPhotoPolicy.promoteObject(in: nil, at: 1))
        XCTAssertFalse(FeaturedPhotoPolicy.canPromote(index: 0, count: 1))

        let fresh = HulaProduct()
        XCTAssertEqual(printed(fresh.arrProductPhotos), fresh.arrProductPhotos.description)
        XCTAssertNotEqual(printed(fresh.arrProductPhotos), "")
        XCTAssertNotEqual(printed(fresh.arrProductPhotos), printed(nil))
        XCTAssertEqual(fresh.arrProductPhotos.count, 0)
        XCTAssertFalse(FeaturedPhotoPolicy.removeObject(in: fresh.arrProductPhotos, at: 0))
        XCTAssertEqual(fresh.arrProductPhotos.count, 0)

        let draft = HulaProduct()
        draft.arrProductPhotos = nil
        XCTAssertNil(storedAlbum(draft.arrProductPhotos))
        XCTAssertEqual(printed(draft.arrProductPhotos), "")
        XCTAssertEqual(printed(nil), "")

        let draftAlbum = NSMutableArray()
        draftAlbum.add(" bike ")
        draft.arrProductPhotos = draftAlbum
        XCTAssertEqual(printed(draft.arrProductPhotos), draftAlbum.description)
        XCTAssertEqual(
            "self.dataManager.newProduct.arrProductPhotos \(printed(draft.arrProductPhotos))",
            "self.dataManager.newProduct.arrProductPhotos \(draftAlbum.description)"
        )
        XCTAssertNotEqual(
            "self.dataManager.newProduct.arrProductPhotos \(printed(draft.arrProductPhotos))",
            "self.dataManager.newProduct.arrProductPhotos "
        )
        XCTAssertEqual(draftAlbum.object(at: 0) as? String, " bike ")
        XCTAssertNotEqual(printed(draftAlbum), "")
        XCTAssertNotEqual(printed(draftAlbum), "bike")
        XCTAssertEqual(FeaturedPhotoPolicy.firstURL([" bike "]), "bike")

        let listed = HulaProduct()
        let listedAlbum = NSMutableArray()
        listedAlbum.add(" keep ")
        listedAlbum.add(" drop ")
        listed.arrProductPhotos = listedAlbum
        listed.arrProductPhotoLink = [" keep-url ", " drop-url "]
        XCTAssertNotEqual(printed(draft.arrProductPhotos), printed(listed.arrProductPhotos))
        XCTAssertEqual(printed(listed.arrProductPhotos), listedAlbum.description)
        XCTAssertTrue(FeaturedPhotoPolicy.removeObject(in: listed.arrProductPhotos, at: 1))
        XCTAssertEqual(listedAlbum.count, 1)
        XCTAssertEqual(listedAlbum.object(at: 0) as? String, " keep ")
        XCTAssertEqual(draftAlbum.count, 1)
        XCTAssertEqual(draftAlbum.object(at: 0) as? String, " bike ")
        XCTAssertEqual(printed(draft.arrProductPhotos), draftAlbum.description)
        if let remaining = FeaturedPhotoPolicy.removingLink(listed.arrProductPhotoLink, at: 1) {
            listed.arrProductPhotoLink = remaining
        }
        XCTAssertEqual(listed.arrProductPhotoLink ?? [], [" keep-url "])
        XCTAssertEqual((listed.arrProductPhotoLink ?? []).first ?? "", " keep-url ")
        XCTAssertNotEqual((listed.arrProductPhotoLink ?? []).first ?? "", "keep-url")

        draft.arrProductPhotos = nil
        XCTAssertEqual(printed(draft.arrProductPhotos), "")
        XCTAssertNil(storedAlbum(draft.arrProductPhotos))
        XCTAssertFalse(FeaturedPhotoPolicy.removeObject(in: draft.arrProductPhotos, at: 0))
        XCTAssertEqual(listedAlbum.count, 1)
        XCTAssertEqual(listedAlbum.object(at: 0) as? String, " keep ")

        listed.arrProductPhotos = nil
        listed.arrProductPhotoLink = nil
        XCTAssertNil(storedAlbum(listed.arrProductPhotos))
        XCTAssertFalse(FeaturedPhotoPolicy.removeObject(in: listed.arrProductPhotos, at: 0))
        XCTAssertNil(FeaturedPhotoPolicy.removingLink(listed.arrProductPhotoLink, at: 0))
        XCTAssertEqual(printed(listed.arrProductPhotos), "")

        let stable = NSMutableArray()
        stable.add(" only ")
        let stableDescription = stable.description
        XCTAssertEqual(printed(stable), stableDescription)
        XCTAssertFalse(FeaturedPhotoPolicy.removeObject(in: stable, at: 1))
        XCTAssertFalse(FeaturedPhotoPolicy.removeObject(in: stable, at: -1))
        XCTAssertEqual(stable.count, 1)
        XCTAssertEqual(stable.object(at: 0) as? String, " only ")
        XCTAssertEqual(printed(stable), stableDescription)
        XCTAssertNil(FeaturedPhotoPolicy.removingLink([" only "], at: 1))
        XCTAssertNil(FeaturedPhotoPolicy.removingLink([" only "], at: -1))
        XCTAssertEqual(FeaturedPhotoPolicy.removingLink([" only "], at: 0) ?? [], [])

        let featured = NSMutableArray()
        featured.add(" featured ")
        featured.add(" other ")
        XCTAssertFalse(FeaturedPhotoPolicy.canPromote(index: 0, count: featured.count))
        XCTAssertTrue(FeaturedPhotoPolicy.canPromote(index: 1, count: featured.count))
        XCTAssertFalse(FeaturedPhotoPolicy.canPromote(index: 2, count: featured.count))
        XCTAssertFalse(FeaturedPhotoPolicy.canPromote(index: -1, count: featured.count))
        XCTAssertFalse(FeaturedPhotoPolicy.promoteObject(in: featured, at: 0))
        XCTAssertEqual(featured.object(at: 0) as? String, " featured ")
        XCTAssertEqual(featured.object(at: 1) as? String, " other ")
        XCTAssertTrue(FeaturedPhotoPolicy.removeObject(in: featured, at: 0))
        XCTAssertEqual(featured.count, 1)
        XCTAssertEqual(featured.object(at: 0) as? String, " other ")
        XCTAssertEqual(FeaturedPhotoPolicy.removingLink([" featured ", " other "], at: 0) ?? [], [" other "])

        let blanks = NSMutableArray()
        blanks.add(" ")
        blanks.add("\n")
        XCTAssertEqual(printed(blanks), blanks.description)
        XCTAssertNotEqual(printed(blanks), "")
        XCTAssertNotEqual(printed(blanks), NSMutableArray().description)
        XCTAssertTrue(FeaturedPhotoPolicy.removeObject(in: blanks, at: 0))
        XCTAssertEqual(blanks.count, 1)
        XCTAssertEqual(blanks.object(at: 0) as? String, "\n")
        XCTAssertEqual(FeaturedPhotoPolicy.removingLink([" ", "\n"], at: 0) ?? [], ["\n"])
        XCTAssertEqual(FeaturedPhotoPolicy.removingLink(["   "], at: 0) ?? ["sentinel"], [])
        XCTAssertEqual(FeaturedPhotoPolicy.removingLink([" \n "], at: 0) ?? ["sentinel"], [])
        XCTAssertNil(FeaturedPhotoPolicy.firstURL([" "]))
        XCTAssertNil(FeaturedPhotoPolicy.firstURL(["   "]))
        XCTAssertNil(FeaturedPhotoPolicy.firstURL(["\n"]))
        XCTAssertNil(FeaturedPhotoPolicy.firstURL([" \n "]))
        XCTAssertNil(FeaturedPhotoPolicy.firstURL(nil))

        let tokens = [" ", "   ", "\n", " \n ", " bike ", " Bike ", "a&b", "xx_user"]
        for token in tokens {
            let row = NSMutableArray()
            row.add(token)
            XCTAssertEqual(printed(row), row.description)
            XCTAssertNotEqual(printed(row), "")
            XCTAssertNotEqual(printed(row), NSMutableArray().description)
            XCTAssertEqual(row.object(at: 0) as? String, token)
            XCTAssertNil(CommonUtils.nonEmptyTrimmed(" "))
        }

        let space = NSMutableArray()
        space.add(" ")
        let emptyString = NSMutableArray()
        emptyString.add("")
        let trimmedBike = NSMutableArray()
        trimmedBike.add("bike")
        XCTAssertNotEqual(printed(space), printed(emptyString))
        XCTAssertNotEqual(printed(space), printed(nil))
        XCTAssertNotEqual(printed(draftAlbum), printed(trimmedBike))
        XCTAssertEqual(draftAlbum.object(at: 0) as? String, " bike ")

        let amp = NSMutableArray()
        amp.add("a&b")
        XCTAssertEqual(printed(amp), amp.description)
        XCTAssertEqual(amp.object(at: 0) as? String, "a&b")
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded(nil), "")
        XCTAssertNotEqual(amp.object(at: 0) as? String, FormFieldPolicy.encoded("a&b"))
        XCTAssertNotEqual(printed(amp), "a%26b")

        let mixed = NSMutableArray()
        mixed.add(NSNull())
        mixed.add(" photo ")
        XCTAssertEqual(printed(mixed), mixed.description)
        XCTAssertNotEqual(printed(mixed), "")
        XCTAssertTrue(FeaturedPhotoPolicy.removeObject(in: mixed, at: 0))
        XCTAssertEqual(mixed.count, 1)
        XCTAssertEqual(mixed.object(at: 0) as? String, " photo ")
        XCTAssertNotEqual(mixed.object(at: 0) as? String, "photo")

        let many = NSMutableArray()
        many.add(" ")
        many.add(" bike ")
        many.add("a&b")
        XCTAssertEqual(printed(many), many.description)
        XCTAssertEqual(many.count, 3)
        XCTAssertEqual(many.object(at: 0) as? String, " ")
        XCTAssertEqual(many.object(at: 1) as? String, " bike ")
        XCTAssertEqual(many.object(at: 2) as? String, "a&b")

        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(nil), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(""), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(" "), " ")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(" bike "), " bike ")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText("a&b"), "a&b")
        XCTAssertNotEqual(HLCompleteProductProfileViewController.categoryPrintText("a&b"), "a%26b")
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: nil))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: " "))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: " \(serviceId) "))
        XCTAssertTrue(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: serviceId))
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(nil), "")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(" bike "), " bike ")
        XCTAssertEqual(HLCompleteProductProfileViewController.referenceImageURL(nil), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.referenceImageURL(" http://img "), " http://img ")
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(nil))
        XCTAssertTrue(HLHomeViewController.userNameEqualsEmpty(""))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(" "))
        XCTAssertEqual(HLHomeViewController.searchKeyword(from: nil), "")
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(nil))
        XCTAssertTrue(HLMyProductsViewController.isUntitledProduct(untitled))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nil, ""))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct(serviceId, serviceId))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: serviceId,
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: serviceId,
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// `HulaTrade.description` interpolated IUO `owner_id` and `other_id`
    /// (`String!`). A nil id crashed the print. `debugDescriptionText` returns
    /// the print string only. Nil becomes `""`. Whitespace is kept. Do not
    /// trim. Do not percent-encode. Do not use this helper for
    /// `TradeTurnPolicy.idsMatch` (nil still matches nobody, including `""`).
    /// Do not change `categoryPrintText` or `draftAlbumPrintText`. Do not
    /// enable the turn gate.
    func testNilTradeOwnerIdsDoNotCrashDebugDescriptionWithoutTrim() {
        func printed(ownerId: String?, otherId: String?) -> String {
            return HulaTrade.debugDescriptionText(ownerId: ownerId, otherId: otherId)
        }

        let empty = "**** Hula Trade - owner:  and other:   ****\n"
        let serviceId = CompleteProductProfilePolicy.serviceCategoryId
        let untitled = NSLocalizedString("Untitled product", comment: "")

        XCTAssertEqual(printed(ownerId: nil, otherId: nil), empty)
        XCTAssertEqual(printed(ownerId: "", otherId: ""), empty)
        XCTAssertEqual(printed(ownerId: nil, otherId: ""), empty)
        XCTAssertEqual(printed(ownerId: "", otherId: nil), empty)
        XCTAssertFalse(printed(ownerId: nil, otherId: nil).contains("nil"))

        let named = "**** Hula Trade - owner: Ada and other:   Bob****\n"
        XCTAssertEqual(printed(ownerId: "Ada", otherId: "Bob"), named)
        XCTAssertNotEqual(printed(ownerId: "Ada", otherId: "Bob"), empty)

        let fresh = HulaTrade()
        XCTAssertEqual(fresh.owner_id, "")
        XCTAssertEqual(fresh.other_id, "")
        XCTAssertEqual(fresh.description, empty)
        XCTAssertEqual(fresh.description, printed(ownerId: fresh.owner_id, otherId: fresh.other_id))

        fresh.owner_id = nil
        fresh.other_id = nil
        XCTAssertEqual(fresh.description, empty)
        XCTAssertEqual(printed(ownerId: fresh.owner_id, otherId: fresh.other_id), empty)
        XCTAssertNil(fresh.owner_id)
        XCTAssertNil(fresh.other_id)
        XCTAssertFalse(TradeTurnPolicy.idsMatch(fresh.owner_id, fresh.other_id))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, nil))
        XCTAssertTrue(TradeTurnPolicy.idsMatch("", ""))

        fresh.owner_id = " bike "
        fresh.other_id = "a&b"
        XCTAssertEqual(
            fresh.description,
            "**** Hula Trade - owner:  bike  and other:   a&b****\n"
        )
        XCTAssertEqual(fresh.description, printed(ownerId: " bike ", otherId: "a&b"))
        XCTAssertEqual(fresh.owner_id, " bike ")
        XCTAssertEqual(fresh.other_id, "a&b")
        XCTAssertNotEqual(fresh.description, printed(ownerId: "bike", otherId: "a%26b"))
        XCTAssertNotEqual(fresh.owner_id, "bike")
        XCTAssertNotEqual(fresh.other_id, "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded(nil), "")
        XCTAssertNotEqual(printed(ownerId: "a&b", otherId: "a&b"), printed(ownerId: "a%26b", otherId: "a%26b"))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(" bike ", "bike"))
        XCTAssertTrue(TradeTurnPolicy.idsMatch(" bike ", " bike "))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, " bike "))

        let tokens = [" ", "   ", "\n", " \n ", " bike ", " Bike ", "a&b", "xx_user", serviceId]
        for token in tokens {
            let row = HulaTrade()
            row.owner_id = token
            row.other_id = token
            XCTAssertEqual(row.description, printed(ownerId: token, otherId: token))
            XCTAssertEqual(row.owner_id, token)
            XCTAssertEqual(row.other_id, token)
            XCTAssertNotEqual(row.description, empty)
            XCTAssertNotEqual(printed(ownerId: token, otherId: ""), printed(ownerId: nil, otherId: ""))
            XCTAssertNil(CommonUtils.nonEmptyTrimmed(" "))
        }

        XCTAssertNotEqual(printed(ownerId: " ", otherId: ""), printed(ownerId: "", otherId: ""))
        XCTAssertNotEqual(printed(ownerId: " ", otherId: ""), printed(ownerId: nil, otherId: nil))
        XCTAssertNotEqual(printed(ownerId: "   ", otherId: " "), printed(ownerId: " ", otherId: "   "))
        XCTAssertNotEqual(printed(ownerId: "\n", otherId: ""), printed(ownerId: " ", otherId: ""))
        XCTAssertNotEqual(printed(ownerId: " \n ", otherId: " \n "), printed(ownerId: "\n", otherId: "\n"))
        XCTAssertNotEqual(printed(ownerId: " bike ", otherId: " Bike "), printed(ownerId: "bike", otherId: "Bike"))
        XCTAssertNotEqual(printed(ownerId: " Bike ", otherId: " bike "), printed(ownerId: " bike ", otherId: " Bike "))
        XCTAssertEqual(
            printed(ownerId: "xx_user", otherId: "xx_user"),
            "**** Hula Trade - owner: xx_user and other:   xx_user****\n"
        )
        XCTAssertNotEqual(printed(ownerId: "xx_user", otherId: ""), empty)
        XCTAssertFalse(TradeTurnPolicy.idsMatch("xx_user", " xx_user "))
        XCTAssertTrue(TradeTurnPolicy.idsMatch("xx_user", "xx_user"))

        let padded = " \(serviceId) "
        XCTAssertEqual(
            printed(ownerId: padded, otherId: serviceId),
            "**** Hula Trade - owner: \(padded) and other:   \(serviceId)****\n"
        )
        XCTAssertNotEqual(printed(ownerId: padded, otherId: serviceId), printed(ownerId: serviceId, otherId: serviceId))
        XCTAssertNotEqual(printed(ownerId: serviceId.uppercased(), otherId: serviceId), printed(ownerId: serviceId, otherId: serviceId))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(padded, serviceId))
        XCTAssertTrue(TradeTurnPolicy.idsMatch(serviceId, serviceId))

        fresh.owner_id = " keep "
        fresh.other_id = " peer "
        let stable = fresh.description
        XCTAssertEqual(stable, printed(ownerId: " keep ", otherId: " peer "))
        XCTAssertEqual(fresh.description, stable)
        XCTAssertEqual(fresh.owner_id, " keep ")
        XCTAssertEqual(fresh.other_id, " peer ")
        XCTAssertEqual(FormFieldPolicy.encoded(fresh.owner_id), FormFieldPolicy.encoded(" keep "))
        XCTAssertNotEqual(FormFieldPolicy.encoded(" keep "), " keep ")
        XCTAssertNotEqual(fresh.description, printed(ownerId: "keep", otherId: "peer"))

        XCTAssertEqual(HLEditProductMainViewController.draftAlbumPrintText(nil), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(nil), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(""), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(" "), " ")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(" bike "), " bike ")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText("a&b"), "a&b")
        XCTAssertNotEqual(HLCompleteProductProfileViewController.categoryPrintText("a&b"), "a%26b")
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: nil))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: " "))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: " \(serviceId) "))
        XCTAssertTrue(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: serviceId))
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(nil), "")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(" bike "), " bike ")
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(nil))
        XCTAssertTrue(HLHomeViewController.userNameEqualsEmpty(""))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(" "))
        XCTAssertEqual(HLHomeViewController.searchKeyword(from: nil), "")
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(nil))
        XCTAssertTrue(HLMyProductsViewController.isUntitledProduct(untitled))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nil, ""))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct(serviceId, serviceId))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: serviceId,
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: serviceId,
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// `HLProductModalViewController.playVideo` printed IUO `product.video_url`
    /// (`[String:String]!`) and passed that map into non-optional
    /// `CommonUtils.playableVideoURL`. A nil map crashed before the
    /// missing-video alert. `videoMapPrintText` returns the print string
    /// only. Nil becomes `""`. A non-nil map keeps `description`. Do not
    /// trim. Do not percent-encode. A nil map is not playable. Non-nil maps
    /// keep exact trade-id lookup. Do not route the print or the playback
    /// lookup through `HulaProduct.videoURL` (that trims the trade id). Do
    /// not change `CommonUtils.playableVideoURL`. Do not change
    /// `debugDescriptionText`. Do not enable the turn gate.
    func testNilVideoMapDoesNotCrashProductModalPlaybackWithoutTrim() {
        func printed(_ map: [String: String]?) -> String {
            return HLProductModalViewController.videoMapPrintText(map)
        }
        func played(_ map: [String: String]?, tradeId: String) -> URL? {
            return HLProductModalViewController.playableVideoURL(videoURLs: map, tradeId: tradeId)
        }

        let file = "https://hula.trading/files/video.mp4"
        let serviceId = CompleteProductProfilePolicy.serviceCategoryId
        let untitled = NSLocalizedString("Untitled product", comment: "")
        let emptyTrade = "**** Hula Trade - owner:  and other:   ****\n"

        XCTAssertEqual(printed(nil), "")
        XCTAssertFalse(printed(nil).contains("nil"))
        XCTAssertNil(played(nil, "t1"))
        XCTAssertNil(played(nil, ""))
        XCTAssertNil(played(nil, " "))
        XCTAssertNil(played(nil, " bike "))

        let product = HulaProduct()
        XCTAssertEqual(product.video_url.count, 0)
        product.video_url = nil
        XCTAssertEqual(printed(product.video_url), "")
        XCTAssertNil(played(product.video_url, "t1"))
        XCTAssertNil(product.video_url)
        XCTAssertEqual(HulaProduct.videoURL(product.video_url, forTradeId: "t1"), "")

        let empty: [String: String] = [:]
        XCTAssertEqual(printed(empty), empty.description)
        XCTAssertNotEqual(printed(empty), "")
        XCTAssertNil(played(empty, "t1"))
        XCTAssertNil(CommonUtils.playableVideoURL(videoURLs: empty, tradeId: "t1"))

        XCTAssertNil(played(["t1": ""], "t1"))
        XCTAssertNil(CommonUtils.playableVideoURL(videoURLs: ["t1": ""], tradeId: "t1"))
        XCTAssertNil(played(["other": file], "t1"))
        XCTAssertNil(CommonUtils.playableVideoURL(videoURLs: ["other": file], tradeId: "t1"))
        XCTAssertEqual(played(["t1": file], "t1")?.absoluteString, file)
        XCTAssertEqual(CommonUtils.playableVideoURL(videoURLs: ["t1": file], tradeId: "t1")?.absoluteString, file)
        XCTAssertEqual(HulaProduct.videoURL(["t1": file], forTradeId: "t1"), file)

        let spacedValue = ["t1": " "]
        XCTAssertEqual(printed(spacedValue), spacedValue.description)
        XCTAssertNotEqual(printed(spacedValue), printed(["t1": ""]))
        XCTAssertEqual(spacedValue["t1"], " ")
        XCTAssertNil(played(spacedValue, "t1"))
        XCTAssertNil(CommonUtils.playableVideoURL(videoURLs: spacedValue, tradeId: "t1"))
        XCTAssertEqual(HulaProduct.videoURL(spacedValue, forTradeId: "t1"), " ")

        let paddedFile = " \(file) "
        let paddedValue = ["t1": paddedFile]
        XCTAssertEqual(printed(paddedValue), paddedValue.description)
        XCTAssertEqual(paddedValue["t1"], paddedFile)
        XCTAssertNotEqual(paddedValue["t1"], file)
        XCTAssertNil(played(paddedValue, "t1"))
        XCTAssertNil(CommonUtils.playableVideoURL(videoURLs: paddedValue, tradeId: "t1"))
        XCTAssertEqual(HulaProduct.videoURL(paddedValue, forTradeId: "t1"), paddedFile)

        let exactSpace = [" ": file]
        XCTAssertEqual(printed(exactSpace), exactSpace.description)
        XCTAssertNotEqual(printed(exactSpace), "")
        XCTAssertEqual(played(exactSpace, " ")?.absoluteString, file)
        XCTAssertEqual(CommonUtils.playableVideoURL(videoURLs: exactSpace, tradeId: " ")?.absoluteString, file)
        XCTAssertNil(played(exactSpace, ""))
        XCTAssertNil(played(exactSpace, "bike"))
        XCTAssertEqual(HulaProduct.videoURL(exactSpace, forTradeId: " "), "")
        XCTAssertNil(CommonUtils.nonEmptyTrimmed(" "))

        let blankKey = ["": file]
        XCTAssertEqual(played(blankKey, "")?.absoluteString, file)
        XCTAssertEqual(CommonUtils.playableVideoURL(videoURLs: blankKey, tradeId: "")?.absoluteString, file)
        XCTAssertEqual(HulaProduct.videoURL(blankKey, forTradeId: ""), "")
        XCTAssertNil(played(blankKey, " "))

        let paddedKey = [" bike ": file]
        XCTAssertEqual(printed(paddedKey), paddedKey.description)
        XCTAssertEqual(played(paddedKey, " bike ")?.absoluteString, file)
        XCTAssertNil(played(paddedKey, "bike"))
        XCTAssertNil(played(paddedKey, " Bike "))
        XCTAssertEqual(HulaProduct.videoURL(paddedKey, forTradeId: " bike "), "")
        XCTAssertEqual(HulaProduct.videoURL(paddedKey, forTradeId: "bike"), "")
        XCTAssertEqual(paddedKey[" bike "], file)

        let trimmedKey = ["t1": file]
        XCTAssertNil(played(trimmedKey, " t1 "))
        XCTAssertNil(played(trimmedKey, "t1 "))
        XCTAssertNil(played(trimmedKey, " t1"))
        XCTAssertEqual(played(trimmedKey, "t1")?.absoluteString, file)
        XCTAssertEqual(HulaProduct.videoURL(trimmedKey, forTradeId: " t1 "), file)

        let ampersand = ["a&b": "a&b"]
        XCTAssertEqual(printed(ampersand), ampersand.description)
        XCTAssertTrue(printed(ampersand).contains("a&b"))
        XCTAssertFalse(printed(ampersand).contains("a%26b"))
        XCTAssertNotEqual(printed(ampersand), ["a%26b": "a%26b"].description)
        XCTAssertEqual(ampersand["a&b"], "a&b")
        XCTAssertNil(ampersand["a%26b"])
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded(nil), "")
        XCTAssertNotEqual(printed(ampersand), HulaProduct.videoURL(ampersand, forTradeId: "a&b"))
        let ampersandFile = ["a&b": file]
        XCTAssertEqual(played(ampersandFile, "a&b")?.absoluteString, file)
        XCTAssertNil(played(ampersandFile, "a%26b"))
        XCTAssertEqual(CommonUtils.playableVideoURL(videoURLs: ampersandFile, tradeId: "a&b")?.absoluteString, file)
        XCTAssertNil(CommonUtils.playableVideoURL(videoURLs: ampersandFile, tradeId: "a%26b"))
        XCTAssertEqual(HulaProduct.videoURL(ampersandFile, forTradeId: "a&b"), file)

        let malformed = ["t1": "not a url"]
        XCTAssertEqual(printed(malformed), malformed.description)
        XCTAssertNotEqual(printed(malformed), "not a url")
        XCTAssertNil(played(malformed, "t1"))
        XCTAssertNil(CommonUtils.playableVideoURL(videoURLs: malformed, tradeId: "t1"))
        XCTAssertEqual(HulaProduct.videoURL(malformed, forTradeId: "t1"), "not a url")

        let tokens = [" ", "   ", "\n", " \n ", " bike ", " Bike ", "a&b", "xx_user", serviceId]
        for token in tokens {
            let row = [token: token]
            XCTAssertEqual(printed(row), row.description)
            XCTAssertEqual(row[token], token)
            XCTAssertNotEqual(printed(row), "")
            XCTAssertFalse(printed(row).contains("%26"))
            let trimmed = token.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            if trimmed != token {
                XCTAssertNil(row[trimmed])
            }
            let stored = [token: file]
            XCTAssertEqual(played(stored, token)?.absoluteString, file)
            XCTAssertEqual(CommonUtils.playableVideoURL(videoURLs: stored, tradeId: token)?.absoluteString, file)
            XCTAssertNil(played(stored, token + "x"))
            XCTAssertEqual(stored[token], file)
        }

        var kept = [" bike ": " bike "]
        XCTAssertEqual(printed(kept), kept.description)
        XCTAssertNil(played(kept, " bike "))
        XCTAssertEqual(kept[" bike "], " bike ")
        XCTAssertEqual(kept.count, 1)
        kept[" bike "] = file
        XCTAssertEqual(played(kept, " bike ")?.absoluteString, file)
        XCTAssertEqual(kept[" bike "], file)
        XCTAssertNil(played(kept, "bike"))

        product.video_url = [" keep ": " keep "]
        XCTAssertEqual(printed(product.video_url), product.video_url.description)
        XCTAssertEqual(product.video_url[" keep "], " keep ")
        XCTAssertNil(played(product.video_url, "keep"))
        product.video_url = ["xx_user": file]
        XCTAssertEqual(played(product.video_url, "xx_user")?.absoluteString, file)
        XCTAssertNil(played(product.video_url, " xx_user "))
        XCTAssertEqual(product.video_url["xx_user"], file)

        XCTAssertEqual(HulaTrade.debugDescriptionText(ownerId: nil, otherId: nil), emptyTrade)
        XCTAssertEqual(HulaTrade.debugDescriptionText(ownerId: " bike ", otherId: "a&b"), "**** Hula Trade - owner:  bike  and other:   a&b****\n")
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, nil))
        XCTAssertTrue(TradeTurnPolicy.idsMatch("", ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(" bike ", "bike"))
        XCTAssertEqual(HLEditProductMainViewController.draftAlbumPrintText(nil), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(nil), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(" bike "), " bike ")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText("a&b"), "a&b")
        XCTAssertNotEqual(HLCompleteProductProfileViewController.categoryPrintText("a&b"), "a%26b")
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: nil))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: " "))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: " \(serviceId) "))
        XCTAssertTrue(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: serviceId))
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(nil), "")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(" bike "), " bike ")
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(nil))
        XCTAssertTrue(HLHomeViewController.userNameEqualsEmpty(""))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(" "))
        XCTAssertEqual(HLHomeViewController.searchKeyword(from: nil), "")
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(nil))
        XCTAssertTrue(HLMyProductsViewController.isUntitledProduct(untitled))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nil, ""))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct(serviceId, serviceId))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: serviceId,
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: serviceId,
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// Upload success assigned `video_requested[currentTradeId] = true` and
    /// `video_url[currentTradeId] = staticServerURL + path` on IUO maps. A nil
    /// map crashed before the success UI. `recordingUploadedVideo` stores the
    /// exact trade id and the exact flag or URL. A nil map becomes a
    /// one-entry map. Failure returns nil and does not write, so tag `43909`
    /// stays on the success path only. Do not trim. Do not percent-encode.
    /// Do not use `HulaProduct.videoURL` or `nonEmptyTrimmed`. Do not change
    /// `MediaUploadPolicy`. Do not change `videoMapPrintText` or
    /// `playableVideoURL`. Do not enable the turn gate.
    func testNilVideoMapDoesNotCrashUploadSuccessWithoutTrim() {
        let showUploaded = HLDataManager.MediaUploadPolicy.showUploaded
        let showRecord = HLDataManager.MediaUploadPolicy.showRecord
        let file = "/files/v.mp4"
        let storedFile = HulaConstants.staticServerURL + file
        let serviceId = CompleteProductProfilePolicy.serviceCategoryId
        let untitled = NSLocalizedString("Untitled product", comment: "")
        let emptyTrade = "**** Hula Trade - owner:  and other:   ****\n"

        func recorded(
            requested: [String: Bool]?,
            urls: [String: String]?,
            tradeId: String,
            uploadState: String,
            path: String?
        ) -> (requested: [String: Bool], urls: [String: String])? {
            return HLProductModalViewController.recordingUploadedVideo(
                requested: requested,
                urls: urls,
                tradeId: tradeId,
                uploadState: uploadState,
                path: path
            )
        }

        XCTAssertEqual(HulaConstants.staticServerURL, "https://hula.trading")
        XCTAssertEqual(showUploaded, "uploaded")
        XCTAssertEqual(showRecord, "record")
        XCTAssertNotEqual(showUploaded, showRecord)
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.videoButtonState(ok: true, path: file), showUploaded)
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.videoButtonState(ok: true, path: ""), showUploaded)
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.videoButtonState(ok: true, path: " "), showUploaded)
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.videoButtonState(ok: true, path: " bike "), showUploaded)
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.videoButtonState(ok: false, path: file), showRecord)
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.videoButtonState(ok: false, path: " "), showRecord)
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.videoButtonState(ok: true, path: nil), showRecord)
        XCTAssertEqual(HLDataManager.MediaUploadPolicy.uploadPath(from: ["path": file] as [String: Any]), file)
        XCTAssertNil(HLDataManager.MediaUploadPolicy.uploadPath(from: ["path": 1] as [String: Any]))
        XCTAssertNil(HLDataManager.MediaUploadPolicy.uploadPath(from: nil))

        XCTAssertNil(recorded(requested: nil, urls: nil, tradeId: "t1", uploadState: showRecord, path: file))
        XCTAssertNil(recorded(requested: nil, urls: nil, tradeId: "t1", uploadState: showUploaded, path: nil))
        XCTAssertNil(recorded(requested: nil, urls: nil, tradeId: "t1", uploadState: showRecord, path: nil))
        XCTAssertNil(recorded(requested: nil, urls: nil, tradeId: "t1", uploadState: "uploaded ", path: file))
        XCTAssertNil(recorded(requested: nil, urls: nil, tradeId: "t1", uploadState: "Uploaded", path: file))
        XCTAssertNil(recorded(requested: ["t1": true], urls: ["t1": storedFile], tradeId: "t1", uploadState: showRecord, path: file))

        let product = HulaProduct()
        product.video_requested = nil
        product.video_url = nil
        XCTAssertNil(recorded(
            requested: product.video_requested,
            urls: product.video_url,
            tradeId: "t1",
            uploadState: showRecord,
            path: file
        ))
        XCTAssertNil(product.video_requested)
        XCTAssertNil(product.video_url)
        XCTAssertEqual(HulaProduct.videoURL(product.video_url, forTradeId: "t1"), "")
        XCTAssertFalse(HulaProduct.isVideoRequested(product.video_requested, forTradeId: "t1"))

        guard let created = recorded(
            requested: product.video_requested,
            urls: product.video_url,
            tradeId: "t1",
            uploadState: showUploaded,
            path: file
        ) else {
            XCTFail("nil maps should become a one-entry upload record")
            return
        }
        XCTAssertNil(product.video_requested)
        XCTAssertNil(product.video_url)
        XCTAssertEqual(created.requested.count, 1)
        XCTAssertEqual(created.urls.count, 1)
        XCTAssertEqual(created.requested["t1"] ?? false, true)
        XCTAssertNil(created.requested[" t1 "])
        XCTAssertEqual(created.urls["t1"] ?? "", storedFile)
        XCTAssertNil(created.urls[" t1 "])
        XCTAssertFalse((created.urls["t1"] ?? "").contains("%26"))
        XCTAssertNotEqual(created.urls["t1"] ?? "", HulaConstants.staticServerURL + "/" + file)
        product.video_requested = created.requested
        product.video_url = created.urls
        XCTAssertEqual(product.video_requested["t1"] ?? false, true)
        XCTAssertEqual(product.video_url["t1"] ?? "", storedFile)
        XCTAssertEqual(HulaProduct.videoURL(product.video_url, forTradeId: "t1"), storedFile)
        XCTAssertTrue(HulaProduct.isVideoRequested(product.video_requested, forTradeId: "t1"))
        XCTAssertEqual(
            HLProductModalViewController.playableVideoURL(videoURLs: product.video_url, tradeId: "t1")?.absoluteString,
            storedFile
        )
        XCTAssertNil(HLProductModalViewController.playableVideoURL(videoURLs: product.video_url, tradeId: " t1 "))

        let priorRequested: [String: Bool] = ["other": false, "t1": false]
        let priorURLs: [String: String] = ["other": "keep", "t1": "old"]
        guard let replaced = recorded(
            requested: priorRequested,
            urls: priorURLs,
            tradeId: "t1",
            uploadState: showUploaded,
            path: file
        ) else {
            XCTFail("an existing map should record the uploaded trade")
            return
        }
        XCTAssertEqual(priorRequested["t1"] ?? true, false)
        XCTAssertEqual(priorRequested["other"] ?? true, false)
        XCTAssertEqual(priorURLs["t1"] ?? "", "old")
        XCTAssertEqual(priorURLs["other"] ?? "", "keep")
        XCTAssertEqual(priorRequested.count, 2)
        XCTAssertEqual(priorURLs.count, 2)
        XCTAssertEqual(replaced.requested.count, 2)
        XCTAssertEqual(replaced.urls.count, 2)
        XCTAssertEqual(replaced.requested["t1"] ?? false, true)
        XCTAssertEqual(replaced.requested["other"] ?? true, false)
        XCTAssertEqual(replaced.urls["t1"] ?? "", storedFile)
        XCTAssertEqual(replaced.urls["other"] ?? "", "keep")
        XCTAssertNil(replaced.urls["bike"])

        guard let added = recorded(
            requested: ["other": true],
            urls: nil,
            tradeId: "t1",
            uploadState: showUploaded,
            path: file
        ) else {
            XCTFail("a nil url map should become a one-entry map beside the existing request map")
            return
        }
        XCTAssertEqual(added.requested.count, 2)
        XCTAssertEqual(added.urls.count, 1)
        XCTAssertEqual(added.requested["other"] ?? false, true)
        XCTAssertEqual(added.requested["t1"] ?? false, true)
        XCTAssertEqual(added.urls["t1"] ?? "", storedFile)
        XCTAssertNil(added.urls["other"])

        guard let addedRequest = recorded(
            requested: nil,
            urls: ["other": " keep "],
            tradeId: "t1",
            uploadState: showUploaded,
            path: file
        ) else {
            XCTFail("a nil request map should become a one-entry map beside the existing url map")
            return
        }
        XCTAssertEqual(addedRequest.requested.count, 1)
        XCTAssertEqual(addedRequest.urls.count, 2)
        XCTAssertEqual(addedRequest.requested["t1"] ?? false, true)
        XCTAssertNil(addedRequest.requested["other"])
        XCTAssertEqual(addedRequest.urls["other"] ?? "", " keep ")
        XCTAssertEqual(addedRequest.urls["t1"] ?? "", storedFile)
        XCTAssertNotEqual(addedRequest.urls["other"] ?? "", "keep")

        let tokens = ["", " ", "   ", "\n", " \n ", " bike ", " Bike ", "a&b", "xx_user", " p&1 ", "prod/1", serviceId]
        for token in tokens {
            guard let row = recorded(
                requested: nil,
                urls: nil,
                tradeId: token,
                uploadState: showUploaded,
                path: token
            ) else {
                XCTFail("exact token should be stored")
                return
            }
            let stored = HulaConstants.staticServerURL + token
            XCTAssertEqual(row.requested.count, 1)
            XCTAssertEqual(row.urls.count, 1)
            XCTAssertEqual(row.requested[token] ?? false, true)
            XCTAssertEqual(row.urls[token] ?? "", stored)
            XCTAssertFalse((row.urls[token] ?? "").contains("%26"))
            XCTAssertFalse((row.urls[token] ?? "").contains("%2F"))
            let encodedToken = FormFieldPolicy.encoded(token)
            if encodedToken != token {
                XCTAssertNotEqual(row.urls[token] ?? "", HulaConstants.staticServerURL + encodedToken)
                XCTAssertNil(row.urls[encodedToken])
                XCTAssertNil(row.requested[encodedToken])
            }
            let trimmed = token.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            if trimmed != token {
                XCTAssertNil(row.requested[trimmed])
                XCTAssertNil(row.urls[trimmed])
                XCTAssertNotEqual(row.urls[token] ?? "", HulaConstants.staticServerURL + trimmed)
            }
            if trimmed.characters.count == 0 {
                XCTAssertEqual(HulaProduct.videoURL(row.urls, forTradeId: token), "")
                XCTAssertFalse(HulaProduct.isVideoRequested(row.requested, forTradeId: token))
            } else if trimmed != token {
                XCTAssertEqual(HulaProduct.videoURL(row.urls, forTradeId: token), "")
                XCTAssertEqual(HulaProduct.videoURL(row.urls, forTradeId: trimmed), "")
                XCTAssertFalse(HulaProduct.isVideoRequested(row.requested, forTradeId: token))
            } else {
                XCTAssertEqual(HulaProduct.videoURL(row.urls, forTradeId: token), stored)
                XCTAssertTrue(HulaProduct.isVideoRequested(row.requested, forTradeId: token))
            }
            XCTAssertNil(CommonUtils.playableVideoURL(videoURLs: row.urls, tradeId: token + "x"))
        }

        guard let spaced = recorded(
            requested: [:] as [String: Bool],
            urls: [:] as [String: String],
            tradeId: " ",
            uploadState: showUploaded,
            path: " "
        ) else {
            XCTFail("a space trade id should be stored")
            return
        }
        XCTAssertEqual(spaced.urls[" "] ?? "", HulaConstants.staticServerURL + " ")
        XCTAssertNil(spaced.urls[""])
        XCTAssertNil(spaced.urls["bike"])
        XCTAssertNil(CommonUtils.nonEmptyTrimmed(" "))
        XCTAssertEqual(HulaProduct.videoURL(spaced.urls, forTradeId: " "), "")
        XCTAssertNil(HLProductModalViewController.playableVideoURL(videoURLs: spaced.urls, tradeId: " "))
        XCTAssertEqual(HLProductModalViewController.videoMapPrintText(spaced.urls), spaced.urls.description)
        XCTAssertNotEqual(HLProductModalViewController.videoMapPrintText(spaced.urls), "")

        guard let padded = recorded(
            requested: ["bike": false],
            urls: ["bike": storedFile],
            tradeId: " bike ",
            uploadState: showUploaded,
            path: " bike "
        ) else {
            XCTFail("a padded trade id should stay padded")
            return
        }
        XCTAssertEqual(padded.requested.count, 2)
        XCTAssertEqual(padded.urls.count, 2)
        XCTAssertEqual(padded.requested[" bike "] ?? false, true)
        XCTAssertEqual(padded.requested["bike"] ?? true, false)
        XCTAssertEqual(padded.urls[" bike "] ?? "", HulaConstants.staticServerURL + " bike ")
        XCTAssertEqual(padded.urls["bike"] ?? "", storedFile)
        XCTAssertNotEqual(padded.urls[" bike "] ?? "", HulaConstants.staticServerURL + "bike")
        XCTAssertEqual(HulaProduct.videoURL(padded.urls, forTradeId: " bike "), "")
        XCTAssertEqual(HulaProduct.videoURL(padded.urls, forTradeId: "bike"), storedFile)
        XCTAssertNil(HLProductModalViewController.playableVideoURL(videoURLs: padded.urls, tradeId: " bike "))
        XCTAssertEqual(
            HLProductModalViewController.playableVideoURL(videoURLs: padded.urls, tradeId: "bike")?.absoluteString,
            storedFile
        )

        guard let ampersand = recorded(
            requested: nil,
            urls: nil,
            tradeId: "a&b",
            uploadState: showUploaded,
            path: "a&b"
        ) else {
            XCTFail("an ampersand trade id should stay unencoded")
            return
        }
        XCTAssertEqual(ampersand.urls["a&b"] ?? "", HulaConstants.staticServerURL + "a&b")
        XCTAssertNil(ampersand.urls["a%26b"])
        XCTAssertNil(ampersand.requested["a%26b"])
        XCTAssertFalse((ampersand.urls["a&b"] ?? "").contains("%26"))
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded(nil), "")
        XCTAssertNotEqual(ampersand.urls["a&b"] ?? "", HulaConstants.staticServerURL + "a%26b")
        XCTAssertNotEqual(ampersand.urls["a&b"] ?? "", FormFieldPolicy.encoded(HulaConstants.staticServerURL + "a&b"))
        XCTAssertEqual(HulaProduct.videoURL(ampersand.urls, forTradeId: "a&b"), HulaConstants.staticServerURL + "a&b")
        XCTAssertEqual(HulaProduct.videoURL(ampersand.urls, forTradeId: "a%26b"), "")

        guard let slash = recorded(
            requested: nil,
            urls: ["keep": "keep"],
            tradeId: "prod/1",
            uploadState: showUploaded,
            path: "prod/1"
        ) else {
            XCTFail("a slash path should stay unencoded")
            return
        }
        XCTAssertEqual(slash.urls["prod/1"] ?? "", HulaConstants.staticServerURL + "prod/1")
        XCTAssertNil(slash.urls["prod%2F1"])
        XCTAssertEqual(slash.urls["keep"] ?? "", "keep")
        XCTAssertFalse((slash.urls["prod/1"] ?? "").contains("%2F"))
        XCTAssertEqual(slash.requested.count, 1)
        XCTAssertEqual(slash.urls.count, 2)

        guard let blankPath = recorded(
            requested: [:] as [String: Bool],
            urls: [:] as [String: String],
            tradeId: "t1",
            uploadState: showUploaded,
            path: ""
        ) else {
            XCTFail("an empty path should still be concatenated")
            return
        }
        XCTAssertEqual(blankPath.urls["t1"] ?? "", HulaConstants.staticServerURL)
        XCTAssertNotEqual(blankPath.urls["t1"] ?? "", "")
        XCTAssertEqual(blankPath.requested["t1"] ?? false, true)
        XCTAssertEqual(HulaProduct.videoURL(blankPath.urls, forTradeId: "t1"), HulaConstants.staticServerURL)
        XCTAssertEqual(
            HLProductModalViewController.playableVideoURL(videoURLs: blankPath.urls, tradeId: "t1")?.absoluteString,
            HulaConstants.staticServerURL
        )

        product.video_requested = ["keep": false]
        product.video_url = ["keep": " keep "]
        XCTAssertNil(recorded(
            requested: product.video_requested,
            urls: product.video_url,
            tradeId: " ",
            uploadState: showRecord,
            path: " "
        ))
        XCTAssertEqual(product.video_requested.count, 1)
        XCTAssertEqual(product.video_url.count, 1)
        XCTAssertEqual(product.video_requested["keep"] ?? true, false)
        XCTAssertEqual(product.video_url["keep"] ?? "", " keep ")
        XCTAssertNil(product.video_url[" "])

        XCTAssertEqual(HLProductModalViewController.videoMapPrintText(nil), "")
        XCTAssertNil(HLProductModalViewController.playableVideoURL(videoURLs: nil, tradeId: "t1"))
        XCTAssertEqual(HulaTrade.debugDescriptionText(ownerId: nil, otherId: nil), emptyTrade)
        XCTAssertEqual(HulaTrade.debugDescriptionText(ownerId: " bike ", otherId: "a&b"), "**** Hula Trade - owner:  bike  and other:   a&b****\n")
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, nil))
        XCTAssertTrue(TradeTurnPolicy.idsMatch("", ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(" bike ", "bike"))
        XCTAssertEqual(HLEditProductMainViewController.draftAlbumPrintText(nil), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(nil), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(" bike "), " bike ")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText("a&b"), "a&b")
        XCTAssertNotEqual(HLCompleteProductProfileViewController.categoryPrintText("a&b"), "a%26b")
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: nil))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: " "))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: " \(serviceId) "))
        XCTAssertTrue(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: serviceId))
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(nil), "")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(" bike "), " bike ")
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(nil))
        XCTAssertTrue(HLHomeViewController.userNameEqualsEmpty(""))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(" "))
        XCTAssertEqual(HLHomeViewController.searchKeyword(from: nil), "")
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(nil))
        XCTAssertTrue(HLMyProductsViewController.isUntitledProduct(untitled))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nil, ""))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct(serviceId, serviceId))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: serviceId,
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: serviceId,
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// Seller-products reload printed IUO `sellerUser.location` (`CLLocation!`)
    /// before optional `getDistanceFrom`. A nil location crashed the print.
    /// `locationPrintText` returns the print string only. Nil becomes `""`.
    /// A non-nil location keeps `description`, including `0,0`. Distance still
    /// returns "-" for nil and for `0,0`. Do not trim. Do not percent-encode.
    /// Do not route the print through `HulaUser.debugDescriptionText` or
    /// `getDistanceFrom`. Do not change distance math. Do not enable the turn
    /// gate.
    func testNilSellerLocationDoesNotCrashProductDetailPrintWithoutChangingDistance() {
        let utils = CommonUtils.sharedInstance
        let serviceId = CompleteProductProfilePolicy.serviceCategoryId
        let untitled = NSLocalizedString("Untitled product", comment: "")
        let emptyTrade = "**** Hula Trade - owner:  and other:   ****\n"
        let origin = CLLocation(latitude: 0, longitude: 0)
        let nyc = CLLocation(latitude: 1.5, longitude: -2.25)
        let south = CLLocation(latitude: -33.865143, longitude: 151.2099)
        let precise = CLLocation(latitude: 10.9, longitude: -0.1)
        let axis = CLLocation(latitude: 0, longitude: -74)
        let pole = CLLocation(latitude: 90, longitude: 180)
        let anti = CLLocation(latitude: -90, longitude: -180)
        let stamped = CLLocation(
            coordinate: CLLocationCoordinate2D(latitude: 40.75, longitude: -74),
            altitude: 12.5,
            horizontalAccuracy: 5,
            verticalAccuracy: 3,
            timestamp: Date(timeIntervalSince1970: 1500000000)
        )
        let invalid = CLLocation(
            coordinate: CLLocationCoordinate2D(latitude: 1, longitude: 2),
            altitude: 0,
            horizontalAccuracy: -1,
            verticalAccuracy: -1,
            timestamp: Date(timeIntervalSince1970: 0)
        )

        func printed(_ location: CLLocation?) -> String {
            return HLProductDetailViewController.locationPrintText(location)
        }

        XCTAssertEqual(printed(nil), "")
        XCTAssertEqual(utils.getDistanceFrom(loc: nil), "-")
        XCTAssertEqual(utils.getDistanceFrom(loc: origin), "-")
        XCTAssertEqual(utils.getDistanceFrom(lat: 0, lon: 0), "-")
        XCTAssertNotEqual(printed(nil), "-")
        XCTAssertNotEqual(printed(origin), "")
        XCTAssertNotEqual(printed(origin), "-")
        XCTAssertEqual(printed(origin), origin.description)
        XCTAssertEqual(printed(origin), printed(origin))
        XCTAssertNotEqual(origin.description, "")
        XCTAssertNotEqual(printed(nil), origin.description)

        let nilDebug = HulaUser.debugDescriptionText(userId: nil, nick: nil, location: nil)
        XCTAssertEqual(nilDebug, "User id: ; nick:     location: 0.0 ,  0.0\n")
        XCTAssertNotEqual(printed(nil), nilDebug)
        XCTAssertNotEqual(printed(origin), nilDebug)
        let nycDebug = HulaUser.debugDescriptionText(userId: "u1", nick: "a&b", location: nyc)
        XCTAssertEqual(nycDebug, "User id: u1; nick:   a&b  location: 1.5 ,  -2.25\n")
        XCTAssertNotEqual(printed(nyc), nycDebug)
        XCTAssertNotEqual(nycDebug, "a%26b")
        XCTAssertFalse(nycDebug.contains("%26"))
        XCTAssertEqual(printed(nyc), nyc.description)
        XCTAssertNotEqual(printed(nyc), utils.getDistanceFrom(loc: nyc))
        XCTAssertEqual(printed(south), south.description)
        XCTAssertEqual(printed(precise), precise.description)
        XCTAssertEqual(printed(axis), axis.description)
        XCTAssertEqual(printed(pole), pole.description)
        XCTAssertEqual(printed(anti), anti.description)
        XCTAssertEqual(printed(stamped), stamped.description)
        XCTAssertEqual(printed(invalid), invalid.description)
        XCTAssertNotEqual(printed(axis), "")
        XCTAssertNotEqual(printed(axis), "-")
        XCTAssertNotEqual(printed(precise), printed(origin))
        XCTAssertFalse(printed(nyc).contains("%26"))
        XCTAssertFalse(printed(south).contains("%2F"))
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded(nil), "")
        XCTAssertNotEqual(printed(nyc), FormFieldPolicy.encoded(nyc.description))

        assertLocation(origin, latitude: 0, longitude: 0)
        assertLocation(nyc, latitude: 1.5, longitude: -2.25)
        assertLocation(south, latitude: -33.865143, longitude: 151.2099)
        assertLocation(precise, latitude: 10.9, longitude: -0.1)
        assertLocation(axis, latitude: 0, longitude: -74)
        assertLocation(pole, latitude: 90, longitude: 180)
        assertLocation(anti, latitude: -90, longitude: -180)
        assertLocation(stamped, latitude: 40.75, longitude: -74)
        XCTAssertEqual(stamped.altitude, 12.5, accuracy: 0.0000001)
        XCTAssertEqual(stamped.horizontalAccuracy, 5, accuracy: 0.0000001)
        XCTAssertEqual(stamped.verticalAccuracy, 3, accuracy: 0.0000001)
        XCTAssertEqual(stamped.timestamp.timeIntervalSince1970, 1500000000, accuracy: 0.001)
        XCTAssertEqual(invalid.horizontalAccuracy, -1, accuracy: 0.0000001)
        XCTAssertEqual(precise.coordinate.latitude, 10.9, accuracy: 0.0000001)
        XCTAssertEqual(Int(precise.coordinate.latitude), 10)

        var iuoLocation: CLLocation! = nil
        XCTAssertEqual(printed(iuoLocation), "")
        iuoLocation = nyc
        XCTAssertEqual(printed(iuoLocation), nyc.description)
        XCTAssertTrue(iuoLocation === nyc)

        let seller = HulaUser()
        XCTAssertNotNil(seller.location)
        assertLocation(seller.location, latitude: 0, longitude: 0)
        XCTAssertEqual(printed(seller.location), seller.location.description)
        XCTAssertEqual(utils.getDistanceFrom(loc: seller.location), "-")
        let defaultLocation: CLLocation = seller.location
        seller.populate(with: ["nick": " bike ", "name": "a&b"])
        XCTAssertEqual(seller.userNick, " bike ")
        XCTAssertEqual(seller.userName, "a&b")
        XCTAssertNotEqual(seller.userName, "a%26b")
        XCTAssertNotEqual(seller.userNick, "bike")
        assertLocation(seller.location, latitude: 0, longitude: 0)
        XCTAssertTrue(seller.location === defaultLocation)
        XCTAssertEqual(printed(seller.location), defaultLocation.description)

        seller.populate(with: ["location": NSNull(), "nick": " \n "])
        XCTAssertEqual(seller.userNick, " \n ")
        XCTAssertTrue(seller.location === defaultLocation)
        XCTAssertEqual(printed(seller.location), defaultLocation.description)

        seller.populate(with: ["location": [true, false]])
        assertLocation(seller.location, latitude: 0, longitude: 0)
        XCTAssertEqual(printed(seller.location), seller.location.description)

        seller.populate(with: ["location": [] as [Any]])
        assertLocation(seller.location, latitude: 0, longitude: 0)

        seller.populate(with: [
            "location": [NSNumber(value: 0), NSNumber(value: 0)],
            "nick": "xx_user"
        ])
        assertLocation(seller.location, latitude: 0, longitude: 0)
        XCTAssertEqual(seller.userNick, "xx_user")
        XCTAssertNotEqual(printed(seller.location), "")
        XCTAssertEqual(printed(seller.location), seller.location.description)
        XCTAssertEqual(utils.getDistanceFrom(loc: seller.location), "-")
        XCTAssertNotEqual(printed(seller.location), utils.getDistanceFrom(loc: seller.location))

        seller.location = nil
        seller.userId = nil
        seller.userNick = nil
        XCTAssertEqual(printed(seller.location), "")
        XCTAssertEqual(utils.getDistanceFrom(loc: seller.location), "-")
        XCTAssertEqual(seller.description, nilDebug)
        XCTAssertNotEqual(printed(seller.location), seller.description)
        seller.populate(with: ["location": "not coordinates", "nick": " bike "])
        XCTAssertEqual(seller.userNick, " bike ")
        XCTAssertEqual(printed(seller.location), "")
        XCTAssertEqual(utils.getDistanceFrom(loc: seller.location), "-")

        seller.populate(with: [
            "location": [
                NSNumber(value: -33.865143),
                NSNumber(value: 151.2099)
            ],
            "nick": "a&b",
            "name": " Bike "
        ])
        assertLocation(seller.location, latitude: -33.865143, longitude: 151.2099)
        XCTAssertEqual(seller.userNick, "a&b")
        XCTAssertEqual(seller.userName, " Bike ")
        XCTAssertNotEqual(seller.userNick, "a%26b")
        XCTAssertNotEqual(seller.userName, "Bike")
        XCTAssertEqual(printed(seller.location), seller.location.description)
        XCTAssertNotEqual(printed(seller.location), "")
        XCTAssertNotEqual(printed(seller.location), "-")
        XCTAssertFalse(printed(seller.location).contains("%26"))
        let stored: CLLocation = seller.location
        XCTAssertEqual(printed(stored), stored.description)
        XCTAssertTrue(seller.location === stored)
        XCTAssertEqual(utils.getDistanceFrom(loc: nil), "-")

        seller.location = stamped
        XCTAssertTrue(seller.location === stamped)
        XCTAssertEqual(printed(seller.location), stamped.description)
        XCTAssertEqual(stamped.timestamp.timeIntervalSince1970, 1500000000, accuracy: 0.001)
        XCTAssertEqual(utils.getDistanceFrom(loc: seller.location), utils.getDistanceFrom(loc: stamped))
        XCTAssertNotEqual(printed(seller.location), utils.getDistanceFrom(loc: stamped))

        XCTAssertNil(HLProductModalViewController.recordingUploadedVideo(
            requested: nil,
            urls: nil,
            tradeId: "t1",
            uploadState: HLDataManager.MediaUploadPolicy.showRecord,
            path: "/files/v.mp4"
        ))
        XCTAssertEqual(HLProductModalViewController.videoMapPrintText(nil), "")
        XCTAssertNil(HLProductModalViewController.playableVideoURL(videoURLs: nil, tradeId: "t1"))
        XCTAssertEqual(HulaTrade.debugDescriptionText(ownerId: nil, otherId: nil), emptyTrade)
        XCTAssertEqual(HulaTrade.debugDescriptionText(ownerId: " bike ", otherId: "a&b"), "**** Hula Trade - owner:  bike  and other:   a&b****\n")
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, nil))
        XCTAssertTrue(TradeTurnPolicy.idsMatch("", ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(" bike ", "bike"))
        XCTAssertEqual(HLEditProductMainViewController.draftAlbumPrintText(nil), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(nil), "")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText(" bike "), " bike ")
        XCTAssertEqual(HLCompleteProductProfileViewController.categoryPrintText("a&b"), "a&b")
        XCTAssertNotEqual(HLCompleteProductProfileViewController.categoryPrintText("a&b"), "a%26b")
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: nil))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: " "))
        XCTAssertFalse(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: " \(serviceId) "))
        XCTAssertTrue(CompleteProductProfilePolicy.shouldHideConditionGroup(categoryId: serviceId))
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(nil), "")
        XCTAssertEqual(HLEditProductMainViewController.editorPreviousText(" bike "), " bike ")
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(nil))
        XCTAssertTrue(HLHomeViewController.userNameEqualsEmpty(""))
        XCTAssertFalse(HLHomeViewController.userNameEqualsEmpty(" "))
        XCTAssertEqual(HLHomeViewController.searchKeyword(from: nil), "")
        XCTAssertFalse(HLMyProductsViewController.isUntitledProduct(nil))
        XCTAssertTrue(HLMyProductsViewController.isUntitledProduct(untitled))
        XCTAssertFalse(HLBarterScreenViewController.sameListedProduct(nil, ""))
        XCTAssertTrue(HLBarterScreenViewController.sameListedProduct(serviceId, serviceId))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: serviceId,
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: serviceId,
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// Trade-room nick labels and chat badges identify the counterparty.
    /// A nick shorter than 17 characters stays exact, including spaces and
    /// `&`. Longer nicks keep 15 characters plus "...". `displayNick` trims
    /// and must not be used here. Chat badges match owner ids exactly: a
    /// padded id is not the trimmed id, so the unread side does not flip.
    /// Missing owner id still matches viewer `""`. Do not percent-encode.
    /// Do not enable the turn gate.
    func testTradeRoomNickAndChatBadgeKeepExactIdentityStrings() {
        XCTAssertNil(HLSwappViewController.otherUserNickLabel(nil))

        XCTAssertEqual(HLSwappViewController.otherUserNickLabel(""), "")
        XCTAssertEqual(HLSwappViewController.otherUserNickLabel(" "), " ")
        XCTAssertEqual(HLSwappViewController.otherUserNickLabel("   "), "   ")
        XCTAssertEqual(HLSwappViewController.otherUserNickLabel("\n"), "\n")
        XCTAssertEqual(HLSwappViewController.otherUserNickLabel(" \n "), " \n ")
        XCTAssertEqual(HLSwappViewController.otherUserNickLabel(" bike "), " bike ")
        XCTAssertEqual(HLSwappViewController.otherUserNickLabel(" Bike "), " Bike ")
        XCTAssertEqual(HLSwappViewController.otherUserNickLabel("a&b"), "a&b")
        XCTAssertEqual(HLSwappViewController.otherUserNickLabel("xx_user"), "xx_user")
        XCTAssertNotEqual(HLSwappViewController.otherUserNickLabel(" bike "), "bike")
        XCTAssertNotEqual(HLSwappViewController.otherUserNickLabel("a&b"), "a%26b")
        XCTAssertNotEqual(HLSwappViewController.otherUserNickLabel(" Bike "), "Bike")
        XCTAssertEqual(CommonUtils.displayNick(" bike "), "bike")
        XCTAssertEqual(CommonUtils.displayNick(" "), "")
        XCTAssertNil(CommonUtils.displayNick(nil))
        XCTAssertNotEqual(
            HLSwappViewController.otherUserNickLabel(" bike "),
            CommonUtils.displayNick(" bike ")
        )
        XCTAssertNotEqual(
            HLSwappViewController.otherUserNickLabel(" "),
            CommonUtils.displayNick(" ")
        )
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertNotEqual(
            HLSwappViewController.otherUserNickLabel("a&b"),
            FormFieldPolicy.encoded("a&b")
        )

        let sixteen = String(repeating: Character("a"), count: 16)
        let seventeen = String(repeating: Character("b"), count: 17)
        let fifteenBs = String(repeating: Character("b"), count: 15)
        XCTAssertEqual(HLSwappViewController.otherUserNickLabel(sixteen), sixteen)
        XCTAssertEqual(HLSwappViewController.otherUserNickLabel(seventeen), fifteenBs + "...")
        XCTAssertFalse((HLSwappViewController.otherUserNickLabel(seventeen) ?? "").contains("%"))

        let paddedLong = " " + String(repeating: Character("a"), count: 20)
        let expectedPadded = " " + String(repeating: Character("a"), count: 14) + "..."
        XCTAssertEqual(HLSwappViewController.otherUserNickLabel(paddedLong), expectedPadded)
        XCTAssertNotEqual(HLSwappViewController.otherUserNickLabel(paddedLong), CommonUtils.displayNick(paddedLong))

        let ampersandLong = "a&b" + String(repeating: Character("c"), count: 20)
        let expectedAmpersand = "a&b" + String(repeating: Character("c"), count: 12) + "..."
        XCTAssertEqual(HLSwappViewController.otherUserNickLabel(ampersandLong), expectedAmpersand)
        XCTAssertFalse((HLSwappViewController.otherUserNickLabel(ampersandLong) ?? "").contains("%26"))

        let emoji = String(repeating: Character("🙂"), count: 17)
        let emojiLabel = String(repeating: Character("🙂"), count: 15) + "..."
        XCTAssertEqual(HLSwappViewController.otherUserNickLabel(emoji), emojiLabel)

        let trade: NSDictionary = [
            "owner_id": " bike ",
            "other_id": "a&b",
            "owner_unread": NSNumber(value: 3),
            "other_unread": NSNumber(value: 9)
        ]
        let ownerView = HLSwappViewController.peerChatContext(from: trade, viewerId: " bike ")
        XCTAssertEqual(ownerView.peerId, "a&b")
        XCTAssertEqual(ownerView.unread, 3)
        XCTAssertNotEqual(ownerView.peerId, "a%26b")

        let trimmedOwner = HLSwappViewController.peerChatContext(from: trade, viewerId: "bike")
        XCTAssertEqual(trimmedOwner.peerId, " bike ")
        XCTAssertEqual(trimmedOwner.unread, 9)
        XCTAssertNotEqual(trimmedOwner.peerId, "bike")

        let otherView = HLSwappViewController.peerChatContext(from: trade, viewerId: "a&b")
        XCTAssertEqual(otherView.peerId, " bike ")
        XCTAssertEqual(otherView.unread, 9)
        XCTAssertNotEqual(otherView.peerId, ownerView.peerId)

        let encodedViewer = HLSwappViewController.peerChatContext(from: trade, viewerId: "a%26b")
        XCTAssertEqual(encodedViewer.peerId, " bike ")
        XCTAssertEqual(encodedViewer.unread, 9)

        let newlineTrade: NSDictionary = [
            "owner_id": " \n ",
            "other_id": "peer",
            "owner_unread": NSNumber(value: 10.9),
            "other_unread": NSNumber(value: -2)
        ]
        let newlineOwner = HLSwappViewController.peerChatContext(from: newlineTrade, viewerId: " \n ")
        XCTAssertEqual(newlineOwner.peerId, "peer")
        XCTAssertEqual(newlineOwner.unread, 10)
        let newlineMiss = HLSwappViewController.peerChatContext(from: newlineTrade, viewerId: "\n")
        XCTAssertEqual(newlineMiss.peerId, " \n ")
        XCTAssertEqual(newlineMiss.unread, -2)

        let missingOwner: NSDictionary = [
            "other_id": "peer",
            "owner_unread": NSNumber(value: 2),
            "other_unread": NSNumber(value: 8)
        ]
        let emptyViewer = HLSwappViewController.peerChatContext(from: missingOwner, viewerId: "")
        XCTAssertEqual(emptyViewer.peerId, "peer")
        XCTAssertEqual(emptyViewer.unread, 2)
        let stranger = HLSwappViewController.peerChatContext(from: missingOwner, viewerId: "me")
        XCTAssertEqual(stranger.peerId, "")
        XCTAssertEqual(stranger.unread, 8)

        let nullOwner: NSDictionary = [
            "owner_id": NSNull(),
            "other_id": "peer",
            "owner_unread": true,
            "other_unread": "4"
        ]
        XCTAssertEqual(HLSwappViewController.peerChatContext(from: nullOwner, viewerId: "").peerId, "peer")
        XCTAssertEqual(HLSwappViewController.peerChatContext(from: nullOwner, viewerId: "").unread, 0)
        XCTAssertEqual(HLSwappViewController.peerChatContext(from: nullOwner, viewerId: "peer").unread, 0)

        let numericOwner: NSDictionary = [
            "owner_id": NSNumber(value: 1),
            "other_id": "peer",
            "owner_unread": NSNumber(value: 4),
            "other_unread": NSNumber(value: 5)
        ]
        XCTAssertEqual(HLSwappViewController.peerChatContext(from: numericOwner, viewerId: "1").peerId, "")
        XCTAssertEqual(HLSwappViewController.peerChatContext(from: numericOwner, viewerId: "1").unread, 5)

        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, nil))
        XCTAssertTrue(TradeTurnPolicy.idsMatch("", ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(" bike ", "bike"))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: " bike ",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// Lobby rooms place the viewer's products on the left and badge the
    /// viewer's unread count. The side is `idsMatch` on `other_id`, not
    /// `peerChatContext`. A missing other id is not viewer `""`, so the badge
    /// stays on `owner_unread` and the avatar is not loaded. `" bike "` is
    /// not `bike`. `"a&b"` is not percent-encoded. Counts that are not greater
    /// than 0 stay hidden. `10.9` truncates to 10. Do not enable the turn gate.
    func testLobbyRoomLayoutKeepsViewerTrayOnTheLeftWithoutCoalescingIds() {
        let padded: NSDictionary = [
            "owner_id": "a&b",
            "other_id": " bike ",
            "owner_unread": NSNumber(value: 4),
            "other_unread": NSNumber(value: 9)
        ]
        let otherView = HLDashboardViewController.lobbyRoomLayout(from: padded, viewerId: " bike ")
        XCTAssertTrue(otherView.viewerIsOther)
        XCTAssertEqual(otherView.counterpartyId, "a&b")
        XCTAssertNotEqual(otherView.counterpartyId, "a%26b")
        XCTAssertEqual(otherView.otherProductsSide, "left")
        XCTAssertEqual(otherView.ownerProductsSide, "right")
        XCTAssertEqual(otherView.unreadCount, 9)
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertNotEqual(otherView.counterpartyId, FormFieldPolicy.encoded("a&b"))

        let trimmedOther = HLDashboardViewController.lobbyRoomLayout(from: padded, viewerId: "bike")
        XCTAssertFalse(trimmedOther.viewerIsOther)
        XCTAssertEqual(trimmedOther.counterpartyId, " bike ")
        XCTAssertNotEqual(trimmedOther.counterpartyId, "bike")
        XCTAssertEqual(trimmedOther.otherProductsSide, "right")
        XCTAssertEqual(trimmedOther.ownerProductsSide, "left")
        XCTAssertEqual(trimmedOther.unreadCount, 4)

        let ownerView = HLDashboardViewController.lobbyRoomLayout(from: padded, viewerId: "a&b")
        XCTAssertFalse(ownerView.viewerIsOther)
        XCTAssertEqual(ownerView.counterpartyId, " bike ")
        XCTAssertEqual(ownerView.otherProductsSide, "right")
        XCTAssertEqual(ownerView.ownerProductsSide, "left")
        XCTAssertEqual(ownerView.unreadCount, 4)
        XCTAssertNotEqual(ownerView.counterpartyId, otherView.counterpartyId)

        let encodedViewer = HLDashboardViewController.lobbyRoomLayout(from: padded, viewerId: "a%26b")
        XCTAssertFalse(encodedViewer.viewerIsOther)
        XCTAssertEqual(encodedViewer.counterpartyId, " bike ")
        XCTAssertEqual(encodedViewer.unreadCount, 4)

        let newline: NSDictionary = [
            "owner_id": "owner",
            "other_id": " \n ",
            "owner_unread": NSNumber(value: -3),
            "other_unread": NSNumber(value: 10.9)
        ]
        let newlineOther = HLDashboardViewController.lobbyRoomLayout(from: newline, viewerId: " \n ")
        XCTAssertTrue(newlineOther.viewerIsOther)
        XCTAssertEqual(newlineOther.counterpartyId, "owner")
        XCTAssertEqual(newlineOther.otherProductsSide, "left")
        XCTAssertEqual(newlineOther.unreadCount, 10)
        let newlineMiss = HLDashboardViewController.lobbyRoomLayout(from: newline, viewerId: "\n")
        XCTAssertFalse(newlineMiss.viewerIsOther)
        XCTAssertEqual(newlineMiss.counterpartyId, " \n ")
        XCTAssertNotEqual(newlineMiss.counterpartyId, "\n")
        XCTAssertEqual(newlineMiss.ownerProductsSide, "left")
        XCTAssertNil(newlineMiss.unreadCount)

        let missingOther: NSDictionary = [
            "owner_id": "owner",
            "owner_unread": NSNumber(value: 2),
            "other_unread": NSNumber(value: 8)
        ]
        let emptyViewer = HLDashboardViewController.lobbyRoomLayout(from: missingOther, viewerId: "")
        XCTAssertFalse(emptyViewer.viewerIsOther)
        XCTAssertNil(emptyViewer.counterpartyId)
        XCTAssertEqual(emptyViewer.ownerProductsSide, "left")
        XCTAssertEqual(emptyViewer.otherProductsSide, "right")
        XCTAssertEqual(emptyViewer.unreadCount, 2)
        let chatContext = HLSwappViewController.peerChatContext(from: missingOther, viewerId: "")
        XCTAssertEqual(chatContext.peerId, "owner")
        XCTAssertEqual(chatContext.unread, 8)
        XCTAssertNotEqual(emptyViewer.unreadCount, chatContext.unread)
        XCTAssertFalse(TradeTurnPolicy.idsMatch("", nil))

        let blankOther: NSDictionary = [
            "owner_id": "owner",
            "other_id": "",
            "owner_unread": NSNumber(value: 2),
            "other_unread": NSNumber(value: 8)
        ]
        let blankMatch = HLDashboardViewController.lobbyRoomLayout(from: blankOther, viewerId: "")
        XCTAssertTrue(blankMatch.viewerIsOther)
        XCTAssertEqual(blankMatch.counterpartyId, "owner")
        XCTAssertEqual(blankMatch.otherProductsSide, "left")
        XCTAssertEqual(blankMatch.unreadCount, 8)
        XCTAssertTrue(TradeTurnPolicy.idsMatch("", ""))

        let spaceOther: NSDictionary = [
            "owner_id": "owner",
            "other_id": " ",
            "owner_unread": NSNumber(value: 1),
            "other_unread": NSNumber(value: 0)
        ]
        let spaceMatch = HLDashboardViewController.lobbyRoomLayout(from: spaceOther, viewerId: " ")
        XCTAssertTrue(spaceMatch.viewerIsOther)
        XCTAssertEqual(spaceMatch.counterpartyId, "owner")
        XCTAssertNil(spaceMatch.unreadCount)
        let spaceMiss = HLDashboardViewController.lobbyRoomLayout(from: spaceOther, viewerId: "")
        XCTAssertFalse(spaceMiss.viewerIsOther)
        XCTAssertEqual(spaceMiss.counterpartyId, " ")
        XCTAssertEqual(spaceMiss.unreadCount, 1)

        let nullOther: NSDictionary = [
            "owner_id": NSNull(),
            "other_id": NSNull(),
            "owner_unread": true,
            "other_unread": "4"
        ]
        let nullView = HLDashboardViewController.lobbyRoomLayout(from: nullOther, viewerId: nil)
        XCTAssertFalse(nullView.viewerIsOther)
        XCTAssertNil(nullView.counterpartyId)
        XCTAssertEqual(nullView.ownerProductsSide, "left")
        XCTAssertNil(nullView.unreadCount)
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, nil))
        let emptyOnNull = HLDashboardViewController.lobbyRoomLayout(from: nullOther, viewerId: "")
        XCTAssertFalse(emptyOnNull.viewerIsOther)
        XCTAssertNil(emptyOnNull.counterpartyId)
        XCTAssertNil(emptyOnNull.unreadCount)

        let numericOther: NSDictionary = [
            "owner_id": "owner",
            "other_id": NSNumber(value: 1),
            "owner_unread": NSNumber(value: 6),
            "other_unread": NSNumber(value: 7)
        ]
        let numericView = HLDashboardViewController.lobbyRoomLayout(from: numericOther, viewerId: "1")
        XCTAssertFalse(numericView.viewerIsOther)
        XCTAssertNil(numericView.counterpartyId)
        XCTAssertEqual(numericView.ownerProductsSide, "left")
        XCTAssertEqual(numericView.otherProductsSide, "right")
        XCTAssertEqual(numericView.unreadCount, 6)
        XCTAssertNotEqual(numericView.unreadCount, 7)

        let zeroUnread: NSDictionary = [
            "owner_id": "owner",
            "other_id": "peer",
            "owner_unread": NSNumber(value: 0),
            "other_unread": NSNumber(value: 1)
        ]
        XCTAssertNil(HLDashboardViewController.lobbyRoomLayout(from: zeroUnread, viewerId: "owner").unreadCount)
        XCTAssertEqual(HLDashboardViewController.lobbyRoomLayout(from: zeroUnread, viewerId: "peer").unreadCount, 1)

        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: " bike ",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// Product-modal video chrome. Only `calledFrom == 1` hides the buttons,
    /// so the other inventory column (`4`) still shows them. A URL whose
    /// character count is greater than 0 plays, including whitespace. The
    /// owner's empty URL is Record even when nobody requested a video. A
    /// peer's empty URL is Waiting or Request. Nil is not the owner.
    func testProductModalVideoProofChromeKeepsPlayRecordAndRequestDistinct() {
        let playImage = "video-player-icon-red"
        let requestedImage = "video-requested-red"
        let playTitle = NSLocalizedString(" Play video", comment: "")
        let available = NSLocalizedString("Video proof available", comment: "")
        let recordTitle = NSLocalizedString(" Record video proof", comment: "")
        let ownerWaiting = NSLocalizedString("User waiting for video proof", comment: "")
        let peerWaitingTitle = NSLocalizedString(" Waiting for video proof...", comment: "")
        let peerWaiting = NSLocalizedString("Video proof requested", comment: "")

        let hidden = HLProductModalViewController.videoProofChrome(
            calledFrom: 1,
            productOwnerId: "me",
            viewerId: "me",
            videoRequested: true,
            videoURL: "https://cdn.example/proof.mp4"
        )
        XCTAssertTrue(hidden.buttonsHidden)
        XCTAssertNil(hidden.statusImageName)
        XCTAssertEqual(hidden.statusText, "")
        XCTAssertNil(hidden.buttonImageName)
        XCTAssertNotEqual(hidden.buttonTag, 43909)
        let hiddenPeer = HLProductModalViewController.videoProofChrome(
            calledFrom: 1,
            productOwnerId: nil,
            viewerId: nil,
            videoRequested: false,
            videoURL: ""
        )
        XCTAssertTrue(hiddenPeer.buttonsHidden)

        for calledFrom in [0, 2, 3, 4, -1] {
            let visible = HLProductModalViewController.videoProofChrome(
                calledFrom: calledFrom,
                productOwnerId: "owner",
                viewerId: "peer",
                videoRequested: false,
                videoURL: ""
            )
            XCTAssertFalse(visible.buttonsHidden)
            XCTAssertEqual(visible.buttonTag, 1)
            XCTAssertEqual(visible.buttonTitle, " Request video proof")
        }

        let ownerPlay = HLProductModalViewController.videoProofChrome(
            calledFrom: 2,
            productOwnerId: "me",
            viewerId: "me",
            videoRequested: false,
            videoURL: "https://cdn.example/proof.mp4"
        )
        XCTAssertFalse(ownerPlay.buttonsHidden)
        XCTAssertEqual(ownerPlay.statusImageName, playImage)
        XCTAssertEqual(ownerPlay.buttonImageName, playImage)
        XCTAssertEqual(ownerPlay.statusText, available)
        XCTAssertEqual(ownerPlay.buttonTitle, playTitle)
        XCTAssertEqual(ownerPlay.buttonTag, 43909)
        let ownerPlayRequested = HLProductModalViewController.videoProofChrome(
            calledFrom: 3,
            productOwnerId: "me",
            viewerId: "me",
            videoRequested: true,
            videoURL: "https://cdn.example/proof.mp4"
        )
        XCTAssertEqual(ownerPlayRequested.buttonTag, 43909)

        let ownerRecord = HLProductModalViewController.videoProofChrome(
            calledFrom: 2,
            productOwnerId: "",
            viewerId: "",
            videoRequested: false,
            videoURL: ""
        )
        XCTAssertFalse(ownerRecord.buttonsHidden)
        XCTAssertEqual(ownerRecord.statusImageName, requestedImage)
        XCTAssertNil(ownerRecord.buttonImageName)
        XCTAssertEqual(ownerRecord.statusText, ownerWaiting)
        XCTAssertEqual(ownerRecord.buttonTitle, recordTitle)
        XCTAssertEqual(ownerRecord.buttonTag, 43904)
        XCTAssertNotEqual(ownerRecord.buttonTag, -43904)
        let ownerRecordEvenIfRequested = HLProductModalViewController.videoProofChrome(
            calledFrom: 2,
            productOwnerId: " ",
            viewerId: " ",
            videoRequested: true,
            videoURL: ""
        )
        XCTAssertEqual(ownerRecordEvenIfRequested.buttonTag, 43904)
        XCTAssertEqual(ownerRecordEvenIfRequested.buttonTitle, recordTitle)

        let spaceURL = " "
        let newlineURL = "\n"
        let paddedURL = " \n "
        let rawURL = "a&b"
        XCTAssertNil(CommonUtils.nonEmptyTrimmed(spaceURL))
        XCTAssertNil(CommonUtils.nonEmptyTrimmed(newlineURL))
        XCTAssertNil(CommonUtils.nonEmptyTrimmed(paddedURL))
        XCTAssertEqual(HulaProduct.videoURL(["t1": spaceURL], forTradeId: "t1"), spaceURL)
        for url in [spaceURL, newlineURL, paddedURL, rawURL, " bike ", "🎥"] {
            let play = HLProductModalViewController.videoProofChrome(
                calledFrom: 2,
                productOwnerId: "me",
                viewerId: "me",
                videoRequested: false,
                videoURL: url
            )
            XCTAssertEqual(play.buttonTag, 43909)
            XCTAssertEqual(play.statusImageName, playImage)
            XCTAssertEqual(play.buttonImageName, playImage)
            XCTAssertNotEqual(play.buttonTitle, recordTitle)
            XCTAssertFalse(play.buttonTitle.contains("%"))
        }
        let encodedURL = HLProductModalViewController.videoProofChrome(
            calledFrom: 4,
            productOwnerId: "owner",
            viewerId: "peer",
            videoRequested: false,
            videoURL: rawURL
        )
        XCTAssertEqual(encodedURL.buttonTag, 43909)
        XCTAssertEqual(encodedURL.statusImageName, playImage)
        XCTAssertFalse(encodedURL.buttonTitle.contains("%"))

        let peerPlay = HLProductModalViewController.videoProofChrome(
            calledFrom: 4,
            productOwnerId: "owner",
            viewerId: "peer",
            videoRequested: false,
            videoURL: "https://cdn.example/proof.mp4"
        )
        XCTAssertEqual(peerPlay.buttonTag, 43909)
        XCTAssertEqual(peerPlay.statusText, available)
        XCTAssertEqual(peerPlay.buttonTitle, playTitle)
        XCTAssertEqual(peerPlay.buttonImageName, playImage)

        let peerWaitingChrome = HLProductModalViewController.videoProofChrome(
            calledFrom: 3,
            productOwnerId: "owner",
            viewerId: "peer",
            videoRequested: true,
            videoURL: ""
        )
        XCTAssertEqual(peerWaitingChrome.statusImageName, requestedImage)
        XCTAssertNil(peerWaitingChrome.buttonImageName)
        XCTAssertEqual(peerWaitingChrome.statusText, peerWaiting)
        XCTAssertEqual(peerWaitingChrome.buttonTitle, peerWaitingTitle)
        XCTAssertEqual(peerWaitingChrome.buttonTag, -43904)
        XCTAssertNotEqual(peerWaitingChrome.buttonTag, 43904)
        XCTAssertNotEqual(peerWaitingChrome.buttonTag, 1)

        let peerRequest = HLProductModalViewController.videoProofChrome(
            calledFrom: 0,
            productOwnerId: nil,
            viewerId: nil,
            videoRequested: false,
            videoURL: ""
        )
        XCTAssertFalse(peerRequest.buttonsHidden)
        XCTAssertNil(peerRequest.statusImageName)
        XCTAssertNil(peerRequest.buttonImageName)
        XCTAssertEqual(peerRequest.statusText, "")
        XCTAssertEqual(peerRequest.buttonTitle, " Request video proof")
        XCTAssertEqual(peerRequest.buttonTag, 1)
        XCTAssertFalse(TradeViewerSidePolicy.isViewersProduct(productOwnerId: nil, viewerId: nil))

        let missingOwner = HLProductModalViewController.videoProofChrome(
            calledFrom: 4,
            productOwnerId: nil,
            viewerId: "",
            videoRequested: false,
            videoURL: ""
        )
        XCTAssertEqual(missingOwner.buttonTag, 1)
        XCTAssertNotEqual(missingOwner.buttonTag, 43904)
        let blankOwner = HLProductModalViewController.videoProofChrome(
            calledFrom: 4,
            productOwnerId: "",
            viewerId: "",
            videoRequested: true,
            videoURL: ""
        )
        XCTAssertEqual(blankOwner.buttonTag, 43904)

        let paddedOwner = HLProductModalViewController.videoProofChrome(
            calledFrom: 2,
            productOwnerId: " bike ",
            viewerId: "bike",
            videoRequested: false,
            videoURL: ""
        )
        XCTAssertEqual(paddedOwner.buttonTag, 1)
        XCTAssertEqual(paddedOwner.buttonTitle, " Request video proof")
        let exactPad = HLProductModalViewController.videoProofChrome(
            calledFrom: 2,
            productOwnerId: " bike ",
            viewerId: " bike ",
            videoRequested: false,
            videoURL: ""
        )
        XCTAssertEqual(exactPad.buttonTag, 43904)

        let ampersand = HLProductModalViewController.videoProofChrome(
            calledFrom: 3,
            productOwnerId: "a&b",
            viewerId: "a%26b",
            videoRequested: true,
            videoURL: ""
        )
        XCTAssertEqual(ampersand.buttonTag, -43904)
        XCTAssertNotEqual(ampersand.buttonTag, 43904)
        let exactAmp = HLProductModalViewController.videoProofChrome(
            calledFrom: 3,
            productOwnerId: "a&b",
            viewerId: "a&b",
            videoRequested: false,
            videoURL: " \n "
        )
        XCTAssertEqual(exactAmp.buttonTag, 43909)

        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: " bike ",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// Seller inventory on product detail. A status that is not a String leaves
    /// the row alone. Exact `"traded"` shows the badge and disables the row.
    /// Any other string stays tappable unless `_id` equals the product already
    /// on screen. Nil is not `""`. `" bike "` is not `bike`. `"a&b"` is not
    /// percent-encoded. Do not route the id through `identifiersMatch`.
    func testSellerInventoryRowChromeKeepsTradedAndCurrentProductDistinct() {
        func expectChrome(
            _ chrome: (showsTradedBadge: Bool, showsArrow: Bool, interactionEnabled: Bool)?,
            badge: Bool,
            arrow: Bool,
            enabled: Bool,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            XCTAssertEqual(chrome?.showsTradedBadge, badge as Bool?, file: file, line: line)
            XCTAssertEqual(chrome?.showsArrow, arrow as Bool?, file: file, line: line)
            XCTAssertEqual(chrome?.interactionEnabled, enabled as Bool?, file: file, line: line)
        }

        XCTAssertNil(HLProductDetailViewController.sellerInventoryRowChrome(
            status: nil,
            productId: "p1",
            currentProductId: "p1"
        ))
        XCTAssertNil(HLProductDetailViewController.sellerInventoryRowChrome(
            status: NSNull(),
            productId: "",
            currentProductId: ""
        ))
        XCTAssertNil(HLProductDetailViewController.sellerInventoryRowChrome(
            status: NSNumber(value: 1),
            productId: "1",
            currentProductId: "1"
        ))
        XCTAssertNil(HLProductDetailViewController.sellerInventoryRowChrome(
            status: true,
            productId: "p1",
            currentProductId: "p1"
        ))
        XCTAssertFalse(HulaProduct.isTraded(nil))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, nil))

        let traded = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "traded",
            productId: "p1",
            currentProductId: "p1"
        )
        expectChrome(traded, badge: true, arrow: false, enabled: false)
        XCTAssertTrue(HulaProduct.isTraded("traded"))
        let tradedOtherId = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "traded",
            productId: NSNumber(value: 1),
            currentProductId: nil
        )
        expectChrome(tradedOtherId, badge: true, arrow: false, enabled: false)
        let tradedBlank = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "traded",
            productId: "",
            currentProductId: ""
        )
        expectChrome(tradedBlank, badge: true, arrow: false, enabled: false)

        for status in ["Traded", " traded ", "traded ", " traded", "", " ", "\n", " \n ", "a&b", "xx_user"] {
            let open = HLProductDetailViewController.sellerInventoryRowChrome(
                status: status,
                productId: "other",
                currentProductId: "current"
            )
            expectChrome(open, badge: false, arrow: true, enabled: true)
            XCTAssertFalse(HulaProduct.isTraded(status))
            XCTAssertNotEqual(status, "traded")
        }

        let current = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "available",
            productId: "p1",
            currentProductId: "p1"
        )
        expectChrome(current, badge: false, arrow: false, enabled: false)
        let blankIds = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "",
            productId: "",
            currentProductId: ""
        )
        expectChrome(blankIds, badge: false, arrow: false, enabled: false)
        let spaces = HLProductDetailViewController.sellerInventoryRowChrome(
            status: " ",
            productId: " ",
            currentProductId: " "
        )
        expectChrome(spaces, badge: false, arrow: false, enabled: false)
        let newlines = HLProductDetailViewController.sellerInventoryRowChrome(
            status: " \n ",
            productId: " \n ",
            currentProductId: " \n "
        )
        expectChrome(newlines, badge: false, arrow: false, enabled: false)
        let newlineMiss = HLProductDetailViewController.sellerInventoryRowChrome(
            status: " \n ",
            productId: " \n ",
            currentProductId: "\n"
        )
        expectChrome(newlineMiss, badge: false, arrow: true, enabled: true)

        let padded = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "available",
            productId: " bike ",
            currentProductId: "bike"
        )
        expectChrome(padded, badge: false, arrow: true, enabled: true)
        XCTAssertNotEqual(" bike ", "bike")
        let exactPad = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "available",
            productId: " bike ",
            currentProductId: " bike "
        )
        expectChrome(exactPad, badge: false, arrow: false, enabled: false)

        let ampersand = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "available",
            productId: "a&b",
            currentProductId: "a%26b"
        )
        expectChrome(ampersand, badge: false, arrow: true, enabled: true)
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertNotEqual("a&b", FormFieldPolicy.encoded("a&b"))
        let exactAmp = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "used",
            productId: "a&b",
            currentProductId: "a&b"
        )
        expectChrome(exactAmp, badge: false, arrow: false, enabled: false)

        let caseMiss = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "available",
            productId: "P1",
            currentProductId: "p1"
        )
        expectChrome(caseMiss, badge: false, arrow: true, enabled: true)

        let numericId = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "available",
            productId: NSNumber(value: 1),
            currentProductId: "1"
        )
        expectChrome(numericId, badge: false, arrow: true, enabled: true)
        let nullId = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "available",
            productId: NSNull(),
            currentProductId: ""
        )
        expectChrome(nullId, badge: false, arrow: true, enabled: true)
        let missingId = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "available",
            productId: nil,
            currentProductId: nil
        )
        expectChrome(missingId, badge: false, arrow: true, enabled: true)
        let blankOnNil = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "",
            productId: "",
            currentProductId: nil
        )
        expectChrome(blankOnNil, badge: false, arrow: true, enabled: true)
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch("", nil))

        let emoji = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "available",
            productId: "🙂",
            currentProductId: "🙂"
        )
        expectChrome(emoji, badge: false, arrow: false, enabled: false)
        let emojiMiss = HLProductDetailViewController.sellerInventoryRowChrome(
            status: "available",
            productId: "🙂",
            currentProductId: "🙂 "
        )
        expectChrome(emojiMiss, badge: false, arrow: true, enabled: true)

        let tradedProduct = HulaProduct()
        tradedProduct.productStatus = "traded"
        XCTAssertFalse(HLProductDetailViewController.shouldOpenSellerProduct(tradedProduct))
        let paddedStatus = HulaProduct()
        paddedStatus.productStatus = " traded "
        XCTAssertTrue(HLProductDetailViewController.shouldOpenSellerProduct(paddedStatus))
        let unset = HulaProduct()
        unset.productStatus = nil
        XCTAssertTrue(HLProductDetailViewController.shouldOpenSellerProduct(unset))

        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: " bike ",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// Search distance chips keep a row when the limit is All (`0`) or the
    /// miles are strictly under the limit. Near You and search hide the
    /// viewer's own listing by comparing coalesced ids. Nil matches `""`.
    /// `" bike "` is not `bike`. `"a&b"` is not percent-encoded. Turn-id
    /// matching must not drive this: `idsMatch` says nil matches nobody, which
    /// would leave a blank listing on screen.
    func testSearchDistanceAndOwnListingExclusionKeepBlankIdsHidden() {
        func passes(miles: CGFloat, limit: CGFloat) -> Bool {
            return HLSearchResultViewController.passesDistanceFilter(miles: miles, limit: limit)
        }
        XCTAssertTrue(passes(miles: CGFloat(0), limit: CGFloat(0)))
        XCTAssertTrue(passes(miles: CGFloat(10000), limit: CGFloat(0)))
        let limits: [CGFloat] = [CGFloat(5), CGFloat(10), CGFloat(20), CGFloat(50)]
        for limit in limits {
            XCTAssertTrue(passes(miles: CGFloat(0), limit: limit))
            XCTAssertTrue(passes(miles: limit - CGFloat(0.1), limit: limit))
            XCTAssertFalse(passes(miles: limit, limit: limit))
            XCTAssertFalse(passes(miles: limit + CGFloat(0.1), limit: limit))
        }
        XCTAssertFalse(passes(miles: CGFloat(0), limit: CGFloat(-1)))
        XCTAssertTrue(passes(miles: CGFloat(-1), limit: CGFloat(5)))
        XCTAssertFalse(HLSearchResultViewController.conditionMatchesFilter(nil, filter: "new"))

        func expectIncluded(_ owner: String?, _ viewer: String?, included: Bool) {
            XCTAssertEqual(
                HLSearchResultViewController.includesOtherSeller(productOwnerId: owner, viewerId: viewer),
                included
            )
            XCTAssertEqual(
                HLHomeViewController.includesOtherSeller(productOwnerId: owner, viewerId: viewer),
                included
            )
            XCTAssertEqual(
                ProductListingPolicy.includesOtherSeller(productOwnerId: owner, viewerId: viewer),
                included
            )
        }

        expectIncluded(nil, nil, included: false)
        expectIncluded(nil, "", included: false)
        expectIncluded("", nil, included: false)
        expectIncluded("", "", included: false)
        expectIncluded(" ", " ", included: false)
        expectIncluded(" \n ", " \n ", included: false)
        expectIncluded(" bike ", " bike ", included: false)
        expectIncluded("a&b", "a&b", included: false)
        expectIncluded("🙂", "🙂", included: false)

        expectIncluded(" ", "", included: true)
        expectIncluded(" \n ", "\n", included: true)
        expectIncluded(" bike ", "bike", included: true)
        expectIncluded("a&b", "a%26b", included: true)
        expectIncluded("P1", "p1", included: true)
        expectIncluded("🙂", "🙂 ", included: true)
        expectIncluded("seller", "me", included: true)

        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, nil))
        XCTAssertTrue(TradeTurnPolicy.idsMatch("", ""))
        XCTAssertFalse(HLSearchResultViewController.includesOtherSeller(productOwnerId: "", viewerId: ""))
        XCTAssertFalse(HLHomeViewController.includesOtherSeller(productOwnerId: nil, viewerId: ""))
        XCTAssertEqual(ProductListingPolicy.ownerId(nil), "")
        XCTAssertEqual(ProductListingPolicy.ownerId(" bike "), " bike ")
        XCTAssertNotEqual(" bike ", "bike")
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertNotEqual("a&b", FormFieldPolicy.encoded("a&b"))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: " bike ",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// Notification taps open the trade room for exact `"trade"` and `"chat"`,
    /// and a seller profile for exact `"start"` only when `from_id` is a
    /// non-empty string. `""` stays closed. `" "` is still a sender id. Nil is
    /// not `""`. `" bike "` is not `bike`. `"a&b"` is not percent-encoded.
    /// Accept/Decline stay on every `"start"` row, including a blank sender.
    /// `idsMatch` must not drive this: empty strings match, which would open
    /// a profile for a blank sender.
    func testNotificationRowDestinationKeepsTradeChatAndStartProfilesDistinct() {
        func expectDestination(
            _ type: Any?,
            _ fromUserId: Any?,
            opensTradeRoom: Bool,
            sellerUserId: String?,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let destination = HLNotificationsViewController.rowDestination(
                type: type,
                fromUserId: fromUserId
            )
            XCTAssertEqual(destination.opensTradeRoom, opensTradeRoom, file: file, line: line)
            XCTAssertEqual(destination.sellerUserId, sellerUserId, file: file, line: line)
        }

        expectDestination(nil, "seller", opensTradeRoom: false, sellerUserId: nil)
        expectDestination(NSNull(), "seller", opensTradeRoom: false, sellerUserId: nil)
        expectDestination(NSNumber(value: 1), "seller", opensTradeRoom: false, sellerUserId: nil)
        expectDestination(true, "seller", opensTradeRoom: false, sellerUserId: nil)
        expectDestination("trade", nil, opensTradeRoom: true, sellerUserId: nil)
        expectDestination("chat", nil, opensTradeRoom: true, sellerUserId: nil)
        expectDestination("trade", NSNull(), opensTradeRoom: true, sellerUserId: nil)
        expectDestination("chat", "", opensTradeRoom: true, sellerUserId: nil)
        expectDestination("trade", "seller", opensTradeRoom: true, sellerUserId: nil)
        expectDestination("chat", " ", opensTradeRoom: true, sellerUserId: nil)
        expectDestination("chat", NSNumber(value: 1), opensTradeRoom: true, sellerUserId: nil)

        for missed in ["Trade", "CHAT", " trade", "trade ", " trade ", "chat ", " start", "start ", "Start", "", " ", "\n", " \n ", "a&b", "xx_user"] {
            expectDestination(missed, "seller", opensTradeRoom: false, sellerUserId: nil)
            XCTAssertNotEqual(missed, "trade")
            XCTAssertNotEqual(missed, "chat")
            XCTAssertFalse(NotificationRowPolicy.shouldShowStartActions(type: missed))
            XCTAssertFalse(HLNotificationsViewController.shouldShowStartActions(type: missed))
        }

        expectDestination("start", nil, opensTradeRoom: false, sellerUserId: nil)
        expectDestination("start", NSNull(), opensTradeRoom: false, sellerUserId: nil)
        expectDestination("start", NSNumber(value: 1), opensTradeRoom: false, sellerUserId: nil)
        expectDestination("start", true, opensTradeRoom: false, sellerUserId: nil)
        expectDestination("start", "", opensTradeRoom: false, sellerUserId: nil)
        XCTAssertTrue(NotificationRowPolicy.shouldShowStartActions(type: "start"))
        XCTAssertTrue(HLNotificationsViewController.shouldShowStartActions(type: "start"))
        XCTAssertFalse(NotificationRowPolicy.shouldShowStartActions(type: nil))
        XCTAssertFalse(HLNotificationsViewController.shouldShowStartActions(type: "trade"))
        XCTAssertFalse(HLNotificationsViewController.shouldShowStartActions(type: "chat"))
        XCTAssertTrue(TradeTurnPolicy.idsMatch("", ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertNil(HLNotificationsViewController.rowDestination(type: "start", fromUserId: "").sellerUserId)

        expectDestination("start", " ", opensTradeRoom: false, sellerUserId: " ")
        expectDestination("start", "\n", opensTradeRoom: false, sellerUserId: "\n")
        expectDestination("start", " \n ", opensTradeRoom: false, sellerUserId: " \n ")
        let base = "https://hula.trading/api/"
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: " "))
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: "\n"))
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: " \n "))
        XCTAssertEqual((" " as String).characters.count, 1)
        XCTAssertEqual(("" as String).characters.count, 0)

        expectDestination("start", " bike ", opensTradeRoom: false, sellerUserId: " bike ")
        XCTAssertNotEqual(" bike ", "bike")
        XCTAssertNotEqual(
            HLNotificationsViewController.rowDestination(type: "start", fromUserId: " bike ").sellerUserId,
            "bike"
        )
        XCTAssertEqual(
            HLDataManager.userProfileURL(apiBase: base, userId: " bike "),
            HLDataManager.userProfileURL(apiBase: base, userId: "bike")
        )
        XCTAssertEqual(
            HLDataManager.userProfileURL(apiBase: base, userId: "bike"),
            "https://hula.trading/api/users/bike"
        )

        expectDestination("start", "a&b", opensTradeRoom: false, sellerUserId: "a&b")
        XCTAssertNotEqual("a&b", "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertEqual(
            HLDataManager.userProfileURL(apiBase: base, userId: "a&b"),
            "https://hula.trading/api/users/a%26b"
        )
        XCTAssertNotEqual(
            HLNotificationsViewController.rowDestination(type: "start", fromUserId: "a&b").sellerUserId,
            "a%26b"
        )

        expectDestination("start", "P1", opensTradeRoom: false, sellerUserId: "P1")
        XCTAssertNotEqual("P1", "p1")
        expectDestination("start", "🙂", opensTradeRoom: false, sellerUserId: "🙂")
        XCTAssertEqual(("🙂" as String).characters.count, 1)
        expectDestination("start", "seller", opensTradeRoom: false, sellerUserId: "seller")

        XCTAssertFalse(HLSearchResultViewController.passesDistanceFilter(miles: CGFloat(5), limit: CGFloat(5)))
        XCTAssertTrue(HLSearchResultViewController.passesDistanceFilter(miles: CGFloat(0), limit: CGFloat(0)))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: " bike ",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// Barter inventory cells show the play icon when this trade's video URL
    /// has any characters, the requested icon only when that URL is empty and
    /// proof was requested, and no image otherwise. Exact `"deleted"` then
    /// replaces that image. `" "` is still a URL. `" bike "` is not `bike`.
    /// `"a&b"` is not percent-encoded. Trade-id lookup still trims; the URL
    /// value does not. The modal's `videoProofChrome` stays a different
    /// decision, including Record for the owner's empty URL.
    func testBarterInventoryStatusImageKeepsPlayRequestedAndDeletedDistinct() {
        func expectImage(
            _ videoRequested: Bool,
            _ videoURL: String,
            _ productStatus: String?,
            _ expected: String?,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            XCTAssertEqual(
                HLBarterScreenViewController.inventoryStatusImageName(
                    videoRequested: videoRequested,
                    videoURL: videoURL,
                    productStatus: productStatus
                ),
                expected,
                file: file,
                line: line
            )
        }

        expectImage(false, "", nil, nil)
        expectImage(false, "", "", nil)
        expectImage(false, "", " ", nil)
        expectImage(false, "", "\n", nil)
        expectImage(false, "", " \n ", nil)
        expectImage(false, "", "traded", nil)
        expectImage(false, "", "Deleted", nil)
        expectImage(false, "", "DELETED", nil)
        expectImage(false, "", " deleted", nil)
        expectImage(false, "", "deleted ", nil)
        expectImage(false, "", " deleted ", nil)
        expectImage(true, "", nil, "video-requested-red")
        expectImage(true, "", "", "video-requested-red")
        expectImage(true, "", "traded", "video-requested-red")
        expectImage(true, "", " deleted", "video-requested-red")
        expectImage(true, "", "deleted ", "video-requested-red")
        expectImage(true, "", "Deleted", "video-requested-red")

        expectImage(false, " ", nil, "video-player-icon-red")
        expectImage(false, "\n", nil, "video-player-icon-red")
        expectImage(false, " \n ", nil, "video-player-icon-red")
        expectImage(true, " ", nil, "video-player-icon-red")
        expectImage(true, "\n", "", "video-player-icon-red")
        expectImage(false, " bike ", nil, "video-player-icon-red")
        expectImage(false, "bike", nil, "video-player-icon-red")
        XCTAssertNotEqual(" bike ", "bike")
        expectImage(false, "a&b", nil, "video-player-icon-red")
        expectImage(false, "a%26b", nil, "video-player-icon-red")
        XCTAssertNotEqual("a&b", "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        expectImage(false, "P1", nil, "video-player-icon-red")
        XCTAssertNotEqual("P1", "p1")
        expectImage(false, "🙂", nil, "video-player-icon-red")
        XCTAssertEqual(("🙂" as String).characters.count, 1)
        XCTAssertEqual((" " as String).characters.count, 1)
        XCTAssertEqual(("" as String).characters.count, 0)
        XCTAssertEqual((" \n " as String).characters.count, 3)

        expectImage(false, "", "deleted", "icon-product-removed")
        expectImage(true, "", "deleted", "icon-product-removed")
        expectImage(false, "https://cdn.example/proof.mp4", "deleted", "icon-product-removed")
        expectImage(true, " ", "deleted", "icon-product-removed")
        expectImage(false, " bike ", "deleted", "icon-product-removed")
        expectImage(false, "a&b", "deleted", "icon-product-removed")
        expectImage(false, "🙂", "deleted", "icon-product-removed")
        expectImage(false, " bike ", " deleted ", "video-player-icon-red")
        expectImage(true, "", " \n ", "video-requested-red")

        XCTAssertTrue(HulaProduct.isDeleted("deleted"))
        XCTAssertTrue(ProductIdentityPolicy.isDeleted("deleted"))
        XCTAssertFalse(HulaProduct.isDeleted(nil))
        XCTAssertFalse(HulaProduct.isDeleted(""))
        XCTAssertFalse(HulaProduct.isDeleted(" "))
        XCTAssertFalse(HulaProduct.isDeleted("\n"))
        XCTAssertFalse(HulaProduct.isDeleted(" \n "))
        XCTAssertFalse(HulaProduct.isDeleted(" deleted"))
        XCTAssertFalse(HulaProduct.isDeleted("deleted "))
        XCTAssertFalse(HulaProduct.isDeleted(" deleted "))
        XCTAssertFalse(HulaProduct.isDeleted("Deleted"))
        XCTAssertFalse(HulaProduct.isDeleted("traded"))
        XCTAssertTrue(HulaProduct.isTraded("traded"))
        XCTAssertFalse(HulaProduct.isTraded("deleted"))
        XCTAssertFalse(ProductIdentityPolicy.identifiersMatch(" deleted ", "deleted"))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertFalse(HulaProduct.isDeleted(nil))

        XCTAssertEqual(HulaProduct.videoURL(["t": " "], forTradeId: "t"), " ")
        XCTAssertEqual(HulaProduct.videoURL(["t": "\n"], forTradeId: "t"), "\n")
        XCTAssertEqual(HulaProduct.videoURL(["t": " \n "], forTradeId: "t"), " \n ")
        XCTAssertEqual(HulaProduct.videoURL(["t": " bike "], forTradeId: "t"), " bike ")
        XCTAssertEqual(HulaProduct.videoURL(["t": "a&b"], forTradeId: "t"), "a&b")
        XCTAssertNotEqual(HulaProduct.videoURL(["t": "a&b"], forTradeId: "t"), "a%26b")
        XCTAssertEqual(HulaProduct.videoURL(["t": "🙂"], forTradeId: "t"), "🙂")
        XCTAssertEqual(HulaProduct.videoURL(["a&b": "clip"], forTradeId: "a&b"), "clip")
        XCTAssertEqual(HulaProduct.videoURL(["P1": "clip"], forTradeId: "P1"), "clip")
        XCTAssertEqual(HulaProduct.videoURL(["P1": "clip"], forTradeId: "p1"), "")
        XCTAssertEqual(HulaProduct.videoURL(["bike": "clip"], forTradeId: " bike "), "clip")
        XCTAssertEqual(HulaProduct.videoURL([" bike ": "clip"], forTradeId: " bike "), "")
        XCTAssertEqual(HulaProduct.videoURL([" bike ": "clip"], forTradeId: "bike"), "")
        XCTAssertTrue(HulaProduct.isVideoRequested(["bike": true], forTradeId: " bike "))
        XCTAssertFalse(HulaProduct.isVideoRequested([" bike ": true], forTradeId: "bike"))
        XCTAssertEqual(HulaProduct.videoURL([" ": "clip"], forTradeId: " "), "")
        XCTAssertEqual(HulaProduct.videoURL(["": "clip"], forTradeId: ""), "")
        XCTAssertEqual(HulaProduct.videoURL(["\n": "clip"], forTradeId: "\n"), "")
        XCTAssertEqual(HulaProduct.videoURL([" \n ": "clip"], forTradeId: " \n "), "")
        XCTAssertFalse(HulaProduct.isVideoRequested([" ": true], forTradeId: " "))
        XCTAssertFalse(HulaProduct.isVideoRequested(["": true], forTradeId: ""))
        XCTAssertEqual(HulaProduct.videoURL(nil, forTradeId: "t"), "")
        XCTAssertFalse(HulaProduct.isVideoRequested(nil, forTradeId: "t"))
        XCTAssertEqual(HulaProduct.videoURL(["t": "clip"], forTradeId: nil), "")
        XCTAssertFalse(HulaProduct.isVideoRequested(["t": true], forTradeId: nil))
        XCTAssertFalse(HulaProduct.isVideoRequested(["t": false], forTradeId: "t"))
        XCTAssertFalse(HulaProduct.isVideoRequested([:], forTradeId: "t"))

        let spacedURL = HulaProduct.videoURL(["t": " "], forTradeId: "t")
        expectImage(false, spacedURL, nil, "video-player-icon-red")
        let missedBike = HulaProduct.videoURL([" bike ": "clip"], forTradeId: "bike")
        let missedRequest = HulaProduct.isVideoRequested([" bike ": true], forTradeId: "bike")
        expectImage(missedRequest, missedBike, "available", nil)
        let trimmedHit = HulaProduct.videoURL(["bike": "clip"], forTradeId: " bike ")
        expectImage(false, trimmedHit, nil, "video-player-icon-red")
        XCTAssertNotEqual(trimmedHit, " bike ")

        let hiddenInventoryColumn = HLProductModalViewController.videoProofChrome(
            calledFrom: 1,
            productOwnerId: "owner",
            viewerId: "owner",
            videoRequested: true,
            videoURL: "clip"
        )
        XCTAssertTrue(hiddenInventoryColumn.buttonsHidden)
        XCTAssertNil(hiddenInventoryColumn.statusImageName)
        expectImage(true, "clip", nil, "video-player-icon-red")

        let ownerRecord = HLProductModalViewController.videoProofChrome(
            calledFrom: 4,
            productOwnerId: "owner",
            viewerId: "owner",
            videoRequested: false,
            videoURL: ""
        )
        XCTAssertFalse(ownerRecord.buttonsHidden)
        XCTAssertEqual(ownerRecord.statusImageName, "video-requested-red")
        XCTAssertEqual(ownerRecord.buttonTag, 43904)
        expectImage(false, "", nil, nil)

        let peerColumn = HLProductModalViewController.videoProofChrome(
            calledFrom: 4,
            productOwnerId: "peer",
            viewerId: "me",
            videoRequested: false,
            videoURL: ""
        )
        XCTAssertFalse(peerColumn.buttonsHidden)
        XCTAssertEqual(peerColumn.buttonTag, 1)
        XCTAssertNil(peerColumn.statusImageName)
        expectImage(false, "", "available", nil)

        XCTAssertNil(HLNotificationsViewController.rowDestination(type: "start", fromUserId: "").sellerUserId)
        XCTAssertFalse(HLSearchResultViewController.passesDistanceFilter(miles: CGFloat(5), limit: CGFloat(5)))
        XCTAssertTrue(HLSearchResultViewController.passesDistanceFilter(miles: CGFloat(0), limit: CGFloat(0)))
        XCTAssertFalse(HLSearchResultViewController.includesOtherSeller(productOwnerId: "", viewerId: ""))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: " bike ",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// Past-trade headlines use exact status strings. `"closed"` is canceled
    /// and keeps the date. `"review"` is the close-the-deal title and replaces
    /// the date. `"ended"` stays "Exchange completed". `" closed "` is not
    /// `"closed"`. `"Closed"` is not `"closed"`. `"preview"` is not `"review"`.
    /// Nil is not force-unwrapped and is not `""`. Acceptance checkmarks stay
    /// on `pastTradeClosedMarks` and do not read this status.
    func testPastTradeHeadlineKeepsCanceledReviewAndCompletedDistinct() {
        let completedTitle = NSLocalizedString("Exchange completed", comment: "")
        let canceledTitle = NSLocalizedString("Trade canceled", comment: "")
        let reviewTitle = NSLocalizedString("Close the deal", comment: "")
        let reviewDate = NSLocalizedString("We recommend confirming this trade only after exchanging stuff", comment: "")

        func expectHeadline(
            _ status: String?,
            title: String,
            dateReplacement: String?,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let headline = HLPastTradeViewController.headline(status: status)
            XCTAssertEqual(headline.title, title, file: file, line: line)
            XCTAssertEqual(headline.dateReplacement, dateReplacement, file: file, line: line)
        }

        XCTAssertEqual(HulaConstants.cancel_status, "closed")
        XCTAssertEqual(HulaConstants.review_status, "review")
        XCTAssertEqual(HulaConstants.end_status, "ended")
        XCTAssertEqual(HulaConstants.pending_status, "pending")
        XCTAssertEqual(HulaConstants.sent_status, "offer_sent")

        expectHeadline("closed", title: canceledTitle, dateReplacement: nil)
        expectHeadline(HulaConstants.cancel_status, title: canceledTitle, dateReplacement: nil)
        expectHeadline("review", title: reviewTitle, dateReplacement: reviewDate)
        expectHeadline(HulaConstants.review_status, title: reviewTitle, dateReplacement: reviewDate)
        XCTAssertNotEqual(canceledTitle, reviewTitle)
        XCTAssertNotEqual(reviewTitle, completedTitle)
        XCTAssertNotEqual(reviewDate, reviewTitle)

        let others: [String?] = [
            "ended", "pending", "offer_sent",
            "Closed", "CLOSED", " closed", "closed ", " closed ", "closed.", "unclosed",
            "Review", "REVIEW", " review", "review ", " review ", "preview", "reviewing",
            "", " ", "\n", " \n ",
            "a&b", "a%26b", "P1", "p1", " bike ", "🙂",
            nil
        ]
        for other in others {
            expectHeadline(other, title: completedTitle, dateReplacement: nil)
        }
        XCTAssertNotEqual(" closed ", "closed")
        XCTAssertNotEqual("Closed", "closed")
        XCTAssertNotEqual("CLOSED", "closed")
        XCTAssertNotEqual("preview", "review")
        XCTAssertNotEqual("reviewing", "review")
        XCTAssertNotEqual("a&b", "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertEqual(("closed" as String).characters.count, 6)
        XCTAssertEqual((" closed" as String).characters.count, 7)
        XCTAssertEqual((" closed " as String).characters.count, 8)
        XCTAssertEqual(("review" as String).characters.count, 6)
        XCTAssertEqual((" review" as String).characters.count, 7)
        XCTAssertEqual(("🙂" as String).characters.count, 1)
        XCTAssertEqual(("" as String).characters.count, 0)
        XCTAssertEqual((" " as String).characters.count, 1)

        let fresh = HulaTrade()
        XCTAssertEqual(fresh.status, "pending")
        expectHeadline(fresh.status, title: completedTitle, dateReplacement: nil)

        let missing = HulaTrade()
        missing.loadFrom(dict: NSDictionary())
        XCTAssertEqual(missing.status, "pending")
        expectHeadline(missing.status, title: completedTitle, dateReplacement: nil)

        let nullStatus = HulaTrade()
        nullStatus.loadFrom(dict: ["status": NSNull()] as NSDictionary)
        XCTAssertEqual(nullStatus.status, "pending")
        expectHeadline(nullStatus.status, title: completedTitle, dateReplacement: nil)

        let numeric = HulaTrade()
        numeric.loadFrom(dict: ["status": NSNumber(value: 1)] as NSDictionary)
        XCTAssertEqual(numeric.status, "pending")
        expectHeadline(numeric.status, title: completedTitle, dateReplacement: nil)

        let boolStatus = HulaTrade()
        boolStatus.loadFrom(dict: ["status": true] as NSDictionary)
        XCTAssertEqual(boolStatus.status, "pending")
        expectHeadline(boolStatus.status, title: completedTitle, dateReplacement: nil)

        let keptClosed = HulaTrade()
        keptClosed.status = "closed"
        keptClosed.loadFrom(dict: ["status": NSNumber(value: 1)] as NSDictionary)
        XCTAssertEqual(keptClosed.status, "closed")
        expectHeadline(keptClosed.status, title: canceledTitle, dateReplacement: nil)

        let padded = HulaTrade()
        padded.loadFrom(dict: ["status": " closed "] as NSDictionary)
        XCTAssertEqual(padded.status, " closed ")
        expectHeadline(padded.status, title: completedTitle, dateReplacement: nil)

        let ampersand = HulaTrade()
        ampersand.loadFrom(dict: ["status": "a&b"] as NSDictionary)
        XCTAssertEqual(ampersand.status, "a&b")
        XCTAssertNotEqual(ampersand.status, FormFieldPolicy.encoded("a&b"))
        expectHeadline(ampersand.status, title: completedTitle, dateReplacement: nil)

        let reviewTrade = HulaTrade()
        reviewTrade.loadFrom(dict: ["status": "review"] as NSDictionary)
        XCTAssertEqual(reviewTrade.status, "review")
        expectHeadline(reviewTrade.status, title: reviewTitle, dateReplacement: reviewDate)

        let endedTrade = HulaTrade()
        endedTrade.loadFrom(dict: ["status": "ended"] as NSDictionary)
        XCTAssertEqual(endedTrade.status, "ended")
        expectHeadline(endedTrade.status, title: completedTitle, dateReplacement: nil)

        let nilStatus = HulaTrade()
        nilStatus.status = nil
        XCTAssertNil(nilStatus.status)
        expectHeadline(nilStatus.status, title: completedTitle, dateReplacement: nil)

        let nilViewerMarks = TradeViewerSidePolicy.pastTradeClosedMarks(
            ownerId: nil,
            viewerId: nil,
            ownerAccepted: true,
            otherAccepted: false
        )
        XCTAssertFalse(nilViewerMarks.showMine)
        XCTAssertTrue(nilViewerMarks.showOther)
        let ownerMarks = TradeViewerSidePolicy.pastTradeClosedMarks(
            ownerId: "me",
            viewerId: "me",
            ownerAccepted: false,
            otherAccepted: true
        )
        XCTAssertFalse(ownerMarks.showMine)
        XCTAssertTrue(ownerMarks.showOther)
        expectHeadline("closed", title: canceledTitle, dateReplacement: nil)
        expectHeadline(nil, title: completedTitle, dateReplacement: nil)

        XCTAssertEqual(
            HLBarterScreenViewController.inventoryStatusImageName(
                videoRequested: false,
                videoURL: " ",
                productStatus: nil
            ),
            "video-player-icon-red"
        )
        XCTAssertNil(HLNotificationsViewController.rowDestination(type: "start", fromUserId: "").sellerUserId)
        XCTAssertFalse(HLSearchResultViewController.passesDistanceFilter(miles: CGFloat(5), limit: CGFloat(5)))
        XCTAssertTrue(HLSearchResultViewController.passesDistanceFilter(miles: CGFloat(0), limit: CGFloat(0)))
        XCTAssertFalse(HLSearchResultViewController.includesOtherSeller(productOwnerId: "", viewerId: ""))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: " bike ",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// Lobby rooms become `"past"` only for exact `"ended"` or `"closed"`.
    /// `"review"` stays `"current"` so the turn badge can still show
    /// in-review. `" closed "` is not `"closed"`. `"Closed"` is not
    /// `"closed"`. `"ended "` is not `"ended"`. A missing, `NSNull`, numeric,
    /// or bool status, or a non-string `_id`, never reaches that compare.
    /// The original status is what `headline` and `lobbyBadge` still read.
    func testLobbyListBucketKeepsEndedAndClosedPastWithoutFoldingReview() {
        func room(_ fields: [String: Any]) -> NSDictionary {
            return NSDictionary(dictionary: fields)
        }

        func expectBucket(
            _ fields: [String: Any],
            listStatus: String,
            tradeStatus: String,
            tradeId: String,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let bucket = HLDashboardViewController.lobbyListBucket(from: room(fields))
            XCTAssertEqual(bucket?.listStatus, listStatus, file: file, line: line)
            XCTAssertEqual(bucket?.tradeStatus, tradeStatus, file: file, line: line)
            XCTAssertEqual(bucket?.tradeId, tradeId, file: file, line: line)
        }

        func expectUnavailable(
            _ fields: [String: Any],
            file: StaticString = #file,
            line: UInt = #line
        ) {
            XCTAssertNil(
                HLDashboardViewController.lobbyListBucket(from: room(fields)),
                file: file,
                line: line
            )
        }

        XCTAssertEqual(HulaConstants.end_status, "ended")
        XCTAssertEqual(HulaConstants.cancel_status, "closed")
        XCTAssertEqual(HulaConstants.review_status, "review")
        XCTAssertEqual(HulaConstants.pending_status, "pending")
        XCTAssertEqual(HulaConstants.sent_status, "offer_sent")

        expectBucket(
            ["status": "ended", "_id": "t-ended"],
            listStatus: "past",
            tradeStatus: "ended",
            tradeId: "t-ended"
        )
        expectBucket(
            ["status": HulaConstants.end_status, "_id": "t-end-const"],
            listStatus: "past",
            tradeStatus: "ended",
            tradeId: "t-end-const"
        )
        expectBucket(
            ["status": "closed", "_id": "t-closed"],
            listStatus: "past",
            tradeStatus: "closed",
            tradeId: "t-closed"
        )
        expectBucket(
            ["status": HulaConstants.cancel_status, "_id": "t-cancel-const"],
            listStatus: "past",
            tradeStatus: "closed",
            tradeId: "t-cancel-const"
        )
        expectBucket(
            ["status": "ended", "_id": ""],
            listStatus: "past",
            tradeStatus: "ended",
            tradeId: ""
        )
        expectBucket(
            ["status": "closed", "_id": " "],
            listStatus: "past",
            tradeStatus: "closed",
            tradeId: " "
        )
        expectBucket(
            ["status": "ended", "_id": "\n"],
            listStatus: "past",
            tradeStatus: "ended",
            tradeId: "\n"
        )
        expectBucket(
            ["status": "closed", "_id": " \n "],
            listStatus: "past",
            tradeStatus: "closed",
            tradeId: " \n "
        )
        expectBucket(
            ["status": "ended", "_id": " bike "],
            listStatus: "past",
            tradeStatus: "ended",
            tradeId: " bike "
        )
        XCTAssertNotEqual(" bike ", "bike")
        expectBucket(
            ["status": "closed", "_id": "a&b"],
            listStatus: "past",
            tradeStatus: "closed",
            tradeId: "a&b"
        )
        XCTAssertNotEqual("a&b", "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        expectBucket(
            ["status": "ended", "_id": "P1"],
            listStatus: "past",
            tradeStatus: "ended",
            tradeId: "P1"
        )
        XCTAssertNotEqual("P1", "p1")
        expectBucket(
            ["status": "closed", "_id": "🙂"],
            listStatus: "past",
            tradeStatus: "closed",
            tradeId: "🙂"
        )
        expectBucket(
            ["status": "ended", "_id": "1"],
            listStatus: "past",
            tradeStatus: "ended",
            tradeId: "1"
        )

        let currentStatuses = [
            "review", "pending", "offer_sent",
            "Closed", "CLOSED", " closed", "closed ", " closed ", "closed.", "unclosed",
            "ENDED", "Ended", " ended", "ended ", " ended ", "end", "ending",
            "Review", "REVIEW", " review", "review ", " review ", "preview", "reviewing",
            "", " ", "\n", " \n ",
            "a&b", "a%26b", "P1", "p1", " bike ", "🙂", "1"
        ]
        for status in currentStatuses {
            expectBucket(
                ["status": status, "_id": "room"],
                listStatus: "current",
                tradeStatus: status,
                tradeId: "room"
            )
        }
        XCTAssertNotEqual(" closed ", "closed")
        XCTAssertNotEqual("Closed", "closed")
        XCTAssertNotEqual("CLOSED", "closed")
        XCTAssertNotEqual("ended ", "ended")
        XCTAssertNotEqual(" ended", "ended")
        XCTAssertNotEqual("ENDED", "ended")
        XCTAssertNotEqual("preview", "review")
        XCTAssertNotEqual("reviewing", "review")
        XCTAssertNotEqual("a&b", "a%26b")
        XCTAssertEqual(("ended" as String).characters.count, 5)
        XCTAssertEqual((" ended" as String).characters.count, 6)
        XCTAssertEqual((" ended " as String).characters.count, 7)
        XCTAssertEqual(("closed" as String).characters.count, 6)
        XCTAssertEqual((" closed " as String).characters.count, 8)
        XCTAssertEqual(("review" as String).characters.count, 6)
        XCTAssertEqual(("🙂" as String).characters.count, 1)
        XCTAssertEqual(("" as String).characters.count, 0)
        XCTAssertEqual((" " as String).characters.count, 1)
        XCTAssertEqual((" \n " as String).characters.count, 3)

        expectBucket(
            ["status": " ", "_id": " "],
            listStatus: "current",
            tradeStatus: " ",
            tradeId: " "
        )
        expectBucket(
            ["status": "", "_id": ""],
            listStatus: "current",
            tradeStatus: "",
            tradeId: ""
        )
        expectBucket(
            ["status": " \n ", "_id": " \n "],
            listStatus: "current",
            tradeStatus: " \n ",
            tradeId: " \n "
        )
        expectBucket(
            ["status": "a&b", "_id": "a&b"],
            listStatus: "current",
            tradeStatus: "a&b",
            tradeId: "a&b"
        )
        expectBucket(
            ["status": " bike ", "_id": " bike "],
            listStatus: "current",
            tradeStatus: " bike ",
            tradeId: " bike "
        )
        XCTAssertFalse(ProductIdentityPolicy.identifiersMatch(" closed ", "closed"))
        XCTAssertFalse(ProductIdentityPolicy.identifiersMatch("ended ", "ended"))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertTrue(TradeTurnPolicy.idsMatch("", ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))

        expectUnavailable([:])
        expectUnavailable(["_id": "only-id"])
        expectUnavailable(["status": "ended"])
        expectUnavailable(["status": "closed"])
        expectUnavailable(["status": "review", "_id": NSNull()])
        expectUnavailable(["status": NSNull(), "_id": "t"])
        expectUnavailable(["status": NSNull(), "_id": NSNull()])
        expectUnavailable(["status": NSNumber(value: 1), "_id": "t"])
        expectUnavailable(["status": NSNumber(value: 0), "_id": "ended"])
        expectUnavailable(["status": "ended", "_id": NSNumber(value: 1)])
        expectUnavailable(["status": "closed", "_id": NSNumber(value: 1)])
        expectUnavailable(["status": true, "_id": "t"])
        expectUnavailable(["status": false, "_id": "t"])
        expectUnavailable(["status": "ended", "_id": true])
        expectUnavailable(["status": "review", "_id": false])
        expectUnavailable(["status": "1", "_id": NSNumber(value: 1)])
        expectBucket(
            ["status": "1", "_id": "1"],
            listStatus: "current",
            tradeStatus: "1",
            tradeId: "1"
        )

        let unavailableLayout = HLDashboardViewController.lobbyRoomLayout(
            from: room(["status": NSNull(), "_id": "t", "other_id": "peer", "owner_id": "me"]),
            viewerId: "me"
        )
        XCTAssertNil(HLDashboardViewController.lobbyListBucket(from: room(["status": NSNull(), "_id": "t", "other_id": "peer"])))
        XCTAssertEqual(unavailableLayout.counterpartyId, "peer")
        XCTAssertFalse(unavailableLayout.viewerIsOther)
        XCTAssertEqual(unavailableLayout.ownerProductsSide, "left")

        let ended = HLDashboardViewController.lobbyListBucket(from: room(["status": "ended", "_id": "t", "turn_user_id": "peer"]))
        XCTAssertEqual(ended?.listStatus, "past")
        XCTAssertEqual(ended?.tradeStatus, "ended")
        XCTAssertNil(TradeTurnPolicy.lobbyBadge(
            listStatus: ended?.listStatus,
            tradeStatus: ended?.tradeStatus,
            turnValue: "peer",
            viewerId: "me"
        ))
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: "current",
                tradeStatus: "ended",
                turnValue: "peer",
                viewerId: "me"
            ),
            TradeTurnPolicy.badgeOtherTurn
        )
        let endedHeadline = HLPastTradeViewController.headline(status: ended?.tradeStatus)
        XCTAssertEqual(endedHeadline.title, NSLocalizedString("Exchange completed", comment: ""))
        XCTAssertNil(endedHeadline.dateReplacement)

        let closed = HLDashboardViewController.lobbyListBucket(from: room(["status": "closed", "_id": "t"]))
        XCTAssertEqual(closed?.listStatus, "past")
        XCTAssertNil(TradeTurnPolicy.lobbyBadge(
            listStatus: closed?.listStatus,
            tradeStatus: closed?.tradeStatus,
            turnValue: "me",
            viewerId: "me"
        ))
        let closedHeadline = HLPastTradeViewController.headline(status: "closed")
        XCTAssertEqual(closedHeadline.title, NSLocalizedString("Trade canceled", comment: ""))
        XCTAssertNil(closedHeadline.dateReplacement)

        let review = HLDashboardViewController.lobbyListBucket(from: room(["status": "review", "_id": "t"]))
        XCTAssertEqual(review?.listStatus, "current")
        XCTAssertEqual(review?.tradeStatus, "review")
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: review?.listStatus,
                tradeStatus: review?.tradeStatus,
                turnValue: "peer",
                viewerId: "me"
            ),
            TradeTurnPolicy.badgeInReview
        )
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: review?.listStatus,
                tradeStatus: review?.tradeStatus,
                turnValue: NSNull(),
                viewerId: "me"
            ),
            TradeTurnPolicy.badgeMyTurn
        )
        let reviewHeadline = HLPastTradeViewController.headline(status: review?.tradeStatus)
        XCTAssertEqual(reviewHeadline.title, NSLocalizedString("Close the deal", comment: ""))
        XCTAssertEqual(
            reviewHeadline.dateReplacement,
            NSLocalizedString("We recommend confirming this trade only after exchanging stuff", comment: "")
        )

        let padded = HLDashboardViewController.lobbyListBucket(from: room(["status": " closed ", "_id": "a&b"]))
        XCTAssertEqual(padded?.listStatus, "current")
        XCTAssertEqual(padded?.tradeStatus, " closed ")
        XCTAssertEqual(padded?.tradeId, "a&b")
        XCTAssertNotEqual(padded?.tradeId, "a%26b")
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: padded?.listStatus,
                tradeStatus: padded?.tradeStatus,
                turnValue: "a&b",
                viewerId: "a&b"
            ),
            TradeTurnPolicy.badgeMyTurn
        )

        XCTAssertEqual(
            HLBarterScreenViewController.inventoryStatusImageName(
                videoRequested: false,
                videoURL: " ",
                productStatus: nil
            ),
            "video-player-icon-red"
        )
        XCTAssertNil(HLNotificationsViewController.rowDestination(type: "start", fromUserId: "").sellerUserId)
        XCTAssertFalse(HLSearchResultViewController.passesDistanceFilter(miles: CGFloat(5), limit: CGFloat(5)))
        XCTAssertTrue(HLSearchResultViewController.passesDistanceFilter(miles: CGFloat(0), limit: CGFloat(0)))
        XCTAssertFalse(HLSearchResultViewController.includesOtherSeller(productOwnerId: "", viewerId: ""))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: " bike ",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// A lobby tap opens the barter room only when the mode is exactly
    /// `"current"` and the status is a string other than exact `"review"`.
    /// Exact `"review"` opens past trade and assigns `currTrade`. Any other
    /// mode opens past trade, including `"ended"` and `"closed"`, which the
    /// list bucket already marks `"past"`. A non-string status opens nothing.
    /// The tap does not read `_id`. Do not trim. Do not case-fold.
    func testLobbyTapDestinationOpensBarterOnlyForCurrentModeOutsideReview() {
        func room(_ fields: [String: Any]) -> NSDictionary {
            return NSDictionary(dictionary: fields)
        }

        func expectNoRoom(
            _ tradeMode: String,
            _ status: Any?,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            XCTAssertNil(
                HLDashboardViewController.lobbyTapDestination(tradeMode: tradeMode, status: status),
                file: file,
                line: line
            )
        }

        func expectTap(
            _ tradeMode: String,
            _ status: Any?,
            opensBarterRoom: Bool,
            storyboardId: String,
            assignsCurrentTrade: Bool,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let destination = HLDashboardViewController.lobbyTapDestination(
                tradeMode: tradeMode,
                status: status
            )
            XCTAssertEqual(destination?.opensBarterRoom, opensBarterRoom, file: file, line: line)
            XCTAssertEqual(destination?.storyboardId, storyboardId, file: file, line: line)
            XCTAssertEqual(destination?.assignsCurrentTrade, assignsCurrentTrade, file: file, line: line)
        }

        func expectBarter(
            _ tradeMode: String,
            _ status: Any?,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            expectTap(
                tradeMode,
                status,
                opensBarterRoom: true,
                storyboardId: "barterRoom",
                assignsCurrentTrade: false,
                file: file,
                line: line
            )
        }

        func expectPast(
            _ tradeMode: String,
            _ status: Any?,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            expectTap(
                tradeMode,
                status,
                opensBarterRoom: false,
                storyboardId: "pastTrade",
                assignsCurrentTrade: true,
                file: file,
                line: line
            )
        }

        XCTAssertEqual(HulaConstants.review_status, "review")
        XCTAssertEqual(HulaConstants.end_status, "ended")
        XCTAssertEqual(HulaConstants.cancel_status, "closed")
        XCTAssertEqual(HulaConstants.pending_status, "pending")
        XCTAssertEqual(HulaConstants.sent_status, "offer_sent")
        XCTAssertEqual(TradeRoomPagePolicy.tradeRoomPage, 1)
        XCTAssertEqual(("current" as String).characters.count, 7)
        XCTAssertEqual((" current" as String).characters.count, 8)
        XCTAssertEqual(("current " as String).characters.count, 8)
        XCTAssertEqual((" current " as String).characters.count, 9)
        XCTAssertEqual(("review" as String).characters.count, 6)
        XCTAssertEqual((" review" as String).characters.count, 7)
        XCTAssertEqual(("review " as String).characters.count, 7)
        XCTAssertEqual((" review " as String).characters.count, 8)
        XCTAssertEqual(("🙂" as String).characters.count, 1)
        XCTAssertNotEqual("a&b", "a%26b")
        XCTAssertEqual(FormFieldPolicy.encoded("a&b"), "a%26b")
        XCTAssertNotEqual("P1", "p1")
        XCTAssertNotEqual(" bike ", "bike")
        XCTAssertNotEqual("Review", "review")
        XCTAssertNotEqual("preview", "review")
        XCTAssertNotEqual("reviewing", "review")
        XCTAssertFalse(ProductIdentityPolicy.identifiersMatch("review ", "review"))
        XCTAssertFalse(ProductIdentityPolicy.identifiersMatch(" current", "current"))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertTrue(TradeTurnPolicy.idsMatch("", ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch("current", " current"))
        XCTAssertTrue(TradeTurnPolicy.idsMatch("current", "current"))

        let nonStringStatuses: [Any?] = [
            nil,
            NSNull(),
            NSNumber(value: 1),
            NSNumber(value: 0),
            NSNumber(value: 10.9),
            true,
            false
        ]
        let modesForMissingStatus = ["current", "past", "Past", " current", "current ", "", "CURRENT"]
        for mode in modesForMissingStatus {
            for status in nonStringStatuses {
                expectNoRoom(mode, status)
            }
        }

        let bridgedMissing: [NSDictionary] = [
            NSDictionary(),
            room(["_id": "t"]),
            room(["_id": ""]),
            room(["_id": NSNumber(value: 1)]),
            room(["status": NSNull(), "_id": "t"]),
            room(["status": NSNull(), "_id": NSNull()]),
            room(["status": NSNumber(value: 1), "_id": "room"]),
            room(["status": NSNumber(value: 0), "_id": "ended"]),
            room(["status": NSNumber(value: 10.9), "_id": "review"]),
            room(["status": true, "_id": "t"]),
            room(["status": false, "_id": "a&b"]),
            room(["status": true, "_id": NSNumber(value: 1)])
        ]
        for trade in bridgedMissing {
            XCTAssertNil(HLDashboardViewController.lobbyListBucket(from: trade))
            for mode in modesForMissingStatus {
                expectNoRoom(mode, trade.object(forKey: "status"))
            }
        }

        let numericId = room(["status": "pending", "_id": NSNumber(value: 1)])
        XCTAssertNil(HLDashboardViewController.lobbyListBucket(from: numericId))
        XCTAssertNil(DashboardTradeSelection.tradeId(from: numericId))
        XCTAssertNil(DashboardTradeSelection.resolveAfterRefresh(
            tappedTradeId: DashboardTradeSelection.tradeId(from: numericId),
            trades: [numericId]
        ))
        expectBarter("current", numericId.object(forKey: "status"))
        expectPast("past", numericId.object(forKey: "status"))
        expectPast(" current", numericId.object(forKey: "status"))

        let emptyId = room(["status": "offer_sent", "_id": ""])
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: emptyId)?.listStatus, "current")
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: emptyId)?.tradeId, "")
        XCTAssertEqual(DashboardTradeSelection.tradeId(from: emptyId), "")
        XCTAssertNil(DashboardTradeSelection.resolveAfterRefresh(tappedTradeId: "", trades: [emptyId]))
        expectBarter("current", emptyId.object(forKey: "status"))
        expectPast("past", emptyId.object(forKey: "status"))

        let spacedId = room(["status": "ended", "_id": " bike "])
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: spacedId)?.listStatus, "past")
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: spacedId)?.tradeId, " bike ")
        XCTAssertNotEqual(HLDashboardViewController.lobbyListBucket(from: spacedId)?.tradeId, "bike")
        expectBarter("current", spacedId.object(forKey: "status"))
        XCTAssertEqual(DashboardTradeSelection.tradeId(from: spacedId), " bike ")

        expectPast("current", "review")
        expectPast("current", HulaConstants.review_status)
        expectPast("current", ("review" as NSString))
        let reviewRoom = room(["status": "review", "_id": "t-review", "turn_user_id": "peer"])
        expectPast("current", reviewRoom.object(forKey: "status"))
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: reviewRoom)?.listStatus, "current")
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: reviewRoom)?.tradeStatus, "review")
        let reviewHeadline = HLPastTradeViewController.headline(status: "review")
        XCTAssertEqual(reviewHeadline.title, NSLocalizedString("Close the deal", comment: ""))
        XCTAssertEqual(
            reviewHeadline.dateReplacement,
            NSLocalizedString("We recommend confirming this trade only after exchanging stuff", comment: "")
        )
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: "current",
                tradeStatus: "review",
                turnValue: "peer",
                viewerId: "me"
            ),
            TradeTurnPolicy.badgeInReview
        )

        let barterOnCurrent = [
            "pending", "offer_sent", "ended", "closed",
            "Closed", "CLOSED", " closed", "closed ", " closed ", "closed.", "unclosed",
            "ENDED", "Ended", " ended", "ended ", " ended ", "end", "ending",
            "Review", "REVIEW", " review", "review ", " review ", "preview", "reviewing",
            "", " ", "\n", " \n ",
            "a&b", "a%26b", "P1", "p1", " bike ", "🙂", "1"
        ]
        for status in barterOnCurrent {
            XCTAssertNotEqual(status, "review")
            expectBarter("current", status)
            expectBarter("current", (status as NSString))
        }
        expectBarter("current", HulaConstants.pending_status)
        expectBarter("current", HulaConstants.sent_status)
        expectBarter("current", HulaConstants.end_status)
        expectBarter("current", HulaConstants.cancel_status)

        let endedRoom = room(["status": "ended", "_id": "t-ended"])
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: endedRoom)?.listStatus, "past")
        expectBarter("current", endedRoom.object(forKey: "status"))
        let endedHeadline = HLPastTradeViewController.headline(status: "ended")
        XCTAssertEqual(endedHeadline.title, NSLocalizedString("Exchange completed", comment: ""))
        XCTAssertNil(endedHeadline.dateReplacement)
        XCTAssertNil(TradeTurnPolicy.lobbyBadge(
            listStatus: "past",
            tradeStatus: "ended",
            turnValue: "peer",
            viewerId: "me"
        ))
        XCTAssertEqual(
            TradeTurnPolicy.lobbyBadge(
                listStatus: "current",
                tradeStatus: "ended",
                turnValue: "peer",
                viewerId: "me"
            ),
            TradeTurnPolicy.badgeOtherTurn
        )

        let closedRoom = room(["status": "closed", "_id": "t-closed"])
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: closedRoom)?.listStatus, "past")
        expectBarter("current", closedRoom.object(forKey: "status"))
        let closedHeadline = HLPastTradeViewController.headline(status: "closed")
        XCTAssertEqual(closedHeadline.title, NSLocalizedString("Trade canceled", comment: ""))
        XCTAssertNil(closedHeadline.dateReplacement)

        let paddedRoom = room(["status": " closed ", "_id": "a&b"])
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: paddedRoom)?.listStatus, "current")
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: paddedRoom)?.tradeStatus, " closed ")
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: paddedRoom)?.tradeId, "a&b")
        XCTAssertNotEqual(HLDashboardViewController.lobbyListBucket(from: paddedRoom)?.tradeId, "a%26b")
        expectBarter("current", paddedRoom.object(forKey: "status"))
        let paddedHeadline = HLPastTradeViewController.headline(status: " closed ")
        XCTAssertEqual(paddedHeadline.title, NSLocalizedString("Exchange completed", comment: ""))
        XCTAssertNil(paddedHeadline.dateReplacement)

        let otherModes = [
            "past", "Past", "PAST", " current", "current ", " current ",
            "", "CURRENT", "Current", "current\n", "\n", " ",
            "a&b", "a%26b", "P1", "p1", " bike ", "🙂"
        ]
        let pastRegardless = [
            "review", "pending", "offer_sent", "ended", "closed",
            "Review", " review", "review ", "preview", " closed ",
            "", " ", "\n", " \n ", "a&b", "a%26b", "P1", " bike ", "🙂"
        ]
        for mode in otherModes {
            XCTAssertNotEqual(mode, "current")
            for status in pastRegardless {
                expectPast(mode, status)
            }
            expectPast(mode, HulaConstants.review_status)
            expectPast(mode, HulaConstants.end_status)
            expectPast(mode, HulaConstants.cancel_status)
            expectPast(mode, HulaConstants.pending_status)
            expectPast(mode, HulaConstants.sent_status)
        }

        expectPast("past", reviewRoom.object(forKey: "status"))
        expectPast("", endedRoom.object(forKey: "status"))
        expectPast("Past", closedRoom.object(forKey: "status"))
        expectPast(" current", paddedRoom.object(forKey: "status"))
        expectPast("current ", room(["status": "pending", "_id": "t"]).object(forKey: "status"))

        XCTAssertEqual(
            HLBarterScreenViewController.inventoryStatusImageName(
                videoRequested: false,
                videoURL: " ",
                productStatus: nil
            ),
            "video-player-icon-red"
        )
        XCTAssertNil(HLNotificationsViewController.rowDestination(type: "start", fromUserId: "").sellerUserId)
        XCTAssertFalse(HLSearchResultViewController.passesDistanceFilter(miles: CGFloat(5), limit: CGFloat(5)))
        XCTAssertTrue(HLSearchResultViewController.passesDistanceFilter(miles: CGFloat(0), limit: CGFloat(0)))
        XCTAssertFalse(HLSearchResultViewController.includesOtherSeller(productOwnerId: "", viewerId: ""))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: " bike ",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// Trade-room bottom bar chooses the offer button from status after
    /// `peerChatContext`. Exact `"closed"` and `"ended"` hide both offers.
    /// Exact `"review"` keeps the send button and labels it "I received my
    /// stuff" with tag 90441. Any other non-empty string stays bartering:
    /// with the waiting gate off, a string turn shows Accept and does not
    /// assign a tag. A non-string status becomes `""` and changes nothing.
    /// Do not trim. Do not case-fold. Review here is not the lobby tap,
    /// which opens past trade for that same status.
    func testBottomBarOfferChromeKeepsReceiptAndHidesCanceledTrades() {
        let receiptTitle = NSLocalizedString("I received my stuff", comment: "")
        let acceptTitle = NSLocalizedString("Accept", comment: "")
        let productsReceivedTag = 90441

        func chrome(
            _ status: Any?,
            turn: Any? = "me",
            viewer: String? = "me",
            waiting: Bool = false,
            tag: Int = 90441
        ) -> BottomBarOfferChrome {
            return HLSwappViewController.bottomBarOfferChrome(
                status: status,
                turnUserId: turn,
                viewerId: viewer,
                waitingTurnEnabled: waiting,
                productsReceivedTag: tag
            )
        }

        func expectCanceled(
            _ status: Any?,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let offer = chrome(status, turn: "peer", viewer: nil, waiting: true, tag: productsReceivedTag)
            XCTAssertEqual(offer.status, (status as? String) ?? "", file: file, line: line)
            XCTAssertTrue(offer.hidesSend, file: file, line: line)
            XCTAssertEqual(offer.otherOfferAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(offer.centralLabelAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(offer.remainingAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(offer.hidesThreeDots, true, file: file, line: line)
            XCTAssertNil(offer.sendTitle, file: file, line: line)
            XCTAssertNil(offer.sendTag, file: file, line: line)
            XCTAssertFalse(offer.showsAccept, file: file, line: line)
            XCTAssertFalse(offer.showsWaiting, file: file, line: line)
        }

        func expectReceipt(
            _ status: Any?,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let offer = chrome(status, turn: "peer", viewer: "me", waiting: true, tag: productsReceivedTag)
            XCTAssertEqual(offer.status, (status as? String) ?? "", file: file, line: line)
            XCTAssertFalse(offer.hidesSend, file: file, line: line)
            XCTAssertEqual(offer.otherOfferAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(offer.centralLabelAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(offer.remainingAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(offer.hidesThreeDots, true, file: file, line: line)
            XCTAssertEqual(offer.sendTitle, receiptTitle, file: file, line: line)
            XCTAssertNotEqual(offer.sendTitle, acceptTitle, file: file, line: line)
            XCTAssertEqual(offer.sendTag, productsReceivedTag, file: file, line: line)
            XCTAssertNotEqual(offer.sendTag, 1, file: file, line: line)
            XCTAssertNotEqual(offer.sendTag, 91053, file: file, line: line)
            XCTAssertFalse(offer.showsAccept, file: file, line: line)
            XCTAssertFalse(offer.showsWaiting, file: file, line: line)
        }

        func expectAccept(
            _ status: Any?,
            turn: Any? = "peer",
            viewer: String? = nil,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let offer = chrome(status, turn: turn, viewer: viewer, waiting: false, tag: productsReceivedTag)
            XCTAssertEqual(offer.status, (status as? String) ?? "", file: file, line: line)
            XCTAssertNotEqual(offer.status, "", file: file, line: line)
            XCTAssertTrue(offer.status.characters.count > 0, file: file, line: line)
            XCTAssertFalse(offer.hidesSend, file: file, line: line)
            XCTAssertNil(offer.otherOfferAlpha, file: file, line: line)
            XCTAssertNil(offer.centralLabelAlpha, file: file, line: line)
            XCTAssertEqual(offer.remainingAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(offer.hidesThreeDots, false, file: file, line: line)
            XCTAssertEqual(offer.sendTitle, acceptTitle, file: file, line: line)
            XCTAssertNotEqual(offer.sendTitle, receiptTitle, file: file, line: line)
            XCTAssertNotEqual(offer.sendTitle, NSLocalizedString("Accept trade", comment: ""), file: file, line: line)
            XCTAssertNil(offer.sendTag, file: file, line: line)
            XCTAssertTrue(offer.showsAccept, file: file, line: line)
            XCTAssertFalse(offer.showsWaiting, file: file, line: line)
        }

        func expectUntouched(
            _ status: Any?,
            turn: Any?,
            expectedStatus: String,
            waiting: Bool = false,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let offer = chrome(status, turn: turn, viewer: "me", waiting: waiting, tag: productsReceivedTag)
            XCTAssertEqual(offer.status, expectedStatus, file: file, line: line)
            XCTAssertFalse(offer.hidesSend, file: file, line: line)
            XCTAssertNil(offer.otherOfferAlpha, file: file, line: line)
            XCTAssertNil(offer.centralLabelAlpha, file: file, line: line)
            XCTAssertNil(offer.remainingAlpha, file: file, line: line)
            XCTAssertNil(offer.hidesThreeDots, file: file, line: line)
            XCTAssertNil(offer.sendTitle, file: file, line: line)
            XCTAssertNil(offer.sendTag, file: file, line: line)
            XCTAssertFalse(offer.showsAccept, file: file, line: line)
            XCTAssertFalse(offer.showsWaiting, file: file, line: line)
        }

        XCTAssertEqual("".characters.count, 0)
        XCTAssertTrue(" ".characters.count > 0)
        XCTAssertTrue("\n".characters.count > 0)
        XCTAssertTrue("🙂".characters.count > 0)

        expectCanceled("closed")
        expectCanceled("ended")
        expectCanceled(HulaConstants.cancel_status)
        expectCanceled(HulaConstants.end_status)
        expectCanceled(("closed" as NSString))
        expectCanceled(("ended" as NSString))

        expectReceipt("review")
        expectReceipt(HulaConstants.review_status)
        expectReceipt(("review" as NSString))

        let bartering = [
            "pending", "offer_sent",
            "Closed", "CLOSED", " closed", "closed ", " closed ", "closed.", "unclosed",
            "ENDED", "Ended", " ended", "ended ", " ended ", "end", "ending",
            "Review", "REVIEW", " review", "review ", " review ", "preview", "reviewing",
            " ", "\n", " \n ",
            "a&b", "a%26b", "P1", "p1", " bike ", "🙂", "1"
        ]
        for status in bartering {
            XCTAssertNotEqual(status, "closed")
            XCTAssertNotEqual(status, "ended")
            XCTAssertNotEqual(status, "review")
            expectAccept(status, turn: "peer", viewer: nil)
            expectAccept(status, turn: "", viewer: nil)
            expectAccept(status, turn: " bike ", viewer: "bike")
            expectAccept(status, turn: ("peer" as NSString), viewer: "me")
        }
        expectAccept(HulaConstants.pending_status, turn: "me", viewer: "me")
        expectAccept(HulaConstants.sent_status, turn: "a&b", viewer: "a&b")

        let nonStringStatuses: [Any?] = [
            nil,
            NSNull(),
            NSNumber(value: 0),
            NSNumber(value: 1),
            NSNumber(value: 10.9),
            true,
            false
        ]
        for status in nonStringStatuses {
            expectUntouched(status, turn: "me", expectedStatus: "", waiting: false)
            expectUntouched(status, turn: "peer", expectedStatus: "", waiting: true)
            expectUntouched(status, turn: nil, expectedStatus: "", waiting: true)
            expectUntouched(status, turn: NSNumber(value: 1), expectedStatus: "", waiting: false)
        }
        expectUntouched("", turn: "me", expectedStatus: "", waiting: true)
        expectUntouched("", turn: "peer", expectedStatus: "", waiting: false)
        expectUntouched(("" as NSString), turn: "me", expectedStatus: "")

        let bridgedMissing: [NSDictionary] = [
            NSDictionary(),
            NSDictionary(dictionary: ["turn_user_id": "me"]),
            NSDictionary(dictionary: ["status": NSNull(), "turn_user_id": "peer"]),
            NSDictionary(dictionary: ["status": NSNumber(value: 1), "turn_user_id": "1"]),
            NSDictionary(dictionary: ["status": true, "turn_user_id": "me"]),
            NSDictionary(dictionary: ["status": false, "turn_user_id": ""])
        ]
        for trade in bridgedMissing {
            expectUntouched(
                trade.object(forKey: "status"),
                turn: trade.object(forKey: "turn_user_id"),
                expectedStatus: ""
            )
        }

        let numericTurnStatuses = ["pending", "offer_sent", " ", "a&b", "P1", " bike ", "🙂", "Review", " closed "]
        let nonStringTurns: [Any?] = [nil, NSNull(), NSNumber(value: 1), NSNumber(value: 10.9), true, false]
        for status in numericTurnStatuses {
            for turn in nonStringTurns {
                expectUntouched(status, turn: turn, expectedStatus: status, waiting: true)
            }
        }
        let pendingRoom = NSDictionary(dictionary: ["status": "pending", "turn_user_id": NSNumber(value: 1)])
        expectUntouched(
            pendingRoom.object(forKey: "status"),
            turn: pendingRoom.object(forKey: "turn_user_id"),
            expectedStatus: "pending",
            waiting: true
        )

        let spaced = chrome(" closed ", turn: "me", viewer: "me", waiting: false)
        XCTAssertEqual(spaced.status, " closed ")
        XCTAssertNotEqual(spaced.status, "closed")
        XCTAssertTrue(spaced.showsAccept)
        XCTAssertNil(spaced.sendTag)

        let ampersand = chrome("a&b", turn: "a&b", viewer: "a&b", waiting: false)
        XCTAssertEqual(ampersand.status, "a&b")
        XCTAssertNotEqual(ampersand.status, "a%26b")
        XCTAssertTrue(ampersand.showsAccept)
        let encoded = chrome("a%26b", turn: "a&b", viewer: "a%26b", waiting: false)
        XCTAssertEqual(encoded.status, "a%26b")
        XCTAssertNotEqual(encoded.status, "a&b")

        let upperP = chrome("P1", turn: "P1", viewer: "p1", waiting: false)
        XCTAssertEqual(upperP.status, "P1")
        XCTAssertNotEqual(upperP.status, "p1")
        let lowerP = chrome("p1", turn: "p1", viewer: "P1", waiting: false)
        XCTAssertEqual(lowerP.status, "p1")

        let bike = chrome(" bike ", turn: " bike ", viewer: "bike", waiting: false)
        XCTAssertEqual(bike.status, " bike ")
        XCTAssertNotEqual(bike.status, "bike")
        XCTAssertTrue(bike.showsAccept)

        let waiting = chrome("pending", turn: "peer", viewer: "me", waiting: true)
        XCTAssertTrue(waiting.showsWaiting)
        XCTAssertFalse(waiting.showsAccept)
        XCTAssertTrue(waiting.hidesSend)
        XCTAssertEqual(waiting.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(waiting.centralLabelAlpha, CGFloat(1))
        XCTAssertNil(waiting.remainingAlpha)
        XCTAssertEqual(waiting.hidesThreeDots, false)
        XCTAssertNil(waiting.sendTitle)
        XCTAssertNil(waiting.sendTag)
        XCTAssertEqual(waiting.status, "pending")

        let myTurnWhileGateOn = chrome("pending", turn: "me", viewer: "me", waiting: true)
        XCTAssertFalse(myTurnWhileGateOn.showsWaiting)
        XCTAssertTrue(myTurnWhileGateOn.showsAccept)
        XCTAssertEqual(myTurnWhileGateOn.sendTitle, acceptTitle)
        XCTAssertNil(myTurnWhileGateOn.sendTag)

        let spacedTurnWaits = chrome("pending", turn: " bike ", viewer: "bike", waiting: true)
        XCTAssertTrue(spacedTurnWaits.showsWaiting)
        XCTAssertNotEqual(" bike ", "bike")
        let spacedTurnMatches = chrome("pending", turn: " bike ", viewer: " bike ", waiting: true)
        XCTAssertTrue(spacedTurnMatches.showsAccept)
        XCTAssertFalse(spacedTurnMatches.showsWaiting)

        let emptyIdsMatch = chrome("offer_sent", turn: "", viewer: "", waiting: true)
        XCTAssertTrue(emptyIdsMatch.showsAccept)
        XCTAssertFalse(emptyIdsMatch.showsWaiting)
        let emptyTurnNilViewer = chrome("offer_sent", turn: "", viewer: nil, waiting: true)
        XCTAssertTrue(emptyTurnNilViewer.showsWaiting)
        XCTAssertFalse(emptyTurnNilViewer.showsAccept)
        XCTAssertFalse(TradeTurnPolicy.idsMatch("", nil))
        XCTAssertTrue(TradeTurnPolicy.idsMatch("", ""))

        let gateOff = chrome("pending", turn: "peer", viewer: nil, waiting: false)
        XCTAssertTrue(gateOff.showsAccept)
        XCTAssertFalse(gateOff.showsWaiting)
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: " bike ",
            viewerId: nil,
            waitingTurnEnabled: false
        ))

        let reviewTap = HLDashboardViewController.lobbyTapDestination(tradeMode: "current", status: "review")
        XCTAssertEqual(reviewTap?.storyboardId, "pastTrade")
        XCTAssertEqual(reviewTap?.assignsCurrentTrade, true)
        XCTAssertEqual(reviewTap?.opensBarterRoom, false)
        let reviewOffer = chrome("review", turn: "peer", viewer: nil, waiting: false)
        XCTAssertEqual(reviewOffer.sendTitle, receiptTitle)
        XCTAssertEqual(reviewOffer.sendTag, productsReceivedTag)
        XCTAssertFalse(reviewOffer.hidesSend)
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: NSDictionary(dictionary: ["status": "review", "_id": "t"]))?.listStatus, "current")
        let reviewHeadline = HLPastTradeViewController.headline(status: "review")
        XCTAssertEqual(reviewHeadline.title, NSLocalizedString("Close the deal", comment: ""))
        XCTAssertEqual(
            reviewHeadline.dateReplacement,
            NSLocalizedString("We recommend confirming this trade only after exchanging stuff", comment: "")
        )

        let endedTap = HLDashboardViewController.lobbyTapDestination(tradeMode: "current", status: "ended")
        XCTAssertEqual(endedTap?.storyboardId, "barterRoom")
        XCTAssertEqual(endedTap?.opensBarterRoom, true)
        XCTAssertEqual(endedTap?.assignsCurrentTrade, false)
        expectCanceled("ended")
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: NSDictionary(dictionary: ["status": "ended", "_id": "t"]))?.listStatus, "past")
        let endedHeadline = HLPastTradeViewController.headline(status: "ended")
        XCTAssertEqual(endedHeadline.title, NSLocalizedString("Exchange completed", comment: ""))
        XCTAssertNil(endedHeadline.dateReplacement)

        let closedTap = HLDashboardViewController.lobbyTapDestination(tradeMode: "current", status: "closed")
        XCTAssertEqual(closedTap?.storyboardId, "barterRoom")
        expectCanceled("closed")
        XCTAssertEqual(HLDashboardViewController.lobbyListBucket(from: NSDictionary(dictionary: ["status": "closed", "_id": "t"]))?.listStatus, "past")
        let closedHeadline = HLPastTradeViewController.headline(status: "closed")
        XCTAssertEqual(closedHeadline.title, NSLocalizedString("Trade canceled", comment: ""))
        XCTAssertNil(closedHeadline.dateReplacement)

        XCTAssertNil(HLDashboardViewController.lobbyTapDestination(tradeMode: "current", status: NSNull()))
        XCTAssertNil(HLDashboardViewController.lobbyTapDestination(tradeMode: "past", status: "pending"))
        expectUntouched(NSNull(), turn: "me", expectedStatus: "")

        let peer = HLSwappViewController.peerChatContext(
            from: NSDictionary(dictionary: ["owner_id": "me", "other_id": "peer", "owner_unread": NSNumber(value: 2)]),
            viewerId: "me"
        )
        XCTAssertEqual(peer.peerId, "peer")
        XCTAssertEqual(peer.unread, 2)

        XCTAssertEqual(
            HLBarterScreenViewController.inventoryStatusImageName(
                videoRequested: false,
                videoURL: " ",
                productStatus: nil
            ),
            "video-player-icon-red"
        )
        XCTAssertNil(HLNotificationsViewController.rowDestination(type: "start", fromUserId: "").sellerUserId)
        XCTAssertFalse(HLSearchResultViewController.passesDistanceFilter(miles: CGFloat(5), limit: CGFloat(5)))
        XCTAssertFalse(HLSearchResultViewController.includesOtherSeller(productOwnerId: "", viewerId: ""))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: 0,
            productsReceivedTag: 1,
            turnGateEnabled: false
        ))
    }

    /// After offer chrome and check marks, `other_agree` dims the counterparty
    /// until they agree. A true flag restores the other user and, unless the
    /// status is exact `"closed"` or `"ended"`, the other offer button. A
    /// false flag sets both alphas to 0.5, including canceled, ended, and
    /// review, overwriting the status helper's 0. The status is the chrome
    /// string (`as? String ?? ""`). Do not trim. Do not case-fold. The later
    /// products-received tag check is not part of this step, so review does
    /// not become alpha 0 here.
    func testOtherAgreeOverlayDimsCounterpartyUntilTheyAgree() {
        let productsReceivedTag = 90441

        func chrome(_ status: Any?) -> BottomBarOfferChrome {
            return HLSwappViewController.bottomBarOfferChrome(
                status: status,
                turnUserId: "peer",
                viewerId: nil,
                waitingTurnEnabled: false,
                productsReceivedTag: productsReceivedTag
            )
        }

        func overlay(agree: Bool, status: String) -> OtherAgreeOverlay {
            return HLSwappViewController.otherAgreeOverlay(otherAgree: agree, status: status)
        }

        func expectAgreedShowsOffer(
            _ status: String,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let row = overlay(agree: true, status: status)
            XCTAssertNotEqual(status, "closed", file: file, line: line)
            XCTAssertNotEqual(status, "ended", file: file, line: line)
            XCTAssertEqual(row.otherUserAlpha, CGFloat(1), file: file, line: line)
            XCTAssertEqual(row.otherOfferAlpha, CGFloat(1), file: file, line: line)
        }

        func expectAgreedKeepsOfferHidden(
            _ status: String,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let row = overlay(agree: true, status: status)
            XCTAssertEqual(row.otherUserAlpha, CGFloat(1), file: file, line: line)
            XCTAssertNotEqual(row.otherUserAlpha, CGFloat(0.5), file: file, line: line)
            XCTAssertNil(row.otherOfferAlpha, file: file, line: line)
        }

        func expectDisagreed(
            _ status: String,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let row = overlay(agree: false, status: status)
            XCTAssertEqual(row.otherUserAlpha, CGFloat(0.5), file: file, line: line)
            XCTAssertEqual(row.otherOfferAlpha, CGFloat(0.5), file: file, line: line)
        }

        func visibleOtherOfferAlpha(status: Any?, agree: Bool) -> CGFloat? {
            let offer = chrome(status)
            let row = overlay(agree: agree, status: offer.status)
            if let alpha = row.otherOfferAlpha {
                return alpha
            }
            return offer.otherOfferAlpha
        }

        XCTAssertEqual(HulaConstants.cancel_status, "closed")
        XCTAssertEqual(HulaConstants.end_status, "ended")
        XCTAssertEqual(HulaConstants.review_status, "review")

        expectAgreedKeepsOfferHidden("closed")
        expectAgreedKeepsOfferHidden("ended")
        expectAgreedKeepsOfferHidden(HulaConstants.cancel_status)
        expectAgreedKeepsOfferHidden(HulaConstants.end_status)
        expectAgreedKeepsOfferHidden(chrome("closed").status)
        expectAgreedKeepsOfferHidden(chrome("ended").status)
        expectAgreedKeepsOfferHidden(chrome(("closed" as NSString)).status)
        expectAgreedKeepsOfferHidden(chrome(("ended" as NSString)).status)

        let showsOffer = [
            "", " ", "\n", " \n ",
            " closed", "closed ", " closed ", "Closed", "CLOSED", "closed.", "unclosed",
            " ended", "ended ", " ended ", "Ended", "ENDED", "end", "ending",
            "review", "Review", "REVIEW", " review", "review ", " review ", "preview", "reviewing",
            "pending", "offer_sent",
            "a&b", "a%26b", "P1", "p1", " bike ", "🙂", "1"
        ]
        for status in showsOffer {
            expectAgreedShowsOffer(status)
            expectDisagreed(status)
            XCTAssertEqual(chrome(status).status, status)
        }
        expectDisagreed("closed")
        expectDisagreed("ended")
        expectDisagreed(HulaConstants.cancel_status)
        expectDisagreed(HulaConstants.end_status)
        expectDisagreed(HulaConstants.review_status)
        expectAgreedShowsOffer(HulaConstants.review_status)
        expectAgreedShowsOffer(HulaConstants.pending_status)
        expectAgreedShowsOffer(HulaConstants.sent_status)

        let reviewChrome = chrome("review")
        XCTAssertEqual(reviewChrome.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(reviewChrome.sendTag, productsReceivedTag)
        XCTAssertFalse(reviewChrome.hidesSend)
        XCTAssertEqual(overlay(agree: true, status: reviewChrome.status).otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(overlay(agree: false, status: reviewChrome.status).otherOfferAlpha, CGFloat(0.5))
        XCTAssertEqual(visibleOtherOfferAlpha(status: "review", agree: true), CGFloat(1))
        XCTAssertEqual(visibleOtherOfferAlpha(status: "review", agree: false), CGFloat(0.5))

        let closedChrome = chrome("closed")
        XCTAssertEqual(closedChrome.otherOfferAlpha, CGFloat(0))
        XCTAssertTrue(closedChrome.hidesSend)
        XCTAssertNil(closedChrome.sendTag)
        XCTAssertNil(overlay(agree: true, status: closedChrome.status).otherOfferAlpha)
        XCTAssertEqual(visibleOtherOfferAlpha(status: "closed", agree: true), CGFloat(0))
        XCTAssertEqual(visibleOtherOfferAlpha(status: "ended", agree: true), CGFloat(0))
        XCTAssertEqual(visibleOtherOfferAlpha(status: "closed", agree: false), CGFloat(0.5))
        XCTAssertEqual(visibleOtherOfferAlpha(status: "ended", agree: false), CGFloat(0.5))

        XCTAssertEqual(visibleOtherOfferAlpha(status: "pending", agree: true), CGFloat(1))
        XCTAssertEqual(visibleOtherOfferAlpha(status: "pending", agree: false), CGFloat(0.5))
        XCTAssertEqual(visibleOtherOfferAlpha(status: " ", agree: true), CGFloat(1))
        XCTAssertEqual(visibleOtherOfferAlpha(status: " closed ", agree: true), CGFloat(1))
        XCTAssertEqual(visibleOtherOfferAlpha(status: "Closed", agree: true), CGFloat(1))
        XCTAssertEqual(visibleOtherOfferAlpha(status: "a&b", agree: true), CGFloat(1))
        XCTAssertEqual(visibleOtherOfferAlpha(status: "a%26b", agree: false), CGFloat(0.5))
        XCTAssertNotEqual("a&b", "a%26b")
        XCTAssertEqual(visibleOtherOfferAlpha(status: "P1", agree: true), CGFloat(1))
        XCTAssertEqual(visibleOtherOfferAlpha(status: "p1", agree: false), CGFloat(0.5))
        XCTAssertNotEqual("P1", "p1")
        XCTAssertEqual(visibleOtherOfferAlpha(status: " bike ", agree: true), CGFloat(1))
        XCTAssertNotEqual(" bike ", "bike")
        XCTAssertEqual(visibleOtherOfferAlpha(status: "🙂", agree: false), CGFloat(0.5))

        let nonStringStatuses: [Any?] = [
            nil,
            NSNull(),
            NSNumber(value: 0),
            NSNumber(value: 1),
            NSNumber(value: 10.9),
            true,
            false
        ]
        for status in nonStringStatuses {
            let offer = chrome(status)
            XCTAssertEqual(offer.status, "")
            XCTAssertNil(offer.otherOfferAlpha)
            expectAgreedShowsOffer(offer.status)
            expectDisagreed(offer.status)
            XCTAssertEqual(visibleOtherOfferAlpha(status: status, agree: true), CGFloat(1))
            XCTAssertEqual(visibleOtherOfferAlpha(status: status, agree: false), CGFloat(0.5))
        }
        let missingStatus = NSDictionary(dictionary: ["turn_user_id": "peer"])
        XCTAssertEqual(chrome(missingStatus.object(forKey: "status")).status, "")
        expectAgreedShowsOffer(chrome(missingStatus.object(forKey: "status")).status)

        let trade = HulaTrade()
        XCTAssertFalse(trade.other_agree)
        expectDisagreed("review")
        XCTAssertEqual(
            overlay(agree: trade.other_agree, status: chrome("review").status).otherOfferAlpha,
            CGFloat(0.5)
        )
        trade.loadFrom(dict: [
            "other_agree": true,
            "status": "closed"
        ] as NSDictionary)
        XCTAssertTrue(trade.other_agree)
        XCTAssertNil(overlay(agree: trade.other_agree, status: chrome("closed").status).otherOfferAlpha)
        XCTAssertEqual(
            overlay(agree: trade.other_agree, status: chrome("closed").status).otherUserAlpha,
            CGFloat(1)
        )
        trade.loadFrom(dict: [
            "other_agree": NSNull()
        ] as NSDictionary)
        XCTAssertTrue(trade.other_agree)
        XCTAssertEqual(
            overlay(agree: trade.other_agree, status: "review").otherOfferAlpha,
            CGFloat(1)
        )
        trade.loadFrom(dict: [
            "other_agree": NSNumber(value: -1)
        ] as NSDictionary)
        XCTAssertTrue(trade.other_agree)
        trade.other_agree = false
        trade.loadFrom(dict: [
            "other_agree": "true"
        ] as NSDictionary)
        XCTAssertFalse(trade.other_agree)
        expectDisagreed(chrome("ended").status)

        let reviewTap = HLDashboardViewController.lobbyTapDestination(tradeMode: "current", status: "review")
        XCTAssertEqual(reviewTap?.storyboardId, "pastTrade")
        XCTAssertEqual(reviewTap?.assignsCurrentTrade, true)
        let closedTap = HLDashboardViewController.lobbyTapDestination(tradeMode: "current", status: "closed")
        XCTAssertEqual(closedTap?.storyboardId, "barterRoom")
        XCTAssertEqual(closedTap?.opensBarterRoom, true)
        XCTAssertEqual(
            HLPastTradeViewController.headline(status: "closed").title,
            NSLocalizedString("Trade canceled", comment: "")
        )
        XCTAssertEqual(
            HLDashboardViewController.lobbyListBucket(from: NSDictionary(dictionary: ["status": "ended", "_id": "t"]))?.listStatus,
            "past"
        )
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: productsReceivedTag,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    /// After offer chrome and the agreement overlay, the trade-room page
    /// (`index != 0`) hides the other offer only when the send tag is still
    /// exactly 90441. The check sits outside the trade lookup, so a missing
    /// page controller, a missing trade, or a missing barter status does not
    /// skip it. Tag 1 and tag 91053 do not hide. Accept chrome does not clear
    /// a leftover 90441, so that leftover tag still wins over an agreement
    /// alpha of 1. Do not trim. Do not case-fold. Do not percent-encode. Do
    /// not fold this into the status chrome or the agreement overlay.
    func testProductsReceivedTagHidesOtherOfferAfterAgreement() {
        let vc = HLSwappViewController()
        let productsReceivedTag = 90441
        let justAcceptTag = 1
        let closeDealTag = 91053
        let receiptTitle = NSLocalizedString("I received my stuff", comment: "")
        let acceptTitle = NSLocalizedString("Accept", comment: "")

        XCTAssertEqual(vc.kTagProductsReceived, productsReceivedTag)
        XCTAssertEqual(vc.kTagJustAccept, justAcceptTag)
        XCTAssertEqual(vc.kTagCloseDeal, closeDealTag)
        XCTAssertNotEqual(productsReceivedTag, justAcceptTag)
        XCTAssertNotEqual(productsReceivedTag, closeDealTag)

        func hide(
            _ sendTag: Int,
            tag: Int = 90441
        ) -> CGFloat? {
            return HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: sendTag,
                productsReceivedTag: tag
            )
        }

        func chrome(
            _ status: Any?,
            turn: Any? = "peer",
            viewer: String? = nil
        ) -> BottomBarOfferChrome {
            return HLSwappViewController.bottomBarOfferChrome(
                status: status,
                turnUserId: turn,
                viewerId: viewer,
                waitingTurnEnabled: false,
                productsReceivedTag: productsReceivedTag
            )
        }

        func visible(status: Any?, agree: Bool?, sendTag: Int) -> CGFloat? {
            let offer = chrome(status)
            var alpha = offer.otherOfferAlpha
            if let agree = agree {
                let row = HLSwappViewController.otherAgreeOverlay(
                    otherAgree: agree,
                    status: offer.status
                )
                if let next = row.otherOfferAlpha {
                    alpha = next
                }
            }
            if let hidden = hide(sendTag) {
                alpha = hidden
            }
            return alpha
        }

        XCTAssertEqual(hide(productsReceivedTag), CGFloat(0))
        XCTAssertEqual(hide(vc.kTagProductsReceived), CGFloat(0))
        XCTAssertEqual(hide(justAcceptTag, tag: justAcceptTag), CGFloat(0))
        XCTAssertNil(hide(productsReceivedTag, tag: justAcceptTag))
        XCTAssertNil(hide(0))
        XCTAssertNil(hide(justAcceptTag))
        XCTAssertNil(hide(vc.kTagJustAccept))
        XCTAssertNil(hide(closeDealTag))
        XCTAssertNil(hide(vc.kTagCloseDeal))
        XCTAssertNil(hide(90440))
        XCTAssertNil(hide(90442))
        XCTAssertNil(hide(-1))
        XCTAssertNil(hide(43909))
        XCTAssertNil(hide(Int.max))
        XCTAssertNil(hide(Int.min))

        let review = chrome("review")
        XCTAssertEqual(review.status, "review")
        XCTAssertEqual(review.sendTag, productsReceivedTag)
        XCTAssertEqual(review.sendTitle, receiptTitle)
        XCTAssertNotEqual(review.sendTitle, acceptTitle)
        XCTAssertFalse(review.hidesSend)
        XCTAssertFalse(review.showsWaiting)
        XCTAssertEqual(review.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(
            HLSwappViewController.otherAgreeOverlay(otherAgree: true, status: review.status).otherOfferAlpha,
            CGFloat(1)
        )
        XCTAssertEqual(
            HLSwappViewController.otherAgreeOverlay(otherAgree: false, status: review.status).otherOfferAlpha,
            CGFloat(0.5)
        )
        XCTAssertEqual(hide(review.sendTag ?? -1), CGFloat(0))
        XCTAssertEqual(visible(status: "review", agree: true, sendTag: productsReceivedTag), CGFloat(0))
        XCTAssertEqual(visible(status: "review", agree: false, sendTag: productsReceivedTag), CGFloat(0))
        XCTAssertEqual(visible(status: "review", agree: true, sendTag: justAcceptTag), CGFloat(1))
        XCTAssertEqual(visible(status: "review", agree: true, sendTag: closeDealTag), CGFloat(1))
        XCTAssertEqual(visible(status: "review", agree: false, sendTag: justAcceptTag), CGFloat(0.5))
        XCTAssertEqual(visible(status: "review", agree: false, sendTag: closeDealTag), CGFloat(0.5))
        XCTAssertEqual(visible(status: "review", agree: nil, sendTag: productsReceivedTag), CGFloat(0))
        XCTAssertEqual(visible(status: "review", agree: nil, sendTag: justAcceptTag), CGFloat(0))

        let accept = chrome("pending")
        XCTAssertNil(accept.sendTag)
        XCTAssertEqual(accept.sendTitle, acceptTitle)
        XCTAssertNotEqual(accept.sendTitle, receiptTitle)
        XCTAssertNil(accept.otherOfferAlpha)
        XCTAssertTrue(accept.showsAccept)
        XCTAssertFalse(accept.showsWaiting)
        XCTAssertEqual(visible(status: "pending", agree: true, sendTag: productsReceivedTag), CGFloat(0))
        XCTAssertEqual(visible(status: "pending", agree: false, sendTag: productsReceivedTag), CGFloat(0))
        XCTAssertEqual(visible(status: "pending", agree: true, sendTag: 0), CGFloat(1))
        XCTAssertEqual(visible(status: "pending", agree: false, sendTag: 0), CGFloat(0.5))
        XCTAssertNil(visible(status: "pending", agree: nil, sendTag: 0))
        XCTAssertNil(visible(status: "pending", agree: nil, sendTag: justAcceptTag))
        XCTAssertEqual(visible(status: "pending", agree: nil, sendTag: productsReceivedTag), CGFloat(0))

        let canceled = ["closed", "ended", HulaConstants.cancel_status, HulaConstants.end_status]
        for status in canceled {
            XCTAssertEqual(chrome(status).status, status)
            XCTAssertNil(chrome(status).sendTag)
            XCTAssertTrue(chrome(status).hidesSend)
            XCTAssertEqual(chrome(status).otherOfferAlpha, CGFloat(0))
            XCTAssertNil(HLSwappViewController.otherAgreeOverlay(otherAgree: true, status: status).otherOfferAlpha)
            XCTAssertEqual(visible(status: status, agree: true, sendTag: productsReceivedTag), CGFloat(0))
            XCTAssertEqual(visible(status: status, agree: true, sendTag: justAcceptTag), CGFloat(0))
            XCTAssertEqual(visible(status: status, agree: true, sendTag: 0), CGFloat(0))
            XCTAssertEqual(visible(status: status, agree: false, sendTag: productsReceivedTag), CGFloat(0))
            XCTAssertEqual(visible(status: status, agree: false, sendTag: justAcceptTag), CGFloat(0.5))
            XCTAssertEqual(visible(status: status, agree: false, sendTag: closeDealTag), CGFloat(0.5))
            XCTAssertEqual(visible(status: status, agree: false, sendTag: 0), CGFloat(0.5))
            XCTAssertEqual(visible(status: status, agree: nil, sendTag: productsReceivedTag), CGFloat(0))
            XCTAssertEqual(visible(status: status, agree: nil, sendTag: justAcceptTag), CGFloat(0))
        }

        let spellings = [
            "", " ", "\n", " \n ",
            " closed", "closed ", " closed ", "Closed", "CLOSED", "closed.", "unclosed",
            " ended", "ended ", " ended ", "Ended", "ENDED", "end", "ending",
            "review", "Review", "REVIEW", " review", "review ", " review ", "preview", "reviewing",
            "pending", "offer_sent",
            "a&b", "a%26b", "P1", "p1", " bike ", "🙂", "1"
        ]
        for status in spellings {
            XCTAssertNotEqual(status, "closed")
            XCTAssertNotEqual(status, "ended")
            XCTAssertEqual(chrome(status).status, status)
            XCTAssertEqual(visible(status: status, agree: true, sendTag: productsReceivedTag), CGFloat(0))
            XCTAssertEqual(visible(status: status, agree: false, sendTag: productsReceivedTag), CGFloat(0))
            XCTAssertEqual(visible(status: status, agree: true, sendTag: justAcceptTag), CGFloat(1))
            XCTAssertEqual(visible(status: status, agree: true, sendTag: closeDealTag), CGFloat(1))
            XCTAssertEqual(visible(status: status, agree: false, sendTag: justAcceptTag), CGFloat(0.5))
            XCTAssertEqual(visible(status: status, agree: false, sendTag: 0), CGFloat(0.5))
            XCTAssertEqual(visible(status: status, agree: false, sendTag: 90440), CGFloat(0.5))
            XCTAssertEqual(visible(status: status, agree: false, sendTag: 90442), CGFloat(0.5))
            if status == "review" {
                XCTAssertEqual(chrome(status).sendTag, productsReceivedTag)
                XCTAssertEqual(visible(status: status, agree: nil, sendTag: justAcceptTag), CGFloat(0))
            } else {
                XCTAssertNotEqual(chrome(status).sendTag, productsReceivedTag)
                XCTAssertNil(visible(status: status, agree: nil, sendTag: justAcceptTag))
                XCTAssertEqual(visible(status: status, agree: nil, sendTag: productsReceivedTag), CGFloat(0))
            }
        }
        XCTAssertEqual(visible(status: HulaConstants.review_status, agree: true, sendTag: productsReceivedTag), CGFloat(0))
        XCTAssertEqual(visible(status: HulaConstants.pending_status, agree: true, sendTag: 0), CGFloat(1))
        XCTAssertEqual(visible(status: HulaConstants.sent_status, agree: false, sendTag: closeDealTag), CGFloat(0.5))

        XCTAssertNotEqual("a&b", "a%26b")
        XCTAssertEqual(
            visible(status: "a&b", agree: true, sendTag: productsReceivedTag),
            visible(status: "a%26b", agree: true, sendTag: productsReceivedTag)
        )
        XCTAssertEqual(visible(status: "a&b", agree: false, sendTag: justAcceptTag), CGFloat(0.5))
        XCTAssertEqual(visible(status: "a%26b", agree: true, sendTag: justAcceptTag), CGFloat(1))
        XCTAssertNotEqual("P1", "p1")
        XCTAssertEqual(visible(status: "P1", agree: true, sendTag: productsReceivedTag), CGFloat(0))
        XCTAssertEqual(visible(status: "p1", agree: true, sendTag: 0), CGFloat(1))
        XCTAssertNotEqual(" bike ", "bike")
        XCTAssertEqual(visible(status: " bike ", agree: false, sendTag: productsReceivedTag), CGFloat(0))
        XCTAssertEqual(visible(status: "bike", agree: true, sendTag: justAcceptTag), CGFloat(1))
        XCTAssertEqual(visible(status: "🙂", agree: true, sendTag: productsReceivedTag), CGFloat(0))
        XCTAssertEqual(visible(status: "🙂", agree: false, sendTag: 0), CGFloat(0.5))

        XCTAssertEqual(chrome(("review" as NSString)).status, "review")
        XCTAssertEqual(chrome(("review" as NSString)).sendTag, productsReceivedTag)
        XCTAssertEqual(visible(status: ("review" as NSString), agree: true, sendTag: productsReceivedTag), CGFloat(0))
        XCTAssertEqual(visible(status: ("closed" as NSString), agree: false, sendTag: justAcceptTag), CGFloat(0.5))
        XCTAssertEqual(visible(status: ("ended" as NSString), agree: true, sendTag: 0), CGFloat(0))
        XCTAssertEqual(chrome(("pending" as NSString)).status, "pending")
        XCTAssertNil(chrome(("pending" as NSString)).sendTag)

        let nonStringStatuses: [Any?] = [
            nil,
            NSNull(),
            NSNumber(value: 0),
            NSNumber(value: 1),
            NSNumber(value: 10.9),
            true,
            false
        ]
        for status in nonStringStatuses {
            XCTAssertEqual(chrome(status).status, "")
            XCTAssertNil(chrome(status).sendTag)
            XCTAssertNil(chrome(status).otherOfferAlpha)
            XCTAssertEqual(visible(status: status, agree: true, sendTag: productsReceivedTag), CGFloat(0))
            XCTAssertEqual(visible(status: status, agree: true, sendTag: 0), CGFloat(1))
            XCTAssertEqual(visible(status: status, agree: false, sendTag: 90440), CGFloat(0.5))
            XCTAssertNil(visible(status: status, agree: nil, sendTag: 0))
        }
        let missingStatus = NSDictionary(dictionary: ["turn_user_id": "peer"])
        XCTAssertEqual(chrome(missingStatus.object(forKey: "status")).status, "")
        XCTAssertEqual(
            visible(status: missingStatus.object(forKey: "status"), agree: true, sendTag: productsReceivedTag),
            CGFloat(0)
        )
        XCTAssertEqual(
            visible(status: missingStatus.object(forKey: "status"), agree: false, sendTag: justAcceptTag),
            CGFloat(0.5)
        )

        let trade = HulaTrade()
        XCTAssertFalse(trade.other_agree)
        XCTAssertEqual(visible(status: "review", agree: trade.other_agree, sendTag: justAcceptTag), CGFloat(0.5))
        XCTAssertEqual(visible(status: "review", agree: trade.other_agree, sendTag: productsReceivedTag), CGFloat(0))
        trade.loadFrom(dict: ["other_agree": NSNull()] as NSDictionary)
        XCTAssertFalse(trade.other_agree)
        trade.loadFrom(dict: ["other_agree": "true"] as NSDictionary)
        XCTAssertFalse(trade.other_agree)
        XCTAssertNil(hide(justAcceptTag))

        let reviewTap = HLDashboardViewController.lobbyTapDestination(tradeMode: "current", status: "review")
        XCTAssertEqual(reviewTap?.storyboardId, "pastTrade")
        let closedTap = HLDashboardViewController.lobbyTapDestination(tradeMode: "current", status: "closed")
        XCTAssertEqual(closedTap?.storyboardId, "barterRoom")
        XCTAssertEqual(
            HLPastTradeViewController.headline(status: "closed").title,
            NSLocalizedString("Trade canceled", comment: "")
        )
        XCTAssertEqual(
            HLDashboardViewController.lobbyListBucket(from: NSDictionary(dictionary: ["status": "ended", "_id": "t"]))?.listStatus,
            "past"
        )
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: productsReceivedTag,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    /// Lobby page (`index == 0`) dims the add-room button at 50 rooms and
    /// badges only the last past trade. Earlier unreads are discarded, not
    /// summed. A last unread that is not greater than 0 stays hidden. The
    /// peer id is not an image URL and is not trimmed or encoded. The
    /// products-received hide is not this step. Do not enable the turn gate.
    func testLobbyPageChromeCapsAddRoomAndKeepsOnlyTheLastPastChat() {
        func lobby(_ maxTrades: Int, _ trades: [NSDictionary], viewerId: String) -> LobbyPageChrome {
            return HLSwappViewController.lobbyPageChrome(
                maxTrades: maxTrades,
                pastTrades: trades,
                viewerId: viewerId
            )
        }

        func assertShell(_ row: LobbyPageChrome, file: StaticString = #file, line: UInt = #line) {
            XCTAssertTrue(row.hidesCurrentChatBadge, file: file, line: line)
            XCTAssertEqual(row.sendAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.otherOfferAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.centralLabelAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.chatButtonAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.remainingAlpha, CGFloat(0), file: file, line: line)
            XCTAssertTrue(row.hidesThreeDots, file: file, line: line)
            XCTAssertEqual(row.currentTradesAlpha, CGFloat(1), file: file, line: line)
            XCTAssertEqual(row.pastTradesAlpha, CGFloat(1), file: file, line: line)
            XCTAssertEqual(row.tradeModeLineAlpha, CGFloat(1), file: file, line: line)
            XCTAssertNotEqual(row.addTradeRoomAlpha, CGFloat(0), file: file, line: line)
        }

        let caps = [Int.min, -1, 0, 3, 49, 50, 51, Int.max]
        for maxTrades in caps {
            let row = lobby(maxTrades, [], viewerId: "me")
            assertShell(row)
            let granted = HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: maxTrades)
            if maxTrades >= 50 {
                XCTAssertFalse(granted)
                XCTAssertEqual(row.addTradeRoomAlpha, CGFloat(0.3))
                XCTAssertNotEqual(row.addTradeRoomAlpha, CGFloat(1))
            } else {
                XCTAssertTrue(granted)
                XCTAssertEqual(row.addTradeRoomAlpha, CGFloat(1))
                XCTAssertNotEqual(row.addTradeRoomAlpha, CGFloat(0.3))
            }
            XCTAssertFalse(row.showsPastChatBadge)
            XCTAssertEqual(row.pastChatCount, 0)
            XCTAssertEqual(row.pastChatPeerId, "")
        }
        XCTAssertEqual(lobby(50, [], viewerId: "me").addTradeRoomAlpha, CGFloat(0.3))
        XCTAssertNotEqual(lobby(50, [], viewerId: "me").addTradeRoomAlpha, CGFloat(0))
        XCTAssertFalse(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 50))
        XCTAssertTrue(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 49))
        XCTAssertTrue(SessionListPolicy.roomsFull(currentCount: 100, maxTrades: 3))
        XCTAssertEqual(lobby(3, [], viewerId: "me").addTradeRoomAlpha, CGFloat(1))

        let earlier: NSDictionary = [
            "owner_id": "a&b",
            "other_id": " bike ",
            "owner_unread": NSNumber(value: 4),
            "other_unread": NSNumber(value: 9),
            "status": "review"
        ]
        let later: NSDictionary = [
            "owner_id": "P1",
            "other_id": "p1",
            "owner_unread": NSNumber(value: 0),
            "other_unread": NSNumber(value: 2),
            "status": " closed "
        ]
        let kept = lobby(49, [earlier, later], viewerId: "a&b")
        assertShell(kept)
        XCTAssertEqual(kept.addTradeRoomAlpha, CGFloat(1))
        XCTAssertTrue(kept.showsPastChatBadge)
        XCTAssertEqual(kept.pastChatCount, 2)
        XCTAssertNotEqual(kept.pastChatCount, 4)
        XCTAssertNotEqual(kept.pastChatCount, 9)
        XCTAssertNotEqual(kept.pastChatCount, 13)
        XCTAssertEqual(kept.pastChatPeerId, "P1")
        XCTAssertNotEqual(kept.pastChatPeerId, "p1")
        XCTAssertNotEqual(kept.pastChatPeerId, " bike ")
        XCTAssertNotEqual(kept.pastChatPeerId, "a&b")
        XCTAssertNotEqual(kept.pastChatPeerId, "a%26b")
        XCTAssertNotEqual(kept.pastChatPeerId, FormFieldPolicy.encoded("a&b"))
        XCTAssertEqual("\(kept.pastChatCount)", "2")
        let laterContext = HLSwappViewController.peerChatContext(from: later, viewerId: "a&b")
        XCTAssertEqual(kept.pastChatCount, laterContext.unread)
        XCTAssertEqual(kept.pastChatPeerId, laterContext.peerId)

        let ownerOfLast = lobby(50, [earlier, later], viewerId: "P1")
        assertShell(ownerOfLast)
        XCTAssertEqual(ownerOfLast.addTradeRoomAlpha, CGFloat(0.3))
        XCTAssertFalse(ownerOfLast.showsPastChatBadge)
        XCTAssertEqual(ownerOfLast.pastChatCount, 0)
        XCTAssertEqual(ownerOfLast.pastChatPeerId, "p1")
        XCTAssertNotEqual(ownerOfLast.pastChatPeerId, "P1")
        XCTAssertNotEqual(ownerOfLast.pastChatCount, 4)

        let otherIdIsNotOwner = lobby(3, [earlier, later], viewerId: "p1")
        XCTAssertTrue(otherIdIsNotOwner.showsPastChatBadge)
        XCTAssertEqual(otherIdIsNotOwner.pastChatCount, 2)
        XCTAssertEqual(otherIdIsNotOwner.pastChatPeerId, "P1")
        XCTAssertNotEqual(otherIdIsNotOwner.pastChatPeerId, "p1")

        let bikeViewer = lobby(3, [earlier, later], viewerId: " bike ")
        XCTAssertEqual(bikeViewer.pastChatCount, 2)
        XCTAssertEqual(bikeViewer.pastChatPeerId, "P1")
        XCTAssertNotEqual(bikeViewer.pastChatCount, 9)
        let trimmedBike = lobby(3, [earlier, later], viewerId: "bike")
        XCTAssertEqual(trimmedBike.pastChatCount, 2)
        XCTAssertEqual(trimmedBike.pastChatPeerId, "P1")
        XCTAssertNotEqual(" bike ", "bike")

        let encodedViewer = lobby(3, [earlier, later], viewerId: "a%26b")
        XCTAssertEqual(encodedViewer.pastChatCount, 2)
        XCTAssertEqual(encodedViewer.pastChatPeerId, "P1")
        XCTAssertNotEqual(encodedViewer.pastChatPeerId, " bike ")
        XCTAssertNotEqual("a&b", "a%26b")

        let firstOnly = lobby(3, [earlier], viewerId: "a&b")
        XCTAssertTrue(firstOnly.showsPastChatBadge)
        XCTAssertEqual(firstOnly.pastChatCount, 4)
        XCTAssertEqual(firstOnly.pastChatPeerId, " bike ")
        XCTAssertNotEqual(firstOnly.pastChatPeerId, "bike")
        let firstAsPeer = lobby(3, [earlier], viewerId: " bike ")
        XCTAssertEqual(firstAsPeer.pastChatCount, 9)
        XCTAssertEqual(firstAsPeer.pastChatPeerId, "a&b")
        XCTAssertNotEqual(firstAsPeer.pastChatPeerId, FormFieldPolicy.encoded("a&b"))

        let summedFirst: NSDictionary = [
            "owner_id": "me",
            "other_id": "first",
            "owner_unread": NSNumber(value: 3),
            "status": "ended"
        ]
        let summedLast: NSDictionary = [
            "owner_id": "me",
            "other_id": "last",
            "owner_unread": NSNumber(value: 4),
            "status": "closed"
        ]
        let summed = lobby(51, [summedFirst, summedLast], viewerId: "me")
        XCTAssertEqual(summed.addTradeRoomAlpha, CGFloat(0.3))
        XCTAssertEqual(summed.pastChatCount, 4)
        XCTAssertNotEqual(summed.pastChatCount, 7)
        XCTAssertEqual(summed.pastChatPeerId, "last")
        XCTAssertNotEqual(summed.pastChatPeerId, "first")

        let positive: NSDictionary = [
            "owner_id": "me",
            "other_id": "early",
            "owner_unread": NSNumber(value: 8),
            "status": "Review"
        ]
        let zeroLast: NSDictionary = [
            "owner_id": "me",
            "other_id": "done",
            "owner_unread": NSNumber(value: 0),
            "status": "review"
        ]
        let hiddenLast = lobby(3, [positive, zeroLast], viewerId: "me")
        XCTAssertFalse(hiddenLast.showsPastChatBadge)
        XCTAssertEqual(hiddenLast.pastChatCount, 0)
        XCTAssertEqual(hiddenLast.pastChatPeerId, "done")
        XCTAssertNotEqual(hiddenLast.pastChatCount, 8)
        XCTAssertEqual(hiddenLast.addTradeRoomAlpha, CGFloat(1))

        let negativeLast: NSDictionary = [
            "owner_id": "me",
            "other_id": "neg",
            "owner_unread": NSNumber(value: -3),
            "status": "🙂"
        ]
        let negative = lobby(3, [positive, negativeLast], viewerId: "me")
        XCTAssertFalse(negative.showsPastChatBadge)
        XCTAssertEqual(negative.pastChatCount, -3)
        XCTAssertNotEqual(negative.pastChatCount, 0)
        XCTAssertEqual(negative.pastChatPeerId, "neg")

        let fractional: NSDictionary = [
            "owner_id": "me",
            "other_id": "frac",
            "owner_unread": NSNumber(value: 10.9),
            "status": "preview"
        ]
        let truncated = lobby(3, [positive, fractional], viewerId: "me")
        XCTAssertTrue(truncated.showsPastChatBadge)
        XCTAssertEqual(truncated.pastChatCount, 10)
        XCTAssertNotEqual(truncated.pastChatCount, 11)
        XCTAssertEqual(truncated.pastChatPeerId, "frac")
        XCTAssertEqual("\(truncated.pastChatCount)", "10")

        let boolLast: NSDictionary = [
            "owner_id": "me",
            "other_id": "bool-peer",
            "owner_unread": true,
            "other_unread": NSNumber(value: 6),
            "status": "pending"
        ]
        let boolRow = lobby(3, [positive, boolLast], viewerId: "me")
        XCTAssertFalse(boolRow.showsPastChatBadge)
        XCTAssertEqual(boolRow.pastChatCount, 0)
        XCTAssertNotEqual(boolRow.pastChatCount, 6)
        XCTAssertNotEqual(boolRow.pastChatCount, 8)
        XCTAssertEqual(boolRow.pastChatPeerId, "bool-peer")

        let wordLast: NSDictionary = [
            "owner_id": "me",
            "other_id": "word",
            "owner_unread": "4",
            "other_unread": NSNumber(value: 5),
            "status": "\n"
        ]
        let wordRow = lobby(3, [positive, wordLast], viewerId: "me")
        XCTAssertFalse(wordRow.showsPastChatBadge)
        XCTAssertEqual(wordRow.pastChatCount, 0)
        XCTAssertNotEqual(wordRow.pastChatCount, 4)
        XCTAssertNotEqual(wordRow.pastChatCount, 5)
        XCTAssertEqual(wordRow.pastChatPeerId, "word")

        let nullUnread: NSDictionary = [
            "owner_id": "me",
            "other_id": "null-peer",
            "owner_unread": NSNull(),
            "status": " "
        ]
        let nullRow = lobby(3, [positive, nullUnread], viewerId: "me")
        XCTAssertFalse(nullRow.showsPastChatBadge)
        XCTAssertEqual(nullRow.pastChatCount, 0)
        XCTAssertEqual(nullRow.pastChatPeerId, "null-peer")

        let missingUnread: NSDictionary = [
            "owner_id": "me",
            "other_id": "missing",
            "status": "ended"
        ]
        let missingRow = lobby(3, [positive, missingUnread], viewerId: "me")
        XCTAssertFalse(missingRow.showsPastChatBadge)
        XCTAssertEqual(missingRow.pastChatCount, 0)
        XCTAssertEqual(missingRow.pastChatPeerId, "missing")
        XCTAssertNotEqual(missingRow.pastChatCount, 8)

        let spacedOwner: NSDictionary = [
            "owner_id": " ",
            "other_id": "\n",
            "owner_unread": NSNumber(value: 1),
            "other_unread": NSNumber(value: 7)
        ]
        let spaceMatch = lobby(3, [positive, spacedOwner], viewerId: " ")
        XCTAssertTrue(spaceMatch.showsPastChatBadge)
        XCTAssertEqual(spaceMatch.pastChatCount, 1)
        XCTAssertEqual(spaceMatch.pastChatPeerId, "\n")
        XCTAssertNotEqual(spaceMatch.pastChatPeerId, " ")
        let spaceMiss = lobby(3, [positive, spacedOwner], viewerId: "")
        XCTAssertEqual(spaceMiss.pastChatCount, 7)
        XCTAssertEqual(spaceMiss.pastChatPeerId, " ")
        XCTAssertNotEqual(spaceMiss.pastChatCount, 1)
        XCTAssertNotEqual(" ", "")
        XCTAssertNotEqual("\n", " ")

        let emojiOwner: NSDictionary = [
            "owner_id": "🙂",
            "other_id": "peer",
            "owner_unread": NSNumber(value: 1),
            "other_unread": NSNumber(value: 2),
            "status": "🙂"
        ]
        let emoji = lobby(3, [positive, emojiOwner], viewerId: "🙂")
        XCTAssertEqual(emoji.pastChatCount, 1)
        XCTAssertEqual(emoji.pastChatPeerId, "peer")
        XCTAssertTrue(emoji.showsPastChatBadge)
        let emojiMiss = lobby(3, [positive, emojiOwner], viewerId: "peer")
        XCTAssertEqual(emojiMiss.pastChatCount, 2)
        XCTAssertEqual(emojiMiss.pastChatPeerId, "🙂")

        let nullOwner: NSDictionary = [
            "other_id": "peer",
            "owner_unread": NSNumber(value: 2),
            "other_unread": NSNumber(value: 8),
            "owner_id": NSNull()
        ]
        let emptyViewer = lobby(3, [positive, nullOwner], viewerId: "")
        XCTAssertEqual(emptyViewer.pastChatCount, 2)
        XCTAssertEqual(emptyViewer.pastChatPeerId, "peer")
        XCTAssertTrue(emptyViewer.showsPastChatBadge)
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, nil))
        let namedViewer = lobby(3, [positive, nullOwner], viewerId: "peer")
        XCTAssertEqual(namedViewer.pastChatCount, 8)
        XCTAssertEqual(namedViewer.pastChatPeerId, "")
        XCTAssertNotEqual(namedViewer.pastChatCount, 2)

        let numericOwner: NSDictionary = [
            "owner_id": NSNumber(value: 1),
            "other_id": "kept",
            "owner_unread": NSNumber(value: 5),
            "other_unread": NSNumber(value: 3)
        ]
        let numeric = lobby(3, [positive, numericOwner], viewerId: "1")
        XCTAssertEqual(numeric.pastChatCount, 3)
        XCTAssertNotEqual(numeric.pastChatCount, 5)
        XCTAssertEqual(numeric.pastChatPeerId, "")
        XCTAssertNotEqual(numeric.pastChatPeerId, "1")
        XCTAssertNotEqual(numeric.pastChatPeerId, "kept")

        let statuses = [
            "", " ", "\n", " \n ",
            "closed", " ended ", "Closed", "Review", "review", "preview",
            "a&b", "a%26b", "P1", "p1", " bike ", "🙂"
        ]
        for status in statuses {
            let row: NSDictionary = [
                "owner_id": "me",
                "other_id": "same",
                "owner_unread": NSNumber(value: 2),
                "status": status
            ]
            let chrome = lobby(49, [positive, row], viewerId: "me")
            XCTAssertEqual(chrome.pastChatCount, 2)
            XCTAssertEqual(chrome.pastChatPeerId, "same")
            XCTAssertEqual(chrome.addTradeRoomAlpha, CGFloat(1))
            XCTAssertTrue(chrome.showsPastChatBadge)
            XCTAssertEqual(chrome.otherOfferAlpha, CGFloat(0))
        }

        XCTAssertNil(HLSwappViewController.productsReceivedOtherOfferAlpha(
            sendTag: 0,
            productsReceivedTag: 90441
        ))
        XCTAssertEqual(
            HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: 90441,
                productsReceivedTag: 90441
            ),
            CGFloat(0)
        )
        XCTAssertEqual(lobby(3, [later], viewerId: "a&b").otherOfferAlpha, CGFloat(0))
        let reviewChrome = HLSwappViewController.bottomBarOfferChrome(
            status: "review",
            turnUserId: "peer",
            viewerId: nil,
            waitingTurnEnabled: false,
            productsReceivedTag: 90441
        )
        XCTAssertEqual(reviewChrome.sendTag, 90441)
        XCTAssertEqual(reviewChrome.sendTitle, NSLocalizedString("I received my stuff", comment: ""))
        XCTAssertNil(HLSwappViewController.bottomBarOfferChrome(
            status: "pending",
            turnUserId: "peer",
            viewerId: nil,
            waitingTurnEnabled: false,
            productsReceivedTag: 90441
        ).sendTag)

        let reviewTap = HLDashboardViewController.lobbyTapDestination(tradeMode: "current", status: "review")
        XCTAssertEqual(reviewTap?.storyboardId, "pastTrade")
        let closedTap = HLDashboardViewController.lobbyTapDestination(tradeMode: "current", status: "closed")
        XCTAssertEqual(closedTap?.storyboardId, "barterRoom")
        XCTAssertEqual(
            HLDashboardViewController.lobbyListBucket(from: NSDictionary(dictionary: ["status": "ended", "_id": "t"]))?.listStatus,
            "past"
        )
        XCTAssertEqual(
            HLPastTradeViewController.headline(status: "closed").title,
            NSLocalizedString("Trade canceled", comment: "")
        )
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: 90441,
            productsReceivedTag: 90441,
            turnGateEnabled: false
        ))
    }

    /// An empty trade room (`index != 0` and `resolvedTrade` is nil) hides
    /// the offer buttons and parks the counterparty at `initialOtherUserX +
    /// 500`. The opening animation had already shown the other offer at `1`
    /// and left the counterparty on screen. The add-room button stays `0`,
    /// not the lobby `1` or `0.3`. Current, past, and the mode line stay `0`.
    /// Both chat badges stay hidden. A later products-received hide can only
    /// force the other offer to `0` again. It does not restore `1`.
    /// `manageCheckMarks(nil)` does not assign a send tag. Do not trim. Do
    /// not case-fold. Do not percent-encode. Do not fold this into the lobby
    /// page.
    func testEmptyTradeRoomHidesOffersAndParksTheCounterparty() {
        let vc = HLSwappViewController()
        let productsReceivedTag = 90441
        let justAcceptTag = 1
        let closeDealTag = 91053
        let openingSend: CGFloat = 1
        let openingOtherOffer: CGFloat = 1
        let openingAddRoom: CGFloat = 0
        let lobbyViewerX: CGFloat = -500

        XCTAssertEqual(vc.kTagProductsReceived, productsReceivedTag)
        XCTAssertEqual(vc.kTagJustAccept, justAcceptTag)
        XCTAssertEqual(vc.kTagCloseDeal, closeDealTag)

        func empty(_ initialOtherUserX: CGFloat) -> EmptyTradeRoomChrome {
            return HLSwappViewController.emptyTradeRoomChrome(
                initialOtherUserX: initialOtherUserX
            )
        }

        func assertShell(_ row: EmptyTradeRoomChrome, initial: CGFloat, file: StaticString = #file, line: UInt = #line) {
            XCTAssertEqual(row.addTradeRoomAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.addTradeRoomAlpha, openingAddRoom, file: file, line: line)
            XCTAssertNotEqual(row.addTradeRoomAlpha, CGFloat(1), file: file, line: line)
            XCTAssertNotEqual(row.addTradeRoomAlpha, CGFloat(0.3), file: file, line: line)
            XCTAssertEqual(row.centralLabelAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.myUserOriginX, CGFloat(0), file: file, line: line)
            XCTAssertNotEqual(row.myUserOriginX, lobbyViewerX, file: file, line: line)
            XCTAssertEqual(row.otherUserOriginX, initial + 500, file: file, line: line)
            XCTAssertNotEqual(row.otherUserOriginX, initial, file: file, line: line)
            XCTAssertNotEqual(row.otherUserOriginX, initial - 500, file: file, line: line)
            XCTAssertEqual(row.sendAlpha, CGFloat(0), file: file, line: line)
            XCTAssertNotEqual(row.sendAlpha, openingSend, file: file, line: line)
            XCTAssertEqual(row.otherOfferAlpha, CGFloat(0), file: file, line: line)
            XCTAssertNotEqual(row.otherOfferAlpha, openingOtherOffer, file: file, line: line)
            XCTAssertEqual(row.chatButtonAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.remainingAlpha, CGFloat(0), file: file, line: line)
            XCTAssertTrue(row.hidesThreeDots, file: file, line: line)
            XCTAssertEqual(row.currentTradesAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.pastTradesAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.tradeModeLineAlpha, CGFloat(0), file: file, line: line)
            XCTAssertTrue(row.hidesCurrentChatBadge, file: file, line: line)
            XCTAssertTrue(row.hidesPastChatBadge, file: file, line: line)
        }

        let initials: [CGFloat] = [0, -500, -12.5, 0.5, 320, 320.5, 500, 100000]
        for initial in initials {
            assertShell(empty(initial), initial: initial)
        }
        let landed = empty(-500)
        XCTAssertEqual(landed.otherUserOriginX, CGFloat(0))
        XCTAssertEqual(landed.otherUserOriginX, landed.myUserOriginX)
        XCTAssertNotEqual(landed.otherUserOriginX, CGFloat(-500))
        let onScreen = empty(320)
        XCTAssertEqual(onScreen.otherUserOriginX, CGFloat(820))
        XCTAssertNotEqual(onScreen.otherUserOriginX, CGFloat(320))
        XCTAssertNotEqual(onScreen.myUserOriginX, CGFloat(320))

        func afterReceipt(_ sendTag: Int, initial: CGFloat = 320) -> CGFloat {
            var alpha = empty(initial).otherOfferAlpha
            if let forced = HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: sendTag,
                productsReceivedTag: productsReceivedTag
            ) {
                alpha = forced
            }
            return alpha
        }

        let tags = [0, justAcceptTag, closeDealTag, 90440, productsReceivedTag, 90442, -1, 43909, Int.max, Int.min]
        for tag in tags {
            XCTAssertEqual(afterReceipt(tag), CGFloat(0))
            XCTAssertNotEqual(afterReceipt(tag), openingOtherOffer)
            XCTAssertNotEqual(afterReceipt(tag, initial: -12.5), openingOtherOffer)
        }
        XCTAssertEqual(
            HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: productsReceivedTag,
                productsReceivedTag: productsReceivedTag
            ),
            CGFloat(0)
        )
        XCTAssertNil(HLSwappViewController.productsReceivedOtherOfferAlpha(
            sendTag: justAcceptTag,
            productsReceivedTag: productsReceivedTag
        ))
        XCTAssertNil(HLSwappViewController.productsReceivedOtherOfferAlpha(
            sendTag: closeDealTag,
            productsReceivedTag: productsReceivedTag
        ))
        XCTAssertNil(HLSwappViewController.productsReceivedOtherOfferAlpha(
            sendTag: 0,
            productsReceivedTag: productsReceivedTag
        ))
        XCTAssertEqual(afterReceipt(justAcceptTag), empty(0).otherOfferAlpha)
        XCTAssertEqual(afterReceipt(productsReceivedTag), empty(500).otherOfferAlpha)

        let unread: NSDictionary = [
            "owner_id": "a&b",
            "other_id": " bike ",
            "owner_unread": NSNumber(value: 4),
            "other_unread": NSNumber(value: 9),
            "status": "review"
        ]
        let lobbyOpen = HLSwappViewController.lobbyPageChrome(
            maxTrades: 3,
            pastTrades: [unread],
            viewerId: "a&b"
        )
        XCTAssertEqual(lobbyOpen.addTradeRoomAlpha, CGFloat(1))
        XCTAssertEqual(lobbyOpen.currentTradesAlpha, CGFloat(1))
        XCTAssertEqual(lobbyOpen.pastTradesAlpha, CGFloat(1))
        XCTAssertEqual(lobbyOpen.tradeModeLineAlpha, CGFloat(1))
        XCTAssertTrue(lobbyOpen.showsPastChatBadge)
        XCTAssertEqual(lobbyOpen.pastChatCount, 4)
        XCTAssertEqual(lobbyOpen.pastChatPeerId, " bike ")
        XCTAssertNotEqual(lobbyOpen.pastChatPeerId, "bike")
        XCTAssertNotEqual(lobbyOpen.pastChatPeerId, "a&b")
        XCTAssertNotEqual(lobbyOpen.pastChatPeerId, "a%26b")
        XCTAssertNotEqual(lobbyOpen.addTradeRoomAlpha, empty(320).addTradeRoomAlpha)
        XCTAssertNotEqual(lobbyOpen.currentTradesAlpha, empty(320).currentTradesAlpha)
        XCTAssertTrue(empty(320).hidesPastChatBadge)

        let lobbyCap = HLSwappViewController.lobbyPageChrome(
            maxTrades: 50,
            pastTrades: [unread],
            viewerId: "a&b"
        )
        XCTAssertEqual(lobbyCap.addTradeRoomAlpha, CGFloat(0.3))
        XCTAssertNotEqual(lobbyCap.addTradeRoomAlpha, empty(50).addTradeRoomAlpha)
        XCTAssertEqual(empty(50).addTradeRoomAlpha, CGFloat(0))
        XCTAssertFalse(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 50))
        XCTAssertTrue(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 49))
        XCTAssertTrue(SessionListPolicy.roomsFull(currentCount: 100, maxTrades: 3))
        XCTAssertEqual(empty(3).addTradeRoomAlpha, CGFloat(0))
        XCTAssertNotEqual(empty(3).addTradeRoomAlpha, lobbyOpen.addTradeRoomAlpha)

        let peer = HLSwappViewController.peerChatContext(from: unread, viewerId: "a&b")
        XCTAssertEqual(peer.peerId, " bike ")
        XCTAssertEqual(peer.unread, 4)
        XCTAssertNotEqual(peer.peerId, "bike")
        XCTAssertNotEqual("a&b", "a%26b")
        XCTAssertNotEqual("a&b", FormFieldPolicy.encoded("a&b"))
        XCTAssertNotEqual("P1", "p1")
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        let encodedViewer = HLSwappViewController.peerChatContext(from: unread, viewerId: "a%26b")
        XCTAssertNotEqual(encodedViewer.peerId, " bike ")
        XCTAssertEqual(encodedViewer.unread, 9)
        let caseViewer = HLSwappViewController.peerChatContext(
            from: [
                "owner_id": "P1",
                "other_id": "p1",
                "owner_unread": NSNumber(value: 1),
                "other_unread": NSNumber(value: 2)
            ],
            viewerId: "p1"
        )
        XCTAssertEqual(caseViewer.peerId, "P1")
        XCTAssertNotEqual(caseViewer.peerId, "p1")
        XCTAssertEqual(caseViewer.unread, 2)

        func offer(_ status: Any?, turn: Any? = "peer") -> BottomBarOfferChrome {
            return HLSwappViewController.bottomBarOfferChrome(
                status: status,
                turnUserId: turn,
                viewerId: nil,
                waitingTurnEnabled: false,
                productsReceivedTag: productsReceivedTag
            )
        }

        let statuses: [Any?] = [
            "review", "closed", "ended", "pending",
            " ", "\n", " closed ", "Closed", "Review", "preview",
            "a&b", "a%26b", "P1", "p1", " bike ", "🙂",
            "", NSNull(), NSNumber(value: 1), true
        ]
        let baseline = empty(320)
        for status in statuses {
            let row = empty(320)
            XCTAssertEqual(row.addTradeRoomAlpha, baseline.addTradeRoomAlpha)
            XCTAssertEqual(row.otherOfferAlpha, baseline.otherOfferAlpha)
            XCTAssertEqual(row.sendAlpha, baseline.sendAlpha)
            XCTAssertEqual(row.otherUserOriginX, baseline.otherUserOriginX)
            XCTAssertEqual(row.myUserOriginX, baseline.myUserOriginX)
            XCTAssertEqual(row.currentTradesAlpha, baseline.currentTradesAlpha)
            XCTAssertTrue(row.hidesPastChatBadge)
            XCTAssertTrue(row.hidesCurrentChatBadge)
            let chrome = offer(status)
            if let text = status as? String {
                XCTAssertEqual(chrome.status, text)
            } else {
                XCTAssertEqual(chrome.status, "")
            }
        }
        XCTAssertEqual(offer("review").sendTag, productsReceivedTag)
        XCTAssertEqual(offer("review").sendTitle, NSLocalizedString("I received my stuff", comment: ""))
        XCTAssertEqual(offer("review").otherOfferAlpha, CGFloat(0))
        XCTAssertNil(offer("pending").sendTag)
        XCTAssertNil(offer("pending").otherOfferAlpha)
        XCTAssertFalse(offer("pending").hidesSend)
        XCTAssertEqual(offer("closed").otherOfferAlpha, CGFloat(0))
        XCTAssertTrue(offer("closed").hidesSend)
        XCTAssertNil(offer(" closed ").sendTag)
        XCTAssertNil(offer("Closed").otherOfferAlpha)
        XCTAssertNil(offer("a&b").otherOfferAlpha)
        XCTAssertNil(offer("a%26b").otherOfferAlpha)
        XCTAssertNotEqual(offer("a&b").status, offer("a%26b").status)
        XCTAssertNotEqual(offer("P1").status, offer("p1").status)
        XCTAssertNotEqual(offer(" bike ").status, "bike")
        XCTAssertEqual(offer("🙂").status, "🙂")
        let agreedPending = HLSwappViewController.otherAgreeOverlay(otherAgree: true, status: "pending")
        XCTAssertEqual(agreedPending.otherOfferAlpha, CGFloat(1))
        XCTAssertNotEqual(agreedPending.otherOfferAlpha, empty(320).otherOfferAlpha)
        let disagreedReview = HLSwappViewController.otherAgreeOverlay(otherAgree: false, status: "review")
        XCTAssertEqual(disagreedReview.otherOfferAlpha, CGFloat(0.5))
        XCTAssertNotEqual(disagreedReview.otherOfferAlpha, empty(320).otherOfferAlpha)

        let room: NSDictionary = [
            "_id": "t",
            "status": "review",
            "owner_id": "a&b",
            "other_id": "P1",
            "turn_user_id": "peer"
        ]
        XCTAssertNil(DashboardTradeSelection.resolvedTrade(
            currentTrade: nil,
            currentIndex: 0,
            trades: []
        ))
        XCTAssertNil(DashboardTradeSelection.resolvedTrade(
            currentTrade: nil,
            currentIndex: 1,
            trades: [room]
        ))
        XCTAssertNil(DashboardTradeSelection.resolvedTrade(
            currentTrade: nil,
            currentIndex: -1,
            trades: [room]
        ))
        XCTAssertNil(DashboardTradeSelection.resolvedTrade(
            currentTrade: nil,
            currentIndex: Int.max,
            trades: [room]
        ))
        let present = DashboardTradeSelection.resolvedTrade(
            currentTrade: nil,
            currentIndex: 0,
            trades: [room]
        )
        XCTAssertNotNil(present)
        XCTAssertEqual(DashboardTradeSelection.tradeId(from: present!), "t")
        let snapshot = DashboardTradeSelection.resolvedTrade(
            currentTrade: room,
            currentIndex: 9,
            trades: []
        )
        if let snapshot = snapshot {
            XCTAssertTrue(snapshot === room)
        } else {
            XCTFail("expected the tap snapshot when the list is empty")
        }
        XCTAssertEqual(offer(snapshot?.object(forKey: "status")).sendTag, productsReceivedTag)
        XCTAssertEqual(offer("pending", turn: room.object(forKey: "turn_user_id")).status, "pending")
        XCTAssertNil(offer("pending", turn: room.object(forKey: "turn_user_id")).otherOfferAlpha)
        XCTAssertEqual(empty(0).otherOfferAlpha, CGFloat(0))

        let reviewTap = HLDashboardViewController.lobbyTapDestination(tradeMode: "current", status: "review")
        XCTAssertEqual(reviewTap?.storyboardId, "pastTrade")
        let closedTap = HLDashboardViewController.lobbyTapDestination(tradeMode: "current", status: "closed")
        XCTAssertEqual(closedTap?.storyboardId, "barterRoom")
        XCTAssertEqual(
            HLDashboardViewController.lobbyListBucket(from: NSDictionary(dictionary: ["status": "ended", "_id": "t"]))?.listStatus,
            "past"
        )
        XCTAssertEqual(
            HLPastTradeViewController.headline(status: "closed").title,
            NSLocalizedString("Trade canceled", comment: "")
        )
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: productsReceivedTag,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    /// The trade-room opening animation (`index != 0`) runs before the page
    /// controller lookup. The counterparty stays at `viewWidth -
    /// otherUserWidth`, the value stored in `initialOtherUserX`. It does not
    /// add `500`. Send and the other offer are `1`. The add-room button is
    /// `0`, not the lobby `1` or `0.3`. The viewer stays at x `0`, not
    /// `-500`. With no `HLSwappPageViewController` child, the empty-room
    /// helper does not run, so those `1`s stay unless the leftover send tag
    /// is `90441`, which forces only the other offer to `0`. A nil receipt
    /// hide does not change `1`. The empty room is the inverse: its other
    /// offer is already `0`, and a nil hide cannot restore `1`. Do not trim.
    /// Do not case-fold. Do not percent-encode. Do not fold this into the
    /// empty room.
    func testTradeRoomOpeningKeepsOffersVisibleWithoutAPageController() {
        let vc = HLSwappViewController()
        let productsReceivedTag = 90441
        let justAcceptTag = 1
        let closeDealTag = 91053
        let lobbyViewerX: CGFloat = -500
        let emptyOffset: CGFloat = 500

        XCTAssertEqual(vc.kTagProductsReceived, productsReceivedTag)
        XCTAssertEqual(vc.kTagJustAccept, justAcceptTag)
        XCTAssertEqual(vc.kTagCloseDeal, closeDealTag)

        func opening(_ viewWidth: CGFloat, _ otherWidth: CGFloat) -> TradeRoomOpeningChrome {
            return HLSwappViewController.tradeRoomOpeningChrome(
                viewWidth: viewWidth,
                otherUserWidth: otherWidth
            )
        }

        func assertShell(
            _ row: TradeRoomOpeningChrome,
            viewWidth: CGFloat,
            otherWidth: CGFloat,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let counterparty = viewWidth - otherWidth
            XCTAssertEqual(row.initialOtherUserX, counterparty, file: file, line: line)
            XCTAssertEqual(row.otherUserOriginX, counterparty, file: file, line: line)
            XCTAssertEqual(row.otherUserOriginX, row.initialOtherUserX, file: file, line: line)
            XCTAssertNotEqual(row.otherUserOriginX, counterparty + emptyOffset, file: file, line: line)
            XCTAssertNotEqual(row.otherUserOriginX, counterparty - emptyOffset, file: file, line: line)
            XCTAssertEqual(row.centralLabelAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.myUserOriginX, CGFloat(0), file: file, line: line)
            XCTAssertNotEqual(row.myUserOriginX, lobbyViewerX, file: file, line: line)
            XCTAssertEqual(row.sendAlpha, CGFloat(1), file: file, line: line)
            XCTAssertEqual(row.otherOfferAlpha, CGFloat(1), file: file, line: line)
            XCTAssertEqual(row.addTradeRoomAlpha, CGFloat(0), file: file, line: line)
            XCTAssertNotEqual(row.addTradeRoomAlpha, CGFloat(1), file: file, line: line)
            XCTAssertNotEqual(row.addTradeRoomAlpha, CGFloat(0.3), file: file, line: line)
            XCTAssertEqual(row.currentTradesAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.pastTradesAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.tradeModeLineAlpha, CGFloat(0), file: file, line: line)
            XCTAssertTrue(row.hidesPastChatBadge, file: file, line: line)
            XCTAssertTrue(row.hidesThreeDots, file: file, line: line)
            XCTAssertNil(row.chatButtonAlpha, file: file, line: line)
            XCTAssertNil(row.remainingAlpha, file: file, line: line)
            XCTAssertNil(row.hidesCurrentChatBadge, file: file, line: line)
            XCTAssertNil(row.sendTag, file: file, line: line)
        }

        let widths: [(CGFloat, CGFloat)] = [
            (0, 0),
            (0, 500),
            (0.5, 0),
            (-12.5, 7.5),
            (80, 320),
            (100, 100.5),
            (320, 0),
            (320, 80),
            (320, 320),
            (320.5, 0),
            (320.5, 40.25),
            (500, 0),
            (-500, -500),
            (100000, 0.5)
        ]
        for pair in widths {
            assertShell(opening(pair.0, pair.1), viewWidth: pair.0, otherWidth: pair.1)
        }

        let onScreen = opening(320, 80)
        XCTAssertEqual(onScreen.otherUserOriginX, CGFloat(240))
        XCTAssertEqual(onScreen.initialOtherUserX, CGFloat(240))
        XCTAssertNotEqual(onScreen.otherUserOriginX, CGFloat(740))
        XCTAssertNotEqual(onScreen.otherUserOriginX, CGFloat(820))
        let fractional = opening(320.5, 40.25)
        XCTAssertEqual(fractional.otherUserOriginX, CGFloat(280.25))
        XCTAssertNotEqual(fractional.otherUserOriginX, CGFloat(780.25))
        let widerPeer = opening(80, 320)
        XCTAssertEqual(widerPeer.otherUserOriginX, CGFloat(-240))
        XCTAssertNotEqual(widerPeer.otherUserOriginX, CGFloat(240))
        let landedOnViewer = opening(0, 0)
        XCTAssertEqual(landedOnViewer.otherUserOriginX, CGFloat(0))
        XCTAssertEqual(landedOnViewer.otherUserOriginX, landedOnViewer.myUserOriginX)
        let equalWidths = opening(320, 320)
        XCTAssertEqual(equalWidths.otherUserOriginX, equalWidths.myUserOriginX)
        XCTAssertEqual(equalWidths.otherUserOriginX, CGFloat(0))
        let negativeStored = opening(0, 500)
        XCTAssertEqual(negativeStored.initialOtherUserX, CGFloat(-500))
        XCTAssertEqual(negativeStored.otherUserOriginX, CGFloat(-500))
        XCTAssertNotEqual(negativeStored.otherUserOriginX, CGFloat(0))
        XCTAssertNotEqual(negativeStored.myUserOriginX, CGFloat(-500))

        let parked = HLSwappViewController.emptyTradeRoomChrome(
            initialOtherUserX: onScreen.initialOtherUserX
        )
        XCTAssertEqual(parked.otherUserOriginX, onScreen.initialOtherUserX + emptyOffset)
        XCTAssertEqual(parked.otherUserOriginX, CGFloat(740))
        XCTAssertNotEqual(parked.otherUserOriginX, onScreen.otherUserOriginX)
        XCTAssertEqual(parked.sendAlpha, CGFloat(0))
        XCTAssertEqual(parked.otherOfferAlpha, CGFloat(0))
        XCTAssertNotEqual(parked.sendAlpha, onScreen.sendAlpha)
        XCTAssertNotEqual(parked.otherOfferAlpha, onScreen.otherOfferAlpha)
        XCTAssertEqual(parked.chatButtonAlpha, CGFloat(0))
        XCTAssertNotNil(parked.chatButtonAlpha)
        XCTAssertNil(onScreen.chatButtonAlpha)
        XCTAssertTrue(parked.hidesCurrentChatBadge)
        XCTAssertNil(onScreen.hidesCurrentChatBadge)
        XCTAssertEqual(parked.addTradeRoomAlpha, onScreen.addTradeRoomAlpha)
        XCTAssertEqual(parked.myUserOriginX, onScreen.myUserOriginX)
        let parkedNegative = HLSwappViewController.emptyTradeRoomChrome(
            initialOtherUserX: negativeStored.initialOtherUserX
        )
        XCTAssertEqual(parkedNegative.otherUserOriginX, CGFloat(0))
        XCTAssertEqual(parkedNegative.otherUserOriginX, parkedNegative.myUserOriginX)
        XCTAssertNotEqual(parkedNegative.otherUserOriginX, negativeStored.otherUserOriginX)

        func otherOffer(
            hasPageController: Bool,
            tradeResolved: Bool,
            sendTag: Int,
            shell: TradeRoomOpeningChrome
        ) -> CGFloat {
            var alpha = shell.otherOfferAlpha
            if hasPageController && !tradeResolved {
                alpha = HLSwappViewController.emptyTradeRoomChrome(
                    initialOtherUserX: shell.initialOtherUserX
                ).otherOfferAlpha
            }
            if let forced = HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: sendTag,
                productsReceivedTag: productsReceivedTag
            ) {
                alpha = forced
            }
            return alpha
        }

        func sendAlpha(hasPageController: Bool, tradeResolved: Bool, shell: TradeRoomOpeningChrome) -> CGFloat {
            if hasPageController && !tradeResolved {
                return HLSwappViewController.emptyTradeRoomChrome(
                    initialOtherUserX: shell.initialOtherUserX
                ).sendAlpha
            }
            return shell.sendAlpha
        }

        let keepTags = [0, justAcceptTag, closeDealTag, 90440, 90442, -1, 43909, Int.max, Int.min]
        for tag in keepTags {
            XCTAssertEqual(otherOffer(hasPageController: false, tradeResolved: false, sendTag: tag, shell: onScreen), CGFloat(1))
            XCTAssertEqual(otherOffer(hasPageController: false, tradeResolved: true, sendTag: tag, shell: fractional), CGFloat(1))
            XCTAssertEqual(sendAlpha(hasPageController: false, tradeResolved: false, shell: onScreen), CGFloat(1))
            XCTAssertNil(HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: tag,
                productsReceivedTag: productsReceivedTag
            ))
            XCTAssertEqual(otherOffer(hasPageController: true, tradeResolved: false, sendTag: tag, shell: onScreen), CGFloat(0))
            XCTAssertEqual(sendAlpha(hasPageController: true, tradeResolved: false, shell: onScreen), CGFloat(0))
            XCTAssertNotEqual(
                otherOffer(hasPageController: false, tradeResolved: false, sendTag: tag, shell: onScreen),
                otherOffer(hasPageController: true, tradeResolved: false, sendTag: tag, shell: onScreen)
            )
        }
        XCTAssertEqual(
            otherOffer(hasPageController: false, tradeResolved: false, sendTag: productsReceivedTag, shell: onScreen),
            CGFloat(0)
        )
        XCTAssertEqual(
            sendAlpha(hasPageController: false, tradeResolved: false, shell: onScreen),
            CGFloat(1)
        )
        XCTAssertEqual(
            otherOffer(hasPageController: true, tradeResolved: false, sendTag: productsReceivedTag, shell: negativeStored),
            CGFloat(0)
        )
        XCTAssertEqual(
            HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: productsReceivedTag,
                productsReceivedTag: productsReceivedTag
            ),
            CGFloat(0)
        )
        XCTAssertNotEqual(
            otherOffer(hasPageController: false, tradeResolved: false, sendTag: justAcceptTag, shell: onScreen),
            otherOffer(hasPageController: false, tradeResolved: false, sendTag: productsReceivedTag, shell: onScreen)
        )

        let lobbyOpen = HLSwappViewController.lobbyPageChrome(
            maxTrades: 3,
            pastTrades: [],
            viewerId: "a&b"
        )
        XCTAssertEqual(lobbyOpen.addTradeRoomAlpha, CGFloat(1))
        XCTAssertEqual(lobbyOpen.sendAlpha, CGFloat(0))
        XCTAssertEqual(lobbyOpen.currentTradesAlpha, CGFloat(1))
        XCTAssertEqual(lobbyOpen.pastTradesAlpha, CGFloat(1))
        XCTAssertEqual(lobbyOpen.tradeModeLineAlpha, CGFloat(1))
        XCTAssertNotEqual(lobbyOpen.addTradeRoomAlpha, onScreen.addTradeRoomAlpha)
        XCTAssertNotEqual(lobbyOpen.sendAlpha, onScreen.sendAlpha)
        XCTAssertNotEqual(lobbyOpen.currentTradesAlpha, onScreen.currentTradesAlpha)
        XCTAssertFalse(lobbyOpen.showsPastChatBadge)
        XCTAssertTrue(onScreen.hidesPastChatBadge)
        let lobbyCap = HLSwappViewController.lobbyPageChrome(
            maxTrades: 50,
            pastTrades: [],
            viewerId: "a&b"
        )
        XCTAssertEqual(lobbyCap.addTradeRoomAlpha, CGFloat(0.3))
        XCTAssertNotEqual(lobbyCap.addTradeRoomAlpha, onScreen.addTradeRoomAlpha)
        XCTAssertEqual(opening(50, 0).addTradeRoomAlpha, CGFloat(0))
        XCTAssertFalse(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 50))
        XCTAssertTrue(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 49))
        XCTAssertEqual(opening(49, 0).addTradeRoomAlpha, CGFloat(0))
        XCTAssertTrue(SessionListPolicy.roomsFull(currentCount: 100, maxTrades: 3))
        XCTAssertEqual(opening(3, 0).addTradeRoomAlpha, CGFloat(0))

        let unread: NSDictionary = [
            "owner_id": "a&b",
            "other_id": " bike ",
            "owner_unread": NSNumber(value: 4),
            "other_unread": NSNumber(value: 9),
            "status": "review"
        ]
        let withUnread = opening(320, 80)
        XCTAssertEqual(withUnread.otherOfferAlpha, onScreen.otherOfferAlpha)
        XCTAssertEqual(withUnread.sendAlpha, onScreen.sendAlpha)
        XCTAssertEqual(withUnread.otherUserOriginX, onScreen.otherUserOriginX)
        XCTAssertTrue(withUnread.hidesPastChatBadge)
        XCTAssertNil(withUnread.hidesCurrentChatBadge)
        let lobbyUnread = HLSwappViewController.lobbyPageChrome(
            maxTrades: 3,
            pastTrades: [unread],
            viewerId: "a&b"
        )
        XCTAssertTrue(lobbyUnread.showsPastChatBadge)
        XCTAssertEqual(lobbyUnread.pastChatCount, 4)
        XCTAssertEqual(lobbyUnread.pastChatPeerId, " bike ")
        XCTAssertNotEqual(lobbyUnread.pastChatPeerId, "bike")
        XCTAssertNotEqual(lobbyUnread.pastChatPeerId, "a%26b")
        let peer = HLSwappViewController.peerChatContext(from: unread, viewerId: "a&b")
        XCTAssertEqual(peer.peerId, " bike ")
        XCTAssertEqual(peer.unread, 4)
        XCTAssertNotEqual(peer.peerId, "bike")
        XCTAssertNotEqual("a&b", "a%26b")
        XCTAssertNotEqual("a&b", FormFieldPolicy.encoded("a&b"))
        XCTAssertNotEqual("P1", "p1")
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )
        let encodedViewer = HLSwappViewController.peerChatContext(from: unread, viewerId: "a%26b")
        XCTAssertNotEqual(encodedViewer.peerId, " bike ")
        XCTAssertEqual(encodedViewer.unread, 9)
        let caseViewer = HLSwappViewController.peerChatContext(
            from: [
                "owner_id": "P1",
                "other_id": "p1",
                "owner_unread": NSNumber(value: 1),
                "other_unread": NSNumber(value: 2)
            ],
            viewerId: "p1"
        )
        XCTAssertEqual(caseViewer.peerId, "P1")
        XCTAssertNotEqual(caseViewer.peerId, "p1")
        XCTAssertEqual(caseViewer.unread, 2)
        XCTAssertEqual(opening(320, 80).otherUserOriginX, onScreen.otherUserOriginX)

        func offer(_ status: Any?, turn: Any? = "peer") -> BottomBarOfferChrome {
            return HLSwappViewController.bottomBarOfferChrome(
                status: status,
                turnUserId: turn,
                viewerId: nil,
                waitingTurnEnabled: false,
                productsReceivedTag: productsReceivedTag
            )
        }

        let statuses: [Any?] = [
            "review", "closed", "ended", "pending",
            " ", "\n", " closed ", "Closed", "Review", "preview",
            "a&b", "a%26b", "P1", "p1", " bike ", "🙂",
            "", NSNull(), NSNumber(value: 1), true
        ]
        for status in statuses {
            let row = opening(320, 80)
            XCTAssertEqual(row.sendAlpha, onScreen.sendAlpha)
            XCTAssertEqual(row.otherOfferAlpha, onScreen.otherOfferAlpha)
            XCTAssertEqual(row.otherUserOriginX, onScreen.otherUserOriginX)
            XCTAssertEqual(row.addTradeRoomAlpha, onScreen.addTradeRoomAlpha)
            XCTAssertNil(row.sendTag)
            XCTAssertTrue(row.hidesPastChatBadge)
            let chrome = offer(status)
            if let text = status as? String {
                XCTAssertEqual(chrome.status, text)
            } else {
                XCTAssertEqual(chrome.status, "")
            }
        }
        XCTAssertEqual(offer("review").sendTag, productsReceivedTag)
        XCTAssertEqual(offer("review").otherOfferAlpha, CGFloat(0))
        XCTAssertNil(offer("pending").sendTag)
        XCTAssertNil(offer("pending").otherOfferAlpha)
        XCTAssertFalse(offer("pending").hidesSend)
        XCTAssertEqual(offer("closed").otherOfferAlpha, CGFloat(0))
        XCTAssertTrue(offer("closed").hidesSend)
        XCTAssertNil(offer(" closed ").sendTag)
        XCTAssertNil(offer("a&b").otherOfferAlpha)
        XCTAssertNotEqual(offer("a&b").status, offer("a%26b").status)
        XCTAssertNotEqual(offer("P1").status, offer("p1").status)
        XCTAssertNotEqual(offer(" bike ").status, "bike")
        XCTAssertEqual(offer("🙂").status, "🙂")
        XCTAssertEqual(onScreen.otherOfferAlpha, CGFloat(1))
        XCTAssertNotEqual(onScreen.otherOfferAlpha, offer("review").otherOfferAlpha)

        XCTAssertNil(DashboardTradeSelection.resolvedTrade(
            currentTrade: nil,
            currentIndex: 0,
            trades: []
        ))
        let room: NSDictionary = [
            "_id": "t",
            "status": "pending",
            "owner_id": "a&b",
            "other_id": "P1"
        ]
        let present = DashboardTradeSelection.resolvedTrade(
            currentTrade: nil,
            currentIndex: 0,
            trades: [room]
        )
        XCTAssertNotNil(present)
        let keptSnapshot = DashboardTradeSelection.resolvedTrade(
            currentTrade: room,
            currentIndex: 9,
            trades: []
        )
        if let keptSnapshot = keptSnapshot {
            XCTAssertTrue(keptSnapshot === room)
        } else {
            XCTFail("expected the tap snapshot when the list is empty")
        }
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: nil,
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: nil,
            viewerId: "a&b",
            buttonTag: productsReceivedTag,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    func testResolvedTradeAfterOpeningOverwritesOnlyAssignedOfferFields() {
        let vc = HLSwappViewController()
        let productsReceivedTag = 90441
        let justAcceptTag = 1
        let closeDealTag = 91053
        let acceptTitle = NSLocalizedString("Accept", comment: "")
        let receiptTitle = NSLocalizedString("I received my stuff", comment: "")
        let emptyOffset: CGFloat = 500
        let lobbyViewerX: CGFloat = -500

        XCTAssertEqual(vc.kTagProductsReceived, productsReceivedTag)
        XCTAssertEqual(vc.kTagJustAccept, justAcceptTag)
        XCTAssertEqual(vc.kTagCloseDeal, closeDealTag)
        XCTAssertEqual(HulaConstants.cancel_status, "closed")
        XCTAssertEqual(HulaConstants.end_status, "ended")
        XCTAssertEqual(HulaConstants.review_status, "review")
        XCTAssertEqual(HulaConstants.pending_status, "pending")

        func resolved(
            _ viewWidth: CGFloat,
            _ otherWidth: CGFloat,
            status: Any?,
            turn: Any? = "peer",
            viewer: String? = nil,
            waiting: Bool = false,
            tag: Int = 90441
        ) -> ResolvedTradeAfterOpening {
            let opening = HLSwappViewController.tradeRoomOpeningChrome(
                viewWidth: viewWidth,
                otherUserWidth: otherWidth
            )
            return HLSwappViewController.resolvedTradeAfterOpening(
                opening: opening,
                status: status,
                turnUserId: turn,
                viewerId: viewer,
                waitingTurnEnabled: waiting,
                productsReceivedTag: tag
            )
        }

        func otherAfterReceipt(
            _ row: ResolvedTradeAfterOpening,
            leftoverTag: Int,
            file: StaticString = #file,
            line: UInt = #line
        ) -> CGFloat {
            let tag = row.offer.sendTag ?? leftoverTag
            if row.offer.sendTag == nil {
                XCTAssertEqual(tag, leftoverTag, file: file, line: line)
            }
            var alpha = row.otherOfferAlpha
            if let forced = HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: tag,
                productsReceivedTag: productsReceivedTag
            ) {
                alpha = forced
            }
            return alpha
        }

        func assertOpeningShell(
            _ row: ResolvedTradeAfterOpening,
            viewWidth: CGFloat,
            otherWidth: CGFloat,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let counterparty = viewWidth - otherWidth
            XCTAssertEqual(row.opening.initialOtherUserX, counterparty, file: file, line: line)
            XCTAssertEqual(row.opening.otherUserOriginX, counterparty, file: file, line: line)
            XCTAssertEqual(row.opening.myUserOriginX, CGFloat(0), file: file, line: line)
            XCTAssertNotEqual(row.opening.myUserOriginX, lobbyViewerX, file: file, line: line)
            XCTAssertNotEqual(row.opening.otherUserOriginX, counterparty + emptyOffset, file: file, line: line)
            XCTAssertNotEqual(row.opening.otherUserOriginX, counterparty - emptyOffset, file: file, line: line)
            XCTAssertEqual(row.opening.addTradeRoomAlpha, CGFloat(0), file: file, line: line)
            XCTAssertNotEqual(row.opening.addTradeRoomAlpha, CGFloat(1), file: file, line: line)
            XCTAssertNotEqual(row.opening.addTradeRoomAlpha, CGFloat(0.3), file: file, line: line)
            XCTAssertEqual(row.opening.currentTradesAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.opening.pastTradesAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.opening.tradeModeLineAlpha, CGFloat(0), file: file, line: line)
            XCTAssertTrue(row.opening.hidesPastChatBadge, file: file, line: line)
            XCTAssertTrue(row.opening.hidesThreeDots, file: file, line: line)
            XCTAssertEqual(row.opening.sendAlpha, CGFloat(1), file: file, line: line)
            XCTAssertEqual(row.opening.otherOfferAlpha, CGFloat(1), file: file, line: line)
            XCTAssertEqual(row.opening.centralLabelAlpha, CGFloat(0), file: file, line: line)
            XCTAssertNil(row.opening.chatButtonAlpha, file: file, line: line)
            XCTAssertNil(row.opening.remainingAlpha, file: file, line: line)
            XCTAssertNil(row.opening.hidesCurrentChatBadge, file: file, line: line)
            XCTAssertNil(row.opening.sendTag, file: file, line: line)
        }

        func expectAccept(
            _ row: ResolvedTradeAfterOpening,
            status: String,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            assertOpeningShell(row, viewWidth: 320, otherWidth: 80, file: file, line: line)
            XCTAssertEqual(row.offer.status, status, file: file, line: line)
            XCTAssertFalse(row.offer.hidesSend, file: file, line: line)
            XCTAssertEqual(row.sendAlpha, row.opening.sendAlpha, file: file, line: line)
            XCTAssertEqual(row.sendAlpha, CGFloat(1), file: file, line: line)
            XCTAssertNil(row.offer.otherOfferAlpha, file: file, line: line)
            XCTAssertEqual(row.otherOfferAlpha, row.opening.otherOfferAlpha, file: file, line: line)
            XCTAssertEqual(row.otherOfferAlpha, CGFloat(1), file: file, line: line)
            XCTAssertNil(row.offer.centralLabelAlpha, file: file, line: line)
            XCTAssertEqual(row.centralLabelAlpha, row.opening.centralLabelAlpha, file: file, line: line)
            XCTAssertEqual(row.centralLabelAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.offer.remainingAlpha, CGFloat(0), file: file, line: line)
            XCTAssertNil(row.opening.remainingAlpha, file: file, line: line)
            XCTAssertEqual(row.offer.hidesThreeDots, false, file: file, line: line)
            XCTAssertFalse(row.hidesThreeDots, file: file, line: line)
            XCTAssertTrue(row.opening.hidesThreeDots, file: file, line: line)
            XCTAssertEqual(row.offer.sendTitle, acceptTitle, file: file, line: line)
            XCTAssertNotEqual(row.offer.sendTitle, receiptTitle, file: file, line: line)
            XCTAssertNil(row.offer.sendTag, file: file, line: line)
            XCTAssertNotEqual(row.offer.sendTag, justAcceptTag, file: file, line: line)
            XCTAssertNotEqual(row.offer.sendTag, closeDealTag, file: file, line: line)
            XCTAssertNotEqual(row.offer.sendTag, productsReceivedTag, file: file, line: line)
            XCTAssertTrue(row.offer.showsAccept, file: file, line: line)
            XCTAssertFalse(row.offer.showsWaiting, file: file, line: line)
            XCTAssertNil(row.opening.chatButtonAlpha, file: file, line: line)
            XCTAssertNil(row.opening.hidesCurrentChatBadge, file: file, line: line)
        }

        func expectUntouched(
            _ row: ResolvedTradeAfterOpening,
            status: String,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            assertOpeningShell(row, viewWidth: 320, otherWidth: 80, file: file, line: line)
            XCTAssertEqual(row.offer.status, status, file: file, line: line)
            XCTAssertFalse(row.offer.hidesSend, file: file, line: line)
            XCTAssertEqual(row.sendAlpha, CGFloat(1), file: file, line: line)
            XCTAssertNil(row.offer.otherOfferAlpha, file: file, line: line)
            XCTAssertEqual(row.otherOfferAlpha, CGFloat(1), file: file, line: line)
            XCTAssertNil(row.offer.centralLabelAlpha, file: file, line: line)
            XCTAssertEqual(row.centralLabelAlpha, CGFloat(0), file: file, line: line)
            XCTAssertNil(row.offer.remainingAlpha, file: file, line: line)
            XCTAssertNil(row.offer.hidesThreeDots, file: file, line: line)
            XCTAssertTrue(row.hidesThreeDots, file: file, line: line)
            XCTAssertTrue(row.opening.hidesThreeDots, file: file, line: line)
            XCTAssertNil(row.offer.sendTitle, file: file, line: line)
            XCTAssertNil(row.offer.sendTag, file: file, line: line)
            XCTAssertFalse(row.offer.showsAccept, file: file, line: line)
            XCTAssertFalse(row.offer.showsWaiting, file: file, line: line)
        }

        let onScreen = resolved(320, 80, status: "pending", turn: "peer", viewer: nil, waiting: false)
        expectAccept(onScreen, status: "pending")
        XCTAssertEqual(onScreen.opening.otherUserOriginX, CGFloat(240))
        XCTAssertNotEqual(onScreen.opening.otherUserOriginX, CGFloat(740))
        XCTAssertNotEqual(onScreen.opening.otherUserOriginX, CGFloat(820))

        let bartering = [
            "pending", "offer_sent",
            " ", "\n", " closed ", "Closed", "Review", "preview",
            "a&b", "a%26b", "P1", "p1", " bike ", "🙂"
        ]
        for status in bartering {
            XCTAssertNotEqual(status, "closed")
            XCTAssertNotEqual(status, "ended")
            XCTAssertNotEqual(status, "review")
            expectAccept(
                resolved(320, 80, status: status, turn: "peer", viewer: nil, waiting: false),
                status: status
            )
            expectAccept(
                resolved(320, 80, status: status, turn: "", viewer: nil, waiting: false),
                status: status
            )
            expectAccept(
                resolved(320, 80, status: status, turn: " bike ", viewer: "bike", waiting: false),
                status: status
            )
            expectAccept(
                resolved(320, 80, status: status, turn: "me", viewer: "me", waiting: false),
                status: status
            )
        }
        expectAccept(
            resolved(320, 80, status: ("pending" as NSString), turn: ("peer" as NSString), viewer: nil),
            status: "pending"
        )
        expectAccept(
            resolved(320, 80, status: HulaConstants.pending_status, turn: "a&b", viewer: "a&b"),
            status: "pending"
        )

        let keepTags = [0, justAcceptTag, closeDealTag, 90440, 90442, -1, 43909, Int.max, Int.min]
        for tag in keepTags {
            XCTAssertEqual(otherAfterReceipt(onScreen, leftoverTag: tag), CGFloat(1))
            XCTAssertNil(HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: tag,
                productsReceivedTag: productsReceivedTag
            ))
        }
        XCTAssertEqual(otherAfterReceipt(onScreen, leftoverTag: productsReceivedTag), CGFloat(0))
        XCTAssertEqual(onScreen.sendAlpha, CGFloat(1))
        XCTAssertNotEqual(
            otherAfterReceipt(onScreen, leftoverTag: justAcceptTag),
            otherAfterReceipt(onScreen, leftoverTag: productsReceivedTag)
        )

        let nonStringTurns: [Any?] = [nil, NSNull(), NSNumber(value: 1), NSNumber(value: 10.9), true, false]
        for turn in nonStringTurns {
            let row = resolved(320, 80, status: "pending", turn: turn, viewer: "me", waiting: false)
            expectUntouched(row, status: "pending")
            XCTAssertEqual(otherAfterReceipt(row, leftoverTag: productsReceivedTag), CGFloat(0))
            XCTAssertEqual(otherAfterReceipt(row, leftoverTag: justAcceptTag), CGFloat(1))
            XCTAssertEqual(row.sendAlpha, CGFloat(1))
        }
        let numericTurnRoom = NSDictionary(dictionary: [
            "status": "pending",
            "turn_user_id": NSNumber(value: 1)
        ])
        expectUntouched(
            resolved(
                320,
                80,
                status: numericTurnRoom.object(forKey: "status"),
                turn: numericTurnRoom.object(forKey: "turn_user_id"),
                viewer: "1",
                waiting: false
            ),
            status: "pending"
        )

        let emptyCasts: [Any?] = [nil, "", NSNull(), NSNumber(value: 1), NSNumber(value: 10.9), true, false]
        for status in emptyCasts {
            let row = resolved(320, 80, status: status, turn: "peer", viewer: nil, waiting: false)
            expectUntouched(row, status: "")
            XCTAssertEqual(otherAfterReceipt(row, leftoverTag: productsReceivedTag), CGFloat(0))
            XCTAssertEqual(otherAfterReceipt(row, leftoverTag: justAcceptTag), CGFloat(1))
            XCTAssertNil(row.offer.sendTag)
            XCTAssertTrue(row.hidesThreeDots)
            XCTAssertEqual(row.otherOfferAlpha, CGFloat(1))
        }
        let missingStatus = NSDictionary()
        expectUntouched(
            resolved(320, 80, status: missingStatus.object(forKey: "status"), turn: "me", viewer: "me"),
            status: ""
        )
        expectUntouched(
            resolved(320, 80, status: ("" as NSString), turn: "peer", viewer: "peer", waiting: true),
            status: ""
        )

        let review = resolved(320, 80, status: "review", turn: "peer", viewer: "me", waiting: false)
        assertOpeningShell(review, viewWidth: 320, otherWidth: 80)
        XCTAssertEqual(review.offer.status, "review")
        XCTAssertFalse(review.offer.hidesSend)
        XCTAssertEqual(review.sendAlpha, CGFloat(1))
        XCTAssertEqual(review.sendAlpha, review.opening.sendAlpha)
        XCTAssertEqual(review.offer.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(review.otherOfferAlpha, CGFloat(0))
        XCTAssertNotEqual(review.otherOfferAlpha, review.opening.otherOfferAlpha)
        XCTAssertEqual(review.offer.centralLabelAlpha, CGFloat(0))
        XCTAssertEqual(review.centralLabelAlpha, CGFloat(0))
        XCTAssertEqual(review.offer.remainingAlpha, CGFloat(0))
        XCTAssertEqual(review.offer.hidesThreeDots, true)
        XCTAssertTrue(review.hidesThreeDots)
        XCTAssertEqual(review.offer.sendTitle, receiptTitle)
        XCTAssertNotEqual(review.offer.sendTitle, acceptTitle)
        XCTAssertEqual(review.offer.sendTag, productsReceivedTag)
        XCTAssertFalse(review.offer.showsAccept)
        XCTAssertFalse(review.offer.showsWaiting)
        XCTAssertEqual(otherAfterReceipt(review, leftoverTag: justAcceptTag), CGFloat(0))
        XCTAssertEqual(otherAfterReceipt(review, leftoverTag: productsReceivedTag), CGFloat(0))
        XCTAssertEqual(review.sendAlpha, CGFloat(1))
        let reviewCustomTag = resolved(
            320,
            80,
            status: HulaConstants.review_status,
            turn: "peer",
            viewer: nil,
            waiting: true,
            tag: justAcceptTag
        )
        XCTAssertEqual(reviewCustomTag.offer.sendTag, justAcceptTag)
        XCTAssertNotEqual(reviewCustomTag.offer.sendTag, productsReceivedTag)
        XCTAssertEqual(reviewCustomTag.otherOfferAlpha, CGFloat(0))
        XCTAssertNil(HLSwappViewController.productsReceivedOtherOfferAlpha(
            sendTag: justAcceptTag,
            productsReceivedTag: productsReceivedTag
        ))

        for status in ["closed", "ended"] {
            let row = resolved(320, 80, status: status, turn: "peer", viewer: nil, waiting: true)
            assertOpeningShell(row, viewWidth: 320, otherWidth: 80)
            XCTAssertEqual(row.offer.status, status)
            XCTAssertTrue(row.offer.hidesSend)
            XCTAssertEqual(row.sendAlpha, CGFloat(0))
            XCTAssertNotEqual(row.sendAlpha, row.opening.sendAlpha)
            XCTAssertEqual(row.offer.otherOfferAlpha, CGFloat(0))
            XCTAssertEqual(row.otherOfferAlpha, CGFloat(0))
            XCTAssertEqual(row.centralLabelAlpha, CGFloat(0))
            XCTAssertEqual(row.offer.remainingAlpha, CGFloat(0))
            XCTAssertEqual(row.offer.hidesThreeDots, true)
            XCTAssertTrue(row.hidesThreeDots)
            XCTAssertNil(row.offer.sendTitle)
            XCTAssertNil(row.offer.sendTag)
            XCTAssertFalse(row.offer.showsAccept)
            XCTAssertFalse(row.offer.showsWaiting)
            XCTAssertEqual(otherAfterReceipt(row, leftoverTag: justAcceptTag), CGFloat(0))
            XCTAssertEqual(otherAfterReceipt(row, leftoverTag: productsReceivedTag), CGFloat(0))
            XCTAssertEqual(row.sendAlpha, CGFloat(0))
        }
        XCTAssertEqual(resolved(320, 80, status: HulaConstants.cancel_status).offer.status, "closed")
        XCTAssertEqual(resolved(320, 80, status: HulaConstants.end_status).sendAlpha, CGFloat(0))
        XCTAssertTrue(resolved(320, 80, status: ("closed" as NSString)).offer.hidesSend)
        let spacedClosed = resolved(320, 80, status: " closed ", turn: "me", viewer: "me")
        expectAccept(spacedClosed, status: " closed ")
        XCTAssertNotEqual(spacedClosed.offer.status, "closed")
        XCTAssertEqual(spacedClosed.sendAlpha, CGFloat(1))

        let widths: [(CGFloat, CGFloat, CGFloat)] = [
            (320, 80, 240),
            (320.5, 40.25, 280.25),
            (80, 320, -240),
            (0, 500, -500),
            (0, 0, 0),
            (320, 320, 0),
            (50, 0, 50)
        ]
        for triple in widths {
            let row = resolved(triple.0, triple.1, status: "pending", turn: "peer", viewer: nil)
            XCTAssertEqual(row.opening.otherUserOriginX, triple.2)
            XCTAssertEqual(row.opening.initialOtherUserX, triple.2)
            XCTAssertEqual(row.opening.otherUserOriginX, row.opening.myUserOriginX + triple.2)
            XCTAssertEqual(row.sendAlpha, CGFloat(1))
            XCTAssertEqual(row.otherOfferAlpha, CGFloat(1))
            XCTAssertFalse(row.hidesThreeDots)
            XCTAssertEqual(row.opening.addTradeRoomAlpha, CGFloat(0))
            let reviewRow = resolved(triple.0, triple.1, status: "review")
            XCTAssertEqual(reviewRow.opening.otherUserOriginX, triple.2)
            XCTAssertEqual(reviewRow.otherOfferAlpha, CGFloat(0))
            let closedRow = resolved(triple.0, triple.1, status: "ended")
            XCTAssertEqual(closedRow.opening.otherUserOriginX, triple.2)
            XCTAssertEqual(closedRow.sendAlpha, CGFloat(0))
            let untouchedRow = resolved(triple.0, triple.1, status: NSNull(), turn: NSNumber(value: 1))
            XCTAssertEqual(untouchedRow.opening.otherUserOriginX, triple.2)
            XCTAssertTrue(untouchedRow.hidesThreeDots)
            XCTAssertEqual(untouchedRow.otherOfferAlpha, CGFloat(1))
        }
        let widerPeer = resolved(80, 320, status: "pending")
        XCTAssertEqual(widerPeer.opening.otherUserOriginX, CGFloat(-240))
        XCTAssertNotEqual(widerPeer.opening.otherUserOriginX, CGFloat(240))
        let fractional = resolved(320.5, 40.25, status: "a&b", turn: "P1", viewer: "p1")
        XCTAssertEqual(fractional.opening.otherUserOriginX, CGFloat(280.25))
        XCTAssertNotEqual(fractional.opening.otherUserOriginX, CGFloat(780.25))
        XCTAssertEqual(fractional.offer.status, "a&b")
        XCTAssertNotEqual(fractional.offer.status, "a%26b")
        let landed = resolved(0, 0, status: "pending")
        XCTAssertEqual(landed.opening.otherUserOriginX, CGFloat(0))
        XCTAssertEqual(landed.opening.otherUserOriginX, landed.opening.myUserOriginX)
        let equalWidths = resolved(320, 320, status: " bike ")
        XCTAssertEqual(equalWidths.opening.otherUserOriginX, CGFloat(0))
        XCTAssertEqual(equalWidths.opening.otherUserOriginX, equalWidths.opening.myUserOriginX)
        XCTAssertNotEqual(equalWidths.offer.status, "bike")
        let negativeStored = resolved(0, 500, status: "P1", turn: "p1", viewer: "P1")
        XCTAssertEqual(negativeStored.opening.otherUserOriginX, CGFloat(-500))
        XCTAssertEqual(negativeStored.opening.initialOtherUserX, CGFloat(-500))
        XCTAssertNotEqual(negativeStored.opening.otherUserOriginX, CGFloat(0))
        XCTAssertNotEqual(negativeStored.offer.status, "p1")
        XCTAssertEqual(negativeStored.sendAlpha, CGFloat(1))

        let parked = HLSwappViewController.emptyTradeRoomChrome(
            initialOtherUserX: onScreen.opening.initialOtherUserX
        )
        XCTAssertEqual(parked.otherUserOriginX, CGFloat(740))
        XCTAssertNotEqual(parked.otherUserOriginX, onScreen.opening.otherUserOriginX)
        XCTAssertEqual(parked.sendAlpha, CGFloat(0))
        XCTAssertNotEqual(parked.sendAlpha, onScreen.sendAlpha)
        XCTAssertEqual(parked.otherOfferAlpha, CGFloat(0))
        XCTAssertNotEqual(parked.otherOfferAlpha, onScreen.otherOfferAlpha)
        let parkedNegative = HLSwappViewController.emptyTradeRoomChrome(
            initialOtherUserX: negativeStored.opening.initialOtherUserX
        )
        XCTAssertEqual(parkedNegative.otherUserOriginX, CGFloat(0))
        XCTAssertNotEqual(parkedNegative.otherUserOriginX, negativeStored.opening.otherUserOriginX)

        XCTAssertEqual(resolved(50, 0, status: "pending").opening.addTradeRoomAlpha, CGFloat(0))
        XCTAssertEqual(resolved(49, 0, status: "pending").opening.addTradeRoomAlpha, CGFloat(0))
        XCTAssertEqual(resolved(51, 10, status: "pending").opening.addTradeRoomAlpha, CGFloat(0))
        XCTAssertEqual(resolved(CGFloat(Int.min), 0, status: "review").opening.addTradeRoomAlpha, CGFloat(0))
        XCTAssertFalse(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 50))
        XCTAssertTrue(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 49))
        XCTAssertTrue(SessionListPolicy.roomsFull(currentCount: 100, maxTrades: 3))
        XCTAssertEqual(resolved(3, 0, status: "pending").opening.addTradeRoomAlpha, CGFloat(0))
        let lobby = HLSwappViewController.lobbyPageChrome(
            maxTrades: 3,
            pastTrades: [],
            viewerId: "a&b"
        )
        XCTAssertEqual(lobby.addTradeRoomAlpha, CGFloat(1))
        XCTAssertNotEqual(lobby.addTradeRoomAlpha, onScreen.opening.addTradeRoomAlpha)
        XCTAssertEqual(lobby.sendAlpha, CGFloat(0))
        XCTAssertNotEqual(lobby.sendAlpha, onScreen.sendAlpha)
        XCTAssertEqual(lobby.currentTradesAlpha, CGFloat(1))
        XCTAssertNotEqual(lobby.currentTradesAlpha, onScreen.opening.currentTradesAlpha)
        let lobbyCap = HLSwappViewController.lobbyPageChrome(
            maxTrades: 50,
            pastTrades: [],
            viewerId: "a&b"
        )
        XCTAssertEqual(lobbyCap.addTradeRoomAlpha, CGFloat(0.3))
        XCTAssertNotEqual(lobbyCap.addTradeRoomAlpha, onScreen.opening.addTradeRoomAlpha)

        let ampersand = resolved(320, 80, status: "a&b", turn: "a&b", viewer: "a&b")
        XCTAssertEqual(ampersand.offer.status, "a&b")
        XCTAssertNotEqual(ampersand.offer.status, "a%26b")
        XCTAssertNotEqual(ampersand.offer.status, FormFieldPolicy.encoded("a&b"))
        XCTAssertNotEqual("a&b", "a%26b")
        let encoded = resolved(320, 80, status: "a%26b")
        XCTAssertEqual(encoded.offer.status, "a%26b")
        XCTAssertNotEqual(encoded.offer.status, "a&b")
        let upperP = resolved(320, 80, status: "P1", turn: "P1", viewer: "p1")
        XCTAssertEqual(upperP.offer.status, "P1")
        XCTAssertNotEqual(upperP.offer.status, "p1")
        XCTAssertTrue(upperP.offer.showsAccept)
        let bike = resolved(320, 80, status: " bike ", turn: " bike ", viewer: "bike")
        XCTAssertEqual(bike.offer.status, " bike ")
        XCTAssertNotEqual(bike.offer.status, "bike")
        XCTAssertFalse(TradeTurnPolicy.idsMatch(" bike ", "bike"))
        XCTAssertTrue(bike.offer.showsAccept)
        XCTAssertFalse(bike.offer.showsWaiting)
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )
        let nilViewer = resolved(320, 80, status: "pending", turn: "peer", viewer: nil, waiting: false)
        expectAccept(nilViewer, status: "pending")
        XCTAssertFalse(TradeTurnPolicy.idsMatch("peer", nil))

        let disagreed = HLSwappViewController.otherAgreeOverlay(otherAgree: false, status: "pending")
        XCTAssertEqual(disagreed.otherOfferAlpha, CGFloat(0.5))
        XCTAssertNotEqual(onScreen.otherOfferAlpha, disagreed.otherOfferAlpha)
        let agreedClosed = HLSwappViewController.otherAgreeOverlay(otherAgree: true, status: "closed")
        XCTAssertNil(agreedClosed.otherOfferAlpha)
        XCTAssertEqual(resolved(320, 80, status: "closed").otherOfferAlpha, CGFloat(0))
        let agreedPending = HLSwappViewController.otherAgreeOverlay(otherAgree: true, status: "pending")
        XCTAssertEqual(agreedPending.otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(onScreen.otherOfferAlpha, CGFloat(1))

        let waiting = resolved(320, 80, status: "pending", turn: "peer", viewer: "me", waiting: true)
        XCTAssertTrue(waiting.offer.showsWaiting)
        XCTAssertFalse(waiting.offer.showsAccept)
        XCTAssertTrue(waiting.offer.hidesSend)
        XCTAssertEqual(waiting.sendAlpha, CGFloat(0))
        XCTAssertNotEqual(waiting.sendAlpha, waiting.opening.sendAlpha)
        XCTAssertEqual(waiting.offer.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(waiting.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(waiting.offer.centralLabelAlpha, CGFloat(1))
        XCTAssertEqual(waiting.centralLabelAlpha, CGFloat(1))
        XCTAssertNotEqual(waiting.centralLabelAlpha, waiting.opening.centralLabelAlpha)
        XCTAssertNil(waiting.offer.remainingAlpha)
        XCTAssertEqual(waiting.offer.hidesThreeDots, false)
        XCTAssertFalse(waiting.hidesThreeDots)
        XCTAssertNil(waiting.offer.sendTitle)
        XCTAssertNil(waiting.offer.sendTag)
        let waitingOff = resolved(320, 80, status: "pending", turn: "peer", viewer: "me", waiting: false)
        XCTAssertFalse(waitingOff.offer.showsWaiting)
        XCTAssertTrue(waitingOff.offer.showsAccept)
        XCTAssertEqual(waitingOff.sendAlpha, CGFloat(1))
        XCTAssertEqual(waitingOff.otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(waitingOff.offer.sendTitle, acceptTitle)
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        let spacedWaits = resolved(320, 80, status: "pending", turn: " bike ", viewer: "bike", waiting: true)
        XCTAssertTrue(spacedWaits.offer.showsWaiting)
        XCTAssertEqual(spacedWaits.sendAlpha, CGFloat(0))
        XCTAssertNotEqual(" bike ", "bike")

        let stillOpening = HLSwappViewController.tradeRoomOpeningChrome(viewWidth: 320, otherUserWidth: 80)
        XCTAssertEqual(stillOpening.sendAlpha, CGFloat(1))
        XCTAssertEqual(stillOpening.otherOfferAlpha, CGFloat(1))
        XCTAssertTrue(stillOpening.hidesThreeDots)
        XCTAssertNil(stillOpening.remainingAlpha)
        XCTAssertNil(stillOpening.sendTag)
        XCTAssertEqual(stillOpening.otherUserOriginX, CGFloat(240))
        XCTAssertNotEqual(stillOpening.hidesThreeDots, onScreen.hidesThreeDots)

        let unread: NSDictionary = [
            "owner_id": "a&b",
            "other_id": " bike ",
            "owner_unread": NSNumber(value: 4),
            "status": "review"
        ]
        let withStatusOnly = resolved(320, 80, status: "pending", turn: "peer", viewer: "a&b")
        XCTAssertEqual(withStatusOnly.sendAlpha, onScreen.sendAlpha)
        XCTAssertEqual(withStatusOnly.opening.otherUserOriginX, onScreen.opening.otherUserOriginX)
        XCTAssertTrue(withStatusOnly.opening.hidesPastChatBadge)
        let lobbyUnread = HLSwappViewController.lobbyPageChrome(
            maxTrades: 3,
            pastTrades: [unread],
            viewerId: "a&b"
        )
        XCTAssertTrue(lobbyUnread.showsPastChatBadge)
        XCTAssertEqual(lobbyUnread.pastChatCount, 4)
        XCTAssertEqual(lobbyUnread.pastChatPeerId, " bike ")
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "a&b",
            buttonTag: productsReceivedTag,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    /// A barter trade returned from `getCurrentTradeStatus()` replaces the
    /// send tag before agreement. Review's 90441 becomes 1, or 91053 when the
    /// peer is ready, so the receipt hide does not put the other offer back
    /// to 0. Agreement then shows that offer unless the status is exact
    /// `"closed"` or `"ended"`. A false `other_agree` sets both alphas to
    /// 0.5, including over the closed 0. The hide still runs after agreement
    /// and forces 0 only when the stored tag equals the products-received
    /// tag. Do not fold this into `resolvedTradeAfterOpening`. Do not change
    /// `manageCheckMarks`. Do not trim. Do not case-fold. Do not
    /// percent-encode.
    func testAgreedTradeAfterResolvedReplacesReceiptTagBeforeTheOverlay() {
        let vc = HLSwappViewController()
        let productsReceivedTag = 90441
        let justAcceptTag = 1
        let closeDealTag = 91053
        let acceptTitle = NSLocalizedString("Accept", comment: "")
        let receiptTitle = NSLocalizedString("I received my stuff", comment: "")

        XCTAssertEqual(vc.kTagProductsReceived, productsReceivedTag)
        XCTAssertEqual(vc.kTagJustAccept, justAcceptTag)
        XCTAssertEqual(vc.kTagCloseDeal, closeDealTag)
        XCTAssertNotEqual(productsReceivedTag, justAcceptTag)
        XCTAssertNotEqual(productsReceivedTag, closeDealTag)
        XCTAssertEqual(HulaConstants.cancel_status, "closed")
        XCTAssertEqual(HulaConstants.end_status, "ended")
        XCTAssertEqual(HulaConstants.review_status, "review")
        XCTAssertEqual(HulaConstants.pending_status, "pending")

        func agreed(
            _ viewWidth: CGFloat,
            _ otherWidth: CGFloat,
            status: Any?,
            turn: Any? = "peer",
            viewer: String? = nil,
            waiting: Bool = false,
            agree: Bool,
            peerReady: Bool,
            justAccept: Int = 1,
            closeDeal: Int = 91053,
            receipt: Int = 90441
        ) -> AgreedTradeAfterResolved {
            let opening = HLSwappViewController.tradeRoomOpeningChrome(
                viewWidth: viewWidth,
                otherUserWidth: otherWidth
            )
            let resolved = HLSwappViewController.resolvedTradeAfterOpening(
                opening: opening,
                status: status,
                turnUserId: turn,
                viewerId: viewer,
                waitingTurnEnabled: waiting,
                productsReceivedTag: receipt
            )
            return HLSwappViewController.agreedTradeAfterResolved(
                resolved: resolved,
                otherAgree: agree,
                peerReady: peerReady,
                justAcceptTag: justAccept,
                closeDealTag: closeDeal,
                productsReceivedTag: receipt
            )
        }

        func assertShell(
            _ row: AgreedTradeAfterResolved,
            viewWidth: CGFloat,
            otherWidth: CGFloat,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let counterparty = viewWidth - otherWidth
            XCTAssertEqual(row.resolved.opening.otherUserOriginX, counterparty, file: file, line: line)
            XCTAssertEqual(row.resolved.opening.initialOtherUserX, counterparty, file: file, line: line)
            XCTAssertEqual(row.resolved.opening.myUserOriginX, CGFloat(0), file: file, line: line)
            XCTAssertNotEqual(row.resolved.opening.otherUserOriginX, counterparty + 500, file: file, line: line)
            XCTAssertNotEqual(row.resolved.opening.otherUserOriginX, counterparty - 500, file: file, line: line)
            XCTAssertNotEqual(row.resolved.opening.myUserOriginX, CGFloat(-500), file: file, line: line)
            XCTAssertEqual(row.resolved.opening.addTradeRoomAlpha, CGFloat(0), file: file, line: line)
            XCTAssertNotEqual(row.resolved.opening.addTradeRoomAlpha, CGFloat(1), file: file, line: line)
            XCTAssertNotEqual(row.resolved.opening.addTradeRoomAlpha, CGFloat(0.3), file: file, line: line)
            XCTAssertEqual(row.resolved.opening.currentTradesAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.resolved.opening.pastTradesAlpha, CGFloat(0), file: file, line: line)
            XCTAssertEqual(row.resolved.opening.tradeModeLineAlpha, CGFloat(0), file: file, line: line)
            XCTAssertTrue(row.resolved.opening.hidesPastChatBadge, file: file, line: line)
            XCTAssertTrue(row.resolved.opening.hidesThreeDots, file: file, line: line)
            XCTAssertEqual(row.resolved.opening.sendAlpha, CGFloat(1), file: file, line: line)
            XCTAssertEqual(row.resolved.opening.otherOfferAlpha, CGFloat(1), file: file, line: line)
            XCTAssertNil(row.resolved.opening.chatButtonAlpha, file: file, line: line)
            XCTAssertNil(row.resolved.opening.remainingAlpha, file: file, line: line)
            XCTAssertNil(row.resolved.opening.hidesCurrentChatBadge, file: file, line: line)
            XCTAssertNil(row.resolved.opening.sendTag, file: file, line: line)
        }

        func expectTag(
            _ row: AgreedTradeAfterResolved,
            peerReady: Bool,
            justAccept: Int = 1,
            closeDeal: Int = 91053,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            if peerReady {
                XCTAssertEqual(row.sendTag, closeDeal, file: file, line: line)
                XCTAssertNotEqual(row.sendTag, justAccept, file: file, line: line)
            } else {
                XCTAssertEqual(row.sendTag, justAccept, file: file, line: line)
                XCTAssertNotEqual(row.sendTag, closeDeal, file: file, line: line)
            }
        }

        let onScreen = agreed(320, 80, status: "pending", agree: true, peerReady: false)
        assertShell(onScreen, viewWidth: 320, otherWidth: 80)
        XCTAssertEqual(onScreen.resolved.opening.otherUserOriginX, CGFloat(240))
        XCTAssertNotEqual(onScreen.resolved.opening.otherUserOriginX, CGFloat(740))
        XCTAssertNotEqual(onScreen.resolved.opening.otherUserOriginX, CGFloat(820))
        XCTAssertEqual(onScreen.resolved.offer.status, "pending")
        XCTAssertNil(onScreen.resolved.offer.otherOfferAlpha)
        XCTAssertEqual(onScreen.resolved.otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(onScreen.agreement.otherUserAlpha, CGFloat(1))
        XCTAssertEqual(onScreen.agreement.otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(onScreen.otherUserAlpha, CGFloat(1))
        XCTAssertEqual(onScreen.otherOfferAlpha, CGFloat(1))
        XCTAssertFalse(onScreen.appliedReceiptHide)
        XCTAssertEqual(onScreen.sendTag, justAcceptTag)
        XCTAssertNotEqual(onScreen.sendTag, productsReceivedTag)
        XCTAssertNil(onScreen.resolved.offer.sendTag)
        XCTAssertEqual(onScreen.resolved.sendAlpha, CGFloat(1))
        XCTAssertFalse(onScreen.resolved.hidesThreeDots)
        XCTAssertTrue(onScreen.resolved.opening.hidesThreeDots)
        XCTAssertEqual(onScreen.resolved.offer.sendTitle, acceptTitle)
        XCTAssertNotEqual(onScreen.resolved.offer.sendTitle, receiptTitle)
        XCTAssertTrue(onScreen.resolved.offer.showsAccept)
        XCTAssertFalse(onScreen.resolved.offer.showsWaiting)
        XCTAssertEqual(onScreen.resolved.centralLabelAlpha, CGFloat(0))

        let disagreedPending = agreed(320, 80, status: "pending", agree: false, peerReady: false)
        XCTAssertEqual(disagreedPending.otherUserAlpha, CGFloat(0.5))
        XCTAssertEqual(disagreedPending.agreement.otherOfferAlpha, CGFloat(0.5))
        XCTAssertEqual(disagreedPending.otherOfferAlpha, CGFloat(0.5))
        XCTAssertNotEqual(disagreedPending.otherOfferAlpha, disagreedPending.resolved.otherOfferAlpha)
        XCTAssertEqual(disagreedPending.resolved.otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(disagreedPending.resolved.sendAlpha, CGFloat(1))
        XCTAssertFalse(disagreedPending.appliedReceiptHide)
        XCTAssertEqual(disagreedPending.sendTag, justAcceptTag)
        XCTAssertFalse(disagreedPending.resolved.hidesThreeDots)

        let peerReadyPending = agreed(320, 80, status: "pending", agree: true, peerReady: true)
        XCTAssertEqual(peerReadyPending.sendTag, closeDealTag)
        XCTAssertNotEqual(peerReadyPending.sendTag, justAcceptTag)
        XCTAssertEqual(peerReadyPending.otherOfferAlpha, CGFloat(1))
        XCTAssertFalse(peerReadyPending.appliedReceiptHide)
        XCTAssertFalse(peerReadyPending.resolved.hidesThreeDots)
        XCTAssertEqual(peerReadyPending.resolved.offer.sendTitle, acceptTitle)
        XCTAssertEqual(peerReadyPending.resolved.sendAlpha, CGFloat(1))

        let review = agreed(320, 80, status: "review", agree: true, peerReady: false)
        assertShell(review, viewWidth: 320, otherWidth: 80)
        XCTAssertEqual(review.resolved.offer.status, "review")
        XCTAssertEqual(review.resolved.offer.sendTag, productsReceivedTag)
        XCTAssertEqual(review.resolved.offer.sendTitle, receiptTitle)
        XCTAssertEqual(review.resolved.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(review.resolved.sendAlpha, CGFloat(1))
        XCTAssertTrue(review.resolved.hidesThreeDots)
        XCTAssertEqual(review.agreement.otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(review.otherUserAlpha, CGFloat(1))
        XCTAssertEqual(review.otherOfferAlpha, CGFloat(1))
        XCTAssertNotEqual(review.otherOfferAlpha, review.resolved.otherOfferAlpha)
        XCTAssertFalse(review.appliedReceiptHide)
        XCTAssertEqual(review.sendTag, justAcceptTag)
        XCTAssertNotEqual(review.sendTag, review.resolved.offer.sendTag)
        XCTAssertEqual(
            HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: review.resolved.offer.sendTag ?? -1,
                productsReceivedTag: productsReceivedTag
            ),
            CGFloat(0)
        )
        XCTAssertNil(
            HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: review.sendTag,
                productsReceivedTag: productsReceivedTag
            )
        )

        let reviewDisagreed = agreed(320, 80, status: "review", agree: false, peerReady: false)
        XCTAssertEqual(reviewDisagreed.otherUserAlpha, CGFloat(0.5))
        XCTAssertEqual(reviewDisagreed.otherOfferAlpha, CGFloat(0.5))
        XCTAssertNotEqual(reviewDisagreed.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(reviewDisagreed.resolved.otherOfferAlpha, CGFloat(0))
        XCTAssertFalse(reviewDisagreed.appliedReceiptHide)
        XCTAssertEqual(reviewDisagreed.sendTag, justAcceptTag)
        XCTAssertEqual(reviewDisagreed.resolved.sendAlpha, CGFloat(1))

        let reviewPeerReady = agreed(320, 80, status: "review", agree: true, peerReady: true)
        XCTAssertEqual(reviewPeerReady.sendTag, closeDealTag)
        XCTAssertEqual(reviewPeerReady.otherOfferAlpha, CGFloat(1))
        XCTAssertFalse(reviewPeerReady.appliedReceiptHide)
        XCTAssertTrue(reviewPeerReady.resolved.hidesThreeDots)
        XCTAssertEqual(reviewPeerReady.resolved.offer.sendTitle, receiptTitle)

        let closed = agreed(320, 80, status: "closed", agree: true, peerReady: false)
        assertShell(closed, viewWidth: 320, otherWidth: 80)
        XCTAssertEqual(closed.resolved.offer.status, "closed")
        XCTAssertTrue(closed.resolved.offer.hidesSend)
        XCTAssertEqual(closed.resolved.sendAlpha, CGFloat(0))
        XCTAssertEqual(closed.resolved.otherOfferAlpha, CGFloat(0))
        XCTAssertNil(closed.resolved.offer.sendTag)
        XCTAssertNil(closed.agreement.otherOfferAlpha)
        XCTAssertEqual(closed.agreement.otherUserAlpha, CGFloat(1))
        XCTAssertEqual(closed.otherUserAlpha, CGFloat(1))
        XCTAssertNotEqual(closed.otherUserAlpha, CGFloat(0.5))
        XCTAssertEqual(closed.otherOfferAlpha, CGFloat(0))
        XCTAssertNotEqual(closed.otherOfferAlpha, CGFloat(1))
        XCTAssertFalse(closed.appliedReceiptHide)
        XCTAssertEqual(closed.sendTag, justAcceptTag)
        XCTAssertTrue(closed.resolved.hidesThreeDots)
        XCTAssertEqual(closed.resolved.sendAlpha, CGFloat(0))

        let closedDisagreed = agreed(320, 80, status: "closed", agree: false, peerReady: true)
        XCTAssertEqual(closedDisagreed.sendTag, closeDealTag)
        XCTAssertEqual(closedDisagreed.otherUserAlpha, CGFloat(0.5))
        XCTAssertEqual(closedDisagreed.agreement.otherOfferAlpha, CGFloat(0.5))
        XCTAssertEqual(closedDisagreed.otherOfferAlpha, CGFloat(0.5))
        XCTAssertNotEqual(closedDisagreed.otherOfferAlpha, closedDisagreed.resolved.otherOfferAlpha)
        XCTAssertEqual(closedDisagreed.resolved.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(closedDisagreed.resolved.sendAlpha, CGFloat(0))
        XCTAssertFalse(closedDisagreed.appliedReceiptHide)

        let ended = agreed(320, 80, status: "ended", agree: true, peerReady: true)
        XCTAssertEqual(ended.resolved.offer.status, "ended")
        XCTAssertNil(ended.agreement.otherOfferAlpha)
        XCTAssertEqual(ended.otherUserAlpha, CGFloat(1))
        XCTAssertEqual(ended.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(ended.sendTag, closeDealTag)
        XCTAssertEqual(ended.resolved.sendAlpha, CGFloat(0))
        XCTAssertFalse(ended.appliedReceiptHide)
        let endedDisagreed = agreed(320, 80, status: "ended", agree: false, peerReady: false)
        XCTAssertEqual(endedDisagreed.otherOfferAlpha, CGFloat(0.5))
        XCTAssertEqual(endedDisagreed.otherUserAlpha, CGFloat(0.5))
        XCTAssertEqual(endedDisagreed.sendTag, justAcceptTag)
        XCTAssertFalse(endedDisagreed.appliedReceiptHide)

        let bartering = [
            "pending", "offer_sent",
            " ", "\n", " closed ", "Closed", "Review", "preview",
            "a&b", "a%26b", "P1", "p1", " bike ", "🙂"
        ]
        for status in bartering {
            XCTAssertNotEqual(status, "closed")
            XCTAssertNotEqual(status, "ended")
            XCTAssertNotEqual(status, "review")
            let shown = agreed(320, 80, status: status, agree: true, peerReady: false)
            let dimmed = agreed(320, 80, status: status, agree: false, peerReady: true)
            XCTAssertEqual(shown.resolved.offer.status, status)
            XCTAssertNil(shown.resolved.offer.otherOfferAlpha)
            XCTAssertEqual(shown.resolved.otherOfferAlpha, CGFloat(1))
            XCTAssertEqual(shown.agreement.otherOfferAlpha, CGFloat(1))
            XCTAssertEqual(shown.otherOfferAlpha, CGFloat(1))
            XCTAssertEqual(shown.otherUserAlpha, CGFloat(1))
            XCTAssertFalse(shown.appliedReceiptHide)
            XCTAssertEqual(shown.sendTag, justAcceptTag)
            XCTAssertEqual(shown.resolved.sendAlpha, CGFloat(1))
            XCTAssertFalse(shown.resolved.hidesThreeDots)
            XCTAssertTrue(shown.resolved.offer.showsAccept)
            XCTAssertEqual(dimmed.otherOfferAlpha, CGFloat(0.5))
            XCTAssertEqual(dimmed.otherUserAlpha, CGFloat(0.5))
            XCTAssertEqual(dimmed.sendTag, closeDealTag)
            XCTAssertFalse(dimmed.appliedReceiptHide)
            XCTAssertEqual(dimmed.resolved.sendAlpha, CGFloat(1))
            XCTAssertNotEqual(dimmed.otherOfferAlpha, dimmed.resolved.otherOfferAlpha)
        }

        let reviewSpellings = ["review", "Review", "REVIEW", " review", "review ", "preview"]
        for status in reviewSpellings {
            let shown = agreed(320, 80, status: status, agree: true, peerReady: false)
            if status == "review" {
                XCTAssertEqual(shown.resolved.otherOfferAlpha, CGFloat(0))
                XCTAssertEqual(shown.resolved.offer.sendTag, productsReceivedTag)
                XCTAssertEqual(shown.otherOfferAlpha, CGFloat(1))
                XCTAssertFalse(shown.appliedReceiptHide)
                XCTAssertEqual(shown.sendTag, justAcceptTag)
            } else {
                XCTAssertNotEqual(shown.resolved.offer.status, "review")
                XCTAssertNil(shown.resolved.offer.sendTag)
                XCTAssertEqual(shown.resolved.otherOfferAlpha, CGFloat(1))
                XCTAssertEqual(shown.otherOfferAlpha, CGFloat(1))
                XCTAssertFalse(shown.appliedReceiptHide)
            }
            let dimmed = agreed(320, 80, status: status, agree: false, peerReady: false)
            XCTAssertEqual(dimmed.otherOfferAlpha, CGFloat(0.5))
            XCTAssertEqual(dimmed.otherUserAlpha, CGFloat(0.5))
            XCTAssertFalse(dimmed.appliedReceiptHide)
        }

        let closedSpellings = ["closed", "Closed", "CLOSED", " closed ", "ended", "Ended", "end"]
        for status in closedSpellings {
            let shown = agreed(320, 80, status: status, agree: true, peerReady: false)
            let dimmed = agreed(320, 80, status: status, agree: false, peerReady: false)
            if status == "closed" || status == "ended" {
                XCTAssertNil(shown.agreement.otherOfferAlpha)
                XCTAssertEqual(shown.otherOfferAlpha, CGFloat(0))
                XCTAssertEqual(shown.otherUserAlpha, CGFloat(1))
                XCTAssertEqual(shown.resolved.sendAlpha, CGFloat(0))
                XCTAssertEqual(dimmed.otherOfferAlpha, CGFloat(0.5))
                XCTAssertNotEqual(dimmed.otherOfferAlpha, shown.otherOfferAlpha)
            } else {
                XCTAssertNotEqual(shown.resolved.offer.status, "closed")
                XCTAssertNotEqual(shown.resolved.offer.status, "ended")
                XCTAssertEqual(shown.agreement.otherOfferAlpha, CGFloat(1))
                XCTAssertEqual(shown.otherOfferAlpha, CGFloat(1))
                XCTAssertEqual(shown.resolved.sendAlpha, CGFloat(1))
                XCTAssertEqual(dimmed.otherOfferAlpha, CGFloat(0.5))
            }
            XCTAssertFalse(shown.appliedReceiptHide)
            XCTAssertFalse(dimmed.appliedReceiptHide)
            XCTAssertEqual(shown.sendTag, justAcceptTag)
        }

        XCTAssertEqual(
            agreed(320, 80, status: HulaConstants.review_status, agree: true, peerReady: false).otherOfferAlpha,
            CGFloat(1)
        )
        XCTAssertEqual(
            agreed(320, 80, status: HulaConstants.cancel_status, agree: true, peerReady: false).otherOfferAlpha,
            CGFloat(0)
        )
        XCTAssertEqual(
            agreed(320, 80, status: HulaConstants.end_status, agree: false, peerReady: false).otherOfferAlpha,
            CGFloat(0.5)
        )
        XCTAssertEqual(
            agreed(320, 80, status: HulaConstants.pending_status, agree: false, peerReady: false).otherOfferAlpha,
            CGFloat(0.5)
        )
        let bridgedClosed = agreed(320, 80, status: ("closed" as NSString), agree: true, peerReady: false)
        XCTAssertEqual(bridgedClosed.resolved.offer.status, "closed")
        XCTAssertNil(bridgedClosed.agreement.otherOfferAlpha)
        XCTAssertEqual(bridgedClosed.otherOfferAlpha, CGFloat(0))

        let nonStringStatuses: [Any?] = [
            nil,
            NSNull(),
            NSNumber(value: 0),
            NSNumber(value: 1),
            NSNumber(value: 10.9),
            true,
            false
        ]
        for status in nonStringStatuses {
            let shown = agreed(320, 80, status: status, agree: true, peerReady: false)
            let dimmed = agreed(320, 80, status: status, agree: false, peerReady: true)
            XCTAssertEqual(shown.resolved.offer.status, "")
            XCTAssertNil(shown.resolved.offer.sendTag)
            XCTAssertNil(shown.resolved.offer.otherOfferAlpha)
            XCTAssertEqual(shown.resolved.otherOfferAlpha, CGFloat(1))
            XCTAssertTrue(shown.resolved.hidesThreeDots)
            XCTAssertFalse(shown.resolved.offer.showsAccept)
            XCTAssertFalse(shown.resolved.offer.showsWaiting)
            XCTAssertEqual(shown.otherOfferAlpha, CGFloat(1))
            XCTAssertEqual(shown.otherUserAlpha, CGFloat(1))
            XCTAssertFalse(shown.appliedReceiptHide)
            XCTAssertEqual(shown.sendTag, justAcceptTag)
            XCTAssertEqual(shown.resolved.sendAlpha, CGFloat(1))
            XCTAssertEqual(dimmed.otherOfferAlpha, CGFloat(0.5))
            XCTAssertEqual(dimmed.sendTag, closeDealTag)
            XCTAssertFalse(dimmed.appliedReceiptHide)
        }
        let missingStatus = NSDictionary(dictionary: ["turn_user_id": "peer"])
        let missing = agreed(
            320,
            80,
            status: missingStatus.object(forKey: "status"),
            agree: true,
            peerReady: false
        )
        XCTAssertEqual(missing.resolved.offer.status, "")
        XCTAssertEqual(missing.otherOfferAlpha, CGFloat(1))
        XCTAssertFalse(missing.appliedReceiptHide)

        let nonStringTurn = agreed(320, 80, status: "pending", turn: NSNumber(value: 1), agree: true, peerReady: false)
        XCTAssertNil(nonStringTurn.resolved.offer.sendTag)
        XCTAssertTrue(nonStringTurn.resolved.hidesThreeDots)
        XCTAssertFalse(nonStringTurn.resolved.offer.showsAccept)
        XCTAssertEqual(nonStringTurn.sendTag, justAcceptTag)
        XCTAssertEqual(nonStringTurn.otherOfferAlpha, CGFloat(1))
        XCTAssertFalse(nonStringTurn.appliedReceiptHide)
        let nullTurn = agreed(320, 80, status: "pending", turn: NSNull(), agree: false, peerReady: false)
        XCTAssertEqual(nullTurn.otherOfferAlpha, CGFloat(0.5))
        XCTAssertEqual(nullTurn.sendTag, justAcceptTag)
        XCTAssertTrue(nullTurn.resolved.hidesThreeDots)

        let nilViewer = agreed(320, 80, status: "pending", turn: "peer", viewer: nil, agree: true, peerReady: false)
        XCTAssertTrue(nilViewer.resolved.offer.showsAccept)
        XCTAssertFalse(nilViewer.resolved.offer.showsWaiting)
        XCTAssertEqual(nilViewer.otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(nilViewer.sendTag, justAcceptTag)
        XCTAssertFalse(TradeTurnPolicy.idsMatch("peer", nil))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )

        let spaced = agreed(
            320,
            80,
            status: " bike ",
            turn: " bike ",
            viewer: "bike",
            waiting: false,
            agree: true,
            peerReady: false
        )
        XCTAssertEqual(spaced.resolved.offer.status, " bike ")
        XCTAssertNotEqual(spaced.resolved.offer.status, "bike")
        XCTAssertTrue(spaced.resolved.offer.showsAccept)
        XCTAssertFalse(spaced.resolved.offer.showsWaiting)
        XCTAssertEqual(spaced.otherOfferAlpha, CGFloat(1))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(" bike ", "bike"))
        let spacedWaits = agreed(
            320,
            80,
            status: "pending",
            turn: " bike ",
            viewer: "bike",
            waiting: true,
            agree: true,
            peerReady: false
        )
        XCTAssertTrue(spacedWaits.resolved.offer.showsWaiting)
        XCTAssertEqual(spacedWaits.resolved.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(spacedWaits.resolved.sendAlpha, CGFloat(0))
        XCTAssertEqual(spacedWaits.agreement.otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(spacedWaits.otherOfferAlpha, CGFloat(1))
        XCTAssertNotEqual(spacedWaits.otherOfferAlpha, spacedWaits.resolved.otherOfferAlpha)
        XCTAssertEqual(spacedWaits.resolved.sendAlpha, CGFloat(0))
        XCTAssertFalse(spacedWaits.appliedReceiptHide)
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: " bike ",
            viewerId: "bike",
            waitingTurnEnabled: false
        ))
        XCTAssertTrue(HLSwappViewController.showsWaitingForReply(
            turnUserId: " bike ",
            viewerId: "bike",
            waitingTurnEnabled: true
        ))

        let waiting = agreed(320, 80, status: "pending", turn: "peer", viewer: "me", waiting: true, agree: true, peerReady: false)
        XCTAssertTrue(waiting.resolved.offer.showsWaiting)
        XCTAssertTrue(waiting.resolved.offer.hidesSend)
        XCTAssertEqual(waiting.resolved.sendAlpha, CGFloat(0))
        XCTAssertEqual(waiting.resolved.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(waiting.resolved.centralLabelAlpha, CGFloat(1))
        XCTAssertFalse(waiting.resolved.hidesThreeDots)
        XCTAssertNil(waiting.resolved.offer.sendTag)
        XCTAssertEqual(waiting.otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(waiting.otherUserAlpha, CGFloat(1))
        XCTAssertEqual(waiting.resolved.sendAlpha, CGFloat(0))
        XCTAssertFalse(waiting.appliedReceiptHide)
        XCTAssertEqual(waiting.sendTag, justAcceptTag)
        let waitingDimmed = agreed(320, 80, status: "pending", turn: "peer", viewer: "me", waiting: true, agree: false, peerReady: true)
        XCTAssertEqual(waitingDimmed.otherOfferAlpha, CGFloat(0.5))
        XCTAssertEqual(waitingDimmed.resolved.sendAlpha, CGFloat(0))
        XCTAssertEqual(waitingDimmed.sendTag, closeDealTag)
        XCTAssertFalse(waitingDimmed.appliedReceiptHide)
        let waitingClosed = agreed(320, 80, status: "closed", turn: "peer", viewer: "me", waiting: true, agree: true, peerReady: false)
        XCTAssertFalse(waitingClosed.resolved.offer.showsWaiting)
        XCTAssertNil(waitingClosed.agreement.otherOfferAlpha)
        XCTAssertEqual(waitingClosed.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(waitingClosed.resolved.sendAlpha, CGFloat(0))

        let receiptAsAccept = agreed(
            320,
            80,
            status: "review",
            agree: true,
            peerReady: false,
            justAccept: productsReceivedTag,
            closeDeal: closeDealTag,
            receipt: productsReceivedTag
        )
        XCTAssertEqual(receiptAsAccept.sendTag, productsReceivedTag)
        XCTAssertEqual(receiptAsAccept.agreement.otherOfferAlpha, CGFloat(1))
        XCTAssertTrue(receiptAsAccept.appliedReceiptHide)
        XCTAssertEqual(receiptAsAccept.otherOfferAlpha, CGFloat(0))
        XCTAssertNotEqual(receiptAsAccept.otherOfferAlpha, receiptAsAccept.agreement.otherOfferAlpha)
        let receiptClearedByPeer = agreed(
            320,
            80,
            status: "review",
            agree: true,
            peerReady: true,
            justAccept: productsReceivedTag,
            closeDeal: closeDealTag,
            receipt: productsReceivedTag
        )
        XCTAssertEqual(receiptClearedByPeer.sendTag, closeDealTag)
        XCTAssertFalse(receiptClearedByPeer.appliedReceiptHide)
        XCTAssertEqual(receiptClearedByPeer.otherOfferAlpha, CGFloat(1))
        let closeDealIsReceipt = agreed(
            320,
            80,
            status: "review",
            agree: true,
            peerReady: true,
            justAccept: justAcceptTag,
            closeDeal: productsReceivedTag,
            receipt: productsReceivedTag
        )
        XCTAssertEqual(closeDealIsReceipt.sendTag, productsReceivedTag)
        XCTAssertTrue(closeDealIsReceipt.appliedReceiptHide)
        XCTAssertEqual(closeDealIsReceipt.otherOfferAlpha, CGFloat(0))
        let closeDealUnused = agreed(
            320,
            80,
            status: "review",
            agree: true,
            peerReady: false,
            justAccept: justAcceptTag,
            closeDeal: productsReceivedTag,
            receipt: productsReceivedTag
        )
        XCTAssertEqual(closeDealUnused.sendTag, justAcceptTag)
        XCTAssertFalse(closeDealUnused.appliedReceiptHide)
        XCTAssertEqual(closeDealUnused.otherOfferAlpha, CGFloat(1))

        let dimmedThenHidden = agreed(
            320,
            80,
            status: "pending",
            agree: false,
            peerReady: false,
            justAccept: productsReceivedTag,
            closeDeal: closeDealTag,
            receipt: productsReceivedTag
        )
        XCTAssertEqual(dimmedThenHidden.agreement.otherOfferAlpha, CGFloat(0.5))
        XCTAssertTrue(dimmedThenHidden.appliedReceiptHide)
        XCTAssertEqual(dimmedThenHidden.otherOfferAlpha, CGFloat(0))
        XCTAssertNotEqual(dimmedThenHidden.otherOfferAlpha, CGFloat(0.5))
        let closedThenHidden = agreed(
            320,
            80,
            status: "closed",
            agree: false,
            peerReady: false,
            justAccept: productsReceivedTag,
            closeDeal: closeDealTag,
            receipt: productsReceivedTag
        )
        XCTAssertEqual(closedThenHidden.agreement.otherOfferAlpha, CGFloat(0.5))
        XCTAssertTrue(closedThenHidden.appliedReceiptHide)
        XCTAssertEqual(closedThenHidden.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(closedThenHidden.resolved.sendAlpha, CGFloat(0))
        let agreedClosedHidden = agreed(
            320,
            80,
            status: "closed",
            agree: true,
            peerReady: false,
            justAccept: productsReceivedTag,
            closeDeal: closeDealTag,
            receipt: productsReceivedTag
        )
        XCTAssertNil(agreedClosedHidden.agreement.otherOfferAlpha)
        XCTAssertTrue(agreedClosedHidden.appliedReceiptHide)
        XCTAssertEqual(agreedClosedHidden.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(agreedClosedHidden.otherUserAlpha, CGFloat(1))

        let passedReceipt = agreed(
            320,
            80,
            status: "review",
            agree: true,
            peerReady: false,
            justAccept: 7,
            closeDeal: 8,
            receipt: 7
        )
        XCTAssertEqual(passedReceipt.resolved.offer.sendTag, 7)
        XCTAssertNotEqual(passedReceipt.resolved.offer.sendTag, productsReceivedTag)
        XCTAssertEqual(passedReceipt.sendTag, 7)
        XCTAssertTrue(passedReceipt.appliedReceiptHide)
        XCTAssertEqual(passedReceipt.otherOfferAlpha, CGFloat(0))
        let differentReceipt = agreed(
            320,
            80,
            status: "review",
            agree: true,
            peerReady: false,
            justAccept: productsReceivedTag,
            closeDeal: closeDealTag,
            receipt: 7
        )
        XCTAssertEqual(differentReceipt.resolved.offer.sendTag, 7)
        XCTAssertEqual(differentReceipt.sendTag, productsReceivedTag)
        XCTAssertFalse(differentReceipt.appliedReceiptHide)
        XCTAssertEqual(differentReceipt.otherOfferAlpha, CGFloat(1))

        let oddTags = [0, -1, 43909, 90440, 90442, Int.max, Int.min]
        for tag in oddTags {
            let shown = agreed(
                320,
                80,
                status: "review",
                agree: true,
                peerReady: false,
                justAccept: tag,
                closeDeal: closeDealTag,
                receipt: productsReceivedTag
            )
            XCTAssertNotEqual(tag, productsReceivedTag)
            XCTAssertEqual(shown.sendTag, tag)
            XCTAssertFalse(shown.appliedReceiptHide)
            XCTAssertEqual(shown.otherOfferAlpha, CGFloat(1))
            let peer = agreed(
                320,
                80,
                status: "pending",
                agree: false,
                peerReady: true,
                justAccept: justAcceptTag,
                closeDeal: tag,
                receipt: productsReceivedTag
            )
            XCTAssertEqual(peer.sendTag, tag)
            XCTAssertFalse(peer.appliedReceiptHide)
            XCTAssertEqual(peer.otherOfferAlpha, CGFloat(0.5))
        }
        let minHides = agreed(
            320,
            80,
            status: "pending",
            agree: true,
            peerReady: false,
            justAccept: Int.min,
            closeDeal: Int.max,
            receipt: Int.min
        )
        XCTAssertEqual(minHides.sendTag, Int.min)
        XCTAssertTrue(minHides.appliedReceiptHide)
        XCTAssertEqual(minHides.otherOfferAlpha, CGFloat(0))
        let maxSurvives = agreed(
            320,
            80,
            status: "pending",
            agree: true,
            peerReady: true,
            justAccept: Int.min,
            closeDeal: Int.max,
            receipt: Int.min
        )
        XCTAssertEqual(maxSurvives.sendTag, Int.max)
        XCTAssertFalse(maxSurvives.appliedReceiptHide)
        XCTAssertEqual(maxSurvives.otherOfferAlpha, CGFloat(1))

        let fractional = agreed(320.5, 40.25, status: "a&b", turn: "P1", viewer: "p1", agree: true, peerReady: false)
        assertShell(fractional, viewWidth: 320.5, otherWidth: 40.25)
        XCTAssertEqual(fractional.resolved.opening.otherUserOriginX, CGFloat(280.25))
        XCTAssertNotEqual(fractional.resolved.opening.otherUserOriginX, CGFloat(780.25))
        XCTAssertEqual(fractional.resolved.offer.status, "a&b")
        XCTAssertNotEqual(fractional.resolved.offer.status, "a%26b")
        XCTAssertNotEqual(fractional.resolved.offer.status, FormFieldPolicy.encoded("a&b"))
        XCTAssertEqual(fractional.otherOfferAlpha, CGFloat(1))
        let widerPeer = agreed(80, 320, status: "P1", turn: "p1", viewer: "P1", agree: false, peerReady: false)
        assertShell(widerPeer, viewWidth: 80, otherWidth: 320)
        XCTAssertEqual(widerPeer.resolved.opening.otherUserOriginX, CGFloat(-240))
        XCTAssertNotEqual(widerPeer.resolved.opening.otherUserOriginX, CGFloat(240))
        XCTAssertEqual(widerPeer.resolved.offer.status, "P1")
        XCTAssertNotEqual(widerPeer.resolved.offer.status, "p1")
        XCTAssertEqual(widerPeer.otherOfferAlpha, CGFloat(0.5))
        let negativeStored = agreed(0, 500, status: " bike ", agree: true, peerReady: false)
        assertShell(negativeStored, viewWidth: 0, otherWidth: 500)
        XCTAssertEqual(negativeStored.resolved.opening.otherUserOriginX, CGFloat(-500))
        XCTAssertNotEqual(negativeStored.resolved.opening.otherUserOriginX, CGFloat(0))
        XCTAssertNotEqual(negativeStored.resolved.offer.status, "bike")
        let landed = agreed(0, 0, status: "pending", agree: true, peerReady: false)
        XCTAssertEqual(landed.resolved.opening.otherUserOriginX, CGFloat(0))
        XCTAssertEqual(landed.resolved.opening.otherUserOriginX, landed.resolved.opening.myUserOriginX)
        let equalWidths = agreed(320, 320, status: "pending", agree: false, peerReady: false)
        XCTAssertEqual(equalWidths.resolved.opening.otherUserOriginX, CGFloat(0))
        XCTAssertEqual(equalWidths.resolved.opening.otherUserOriginX, equalWidths.resolved.opening.myUserOriginX)
        XCTAssertEqual(equalWidths.otherOfferAlpha, CGFloat(0.5))

        XCTAssertEqual(agreed(50, 0, status: "pending", agree: true, peerReady: false).resolved.opening.addTradeRoomAlpha, CGFloat(0))
        XCTAssertEqual(agreed(49, 0, status: "review", agree: false, peerReady: false).resolved.opening.addTradeRoomAlpha, CGFloat(0))
        XCTAssertEqual(agreed(51, 10, status: "closed", agree: true, peerReady: false).resolved.opening.addTradeRoomAlpha, CGFloat(0))
        XCTAssertEqual(agreed(CGFloat(Int.min), 0, status: "pending", agree: true, peerReady: false).resolved.opening.addTradeRoomAlpha, CGFloat(0))
        XCTAssertTrue(SessionListPolicy.roomsFull(currentCount: 100, maxTrades: 3))
        XCTAssertEqual(agreed(3, 0, status: "pending", agree: true, peerReady: false).resolved.opening.addTradeRoomAlpha, CGFloat(0))
        let lobby = HLSwappViewController.lobbyPageChrome(maxTrades: 3, pastTrades: [], viewerId: "a&b")
        XCTAssertEqual(lobby.addTradeRoomAlpha, CGFloat(1))
        XCTAssertNotEqual(lobby.addTradeRoomAlpha, onScreen.resolved.opening.addTradeRoomAlpha)
        let lobbyCap = HLSwappViewController.lobbyPageChrome(maxTrades: 50, pastTrades: [], viewerId: "a&b")
        XCTAssertEqual(lobbyCap.addTradeRoomAlpha, CGFloat(0.3))
        XCTAssertNotEqual(lobbyCap.addTradeRoomAlpha, onScreen.resolved.opening.addTradeRoomAlpha)
        XCTAssertFalse(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 50))
        XCTAssertTrue(HLSwappViewController.shouldGrantExtraTradeRoom(maxTrades: 49))

        let parked = HLSwappViewController.emptyTradeRoomChrome(
            initialOtherUserX: onScreen.resolved.opening.initialOtherUserX
        )
        XCTAssertEqual(parked.otherUserOriginX, CGFloat(740))
        XCTAssertNotEqual(parked.otherUserOriginX, onScreen.resolved.opening.otherUserOriginX)
        XCTAssertEqual(parked.otherOfferAlpha, CGFloat(0))
        XCTAssertNotEqual(parked.otherOfferAlpha, onScreen.otherOfferAlpha)

        let unread: NSDictionary = [
            "owner_id": "a&b",
            "other_id": " bike ",
            "owner_unread": NSNumber(value: 4),
            "status": "review"
        ]
        XCTAssertTrue(onScreen.resolved.opening.hidesPastChatBadge)
        let lobbyUnread = HLSwappViewController.lobbyPageChrome(
            maxTrades: 3,
            pastTrades: [unread],
            viewerId: "a&b"
        )
        XCTAssertTrue(lobbyUnread.showsPastChatBadge)
        XCTAssertEqual(lobbyUnread.pastChatCount, 4)
        XCTAssertEqual(lobbyUnread.pastChatPeerId, " bike ")
        XCTAssertNotEqual(lobbyUnread.pastChatPeerId, "bike")

        XCTAssertNil(onScreen.resolved.opening.chatButtonAlpha)
        let dimmedChat = TradeTurnPolicy.chatButtonAlpha(
            bids: ["only"] as [Any],
            turnValue: "me",
            viewerId: "me"
        )
        XCTAssertEqual(Double(dimmedChat ?? -1), Double(TradeTurnPolicy.chatDimmedAlpha), accuracy: 0.0001)
        let fullChat = TradeTurnPolicy.chatButtonAlpha(
            bids: ["a", "b"] as [Any],
            turnValue: "me",
            viewerId: "me"
        )
        XCTAssertEqual(Double(fullChat ?? -1), Double(TradeTurnPolicy.chatFullAlpha), accuracy: 0.0001)
        XCTAssertNil(TradeTurnPolicy.chatButtonAlpha(bids: nil, turnValue: "me", viewerId: "me"))
        XCTAssertNil(TradeTurnPolicy.chatButtonAlpha(bids: NSNull(), turnValue: "peer", viewerId: "me"))
        XCTAssertNil(onScreen.resolved.opening.chatButtonAlpha)

        let ownerReadyOnly = tradeReadyFixture(
            ownerId: "owner",
            otherId: "peer",
            ownerReady: true,
            otherReady: false
        )
        XCTAssertTrue(TradeReadyPolicy.viewerIsReady(trade: ownerReadyOnly, viewerId: "owner"))
        XCTAssertFalse(TradeReadyPolicy.peerIsReady(trade: ownerReadyOnly, viewerId: "owner"))
        let ownerReadyRow = agreed(320, 80, status: "review", agree: true, peerReady: false)
        expectTag(ownerReadyRow, peerReady: false)
        XCTAssertEqual(ownerReadyRow.otherOfferAlpha, CGFloat(1))
        XCTAssertFalse(ownerReadyRow.appliedReceiptHide)

        let peerReadyTrade = tradeReadyFixture(
            ownerId: "owner",
            otherId: "peer",
            ownerReady: false,
            otherReady: true
        )
        XCTAssertTrue(TradeReadyPolicy.peerIsReady(trade: peerReadyTrade, viewerId: "owner"))
        XCTAssertFalse(TradeReadyPolicy.viewerIsReady(trade: peerReadyTrade, viewerId: "owner"))
        XCTAssertFalse(TradeReadyPolicy.peerIsReady(trade: peerReadyTrade, viewerId: nil))
        XCTAssertFalse(TradeReadyPolicy.peerIsReady(trade: nil, viewerId: "owner"))
        XCTAssertFalse(TradeReadyPolicy.viewerIsReady(trade: nil, viewerId: "owner"))
        let peerReadyRow = agreed(320, 80, status: "review", agree: true, peerReady: true)
        expectTag(peerReadyRow, peerReady: true)
        XCTAssertEqual(peerReadyRow.sendTag, closeDealTag)

        let blankIds = tradeReadyFixture(ownerId: "", otherId: "", ownerReady: false, otherReady: true)
        XCTAssertTrue(TradeReadyPolicy.peerIsReady(trade: blankIds, viewerId: ""))
        XCTAssertFalse(TradeReadyPolicy.peerIsReady(trade: blankIds, viewerId: " "))
        let spacedOwner = tradeReadyFixture(
            ownerId: " bike ",
            otherId: "peer",
            ownerReady: false,
            otherReady: true
        )
        XCTAssertFalse(TradeReadyPolicy.peerIsReady(trade: spacedOwner, viewerId: "bike"))
        XCTAssertTrue(TradeReadyPolicy.peerIsReady(trade: spacedOwner, viewerId: " bike "))
        let encodedOwner = tradeReadyFixture(
            ownerId: "a&b",
            otherId: "a%26b",
            ownerReady: false,
            otherReady: true
        )
        XCTAssertTrue(TradeReadyPolicy.peerIsReady(trade: encodedOwner, viewerId: "a&b"))
        XCTAssertFalse(TradeReadyPolicy.peerIsReady(trade: encodedOwner, viewerId: "a%26b"))
        XCTAssertNotEqual("a&b", "a%26b")
        let casedOwner = tradeReadyFixture(
            ownerId: "P1",
            otherId: "p1",
            ownerReady: false,
            otherReady: true
        )
        XCTAssertTrue(TradeReadyPolicy.peerIsReady(trade: casedOwner, viewerId: "P1"))
        XCTAssertFalse(TradeReadyPolicy.peerIsReady(trade: casedOwner, viewerId: "p1"))

        let freshTrade = HulaTrade()
        XCTAssertFalse(freshTrade.other_agree)
        let fromTrade = agreed(320, 80, status: "pending", agree: freshTrade.other_agree, peerReady: false)
        XCTAssertEqual(fromTrade.otherOfferAlpha, CGFloat(0.5))
        XCTAssertEqual(fromTrade.otherUserAlpha, CGFloat(0.5))
        freshTrade.other_agree = true
        let agreedTrade = agreed(320, 80, status: "closed", agree: freshTrade.other_agree, peerReady: false)
        XCTAssertEqual(agreedTrade.otherUserAlpha, CGFloat(1))
        XCTAssertNil(agreedTrade.agreement.otherOfferAlpha)
        XCTAssertEqual(agreedTrade.otherOfferAlpha, CGFloat(0))
        XCTAssertFalse(agreedTrade.appliedReceiptHide)

        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "a&b",
            buttonTag: productsReceivedTag,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    /// After agreement, the current-chat badge and the chat button are
    /// independent. The badge is this trade's `peerChatContext` count only.
    /// It shows when that count is greater than 0. One bid dims the button
    /// only when the turn string matches the viewer. A nil viewer does not
    /// match. The receipt hide still runs after chat and forces the other
    /// offer to 0 only when the stored tag is still the products-received
    /// tag. Do not fold this into `agreedTradeAfterResolved`. Do not trim.
    /// Do not case-fold. Do not percent-encode.
    func testResolvedTradeChatChromeKeepsBadgeAndFirstBidDimIndependent() {
        let vc = HLSwappViewController()
        let productsReceivedTag = 90441
        let justAcceptTag = 1
        let closeDealTag = 91053
        let oneBid = ["only"] as [Any]
        let twoBids = ["a", "b"] as [Any]
        let nsOne = NSMutableArray()
        nsOne.add("only")
        let nsTwo = NSMutableArray()
        nsTwo.add("a")
        nsTwo.add("b")
        XCTAssertEqual(vc.kTagProductsReceived, productsReceivedTag)
        XCTAssertEqual(vc.kTagJustAccept, justAcceptTag)
        XCTAssertEqual(vc.kTagCloseDeal, closeDealTag)
        XCTAssertEqual(CommonUtils.intFromJSON(10.9 as Double), 10)
        XCTAssertEqual(CommonUtils.intFromJSON(Float(10.9)), 10)
        XCTAssertEqual(CommonUtils.intFromJSON(4 as Int), 4)
        XCTAssertEqual(CommonUtils.intFromJSON(NSNumber(value: 10.9)), 10)
        XCTAssertEqual(CommonUtils.intFromJSON(NSNumber(value: -3)), -3)
        XCTAssertNil(CommonUtils.intFromJSON(true))
        XCTAssertNil(CommonUtils.intFromJSON(false))
        XCTAssertNil(CommonUtils.intFromJSON("4"))
        XCTAssertNil(CommonUtils.intFromJSON(NSNull()))
        XCTAssertNil(CommonUtils.intFromJSON(nil))

        func agreed(
            _ viewWidth: CGFloat,
            _ otherWidth: CGFloat,
            status: Any?,
            turn: Any? = "peer",
            viewer: String? = nil,
            waiting: Bool = false,
            agree: Bool,
            peerReady: Bool,
            justAccept: Int = 1,
            closeDeal: Int = 91053,
            receipt: Int = 90441
        ) -> AgreedTradeAfterResolved {
            let opening = HLSwappViewController.tradeRoomOpeningChrome(
                viewWidth: viewWidth,
                otherUserWidth: otherWidth
            )
            let resolved = HLSwappViewController.resolvedTradeAfterOpening(
                opening: opening,
                status: status,
                turnUserId: turn,
                viewerId: viewer,
                waitingTurnEnabled: waiting,
                productsReceivedTag: receipt
            )
            return HLSwappViewController.agreedTradeAfterResolved(
                resolved: resolved,
                otherAgree: agree,
                peerReady: peerReady,
                justAcceptTag: justAccept,
                closeDealTag: closeDeal,
                productsReceivedTag: receipt
            )
        }

        func chrome(
            agreed: AgreedTradeAfterResolved?,
            peerId: String,
            unread: Int,
            bids: Any?,
            turn: Any?,
            viewer: String?,
            receipt: Int = 90441
        ) -> ResolvedTradeChatChrome {
            return HLSwappViewController.resolvedTradeChatChrome(
                agreed: agreed,
                peerId: peerId,
                unread: unread,
                bids: bids,
                turnValue: turn,
                viewerId: viewer,
                productsReceivedTag: receipt
            )
        }

        func fromTrade(
            _ trade: NSDictionary,
            viewer: String,
            agreed: AgreedTradeAfterResolved?,
            receipt: Int = 90441
        ) -> ResolvedTradeChatChrome {
            let peer = HLSwappViewController.peerChatContext(from: trade, viewerId: viewer)
            return chrome(
                agreed: agreed,
                peerId: peer.peerId,
                unread: peer.unread,
                bids: trade.object(forKey: "bids"),
                turn: trade.object(forKey: "turn_user_id"),
                viewer: viewer,
                receipt: receipt
            )
        }

        func expectAlpha(
            _ value: CGFloat?,
            _ expected: CGFloat,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            XCTAssertEqual(Double(value ?? -1), Double(expected), accuracy: 0.0001, file: file, line: line)
        }

        func deal(_ row: ResolvedTradeChatChrome) -> AgreedTradeAfterResolved {
            return row.agreed!
        }

        func assertShell(
            _ row: ResolvedTradeChatChrome,
            viewWidth: CGFloat,
            otherWidth: CGFloat,
            file: StaticString = #file,
            line: UInt = #line
        ) {
            let counterparty = viewWidth - otherWidth
            XCTAssertEqual(deal(row).resolved.opening.otherUserOriginX, counterparty, file: file, line: line)
            XCTAssertEqual(deal(row).resolved.opening.initialOtherUserX, counterparty, file: file, line: line)
            XCTAssertEqual(deal(row).resolved.opening.myUserOriginX, CGFloat(0), file: file, line: line)
            XCTAssertNotEqual(deal(row).resolved.opening.otherUserOriginX, counterparty + 500, file: file, line: line)
            XCTAssertNotEqual(deal(row).resolved.opening.myUserOriginX, CGFloat(-500), file: file, line: line)
            XCTAssertEqual(deal(row).resolved.opening.addTradeRoomAlpha, CGFloat(0), file: file, line: line)
            XCTAssertNotEqual(deal(row).resolved.opening.addTradeRoomAlpha, CGFloat(1), file: file, line: line)
            XCTAssertNotEqual(deal(row).resolved.opening.addTradeRoomAlpha, CGFloat(0.3), file: file, line: line)
            XCTAssertNil(deal(row).resolved.opening.chatButtonAlpha, file: file, line: line)
            XCTAssertNil(deal(row).resolved.opening.hidesCurrentChatBadge, file: file, line: line)
            XCTAssertTrue(deal(row).resolved.opening.hidesPastChatBadge, file: file, line: line)
            XCTAssertEqual(deal(row).resolved.opening.sendAlpha, CGFloat(1), file: file, line: line)
        }

        let pending = agreed(320, 80, status: "pending", turn: "me", viewer: "me", agree: true, peerReady: false)
        let ownerTrade: NSDictionary = [
            "owner_id": "a&b",
            "other_id": " bike ",
            "owner_unread": NSNumber(value: 4),
            "other_unread": NSNumber(value: 9),
            "turn_user_id": "a&b",
            "status": "pending",
            "bids": nsOne
        ]
        let shown = fromTrade(ownerTrade, viewer: "a&b", agreed: pending)
        assertShell(shown, viewWidth: 320, otherWidth: 80)
        XCTAssertEqual(shown.peerId, " bike ")
        XCTAssertNotEqual(shown.peerId, "bike")
        XCTAssertEqual(shown.unread, 4)
        XCTAssertNotEqual(shown.unread, 13)
        XCTAssertNotEqual(shown.unread, 9)
        XCTAssertEqual(shown.currentChatText, "4")
        XCTAssertFalse(shown.hidesCurrentChatBadge)
        expectAlpha(shown.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)
        XCTAssertNil(deal(shown).resolved.opening.chatButtonAlpha)
        XCTAssertEqual(shown.otherOfferAlpha, CGFloat(1))
        XCTAssertFalse(shown.appliedPostChatReceiptHide)
        XCTAssertEqual(deal(shown).sendTag, justAcceptTag)
        XCTAssertEqual(deal(shown).resolved.sendAlpha, CGFloat(1))
        XCTAssertFalse(deal(shown).resolved.hidesThreeDots)
        XCTAssertEqual(deal(shown).otherUserAlpha, CGFloat(1))

        let encodedViewer = fromTrade(ownerTrade, viewer: "a%26b", agreed: pending)
        XCTAssertEqual(encodedViewer.peerId, "a&b")
        XCTAssertNotEqual(encodedViewer.peerId, "a%26b")
        XCTAssertEqual(encodedViewer.unread, 9)
        XCTAssertEqual(encodedViewer.currentChatText, "9")
        expectAlpha(encodedViewer.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
        XCTAssertNotEqual("a&b", "a%26b")

        let spacedOwner = fromTrade(ownerTrade, viewer: " bike ", agreed: pending)
        XCTAssertEqual(spacedOwner.unread, 9)
        XCTAssertNotEqual(spacedOwner.peerId, "bike")
        let cased: NSDictionary = [
            "owner_id": "P1",
            "other_id": "p1",
            "owner_unread": NSNumber(value: 2),
            "other_unread": NSNumber(value: 6),
            "turn_user_id": "P1",
            "bids": nsOne
        ]
        let upper = fromTrade(cased, viewer: "P1", agreed: pending)
        XCTAssertEqual(upper.peerId, "p1")
        XCTAssertEqual(upper.unread, 2)
        XCTAssertEqual(upper.currentChatText, "2")
        expectAlpha(upper.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)
        let lower = fromTrade(cased, viewer: "p1", agreed: pending)
        XCTAssertEqual(lower.peerId, "P1")
        XCTAssertNotEqual(lower.peerId, "p1")
        XCTAssertEqual(lower.unread, 6)
        expectAlpha(lower.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
        XCTAssertNotEqual("P1", "p1")

        let missingOwner: NSDictionary = [
            "other_id": "peer",
            "owner_unread": NSNumber(value: 2),
            "other_unread": NSNumber(value: 8),
            "turn_user_id": "",
            "bids": nsOne
        ]
        let emptyViewer = fromTrade(missingOwner, viewer: "", agreed: pending)
        XCTAssertEqual(emptyViewer.peerId, "peer")
        XCTAssertEqual(emptyViewer.unread, 2)
        XCTAssertEqual(emptyViewer.currentChatText, "2")
        expectAlpha(emptyViewer.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)
        let nullOwner: NSDictionary = [
            "owner_id": NSNull(),
            "other_id": "peer",
            "owner_unread": NSNumber(value: 2),
            "other_unread": NSNumber(value: 8)
        ]
        let nullMatch = fromTrade(nullOwner, viewer: "", agreed: pending)
        XCTAssertEqual(nullMatch.peerId, "peer")
        XCTAssertEqual(nullMatch.unread, 2)
        let numericOwner: NSDictionary = [
            "owner_id": NSNumber(value: 1),
            "other_id": "peer",
            "owner_unread": NSNumber(value: 2),
            "other_unread": NSNumber(value: 5),
            "turn_user_id": "1",
            "bids": nsOne
        ]
        let numeric = fromTrade(numericOwner, viewer: "1", agreed: pending)
        XCTAssertEqual(numeric.peerId, "")
        XCTAssertEqual(numeric.unread, 5)
        XCTAssertEqual(numeric.currentChatText, "5")
        expectAlpha(numeric.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)

        let fractional: NSDictionary = [
            "owner_id": "me",
            "other_id": "peer",
            "owner_unread": NSNumber(value: 10.9),
            "turn_user_id": "me",
            "bids": nsTwo
        ]
        let truncated = fromTrade(fractional, viewer: "me", agreed: pending)
        XCTAssertEqual(truncated.unread, 10)
        XCTAssertEqual(truncated.currentChatText, "10")
        XCTAssertNotEqual(truncated.currentChatText, "10.9")
        expectAlpha(truncated.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
        XCTAssertFalse(truncated.hidesCurrentChatBadge)

        let negativeTrade: NSDictionary = [
            "owner_id": "me",
            "other_id": "peer",
            "owner_unread": NSNumber(value: -3)
        ]
        let negative = fromTrade(negativeTrade, viewer: "me", agreed: pending)
        XCTAssertEqual(negative.unread, -3)
        XCTAssertNotEqual(negative.unread, 0)
        XCTAssertNil(negative.currentChatText)
        XCTAssertTrue(negative.hidesCurrentChatBadge)
        XCTAssertNil(negative.chatButtonAlpha)

        let hiddenCounts: [NSDictionary] = [
            ["owner_id": "me", "other_id": "peer"] as NSDictionary,
            ["owner_id": "me", "other_id": "peer", "owner_unread": NSNull()] as NSDictionary,
            ["owner_id": "me", "other_id": "peer", "owner_unread": true] as NSDictionary,
            ["owner_id": "me", "other_id": "peer", "owner_unread": false] as NSDictionary,
            ["owner_id": "me", "other_id": "peer", "owner_unread": "4"] as NSDictionary,
            ["owner_id": "me", "other_id": "peer", "owner_unread": NSNumber(value: 0)] as NSDictionary
        ]
        for trade in hiddenCounts {
            let row = fromTrade(trade, viewer: "me", agreed: pending)
            XCTAssertEqual(row.unread, 0)
            XCTAssertNil(row.currentChatText)
            XCTAssertTrue(row.hidesCurrentChatBadge)
            XCTAssertNotEqual(row.currentChatText, "1")
            XCTAssertNotEqual(row.currentChatText, "4")
        }
        let boolNumber: NSDictionary = [
            "owner_id": "me",
            "other_id": "peer",
            "owner_unread": NSNumber(value: true)
        ]
        let boolRow = fromTrade(boolNumber, viewer: "me", agreed: pending)
        XCTAssertEqual(boolRow.unread, 0)
        XCTAssertTrue(boolRow.hidesCurrentChatBadge)

        let huge = chrome(
            agreed: pending,
            peerId: "peer",
            unread: Int.max,
            bids: nil,
            turn: "me",
            viewer: "me"
        )
        XCTAssertEqual(huge.currentChatText, "\(Int.max)")
        XCTAssertFalse(huge.hidesCurrentChatBadge)
        XCTAssertNil(huge.chatButtonAlpha)
        let tiny = chrome(
            agreed: pending,
            peerId: "peer",
            unread: Int.min,
            bids: oneBid,
            turn: "me",
            viewer: "me"
        )
        XCTAssertEqual(tiny.unread, Int.min)
        XCTAssertNil(tiny.currentChatText)
        XCTAssertTrue(tiny.hidesCurrentChatBadge)
        expectAlpha(tiny.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)

        let unreadOnly = chrome(
            agreed: pending,
            peerId: "peer",
            unread: 1,
            bids: twoBids,
            turn: "me",
            viewer: "me"
        )
        XCTAssertEqual(unreadOnly.currentChatText, "1")
        expectAlpha(unreadOnly.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
        let bidOnly = chrome(
            agreed: pending,
            peerId: "peer",
            unread: 0,
            bids: oneBid,
            turn: "me",
            viewer: "me"
        )
        XCTAssertTrue(bidOnly.hidesCurrentChatBadge)
        XCTAssertNil(bidOnly.currentChatText)
        expectAlpha(bidOnly.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)
        let both = chrome(
            agreed: pending,
            peerId: "peer",
            unread: 1,
            bids: oneBid,
            turn: "me",
            viewer: "me"
        )
        XCTAssertEqual(both.currentChatText, "1")
        expectAlpha(both.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)

        let emptyBids = chrome(agreed: pending, peerId: "peer", unread: 0, bids: [] as [Any], turn: "me", viewer: "me")
        expectAlpha(emptyBids.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
        XCTAssertTrue(emptyBids.hidesCurrentChatBadge)
        let missingBids: [Any?] = [nil, NSNull(), "only", NSNumber(value: 1), true]
        for bids in missingBids {
            let row = chrome(agreed: pending, peerId: "peer", unread: 3, bids: bids, turn: "me", viewer: "me")
            XCTAssertNil(row.chatButtonAlpha)
            XCTAssertNil(deal(row).resolved.opening.chatButtonAlpha)
            XCTAssertEqual(row.currentChatText, "3")
            XCTAssertEqual(row.otherOfferAlpha, CGFloat(1))
        }

        let nilViewer = chrome(
            agreed: pending,
            peerId: "owner",
            unread: 0,
            bids: oneBid,
            turn: "me",
            viewer: nil
        )
        expectAlpha(nilViewer.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
        XCTAssertTrue(nilViewer.hidesCurrentChatBadge)
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, "me"))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )
        let emptyIds = chrome(agreed: pending, peerId: "", unread: 0, bids: oneBid, turn: "", viewer: "")
        expectAlpha(emptyIds.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)
        let spacedTurn = chrome(agreed: pending, peerId: " bike ", unread: 0, bids: oneBid, turn: " bike ", viewer: "bike")
        expectAlpha(spacedTurn.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
        XCTAssertEqual(spacedTurn.peerId, " bike ")
        XCTAssertNotEqual(spacedTurn.peerId, "bike")
        let spacedMatch = chrome(agreed: pending, peerId: " bike ", unread: 0, bids: oneBid, turn: " bike ", viewer: " bike ")
        expectAlpha(spacedMatch.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)
        let encodedTurn = chrome(agreed: pending, peerId: "a&b", unread: 0, bids: oneBid, turn: "a&b", viewer: "a%26b")
        expectAlpha(encodedTurn.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
        XCTAssertNotEqual(encodedTurn.peerId, "a%26b")
        let encodedMatch = chrome(agreed: pending, peerId: "a&b", unread: 0, bids: oneBid, turn: "a&b", viewer: "a&b")
        expectAlpha(encodedMatch.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)
        let casedTurn = chrome(agreed: pending, peerId: "P1", unread: 0, bids: oneBid, turn: "P1", viewer: "p1")
        expectAlpha(casedTurn.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
        let casedMatch = chrome(agreed: pending, peerId: "P1", unread: 0, bids: oneBid, turn: "P1", viewer: "P1")
        expectAlpha(casedMatch.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)

        let nsTrade: NSDictionary = [
            "owner_id": "me",
            "other_id": "peer",
            "owner_unread": NSNumber(value: 1),
            "bids": nsOne,
            "turn_user_id": "me"
        ]
        let nsRow = fromTrade(nsTrade, viewer: "me", agreed: pending)
        XCTAssertEqual(nsRow.currentChatText, "1")
        expectAlpha(nsRow.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)
        let nsTwoTrade: NSDictionary = [
            "owner_id": "me",
            "other_id": "peer",
            "owner_unread": NSNumber(value: 1),
            "bids": nsTwo,
            "turn_user_id": "me"
        ]
        let nsTwoRow = fromTrade(nsTwoTrade, viewer: "me", agreed: pending)
        expectAlpha(nsTwoRow.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
        XCTAssertEqual(nsTwoRow.currentChatText, "1")

        let nonStringTurns: [Any?] = [nil, NSNull(), NSNumber(value: 1), NSNumber(value: 10.9), true, false]
        for turn in nonStringTurns {
            let row = agreed(320, 80, status: "pending", turn: turn, viewer: "me", agree: true, peerReady: false)
            let chat = chrome(agreed: row, peerId: "peer", unread: 0, bids: oneBid, turn: turn, viewer: "me")
            XCTAssertEqual(deal(chat).sendTag, justAcceptTag)
            XCTAssertNotEqual(deal(chat).sendTag, productsReceivedTag)
            XCTAssertTrue(chat.hidesCurrentChatBadge)
            expectAlpha(chat.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
            XCTAssertEqual(chat.otherOfferAlpha, CGFloat(1))
            XCTAssertFalse(chat.appliedPostChatReceiptHide)
            XCTAssertEqual(deal(chat).resolved.sendAlpha, CGFloat(1))
        }

        let plainStatuses = [
            " closed ", "Closed", "Review", "preview", " ", "\n", "a&b", "P1", " bike ",
            String(repeating: Character("🙂"), count: 1)
        ]
        for status in plainStatuses {
            let row = agreed(320, 80, status: status, turn: "peer", viewer: "me", agree: true, peerReady: false)
            let chat = chrome(agreed: row, peerId: " bike ", unread: 4, bids: twoBids, turn: "peer", viewer: "me")
            XCTAssertEqual(deal(chat).resolved.offer.status, status)
            XCTAssertNotEqual(deal(chat).resolved.offer.status, "closed")
            XCTAssertNotEqual(deal(chat).resolved.offer.status, "ended")
            XCTAssertNotEqual(deal(chat).resolved.offer.status, "review")
            XCTAssertEqual(chat.currentChatText, "4")
            XCTAssertEqual(chat.peerId, " bike ")
            expectAlpha(chat.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
            XCTAssertEqual(chat.otherOfferAlpha, CGFloat(1))
            XCTAssertFalse(chat.appliedPostChatReceiptHide)
            XCTAssertEqual(deal(chat).sendTag, justAcceptTag)
        }
        XCTAssertNotEqual(" bike ", "bike")
        XCTAssertNotEqual("a&b", FormFieldPolicy.encoded("a&b"))

        let emptyCasts: [Any?] = [nil, "", NSNull(), NSNumber(value: 1), true, false]
        for status in emptyCasts {
            let row = agreed(320, 80, status: status, turn: "peer", viewer: nil, agree: true, peerReady: false)
            let chat = chrome(agreed: row, peerId: "peer", unread: 1, bids: nil, turn: "peer", viewer: nil)
            XCTAssertEqual(deal(chat).resolved.offer.status, "")
            XCTAssertEqual(chat.otherOfferAlpha, CGFloat(1))
            XCTAssertEqual(chat.currentChatText, "1")
            XCTAssertNil(chat.chatButtonAlpha)
            XCTAssertFalse(chat.appliedPostChatReceiptHide)
        }

        let review = agreed(320, 80, status: "review", agree: true, peerReady: false)
        let reviewChat = chrome(agreed: review, peerId: "peer", unread: 2, bids: oneBid, turn: "peer", viewer: "me")
        XCTAssertEqual(review.otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(review.resolved.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(reviewChat.otherOfferAlpha, CGFloat(1))
        XCTAssertNotEqual(reviewChat.otherOfferAlpha, review.resolved.otherOfferAlpha)
        XCTAssertFalse(reviewChat.appliedPostChatReceiptHide)
        XCTAssertEqual(deal(reviewChat).sendTag, justAcceptTag)
        XCTAssertEqual(reviewChat.currentChatText, "2")
        expectAlpha(reviewChat.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
        XCTAssertEqual(deal(reviewChat).resolved.sendAlpha, CGFloat(1))
        XCTAssertTrue(deal(reviewChat).resolved.hidesThreeDots)

        let reviewDim = agreed(320, 80, status: "review", agree: false, peerReady: false)
        let reviewDimChat = chrome(agreed: reviewDim, peerId: "peer", unread: 0, bids: oneBid, turn: "me", viewer: "me")
        XCTAssertEqual(reviewDimChat.otherOfferAlpha, CGFloat(0.5))
        XCTAssertNotEqual(reviewDimChat.otherOfferAlpha, CGFloat(0))
        XCTAssertFalse(reviewDimChat.appliedPostChatReceiptHide)
        XCTAssertTrue(reviewDimChat.hidesCurrentChatBadge)
        expectAlpha(reviewDimChat.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)

        let closed = agreed(320, 80, status: "closed", agree: true, peerReady: false)
        let closedChat = chrome(agreed: closed, peerId: "peer", unread: 6, bids: oneBid, turn: "me", viewer: "me")
        XCTAssertNil(closed.agreement.otherOfferAlpha)
        XCTAssertEqual(closedChat.otherOfferAlpha, CGFloat(0))
        XCTAssertFalse(closedChat.appliedPostChatReceiptHide)
        XCTAssertEqual(deal(closedChat).otherUserAlpha, CGFloat(1))
        XCTAssertEqual(deal(closedChat).resolved.sendAlpha, CGFloat(0))
        XCTAssertEqual(closedChat.currentChatText, "6")
        expectAlpha(closedChat.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)
        let ended = agreed(320, 80, status: "ended", agree: true, peerReady: true)
        let endedChat = chrome(agreed: ended, peerId: "peer", unread: 0, bids: nil, turn: "peer", viewer: "me")
        XCTAssertEqual(endedChat.otherOfferAlpha, CGFloat(0))
        XCTAssertFalse(endedChat.appliedPostChatReceiptHide)
        XCTAssertEqual(deal(endedChat).sendTag, closeDealTag)
        XCTAssertTrue(endedChat.hidesCurrentChatBadge)
        XCTAssertNil(endedChat.chatButtonAlpha)
        XCTAssertEqual(deal(endedChat).resolved.sendAlpha, CGFloat(0))
        let closedDim = agreed(320, 80, status: "closed", agree: false, peerReady: false)
        let closedDimChat = chrome(agreed: closedDim, peerId: "peer", unread: 1, bids: twoBids, turn: "me", viewer: "me")
        XCTAssertEqual(closedDimChat.otherOfferAlpha, CGFloat(0.5))
        XCTAssertNotEqual(closedDimChat.otherOfferAlpha, CGFloat(0))
        XCTAssertFalse(closedDimChat.appliedPostChatReceiptHide)
        expectAlpha(closedDimChat.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)

        let receiptAsAccept = agreed(
            320, 80, status: "review", agree: true, peerReady: false,
            justAccept: productsReceivedTag, closeDeal: closeDealTag, receipt: productsReceivedTag
        )
        let hiddenOffer = chrome(
            agreed: receiptAsAccept, peerId: "peer", unread: 3, bids: oneBid, turn: "me", viewer: "me"
        )
        XCTAssertTrue(hiddenOffer.appliedPostChatReceiptHide)
        XCTAssertEqual(hiddenOffer.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(deal(hiddenOffer).agreement.otherOfferAlpha, CGFloat(1))
        XCTAssertNotEqual(hiddenOffer.otherOfferAlpha ?? CGFloat(-1), deal(hiddenOffer).agreement.otherOfferAlpha ?? CGFloat(-1))
        XCTAssertEqual(hiddenOffer.currentChatText, "3")
        expectAlpha(hiddenOffer.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)
        XCTAssertEqual(deal(hiddenOffer).resolved.sendAlpha, CGFloat(1))
        let peerClears = agreed(
            320, 80, status: "review", agree: true, peerReady: true,
            justAccept: productsReceivedTag, closeDeal: closeDealTag, receipt: productsReceivedTag
        )
        let peerChat = chrome(agreed: peerClears, peerId: "peer", unread: 3, bids: oneBid, turn: "peer", viewer: "me")
        XCTAssertEqual(deal(peerChat).sendTag, closeDealTag)
        XCTAssertFalse(peerChat.appliedPostChatReceiptHide)
        XCTAssertEqual(peerChat.otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(peerChat.currentChatText, "3")
        expectAlpha(peerChat.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
        XCTAssertTrue(deal(peerChat).resolved.hidesThreeDots)
        let pendingPeer = agreed(320, 80, status: "pending", agree: true, peerReady: true)
        let pendingPeerChat = chrome(
            agreed: pendingPeer, peerId: "peer", unread: 1, bids: oneBid, turn: "me", viewer: "me"
        )
        XCTAssertEqual(deal(pendingPeerChat).sendTag, closeDealTag)
        XCTAssertFalse(deal(pendingPeerChat).resolved.hidesThreeDots)
        XCTAssertFalse(pendingPeerChat.appliedPostChatReceiptHide)
        XCTAssertEqual(pendingPeerChat.otherOfferAlpha, CGFloat(1))
        expectAlpha(pendingPeerChat.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)
        let closeDealIsReceipt = agreed(
            320, 80, status: "pending", agree: false, peerReady: true,
            justAccept: justAcceptTag, closeDeal: productsReceivedTag, receipt: productsReceivedTag
        )
        let closeHidden = chrome(agreed: closeDealIsReceipt, peerId: "peer", unread: 0, bids: nil, turn: nil, viewer: "me")
        XCTAssertTrue(closeHidden.appliedPostChatReceiptHide)
        XCTAssertEqual(closeHidden.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(deal(closeHidden).agreement.otherOfferAlpha, CGFloat(0.5))
        XCTAssertNil(closeHidden.chatButtonAlpha)
        XCTAssertTrue(closeHidden.hidesCurrentChatBadge)
        let passedReceipt = agreed(
            320, 80, status: "pending", agree: true, peerReady: false,
            justAccept: 7, closeDeal: 8, receipt: 7
        )
        let passed = chrome(agreed: passedReceipt, peerId: "peer", unread: 1, bids: twoBids, turn: "me", viewer: "me", receipt: 7)
        XCTAssertTrue(passed.appliedPostChatReceiptHide)
        XCTAssertEqual(passed.otherOfferAlpha, CGFloat(0))
        XCTAssertNotEqual(deal(passed).sendTag, productsReceivedTag)
        let differentReceipt = agreed(
            320, 80, status: "review", agree: true, peerReady: false,
            justAccept: productsReceivedTag, closeDeal: closeDealTag, receipt: 7
        )
        let different = chrome(
            agreed: differentReceipt, peerId: "peer", unread: 1, bids: oneBid, turn: "me", viewer: "me", receipt: 7
        )
        XCTAssertFalse(different.appliedPostChatReceiptHide)
        XCTAssertEqual(different.otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(deal(different).sendTag, productsReceivedTag)

        let oddTags = [0, -1, 43909, 90440, 90442, Int.max, Int.min]
        for tag in oddTags {
            let shownTag = agreed(
                320, 80, status: "review", agree: true, peerReady: false,
                justAccept: tag, closeDeal: closeDealTag, receipt: productsReceivedTag
            )
            let chat = chrome(agreed: shownTag, peerId: "peer", unread: 1, bids: nil, turn: "me", viewer: "me")
            XCTAssertEqual(deal(chat).sendTag, tag)
            XCTAssertFalse(chat.appliedPostChatReceiptHide)
            XCTAssertEqual(chat.otherOfferAlpha, CGFloat(1))
            XCTAssertEqual(chat.currentChatText, "1")
        }

        let waiting = agreed(
            320, 80, status: "pending", turn: "peer", viewer: "me", waiting: true, agree: true, peerReady: false
        )
        let waitingChat = chrome(agreed: waiting, peerId: "peer", unread: 2, bids: oneBid, turn: "peer", viewer: "me")
        XCTAssertTrue(waiting.resolved.offer.showsWaiting)
        XCTAssertEqual(waiting.resolved.sendAlpha, CGFloat(0))
        XCTAssertEqual(waitingChat.otherOfferAlpha, CGFloat(1))
        XCTAssertEqual(deal(waitingChat).resolved.sendAlpha, CGFloat(0))
        XCTAssertEqual(waitingChat.currentChatText, "2")
        expectAlpha(waitingChat.chatButtonAlpha, TradeTurnPolicy.chatFullAlpha)
        XCTAssertFalse(waitingChat.appliedPostChatReceiptHide)
        XCTAssertFalse(HLSwappViewController.showsWaitingForReply(
            turnUserId: "peer", viewerId: "me", waitingTurnEnabled: false
        ))
        XCTAssertFalse(HLSwappViewController.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: justAcceptTag,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))

        let bare = chrome(agreed: nil, peerId: "peer", unread: 4, bids: oneBid, turn: "me", viewer: "me")
        XCTAssertNil(bare.agreed)
        XCTAssertNil(bare.otherOfferAlpha)
        XCTAssertFalse(bare.appliedPostChatReceiptHide)
        XCTAssertEqual(bare.currentChatText, "4")
        expectAlpha(bare.chatButtonAlpha, TradeTurnPolicy.chatDimmedAlpha)
        XCTAssertNotEqual(bare.otherOfferAlpha ?? CGFloat(-1), CGFloat(0))

        let widths: [(CGFloat, CGFloat, CGFloat)] = [
            (320, 80, 240),
            (320.5, 40.25, 280.25),
            (80, 320, -240),
            (0, 500, -500),
            (0, 0, 0),
            (320, 320, 0)
        ]
        for triple in widths {
            let row = agreed(triple.0, triple.1, status: "pending", agree: true, peerReady: false)
            let chat = chrome(agreed: row, peerId: "peer", unread: 1, bids: nil, turn: "peer", viewer: "me")
            assertShell(chat, viewWidth: triple.0, otherWidth: triple.1)
            XCTAssertEqual(deal(chat).resolved.opening.otherUserOriginX, triple.2)
            XCTAssertEqual(chat.otherOfferAlpha, CGFloat(1))
            XCTAssertEqual(deal(chat).resolved.opening.addTradeRoomAlpha, CGFloat(0))
        }
        XCTAssertEqual(
            agreed(50, 0, status: "pending", agree: true, peerReady: false).resolved.opening.addTradeRoomAlpha,
            CGFloat(0)
        )
        XCTAssertTrue(SessionListPolicy.roomsFull(currentCount: 100, maxTrades: 3))
        XCTAssertEqual(
            agreed(3, 0, status: "pending", agree: true, peerReady: false).resolved.opening.addTradeRoomAlpha,
            CGFloat(0)
        )
        let lobby = HLSwappViewController.lobbyPageChrome(maxTrades: 3, pastTrades: [], viewerId: "a&b")
        XCTAssertEqual(lobby.addTradeRoomAlpha, CGFloat(1))
        XCTAssertNotEqual(lobby.addTradeRoomAlpha, pending.resolved.opening.addTradeRoomAlpha)
        let lobbyCap = HLSwappViewController.lobbyPageChrome(maxTrades: 50, pastTrades: [], viewerId: "a&b")
        XCTAssertEqual(lobbyCap.addTradeRoomAlpha, CGFloat(0.3))
        let earlier: NSDictionary = [
            "owner_id": "a&b",
            "other_id": "x",
            "owner_unread": NSNumber(value: 3)
        ]
        let later: NSDictionary = [
            "owner_id": "a&b",
            "other_id": " bike ",
            "owner_unread": NSNumber(value: 4)
        ]
        let lobbyUnread = HLSwappViewController.lobbyPageChrome(
            maxTrades: 3,
            pastTrades: [earlier, later],
            viewerId: "a&b"
        )
        XCTAssertEqual(lobbyUnread.pastChatCount, 4)
        XCTAssertNotEqual(lobbyUnread.pastChatCount, 7)
        XCTAssertEqual(lobbyUnread.pastChatPeerId, " bike ")
        let currentOnly = fromTrade(earlier, viewer: "a&b", agreed: pending)
        XCTAssertEqual(currentOnly.unread, 3)
        XCTAssertEqual(currentOnly.currentChatText, "3")
        XCTAssertNotEqual(currentOnly.unread, lobbyUnread.pastChatCount)
        XCTAssertNotEqual(currentOnly.peerId, lobbyUnread.pastChatPeerId)

        let parked = HLSwappViewController.emptyTradeRoomChrome(
            initialOtherUserX: pending.resolved.opening.initialOtherUserX
        )
        XCTAssertEqual(parked.chatButtonAlpha, CGFloat(0))
        XCTAssertNotNil(parked.chatButtonAlpha)
        XCTAssertNil(pending.resolved.opening.chatButtonAlpha)
        XCTAssertEqual(parked.otherOfferAlpha, CGFloat(0))
        XCTAssertNotEqual(parked.otherOfferAlpha, shown.otherOfferAlpha)
        XCTAssertTrue(parked.hidesCurrentChatBadge)
        XCTAssertFalse(shown.hidesCurrentChatBadge)

        let ownerReady = tradeReadyFixture(ownerId: "owner", otherId: "peer", ownerReady: true, otherReady: false)
        XCTAssertFalse(TradeReadyPolicy.peerIsReady(trade: ownerReady, viewerId: "owner"))
        XCTAssertTrue(TradeReadyPolicy.viewerIsReady(trade: ownerReady, viewerId: "owner"))
        let ownerReadyChat = chrome(
            agreed: agreed(320, 80, status: "pending", agree: true, peerReady: false),
            peerId: "peer",
            unread: 1,
            bids: nil,
            turn: "owner",
            viewer: "owner"
        )
        XCTAssertEqual(deal(ownerReadyChat).sendTag, justAcceptTag)
        XCTAssertNotEqual(deal(ownerReadyChat).sendTag, closeDealTag)
        XCTAssertFalse(deal(ownerReadyChat).resolved.hidesThreeDots)
        let peerReadyTrade = tradeReadyFixture(ownerId: "owner", otherId: "peer", ownerReady: false, otherReady: true)
        XCTAssertTrue(TradeReadyPolicy.peerIsReady(trade: peerReadyTrade, viewerId: "owner"))
        XCTAssertFalse(TradeReadyPolicy.peerIsReady(trade: peerReadyTrade, viewerId: nil))
        XCTAssertFalse(TradeReadyPolicy.peerIsReady(trade: nil, viewerId: "owner"))
    }

    func testResolvedTradePeerRefreshReloadsOnlyWhenRawPeerChanges() {
        let base = "https://api.example.test/v1/"
        let productsReceivedTag = 90441
        let justAcceptTag = 1
        let closeDealTag = 91053
        let vc = HLSwappViewController()
        XCTAssertEqual(vc.kTagProductsReceived, productsReceivedTag)
        XCTAssertEqual(vc.kTagJustAccept, justAcceptTag)
        XCTAssertEqual(vc.kTagCloseDeal, closeDealTag)
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )

        func peerRefresh(_ previous: String, _ peer: String) -> ResolvedTradePeerRefresh {
            return HLSwappViewController.resolvedTradePeerRefresh(
                previousPeerId: previous,
                peerId: peer,
                apiBase: base
            )
        }

        func expectURL(_ value: String?, _ peer: String, file: StaticString = #file, line: UInt = #line) {
            XCTAssertEqual(
                value,
                HLSwappViewController.userNickURL(apiBase: base, userId: peer),
                file: file,
                line: line
            )
            XCTAssertEqual(
                peerRefresh("old", peer).imageURL,
                CommonUtils.sharedInstance.userImageURL(userId: peer),
                file: file,
                line: line
            )
        }

        let first = peerRefresh("", "peer")
        XCTAssertTrue(first.shouldReload)
        XCTAssertEqual(first.previousPeerId, "")
        XCTAssertEqual(first.storedPeerId, "peer")
        XCTAssertNotEqual(first.storedPeerId, "")
        expectURL(first.nickURL, "peer")
        XCTAssertTrue((first.nickURL ?? "").contains("/users/peer/nick"))
        XCTAssertTrue((first.imageURL ?? "").contains("/users/peer/image"))
        let again = peerRefresh(first.storedPeerId, "peer")
        XCTAssertFalse(again.shouldReload)
        XCTAssertNil(again.imageURL)
        XCTAssertNil(again.nickURL)
        XCTAssertEqual(again.storedPeerId, "peer")

        let sameEmpty = peerRefresh("", "")
        XCTAssertFalse(sameEmpty.shouldReload)
        XCTAssertNil(sameEmpty.imageURL)
        XCTAssertNil(sameEmpty.nickURL)
        XCTAssertEqual(sameEmpty.storedPeerId, "")

        let spaced = peerRefresh("", " bike ")
        XCTAssertTrue(spaced.shouldReload)
        XCTAssertEqual(spaced.storedPeerId, " bike ")
        XCTAssertNotEqual(spaced.storedPeerId, "bike")
        XCTAssertNotEqual(spaced.storedPeerId, CommonUtils.encodedPathSegment(" bike "))
        XCTAssertNotEqual(spaced.storedPeerId, CommonUtils.displayNick(" bike "))
        expectURL(spaced.nickURL, " bike ")
        XCTAssertEqual(spaced.nickURL, base + "users/bike/nick")
        XCTAssertTrue((spaced.imageURL ?? "").contains("/users/bike/image"))
        XCTAssertFalse((spaced.nickURL ?? "").contains(" bike "))
        XCTAssertFalse((spaced.nickURL ?? "").contains("%20"))
        XCTAssertFalse((spaced.imageURL ?? "").contains("%20"))
        let spacedAgain = peerRefresh(" bike ", " bike ")
        XCTAssertFalse(spacedAgain.shouldReload)
        XCTAssertNil(spacedAgain.imageURL)
        XCTAssertNil(spacedAgain.nickURL)
        XCTAssertEqual(spacedAgain.storedPeerId, " bike ")
        let trimmedPeer = peerRefresh(" bike ", "bike")
        XCTAssertTrue(trimmedPeer.shouldReload)
        XCTAssertEqual(trimmedPeer.storedPeerId, "bike")
        XCTAssertNotEqual(trimmedPeer.storedPeerId, " bike ")

        let encoded = peerRefresh("a%26b", "a&b")
        XCTAssertTrue(encoded.shouldReload)
        XCTAssertEqual(encoded.storedPeerId, "a&b")
        XCTAssertNotEqual(encoded.storedPeerId, "a%26b")
        expectURL(encoded.nickURL, "a&b")
        XCTAssertEqual(encoded.nickURL, base + "users/a%26b/nick")
        XCTAssertTrue((encoded.imageURL ?? "").contains("/users/a%26b/image"))
        XCTAssertFalse((encoded.nickURL ?? "").contains("a&b"))
        XCTAssertFalse((encoded.imageURL ?? "").contains("a&b/image"))
        let encodedAgain = peerRefresh("a&b", "a&b")
        XCTAssertFalse(encodedAgain.shouldReload)
        XCTAssertNil(encodedAgain.nickURL)

        let cased = peerRefresh("p1", "P1")
        XCTAssertTrue(cased.shouldReload)
        XCTAssertEqual(cased.storedPeerId, "P1")
        XCTAssertNotEqual(cased.storedPeerId, "p1")
        expectURL(cased.nickURL, "P1")
        XCTAssertEqual(cased.nickURL, base + "users/P1/nick")
        XCTAssertTrue((cased.imageURL ?? "").contains("/users/P1/image"))
        XCTAssertFalse((cased.imageURL ?? "").contains("/users/p1/image"))
        XCTAssertFalse(peerRefresh("P1", "P1").shouldReload)

        let slashed = peerRefresh("", "a/b")
        XCTAssertTrue(slashed.shouldReload)
        XCTAssertEqual(slashed.storedPeerId, "a/b")
        XCTAssertNotEqual(slashed.storedPeerId, "a%2Fb")
        expectURL(slashed.nickURL, "a/b")
        XCTAssertEqual(slashed.nickURL, base + "users/a%2Fb/nick")
        XCTAssertTrue((slashed.imageURL ?? "").contains("/users/a%2Fb/image"))
        XCTAssertFalse((slashed.nickURL ?? "").contains("/users/a/b/"))
        XCTAssertFalse((slashed.imageURL ?? "").contains("/users/a/b/"))

        let blanks = ["", " ", "   ", "\n", "\t"]
        for peer in blanks {
            let row = peerRefresh("previous", peer)
            XCTAssertTrue(row.shouldReload)
            XCTAssertEqual(row.storedPeerId, peer)
            XCTAssertNil(CommonUtils.nonEmptyTrimmed(peer))
            XCTAssertEqual(row.imageURL, "")
            XCTAssertNil(row.nickURL)
            XCTAssertFalse((row.imageURL ?? "x").contains("users/"))
            XCTAssertNotEqual(row.imageURL, base + "users//image")
            XCTAssertNil(HLSwappViewController.userNickURL(apiBase: base, userId: peer))
            XCTAssertEqual(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\"Ada\"}")), "Ada")
        }
        XCTAssertTrue(peerRefresh("", " ").shouldReload)
        XCTAssertTrue(peerRefresh(" ", "\n").shouldReload)
        XCTAssertFalse(peerRefresh(" ", " ").shouldReload)
        XCTAssertFalse(peerRefresh("\n", "\n").shouldReload)
        XCTAssertEqual(peerRefresh(" ", " ").storedPeerId, " ")
        XCTAssertNil(peerRefresh("\n", "\n").imageURL)

        let opening = HLSwappViewController.tradeRoomOpeningChrome(viewWidth: 320, otherUserWidth: 80)
        let resolved = HLSwappViewController.resolvedTradeAfterOpening(
            opening: opening,
            status: "pending",
            turnUserId: "me",
            viewerId: "me",
            waitingTurnEnabled: false,
            productsReceivedTag: productsReceivedTag
        )
        let agreed = HLSwappViewController.agreedTradeAfterResolved(
            resolved: resolved,
            otherAgree: true,
            peerReady: false,
            justAcceptTag: justAcceptTag,
            closeDealTag: closeDealTag,
            productsReceivedTag: productsReceivedTag
        )
        let oneBid = NSMutableArray()
        oneBid.add("only")
        let trade: NSDictionary = [
            "owner_id": "me",
            "other_id": " bike ",
            "owner_unread": NSNumber(value: 1),
            "other_unread": NSNumber(value: 9),
            "turn_user_id": "me",
            "bids": oneBid
        ]
        let peer = HLSwappViewController.peerChatContext(from: trade, viewerId: "me")
        let chat = HLSwappViewController.resolvedTradeChatChrome(
            agreed: agreed,
            peerId: peer.peerId,
            unread: peer.unread,
            bids: trade.object(forKey: "bids"),
            turnValue: trade.object(forKey: "turn_user_id"),
            viewerId: "me",
            productsReceivedTag: productsReceivedTag
        )
        XCTAssertEqual(chat.peerId, " bike ")
        XCTAssertEqual(chat.unread, 1)
        XCTAssertEqual(chat.currentChatText, "1")
        XCTAssertFalse(chat.hidesCurrentChatBadge)
        XCTAssertEqual(Double(chat.chatButtonAlpha ?? -1), Double(TradeTurnPolicy.chatDimmedAlpha), accuracy: 0.0001)
        XCTAssertEqual(chat.otherOfferAlpha, CGFloat(1))
        XCTAssertFalse(chat.appliedPostChatReceiptHide)
        XCTAssertEqual(agreed.sendTag, justAcceptTag)
        let loaded = peerRefresh("", chat.peerId)
        XCTAssertTrue(loaded.shouldReload)
        XCTAssertEqual(loaded.storedPeerId, " bike ")
        XCTAssertEqual(chat.currentChatText, "1")
        XCTAssertEqual(Double(chat.chatButtonAlpha ?? -1), Double(TradeTurnPolicy.chatDimmedAlpha), accuracy: 0.0001)
        XCTAssertEqual(chat.unread, 1)
        let held = peerRefresh(loaded.storedPeerId, chat.peerId)
        XCTAssertFalse(held.shouldReload)
        XCTAssertNil(held.imageURL)
        XCTAssertNil(held.nickURL)
        XCTAssertEqual(chat.currentChatText, "1")
        XCTAssertFalse(chat.hidesCurrentChatBadge)

        let quiet: NSDictionary = [
            "owner_id": "me",
            "other_id": "peer",
            "owner_unread": NSNumber(value: 0),
            "turn_user_id": "peer"
        ]
        let quietPeer = HLSwappViewController.peerChatContext(from: quiet, viewerId: "me")
        let quietChat = HLSwappViewController.resolvedTradeChatChrome(
            agreed: agreed,
            peerId: quietPeer.peerId,
            unread: quietPeer.unread,
            bids: oneBid,
            turnValue: "peer",
            viewerId: "me",
            productsReceivedTag: productsReceivedTag
        )
        XCTAssertTrue(quietChat.hidesCurrentChatBadge)
        XCTAssertNil(quietChat.currentChatText)
        XCTAssertEqual(Double(quietChat.chatButtonAlpha ?? -1), Double(TradeTurnPolicy.chatFullAlpha), accuracy: 0.0001)
        XCTAssertFalse(peerRefresh("peer", quietChat.peerId).shouldReload)
        XCTAssertTrue(peerRefresh("", quietChat.peerId).shouldReload)

        func hide(_ tag: Int, receipt: Int = 90441) -> CGFloat? {
            return HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: tag,
                productsReceivedTag: receipt
            )
        }
        XCTAssertNil(hide(agreed.sendTag))
        XCTAssertNil(hide(justAcceptTag))
        XCTAssertNil(hide(closeDealTag))
        XCTAssertEqual(hide(productsReceivedTag), CGFloat(0))
        XCTAssertEqual(hide(7, receipt: 7), CGFloat(0))
        XCTAssertNil(hide(7, receipt: productsReceivedTag))
        XCTAssertNil(hide(justAcceptTag))
        let leftover = peerRefresh("peer", "peer")
        XCTAssertFalse(leftover.shouldReload)
        XCTAssertEqual(hide(productsReceivedTag), CGFloat(0))
        XCTAssertEqual(leftover.storedPeerId, "peer")
        let changed = peerRefresh("peer", "other")
        XCTAssertTrue(changed.shouldReload)
        XCTAssertNil(hide(closeDealTag))
        XCTAssertEqual(changed.storedPeerId, "other")

        let ready = HLSwappViewController.agreedTradeAfterResolved(
            resolved: resolved,
            otherAgree: true,
            peerReady: true,
            justAcceptTag: justAcceptTag,
            closeDealTag: closeDealTag,
            productsReceivedTag: productsReceivedTag
        )
        XCTAssertEqual(ready.sendTag, closeDealTag)
        XCTAssertNil(hide(ready.sendTag))
        XCTAssertNotEqual(ready.sendTag, productsReceivedTag)

        let empty = HLSwappViewController.emptyTradeRoomChrome(initialOtherUserX: 40)
        XCTAssertEqual(empty.chatButtonAlpha, CGFloat(0))
        XCTAssertEqual(empty.otherOfferAlpha, CGFloat(0))
        XCTAssertEqual(empty.addTradeRoomAlpha, CGFloat(0))
        let lobby = HLSwappViewController.lobbyPageChrome(
            maxTrades: 49,
            pastTrades: [],
            viewerId: "me"
        )
        XCTAssertEqual(lobby.addTradeRoomAlpha, CGFloat(1))
        let fullLobby = HLSwappViewController.lobbyPageChrome(
            maxTrades: 50,
            pastTrades: [],
            viewerId: "me"
        )
        XCTAssertEqual(fullLobby.addTradeRoomAlpha, CGFloat(0.3))

        XCTAssertEqual(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\"Ada\"}")), "Ada")
        XCTAssertEqual(HLSwappViewController.nickLabel(from: ["nick": "Ada"] as [String: String]), "Ada")
        XCTAssertEqual(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\" bike \"}")), " bike ")
        XCTAssertNotEqual(
            HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\" bike \"}")),
            CommonUtils.displayNick(" bike ")
        )
        XCTAssertNotEqual(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\" bike \"}")), "bike")
        XCTAssertEqual(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\"a&b\"}")), "a&b")
        XCTAssertNotEqual(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\"a&b\"}")), "a%26b")
        XCTAssertEqual(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\"P1\"}")), "P1")
        XCTAssertNotEqual(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\"P1\"}")), "p1")
        XCTAssertEqual(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\"\"}")), "")
        XCTAssertEqual(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\" \"}")), " ")
        XCTAssertEqual(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\"\\n\"}")), "\n")
        XCTAssertNil(HLSwappViewController.nickLabel(from: nickJSON("{}")))
        XCTAssertNil(HLSwappViewController.nickLabel(from: nickJSON("{\"name\":\"Ada\"}")))
        XCTAssertNil(HLSwappViewController.nickLabel(from: nickJSON("{\"Nick\":\"Ada\"}")))
        XCTAssertNil(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":1}")))
        XCTAssertNil(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":true}")))
        XCTAssertNil(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":false}")))
        XCTAssertNil(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":null}")))
        XCTAssertNil(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\"Ada\",\"n\":1}")))
        XCTAssertNil(HLSwappViewController.nickLabel(from: nickJSON("[{\"nick\":\"Ada\"}]")))
        XCTAssertNil(HLSwappViewController.nickLabel(from: nickJSON("\"Ada\"")))
        XCTAssertNil(HLSwappViewController.nickLabel(from: nickJSON("1")))
        XCTAssertNil(HLSwappViewController.nickLabel(from: nickJSON("null")))
        XCTAssertNil(HLSwappViewController.nickLabel(from: nil))
        XCTAssertNil(HLSwappViewController.nickLabel(from: NSNull()))
        let mixed: Any = ["nick": "Ada", "n": 1] as [String: Any]
        XCTAssertNil(HLSwappViewController.nickLabel(from: mixed))
        XCTAssertNil(HLSwappViewController.nickLabel(from: ["only"] as [String]))

        let fifteen = String(repeating: Character("b"), count: 15)
        let seventeen = String(repeating: Character("b"), count: 17)
        XCTAssertEqual(
            HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\"" + seventeen + "\"}")),
            fifteen + "..."
        )
        XCTAssertEqual(
            HLSwappViewController.nickLabel(from: ["nick": seventeen] as [String: String]),
            HLSwappViewController.otherUserNickLabel(seventeen)
        )
        let emoji = String(repeating: Character("🙂"), count: 1)
        XCTAssertEqual(HLSwappViewController.nickLabel(from: ["nick": emoji] as [String: String]), emoji)
        let many = String(repeating: Character("🙂"), count: 17)
        let emojiLabel = String(repeating: Character("🙂"), count: 15) + "..."
        XCTAssertEqual(
            HLSwappViewController.nickLabel(from: ["nick": many] as [String: String]),
            emojiLabel
        )
        XCTAssertFalse(emojiLabel.contains("%"))
        XCTAssertNotEqual(HLSwappViewController.nickLabel(from: ["nick": " bike "] as [String: String]), "bike")
    }

    func testSellerSheetFromStoredPeerUsesRawIdAndSkipsBlank() {
        let base = "https://api.example.test/v1/"
        let productsReceivedTag = 90441
        let justAcceptTag = 1
        let closeDealTag = 91053
        let vc = HLSwappViewController()
        XCTAssertEqual(vc.prevUser, "")
        XCTAssertFalse(vc.backFromChat)
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )

        func sheet(_ stored: String, _ httpOk: Bool, _ json: Any?) -> SellerSheetFromStoredPeer {
            return HLSwappViewController.sellerSheetFromStoredPeer(
                storedPeerId: stored,
                apiBase: base,
                httpOk: httpOk,
                json: json
            )
        }

        let userBody = nickJSON("{\"user\":{\"nick\":\"Ada\"}}")
        let emptyBody = nickJSON("{}")
        let mixedBody = nickJSON("{\"nick\":\"Ada\",\"n\":1}")

        let initial = sheet(vc.prevUser, true, userBody)
        XCTAssertEqual(initial.storedPeerId, "")
        XCTAssertEqual(initial.lookupUserId, "")
        XCTAssertNotEqual(initial.lookupUserId, "bike")
        XCTAssertNil(initial.profileURL)
        XCTAssertFalse(initial.shouldRequest)
        XCTAssertFalse(initial.presentsSellerSheet)
        XCTAssertFalse(initial.backFromChat)
        XCTAssertEqual(initial.storyboardIdentifier, "sellerHorizontal")
        XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: initial.lookupUserId))

        let refresh = HLSwappViewController.resolvedTradePeerRefresh(
            previousPeerId: vc.prevUser,
            peerId: " bike ",
            apiBase: base
        )
        XCTAssertTrue(refresh.shouldReload)
        XCTAssertEqual(refresh.storedPeerId, " bike ")
        XCTAssertNotEqual(refresh.storedPeerId, "bike")
        XCTAssertNotEqual(refresh.storedPeerId, CommonUtils.encodedPathSegment(" bike "))
        let spaced = sheet(refresh.storedPeerId, true, userBody)
        XCTAssertEqual(spaced.lookupUserId, " bike ")
        XCTAssertEqual(spaced.storedPeerId, " bike ")
        XCTAssertNotEqual(spaced.lookupUserId, "bike")
        XCTAssertNotEqual(spaced.lookupUserId, CommonUtils.encodedPathSegment(" bike "))
        XCTAssertNotEqual(spaced.lookupUserId, CommonUtils.displayNick(" bike "))
        XCTAssertTrue(spaced.shouldRequest)
        XCTAssertTrue(spaced.presentsSellerSheet)
        XCTAssertTrue(spaced.backFromChat)
        XCTAssertEqual(spaced.storyboardIdentifier, "sellerHorizontal")
        XCTAssertEqual(spaced.profileURL, HLDataManager.userProfileURL(apiBase: base, userId: " bike "))
        XCTAssertEqual(spaced.profileURL, CommonUtils.userResourceURL(apiBase: base, userId: " bike "))
        XCTAssertEqual(spaced.profileURL, base + "users/bike")
        XCTAssertEqual(spaced.profileURL, sheet("bike", true, userBody).profileURL)
        XCTAssertNotEqual(spaced.lookupUserId, sheet("bike", true, userBody).lookupUserId)
        XCTAssertFalse((spaced.profileURL ?? "").contains("%20"))
        XCTAssertFalse((spaced.profileURL ?? "").contains(" bike "))
        XCTAssertFalse((spaced.profileURL ?? "").hasSuffix("/nick"))
        XCTAssertFalse((spaced.profileURL ?? "").hasSuffix("/image"))
        XCTAssertNotEqual(spaced.profileURL, HLSwappViewController.userNickURL(apiBase: base, userId: " bike "))
        let held = HLSwappViewController.resolvedTradePeerRefresh(
            previousPeerId: refresh.storedPeerId,
            peerId: refresh.storedPeerId,
            apiBase: base
        )
        XCTAssertFalse(held.shouldReload)
        XCTAssertNil(held.nickURL)
        let secondTap = sheet(refresh.storedPeerId, true, emptyBody)
        XCTAssertTrue(secondTap.presentsSellerSheet)
        XCTAssertEqual(secondTap.lookupUserId, " bike ")

        let ampersand = sheet("a&b", true, emptyBody)
        XCTAssertEqual(ampersand.lookupUserId, "a&b")
        XCTAssertNotEqual(ampersand.lookupUserId, "a%26b")
        XCTAssertEqual(ampersand.profileURL, base + "users/a%26b")
        XCTAssertFalse((ampersand.profileURL ?? "").contains("a&b"))
        XCTAssertTrue(ampersand.presentsSellerSheet)
        XCTAssertFalse(sheet("a%26b", true, emptyBody).lookupUserId == "a&b")

        let slashed = sheet("a/b", true, emptyBody)
        XCTAssertEqual(slashed.lookupUserId, "a/b")
        XCTAssertNotEqual(slashed.lookupUserId, "a%2Fb")
        XCTAssertEqual(slashed.profileURL, base + "users/a%2Fb")
        XCTAssertFalse((slashed.profileURL ?? "").contains("/users/a/b"))
        XCTAssertTrue(slashed.presentsSellerSheet)

        let cased = sheet("P1", true, emptyBody)
        XCTAssertEqual(cased.lookupUserId, "P1")
        XCTAssertNotEqual(cased.lookupUserId, "p1")
        XCTAssertEqual(cased.profileURL, base + "users/P1")
        XCTAssertNotEqual(cased.profileURL, base + "users/p1")
        XCTAssertNotEqual(cased.lookupUserId, sheet("p1", true, emptyBody).lookupUserId)
        XCTAssertNotEqual(cased.profileURL, sheet("p1", true, emptyBody).profileURL)

        let blanks = ["", " ", "   ", "\n", "\t"]
        for stored in blanks {
            let row = sheet(stored, true, userBody)
            XCTAssertEqual(row.lookupUserId, stored)
            XCTAssertEqual(row.storedPeerId, stored)
            XCTAssertNil(CommonUtils.nonEmptyTrimmed(stored))
            XCTAssertNil(row.profileURL)
            XCTAssertFalse(row.shouldRequest)
            XCTAssertFalse(row.presentsSellerSheet)
            XCTAssertFalse(row.backFromChat)
            XCTAssertNil(HLDataManager.userProfileURL(apiBase: base, userId: row.lookupUserId))
            XCTAssertNil(HLSwappViewController.userNickURL(apiBase: base, userId: stored))
            XCTAssertEqual(row.storyboardIdentifier, "sellerHorizontal")
        }
        let blankRefresh = HLSwappViewController.resolvedTradePeerRefresh(
            previousPeerId: "peer",
            peerId: " ",
            apiBase: base
        )
        XCTAssertTrue(blankRefresh.shouldReload)
        XCTAssertEqual(blankRefresh.storedPeerId, " ")
        let blankTap = sheet(blankRefresh.storedPeerId, true, userBody)
        XCTAssertEqual(blankTap.lookupUserId, " ")
        XCTAssertNotEqual(blankTap.lookupUserId, "")
        XCTAssertNotEqual(blankTap.lookupUserId, "\n")
        XCTAssertFalse(blankTap.presentsSellerSheet)
        XCTAssertFalse(blankTap.backFromChat)
        let newlineRefresh = HLSwappViewController.resolvedTradePeerRefresh(
            previousPeerId: " ",
            peerId: "\n",
            apiBase: base
        )
        XCTAssertEqual(newlineRefresh.storedPeerId, "\n")
        XCTAssertFalse(sheet(newlineRefresh.storedPeerId, true, mixedBody).presentsSellerSheet)

        let failed = sheet(" bike ", false, userBody)
        XCTAssertTrue(failed.shouldRequest)
        XCTAssertEqual(failed.lookupUserId, " bike ")
        XCTAssertFalse(failed.presentsSellerSheet)
        XCTAssertFalse(failed.backFromChat)
        XCTAssertFalse(sheet("peer", true, nil).presentsSellerSheet)
        XCTAssertFalse(sheet("peer", true, NSNull()).presentsSellerSheet)
        XCTAssertTrue(sheet("peer", true, nil).shouldRequest)
        let rejected = ["null", "1", "true", "\"Ada\"", "[{\"user\":\"Ada\"}]"]
        for raw in rejected {
            let row = sheet("peer", true, nickJSON(raw))
            XCTAssertTrue(row.shouldRequest)
            XCTAssertEqual(row.lookupUserId, "peer")
            XCTAssertFalse(row.presentsSellerSheet)
            XCTAssertFalse(row.backFromChat)
        }
        XCTAssertTrue(sheet("peer", true, emptyBody).presentsSellerSheet)
        XCTAssertTrue(sheet("peer", true, emptyBody).backFromChat)
        XCTAssertTrue(sheet("peer", true, mixedBody).presentsSellerSheet)
        XCTAssertNil(HLSwappViewController.nickLabel(from: mixedBody))
        XCTAssertEqual(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\"Ada\"}")), "Ada")
        XCTAssertTrue(sheet("peer", true, nickJSON("{\"nick\":\"Ada\"}")).presentsSellerSheet)
        XCTAssertFalse(sheet("peer", false, emptyBody).presentsSellerSheet)
        XCTAssertEqual(sheet("a&b", false, emptyBody).lookupUserId, "a&b")

        let oneBid = NSMutableArray()
        oneBid.add("only")
        let trade: NSDictionary = [
            "owner_id": "me",
            "other_id": " bike ",
            "owner_unread": NSNumber(value: 1),
            "other_unread": NSNumber(value: 9),
            "turn_user_id": "me",
            "bids": oneBid
        ]
        let peer = HLSwappViewController.peerChatContext(from: trade, viewerId: "me")
        let opening = HLSwappViewController.tradeRoomOpeningChrome(viewWidth: 320, otherUserWidth: 80)
        let resolved = HLSwappViewController.resolvedTradeAfterOpening(
            opening: opening,
            status: "pending",
            turnUserId: "me",
            viewerId: "me",
            waitingTurnEnabled: false,
            productsReceivedTag: productsReceivedTag
        )
        let agreed = HLSwappViewController.agreedTradeAfterResolved(
            resolved: resolved,
            otherAgree: true,
            peerReady: false,
            justAcceptTag: justAcceptTag,
            closeDealTag: closeDealTag,
            productsReceivedTag: productsReceivedTag
        )
        let chat = HLSwappViewController.resolvedTradeChatChrome(
            agreed: agreed,
            peerId: peer.peerId,
            unread: peer.unread,
            bids: trade.object(forKey: "bids"),
            turnValue: trade.object(forKey: "turn_user_id"),
            viewerId: "me",
            productsReceivedTag: productsReceivedTag
        )
        XCTAssertEqual(chat.peerId, " bike ")
        XCTAssertEqual(chat.unread, 1)
        XCTAssertEqual(chat.currentChatText, "1")
        XCTAssertEqual(Double(chat.chatButtonAlpha ?? -1), Double(TradeTurnPolicy.chatDimmedAlpha), accuracy: 0.0001)
        let fromChat = sheet(chat.peerId, true, userBody)
        XCTAssertEqual(fromChat.lookupUserId, " bike ")
        XCTAssertTrue(fromChat.presentsSellerSheet)
        XCTAssertEqual(chat.unread, 1)
        XCTAssertEqual(chat.currentChatText, "1")
        XCTAssertFalse(chat.hidesCurrentChatBadge)
        XCTAssertEqual(agreed.sendTag, justAcceptTag)

        func hide(_ tag: Int) -> CGFloat? {
            return HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: tag,
                productsReceivedTag: productsReceivedTag
            )
        }
        XCTAssertNil(hide(justAcceptTag))
        XCTAssertNil(hide(closeDealTag))
        XCTAssertEqual(hide(productsReceivedTag), CGFloat(0))
        XCTAssertTrue(fromChat.presentsSellerSheet)
        XCTAssertEqual(fromChat.lookupUserId, " bike ")

        let empty = HLSwappViewController.emptyTradeRoomChrome(initialOtherUserX: 40)
        XCTAssertEqual(empty.addTradeRoomAlpha, CGFloat(0))
        XCTAssertEqual(empty.chatButtonAlpha, CGFloat(0))
        let lobby = HLSwappViewController.lobbyPageChrome(
            maxTrades: 49,
            pastTrades: [],
            viewerId: "me"
        )
        XCTAssertEqual(lobby.addTradeRoomAlpha, CGFloat(1))
        XCTAssertFalse(sheet("", true, userBody).presentsSellerSheet)
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: justAcceptTag,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    func testTradeRoomAppearSkipsBottomBarOnlyWhileReturning() {
        let base = "https://api.example.test/v1/"
        let productsReceivedTag = 90441
        let justAcceptTag = 1
        let closeDealTag = 91053
        let vc = HLSwappViewController()
        XCTAssertEqual(vc.prevUser, "")
        XCTAssertFalse(vc.backFromChat)
        XCTAssertEqual(vc.last_index_setup, 0)
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )

        func sheet(_ stored: String, _ httpOk: Bool, _ json: Any?) -> SellerSheetFromStoredPeer {
            return HLSwappViewController.sellerSheetFromStoredPeer(
                storedPeerId: stored,
                apiBase: base,
                httpOk: httpOk,
                json: json
            )
        }
        func appear(_ returning: Bool, _ index: Int) -> TradeRoomAppearChrome {
            return HLSwappViewController.tradeRoomAppearChrome(
                backFromChat: returning,
                lastIndexSetup: index
            )
        }
        func flagAfterSheet(_ current: Bool, _ row: SellerSheetFromStoredPeer) -> Bool {
            return HLSwappViewController.backFromChatAfterSellerSheet(
                current: current,
                sheet: row
            )
        }

        let userBody = nickJSON("{\"user\":{\"nick\":\"Ada\"}}")
        let emptyBody = nickJSON("{}")
        let mixedBody = nickJSON("{\"nick\":\"Ada\",\"n\":1}")

        let initial = sheet(vc.prevUser, true, userBody)
        XCTAssertFalse(initial.presentsSellerSheet)
        XCTAssertFalse(initial.backFromChat)
        XCTAssertEqual(initial.lookupUserId, "")
        var flag = flagAfterSheet(vc.backFromChat, initial)
        XCTAssertFalse(flag)
        let first = appear(flag, vc.last_index_setup)
        XCTAssertFalse(first.backFromChatBefore)
        XCTAssertTrue(first.shouldSetupBottomBar)
        XCTAssertEqual(first.shouldSetupBottomBar, !first.backFromChatBefore)
        XCTAssertEqual(first.setupIndex, 0)
        XCTAssertFalse(first.backFromChat)
        XCTAssertNotEqual(first.setupIndex, 1)

        let blanks = ["", " ", "   ", "\n", "\t"]
        for stored in blanks {
            let row = sheet(stored, true, userBody)
            XCTAssertEqual(row.lookupUserId, stored)
            XCTAssertEqual(row.storedPeerId, stored)
            XCTAssertNil(row.profileURL)
            XCTAssertFalse(row.shouldRequest)
            XCTAssertFalse(row.presentsSellerSheet)
            XCTAssertFalse(row.backFromChat)
            XCTAssertEqual(row.storyboardIdentifier, "sellerHorizontal")
            let kept = flagAfterSheet(false, row)
            XCTAssertFalse(kept)
            let shown = appear(kept, 0)
            XCTAssertTrue(shown.shouldSetupBottomBar)
            XCTAssertEqual(shown.setupIndex, 0)
            XCTAssertFalse(shown.backFromChat)
        }
        XCTAssertNotEqual(sheet(" ", true, userBody).lookupUserId, "")
        XCTAssertNotEqual(sheet(" ", true, userBody).lookupUserId, "\n")
        XCTAssertNotEqual(sheet("\n", true, userBody).lookupUserId, "\t")

        let refresh = HLSwappViewController.resolvedTradePeerRefresh(
            previousPeerId: "",
            peerId: " bike ",
            apiBase: base
        )
        XCTAssertTrue(refresh.shouldReload)
        XCTAssertEqual(refresh.storedPeerId, " bike ")
        XCTAssertNotEqual(refresh.storedPeerId, "bike")
        XCTAssertNotEqual(refresh.storedPeerId, CommonUtils.encodedPathSegment(" bike "))
        let spaced = sheet(refresh.storedPeerId, true, userBody)
        XCTAssertEqual(spaced.lookupUserId, " bike ")
        XCTAssertNotEqual(spaced.lookupUserId, "bike")
        XCTAssertTrue(spaced.presentsSellerSheet)
        XCTAssertTrue(spaced.backFromChat)
        XCTAssertEqual(spaced.profileURL, base + "users/bike")
        XCTAssertFalse((spaced.profileURL ?? "").contains("%20"))
        XCTAssertFalse((spaced.profileURL ?? "").hasSuffix("/nick"))
        flag = flagAfterSheet(false, spaced)
        XCTAssertTrue(flag)
        let skipped = appear(flag, 2)
        XCTAssertTrue(skipped.backFromChatBefore)
        XCTAssertFalse(skipped.shouldSetupBottomBar)
        XCTAssertEqual(skipped.shouldSetupBottomBar, !skipped.backFromChatBefore)
        XCTAssertEqual(skipped.setupIndex, 2)
        XCTAssertNotEqual(skipped.setupIndex, 0)
        XCTAssertNotEqual(skipped.setupIndex, 3)
        XCTAssertFalse(skipped.backFromChat)
        let rebuilt = appear(skipped.backFromChat, skipped.setupIndex)
        XCTAssertFalse(rebuilt.backFromChatBefore)
        XCTAssertTrue(rebuilt.shouldSetupBottomBar)
        XCTAssertEqual(rebuilt.setupIndex, 2)
        XCTAssertFalse(rebuilt.backFromChat)
        let held = HLSwappViewController.resolvedTradePeerRefresh(
            previousPeerId: refresh.storedPeerId,
            peerId: refresh.storedPeerId,
            apiBase: base
        )
        XCTAssertFalse(held.shouldReload)
        let secondTap = sheet(refresh.storedPeerId, true, emptyBody)
        XCTAssertTrue(secondTap.presentsSellerSheet)
        XCTAssertEqual(secondTap.lookupUserId, " bike ")
        flag = flagAfterSheet(rebuilt.backFromChat, secondTap)
        XCTAssertTrue(flag)
        XCTAssertFalse(appear(flag, 2).shouldSetupBottomBar)
        XCTAssertEqual(appear(flag, 2).setupIndex, 2)

        let ampersand = sheet("a&b", true, emptyBody)
        XCTAssertEqual(ampersand.lookupUserId, "a&b")
        XCTAssertNotEqual(ampersand.lookupUserId, "a%26b")
        XCTAssertEqual(ampersand.profileURL, base + "users/a%26b")
        XCTAssertTrue(ampersand.presentsSellerSheet)
        XCTAssertTrue(flagAfterSheet(false, ampersand))
        XCTAssertFalse(appear(flagAfterSheet(false, ampersand), 1).shouldSetupBottomBar)
        XCTAssertEqual(ampersand.lookupUserId, "a&b")

        let cased = sheet("P1", true, emptyBody)
        XCTAssertEqual(cased.lookupUserId, "P1")
        XCTAssertNotEqual(cased.lookupUserId, "p1")
        XCTAssertEqual(cased.profileURL, base + "users/P1")
        XCTAssertTrue(flagAfterSheet(false, cased))
        XCTAssertEqual(appear(true, -1).setupIndex, -1)
        XCTAssertFalse(appear(true, -1).shouldSetupBottomBar)
        XCTAssertEqual(appear(false, -1).setupIndex, -1)
        XCTAssertTrue(appear(false, -1).shouldSetupBottomBar)
        XCTAssertEqual(appear(false, Int.max).setupIndex, Int.max)
        XCTAssertNotEqual(appear(false, Int.max).setupIndex, 0)

        let failed = sheet(" bike ", false, userBody)
        XCTAssertTrue(failed.shouldRequest)
        XCTAssertFalse(failed.presentsSellerSheet)
        XCTAssertFalse(failed.backFromChat)
        XCTAssertFalse(flagAfterSheet(false, failed))
        XCTAssertTrue(appear(flagAfterSheet(false, failed), 4).shouldSetupBottomBar)
        XCTAssertEqual(appear(flagAfterSheet(false, failed), 4).setupIndex, 4)
        XCTAssertTrue(flagAfterSheet(true, failed))
        XCTAssertFalse(appear(flagAfterSheet(true, failed), 4).shouldSetupBottomBar)
        XCTAssertFalse(sheet("peer", true, nil).presentsSellerSheet)
        XCTAssertFalse(sheet("peer", true, NSNull()).presentsSellerSheet)
        XCTAssertFalse(flagAfterSheet(false, sheet("peer", true, nil)))
        XCTAssertFalse(flagAfterSheet(false, sheet("peer", true, NSNull())))
        let rejected = ["null", "1", "true", "\"Ada\"", "[{\"user\":\"Ada\"}]"]
        for raw in rejected {
            let row = sheet("peer", true, nickJSON(raw))
            XCTAssertFalse(row.presentsSellerSheet)
            XCTAssertFalse(row.backFromChat)
            XCTAssertFalse(flagAfterSheet(false, row))
            XCTAssertTrue(flagAfterSheet(true, row))
            XCTAssertTrue(appear(flagAfterSheet(false, row), 0).shouldSetupBottomBar)
            XCTAssertFalse(appear(flagAfterSheet(true, row), 5).shouldSetupBottomBar)
            XCTAssertEqual(appear(flagAfterSheet(true, row), 5).setupIndex, 5)
        }
        XCTAssertTrue(sheet("peer", true, emptyBody).presentsSellerSheet)
        XCTAssertTrue(sheet("peer", true, mixedBody).presentsSellerSheet)
        XCTAssertNil(HLSwappViewController.nickLabel(from: mixedBody))
        XCTAssertEqual(HLSwappViewController.nickLabel(from: nickJSON("{\"nick\":\"Ada\"}")), "Ada")
        XCTAssertTrue(flagAfterSheet(false, sheet("peer", true, mixedBody)))
        XCTAssertEqual(sheet("peer", true, mixedBody).lookupUserId, "peer")

        XCTAssertNil(HLSwappViewController.chatSegueBackFromChat(resolvedTrade: nil))
        var heldByChat = true
        if let returning = HLSwappViewController.chatSegueBackFromChat(resolvedTrade: nil) {
            heldByChat = returning
        }
        XCTAssertTrue(heldByChat)
        XCTAssertTrue(appear(heldByChat, 1).shouldSetupBottomBar == false)
        XCTAssertEqual(appear(heldByChat, 1).setupIndex, 1)
        let missingChat = ["_id": " bike "] as NSDictionary
        let missingConfig = HLSwappViewController.chatConfiguration(from: missingChat)
        XCTAssertEqual(missingConfig.tradeId, " bike ")
        XCTAssertNotEqual(missingConfig.tradeId, "bike")
        XCTAssertEqual(missingConfig.chat.count, 0)
        if let returning = HLSwappViewController.chatSegueBackFromChat(resolvedTrade: missingChat) {
            XCTAssertTrue(returning)
            flag = returning
        } else {
            XCTFail("a resolved trade sets backFromChat even when chat is missing")
        }
        XCTAssertTrue(flag)
        let fromMissingChat = appear(flag, 6)
        XCTAssertFalse(fromMissingChat.shouldSetupBottomBar)
        XCTAssertEqual(fromMissingChat.setupIndex, 6)
        XCTAssertFalse(fromMissingChat.backFromChat)
        XCTAssertTrue(appear(fromMissingChat.backFromChat, fromMissingChat.setupIndex).shouldSetupBottomBar)
        let nullChat = ["_id": "t", "chat": NSNull()] as NSDictionary
        XCTAssertEqual(HLSwappViewController.chatConfiguration(from: nullChat).tradeId, "t")
        XCTAssertEqual(HLSwappViewController.chatConfiguration(from: nullChat).chat.count, 0)
        if let returning = HLSwappViewController.chatSegueBackFromChat(resolvedTrade: nullChat) {
            XCTAssertTrue(returning)
        } else {
            XCTFail("a null chat array still sets backFromChat")
        }
        let emptyTrade = NSDictionary()
        if let returning = HLSwappViewController.chatSegueBackFromChat(resolvedTrade: emptyTrade) {
            XCTAssertTrue(returning)
            XCTAssertFalse(appear(returning, 0).shouldSetupBottomBar)
            XCTAssertEqual(appear(returning, 0).setupIndex, 0)
        } else {
            XCTFail("an empty trade dictionary still sets backFromChat")
        }
        var chatThenBlank = true
        if let returning = HLSwappViewController.chatSegueBackFromChat(resolvedTrade: missingChat) {
            chatThenBlank = returning
        }
        chatThenBlank = flagAfterSheet(chatThenBlank, sheet("\n", true, userBody))
        XCTAssertTrue(chatThenBlank)
        XCTAssertEqual(sheet("\n", true, userBody).lookupUserId, "\n")
        let blankAfterChat = appear(chatThenBlank, 7)
        XCTAssertFalse(blankAfterChat.shouldSetupBottomBar)
        XCTAssertEqual(blankAfterChat.setupIndex, 7)
        XCTAssertFalse(blankAfterChat.backFromChat)
        let afterClearedReturn = appear(blankAfterChat.backFromChat, 7)
        XCTAssertTrue(afterClearedReturn.shouldSetupBottomBar)
        XCTAssertEqual(afterClearedReturn.setupIndex, 7)

        let oneBid = NSMutableArray()
        oneBid.add("only")
        let trade: NSDictionary = [
            "owner_id": "me",
            "other_id": " bike ",
            "owner_unread": NSNumber(value: 1),
            "other_unread": NSNumber(value: 9),
            "turn_user_id": "me",
            "bids": oneBid
        ]
        let peer = HLSwappViewController.peerChatContext(from: trade, viewerId: "me")
        let opening = HLSwappViewController.tradeRoomOpeningChrome(viewWidth: 320, otherUserWidth: 80)
        let resolved = HLSwappViewController.resolvedTradeAfterOpening(
            opening: opening,
            status: "pending",
            turnUserId: "me",
            viewerId: "me",
            waitingTurnEnabled: false,
            productsReceivedTag: productsReceivedTag
        )
        let agreed = HLSwappViewController.agreedTradeAfterResolved(
            resolved: resolved,
            otherAgree: true,
            peerReady: false,
            justAcceptTag: justAcceptTag,
            closeDealTag: closeDealTag,
            productsReceivedTag: productsReceivedTag
        )
        let chat = HLSwappViewController.resolvedTradeChatChrome(
            agreed: agreed,
            peerId: peer.peerId,
            unread: peer.unread,
            bids: trade.object(forKey: "bids"),
            turnValue: trade.object(forKey: "turn_user_id"),
            viewerId: "me",
            productsReceivedTag: productsReceivedTag
        )
        XCTAssertEqual(chat.peerId, " bike ")
        XCTAssertEqual(chat.unread, 1)
        XCTAssertEqual(chat.currentChatText, "1")
        XCTAssertEqual(Double(chat.chatButtonAlpha ?? -1), Double(TradeTurnPolicy.chatDimmedAlpha), accuracy: 0.0001)
        XCTAssertEqual(agreed.sendTag, justAcceptTag)
        let unreadDoesNotReturn = appear(false, 1)
        XCTAssertTrue(unreadDoesNotReturn.shouldSetupBottomBar)
        XCTAssertEqual(unreadDoesNotReturn.setupIndex, 1)
        XCTAssertEqual(chat.unread, 1)
        XCTAssertFalse(chat.hidesCurrentChatBadge)
        let fromSheet = sheet(chat.peerId, true, userBody)
        XCTAssertEqual(fromSheet.lookupUserId, " bike ")
        XCTAssertTrue(flagAfterSheet(false, fromSheet))
        XCTAssertFalse(appear(flagAfterSheet(false, fromSheet), 1).shouldSetupBottomBar)
        XCTAssertEqual(chat.currentChatText, "1")

        func hide(_ tag: Int) -> CGFloat? {
            return HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: tag,
                productsReceivedTag: productsReceivedTag
            )
        }
        XCTAssertNil(hide(justAcceptTag))
        XCTAssertNil(hide(closeDealTag))
        XCTAssertEqual(hide(productsReceivedTag), CGFloat(0))
        XCTAssertTrue(appear(false, 0).shouldSetupBottomBar)
        XCTAssertFalse(appear(true, productsReceivedTag).shouldSetupBottomBar)
        XCTAssertEqual(appear(true, productsReceivedTag).setupIndex, productsReceivedTag)
        XCTAssertNil(hide(justAcceptTag))

        let empty = HLSwappViewController.emptyTradeRoomChrome(initialOtherUserX: 40)
        XCTAssertEqual(empty.addTradeRoomAlpha, CGFloat(0))
        XCTAssertEqual(empty.chatButtonAlpha, CGFloat(0))
        let lobby = HLSwappViewController.lobbyPageChrome(
            maxTrades: 49,
            pastTrades: [],
            viewerId: "me"
        )
        XCTAssertEqual(lobby.addTradeRoomAlpha, CGFloat(1))
        XCTAssertEqual(appear(false, 0).setupIndex, 0)
        XCTAssertTrue(appear(false, 0).shouldSetupBottomBar)
        XCTAssertFalse(sheet("", true, userBody).presentsSellerSheet)
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: justAcceptTag,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    func testChatSegueHidesCurrentBadgeAfterResolvedTrade() {
        let base = "https://api.example.test/v1/"
        let productsReceivedTag = 90441
        let justAcceptTag = 1
        let closeDealTag = 91053
        let vc = HLSwappViewController()
        XCTAssertEqual(vc.prevUser, "")
        XCTAssertFalse(vc.backFromChat)
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )

        func hide(_ trade: NSDictionary?, _ stored: String) -> ChatSegueBadgeHide {
            return HLSwappViewController.chatSegueBadgeHide(
                resolvedTrade: trade,
                storedPeerId: stored
            )
        }
        func assign(_ badge: ChatSegueBadgeHide, _ hidden: Bool) -> Bool {
            if let hides = badge.hidesCurrentChatBadge {
                return hides
            }
            return hidden
        }
        func appear(_ returning: Bool, _ index: Int) -> TradeRoomAppearChrome {
            return HLSwappViewController.tradeRoomAppearChrome(
                backFromChat: returning,
                lastIndexSetup: index
            )
        }

        let blanks = ["", " ", "   ", "\n", "\t"]
        var hidden = false
        for stored in blanks {
            let badge = hide(nil, stored)
            XCTAssertFalse(badge.resolved)
            XCTAssertEqual(badge.storedPeerId, stored)
            XCTAssertFalse(badge.chatMissing)
            XCTAssertNil(badge.hidesCurrentChatBadge)
            XCTAssertFalse(badge.hidesBecauseBlankPeer)
            XCTAssertFalse(badge.assignsBadgeText)
            hidden = assign(badge, hidden)
            XCTAssertFalse(hidden)
        }
        XCTAssertNotEqual(hide(nil, " ").storedPeerId, "")
        XCTAssertNotEqual(hide(nil, " ").storedPeerId, "\n")
        XCTAssertNotEqual(hide(nil, "\n").storedPeerId, "\t")
        var alreadyHidden = true
        alreadyHidden = assign(hide(nil, ""), alreadyHidden)
        XCTAssertTrue(alreadyHidden)
        XCTAssertNil(HLSwappViewController.chatSegueBackFromChat(resolvedTrade: nil))
        var flag = true
        if let returning = HLSwappViewController.chatSegueBackFromChat(resolvedTrade: nil) {
            flag = returning
        }
        XCTAssertTrue(flag)
        XCTAssertFalse(assign(hide(nil, vc.prevUser), false))
        XCTAssertFalse(appear(flag, 1).shouldSetupBottomBar)
        XCTAssertEqual(appear(flag, 1).setupIndex, 1)
        XCTAssertFalse(hidden)

        let missingChat = ["_id": " bike "] as NSDictionary
        let missingConfig = HLSwappViewController.chatConfiguration(from: missingChat)
        XCTAssertEqual(missingConfig.tradeId, " bike ")
        XCTAssertNotEqual(missingConfig.tradeId, "bike")
        XCTAssertEqual(missingConfig.chat.count, 0)
        for stored in blanks {
            let badge = hide(missingChat, stored)
            XCTAssertTrue(badge.resolved)
            XCTAssertEqual(badge.storedPeerId, stored)
            XCTAssertTrue(badge.chatMissing)
            XCTAssertEqual(badge.hidesCurrentChatBadge, true)
            XCTAssertFalse(badge.hidesBecauseBlankPeer)
            XCTAssertFalse(badge.assignsBadgeText)
            XCTAssertTrue(assign(badge, false))
        }
        if let returning = HLSwappViewController.chatSegueBackFromChat(resolvedTrade: missingChat) {
            XCTAssertTrue(returning)
            flag = returning
        } else {
            XCTFail("a resolved trade sets backFromChat even when chat is missing")
        }
        XCTAssertTrue(flag)
        XCTAssertFalse(appear(flag, 6).shouldSetupBottomBar)
        XCTAssertEqual(appear(flag, 6).setupIndex, 6)
        XCTAssertFalse(appear(flag, 6).backFromChat)
        XCTAssertTrue(appear(false, 6).shouldSetupBottomBar)
        hidden = assign(hide(missingChat, ""), false)
        XCTAssertTrue(hidden)
        XCTAssertEqual(hide(missingChat, " bike ").storedPeerId, " bike ")
        XCTAssertNotEqual(hide(missingChat, " bike ").storedPeerId, "bike")
        XCTAssertNotEqual(hide(missingChat, " bike ").storedPeerId, "a%20")

        let nullChat = ["_id": "t", "chat": NSNull()] as NSDictionary
        XCTAssertEqual(HLSwappViewController.chatConfiguration(from: nullChat).chat.count, 0)
        let nullBadge = hide(nullChat, "a&b")
        XCTAssertTrue(nullBadge.chatMissing)
        XCTAssertEqual(nullBadge.hidesCurrentChatBadge, true)
        XCTAssertEqual(nullBadge.storedPeerId, "a&b")
        XCTAssertNotEqual(nullBadge.storedPeerId, "a%26b")
        XCTAssertFalse(nullBadge.hidesBecauseBlankPeer)
        XCTAssertFalse(nullBadge.assignsBadgeText)
        if let returning = HLSwappViewController.chatSegueBackFromChat(resolvedTrade: nullChat) {
            XCTAssertTrue(returning)
        } else {
            XCTFail("a null chat array still sets backFromChat")
        }

        let emptyMessages = NSMutableArray()
        let emptyChatTrade = NSMutableDictionary()
        emptyChatTrade.setObject("t-empty", forKey: "_id" as NSString)
        emptyChatTrade.setObject(emptyMessages, forKey: "chat" as NSString)
        let emptyBadge = hide(emptyChatTrade, "P1")
        XCTAssertFalse(emptyBadge.chatMissing)
        XCTAssertEqual(emptyBadge.hidesCurrentChatBadge, true)
        XCTAssertEqual(emptyBadge.storedPeerId, "P1")
        XCTAssertNotEqual(emptyBadge.storedPeerId, "p1")
        XCTAssertEqual(HLSwappViewController.chatConfiguration(from: emptyChatTrade).chat.count, 0)
        XCTAssertFalse(emptyBadge.assignsBadgeText)

        let message: NSDictionary = ["user_id": "u1", "message": "hi"]
        let withChat = ["_id": " bike ", "chat": [message]] as NSDictionary
        let present = hide(withChat, " bike ")
        XCTAssertFalse(present.chatMissing)
        XCTAssertEqual(present.hidesCurrentChatBadge, true)
        XCTAssertEqual(present.storedPeerId, " bike ")
        XCTAssertNotEqual(present.storedPeerId, "bike")
        XCTAssertFalse(present.hidesBecauseBlankPeer)
        let presentConfig = HLSwappViewController.chatConfiguration(from: withChat)
        XCTAssertEqual(presentConfig.tradeId, " bike ")
        XCTAssertEqual(presentConfig.chat.count, 1)
        XCTAssertEqual(presentConfig.chat[0].object(forKey: "message") as? String, "hi")

        let stringChat = ["_id": "t", "chat": "hi"] as NSDictionary
        XCTAssertTrue(hide(stringChat, "").chatMissing)
        XCTAssertEqual(hide(stringChat, "").hidesCurrentChatBadge, true)
        XCTAssertFalse(hide(stringChat, "").hidesBecauseBlankPeer)
        let numberChat = ["_id": "t", "chat": NSNumber(value: 2)] as NSDictionary
        XCTAssertTrue(hide(numberChat, " ").chatMissing)
        XCTAssertEqual(hide(numberChat, " ").storedPeerId, " ")
        XCTAssertEqual(hide(numberChat, " ").hidesCurrentChatBadge, true)
        let emptyTrade = NSDictionary()
        XCTAssertTrue(hide(emptyTrade, "").chatMissing)
        XCTAssertEqual(hide(emptyTrade, "").hidesCurrentChatBadge, true)
        XCTAssertFalse(hide(emptyTrade, "").hidesBecauseBlankPeer)
        if let returning = HLSwappViewController.chatSegueBackFromChat(resolvedTrade: emptyTrade) {
            XCTAssertTrue(returning)
            XCTAssertFalse(appear(returning, 0).shouldSetupBottomBar)
            XCTAssertEqual(appear(returning, 0).setupIndex, 0)
        } else {
            XCTFail("an empty trade dictionary still sets backFromChat")
        }

        let userBody = nickJSON("{\"user\":{\"nick\":\"Ada\"}}")
        let blankSheet = HLSwappViewController.sellerSheetFromStoredPeer(
            storedPeerId: "\n",
            apiBase: base,
            httpOk: true,
            json: userBody
        )
        XCTAssertEqual(blankSheet.lookupUserId, "\n")
        XCTAssertFalse(blankSheet.presentsSellerSheet)
        XCTAssertNil(blankSheet.profileURL)
        XCTAssertNil(hide(nil, blankSheet.lookupUserId).hidesCurrentChatBadge)
        XCTAssertFalse(hide(nil, blankSheet.lookupUserId).hidesBecauseBlankPeer)
        let spacedSheet = HLSwappViewController.sellerSheetFromStoredPeer(
            storedPeerId: " bike ",
            apiBase: base,
            httpOk: true,
            json: userBody
        )
        XCTAssertEqual(spacedSheet.lookupUserId, " bike ")
        XCTAssertNotEqual(spacedSheet.lookupUserId, "bike")
        XCTAssertTrue(spacedSheet.presentsSellerSheet)
        XCTAssertEqual(spacedSheet.profileURL, base + "users/bike")
        flag = HLSwappViewController.backFromChatAfterSellerSheet(
            current: false,
            sheet: spacedSheet
        )
        XCTAssertTrue(flag)
        XCTAssertFalse(appear(flag, 2).shouldSetupBottomBar)
        hidden = false
        hidden = assign(hide(nil, spacedSheet.lookupUserId), hidden)
        XCTAssertFalse(hidden)
        hidden = assign(hide(missingChat, spacedSheet.lookupUserId), hidden)
        XCTAssertTrue(hidden)
        XCTAssertEqual(hide(missingChat, spacedSheet.lookupUserId).storedPeerId, " bike ")

        let oneBid = NSMutableArray()
        oneBid.add("only")
        let trade: NSDictionary = [
            "owner_id": "me",
            "other_id": " bike ",
            "owner_unread": NSNumber(value: 1),
            "other_unread": NSNumber(value: 9),
            "turn_user_id": "me",
            "bids": oneBid,
            "_id": " bike "
        ]
        let peer = HLSwappViewController.peerChatContext(from: trade, viewerId: "me")
        XCTAssertEqual(peer.peerId, " bike ")
        XCTAssertEqual(peer.unread, 1)
        XCTAssertNotEqual(peer.unread, 9)
        let opening = HLSwappViewController.tradeRoomOpeningChrome(viewWidth: 320, otherUserWidth: 80)
        let resolved = HLSwappViewController.resolvedTradeAfterOpening(
            opening: opening,
            status: "pending",
            turnUserId: "me",
            viewerId: "me",
            waitingTurnEnabled: false,
            productsReceivedTag: productsReceivedTag
        )
        let agreed = HLSwappViewController.agreedTradeAfterResolved(
            resolved: resolved,
            otherAgree: true,
            peerReady: false,
            justAcceptTag: justAcceptTag,
            closeDealTag: closeDealTag,
            productsReceivedTag: productsReceivedTag
        )
        let chat = HLSwappViewController.resolvedTradeChatChrome(
            agreed: agreed,
            peerId: peer.peerId,
            unread: peer.unread,
            bids: trade.object(forKey: "bids"),
            turnValue: trade.object(forKey: "turn_user_id"),
            viewerId: "me",
            productsReceivedTag: productsReceivedTag
        )
        XCTAssertEqual(chat.unread, 1)
        XCTAssertEqual(chat.currentChatText, "1")
        XCTAssertFalse(chat.hidesCurrentChatBadge)
        XCTAssertEqual(Double(chat.chatButtonAlpha ?? -1), Double(TradeTurnPolicy.chatDimmedAlpha), accuracy: 0.0001)
        XCTAssertEqual(agreed.sendTag, justAcceptTag)
        hidden = chat.hidesCurrentChatBadge
        XCTAssertFalse(hidden)
        let segue = hide(trade, chat.peerId)
        XCTAssertTrue(segue.chatMissing)
        XCTAssertEqual(segue.storedPeerId, " bike ")
        XCTAssertNotEqual(segue.storedPeerId, "bike")
        XCTAssertEqual(segue.hidesCurrentChatBadge, true)
        XCTAssertFalse(segue.hidesBecauseBlankPeer)
        XCTAssertFalse(segue.assignsBadgeText)
        hidden = assign(segue, hidden)
        XCTAssertTrue(hidden)
        XCTAssertEqual(chat.currentChatText, "1")
        XCTAssertEqual(chat.unread, 1)
        XCTAssertTrue(appear(false, 1).shouldSetupBottomBar)
        XCTAssertEqual(appear(false, 1).setupIndex, 1)

        let zeroTrade: NSDictionary = [
            "owner_id": "me",
            "other_id": "peer",
            "owner_unread": NSNumber(value: 0),
            "turn_user_id": "peer",
            "bids": oneBid
        ]
        let zeroPeer = HLSwappViewController.peerChatContext(from: zeroTrade, viewerId: "me")
        XCTAssertEqual(zeroPeer.unread, 0)
        let zeroChat = HLSwappViewController.resolvedTradeChatChrome(
            agreed: agreed,
            peerId: zeroPeer.peerId,
            unread: zeroPeer.unread,
            bids: zeroTrade.object(forKey: "bids"),
            turnValue: zeroTrade.object(forKey: "turn_user_id"),
            viewerId: "me",
            productsReceivedTag: productsReceivedTag
        )
        XCTAssertTrue(zeroChat.hidesCurrentChatBadge)
        XCTAssertNil(zeroChat.currentChatText)
        XCTAssertEqual(Double(zeroChat.chatButtonAlpha ?? -1), Double(TradeTurnPolicy.chatFullAlpha), accuracy: 0.0001)
        let zeroSegue = hide(zeroTrade, "")
        XCTAssertEqual(zeroSegue.hidesCurrentChatBadge, true)
        XCTAssertFalse(zeroSegue.hidesBecauseBlankPeer)
        XCTAssertFalse(zeroSegue.assignsBadgeText)
        XCTAssertTrue(zeroSegue.chatMissing)

        let negativeTrade: NSDictionary = [
            "owner_id": "me",
            "other_id": "peer",
            "owner_unread": NSNumber(value: -2)
        ]
        let negativePeer = HLSwappViewController.peerChatContext(from: negativeTrade, viewerId: "me")
        XCTAssertEqual(negativePeer.unread, -2)
        let negativeChat = HLSwappViewController.resolvedTradeChatChrome(
            agreed: nil,
            peerId: negativePeer.peerId,
            unread: negativePeer.unread,
            bids: nil,
            turnValue: nil,
            viewerId: "me",
            productsReceivedTag: productsReceivedTag
        )
        XCTAssertTrue(negativeChat.hidesCurrentChatBadge)
        XCTAssertNil(negativeChat.currentChatText)
        XCTAssertNil(negativeChat.chatButtonAlpha)
        XCTAssertNil(negativeChat.otherOfferAlpha)
        let negativeSegue = hide(negativeTrade, "\t")
        XCTAssertEqual(negativeSegue.storedPeerId, "\t")
        XCTAssertEqual(negativeSegue.hidesCurrentChatBadge, true)
        XCTAssertFalse(negativeSegue.hidesBecauseBlankPeer)
        XCTAssertEqual(negativeChat.unread, -2)

        func receipt(_ tag: Int) -> CGFloat? {
            return HLSwappViewController.productsReceivedOtherOfferAlpha(
                sendTag: tag,
                productsReceivedTag: productsReceivedTag
            )
        }
        XCTAssertNil(receipt(justAcceptTag))
        XCTAssertNil(receipt(closeDealTag))
        XCTAssertEqual(receipt(productsReceivedTag), CGFloat(0))
        XCTAssertTrue(appear(false, 0).shouldSetupBottomBar)
        XCTAssertEqual(appear(false, 0).setupIndex, 0)
        XCTAssertEqual(appear(false, -1).setupIndex, -1)
        XCTAssertTrue(appear(false, -1).shouldSetupBottomBar)
        XCTAssertEqual(appear(false, Int.max).setupIndex, Int.max)
        XCTAssertFalse(appear(true, productsReceivedTag).shouldSetupBottomBar)
        XCTAssertEqual(appear(true, productsReceivedTag).setupIndex, productsReceivedTag)
        XCTAssertNil(receipt(justAcceptTag))

        let empty = HLSwappViewController.emptyTradeRoomChrome(initialOtherUserX: 40)
        XCTAssertTrue(empty.hidesCurrentChatBadge)
        XCTAssertEqual(empty.addTradeRoomAlpha, CGFloat(0))
        XCTAssertNil(hide(nil, "").hidesCurrentChatBadge)
        let lobby = HLSwappViewController.lobbyPageChrome(
            maxTrades: 49,
            pastTrades: [],
            viewerId: "me"
        )
        XCTAssertTrue(lobby.hidesCurrentChatBadge)
        XCTAssertEqual(lobby.addTradeRoomAlpha, CGFloat(1))
        XCTAssertFalse(assign(hide(nil, ""), false))
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: justAcceptTag,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    func testChatRefreshReplacesOnlyDictionaryArray() {
        let base = "https://api.example.test/v1/"
        let productsReceivedTag = 90441
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )

        func parsed(_ raw: String) -> Any? {
            guard let data = raw.data(using: String.Encoding.utf8) else {
                return nil
            }
            let json = try? JSONSerialization.jsonObject(with: data, options: [])
            return json as AnyObject?
        }
        func refresh(
            _ tradeId: String,
            _ seeded: [NSDictionary],
            _ ok: Bool,
            _ json: Any?
        ) -> ChatRefreshReplacement {
            return ChatViewController.chatRefreshReplacement(
                apiBase: base,
                tradeId: tradeId,
                seededChat: seeded,
                httpOk: ok,
                json: json
            )
        }
        func texts(_ chat: [NSDictionary]) -> [String] {
            var out: [String] = []
            for item in chat {
                out.append(item.object(forKey: "message") as? String ?? "")
            }
            return out
        }
        func messageNamed(_ chat: [NSDictionary], _ name: String) -> NSDictionary? {
            for item in chat {
                if (item.object(forKey: "message") as? String) == name {
                    return item
                }
            }
            return nil
        }

        let seedMessage: NSDictionary = [
            "user_id": "u1",
            "message": "keep-me",
            "date": "2026-11-24T09:00:00.000Z"
        ]
        let presentTrade = ["_id": " bike ", "chat": [seedMessage]] as NSDictionary
        let present = HLSwappViewController.chatConfiguration(from: presentTrade)
        XCTAssertEqual(present.tradeId, " bike ")
        XCTAssertNotEqual(present.tradeId, "bike")
        XCTAssertEqual(present.chat.count, 1)
        XCTAssertEqual(texts(present.chat), ["keep-me"])

        let missingTrade = ["_id": " bike "] as NSDictionary
        let missing = HLSwappViewController.chatConfiguration(from: missingTrade)
        XCTAssertEqual(missing.tradeId, " bike ")
        XCTAssertEqual(missing.chat.count, 0)
        let nullChatTrade = ["_id": "a&b", "chat": NSNull()] as NSDictionary
        XCTAssertEqual(HLSwappViewController.chatConfiguration(from: nullChatTrade).chat.count, 0)

        let freshJSON = "[{\"message\":\"fresh\",\"date\":\"2026-11-24T10:02:00.000Z\"}]"
        let fresh = parsed(freshJSON)
        XCTAssertNotNil(fresh as? [NSDictionary])
        XCTAssertNil(fresh as? NSDictionary)

        let blanks = ["", " ", "   ", "\n", "\t"]
        for stored in blanks {
            let skipped = refresh(stored, present.chat, true, fresh)
            XCTAssertEqual(skipped.tradeId, stored)
            XCTAssertFalse(skipped.requestsChat)
            XCTAssertNil(skipped.requestURL)
            XCTAssertNil(ChatViewController.chatRequestURL(apiBase: base, tradeId: stored))
            XCTAssertFalse(skipped.replacesChat)
            XCTAssertFalse(skipped.updatesData)
            XCTAssertFalse(skipped.filtersDates)
            XCTAssertFalse(skipped.clearsTextField)
            XCTAssertFalse(skipped.unwrapsJSON)
            XCTAssertEqual(texts(skipped.chat), ["keep-me"])
            let emptySeed = refresh(stored, missing.chat, true, fresh)
            XCTAssertFalse(emptySeed.replacesChat)
            XCTAssertEqual(emptySeed.chat.count, 0)
        }
        XCTAssertNotEqual(refresh(" ", present.chat, true, fresh).tradeId, "")
        XCTAssertNotEqual(refresh(" ", present.chat, true, fresh).tradeId, "\n")
        XCTAssertNotEqual(refresh("\n", present.chat, true, fresh).tradeId, "\t")

        let spaced = refresh(" bike ", present.chat, false, fresh)
        XCTAssertEqual(spaced.tradeId, " bike ")
        XCTAssertNotEqual(spaced.tradeId, "bike")
        XCTAssertNotEqual(spaced.tradeId, "a%20")
        XCTAssertTrue(spaced.requestsChat)
        XCTAssertEqual(spaced.requestURL, base + "trades/bike/chat")
        XCTAssertEqual(
            spaced.requestURL,
            ChatViewController.chatRequestURL(apiBase: base, tradeId: " bike ")
        )
        XCTAssertFalse((spaced.requestURL ?? "").contains(" bike "))
        XCTAssertFalse((spaced.requestURL ?? "").contains("%20"))
        XCTAssertFalse(spaced.replacesChat)
        XCTAssertFalse(spaced.updatesData)
        XCTAssertFalse(spaced.filtersDates)
        XCTAssertFalse(spaced.clearsTextField)
        XCTAssertFalse(spaced.unwrapsJSON)
        XCTAssertEqual(texts(spaced.chat), ["keep-me"])

        let encoded = refresh("a&b", present.chat, true, parsed("null"))
        XCTAssertEqual(encoded.tradeId, "a&b")
        XCTAssertNotEqual(encoded.tradeId, "a%26b")
        XCTAssertEqual(encoded.requestURL, base + "trades/a%26b/chat")
        XCTAssertTrue(encoded.requestsChat)
        XCTAssertFalse(encoded.replacesChat)
        XCTAssertEqual(texts(encoded.chat), ["keep-me"])

        let rejected: [Any?] = [
            nil,
            NSNull(),
            parsed("null"),
            parsed("{}"),
            NSDictionary(),
            ["message": "fresh"] as NSDictionary,
            "hi",
            parsed("\"hi\""),
            NSNumber(value: 2),
            parsed("2"),
            true,
            false,
            parsed("true"),
            parsed("[\"hi\"]")
        ]
        for body in rejected {
            let kept = refresh(" bike ", present.chat, true, body)
            XCTAssertTrue(kept.requestsChat)
            XCTAssertEqual(kept.requestURL, base + "trades/bike/chat")
            XCTAssertFalse(kept.replacesChat)
            XCTAssertFalse(kept.updatesData)
            XCTAssertFalse(kept.filtersDates)
            XCTAssertFalse(kept.clearsTextField)
            XCTAssertFalse(kept.unwrapsJSON)
            XCTAssertEqual(texts(kept.chat), ["keep-me"])
            let stillEmpty = refresh("P1", missing.chat, true, body)
            XCTAssertEqual(stillEmpty.tradeId, "P1")
            XCTAssertNotEqual(stillEmpty.tradeId, "p1")
            XCTAssertEqual(stillEmpty.requestURL, base + "trades/P1/chat")
            XCTAssertFalse(stillEmpty.replacesChat)
            XCTAssertEqual(stillEmpty.chat.count, 0)
        }

        let sendBody = parsed("{}")
        XCTAssertNotNil(sendBody as? NSDictionary)
        let sendShaped = refresh(" bike ", present.chat, true, sendBody)
        XCTAssertFalse(sendShaped.replacesChat)
        XCTAssertFalse(sendShaped.clearsTextField)
        XCTAssertEqual(texts(sendShaped.chat), ["keep-me"])
        let failedArray = refresh(" bike ", present.chat, false, fresh)
        XCTAssertFalse(failedArray.replacesChat)
        XCTAssertFalse(failedArray.updatesData)
        XCTAssertEqual(texts(failedArray.chat), ["keep-me"])

        let strings = NSMutableArray()
        strings.add("hi")
        XCTAssertFalse(refresh(" bike ", present.chat, true, strings).replacesChat)
        let mixed = NSMutableArray()
        mixed.add(seedMessage)
        mixed.add("nope")
        XCTAssertFalse(refresh(" bike ", present.chat, true, mixed).replacesChat)
        XCTAssertEqual(texts(refresh(" bike ", present.chat, true, mixed).chat), ["keep-me"])
        let loose: [Any] = [seedMessage]
        XCTAssertFalse(refresh(" bike ", present.chat, true, loose).replacesChat)

        let emptyJSON = refresh(" bike ", present.chat, true, parsed("[]"))
        XCTAssertTrue(emptyJSON.replacesChat)
        XCTAssertTrue(emptyJSON.updatesData)
        XCTAssertFalse(emptyJSON.filtersDates)
        XCTAssertFalse(emptyJSON.clearsTextField)
        XCTAssertFalse(emptyJSON.unwrapsJSON)
        XCTAssertEqual(emptyJSON.chat.count, 0)
        XCTAssertEqual(texts(emptyJSON.chat), [])
        let emptyBridge = refresh("P1", present.chat, true, NSMutableArray())
        XCTAssertTrue(emptyBridge.replacesChat)
        XCTAssertTrue(emptyBridge.updatesData)
        XCTAssertEqual(emptyBridge.chat.count, 0)
        XCTAssertEqual(emptyBridge.tradeId, "P1")
        let emptyTyped = refresh("P1", present.chat, true, [] as [NSDictionary])
        XCTAssertTrue(emptyTyped.replacesChat)
        XCTAssertEqual(emptyTyped.chat.count, 0)
        let emptyOnBlankSeed = refresh(" bike ", missing.chat, true, parsed("[]"))
        XCTAssertTrue(emptyOnBlankSeed.replacesChat)
        XCTAssertTrue(emptyOnBlankSeed.updatesData)
        XCTAssertEqual(emptyOnBlankSeed.chat.count, 0)

        let dated = "2026-11-24T10:02:00.000Z"
        let datedMessage: NSDictionary = ["message": "dated", "date": dated]
        let blankDate: NSDictionary = ["message": "blank-date", "date": ""]
        let numberDate: NSDictionary = ["message": "number-date", "date": NSNumber(value: 5)]
        let noDate: NSDictionary = ["message": "no-date"]
        let spacedMessage: NSDictionary = ["message": " spaced "]
        let incoming = [datedMessage, blankDate, numberDate, noDate, spacedMessage] as [NSDictionary]
        let replaced = refresh(" bike ", present.chat, true, incoming)
        XCTAssertTrue(replaced.replacesChat)
        XCTAssertTrue(replaced.updatesData)
        XCTAssertFalse(replaced.filtersDates)
        XCTAssertFalse(replaced.clearsTextField)
        XCTAssertFalse(replaced.unwrapsJSON)
        XCTAssertEqual(replaced.tradeId, " bike ")
        XCTAssertEqual(
            texts(replaced.chat),
            ["dated", "blank-date", "number-date", "no-date", " spaced "]
        )
        XCTAssertNotEqual(texts(replaced.chat), ["keep-me"])
        XCTAssertEqual(messageNamed(replaced.chat, "dated")?.object(forKey: "date") as? String, dated)
        XCTAssertEqual(messageNamed(replaced.chat, "blank-date")?.object(forKey: "date") as? String, "")
        XCTAssertEqual(
            (messageNamed(replaced.chat, "number-date")?.object(forKey: "date") as? NSNumber)?.intValue,
            5
        )
        XCTAssertNil(messageNamed(replaced.chat, "no-date")?.object(forKey: "date"))
        XCTAssertEqual(messageNamed(replaced.chat, " spaced ")?.object(forKey: "message") as? String, " spaced ")
        XCTAssertNotEqual(messageNamed(replaced.chat, " spaced ")?.object(forKey: "message") as? String, "spaced")
        XCTAssertEqual(CommonUtils.chatDateSectionKey(dated), "2026-11-24T10")
        XCTAssertNil(CommonUtils.chatDateSectionKey(""))
        XCTAssertEqual(texts(present.chat), ["keep-me"])

        let bridged = refresh("a&b", missing.chat, true, fresh)
        XCTAssertTrue(bridged.replacesChat)
        XCTAssertTrue(bridged.updatesData)
        XCTAssertEqual(bridged.tradeId, "a&b")
        XCTAssertEqual(bridged.requestURL, base + "trades/a%26b/chat")
        XCTAssertEqual(texts(bridged.chat), ["fresh"])
        XCTAssertNil(fresh as? NSDictionary)
        XCTAssertFalse(bridged.clearsTextField)

        let badge = HLSwappViewController.chatSegueBadgeHide(
            resolvedTrade: presentTrade,
            storedPeerId: " bike "
        )
        XCTAssertEqual(badge.hidesCurrentChatBadge, true)
        XCTAssertFalse(badge.assignsBadgeText)
        XCTAssertEqual(badge.storedPeerId, " bike ")
        XCTAssertFalse(badge.hidesBecauseBlankPeer)
        XCTAssertNil(HLSwappViewController.chatSegueBadgeHide(
            resolvedTrade: nil,
            storedPeerId: ""
        ).hidesCurrentChatBadge)
        let chrome = HLSwappViewController.resolvedTradeChatChrome(
            agreed: nil,
            peerId: " bike ",
            unread: 1,
            bids: nil,
            turnValue: nil,
            viewerId: "me",
            productsReceivedTag: productsReceivedTag
        )
        XCTAssertEqual(chrome.currentChatText, "1")
        XCTAssertEqual(chrome.unread, 1)
        XCTAssertFalse(chrome.hidesCurrentChatBadge)
        XCTAssertEqual(chrome.peerId, " bike ")
        XCTAssertNotEqual(chrome.peerId, "bike")
        XCTAssertFalse(ChatViewController.shouldAutoDismissForOrientation(.portrait))
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: 1,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    func testChatSendClearsOnlyDictionaryBody() {
        let base = "https://api.example.test/v1/"
        let productsReceivedTag = 90441
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )

        func parsed(_ raw: String) -> Any? {
            guard let data = raw.data(using: String.Encoding.utf8) else {
                return nil
            }
            let json = try? JSONSerialization.jsonObject(with: data, options: [])
            return json as AnyObject?
        }
        func send(
            _ tradeId: String,
            _ draft: String?,
            _ ok: Bool,
            _ json: Any?
        ) -> ChatSendClear {
            return ChatViewController.chatSendClear(
                apiBase: base,
                tradeId: tradeId,
                draft: draft,
                httpOk: ok,
                json: json
            )
        }

        let freshJSON = "[{\"message\":\"fresh\",\"date\":\"2026-11-25T10:02:00.000Z\"}]"
        let fresh = parsed(freshJSON)
        XCTAssertNotNil(fresh as? [NSDictionary])
        XCTAssertNil(fresh as? NSDictionary)
        let emptyObject = parsed("{}")
        XCTAssertNotNil(emptyObject as? NSDictionary)
        XCTAssertNil(emptyObject as? [NSDictionary])
        let seedMessage: NSDictionary = [
            "message": "keep-me",
            "date": "2026-11-25T09:00:00.000Z"
        ]
        let seed = [seedMessage]

        let blanks = ["", " ", "   ", "\n", "\t"]
        for stored in blanks {
            let skipped = send(stored, " hello ", true, emptyObject)
            XCTAssertEqual(skipped.tradeId, stored)
            XCTAssertEqual(skipped.message, "hello")
            XCTAssertFalse(skipped.showsLengthAlert)
            XCTAssertNil(skipped.requestURL)
            XCTAssertNil(ChatViewController.chatRequestURL(apiBase: base, tradeId: stored))
            XCTAssertFalse(skipped.posts)
            XCTAssertNil(skipped.postString)
            XCTAssertFalse(skipped.clearsTextField)
            XCTAssertFalse(skipped.refreshesChat)
            XCTAssertEqual(skipped.keptDraft, " hello ")
            XCTAssertNotEqual(skipped.keptDraft, "hello")
            XCTAssertNotEqual(skipped.keptDraft, "")
            XCTAssertFalse(skipped.replacesChat)
            XCTAssertFalse(skipped.filtersDates)
            XCTAssertFalse(skipped.unwrapsJSON)
        }
        XCTAssertNotEqual(send(" ", "hello", true, emptyObject).tradeId, "")
        XCTAssertNotEqual(send(" ", "hello", true, emptyObject).tradeId, "\n")
        XCTAssertNotEqual(send("\n", "hello", true, emptyObject).tradeId, "\t")

        let draftBlanks = ["", " ", "   ", "\n", "\t"]
        for draft in draftBlanks {
            let skipped = send(" bike ", draft, true, NSDictionary())
            XCTAssertFalse(skipped.showsLengthAlert)
            XCTAssertNil(skipped.message)
            XCTAssertNil(ChatViewController.validatedChatMessage(draft))
            XCTAssertEqual(skipped.requestURL, base + "trades/bike/chat")
            XCTAssertFalse(skipped.posts)
            XCTAssertNil(skipped.postString)
            XCTAssertFalse(skipped.clearsTextField)
            XCTAssertFalse(skipped.refreshesChat)
            XCTAssertEqual(skipped.keptDraft, draft)
            XCTAssertFalse(skipped.replacesChat)
            XCTAssertFalse(skipped.unwrapsJSON)
        }
        let missingDraft = send(" bike ", nil, true, NSDictionary())
        XCTAssertEqual(missingDraft.draft, "")
        XCTAssertNil(missingDraft.message)
        XCTAssertFalse(missingDraft.posts)
        XCTAssertFalse(missingDraft.clearsTextField)
        XCTAssertEqual(missingDraft.keptDraft, "")

        let spaced = send(" bike ", " hello ", false, emptyObject)
        XCTAssertEqual(spaced.tradeId, " bike ")
        XCTAssertNotEqual(spaced.tradeId, "bike")
        XCTAssertNotEqual(spaced.tradeId, "a%20")
        XCTAssertEqual(spaced.message, "hello")
        XCTAssertNotEqual(spaced.message ?? "", " hello ")
        XCTAssertFalse(spaced.showsLengthAlert)
        XCTAssertTrue(spaced.posts)
        XCTAssertEqual(spaced.requestURL, base + "trades/bike/chat")
        XCTAssertEqual(
            spaced.requestURL,
            ChatViewController.chatRequestURL(apiBase: base, tradeId: " bike ")
        )
        XCTAssertFalse((spaced.requestURL ?? "").contains(" bike "))
        XCTAssertFalse((spaced.requestURL ?? "").contains("%20"))
        XCTAssertEqual(spaced.postString, "message=hello")
        XCTAssertEqual(spaced.postString, ChatViewController.chatPostString(message: "hello"))
        XCTAssertFalse(spaced.clearsTextField)
        XCTAssertFalse(spaced.refreshesChat)
        XCTAssertEqual(spaced.keptDraft, " hello ")
        XCTAssertNotEqual(spaced.keptDraft, "hello")
        XCTAssertFalse(spaced.replacesChat)
        XCTAssertFalse(spaced.filtersDates)
        XCTAssertFalse(spaced.unwrapsJSON)
        let spacedRefresh = ChatViewController.chatRefreshReplacement(
            apiBase: base,
            tradeId: " bike ",
            seededChat: seed,
            httpOk: true,
            json: emptyObject
        )
        XCTAssertFalse(spacedRefresh.replacesChat)
        XCTAssertFalse(spacedRefresh.clearsTextField)

        let encoded = send("a&b", " a&b=c+1 ", true, emptyObject)
        XCTAssertEqual(encoded.tradeId, "a&b")
        XCTAssertNotEqual(encoded.tradeId, "a%26b")
        XCTAssertEqual(encoded.requestURL, base + "trades/a%26b/chat")
        XCTAssertEqual(encoded.message, "a&b=c+1")
        XCTAssertEqual(encoded.postString, "message=a%26b%3Dc%2B1")
        XCTAssertEqual(
            encoded.postString,
            ChatViewController.chatPostString(message: "a&b=c+1")
        )
        XCTAssertFalse((encoded.postString ?? "").contains("a&b"))
        XCTAssertEqual((encoded.postString ?? "").components(separatedBy: "&").count, 1)
        XCTAssertTrue(encoded.clearsTextField)
        XCTAssertTrue(encoded.refreshesChat)
        XCTAssertEqual(encoded.keptDraft, "")
        XCTAssertNotEqual(encoded.keptDraft, " a&b=c+1 ")
        XCTAssertFalse(encoded.replacesChat)
        XCTAssertFalse(encoded.unwrapsJSON)
        let encodedFail = send("a&b", " a&b=c+1 ", false, emptyObject)
        XCTAssertTrue(encodedFail.posts)
        XCTAssertFalse(encodedFail.clearsTextField)
        XCTAssertEqual(encodedFail.keptDraft, " a&b=c+1 ")
        XCTAssertNotEqual(encodedFail.keptDraft, "a&b=c+1")
        XCTAssertNotEqual(encodedFail.keptDraft, "a%26b%3Dc%2B1")

        let upper = send("P1", "hi", true, NSDictionary())
        XCTAssertEqual(upper.tradeId, "P1")
        XCTAssertNotEqual(upper.tradeId, "p1")
        XCTAssertEqual(upper.requestURL, base + "trades/P1/chat")
        XCTAssertTrue(upper.clearsTextField)
        XCTAssertTrue(upper.refreshesChat)
        XCTAssertEqual(upper.keptDraft, "")
        XCTAssertFalse(upper.replacesChat)

        let mutable = NSMutableDictionary()
        mutable.setValue("sent", forKey: "message")
        let withNull = NSMutableDictionary()
        withNull.setValue(NSNull(), forKey: "message")
        let accepted: [Any?] = [
            emptyObject,
            NSDictionary(),
            mutable,
            withNull,
            ["message": "sent"] as NSDictionary
        ]
        for body in accepted {
            let cleared = send("P1", " hi ", true, body)
            XCTAssertTrue(cleared.posts)
            XCTAssertEqual(cleared.postString, "message=hi")
            XCTAssertTrue(cleared.clearsTextField)
            XCTAssertTrue(cleared.refreshesChat)
            XCTAssertEqual(cleared.keptDraft, "")
            XCTAssertFalse(cleared.replacesChat)
            XCTAssertFalse(cleared.filtersDates)
            XCTAssertFalse(cleared.unwrapsJSON)
            XCTAssertFalse(ChatViewController.chatRefreshReplacement(
                apiBase: base,
                tradeId: "P1",
                seededChat: seed,
                httpOk: true,
                json: body
            ).replacesChat)
        }

        let rejected: [Any?] = [
            nil,
            NSNull(),
            parsed("null"),
            fresh,
            parsed("[]"),
            parsed("[\"hi\"]"),
            "hi",
            parsed("\"hi\""),
            "ok",
            NSNumber(value: 0),
            parsed("0"),
            true,
            false,
            parsed("true")
        ]
        for body in rejected {
            let kept = send(" bike ", " hello ", true, body)
            XCTAssertTrue(kept.posts)
            XCTAssertEqual(kept.postString, "message=hello")
            XCTAssertFalse(kept.clearsTextField)
            XCTAssertFalse(kept.refreshesChat)
            XCTAssertEqual(kept.keptDraft, " hello ")
            XCTAssertNotEqual(kept.keptDraft, "")
            XCTAssertFalse(kept.replacesChat)
            XCTAssertFalse(kept.filtersDates)
            XCTAssertFalse(kept.unwrapsJSON)
            let failed = send("P1", " hello ", false, body)
            XCTAssertTrue(failed.posts)
            XCTAssertFalse(failed.clearsTextField)
            XCTAssertEqual(failed.keptDraft, " hello ")
        }
        let strings = NSMutableArray()
        strings.add("hi")
        XCTAssertFalse(send(" bike ", "hello", true, strings).clearsTextField)
        XCTAssertEqual(send(" bike ", "hello", true, strings).keptDraft, "hello")
        let mixed = NSMutableArray()
        mixed.add(seedMessage)
        mixed.add("nope")
        XCTAssertFalse(send(" bike ", "hello", true, mixed).clearsTextField)
        let loose: [Any] = [seedMessage]
        XCTAssertFalse(send(" bike ", "hello", true, loose).clearsTextField)
        XCTAssertEqual(send(" bike ", "hello", true, [] as [NSDictionary]).keptDraft, "hello")
        let emptyArray = send(" bike ", " hello ", true, NSMutableArray())
        XCTAssertFalse(emptyArray.clearsTextField)
        XCTAssertFalse(emptyArray.refreshesChat)
        XCTAssertEqual(emptyArray.keptDraft, " hello ")
        XCTAssertTrue(ChatViewController.chatRefreshReplacement(
            apiBase: base,
            tradeId: " bike ",
            seededChat: seed,
            httpOk: true,
            json: NSMutableArray()
        ).replacesChat)
        let pollWouldReplace = ChatViewController.chatRefreshReplacement(
            apiBase: base,
            tradeId: " bike ",
            seededChat: seed,
            httpOk: true,
            json: fresh
        )
        XCTAssertTrue(pollWouldReplace.replacesChat)
        XCTAssertFalse(pollWouldReplace.clearsTextField)
        XCTAssertEqual(pollWouldReplace.chat.count, 1)
        let sendKeeps = send(" bike ", " hello ", true, fresh)
        XCTAssertFalse(sendKeeps.clearsTextField)
        XCTAssertFalse(sendKeeps.refreshesChat)
        XCTAssertFalse(sendKeeps.replacesChat)
        XCTAssertEqual(sendKeeps.keptDraft, " hello ")
        let failedArray = send(" bike ", " hello ", false, fresh)
        XCTAssertFalse(failedArray.clearsTextField)
        XCTAssertEqual(failedArray.keptDraft, " hello ")

        let exact = String(repeating: Character("b"), count: ChatViewController.maxChatMessageLength)
        let exactSend = send(" bike ", exact, true, NSDictionary())
        XCTAssertFalse(exactSend.showsLengthAlert)
        XCTAssertEqual(exactSend.message, exact)
        XCTAssertEqual(ChatViewController.validatedChatMessage(exact), exact)
        XCTAssertTrue(exactSend.posts)
        XCTAssertEqual(exactSend.postString, ChatViewController.chatPostString(message: exact))
        XCTAssertTrue(exactSend.clearsTextField)
        XCTAssertEqual(exactSend.keptDraft, "")
        let exactFail = send(" bike ", exact, false, NSDictionary())
        XCTAssertTrue(exactFail.posts)
        XCTAssertFalse(exactFail.clearsTextField)
        XCTAssertEqual(exactFail.keptDraft, exact)

        let spaces = String(repeating: Character(" "), count: ChatViewController.maxChatMessageLength)
        let spacesOnly = send(" bike ", spaces, true, NSDictionary())
        XCTAssertFalse(spacesOnly.showsLengthAlert)
        XCTAssertNil(spacesOnly.message)
        XCTAssertNil(ChatViewController.validatedChatMessage(spaces))
        XCTAssertEqual(spacesOnly.requestURL, base + "trades/bike/chat")
        XCTAssertFalse(spacesOnly.posts)
        XCTAssertNil(spacesOnly.postString)
        XCTAssertFalse(spacesOnly.clearsTextField)
        XCTAssertEqual(spacesOnly.keptDraft, spaces)

        let over = String(repeating: Character("a"), count: ChatViewController.maxChatMessageLength + 1)
        let overSend = send(" bike ", over, true, NSDictionary())
        XCTAssertTrue(overSend.showsLengthAlert)
        XCTAssertNil(overSend.message)
        XCTAssertNil(ChatViewController.validatedChatMessage(over))
        XCTAssertEqual(overSend.requestURL, base + "trades/bike/chat")
        XCTAssertFalse(overSend.posts)
        XCTAssertNil(overSend.postString)
        XCTAssertFalse(overSend.clearsTextField)
        XCTAssertFalse(overSend.refreshesChat)
        XCTAssertEqual(overSend.keptDraft, over)
        XCTAssertFalse(overSend.replacesChat)

        let trimmedFit = " " + exact
        XCTAssertEqual(trimmedFit.characters.count, ChatViewController.maxChatMessageLength + 1)
        XCTAssertEqual(ChatViewController.validatedChatMessage(trimmedFit), exact)
        let alertInstead = send(" bike ", trimmedFit, true, emptyObject)
        XCTAssertTrue(alertInstead.showsLengthAlert)
        XCTAssertNil(alertInstead.message)
        XCTAssertFalse(alertInstead.posts)
        XCTAssertNil(alertInstead.postString)
        XCTAssertFalse(alertInstead.clearsTextField)
        XCTAssertFalse(alertInstead.refreshesChat)
        XCTAssertEqual(alertInstead.keptDraft, trimmedFit)
        XCTAssertNotEqual(alertInstead.keptDraft, exact)
        XCTAssertFalse(alertInstead.unwrapsJSON)

        XCTAssertFalse(ChatViewController.shouldAutoDismissForOrientation(.portrait))
        XCTAssertNil(HLSwappViewController.chatSegueBadgeHide(
            resolvedTrade: nil,
            storedPeerId: " bike "
        ).hidesCurrentChatBadge)
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: 1,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    func testChatSendReloadsTradesForEveryPost() {
        let base = "https://api.example.test/v1/"
        let productsReceivedTag = 90441
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )

        func parsed(_ raw: String) -> Any? {
            guard let data = raw.data(using: String.Encoding.utf8) else {
                return nil
            }
            let json = try? JSONSerialization.jsonObject(with: data, options: [])
            return json as AnyObject?
        }
        func reload(
            _ tradeId: String,
            _ draft: String?,
            _ ok: Bool,
            _ json: Any?
        ) -> ChatSendTradeReload {
            return ChatViewController.chatSendTradeReload(
                apiBase: base,
                tradeId: tradeId,
                draft: draft,
                httpOk: ok,
                json: json
            )
        }
        func send(
            _ tradeId: String,
            _ draft: String?,
            _ ok: Bool,
            _ json: Any?
        ) -> ChatSendClear {
            return ChatViewController.chatSendClear(
                apiBase: base,
                tradeId: tradeId,
                draft: draft,
                httpOk: ok,
                json: json
            )
        }

        let freshJSON = "[{\"message\":\"fresh\",\"date\":\"2026-11-26T10:02:00.000Z\"}]"
        let fresh = parsed(freshJSON)
        XCTAssertNotNil(fresh as? [NSDictionary])
        XCTAssertNil(fresh as? NSDictionary)
        let emptyObject = parsed("{}")
        XCTAssertNotNil(emptyObject as? NSDictionary)
        XCTAssertNil(emptyObject as? [NSDictionary])
        let seedMessage: NSDictionary = [
            "message": "keep-me",
            "date": "2026-11-26T09:00:00.000Z"
        ]
        let seed = [seedMessage]

        let blanks = ["", " ", "   ", "\n", "\t"]
        for stored in blanks {
            let skipped = reload(stored, " hello ", true, emptyObject)
            XCTAssertEqual(skipped.tradeId, stored)
            XCTAssertEqual(skipped.draft, " hello ")
            XCTAssertFalse(skipped.showsLengthAlert)
            XCTAssertFalse(skipped.posts)
            XCTAssertNil(skipped.requestURL)
            XCTAssertNil(ChatViewController.chatRequestURL(apiBase: base, tradeId: stored))
            XCTAssertFalse(skipped.clearsTextField)
            XCTAssertFalse(skipped.reloadsTrades)
            XCTAssertEqual(skipped.keptDraft, " hello ")
            XCTAssertNotEqual(skipped.keptDraft, "hello")
            XCTAssertNotEqual(skipped.keptDraft, "")
            XCTAssertFalse(skipped.dismissesChat)
            XCTAssertFalse(skipped.refreshesChat)
            XCTAssertFalse(skipped.replacesChat)
            XCTAssertFalse(skipped.filtersDates)
            XCTAssertFalse(skipped.unwrapsJSON)
            let clear = send(stored, " hello ", true, emptyObject)
            XCTAssertFalse(clear.posts)
            XCTAssertFalse(clear.clearsTextField)
            XCTAssertEqual(clear.message, "hello")
        }
        XCTAssertNotEqual(reload(" ", "hello", true, emptyObject).tradeId, "")
        XCTAssertNotEqual(reload(" ", "hello", true, emptyObject).tradeId, "\n")
        XCTAssertNotEqual(reload("\n", "hello", true, emptyObject).tradeId, "\t")

        let draftBlanks = ["", " ", "   ", "\n", "\t"]
        for draft in draftBlanks {
            let skipped = reload(" bike ", draft, true, NSDictionary())
            XCTAssertFalse(skipped.showsLengthAlert)
            XCTAssertFalse(skipped.posts)
            XCTAssertEqual(skipped.requestURL, base + "trades/bike/chat")
            XCTAssertFalse(skipped.reloadsTrades)
            XCTAssertFalse(skipped.clearsTextField)
            XCTAssertFalse(skipped.dismissesChat)
            XCTAssertFalse(skipped.refreshesChat)
            XCTAssertEqual(skipped.keptDraft, draft)
            XCTAssertNil(ChatViewController.validatedChatMessage(draft))
        }
        let missingDraft = reload(" bike ", nil, true, NSDictionary())
        XCTAssertEqual(missingDraft.draft, "")
        XCTAssertFalse(missingDraft.posts)
        XCTAssertFalse(missingDraft.reloadsTrades)
        XCTAssertFalse(missingDraft.dismissesChat)
        XCTAssertEqual(missingDraft.keptDraft, "")

        let failed = reload(" bike ", " hello ", false, emptyObject)
        XCTAssertEqual(failed.tradeId, " bike ")
        XCTAssertNotEqual(failed.tradeId, "bike")
        XCTAssertNotEqual(failed.tradeId, "a%20")
        XCTAssertEqual(failed.draft, " hello ")
        XCTAssertFalse(failed.showsLengthAlert)
        XCTAssertTrue(failed.posts)
        XCTAssertEqual(failed.requestURL, base + "trades/bike/chat")
        XCTAssertEqual(
            failed.requestURL,
            ChatViewController.chatRequestURL(apiBase: base, tradeId: " bike ")
        )
        XCTAssertFalse((failed.requestURL ?? "").contains(" bike "))
        XCTAssertFalse((failed.requestURL ?? "").contains("%20"))
        XCTAssertFalse(failed.clearsTextField)
        XCTAssertTrue(failed.reloadsTrades)
        XCTAssertNotEqual(failed.reloadsTrades, failed.clearsTextField)
        XCTAssertEqual(failed.keptDraft, " hello ")
        XCTAssertNotEqual(failed.keptDraft, "hello")
        XCTAssertFalse(failed.dismissesChat)
        XCTAssertFalse(failed.refreshesChat)
        XCTAssertFalse(failed.replacesChat)
        XCTAssertFalse(failed.filtersDates)
        XCTAssertFalse(failed.unwrapsJSON)
        let failedClear = send(" bike ", " hello ", false, emptyObject)
        XCTAssertTrue(failedClear.posts)
        XCTAssertFalse(failedClear.clearsTextField)
        XCTAssertFalse(failedClear.refreshesChat)
        XCTAssertEqual(failedClear.postString, "message=hello")
        XCTAssertEqual(failedClear.keptDraft, failed.keptDraft)

        let encoded = reload("a&b", " a&b=c+1 ", true, emptyObject)
        XCTAssertEqual(encoded.tradeId, "a&b")
        XCTAssertNotEqual(encoded.tradeId, "a%26b")
        XCTAssertEqual(encoded.requestURL, base + "trades/a%26b/chat")
        XCTAssertTrue(encoded.posts)
        XCTAssertTrue(encoded.clearsTextField)
        XCTAssertTrue(encoded.reloadsTrades)
        XCTAssertEqual(encoded.keptDraft, "")
        XCTAssertFalse(encoded.dismissesChat)
        XCTAssertFalse(encoded.refreshesChat)
        XCTAssertFalse(encoded.replacesChat)
        let encodedClear = send("a&b", " a&b=c+1 ", true, emptyObject)
        XCTAssertEqual(encodedClear.postString, "message=a%26b%3Dc%2B1")
        XCTAssertEqual(
            encodedClear.postString,
            ChatViewController.chatPostString(message: "a&b=c+1")
        )
        XCTAssertTrue(encodedClear.refreshesChat)
        XCTAssertFalse(encoded.refreshesChat)
        XCTAssertNotEqual(encoded.refreshesChat, encodedClear.refreshesChat)
        let encodedFail = reload("a&b", " a&b=c+1 ", false, emptyObject)
        XCTAssertTrue(encodedFail.posts)
        XCTAssertTrue(encodedFail.reloadsTrades)
        XCTAssertFalse(encodedFail.clearsTextField)
        XCTAssertFalse(encodedFail.dismissesChat)
        XCTAssertEqual(encodedFail.keptDraft, " a&b=c+1 ")
        XCTAssertNotEqual(encodedFail.keptDraft, "a&b=c+1")
        XCTAssertNotEqual(encodedFail.keptDraft, "a%26b%3Dc%2B1")

        let upper = reload("P1", "hi", true, NSDictionary())
        XCTAssertEqual(upper.tradeId, "P1")
        XCTAssertNotEqual(upper.tradeId, "p1")
        XCTAssertEqual(upper.requestURL, base + "trades/P1/chat")
        XCTAssertTrue(upper.reloadsTrades)
        XCTAssertTrue(upper.clearsTextField)
        XCTAssertFalse(upper.dismissesChat)
        XCTAssertFalse(upper.refreshesChat)
        XCTAssertTrue(send("P1", "hi", true, NSDictionary()).refreshesChat)

        let mutable = NSMutableDictionary()
        mutable.setValue("sent", forKey: "message")
        let withNull = NSMutableDictionary()
        withNull.setValue(NSNull(), forKey: "message")
        let accepted: [Any?] = [
            emptyObject,
            NSDictionary(),
            mutable,
            withNull,
            ["message": "sent"] as NSDictionary
        ]
        for body in accepted {
            let cleared = reload("P1", " hi ", true, body)
            XCTAssertTrue(cleared.posts)
            XCTAssertTrue(cleared.clearsTextField)
            XCTAssertTrue(cleared.reloadsTrades)
            XCTAssertEqual(cleared.keptDraft, "")
            XCTAssertFalse(cleared.dismissesChat)
            XCTAssertFalse(cleared.refreshesChat)
            XCTAssertFalse(cleared.replacesChat)
            XCTAssertFalse(cleared.filtersDates)
            XCTAssertFalse(cleared.unwrapsJSON)
            let clear = send("P1", " hi ", true, body)
            XCTAssertTrue(clear.clearsTextField)
            XCTAssertTrue(clear.refreshesChat)
            XCTAssertEqual(clear.postString, "message=hi")
            XCTAssertFalse(ChatViewController.chatRefreshReplacement(
                apiBase: base,
                tradeId: "P1",
                seededChat: seed,
                httpOk: true,
                json: body
            ).replacesChat)
        }

        let rejected: [Any?] = [
            nil,
            NSNull(),
            parsed("null"),
            fresh,
            parsed("[]"),
            parsed("[\"hi\"]"),
            "hi",
            parsed("\"hi\""),
            "ok",
            NSNumber(value: 0),
            parsed("0"),
            true,
            false,
            parsed("true")
        ]
        for body in rejected {
            let kept = reload(" bike ", " hello ", true, body)
            XCTAssertTrue(kept.posts)
            XCTAssertFalse(kept.clearsTextField)
            XCTAssertTrue(kept.reloadsTrades)
            XCTAssertNotEqual(kept.reloadsTrades, kept.clearsTextField)
            XCTAssertEqual(kept.keptDraft, " hello ")
            XCTAssertNotEqual(kept.keptDraft, "")
            XCTAssertFalse(kept.dismissesChat)
            XCTAssertFalse(kept.refreshesChat)
            XCTAssertFalse(kept.replacesChat)
            XCTAssertFalse(kept.filtersDates)
            XCTAssertFalse(kept.unwrapsJSON)
            let failedBody = reload("P1", " hello ", false, body)
            XCTAssertTrue(failedBody.posts)
            XCTAssertTrue(failedBody.reloadsTrades)
            XCTAssertFalse(failedBody.clearsTextField)
            XCTAssertFalse(failedBody.dismissesChat)
            XCTAssertEqual(failedBody.keptDraft, " hello ")
            XCTAssertFalse(send("P1", " hello ", false, body).refreshesChat)
        }
        let strings = NSMutableArray()
        strings.add("hi")
        let stringArray = reload(" bike ", "hello", true, strings)
        XCTAssertTrue(stringArray.reloadsTrades)
        XCTAssertFalse(stringArray.clearsTextField)
        XCTAssertFalse(stringArray.dismissesChat)
        XCTAssertEqual(stringArray.keptDraft, "hello")
        let mixed = NSMutableArray()
        mixed.add(seedMessage)
        mixed.add("nope")
        XCTAssertTrue(reload(" bike ", "hello", true, mixed).reloadsTrades)
        XCTAssertFalse(reload(" bike ", "hello", true, mixed).clearsTextField)
        XCTAssertFalse(reload(" bike ", "hello", true, mixed).dismissesChat)
        let loose: [Any] = [seedMessage]
        XCTAssertTrue(reload(" bike ", "hello", true, loose).reloadsTrades)
        XCTAssertFalse(reload(" bike ", "hello", true, loose).replacesChat)
        XCTAssertEqual(reload(" bike ", "hello", true, [] as [NSDictionary]).keptDraft, "hello")
        XCTAssertTrue(reload(" bike ", "hello", true, [] as [NSDictionary]).reloadsTrades)
        let emptyArray = reload(" bike ", " hello ", true, NSMutableArray())
        XCTAssertTrue(emptyArray.reloadsTrades)
        XCTAssertFalse(emptyArray.clearsTextField)
        XCTAssertFalse(emptyArray.dismissesChat)
        XCTAssertFalse(emptyArray.refreshesChat)
        XCTAssertFalse(emptyArray.replacesChat)
        XCTAssertEqual(emptyArray.keptDraft, " hello ")
        XCTAssertTrue(ChatViewController.chatRefreshReplacement(
            apiBase: base,
            tradeId: " bike ",
            seededChat: seed,
            httpOk: true,
            json: NSMutableArray()
        ).replacesChat)
        let pollWouldReplace = ChatViewController.chatRefreshReplacement(
            apiBase: base,
            tradeId: " bike ",
            seededChat: seed,
            httpOk: true,
            json: fresh
        )
        XCTAssertTrue(pollWouldReplace.replacesChat)
        XCTAssertFalse(pollWouldReplace.clearsTextField)
        XCTAssertEqual(pollWouldReplace.chat.count, 1)
        let sendKeeps = reload(" bike ", " hello ", true, fresh)
        XCTAssertTrue(sendKeeps.reloadsTrades)
        XCTAssertFalse(sendKeeps.clearsTextField)
        XCTAssertFalse(sendKeeps.dismissesChat)
        XCTAssertFalse(sendKeeps.refreshesChat)
        XCTAssertFalse(sendKeeps.replacesChat)
        XCTAssertEqual(sendKeeps.keptDraft, " hello ")
        let failedArray = reload(" bike ", " hello ", false, fresh)
        XCTAssertTrue(failedArray.reloadsTrades)
        XCTAssertFalse(failedArray.clearsTextField)
        XCTAssertFalse(failedArray.dismissesChat)
        XCTAssertEqual(failedArray.keptDraft, " hello ")

        let exact = String(repeating: Character("b"), count: ChatViewController.maxChatMessageLength)
        let exactReload = reload(" bike ", exact, true, NSDictionary())
        XCTAssertFalse(exactReload.showsLengthAlert)
        XCTAssertTrue(exactReload.posts)
        XCTAssertTrue(exactReload.reloadsTrades)
        XCTAssertTrue(exactReload.clearsTextField)
        XCTAssertFalse(exactReload.dismissesChat)
        XCTAssertFalse(exactReload.refreshesChat)
        XCTAssertEqual(exactReload.keptDraft, "")
        XCTAssertTrue(send(" bike ", exact, true, NSDictionary()).refreshesChat)
        let exactFail = reload(" bike ", exact, false, NSDictionary())
        XCTAssertTrue(exactFail.posts)
        XCTAssertTrue(exactFail.reloadsTrades)
        XCTAssertFalse(exactFail.clearsTextField)
        XCTAssertFalse(exactFail.dismissesChat)
        XCTAssertEqual(exactFail.keptDraft, exact)

        let spaces = String(repeating: Character(" "), count: ChatViewController.maxChatMessageLength)
        let spacesOnly = reload(" bike ", spaces, true, NSDictionary())
        XCTAssertFalse(spacesOnly.showsLengthAlert)
        XCTAssertFalse(spacesOnly.posts)
        XCTAssertFalse(spacesOnly.reloadsTrades)
        XCTAssertFalse(spacesOnly.clearsTextField)
        XCTAssertFalse(spacesOnly.dismissesChat)
        XCTAssertEqual(spacesOnly.requestURL, base + "trades/bike/chat")
        XCTAssertEqual(spacesOnly.keptDraft, spaces)
        XCTAssertNil(ChatViewController.validatedChatMessage(spaces))

        let over = String(repeating: Character("a"), count: ChatViewController.maxChatMessageLength + 1)
        let overReload = reload(" bike ", over, true, NSDictionary())
        XCTAssertTrue(overReload.showsLengthAlert)
        XCTAssertFalse(overReload.posts)
        XCTAssertFalse(overReload.reloadsTrades)
        XCTAssertFalse(overReload.clearsTextField)
        XCTAssertFalse(overReload.dismissesChat)
        XCTAssertFalse(overReload.refreshesChat)
        XCTAssertEqual(overReload.requestURL, base + "trades/bike/chat")
        XCTAssertEqual(overReload.keptDraft, over)
        XCTAssertNil(ChatViewController.validatedChatMessage(over))

        let trimmedFit = " " + exact
        XCTAssertEqual(trimmedFit.characters.count, ChatViewController.maxChatMessageLength + 1)
        XCTAssertEqual(ChatViewController.validatedChatMessage(trimmedFit), exact)
        let alertInstead = reload(" bike ", trimmedFit, true, emptyObject)
        XCTAssertTrue(alertInstead.showsLengthAlert)
        XCTAssertFalse(alertInstead.posts)
        XCTAssertFalse(alertInstead.reloadsTrades)
        XCTAssertFalse(alertInstead.clearsTextField)
        XCTAssertFalse(alertInstead.dismissesChat)
        XCTAssertFalse(alertInstead.refreshesChat)
        XCTAssertEqual(alertInstead.keptDraft, trimmedFit)
        XCTAssertNotEqual(alertInstead.keptDraft, exact)
        XCTAssertFalse(alertInstead.unwrapsJSON)
        XCTAssertNil(send(" bike ", trimmedFit, true, emptyObject).message)

        XCTAssertFalse(ChatViewController.shouldAutoDismissForOrientation(.portrait))
        XCTAssertNil(HLSwappViewController.chatSegueBadgeHide(
            resolvedTrade: nil,
            storedPeerId: " bike "
        ).hidesCurrentChatBadge)
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: 1,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    func testChatCloseReloadsAndDismissesWithoutSendGates() {
        let base = "https://api.example.test/v1/"
        let productsReceivedTag = 90441
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )

        func parsed(_ raw: String) -> Any? {
            guard let data = raw.data(using: String.Encoding.utf8) else {
                return nil
            }
            let json = try? JSONSerialization.jsonObject(with: data, options: [])
            return json as AnyObject?
        }
        func close(
            _ tradeId: String,
            _ draft: String?,
            _ ok: Bool,
            _ json: Any?
        ) -> ChatCloseDismiss {
            return ChatViewController.chatCloseDismiss(
                tradeId: tradeId,
                draft: draft,
                httpOk: ok,
                json: json
            )
        }
        func reload(
            _ tradeId: String,
            _ draft: String?,
            _ ok: Bool,
            _ json: Any?
        ) -> ChatSendTradeReload {
            return ChatViewController.chatSendTradeReload(
                apiBase: base,
                tradeId: tradeId,
                draft: draft,
                httpOk: ok,
                json: json
            )
        }
        func assertCloses(_ decision: ChatCloseDismiss, _ tradeId: String, _ draft: String) {
            XCTAssertEqual(decision.tradeId, tradeId)
            XCTAssertEqual(decision.draft, draft)
            XCTAssertEqual(decision.keptDraft, draft)
            XCTAssertFalse(decision.showsLengthAlert)
            XCTAssertFalse(decision.posts)
            XCTAssertNil(decision.requestURL)
            XCTAssertNil(decision.postString)
            XCTAssertFalse(decision.clearsTextField)
            XCTAssertTrue(decision.reloadsTrades)
            XCTAssertTrue(decision.dismissesChat)
            XCTAssertFalse(decision.waitsForReload)
            XCTAssertFalse(decision.requiresReloadSuccess)
            XCTAssertFalse(decision.refreshesChat)
            XCTAssertFalse(decision.replacesChat)
            XCTAssertFalse(decision.filtersDates)
            XCTAssertFalse(decision.unwrapsJSON)
            XCTAssertFalse(reload(tradeId, draft, true, NSDictionary()).dismissesChat)
        }

        let freshJSON = "[{\"message\":\"fresh\",\"date\":\"2026-11-27T10:02:00.000Z\"}]"
        let fresh = parsed(freshJSON)
        XCTAssertNotNil(fresh as? [NSDictionary])
        XCTAssertNil(fresh as? NSDictionary)
        let emptyObject = parsed("{}")
        XCTAssertNotNil(emptyObject as? NSDictionary)
        XCTAssertNil(emptyObject as? [NSDictionary])
        let seedMessage: NSDictionary = [
            "message": "keep-me",
            "date": "2026-11-27T09:00:00.000Z"
        ]
        let seed = [seedMessage]

        let blanks = ["", " ", "   ", "\n", "\t"]
        for stored in blanks {
            let skipped = close(stored, " hello ", true, emptyObject)
            assertCloses(skipped, stored, " hello ")
            XCTAssertNil(ChatViewController.chatRequestURL(apiBase: base, tradeId: stored))
            let sendSkipped = reload(stored, " hello ", true, emptyObject)
            XCTAssertFalse(sendSkipped.posts)
            XCTAssertFalse(sendSkipped.reloadsTrades)
            XCTAssertFalse(sendSkipped.dismissesChat)
            XCTAssertNil(sendSkipped.requestURL)
            XCTAssertNotEqual(skipped.reloadsTrades, sendSkipped.reloadsTrades)
            XCTAssertNotEqual(skipped.dismissesChat, sendSkipped.dismissesChat)
        }
        let spaceId = close(" ", " hello ", false, nil)
        let emptyId = close("", " hello ", false, nil)
        let newlineId = close("\n", " hello ", false, nil)
        XCTAssertNotEqual(spaceId.tradeId, emptyId.tradeId)
        XCTAssertNotEqual(spaceId.tradeId, newlineId.tradeId)
        XCTAssertEqual(spaceId.keptDraft, " hello ")
        XCTAssertNotEqual(spaceId.keptDraft, "hello")

        let padded = close(" bike ", " hello ", true, emptyObject)
        assertCloses(padded, " bike ", " hello ")
        XCTAssertNotEqual(padded.tradeId, "bike")
        XCTAssertNotEqual(padded.tradeId, "bike%20")
        XCTAssertEqual(
            ChatViewController.chatRequestURL(apiBase: base, tradeId: " bike "),
            base + "trades/bike/chat"
        )
        let encodedId = close("a&b", " hello ", false, NSNull())
        assertCloses(encodedId, "a&b", " hello ")
        XCTAssertNotEqual(encodedId.tradeId, "a%26b")
        XCTAssertEqual(
            ChatViewController.chatRequestURL(apiBase: base, tradeId: "a&b"),
            base + "trades/a%26b/chat"
        )
        let upper = close("P1", " hello ", true, NSDictionary())
        assertCloses(upper, "P1", " hello ")
        XCTAssertNotEqual(upper.tradeId, "p1")
        XCTAssertEqual(
            ChatViewController.chatRequestURL(apiBase: base, tradeId: "P1"),
            base + "trades/P1/chat"
        )
        let sendWouldClear = reload("P1", " hello ", true, emptyObject)
        XCTAssertTrue(sendWouldClear.posts)
        XCTAssertTrue(sendWouldClear.clearsTextField)
        XCTAssertTrue(sendWouldClear.reloadsTrades)
        XCTAssertFalse(sendWouldClear.dismissesChat)
        XCTAssertEqual(sendWouldClear.keptDraft, "")
        XCTAssertEqual(sendWouldClear.requestURL, base + "trades/P1/chat")
        XCTAssertFalse(upper.clearsTextField)
        XCTAssertEqual(upper.keptDraft, " hello ")
        XCTAssertNotEqual(upper.dismissesChat, sendWouldClear.dismissesChat)
        XCTAssertTrue(ChatViewController.chatSendClear(
            apiBase: base,
            tradeId: "P1",
            draft: " hello ",
            httpOk: true,
            json: emptyObject
        ).refreshesChat)
        XCTAssertFalse(upper.refreshesChat)

        let rawForm = " a&b=c+1 "
        let formClose = close(" bike ", rawForm, true, emptyObject)
        assertCloses(formClose, " bike ", rawForm)
        XCTAssertEqual(ChatViewController.validatedChatMessage(rawForm), "a&b=c+1")
        XCTAssertEqual(
            ChatViewController.chatPostString(message: "a&b=c+1"),
            "message=a%26b%3Dc%2B1"
        )
        XCTAssertNotEqual(formClose.keptDraft, "a&b=c+1")
        XCTAssertNotEqual(formClose.keptDraft, "message=a%26b%3Dc%2B1")
        XCTAssertNil(formClose.postString)
        let formSend = reload(" bike ", rawForm, false, emptyObject)
        XCTAssertTrue(formSend.posts)
        XCTAssertTrue(formSend.reloadsTrades)
        XCTAssertFalse(formSend.clearsTextField)
        XCTAssertFalse(formSend.dismissesChat)
        XCTAssertEqual(formSend.keptDraft, rawForm)

        let draftBlanks: [String?] = ["", " ", "   ", "\n", "\t", nil]
        for draft in draftBlanks {
            let expected = draft ?? ""
            let still = close("P1", draft, true, emptyObject)
            assertCloses(still, "P1", expected)
            let sendBlank = reload("P1", draft, true, emptyObject)
            XCTAssertFalse(sendBlank.posts)
            XCTAssertFalse(sendBlank.reloadsTrades)
            XCTAssertFalse(sendBlank.dismissesChat)
            XCTAssertFalse(sendBlank.showsLengthAlert)
            XCTAssertNotEqual(still.reloadsTrades, sendBlank.reloadsTrades)
            XCTAssertEqual(still.keptDraft, expected)
        }
        XCTAssertNotEqual(close("P1", " ", false, nil).keptDraft, "")
        XCTAssertNotEqual(close("P1", " ", false, nil).keptDraft, "\n")

        let mutable = NSMutableDictionary()
        mutable.setValue("sent", forKey: "message")
        let withNull = NSMutableDictionary()
        withNull.setValue(NSNull(), forKey: "message")
        let accepted: [Any?] = [
            emptyObject,
            NSDictionary(),
            mutable,
            withNull,
            ["message": "sent"] as NSDictionary
        ]
        for body in accepted {
            let cleared = close("P1", " hi ", true, body)
            assertCloses(cleared, "P1", " hi ")
            XCTAssertNotEqual(cleared.keptDraft, "hi")
            let sendClear = reload("P1", " hi ", true, body)
            XCTAssertTrue(sendClear.clearsTextField)
            XCTAssertTrue(sendClear.reloadsTrades)
            XCTAssertFalse(sendClear.dismissesChat)
            XCTAssertEqual(sendClear.keptDraft, "")
            XCTAssertFalse(ChatViewController.chatRefreshReplacement(
                apiBase: base,
                tradeId: "P1",
                seededChat: seed,
                httpOk: true,
                json: body
            ).replacesChat)
            let failedClear = close("P1", " hi ", false, body)
            assertCloses(failedClear, "P1", " hi ")
            XCTAssertFalse(reload("P1", " hi ", false, body).clearsTextField)
            XCTAssertTrue(reload("P1", " hi ", false, body).reloadsTrades)
            XCTAssertFalse(reload("P1", " hi ", false, body).dismissesChat)
        }

        let rejected: [Any?] = [
            nil,
            NSNull(),
            parsed("null"),
            fresh,
            parsed("[]"),
            parsed("[\"hi\"]"),
            "hi",
            parsed("\"hi\""),
            "ok",
            NSNumber(value: 0),
            parsed("0"),
            true,
            false,
            parsed("true")
        ]
        for body in rejected {
            let kept = close(" bike ", " hello ", true, body)
            assertCloses(kept, " bike ", " hello ")
            let sendKept = reload(" bike ", " hello ", true, body)
            XCTAssertTrue(sendKept.posts)
            XCTAssertTrue(sendKept.reloadsTrades)
            XCTAssertFalse(sendKept.clearsTextField)
            XCTAssertFalse(sendKept.dismissesChat)
            XCTAssertEqual(sendKept.keptDraft, " hello ")
            let failed = close(" bike ", " hello ", false, body)
            assertCloses(failed, " bike ", " hello ")
            XCTAssertFalse(failed.waitsForReload)
            XCTAssertNotEqual(failed.dismissesChat, sendKept.dismissesChat)
        }
        let strings = NSMutableArray()
        strings.add("hi")
        assertCloses(close(" bike ", "hello", true, strings), " bike ", "hello")
        XCTAssertFalse(reload(" bike ", "hello", true, strings).dismissesChat)
        XCTAssertTrue(reload(" bike ", "hello", true, strings).reloadsTrades)
        let mixed = NSMutableArray()
        mixed.add(seedMessage)
        mixed.add("nope")
        assertCloses(close(" bike ", "hello", false, mixed), " bike ", "hello")
        let loose: [Any] = [seedMessage]
        assertCloses(close(" bike ", "hello", true, loose), " bike ", "hello")
        XCTAssertFalse(close(" bike ", "hello", true, loose).replacesChat)
        assertCloses(close(" bike ", "hello", true, [] as [NSDictionary]), " bike ", "hello")
        assertCloses(close(" bike ", " hello ", true, NSMutableArray()), " bike ", " hello ")
        XCTAssertTrue(ChatViewController.chatRefreshReplacement(
            apiBase: base,
            tradeId: " bike ",
            seededChat: seed,
            httpOk: true,
            json: NSMutableArray()
        ).replacesChat)
        let pollWouldReplace = ChatViewController.chatRefreshReplacement(
            apiBase: base,
            tradeId: " bike ",
            seededChat: seed,
            httpOk: true,
            json: fresh
        )
        XCTAssertTrue(pollWouldReplace.replacesChat)
        XCTAssertFalse(pollWouldReplace.clearsTextField)
        XCTAssertEqual(pollWouldReplace.chat.count, 1)
        let arrayClose = close(" bike ", " hello ", true, fresh)
        assertCloses(arrayClose, " bike ", " hello ")
        XCTAssertFalse(arrayClose.replacesChat)
        XCTAssertNotEqual(arrayClose.replacesChat, pollWouldReplace.replacesChat)
        let arraySend = reload(" bike ", " hello ", true, fresh)
        XCTAssertTrue(arraySend.reloadsTrades)
        XCTAssertFalse(arraySend.dismissesChat)
        XCTAssertFalse(arraySend.replacesChat)
        XCTAssertEqual(arraySend.keptDraft, " hello ")

        let exact = String(repeating: Character("b"), count: ChatViewController.maxChatMessageLength)
        let exactClose = close(" bike ", exact, true, NSDictionary())
        assertCloses(exactClose, " bike ", exact)
        XCTAssertEqual(ChatViewController.validatedChatMessage(exact), exact)
        XCTAssertFalse(exactClose.showsLengthAlert)
        let exactSend = reload(" bike ", exact, true, NSDictionary())
        XCTAssertFalse(exactSend.showsLengthAlert)
        XCTAssertTrue(exactSend.posts)
        XCTAssertTrue(exactSend.reloadsTrades)
        XCTAssertTrue(exactSend.clearsTextField)
        XCTAssertFalse(exactSend.dismissesChat)
        XCTAssertEqual(exactSend.keptDraft, "")
        XCTAssertNotEqual(exactClose.clearsTextField, exactSend.clearsTextField)
        XCTAssertEqual(exactClose.keptDraft, exact)

        let spaces = String(repeating: Character(" "), count: ChatViewController.maxChatMessageLength)
        let spacesClose = close(" bike ", spaces, true, NSDictionary())
        assertCloses(spacesClose, " bike ", spaces)
        XCTAssertNil(ChatViewController.validatedChatMessage(spaces))
        XCTAssertFalse(spacesClose.showsLengthAlert)
        let spacesSend = reload(" bike ", spaces, true, NSDictionary())
        XCTAssertFalse(spacesSend.showsLengthAlert)
        XCTAssertFalse(spacesSend.posts)
        XCTAssertFalse(spacesSend.reloadsTrades)
        XCTAssertFalse(spacesSend.dismissesChat)
        XCTAssertEqual(spacesSend.keptDraft, spaces)
        XCTAssertNotEqual(spacesClose.reloadsTrades, spacesSend.reloadsTrades)

        let over = String(repeating: Character("a"), count: ChatViewController.maxChatMessageLength + 1)
        let overClose = close(" bike ", over, true, NSDictionary())
        assertCloses(overClose, " bike ", over)
        XCTAssertNil(ChatViewController.validatedChatMessage(over))
        XCTAssertFalse(overClose.showsLengthAlert)
        XCTAssertEqual(overClose.keptDraft, over)
        let overSend = reload(" bike ", over, true, NSDictionary())
        XCTAssertTrue(overSend.showsLengthAlert)
        XCTAssertFalse(overSend.posts)
        XCTAssertFalse(overSend.reloadsTrades)
        XCTAssertFalse(overSend.dismissesChat)
        XCTAssertEqual(overSend.keptDraft, over)
        XCTAssertNotEqual(overClose.showsLengthAlert, overSend.showsLengthAlert)
        XCTAssertNotEqual(overClose.reloadsTrades, overSend.reloadsTrades)

        let trimmedFit = " " + exact
        XCTAssertEqual(trimmedFit.characters.count, ChatViewController.maxChatMessageLength + 1)
        XCTAssertEqual(ChatViewController.validatedChatMessage(trimmedFit), exact)
        let alertClose = close(" bike ", trimmedFit, true, emptyObject)
        assertCloses(alertClose, " bike ", trimmedFit)
        XCTAssertFalse(alertClose.showsLengthAlert)
        XCTAssertEqual(alertClose.keptDraft, trimmedFit)
        XCTAssertNotEqual(alertClose.keptDraft, exact)
        let alertSend = reload(" bike ", trimmedFit, true, emptyObject)
        XCTAssertTrue(alertSend.showsLengthAlert)
        XCTAssertFalse(alertSend.posts)
        XCTAssertFalse(alertSend.reloadsTrades)
        XCTAssertFalse(alertSend.dismissesChat)
        XCTAssertNil(ChatViewController.chatSendClear(
            apiBase: base,
            tradeId: " bike ",
            draft: trimmedFit,
            httpOk: true,
            json: emptyObject
        ).message)

        XCTAssertFalse(ChatViewController.shouldAutoDismissForOrientation(.portrait))
        XCTAssertTrue(close("P1", " hello ", false, nil).dismissesChat)
        XCTAssertNil(HLSwappViewController.chatSegueBadgeHide(
            resolvedTrade: nil,
            storedPeerId: " bike "
        ).hidesCurrentChatBadge)
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: 1,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    func testChatSectionHeaderTitleUsesFirstCommentRelativeDate() {
        let productsReceivedTag = 90441
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )
        XCTAssertEqual(CommonUtils.sharedInstance.relativeDateLabel(fromISO: nil, numericDates: true), "")
        XCTAssertEqual(CommonUtils.sharedInstance.relativeDateLabel(fromISO: "", numericDates: true), "")
        XCTAssertEqual(ChatViewController.chatHeaderRelativeLabel(fromISO: nil), "")
        XCTAssertEqual(ChatViewController.chatHeaderRelativeLabel(fromISO: ""), "")
        XCTAssertEqual(
            ChatViewController.chatHeaderRelativeLabel(fromISO: nil),
            CommonUtils.sharedInstance.relativeDateLabel(fromISO: nil, numericDates: true)
        )
        let spacedLabel = ChatViewController.chatHeaderRelativeLabel(fromISO: " ")
        XCTAssertFalse(spacedLabel.isEmpty)
        XCTAssertEqual(
            spacedLabel,
            CommonUtils.sharedInstance.relativeDateLabel(fromISO: " ", numericDates: true)
        )
        XCTAssertNotEqual(spacedLabel, "")
        let oldISO = "2020-01-01T00:00:00.000Z"
        let oldLabel = ChatViewController.chatHeaderRelativeLabel(fromISO: oldISO)
        XCTAssertFalse(oldLabel.isEmpty)
        XCTAssertEqual(
            oldLabel,
            CommonUtils.sharedInstance.relativeDateLabel(fromISO: oldISO, numericDates: true)
        )
        XCTAssertNotEqual(oldLabel, CommonUtils.chatDateSectionKey(oldISO))
        XCTAssertEqual(CommonUtils.chatDateSectionKey(oldISO), "2020-01-01T00")

        func row(_ date: Any?, _ message: String) -> NSDictionary {
            let item = NSMutableDictionary()
            if let date = date {
                item.setValue(date, forKey: "date")
            }
            item.setValue(message, forKey: "message")
            return item
        }
        func stored(_ pairs: [(String, Any)]) -> NSMutableDictionary {
            let sorted = NSMutableDictionary()
            for pair in pairs {
                sorted.setValue(pair.1, forKey: pair.0)
            }
            return sorted
        }
        func header(
            _ keys: [String],
            _ section: Int,
            _ chat: NSDictionary,
            _ label: (String?) -> String
        ) -> ChatSectionHeaderTitle {
            return ChatViewController.chatSectionHeaderTitle(
                sectionKeys: keys,
                section: section,
                sortedChat: chat,
                relativeLabel: label
            )
        }
        func stub(_ date: String?) -> String {
            if date == "first" {
                return "FIRST"
            }
            if date == "last" {
                return "LAST"
            }
            if date == "first-b" {
                return "SECTION-B"
            }
            if date == " " {
                return "spaced-date"
            }
            if date == "\n" {
                return "newline-date"
            }
            if date == "\t" {
                return "tab-date"
            }
            if date == "0" {
                return "zero"
            }
            if date == " 2026-11-28T10:02:00.000Z " {
                return "padded-iso"
            }
            return ""
        }
        func assertIdle(_ decision: ChatSectionHeaderTitle, _ key: String) {
            XCTAssertEqual(decision.sectionKey, key)
            XCTAssertFalse(decision.trimsKey)
            XCTAssertFalse(decision.readsLastComment)
            XCTAssertFalse(decision.dismissesChat)
            XCTAssertFalse(decision.posts)
            XCTAssertFalse(decision.reloadsTrades)
            XCTAssertFalse(decision.filtersDates)
            XCTAssertFalse(decision.replacesChat)
            XCTAssertFalse(decision.unwrapsJSON)
        }
        func assertKeeps(_ decision: ChatSectionHeaderTitle, _ key: String) {
            assertIdle(decision, key)
            XCTAssertEqual(decision.title, key)
            XCTAssertFalse(decision.usesRelativeDate)
        }
        func assertReplaces(_ decision: ChatSectionHeaderTitle, _ key: String, _ title: String) {
            assertIdle(decision, key)
            XCTAssertEqual(decision.title, title)
            XCTAssertNotEqual(decision.title, key)
            XCTAssertTrue(decision.usesRelativeDate)
            XCTAssertTrue(decision.readFirstComment)
            XCTAssertTrue(decision.commentCount > 0)
        }

        let emptyChat = NSMutableDictionary()
        let missing = header([], 0, emptyChat, stub)
        assertKeeps(missing, "")
        XCTAssertNil(missing.dateText)
        XCTAssertEqual(missing.commentCount, 0)
        XCTAssertFalse(missing.readFirstComment)
        assertKeeps(header(["hour"], 1, emptyChat, stub), "")
        assertKeeps(header(["hour"], -1, emptyChat, stub), "")
        assertKeeps(header(["hour"], Int.max, emptyChat, stub), "")

        let rawKey = " 2026-11-28T10 "
        var labelCalls = 0
        let noRows = header([rawKey], 0, emptyChat, { date in
            labelCalls += 1
            return stub(date)
        })
        assertKeeps(noRows, rawKey)
        XCTAssertEqual(labelCalls, 0)
        XCTAssertNotEqual(noRows.sectionKey, "2026-11-28T10")
        XCTAssertNotEqual(noRows.title, CommonUtils.chatDateSectionKey(rawKey))
        XCTAssertEqual(CommonUtils.chatDateSectionKey(rawKey), " 2026-11-28T1")

        let emptyRows = stored([(rawKey, [NSDictionary]())])
        let emptyDecision = header([rawKey], 0, emptyRows, { date in
            labelCalls += 1
            return stub(date)
        })
        assertKeeps(emptyDecision, rawKey)
        XCTAssertEqual(emptyDecision.commentCount, 0)
        XCTAssertFalse(emptyDecision.readFirstComment)
        XCTAssertEqual(labelCalls, 0)

        let wrongType: [Any] = [
            "nope",
            NSNumber(value: 1),
            NSNull(),
            ["date": "first"] as NSDictionary,
            ["first", "last"]
        ]
        for value in wrongType {
            let chat = stored([(rawKey, value)])
            let kept = header([rawKey], 0, chat, { date in
                labelCalls += 1
                return stub(date)
            })
            assertKeeps(kept, rawKey)
            XCTAssertNil(kept.dateText)
            XCTAssertEqual(kept.commentCount, 0)
        }
        XCTAssertEqual(labelCalls, 0)

        let first = row("first", "older")
        let last = row("last", "newer")
        let chat = stored([(rawKey, [first, last])])
        var seen = [String?]()
        let replaced = header([rawKey], 0, chat, { date in
            seen.append(date)
            return stub(date)
        })
        assertReplaces(replaced, rawKey, "FIRST")
        XCTAssertEqual(replaced.dateText, "first")
        XCTAssertEqual(replaced.commentCount, 2)
        XCTAssertEqual(seen.count, 1)
        XCTAssertEqual(seen[0], "first")
        XCTAssertNotEqual(replaced.title, "LAST")
        XCTAssertNotEqual(replaced.title, CommonUtils.chatDateSectionKey("first"))

        let emptyRelative = header([rawKey], 0, stored([(rawKey, [row("keep", "a"), row("last", "b")])]), stub)
        assertKeeps(emptyRelative, rawKey)
        XCTAssertEqual(emptyRelative.dateText, "keep")
        XCTAssertTrue(emptyRelative.readFirstComment)
        XCTAssertEqual(emptyRelative.commentCount, 2)
        XCTAssertNotEqual(emptyRelative.title, "LAST")

        let missingDate = header(
            [rawKey],
            0,
            stored([(rawKey, [row(nil, "a"), row("last", "b")])]),
            stub
        )
        assertKeeps(missingDate, rawKey)
        XCTAssertNil(missingDate.dateText)
        XCTAssertTrue(missingDate.readFirstComment)

        let nullDate = header(
            [rawKey],
            0,
            stored([(rawKey, [row(NSNull(), "a"), row("last", "b")])]),
            stub
        )
        assertKeeps(nullDate, rawKey)
        XCTAssertNil(nullDate.dateText)

        let numberDate = header(
            [rawKey],
            0,
            stored([(rawKey, [row(NSNumber(value: 3), "a"), row("last", "b")])]),
            stub
        )
        assertKeeps(numberDate, rawKey)
        XCTAssertNil(numberDate.dateText)

        let boolDate = header(
            [rawKey],
            0,
            stored([(rawKey, [row(true, "a"), row("last", "b")])]),
            stub
        )
        assertKeeps(boolDate, rawKey)
        XCTAssertNil(boolDate.dateText)

        let blankDate = header(
            ["hour"],
            0,
            stored([("hour", [row("", "a"), row("last", "b")])]),
            stub
        )
        assertKeeps(blankDate, "hour")
        XCTAssertEqual(blankDate.dateText, "")
        XCTAssertNotEqual(blankDate.dateText, " ")

        let spaceDate = header(
            ["hour"],
            0,
            stored([("hour", [row(" ", "a"), row("last", "b")])]),
            stub
        )
        assertReplaces(spaceDate, "hour", "spaced-date")
        XCTAssertEqual(spaceDate.dateText, " ")
        XCTAssertNotEqual(spaceDate.dateText, "")

        let newlineDate = header(
            ["hour"],
            0,
            stored([("hour", [row("\n", "a"), row("", "b")])]),
            stub
        )
        assertReplaces(newlineDate, "hour", "newline-date")
        XCTAssertEqual(newlineDate.dateText, "\n")
        XCTAssertNotEqual(newlineDate.dateText, "")

        let tabDate = header(
            ["hour"],
            0,
            stored([("hour", [row("\t", "a")])]),
            stub
        )
        assertReplaces(tabDate, "hour", "tab-date")
        XCTAssertEqual(tabDate.dateText, "\t")

        let numericString = header(
            ["hour"],
            0,
            stored([("hour", [row("0", "a"), row("last", "b")])]),
            stub
        )
        assertReplaces(numericString, "hour", "zero")
        XCTAssertEqual(numericString.dateText, "0")
        XCTAssertNotEqual(numericString.title, "LAST")

        let paddedISO = " 2026-11-28T10:02:00.000Z "
        let padded = header(
            ["hour"],
            0,
            stored([("hour", [row(paddedISO, "a"), row("last", "b")])]),
            stub
        )
        assertReplaces(padded, "hour", "padded-iso")
        XCTAssertEqual(padded.dateText, paddedISO)
        XCTAssertNotEqual(padded.dateText, "2026-11-28T10:02:00.000Z")
        XCTAssertNotEqual(padded.title, CommonUtils.chatDateSectionKey(paddedISO))

        let spaceLabel = header(["hour"], 0, stored([("hour", [row("first", "a")])]), { _ in
            return " "
        })
        assertReplaces(spaceLabel, "hour", " ")
        XCTAssertEqual(spaceLabel.title, " ")
        XCTAssertNotEqual(spaceLabel.title, "")

        let secondKey = "key-b"
        let two = stored([
            (rawKey, [row("first", "a"), row("last", "b")]),
            (secondKey, [row("first-b", "c"), row("last", "d")])
        ])
        let keys = [rawKey, secondKey]
        assertReplaces(header(keys, 0, two, stub), rawKey, "FIRST")
        assertReplaces(header(keys, 1, two, stub), secondKey, "SECTION-B")
        XCTAssertNotEqual(header(keys, 1, two, stub).title, "FIRST")
        XCTAssertNotEqual(header(keys, 1, two, stub).title, "LAST")

        let onlyOther = stored([("other", [row("first", "a")])])
        assertKeeps(header([rawKey], 0, onlyOther, stub), rawKey)

        let liveKey = "2020-01-01T00"
        let live = header(
            [liveKey],
            0,
            stored([(liveKey, [row(oldISO, "a"), row("last", "b")])]),
            { date in
                return ChatViewController.chatHeaderRelativeLabel(fromISO: date)
            }
        )
        assertReplaces(live, liveKey, oldLabel)
        XCTAssertEqual(live.dateText, oldISO)
        XCTAssertNotEqual(live.title, liveKey)
        XCTAssertNotEqual(live.title, CommonUtils.chatDateSectionKey(oldISO))
        XCTAssertNotEqual(live.title, "LAST")

        let liveBlank = header(
            [rawKey],
            0,
            stored([(rawKey, [row("", "a"), row(oldISO, "b")])]),
            { date in
                return ChatViewController.chatHeaderRelativeLabel(fromISO: date)
            }
        )
        assertKeeps(liveBlank, rawKey)
        XCTAssertEqual(liveBlank.dateText, "")
        XCTAssertNotEqual(liveBlank.title, oldLabel)

        let liveSpace = header(
            ["hour"],
            0,
            stored([("hour", [row(" ", "a"), row(oldISO, "b")])]),
            { date in
                return ChatViewController.chatHeaderRelativeLabel(fromISO: date)
            }
        )
        assertReplaces(liveSpace, "hour", spacedLabel)
        XCTAssertEqual(liveSpace.dateText, " ")
        XCTAssertNotEqual(liveSpace.title, oldLabel)

        let close = ChatViewController.chatCloseDismiss(
            tradeId: " bike ",
            draft: " hello ",
            httpOk: true,
            json: NSDictionary()
        )
        XCTAssertTrue(close.dismissesChat)
        XCTAssertTrue(close.reloadsTrades)
        XCTAssertFalse(close.posts)
        XCTAssertNotEqual(close.dismissesChat, live.dismissesChat)
        XCTAssertNotEqual(close.reloadsTrades, live.reloadsTrades)
        XCTAssertEqual(close.tradeId, " bike ")
        XCTAssertNotEqual(close.tradeId, "bike")

        XCTAssertFalse(ChatViewController.shouldAutoDismissForOrientation(.portrait))
        XCTAssertNil(HLSwappViewController.chatSegueBadgeHide(
            resolvedTrade: nil,
            storedPeerId: " bike "
        ).hidesCurrentChatBadge)
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: 1,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    func testChatHourSectionsKeepRawPrefixInFirstSeenOrder() {
        let productsReceivedTag = 90441
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )
        XCTAssertEqual(ChatViewController.chatHeaderRelativeLabel(fromISO: nil), "")
        XCTAssertEqual(ChatViewController.chatHeaderRelativeLabel(fromISO: ""), "")
        XCTAssertEqual(
            ChatViewController.chatHeaderRelativeLabel(fromISO: nil),
            CommonUtils.sharedInstance.relativeDateLabel(fromISO: nil, numericDates: true)
        )
        let spacedLabel = ChatViewController.chatHeaderRelativeLabel(fromISO: " ")
        XCTAssertFalse(spacedLabel.isEmpty)
        XCTAssertNotEqual(spacedLabel, " ")
        XCTAssertNotEqual(spacedLabel, "")
        let oldISO = "2020-01-01T00:00:00.000Z"
        let oldLabel = ChatViewController.chatHeaderRelativeLabel(fromISO: oldISO)
        XCTAssertFalse(oldLabel.isEmpty)
        XCTAssertEqual(CommonUtils.chatDateSectionKey(oldISO), "2020-01-01T00")
        XCTAssertNotEqual(oldLabel, CommonUtils.chatDateSectionKey(oldISO))

        func row(_ date: Any?, _ message: String) -> NSDictionary {
            let item = NSMutableDictionary()
            if let date = date {
                item.setValue(date, forKey: "date")
            }
            item.setValue(message, forKey: "message")
            return item
        }
        func grouped(_ chat: [NSDictionary]) -> ChatHourSections {
            return ChatViewController.chatHourSections(chat: chat)
        }
        func texts(_ decision: ChatHourSections, _ key: String) -> [String] {
            let rows = decision.sortedChat.object(forKey: key) as? [NSDictionary] ?? []
            var messages = [String]()
            for item in rows {
                messages.append(item.object(forKey: "message") as? String ?? "")
            }
            return messages
        }
        func allTexts(_ decision: ChatHourSections) -> [String] {
            var messages = [String]()
            for key in decision.sectionKeys {
                for message in texts(decision, key) {
                    messages.append(message)
                }
            }
            return messages
        }
        func assertIdle(_ decision: ChatHourSections) {
            XCTAssertFalse(decision.readsLastMessageDate)
            XCTAssertFalse(decision.trimsDate)
            XCTAssertFalse(decision.sortsKeys)
            XCTAssertFalse(decision.usesHeaderTitle)
            XCTAssertFalse(decision.dismissesChat)
            XCTAssertFalse(decision.posts)
            XCTAssertFalse(decision.reloadsTrades)
            XCTAssertFalse(decision.filtersDates)
            XCTAssertFalse(decision.replacesChat)
            XCTAssertFalse(decision.unwrapsJSON)
        }

        let empty = grouped([])
        assertIdle(empty)
        XCTAssertEqual(empty.sectionKeys, [])
        XCTAssertEqual(empty.sortedChat.count, 0)
        XCTAssertEqual(empty.skippedCount, 0)
        XCTAssertFalse(empty.appendedToExisting)

        let hour10 = "2026-11-28T10:02:00.000Z"
        let hour10Later = "2026-11-28T10:59:00.000Z"
        let hour11 = "2026-11-28T11:01:00.000Z"
        let hour22 = "2026-11-28T22:15:00.000Z"
        let hour01 = "2026-11-28T01:00:00.000Z"
        XCTAssertEqual(CommonUtils.chatDateSectionKey(hour10), "2026-11-28T10")
        XCTAssertEqual(CommonUtils.chatDateSectionKey(hour10Later), "2026-11-28T10")
        XCTAssertEqual(CommonUtils.chatDateSectionKey("2026-07"), "2026-07")
        XCTAssertNil(CommonUtils.chatDateSectionKey(""))

        let padded = " 2026-11-28T10:02:00.000Z "
        let paddedKey = " 2026-11-28T1"
        XCTAssertEqual(CommonUtils.chatDateSectionKey(padded), paddedKey)
        XCTAssertNotEqual(paddedKey, "2026-11-28T10")
        XCTAssertNotEqual(paddedKey, "2026-11-28T10:02:00.000Z")
        XCTAssertNotEqual(CommonUtils.chatDateSectionKey(padded), CommonUtils.chatDateSectionKey(hour10))
        let wide = String(repeating: Character(" "), count: 13)
        XCTAssertEqual(CommonUtils.chatDateSectionKey(wide + "extra"), wide)
        XCTAssertNil(CommonUtils.nonEmptyTrimmed(wide))
        XCTAssertNotEqual(wide, "")

        let skipped = grouped([
            row(nil, "missing"),
            row(NSNull(), "null"),
            row(NSNumber(value: 0), "number"),
            row(true, "bool"),
            row(false, "bool-false"),
            row("", "empty"),
            row(NSArray(object: hour10), "array"),
            row(["date": hour10] as NSDictionary, "dict"),
            row(hour10, "kept"),
            row(" ", "space"),
            row("\n", "newline"),
            row("\t", "tab"),
            row("0", "zero-string")
        ])
        assertIdle(skipped)
        XCTAssertEqual(skipped.skippedCount, 8)
        XCTAssertFalse(skipped.appendedToExisting)
        XCTAssertEqual(skipped.sectionKeys, [
            "2026-11-28T10",
            " ",
            "\n",
            "\t",
            "0"
        ])
        XCTAssertFalse(skipped.sectionKeys.contains(""))
        XCTAssertTrue(skipped.sectionKeys.contains("0"))
        XCTAssertEqual(texts(skipped, "2026-11-28T10"), ["kept"])
        XCTAssertEqual(texts(skipped, " "), ["space"])
        XCTAssertEqual(texts(skipped, "\n"), ["newline"])
        XCTAssertEqual(texts(skipped, "\t"), ["tab"])
        XCTAssertEqual(texts(skipped, "0"), ["zero-string"])
        XCTAssertEqual(allTexts(skipped), ["kept", "space", "newline", "tab", "zero-string"])
        XCTAssertNotEqual(skipped.sectionKeys[1], spacedLabel)
        XCTAssertNotEqual(skipped.sectionKeys[1], "")
        XCTAssertNotEqual(texts(skipped, "0"), ["number"])

        let sameHour = grouped([
            row(hour10, "older"),
            row(hour10Later, "newer"),
            row(hour11, "next")
        ])
        assertIdle(sameHour)
        XCTAssertTrue(sameHour.appendedToExisting)
        XCTAssertEqual(sameHour.skippedCount, 0)
        XCTAssertEqual(sameHour.sectionKeys, ["2026-11-28T10", "2026-11-28T11"])
        XCTAssertEqual(sameHour.sectionKeys.count, 2)
        XCTAssertEqual(texts(sameHour, "2026-11-28T10"), ["older", "newer"])
        XCTAssertEqual(texts(sameHour, "2026-11-28T11"), ["next"])
        XCTAssertNotEqual(texts(sameHour, "2026-11-28T10"), ["newer"])
        XCTAssertNotEqual(sameHour.sectionKeys, ["2026-11-28T11"])

        let interleaved = grouped([
            row(hour10, "older"),
            row(hour22, "mid"),
            row(hour10Later, "newer")
        ])
        assertIdle(interleaved)
        XCTAssertTrue(interleaved.appendedToExisting)
        XCTAssertEqual(interleaved.sectionKeys, ["2026-11-28T10", "2026-11-28T22"])
        XCTAssertEqual(texts(interleaved, "2026-11-28T10"), ["older", "newer"])
        XCTAssertEqual(texts(interleaved, "2026-11-28T22"), ["mid"])
        XCTAssertNotEqual(interleaved.sectionKeys, ["2026-11-28T22"])
        XCTAssertNotEqual(texts(interleaved, "2026-11-28T22"), ["older", "mid", "newer"])

        let unsorted = grouped([
            row(hour22, "late"),
            row(hour01, "early")
        ])
        assertIdle(unsorted)
        XCTAssertEqual(unsorted.sectionKeys, ["2026-11-28T22", "2026-11-28T01"])
        XCTAssertNotEqual(unsorted.sectionKeys, unsorted.sectionKeys.sorted())
        XCTAssertEqual(texts(unsorted, "2026-11-28T22"), ["late"])
        XCTAssertEqual(texts(unsorted, "2026-11-28T01"), ["early"])

        let paddedGroups = grouped([
            row(padded, "pad"),
            row(hour10, "plain"),
            row(wide + "extra", "wide")
        ])
        assertIdle(paddedGroups)
        XCTAssertFalse(paddedGroups.trimsDate)
        XCTAssertFalse(paddedGroups.appendedToExisting)
        XCTAssertEqual(paddedGroups.sectionKeys, [paddedKey, "2026-11-28T10", wide])
        XCTAssertNotEqual(paddedGroups.sectionKeys[0], "2026-11-28T10")
        XCTAssertNotEqual(paddedGroups.sectionKeys[0], padded)
        XCTAssertEqual(texts(paddedGroups, paddedKey), ["pad"])
        XCTAssertEqual(texts(paddedGroups, "2026-11-28T10"), ["plain"])
        XCTAssertEqual(texts(paddedGroups, wide), ["wide"])

        let shortDate = grouped([row("2026-07", "short"), row("2026-11-28T10", "exact")])
        assertIdle(shortDate)
        XCTAssertEqual(shortDate.sectionKeys, ["2026-07", "2026-11-28T10"])
        XCTAssertEqual(texts(shortDate, "2026-07"), ["short"])
        XCTAssertEqual(texts(shortDate, "2026-11-28T10"), ["exact"])

        let firstThenLast = grouped([
            row(hour10, "keep"),
            row(nil, "missing"),
            row(hour22, "later")
        ])
        assertIdle(firstThenLast)
        XCTAssertEqual(firstThenLast.sectionKeys, ["2026-11-28T10", "2026-11-28T22"])
        XCTAssertNotEqual(firstThenLast.sectionKeys, ["2026-11-28T22"])
        XCTAssertEqual(texts(firstThenLast, "2026-11-28T10"), ["keep"])
        XCTAssertEqual(texts(firstThenLast, "2026-11-28T22"), ["later"])
        XCTAssertFalse(firstThenLast.readsLastMessageDate)
        XCTAssertEqual(firstThenLast.skippedCount, 1)

        let headerSource = grouped([
            row(oldISO, "a"),
            row("2020-01-01T00:30:00.000Z", "b")
        ])
        assertIdle(headerSource)
        XCTAssertEqual(headerSource.sectionKeys, ["2020-01-01T00"])
        XCTAssertTrue(headerSource.appendedToExisting)
        XCTAssertEqual(texts(headerSource, "2020-01-01T00"), ["a", "b"])
        XCTAssertNotEqual(headerSource.sectionKeys[0], oldLabel)
        XCTAssertFalse(headerSource.usesHeaderTitle)
        let header = ChatViewController.chatSectionHeaderTitle(
            sectionKeys: headerSource.sectionKeys,
            section: 0,
            sortedChat: headerSource.sortedChat,
            relativeLabel: { date in
                return ChatViewController.chatHeaderRelativeLabel(fromISO: date)
            }
        )
        XCTAssertEqual(header.sectionKey, headerSource.sectionKeys[0])
        XCTAssertEqual(header.title, oldLabel)
        XCTAssertNotEqual(header.title, headerSource.sectionKeys[0])
        XCTAssertEqual(header.dateText, oldISO)
        XCTAssertNotEqual(header.dateText, "2020-01-01T00:30:00.000Z")
        XCTAssertFalse(header.readsLastComment)
        XCTAssertFalse(header.dismissesChat)
        XCTAssertEqual(headerSource.sectionKeys, ["2020-01-01T00"])

        let close = ChatViewController.chatCloseDismiss(
            tradeId: " bike ",
            draft: " hello ",
            httpOk: true,
            json: NSDictionary()
        )
        XCTAssertTrue(close.dismissesChat)
        XCTAssertTrue(close.reloadsTrades)
        XCTAssertFalse(close.posts)
        XCTAssertNotEqual(close.dismissesChat, headerSource.dismissesChat)
        XCTAssertNotEqual(close.reloadsTrades, headerSource.reloadsTrades)
        XCTAssertEqual(close.tradeId, " bike ")
        XCTAssertNotEqual(close.tradeId, "bike")

        XCTAssertFalse(ChatViewController.shouldAutoDismissForOrientation(.portrait))
        XCTAssertNil(HLSwappViewController.chatSegueBadgeHide(
            resolvedTrade: nil,
            storedPeerId: " bike "
        ).hidesCurrentChatBadge)
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: 1,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    func testChatCellChromeKeepsOwnAndOtherSides() {
        let productsReceivedTag = 90441
        XCTAssertTrue(ProductIdentityPolicy.identifiersMatch(nil, ""))
        XCTAssertFalse(TradeTurnPolicy.idsMatch(nil, ""))
        XCTAssertNotEqual(
            TradeTurnPolicy.idsMatch(nil, ""),
            ProductIdentityPolicy.identifiersMatch(nil, "")
        )

        func comment(_ message: Any?, _ userId: Any?) -> NSDictionary {
            let item = NSMutableDictionary()
            if let message = message {
                item.setValue(message, forKey: "message")
            }
            if let userId = userId {
                item.setValue(userId, forKey: "user_id")
            }
            return item
        }
        func chrome(
            _ comment: NSDictionary?,
            _ viewer: String?,
            _ nick: String?,
            _ you: String = "You"
        ) -> ChatCellChrome {
            return ChatViewController.chatCellChrome(
                comment: comment,
                viewerId: viewer,
                userNick: nick,
                youLabel: you
            )
        }
        func assertIdle(_ decision: ChatCellChrome) {
            XCTAssertFalse(decision.looksUpPeerNick)
            XCTAssertFalse(decision.trimsAuthor)
            XCTAssertFalse(decision.trimsMessage)
            XCTAssertFalse(decision.usesIdentifiersMatch)
            XCTAssertFalse(decision.buildsImageURL)
            XCTAssertFalse(decision.changesRowHeight)
            XCTAssertFalse(decision.groupsHours)
            XCTAssertFalse(decision.usesHeaderTitle)
            XCTAssertFalse(decision.dismissesChat)
            XCTAssertFalse(decision.posts)
            XCTAssertFalse(decision.reloadsTrades)
            XCTAssertFalse(decision.filtersDates)
            XCTAssertFalse(decision.replacesChat)
            XCTAssertFalse(decision.unwrapsJSON)
        }
        func assertGray(_ color: UIColor) {
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            var alpha: CGFloat = 0
            XCTAssertTrue(color.getRed(&red, green: &green, blue: &blue, alpha: &alpha))
            XCTAssertEqual(Double(red), 0.9, accuracy: 0.001)
            XCTAssertEqual(Double(green), 0.9, accuracy: 0.001)
            XCTAssertEqual(Double(blue), 0.9, accuracy: 0.001)
            XCTAssertEqual(Double(alpha), 1.0, accuracy: 0.001)
            XCTAssertNotEqual(color, HulaConstants.appMainColor)
            XCTAssertNotEqual(color, UIColor.white)
        }
        func assertOwn(
            _ decision: ChatCellChrome,
            name: String?,
            message: String,
            author: String
        ) {
            XCTAssertTrue(decision.appliesChrome)
            XCTAssertTrue(decision.isOwnMessage)
            if let name = name {
                XCTAssertEqual(decision.nameText, name as String?)
            } else {
                XCTAssertNil(decision.nameText)
            }
            XCTAssertEqual(decision.messageText, message)
            XCTAssertEqual(decision.authorId, author)
            XCTAssertEqual(decision.imageUserId, author)
            if let imageURL = CommonUtils.userImageURL(
                apiBase: HulaConstants.apiURL,
                userId: author
            ) {
                XCTAssertNotEqual(decision.imageUserId, imageURL)
            }
            XCTAssertEqual(decision.nameAlignment, NSTextAlignment.left)
            XCTAssertEqual(decision.messageAlignment, NSTextAlignment.left)
            XCTAssertEqual(decision.bubbleColor, HulaConstants.appMainColor)
            XCTAssertEqual(decision.messageColor, UIColor.white)
            XCTAssertTrue(decision.showsLeftImage)
            XCTAssertFalse(decision.showsRightImage)
            XCTAssertEqual(decision.holderOriginX, CGFloat(121))
            XCTAssertNotEqual(decision.holderOriginX, CGFloat(182))
            assertIdle(decision)
        }
        func assertOther(
            _ decision: ChatCellChrome,
            name: String,
            message: String,
            author: String
        ) {
            XCTAssertTrue(decision.appliesChrome)
            XCTAssertFalse(decision.isOwnMessage)
            XCTAssertEqual(decision.nameText, name as String?)
            XCTAssertEqual(decision.messageText, message)
            XCTAssertEqual(decision.authorId, author)
            XCTAssertEqual(decision.imageUserId, author)
            XCTAssertEqual(decision.nameAlignment, NSTextAlignment.right)
            XCTAssertEqual(decision.messageAlignment, NSTextAlignment.right)
            assertGray(decision.bubbleColor)
            XCTAssertEqual(decision.messageColor, UIColor.darkGray)
            XCTAssertNotEqual(decision.messageColor, UIColor.white)
            XCTAssertFalse(decision.showsLeftImage)
            XCTAssertTrue(decision.showsRightImage)
            XCTAssertEqual(decision.holderOriginX, CGFloat(182))
            XCTAssertNotEqual(decision.holderOriginX, CGFloat(121))
            assertIdle(decision)
        }

        let absent = chrome(nil, "", "Ada", "You")
        assertIdle(absent)
        XCTAssertFalse(absent.appliesChrome)
        XCTAssertFalse(absent.isOwnMessage)
        XCTAssertNil(absent.nameText)
        XCTAssertNotEqual(absent.nameText, "You" as String?)
        XCTAssertNotEqual(absent.nameText, "Ada" as String?)
        XCTAssertEqual(absent.messageText, "")
        XCTAssertEqual(absent.authorId, "")
        XCTAssertEqual(absent.imageUserId, "")
        XCTAssertFalse(absent.showsLeftImage)
        XCTAssertFalse(absent.showsRightImage)
        XCTAssertEqual(absent.holderOriginX, CGFloat(0))
        XCTAssertNotEqual(absent.holderOriginX, CGFloat(121))
        XCTAssertNotEqual(absent.holderOriginX, CGFloat(182))
        XCTAssertEqual(absent.bubbleColor, UIColor.clear)
        XCTAssertNotEqual(absent.bubbleColor, HulaConstants.appMainColor)
        XCTAssertEqual(absent.messageColor, UIColor.clear)
        XCTAssertNotEqual(absent.messageColor, UIColor.white)
        XCTAssertNotEqual(absent.messageColor, UIColor.darkGray)
        XCTAssertNotEqual(absent.isOwnMessage, ProductIdentityPolicy.identifiersMatch(nil, ""))

        let nilViewer = chrome(comment(" hello ", nil), nil, "Ada", "You")
        assertOther(nilViewer, name: "You", message: " hello ", author: "")
        XCTAssertNotEqual(nilViewer.nameText, "Ada" as String?)
        XCTAssertNotEqual(nilViewer.messageText, "hello")
        XCTAssertNotEqual(nilViewer.messageText, "")
        XCTAssertFalse(nilViewer.isOwnMessage)
        XCTAssertNotEqual(nilViewer.isOwnMessage, ProductIdentityPolicy.identifiersMatch(nil, ""))

        let emptyViewer = chrome(comment(nil, nil), "", "Ada")
        assertOwn(emptyViewer, name: "Ada", message: "", author: "")
        XCTAssertNotEqual(emptyViewer.nameText, "You" as String?)

        let spaced = chrome(comment(" ", " "), " ", " ")
        assertOwn(spaced, name: " ", message: " ", author: " ")
        XCTAssertNotEqual(spaced.nameText, "" as String?)
        XCTAssertNotEqual(spaced.messageText, "")
        XCTAssertNotEqual(spaced.authorId, "")
        XCTAssertNotEqual(spaced.imageUserId, "")
        let spacedOther = chrome(comment(" ", " "), "", "Ada")
        assertOther(spacedOther, name: "You", message: " ", author: " ")
        XCTAssertNotEqual(spacedOther.authorId, "")
        XCTAssertNotEqual(spacedOther.isOwnMessage, spaced.isOwnMessage)

        let bike = chrome(comment("hello", " bike "), " bike ", "Nick")
        assertOwn(bike, name: "Nick", message: "hello", author: " bike ")
        XCTAssertNotEqual(bike.authorId, "bike")
        XCTAssertNotEqual(bike.imageUserId, "bike")
        XCTAssertFalse(bike.imageUserId.contains("%"))
        let bikeOther = chrome(comment("hello", " bike "), "bike", "Nick")
        assertOther(bikeOther, name: "You", message: "hello", author: " bike ")
        XCTAssertNotEqual(bikeOther.authorId, "bike")
        if let bikeURL = CommonUtils.userImageURL(
            apiBase: HulaConstants.apiURL,
            userId: " bike "
        ) {
            XCTAssertNotEqual(bikeOther.imageUserId, bikeURL)
            XCTAssertNotEqual(bike.imageUserId, bikeURL)
        }

        let amp = chrome(comment("m", "a&b"), "a&b", "N")
        assertOwn(amp, name: "N", message: "m", author: "a&b")
        XCTAssertFalse(amp.imageUserId.contains("%26"))
        XCTAssertNotEqual(amp.imageUserId, "a%26b")
        XCTAssertNotEqual(amp.authorId, "ab")

        let lower = chrome(comment("m", "p1"), "P1", "N")
        assertOther(lower, name: "You", message: "m", author: "p1")
        let upper = chrome(comment("m", "P1"), "P1", "N")
        assertOwn(upper, name: "N", message: "m", author: "P1")
        XCTAssertNotEqual(lower.isOwnMessage, upper.isOwnMessage)
        XCTAssertNotEqual(lower.holderOriginX, upper.holderOriginX)

        let numberMessage = chrome(comment(NSNumber(value: 0), "me"), "me", "N")
        assertOwn(numberMessage, name: "N", message: "", author: "me")
        XCTAssertNotEqual(numberMessage.messageText, "0")
        let zeroString = chrome(comment("0", "0"), "0", "N")
        assertOwn(zeroString, name: "N", message: "0", author: "0")
        let zeroNumber = chrome(comment("m", NSNumber(value: 0)), "0", "N")
        assertOther(zeroNumber, name: "You", message: "m", author: "")
        XCTAssertNotEqual(zeroNumber.authorId, "0")
        XCTAssertNotEqual(zeroNumber.isOwnMessage, zeroString.isOwnMessage)
        let boolAuthor = chrome(comment("m", true), "true", "N")
        assertOther(boolAuthor, name: "You", message: "m", author: "")
        XCTAssertNotEqual(boolAuthor.authorId, "true")
        let falseAuthor = chrome(comment("m", false), "", "N")
        assertOwn(falseAuthor, name: "N", message: "m", author: "")
        let nulls = chrome(comment(NSNull(), NSNull()), "", nil)
        assertOwn(nulls, name: nil, message: "", author: "")
        XCTAssertNil(nulls.nameText)
        XCTAssertNotEqual(nulls.nameText, "" as String?)
        XCTAssertNotEqual(nulls.nameText, "You" as String?)
        let arrayMessage = chrome(comment(NSArray(object: "hi"), "me"), "me", "N")
        assertOwn(arrayMessage, name: "N", message: "", author: "me")
        XCTAssertNotEqual(arrayMessage.messageText, "hi")
        let dictMessage = chrome(comment(["message": "hi"] as NSDictionary, "me"), "me", "N")
        assertOwn(dictMessage, name: "N", message: "", author: "me")
        XCTAssertNotEqual(dictMessage.messageText, "hi")
        let newline = chrome(comment("\n", "me"), "me", "N")
        assertOwn(newline, name: "N", message: "\n", author: "me")
        XCTAssertNotEqual(newline.messageText, "")
        let tab = chrome(comment("\t", "\t"), "\t", "\t")
        assertOwn(tab, name: "\t", message: "\t", author: "\t")
        XCTAssertNotEqual(tab.authorId, "")

        let nilNick = chrome(comment("hi", "me"), "me", nil, "You")
        assertOwn(nilNick, name: nil, message: "hi", author: "me")
        XCTAssertNil(nilNick.nameText)
        XCTAssertNotEqual(nilNick.nameText, "You" as String?)
        XCTAssertNotEqual(nilNick.nameText, "" as String?)
        let spaceNick = chrome(comment("hi", "me"), "me", " ")
        assertOwn(spaceNick, name: " ", message: "hi", author: "me")
        XCTAssertNotEqual(spaceNick.nameText, "" as String?)
        XCTAssertNotEqual(spaceNick.nameText, "You" as String?)

        let peer = chrome(comment(" hi ", "peer"), "me", "Ada", "You")
        assertOther(peer, name: "You", message: " hi ", author: "peer")
        XCTAssertNotEqual(peer.nameText, "Ada" as String?)
        XCTAssertNotEqual(peer.nameText, "peer" as String?)
        XCTAssertNotEqual(peer.messageText, "hi")
        XCTAssertFalse(peer.looksUpPeerNick)
        let customYou = chrome(comment("x", "peer"), "me", "Ada", " Tú ")
        assertOther(customYou, name: " Tú ", message: "x", author: "peer")
        XCTAssertNotEqual(customYou.nameText, "Tú" as String?)
        XCTAssertNotEqual(customYou.nameText, "Ada" as String?)
        XCTAssertNotEqual(customYou.nameText, "You" as String?)

        let emptyDict = chrome(NSDictionary(), "me", "Ada")
        assertOther(emptyDict, name: "You", message: "", author: "")
        XCTAssertTrue(emptyDict.appliesChrome)
        XCTAssertNotEqual(emptyDict.appliesChrome, absent.appliesChrome)

        let long = String(repeating: Character("a"), count: 301)
        let longChrome = chrome(comment(long, "me"), "me", "Ada")
        assertOwn(longChrome, name: "Ada", message: long, author: "me")
        XCTAssertEqual(longChrome.messageText.characters.count, 301)
        XCTAssertFalse(longChrome.posts)

        let hour10 = "2026-11-28T10:02:00.000Z"
        let groupedMessage = NSMutableDictionary()
        groupedMessage.setValue(hour10, forKey: "date")
        groupedMessage.setValue("keep", forKey: "message")
        groupedMessage.setValue("me", forKey: "user_id")
        let grouped = ChatViewController.chatHourSections(chat: [groupedMessage])
        XCTAssertEqual(grouped.sectionKeys, ["2026-11-28T10"])
        XCTAssertFalse(grouped.usesHeaderTitle)
        let rowChrome = chrome(groupedMessage, "me", "Ada")
        assertOwn(rowChrome, name: "Ada", message: "keep", author: "me")
        XCTAssertFalse(rowChrome.groupsHours)
        XCTAssertFalse(rowChrome.usesHeaderTitle)
        XCTAssertFalse(rowChrome.changesRowHeight)
        XCTAssertEqual(grouped.sectionKeys, ["2026-11-28T10"])
        let header = ChatViewController.chatSectionHeaderTitle(
            sectionKeys: grouped.sectionKeys,
            section: 0,
            sortedChat: grouped.sortedChat,
            relativeLabel: { date in
                return ChatViewController.chatHeaderRelativeLabel(fromISO: date)
            }
        )
        XCTAssertEqual(header.sectionKey, "2026-11-28T10")
        XCTAssertNotEqual(rowChrome.nameText, header.title as String?)
        XCTAssertNotEqual(rowChrome.nameText, header.sectionKey as String?)
        XCTAssertEqual(rowChrome.nameText, "Ada" as String?)
        XCTAssertFalse(header.readsLastComment)
        XCTAssertFalse(rowChrome.dismissesChat)
        XCTAssertNotEqual(header.dismissesChat, true)

        let close = ChatViewController.chatCloseDismiss(
            tradeId: " bike ",
            draft: " hello ",
            httpOk: true,
            json: NSDictionary()
        )
        XCTAssertTrue(close.dismissesChat)
        XCTAssertTrue(close.reloadsTrades)
        XCTAssertFalse(close.posts)
        XCTAssertEqual(close.tradeId, " bike ")
        XCTAssertNotEqual(close.tradeId, "bike")
        XCTAssertNotEqual(close.dismissesChat, rowChrome.dismissesChat)
        XCTAssertNotEqual(close.reloadsTrades, rowChrome.reloadsTrades)

        XCTAssertFalse(ChatViewController.shouldAutoDismissForOrientation(.portrait))
        XCTAssertNil(HLSwappViewController.chatSegueBadgeHide(
            resolvedTrade: nil,
            storedPeerId: " bike "
        ).hidesCurrentChatBadge)
        XCTAssertFalse(TradeTurnPolicy.showsWaitingForReply(
            turnUserId: "peer",
            viewerId: "me",
            waitingTurnEnabled: false
        ))
        XCTAssertFalse(TradeTurnPolicy.shouldBlockOffer(
            turnUserId: "peer",
            viewerId: "me",
            buttonTag: 1,
            productsReceivedTag: productsReceivedTag,
            turnGateEnabled: false
        ))
    }

    private func nickJSON(_ raw: String) -> Any? {
        guard let data = raw.data(using: String.Encoding.utf8) else {
            return nil
        }
        return try? JSONSerialization.jsonObject(with: data, options: [])
    }

    private func tradeReadyFixture(
        ownerId: String,
        otherId: String,
        ownerReady: Bool,
        otherReady: Bool
    ) -> HulaTrade {
        let trade = HulaTrade()
        trade.owner_id = ownerId
        trade.other_id = otherId
        trade.owner_ready = ownerReady
        trade.other_ready = otherReady
        return trade
    }
}
