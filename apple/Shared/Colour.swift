import SwiftUI

extension Color {
    /// An sRGB colour from app.json's [r, g, b], each 0 to 1.
    nonisolated init(rgb: [Double]) { self.init(.sRGB, red: rgb[0], green: rgb[1], blue: rgb[2]) }
}
