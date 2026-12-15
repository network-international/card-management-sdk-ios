//
//  UIView+Constraints.swift
//  NICardManagementSDK
//
//  Created by Gabriel Cernestean on 25.10.2022.
//

import NICardManagementSDKCore
import UIKit

extension UIView {
    
    func alignConstraintsToView(view: UIView) {
        self.translatesAutoresizingMaskIntoConstraints = false
        let margins = view.layoutMarginsGuide
        self.leadingAnchor.constraint(equalTo: margins.leadingAnchor, constant: 0).isActive = true
        self.trailingAnchor.constraint(equalTo: margins.trailingAnchor, constant: 0).isActive = true
        self.topAnchor.constraint(equalTo: margins.topAnchor, constant: 0).isActive = true
        self.bottomAnchor.constraint(equalTo: margins.bottomAnchor, constant: 0).isActive = true
    }
}

extension UIView {
    
    @discardableResult
    func fromNib<T : UIView>() -> T {
        let name = String(describing: type(of: self))
        guard let contentView = Bundle.sdkResources.loadNibNamed(name, owner: self, options: nil)?.first as? T else {
            preconditionFailure("SDK nib '\(name)' does not contain a \(T.self)")
        }
        self.addSubview(contentView)
        contentView.translatesAutoresizingMaskIntoConstraints = false
        contentView.layoutSetup()
        return contentView
    }
    
    private func layoutSetup() {
        superview?.leadingAnchor.constraint(equalTo: self.leadingAnchor).isActive = true
        superview?.topAnchor.constraint(equalTo: self.topAnchor).isActive = true
        superview?.trailingAnchor.constraint(equalTo: self.trailingAnchor).isActive = true
        superview?.bottomAnchor.constraint(equalTo: self.bottomAnchor).isActive = true
    }
    
}
