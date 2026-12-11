import Foundation
import ImageIO
import Testing

/// Guards the App Store submission files that live beside the Xcode app target.
private let appTargetDirectory = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent() // ToonEdgeAppCoreTests
    .deletingLastPathComponent() // Tests
    .deletingLastPathComponent() // app
    .appendingPathComponent("ToonEdge")

private func loadPlist(_ url: URL) throws -> [String: Any] {
    let data = try Data(contentsOf: url)
    return try #require(
        PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
    )
}

@Test func privacyManifestDeclaresNoTrackingAndNoCollectedData() throws {
    let manifest = try loadPlist(appTargetDirectory.appendingPathComponent("PrivacyInfo.xcprivacy"))

    #expect(manifest["NSPrivacyTracking"] as? Bool == false)
    #expect((manifest["NSPrivacyTrackingDomains"] as? [String])?.isEmpty == true)
    #expect((manifest["NSPrivacyCollectedDataTypes"] as? [Any])?.isEmpty == true)
}

@Test func privacyManifestGivesApprovedReasonsForRequiredReasonAPIsTheAppUses() throws {
    let manifest = try loadPlist(appTargetDirectory.appendingPathComponent("PrivacyInfo.xcprivacy"))
    let entries = try #require(manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
    var reasonsByCategory: [String: [String]] = [:]
    for entry in entries {
        let category = try #require(entry["NSPrivacyAccessedAPIType"] as? String)
        reasonsByCategory[category] = entry["NSPrivacyAccessedAPITypeReasons"] as? [String]
    }

    // UserDefaults stores settings, preferences and history for this app only.
    #expect(reasonsByCategory["NSPrivacyAccessedAPICategoryUserDefaults"] == ["CA92.1"])
    // systemUptime measures elapsed time for Browser hydration recovery and diagnostics.
    #expect(reasonsByCategory["NSPrivacyAccessedAPICategorySystemBootTime"] == ["35F9.1"])
}

@Test func appIconIsSingleOpaque1024PixelSourceImage() throws {
    let iconSet = appTargetDirectory.appendingPathComponent("Assets.xcassets/AppIcon.appiconset")
    let contents = try loadPlistFromJSON(iconSet.appendingPathComponent("Contents.json"))
    let images = try #require(contents["images"] as? [[String: Any]])
    let universal = try #require(images.first { ($0["appearances"] as? [Any]) == nil })

    #expect(universal["idiom"] as? String == "universal")
    #expect(universal["platform"] as? String == "ios")
    #expect(universal["size"] as? String == "1024x1024")
    let filename = try #require(universal["filename"] as? String)
    let source = try #require(CGImageSourceCreateWithURL(iconSet.appendingPathComponent(filename) as CFURL, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    #expect(image.width == 1024 && image.height == 1024)
    // App Store Connect rejects an icon with an alpha channel.
    #expect([.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo))
}

private func loadPlistFromJSON(_ url: URL) throws -> [String: Any] {
    let data = try Data(contentsOf: url)
    return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
}
