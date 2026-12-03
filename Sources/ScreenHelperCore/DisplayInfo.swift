import Foundation

/// One online display, as reported by the platform layer.
public struct DisplayInfo: Equatable {
    public var id: UInt32
    /// Identity letter; assigned by `DisplayOrdering.prepare`.
    public var letter: Character
    /// `NSScreen.localizedName`, or "Built-in Display" / "Display" for mirror members.
    public var baseName: String
    public var widthPoints: Int
    public var heightPoints: Int
    public var pixelWidth: Int
    public var pixelHeight: Int
    public var originX: Int
    public var originY: Int
    public var isMain: Bool
    public var isBuiltin: Bool
    /// Display ID of the mirror master when this display is mirroring another one.
    public var mirrorOf: UInt32?
    /// `vendor-model-serial`, de-duplicated by `DisplayOrdering.prepare`.
    public var persistentKey: String

    public init(
        id: UInt32,
        letter: Character = "?",
        baseName: String,
        widthPoints: Int,
        heightPoints: Int,
        pixelWidth: Int? = nil,
        pixelHeight: Int? = nil,
        originX: Int = 0,
        originY: Int = 0,
        isMain: Bool = false,
        isBuiltin: Bool = false,
        mirrorOf: UInt32? = nil,
        persistentKey: String
    ) {
        self.id = id
        self.letter = letter
        self.baseName = baseName
        self.widthPoints = widthPoints
        self.heightPoints = heightPoints
        self.pixelWidth = pixelWidth ?? widthPoints
        self.pixelHeight = pixelHeight ?? heightPoints
        self.originX = originX
        self.originY = originY
        self.isMain = isMain
        self.isBuiltin = isBuiltin
        self.mirrorOf = mirrorOf
        self.persistentKey = persistentKey
    }

    /// Name with the pixel size, e.g. `Display 1920×1080`.
    public var name: String {
        "\(baseName) \(pixelWidth)×\(pixelHeight)"
    }
}
