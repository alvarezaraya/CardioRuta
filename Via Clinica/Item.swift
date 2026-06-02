//
//  Item.swift
//  Via Clinica
//
//  Created by Felipe Álvarez on 01-06-26.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
