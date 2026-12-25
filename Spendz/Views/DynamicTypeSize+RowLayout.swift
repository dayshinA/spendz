import SwiftUI

extension DynamicTypeSize {
    /// Side by side, or one below the other at the largest text sizes, where a row would be squeezed.
    var rowLayout: AnyLayout {
        isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))
    }
}
