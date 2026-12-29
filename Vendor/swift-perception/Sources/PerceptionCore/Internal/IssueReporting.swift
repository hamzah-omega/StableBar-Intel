public import Foundation

/// Prints an access that isn't tracked, once for each call stack, with the app's own frames.
@usableFromInline
func reportIssue(_ message: String) {
  let frames = Thread.callStackSymbols.filter { $0.contains("StableBar") }.prefix(8)
  let line = message.split(separator: "\n").first ?? ""
  FileHandle.standardError.write(Data("UNTRACKED \(line)\n\(frames.joined(separator: "\n"))\n".utf8))
}
