import Vapor

struct CreateListingRequest: Content, Validatable {
    var title: String
    var description: String
    var price: Double
    var category: String
    var sellerID: UUID
    // validations : title non vide, price > 0, category dans la liste
    static func validations(_ validations: inout Validations) {
        validations.add("title", as: String.self, is: !.empty)
        validations.add("price", as: Double.self, is: .range(0.01...10000000))
        validations.add("category", as: String.self, is: .in("electronics", "clothing", "furniture", "other"))
    }
}

struct ListingResponse: Content {
    var id: UUID
    var title: String
    var description: String
    var price: Double
    var category: String
    var seller: UserResponse
    var createdAt: Date?
    // init(listing: Listing) throws — nécessite que $seller soit chargé
    init(id: UUID, title: String, description: String, price: Double, category: String, seller: UserResponse, createdAt: Date?) {
        self.id = id
        self.title = title
        self.description = description
        self.price = price
        self.category = category
        self.seller = seller
        self.createdAt = createdAt
    }
}

struct PagedListingResponse: Content {
    var items: [ListingResponse]
    var page: Int
    var totalPages: Int
    var totalCount: Int
}