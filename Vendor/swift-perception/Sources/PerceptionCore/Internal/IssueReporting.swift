public import Foundation

/// Prints an access that isn't tracked, once for each call stack, with the app's own frames.
@usableFromInline
func reportIssue(_ message: String) {
  let frames = Thread.callStackSymbols.filter { $0.contains("StableBar") }.dropFirst(3).prefix(7)
    .map { $0.split(separator: " ").dropFirst(3).first.map(String.init) ?? "" }
  FileHandle.standardError.write(Data("UNTRACKED \(frames.joined(separator: " < "))\n".utf8))
}
