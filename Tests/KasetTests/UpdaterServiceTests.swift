import Foundation
import Testing
@testable import Kaset

@Suite("UpdaterService")
struct UpdaterServiceTests {
    @Test("SemanticVersion compares major, minor, patch, and pro suffixes")
    func semanticVersionComparison() {
        #expect(AppRelease.SemanticVersion("v1.0.0-pro.2") > AppRelease.SemanticVersion("1.0.0-pro.1"))
        #expect(AppRelease.SemanticVersion("v1.0.1") > AppRelease.SemanticVersion("1.0.0-pro.2"))
        #expect(AppRelease.SemanticVersion("1.0.0-pro.1") > AppRelease.SemanticVersion("0.16.1"))
        #expect(AppRelease.SemanticVersion("1.0.0") > AppRelease.SemanticVersion("1.0.0-pro.1"))
        #expect(AppRelease.SemanticVersion("v1.0.0-pro.1") == AppRelease.SemanticVersion("1.0.0-pro.1"))
    }

    @Test("parseReleases filters drafts, sorts descending, and picks preferred DMG asset")
    func parseReleasesFromGitHubJSON() throws {
        let json = """
        [
          {
            "tag_name": "v1.0.0-pro.1",
            "name": "Kaset Pro v1.0.0-pro.1",
            "body": "## What's New\\n- Offline downloads",
            "draft": false,
            "published_at": "2026-12-20T10:00:00Z",
            "html_url": "https://github.com/openthot/kaset-pro/releases/tag/v1.0.0-pro.1",
            "assets": [
              {
                "name": "kaset-v1.0.0-pro.1.dmg",
                "size": 1000,
                "browser_download_url": "https://github.com/openthot/kaset-pro/releases/download/v1.0.0-pro.1/kaset-v1.0.0-pro.1.dmg"
              },
              {
                "name": "Kaset-Pro-v1.0.0-pro.1.dmg",
                "size": 2000,
                "browser_download_url": "https://github.com/openthot/kaset-pro/releases/download/v1.0.0-pro.1/Kaset-Pro-v1.0.0-pro.1.dmg"
              }
            ]
          },
          {
            "tag_name": "v1.0.0-pro.3",
            "name": "Draft Release",
            "body": "WIP",
            "draft": true,
            "published_at": "2026-12-27T10:00:00Z",
            "html_url": "https://github.com/openthot/kaset-pro/releases/tag/v1.0.0-pro.3",
            "assets": []
          },
          {
            "tag_name": "v1.0.0-pro.2",
            "name": "Kaset Pro v1.0.0-pro.2",
            "body": "## Changelog\\n- Auto updates",
            "draft": false,
            "published_at": "2026-12-27T09:00:00Z",
            "html_url": "https://github.com/openthot/kaset-pro/releases/tag/v1.0.0-pro.2",
            "assets": []
          }
        ]
        """
        let releases = try UpdaterService.parseReleases(from: Data(json.utf8))
        #expect(releases.count == 2)
        #expect(releases[0].tagName == "v1.0.0-pro.2")
        #expect(releases[1].tagName == "v1.0.0-pro.1")
        #expect(releases[1].dmgFileName == "Kaset-Pro-v1.0.0-pro.1.dmg")
        #expect(releases[1].dmgSize == 2000)
    }
}
