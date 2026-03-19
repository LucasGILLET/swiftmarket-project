import Fluent
import Vapor

final class User: Model, Content, @unchecked Sendable {
    static let schema = "users"

    @ID(key: .id)
    var id: UUID?

    @Field(key: "username")
    var username: String

    @Field(key: "email")
    var email: String

    @Field(key: "created_at")
    var createdAt: Date?

    @Children(for: \.$seller)
    var listings: [Listing]

    init() { }

    init(id: UUID? = nil, username: String, email: String, createdAt: Date? = nil) {
        self.id = id
        self.username = username
        self.email = email
        self.createdAt = createdAt
    }

    func toDTO() -> UserResponse {
        .init(
            id: self.id!,
            username: self.username,
            email: self.email,
            createdAt: self.createdAt
        )
    }
}