import Foundation

/// What opening the queue does to the list (P61).
enum QueueOpenAction: Equatable {
    /// The row goes to the top of the visible list, or as far as the list scrolls, and becomes the only selected row.
    case scrollToAndSelect(row: Int)
    /// The list keeps its scroll position and its selection.
    case doNothing
}

/// Queue panel decisions about the current item (P61). Pure: no AppKit or VLCKit types.
enum QueueOpenPolicy {

    /// The decision each time the queue goes from closed to open. `currentVisibleRow` is `nil` when search or the
    /// bookmark filter hides the current item.
    static func openAction(hasCurrentItem: Bool, currentVisibleRow: Int?) -> QueueOpenAction {
        guard hasCurrentItem, let currentVisibleRow else { return .doNothing }
        return .scrollToAndSelect(row: currentVisibleRow)
    }

    /// While the queue is open, a selection that is only the playing row moves with playback, so `N`, `M`, and Remove
    /// keep acting on the playing item. Every other selection stays where it is.
    static func selectionFollowsPlayback(selectedItemIDs: Set<String>,
                                         previousCurrentItemID: String?,
                                         currentItemID: String?) -> Bool {
        guard let previousCurrentItemID, let currentItemID,
              previousCurrentItemID != currentItemID else { return false }
        return selectedItemIDs == [previousCurrentItemID]
    }
}

/// The playback facts the window holds at the moment the queue opens.
struct QueueOpenPlaybackFacts: Equatable {

    enum Video: Equatable {
        /// The player does not carry the current item's video.
        case notLoaded
        /// Opening, buffering, playing, or paused.
        case active
        /// The player reports stopped. A video assigned during a pause, and not yet started, also reports this.
        case stopped
        /// Ended or failed.
        case finished
    }

    /// The queue has an item at the current position.
    var hasQueueItem: Bool
    /// The user pressed Stop, and no item has loaded or started again since.
    var isStoppedByUser: Bool
    /// An image or GIF is on screen: playing, paused, or held at the end of the queue.
    var showsImage: Bool
    var video: Video
    var isSessionPaused: Bool

    /// True when an item is loaded and playing, or loaded and paused.
    var hasCurrentItem: Bool {
        guard hasQueueItem, !isStoppedByUser else { return false }
        if showsImage { return true }
        switch video {
        case .active: return true
        case .stopped: return isSessionPaused
        case .notLoaded, .finished: return false
        }
    }
}
