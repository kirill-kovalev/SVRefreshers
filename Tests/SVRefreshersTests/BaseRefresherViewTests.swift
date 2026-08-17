import XCTest
@testable import SVRefreshers

private final class DummyAnimator: RefreshAnimator {
    let view = UIView()
    var trigger: CGFloat = 60
    var execute: CGFloat = 60
    var endDelay: CGFloat = 0
    var hold: CGFloat = 60

    func refreshBegin(view: BaseRefresherView) {}
    func refreshWillEnd(view: BaseRefresherView) {}
    func refreshEnd(view: BaseRefresherView, finish: Bool) {}
    func refresh(view: BaseRefresherView, progressDidChange progress: CGFloat) {}
    func refreshWillTrigger(view: BaseRefresherView, will trigger: Bool) {}
}

private final class RecordingRefresherView: BaseRefresherView {
    var receivedOffsets: [CGPoint] = []
    var onScroll: ((UIScrollView) -> Void)?

    override func scrollViewDidScroll(to offset: CGPoint) {
        receivedOffsets.append(offset)
        if let scrollView = scrollView {
            onScroll?(scrollView)
        }
    }
}

final class BaseRefresherViewTests: XCTestCase {

    private var scrollView: UIScrollView!
    private var refresher: RecordingRefresherView!

    override func setUp() {
        super.setUp()
        scrollView = UIScrollView(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        scrollView.contentSize = CGSize(width: 320, height: 1000)
        refresher = RecordingRefresherView(animator: DummyAnimator())
        scrollView.addSubview(refresher)
    }

    func testSequentialOffsetChangesAreDelivered() {
        scrollView.contentOffset = CGPoint(x: 0, y: 10)
        scrollView.contentOffset = CGPoint(x: 0, y: 20)
        scrollView.contentOffset = CGPoint(x: 0, y: 30)

        XCTAssertEqual(refresher.receivedOffsets, [
            CGPoint(x: 0, y: 10),
            CGPoint(x: 0, y: 20),
            CGPoint(x: 0, y: 30)
        ])
    }

    func testEqualOffsetChangeIsIgnored() {
        scrollView.contentOffset = CGPoint(x: 0, y: 10)
        scrollView.contentOffset = CGPoint(x: 0, y: 10)

        XCTAssertEqual(refresher.receivedOffsets, [CGPoint(x: 0, y: 10)])
    }

    func testOffsetChangeFromInsideHandlerDoesNotRecurse() {
        refresher.onScroll = { scrollView in
            // имитация layoutIfNeeded, меняющего contentOffset изнутри обработчика
            if scrollView.contentOffset.y < 100 {
                scrollView.contentOffset.y += 1
            }
        }

        scrollView.contentOffset = CGPoint(x: 0, y: 10)

        XCTAssertEqual(refresher.receivedOffsets, [CGPoint(x: 0, y: 10)])
        XCTAssertEqual(scrollView.contentOffset.y, 11)
    }

    func testHandlerKeepsWorkingAfterNestedChange() {
        refresher.onScroll = { scrollView in
            if scrollView.contentOffset.y == 10 {
                scrollView.contentOffset.y = 15
            }
        }

        scrollView.contentOffset = CGPoint(x: 0, y: 10)
        scrollView.contentOffset = CGPoint(x: 0, y: 30)

        XCTAssertEqual(refresher.receivedOffsets, [
            CGPoint(x: 0, y: 10),
            CGPoint(x: 0, y: 30)
        ])
    }

    func testObservationRemovedOnRemoveFromSuperview() {
        refresher.removeFromSuperview()
        scrollView.contentOffset = CGPoint(x: 0, y: 10)

        XCTAssertTrue(refresher.receivedOffsets.isEmpty)
    }
}
