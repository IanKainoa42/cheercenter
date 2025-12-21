//
//  CollectionExtensions.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import Foundation

extension Collection {
    /// Safely access collection elements by index
    /// Returns nil if index is out of bounds
    subscript(safe index: Index) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

