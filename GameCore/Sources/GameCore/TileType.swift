/// The matchable kinds of pieces on the board.
///
/// Each case is a distinct match type: matching three or more of the *same*
/// case in a line clears them. The cat theme maps these to coloured paws plus
/// two food items (fishbone, can).
public enum TileType: String, CaseIterable, Sendable, Hashable, Codable {
    case orangePaw
    case brownPaw
    case grayPaw
    case whitePaw
    case fishbone
    case can
}
