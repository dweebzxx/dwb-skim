import Foundation
import XCTest

final class QueueOpenPolicyTests: XCTestCase {

    // A video that is loaded and playing.
    private func facts(hasQueueItem: Bool = true,
                       isStoppedByUser: Bool = false,
                       showsImage: Bool = false,
                       video: QueueOpenPlaybackFacts.Video = .active,
                       isSessionPaused: Bool = false) -> QueueOpenPlaybackFacts {
        QueueOpenPlaybackFacts(hasQueueItem: hasQueueItem,
                               isStoppedByUser: isStoppedByUser,
                               showsImage: showsImage,
                               video: video,
                               isSessionPaused: isSessionPaused)
    }

    private func openAction(_ facts: QueueOpenPlaybackFacts, row: Int?) -> QueueOpenAction {
        QueueOpenPolicy.openAction(hasCurrentItem: facts.hasCurrentItem, currentVisibleRow: row)
    }

    // MARK: - Open rule

    func testPlayingCurrentItemScrollsToAndSelectsItsRow() {
        XCTAssertEqual(openAction(facts(), row: 7), .scrollToAndSelect(row: 7))
    }

    func testPausedCurrentItemScrollsToAndSelectsItsRow() {
        XCTAssertEqual(openAction(facts(isSessionPaused: true), row: 7), .scrollToAndSelect(row: 7))
    }

    func testNoCurrentItemDoesNothing() {
        XCTAssertEqual(openAction(facts(hasQueueItem: false, video: .notLoaded), row: 7), .doNothing)
    }

    func testCurrentItemHiddenBySearchOrBookmarkFilterDoesNothing() {
        let names = ["alpha.mp4", "beta.mp4", "gamma.mp4"]
        func visibleRow(of current: Int, query: String, bookmarkFilter: Bool) -> Int? {
            QueueDisplayProjection.filteredPairs(from: names,
                                                 displayName: { $0 },
                                                 urlPath: { "/" + $0 },
                                                 query: query,
                                                 bookmarkedPaths: ["/alpha.mp4"],
                                                 bookmarkFilterEnabled: bookmarkFilter)
                .firstIndex { $0.0 == current }
        }
        let searched = visibleRow(of: 1, query: "gamma", bookmarkFilter: false)
        let filtered = visibleRow(of: 1, query: "", bookmarkFilter: true)

        XCTAssertNil(searched)
        XCTAssertNil(filtered)
        XCTAssertEqual(openAction(facts(), row: searched), .doNothing)
        XCTAssertEqual(openAction(facts(), row: filtered), .doNothing)
    }

    func testCurrentItemAsFirstRowScrollsToRowZero() {
        XCTAssertEqual(openAction(facts(), row: 0), .scrollToAndSelect(row: 0))
    }

    // MARK: - Current item

    func testPausedVideoStillReportedActiveIsCurrent() {
        XCTAssertTrue(facts(video: .active, isSessionPaused: true).hasCurrentItem)
    }

    func testVideoAssignedDuringPauseAndNotStartedIsCurrent() {
        XCTAssertTrue(facts(video: .stopped, isSessionPaused: true).hasCurrentItem)
    }

    func testImageOnScreenIsCurrentWhilePlayingOrPaused() {
        XCTAssertTrue(facts(showsImage: true, video: .notLoaded).hasCurrentItem)
        XCTAssertTrue(facts(showsImage: true, video: .notLoaded, isSessionPaused: true).hasCurrentItem)
    }

    func testUserStopLeavesNoCurrentItemWhileThePlayerStillReportsActive() {
        XCTAssertFalse(facts(isStoppedByUser: true, video: .active).hasCurrentItem)
        XCTAssertFalse(facts(isStoppedByUser: true, video: .active, isSessionPaused: true).hasCurrentItem)
    }

    func testUserStopDuringPauseLeavesNoCurrentItem() {
        XCTAssertFalse(facts(isStoppedByUser: true, video: .stopped, isSessionPaused: true).hasCurrentItem)
    }

    func testUserStopOfAnImageLeavesNoCurrentItem() {
        XCTAssertFalse(facts(isStoppedByUser: true, video: .notLoaded).hasCurrentItem)
    }

    func testStoppedEndedFailedOrUnloadedVideoIsNotCurrent() {
        XCTAssertFalse(facts(video: .stopped).hasCurrentItem)
        XCTAssertFalse(facts(video: .finished).hasCurrentItem)
        XCTAssertFalse(facts(video: .finished, isSessionPaused: true).hasCurrentItem)
        XCTAssertFalse(facts(video: .notLoaded).hasCurrentItem)
        XCTAssertFalse(facts(video: .notLoaded, isSessionPaused: true).hasCurrentItem)
    }

    func testEmptyQueueHasNoCurrentItem() {
        XCTAssertFalse(facts(hasQueueItem: false, showsImage: true).hasCurrentItem)
        XCTAssertFalse(facts(hasQueueItem: false).hasCurrentItem)
    }

    // MARK: - Selection follows playback

    private func follows(_ selected: Set<String>, from previous: String?, to current: String?) -> Bool {
        QueueOpenPolicy.selectionFollowsPlayback(selectedItemIDs: selected,
                                                 previousCurrentItemID: previous,
                                                 currentItemID: current)
    }

    func testSelectionOfOnlyThePlayingRowFollowsTheNewItem() {
        XCTAssertTrue(follows(["a"], from: "a", to: "b"))
    }

    func testOtherSelectionsStay() {
        XCTAssertFalse(follows(["c"], from: "a", to: "b"))
        XCTAssertFalse(follows(["a", "c"], from: "a", to: "b"))
        XCTAssertFalse(follows([], from: "a", to: "b"))
    }

    func testSelectionDoesNotMoveWithoutAChangeOfCurrentItem() {
        XCTAssertFalse(follows(["a"], from: "a", to: "a"))
        XCTAssertFalse(follows(["a"], from: nil, to: "b"))
        XCTAssertFalse(follows(["a"], from: "a", to: nil))
    }
}
