//
//  Item.swift
//  Spendz
//
//  Created by Mateen Dayshin Andan on 21/12/2026.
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
