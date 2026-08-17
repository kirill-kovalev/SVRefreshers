//
//  BaseRefresherView.swift
//  ScrollViewRefreshers
//
//  Created by Кирилл on 12.10.2021.
//

import UIKit

public class BaseRefresherView: UIView {
    
    var isExecuting = false
    
    let handler: RefreshHandler?
    var animator: RefreshAnimator
    
    var scrollView: UIScrollView? { superview as? UIScrollView }
    
    required init?(coder: NSCoder) { return nil }
    public init(animator: RefreshAnimator, handler: RefreshHandler? = nil) {
        self.handler = handler
        self.animator = animator
        super.init(frame: .zero)
        
        addSubview(animator.view)
    }
    
    public var insets: UIEdgeInsets = .zero {
        didSet {
            invalidateIntrinsicContentSize()
            scrollView?.layoutIfNeeded() // layouting uiscrollView to update Header and footer sizes
        }
    }
    
    public override var isHidden: Bool {
        willSet {
            if newValue {
                end()
            }
        }
        didSet {
            invalidateIntrinsicContentSize()
            scrollView?.layoutIfNeeded() // layouting uiscrollView to update Header and footer sizes
        }
    }
    
    var willTrigger: Bool = false {
        didSet {
            guard oldValue != willTrigger else { return }
            animator.refreshWillTrigger(view: self, will: willTrigger)
        }
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        animator.view.frame = self.bounds.inset(by: insets)
    }
    
    public override var intrinsicContentSize: CGSize {
        if isHidden { return .zero }
        
        let preferredHeight = isExecuting ? animator.execute : animator.hold
        
        let height = preferredHeight + insets.top + insets.bottom
        
        return .init(width: .greatestFiniteMagnitude, height: height)
    }
    
    private var observation: NSKeyValueObservation!

    // scrollViewDidScroll triggers layout which may change contentOffset again;
    // without this guard the KVO handler recurses until stack overflow (iOS 26)
    private var isHandlingScroll = false

    public override func didMoveToSuperview() {
        super.didMoveToSuperview()
        observation = scrollView?.observe(\.contentOffset,
                                          options: [.old, .new],
                                          changeHandler: { [weak self] view, changes in
                                            guard let self = self, !self.isHandlingScroll else { return }
                                            if let newValue = changes.newValue, newValue != changes.oldValue {
                                                self.isHandlingScroll = true
                                                self.scrollViewDidScroll(to: newValue)
                                                self.isHandlingScroll = false
                                            }
                                          })
        layoutIfNeeded()
    }
    
    public override func didMoveToWindow() {
        super.didMoveToWindow()
        layoutIfNeeded()
    }
    
    public override func willMove(toSuperview newSuperview: UIView?) {
        super.willMove(toSuperview: newSuperview)
        observation = nil
    }
    
    
    func begin() {
        // Checking if refresher is already executing
        // Checking if refresher is hidden to prevent actions when not displayed 
        guard !isExecuting, !isHidden, let scrollView = scrollView else { return }
        animator.refreshBegin(view: self)
        isExecuting = true
        
        scrollView.layoutIfNeeded()
    }
    
    func beginEnd() {
        // Checking if refresher is already stopped ( not executing )
        guard isExecuting else { return }
        animator.refreshWillEnd(view: self)
        
        end()
    }
    
    func end() {
        self.animator.refreshEnd(view: self, finish: true)
        self.isExecuting = false
    }
    
    func scrollViewDidScroll(to offset: CGPoint) { }
}
