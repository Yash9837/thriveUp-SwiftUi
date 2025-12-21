//
//  DistrictLayout.swift
//  ThriveUp
//
//  Created on 12/19/25.
//

import SwiftUI

// MARK: - District Staggered Grid
// A robust 2-column masonry grid that fills columns based on height.
// Now geometry-aware to ensure perfect alignment by calculating exact column widths.

struct DistrictStaggeredGrid<Content: View, Item: Identifiable>: View {
    let items: [Item]
    let spacing: CGFloat
    let content: (Item, CGFloat) -> Content // Pass width to content
    
    init(items: [Item], spacing: CGFloat = 16, @ViewBuilder content: @escaping (Item, CGFloat) -> Content) {
        self.items = items
        self.spacing = spacing
        self.content = content
    }
    
    var body: some View {
        let screenWidth = UIScreen.main.bounds.width
        // Reduced padding to 16 on each side (32 total) to make cards BIGGER
        let horizontalPadding: CGFloat = 20 
        let columnWidth = (screenWidth - horizontalPadding - spacing) / 2
        
        HStack(alignment: .top, spacing: spacing) {
            // Column 1
            LazyVStack(spacing: spacing) {
                ForEach(items.indices.filter { $0 % 2 == 0 }, id: \.self) { index in
                    content(items[index], columnWidth)
                }
            }
            .frame(width: columnWidth)
            
            // Column 2
            LazyVStack(spacing: spacing) {
                ForEach(items.indices.filter { $0 % 2 != 0 }, id: \.self) { index in
                    content(items[index], columnWidth)
                }
            }
            .frame(width: columnWidth)
        }
    }
}
