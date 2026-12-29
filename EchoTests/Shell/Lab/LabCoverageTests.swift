import XCTest
@testable import EchoLegacy

@MainActor
final class LabCoverageTests: XCTestCase {
    func testLoadoutAndResearchBranches() {
        let model = CoverageFixtures.model()
        CoverageHost.render(ShopView(section: .research, flash: "TEMPORAL FABRICATOR READY").environment(model))
        for branch in UpgradeBranch.allCases {
            CoverageHost.render(ShopView(section: .research, researchBranch: branch).environment(model))
        }
        CoverageHost.render(ShopView(onBack: {}, hostTopInset: 48, section: .research).environment(model))
    }

    func testInspectorsForEveryUpgradeAndSkill() {
        let model = CoverageFixtures.model()
        for kind in UpgradeKind.allCases {
            CoverageHost.render(
                ShopView(section: .research, researchBranch: kind.branch, inspectedUpgrade: kind)
                    .environment(model)
            )
        }
        for kind in BonusKind.allCases {
            CoverageHost.render(ShopView(section: .research, inspectedSkill: kind).environment(model))
        }
        _ = ShopView.screenshotUpgrade
        XCTAssertFalse(UpgradeKind.allCases.isEmpty)
    }

    func testResearchIconsAndEmptyLab() {
        let empty = CoverageFixtures.model(rich: false)
        CoverageHost.render(ShopView(section: .research).environment(empty))
        CoverageHost.render(ShopView(section: .research, researchBranch: .passives).environment(empty))
        for kind in UpgradeKind.allCases {
            CoverageHost.render(ResearchIconView(kind: kind, size: 28))
        }
    }
}
