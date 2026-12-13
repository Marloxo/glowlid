import Foundation

// "<TeamID>.glowlid", written into each Info.plist by the build from the signing team.
let group = Bundle.main.object(forInfoDictionaryKey: "GlowlidGroup") as! String
