public import Foundation

/// Prints an access that isn't tracked, once for each call stack, with the app's own frames.
@usableFromInline
func reportIssue(_ message: String) {
  let frames = Thread.callStackSymbols.filter { $0.contains("StableBar") }.dropFirst(1).prefix(9)
    .map { $0.split(separator: " ").dropFirst(3).first.map(String.init) ?? "" }
  FileHandle.standardError.write(Data("UNTRACKED \(message.split(separator: "'").dropFirst().first ?? "") < \(frames.joined(separator: " < "))\n".utf8))
}
