import UIKit

/// Coalesce translated rows and leave the Reddit data source untouched.
@MainActor
final class LayoutRefresh {
    static let shared = LayoutRefresh()
    private let waiting = NSHashTable<UIView>.weakObjects()
    private var scheduled = false
    private var refreshing = false
    private let detached = NSHashTable<UIView>.weakObjects()

    // A text callback can precede insertion of the cell into its list.
    private func retryAfterInsertion(_ view: UIView) {
        guard !detached.contains(view) else { return }
        detached.add(view)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self, weak view] in
            guard let self, let view else { return }
            self.detached.remove(view)
            if view.window != nil { self.enqueue(view) }
        }
    }

    private func resize(_ cell: UIView, in list: UIScrollView) {
        // Avoid changing the user's expanded/collapsed thread state.
        if let grid = list as? UICollectionView, let item = cell as? UICollectionViewCell {
            if grid.selfSizingInvalidation == .disabled { grid.selfSizingInvalidation = .enabled }
            item.contentView.invalidateIntrinsicContentSize()
            item.contentView.setNeedsLayout()
        }
        if let table = list as? UITableView, let row = cell as? UITableViewCell {
            if table.selfSizingInvalidation == .disabled { table.selfSizingInvalidation = .enabled }
            row.contentView.invalidateIntrinsicContentSize()
            row.contentView.setNeedsLayout()
        }
        cell.invalidateIntrinsicContentSize()
        cell.setNeedsLayout()
    }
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
        for view in pending {
            guard view.window != nil else { retryAfterInsertion(view); continue }
            var cell: UIView?
            var parent: UIView? = view
            while let node = parent {
                if let list = node as? UIScrollView, list is UITableView || list is UICollectionView {
                    if list.isTracking || list.isDragging || list.isDecelerating {
                        waiting.add(view)
                    } else {
                        if let cell { resize(cell, in: list) }
                        lists.insert(list)
                    }
                    break
                }
                if node is UICollectionViewCell || node is UITableViewCell { cell = node }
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
                    guard !table.hasUncommittedUpdates else { continue }
                    table.performBatchUpdates(nil, completion: nil)
                }
                list.setNeedsLayout()
            }
        }
        if !waiting.allObjects.isEmpty { schedule() }
    }
}
