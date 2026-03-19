import Foundation
import ArgumentParser

extension UUID: @retroactive ExpressibleByArgument {
    public init?(argument: String) {
        self.init(uuidString: argument)
    }
}

// Helper to print errors to stderr
func printError(_ message: String) {
    var standardError = FileHandle.standardError
    print(message, to: &standardError)
}

extension FileHandle: @retroactive TextOutputStream {
  public func write(_ string: String) {
    guard let data = string.data(using: .utf8) else { return }
    self.write(data)
  }
}

func handleAPIError(_ error: Error) {
    if let apiErr = error as? APIError {
        printError(apiErr.message)
    } else {
        printError("Error: \(error.localizedDescription)")
    }
}
