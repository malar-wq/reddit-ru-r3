import UIKit

/// Coalesce translated rows and leave the Reddit data source untouched.
@MainActor
final class LayoutRefresh {
    static let shared = LayoutRefresh()
    private let waiting = NSHashTable<UIView>.weakObjects()
    private var scheduled = false
    private var refreshing = false
    func enqueue(_ view: UIView) {
        guard !refreshing else { return }
        view.invalidateIntrinsicContentSize()
        view.setNeedsDisplay()
        waiting.add(view)
        schedule()
    }
    private func schedule() {
        guard !scheduled else { return }
        scheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.075) { [weak self] in self?.refresh() }
    }
    private func refresh() {
        scheduled = false
        refreshing = true
        defer { refreshing = false }
        let pending = waiting.allObjects
        waiting.removeAllObjects()
        var lists = Set<UIScrollView>()
        for view in pending where view.window != nil {
            var parent: UIView? = view
            while let node = parent {
                if let list = node as? UIScrollView, list is UITableView || list is UICollectionView {
                    if list.isTracking || list.isDragging || list.isDecelerating {
                        waiting.add(view)
                    } else { lists.insert(list) }
                    break
                }
                node.invalidateIntrinsicContentSize()
                node.setNeedsUpdateConstraints()
                node.setNeedsLayout()
                parent = node.superview
            }
        }
        UIView.performWithoutAnimation {
            for list in lists {
                if let collection = list as? UICollectionView {
                    guard !collection.hasUncommittedUpdates else { continue }
                    collection.collectionViewLayout.invalidateLayout()
                } else if let table = list as? UITableView {
                    guard !table.hasUncommittedUpdates, table.rowHeight == UITableView.automaticDimension else { continue }
                    table.performBatchUpdates(nil, completion: nil)
                }
                list.setNeedsLayout()
            }
        }
        if !waiting.allObjects.isEmpty { schedule() }
    }
}
