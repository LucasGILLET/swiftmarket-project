import Vapor

struct CreateUserRequest: Content, Validatable {
    var username: String
    var email: String
    // validations : username non vide, email valide
    static func validations(_ validations: inout Validations) {
        validations.add("username", as: String.self, is: !.empty)
        validations.add("email", as: String.self, is: .email)
    }
}

struct UserResponse: Content {
    var id: UUID
    var username: String
    var email: String
    var createdAt: Date?
    // init(user: User) throws
    init(id: UUID, username: String, email: String, createdAt: Date?) {
        self.id = id
        self.username = username
        self.email = email
        self.createdAt = createdAt
    }
}