//
//  HeaderRefresherView.swift
//  ScrollViewRefreshers
//
//  Created by Кирилл on 12.10.2021.
//

import UIKit

public class HeaderRefresherView: BaseRefresherView {

    private var pendingEnd = false

    override func scrollViewDidScroll(to offset: CGPoint) {
        guard let scrollView = scrollView else { return }

        if pendingEnd, !scrollView.isTracking {
            pendingEnd = false
            endAnimated()
        }

        let offsets = scrollView.adjustedContentInset.top + offset.y
        
        willTrigger = offsets < -animator.trigger - 5 && scrollView.isDragging
        
        if offsets < -animator.trigger, !isExecuting, !scrollView.isDragging {
            begin()
        }
        
        if !isExecuting {
            let percent = -offsets / animator.trigger
            animator.refresh(view: self, progressDidChange: percent)
        }
    }
    
    
    override func begin() {
        guard !isExecuting, !isHidden, let scrollView = scrollView else { return }
        super.begin()
        
        let height = animator.execute + insets.top + insets.bottom
        
        UIView.animate(withDuration: 0.25, animations: {
            scrollView.contentInset.top += height
            scrollView.layoutIfNeeded()
        }) { _ in
            DispatchQueue.main.async {
                self.handler?()
            }
        }
    }
    
    override func beginEnd() {
        guard isExecuting else { return }
        
        // using delay to set minimum execution time
        let delay = Int(self.animator.endDelay * 1000)
        if delay > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(delay), execute: {
                self.endAnimated()
            })
        } else {
            endAnimated()
        }
    }
    
    private func endAnimated() {
        guard let scrollView = scrollView, isExecuting else { return }

        guard !scrollView.isTracking else {
            pendingEnd = true
            return
        }

        animator.refreshWillEnd(view: self)
        scrollView.layoutIfNeeded()
        
        UIView.animate(withDuration: 0.25, animations: {
            self.end()
        }) { finished in
            self.animator.refreshEnd(view: self, finish: finished)
        }
    }
    
    override func end() {
        guard let scrollView = scrollView, isExecuting else { return }

        // Сбрасываем состояние до записи инсета/offset: синхронный KVO внутри
        // не должен зайти в end() повторно и вычесть инсет второй раз
        isExecuting = false
        pendingEnd = false

        let height = animator.execute + insets.top + insets.bottom
        // restOffset — точка покоя после снятия инсета; явная запись offset убивает
        // незавершённый bounce UIKit, чтобы он не конфликтовал с анимацией схлопывания
        let restOffset = -(scrollView.adjustedContentInset.top - height)
        let isOverscrolled = scrollView.contentOffset.y < restOffset

        scrollView.contentInset.top -= height
        if isOverscrolled, !scrollView.isTracking {
            scrollView.contentOffset.y = restOffset
        }
        scrollView.layoutIfNeeded()
    }
}
