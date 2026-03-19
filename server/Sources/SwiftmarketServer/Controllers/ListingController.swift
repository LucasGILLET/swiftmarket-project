import Vapor
import Fluent

struct ListingController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let listingsRoute = routes.grouped("listings")
        listingsRoute.post(use: createHandler)
        listingsRoute.get(use: getAllHandler)
        listingsRoute.get(":listingID", use: getHandler)
        listingsRoute.delete(":listingID", use: deleteHandler)
    }
    
    func createHandler(_ req: Request) async throws -> Response {
        try CreateListingRequest.validate(content: req)
        let createListingRequest = try req.content.decode(CreateListingRequest.self)
        let listing = Listing(
            title: createListingRequest.title,
            description: createListingRequest.description,
            price: createListingRequest.price,
            category: createListingRequest.category,
            sellerID: createListingRequest.sellerID,
            createdAt: Date()
        )
        try await listing.save(on: req.db)
        
        // Must fetch seller to return complete response
        guard let seller = try await User.find(createListingRequest.sellerID, on: req.db) else {
             throw Abort(.notFound, reason: "Seller not found")
        }
        listing.$seller.value = seller
        
        return try await listing.toDTO().encodeResponse(status: .created, for: req)
    }
    
    func getAllHandler(_ req: Request) async throws -> PagedListingResponse {
        let page = req.query[Int.self, at: "page"] ?? 1
        let perPage = min(req.query[Int.self, at: "per"] ?? 20, 20)
        let offset = (page - 1) * perPage
        
        // Filter logic
        let listingQuery = Listing.query(on: req.db)
        if let category = req.query[String.self, at: "category"] {
            listingQuery.filter(\.$category == category)
        }
        if let query = req.query[String.self, at: "q"] {
            listingQuery.group(.or) { group in
                group.filter(\.$title ~~ query)
            }
        }
        
        let totalCount = try await listingQuery.count()
        let totalPages = Int((Double(totalCount) / Double(perPage)).rounded(.up))
        
        let listings = try await listingQuery
            .with(\.$seller) // Eager load seller
            .range(offset..<(offset + perPage))
            .all()
            
        return PagedListingResponse(
            items: listings.map { $0.toDTO() },
            page: page,
            totalPages: totalPages > 0 ? totalPages : 1,
            totalCount: totalCount
        )
    }
    
    func getHandler(_ req: Request) async throws -> ListingResponse {
         guard let idStr = req.parameters.get("listingID"), let id = UUID(uuidString: idStr) else {
            throw Abort(.badRequest)
        }
        // Need to eager load seller
        guard let listing = try await Listing.query(on: req.db)
            .filter(\.$id == id)
            .with(\.$seller)
            .first() else {
            throw Abort(.notFound)
        }
        return listing.toDTO()
    }
    
    func deleteHandler(_ req: Request) async throws -> HTTPStatus {
        guard let idStr = req.parameters.get("listingID"), let id = UUID(uuidString: idStr) else {
            throw Abort(.notFound)
        }
        guard let listing = try await Listing.find(id, on: req.db) else {
            throw Abort(.notFound)
        }
        try await listing.delete(on: req.db)
        return .noContent
    }
}