//
//  NibLoadable.swift
//  NICardManagementSDK
//
//  Created by Paula Radu on 25.11.2022.
//

import NICardManagementSDKCore
import UIKit

protocol NibLoadable: AnyObject {
    static func instantiateFromNib<T: UIView>() -> T
}

extension NibLoadable where Self: UIView {
    
    static func instantiateFromNib<T: UIView>() -> T {
        let name = String(describing: self)
        guard let view = Bundle.sdkResources.loadNibNamed(name, owner: nil, options: nil)?.first as? T else {
            preconditionFailure("SDK nib '\(name)' does not contain a \(T.self)")
        }
        return view
    }
    
}
