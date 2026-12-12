import Foundation
import SwiftData

@Model
final class Bike {
    var id: UUID
    var name: String
    var categoryRaw: String
    var frameSize: String
    var crankLengthMM: Double
    var wheelPresetRaw: String
    var saddleHeightMM: Double
    var saddleSetbackMM: Double
    var stemLengthMM: Double
    var handlebarDropMM: Double
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String = "主力公路车",
        category: BikeCategory = .road,
        frameSize: String = "S / 49",
        crankLengthMM: Double = 165,
        wheelPreset: WheelCalibrationPreset = .road700c,
        saddleHeightMM: Double = 640,
        saddleSetbackMM: Double = 45,
        stemLengthMM: Double = 90,
        handlebarDropMM: Double = 40
    ) {
        self.id = id
        self.name = name
        self.categoryRaw = category.rawValue
        self.frameSize = frameSize
        self.crankLengthMM = crankLengthMM
        self.wheelPresetRaw = wheelPreset.rawValue
        self.saddleHeightMM = saddleHeightMM
        self.saddleSetbackMM = saddleSetbackMM
        self.stemLengthMM = stemLengthMM
        self.handlebarDropMM = handlebarDropMM
        self.createdAt = Date()
    }

    var category: BikeCategory {
        get { BikeCategory(rawValue: categoryRaw) ?? .road }
        set { categoryRaw = newValue.rawValue }
    }

    var wheelPreset: WheelCalibrationPreset {
        get { WheelCalibrationPreset(rawValue: wheelPresetRaw) ?? .road700c }
        set { wheelPresetRaw = newValue.rawValue }
    }
}
