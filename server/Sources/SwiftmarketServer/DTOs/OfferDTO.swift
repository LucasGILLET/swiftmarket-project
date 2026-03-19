import Vapor

struct CreateOfferRequest: Content, Validatable {
    var amount: Double
    var buyerID: UUID

    static func validations(_ validations: inout Validations) {
        validations.add("amount", as: Double.self, is: .range(0.01...))
    }
}

struct OfferResponse: Content {
    var id: UUID
    var amount: Double
    var status: String
    var buyer: UserResponse
    var listingID: UUID
    var createdAt: Date?
}
