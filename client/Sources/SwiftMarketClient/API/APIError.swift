import Foundation

enum APIError: Error {
    case notFound(String)
    case conflict(String)
    case validationFailed(String)
    case serverError(String)
    case connectionFailed
    case decodingError(Error)
    case unknown
    
    var message: String {
        switch self {
        case .notFound(let reason): return "Error: \(reason)"
        case .conflict(let reason): return "Error: \(reason)"
        case .validationFailed(let reason): return "Error: Validation failed.\n\(reason)"
        case .serverError(let reason): return "Error: Server error - \(reason)"
        case .connectionFailed: return "Error: Could not connect to server at http://localhost:8080.\nMake sure the server is running: swift run in swiftmarket-server/"
        case .decodingError(let error): return "Error: Failed to decode response. \(error.localizedDescription)"
        case .unknown: return "Error: An unknown error occurred."
        }
    }
}
