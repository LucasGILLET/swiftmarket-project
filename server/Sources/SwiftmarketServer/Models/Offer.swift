import Fluent
import Vapor

enum OfferStatus: String, Codable {
    case pending
    case accepted
    case rejected
}

final class Offer: Model, Content, @unchecked Sendable {
    static let schema = "offers"

    @ID(key: .id)
    var id: UUID?

    @Field(key: "amount")
    var amount: Double

    @Enum(key: "status")
    var status: OfferStatus

    @Parent(key: "listing_id")
    var listing: Listing

    @Parent(key: "buyer_id")
    var buyer: User

    @Field(key: "created_at")
    var createdAt: Date?

    init() { }

    init(id: UUID? = nil, amount: Double, status: OfferStatus = .pending, listingID: UUID, buyerID: UUID, createdAt: Date? = nil) {
        self.id = id
        self.amount = amount
        self.status = status
        self.$listing.id = listingID
        self.$buyer.id = buyerID
        self.createdAt = createdAt
    }
    
    func toDTO() -> OfferResponse {
        .init(
            id: self.id!,
            amount: self.amount,
            status: self.status.rawValue, // or String
            buyer: self.buyer.toDTO(), // Assumes buyer is loaded
            listingID: self.$listing.id, // We might not need full listing object here
            createdAt: self.createdAt
        )
    }
}
