import XCTest
@testable import BlockerCore

final class PrefixRulesTests: XCTestCase {
    func testNormalizeStripsSpacesAndDashes() {
        XCTAssertEqual(PrefixRules.normalizedPrefix(" 98765 4-"), "987654")
    }

    func testValidPrefix() { XCTAssertNil(PrefixRules.validate("987654", existing: [])) }
    func testRejectsLetters() { XCTAssertEqual(PrefixRules.validate("98a654", existing: []), .notDigits) }
    func testRejectsCountryCode() {
        XCTAssertEqual(PrefixRules.validate(PrefixRules.normalizedPrefix("+91 98765 4"), existing: []), .includesCountryCode)
    }
    func testRejectsLeadingZero() { XCTAssertEqual(PrefixRules.validate("0987654", existing: []), .leadingZero) }
    func testRejectsEmpty() { XCTAssertEqual(PrefixRules.validate("", existing: []), .tooShort) }
    func testTooShort() { XCTAssertEqual(PrefixRules.validate("987", existing: []), .tooShort) }
    func testTooLong() { XCTAssertEqual(PrefixRules.validate("9876543210", existing: []), .tooLong) }
    func testDuplicate() { XCTAssertEqual(PrefixRules.validate("987654", existing: ["987654"]), .duplicate) }

    func testCountryCode() {
        XCTAssertEqual(PrefixRules.normalizedCountryCode("+91"), "91")
        XCTAssertEqual(PrefixRules.normalizedCountryCode(" 44 "), "44")
        XCTAssertNil(PrefixRules.normalizedCountryCode(""))
        XCTAssertNil(PrefixRules.normalizedCountryCode("0"))
        XCTAssertNil(PrefixRules.normalizedCountryCode("1234"))
        XCTAssertNil(PrefixRules.normalizedCountryCode("9a"))
    }

    func testSixDigitPrefixRange() {
        let r = PrefixRules.ranges(countryCode: "91", prefixes: ["987654"])
        XCTAssertEqual(r, [919876540000...919876549999])
        XCTAssertEqual(PrefixRules.count(r), 10_000)
    }

    func testOverlapMerged() {
        XCTAssertEqual(PrefixRules.ranges(countryCode: "91", prefixes: ["987654", "9876"]),
                       [919876000000...919876999999])
    }

    func testAdjacentMerged() {
        XCTAssertEqual(PrefixRules.ranges(countryCode: "91", prefixes: ["987655", "987654"]),
                       [919876540000...919876559999])
    }

    func testSortedOutput() {
        XCTAssertEqual(PrefixRules.ranges(countryCode: "1", prefixes: ["555123", "200300"]).map(\.lowerBound),
                       [12003000000, 15551230000])
    }

    func testInvalidEntriesSkipped() {
        XCTAssertEqual(PrefixRules.ranges(countryCode: "91", prefixes: ["abc", "12", "987654"]).count, 1)
    }

    func testInvalidCountryCodeGivesNoRanges() {
        XCTAssertEqual(PrefixRules.ranges(countryCode: "", prefixes: ["987654"]), [])
    }

    func testEmpty() { XCTAssertEqual(PrefixRules.ranges(countryCode: "91", prefixes: []), []) }

    func testErrorMessages() {
        XCTAssertEqual(PrefixError.notDigits.message, "Digits only")
        XCTAssertEqual(PrefixError.tooShort.message, "Use at least 4 digits")
        XCTAssertEqual(PrefixError.tooLong.message, "Use at most 9 digits")
        XCTAssertEqual(PrefixError.duplicate.message, "Already in the list")
        XCTAssertEqual(PrefixError.leadingZero.message, "Leave out the leading 0")
        XCTAssertEqual(PrefixError.includesCountryCode.message, "Leave out the country code — type only the digits after it")
    }
}
