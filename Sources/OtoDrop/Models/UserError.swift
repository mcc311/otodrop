import Foundation

/// An error whose message is ready to show to the user
struct UserError: LocalizedError, Equatable {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
