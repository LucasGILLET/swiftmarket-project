import Vapor
import Fluent

struct OfferController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let listingsArgs = routes.grouped("listings", ":listingID", "offers")
        listingsArgs.post(use: createHandler)
        listingsArgs.get(use: getOffersHandler)
        
        let offersRoute = routes.grouped("offers")
        offersRoute.put(":offerID", "accept", use: acceptHandler)
        offersRoute.put(":offerID", "reject", use: rejectHandler)
    }
    
    // POST /listings/:id/offers
    func createHandler(_ req: Request) async throws -> OfferResponse {
        guard let listingIDStr = req.parameters.get("listingID"), let listingID = UUID(uuidString: listingIDStr) else {
            throw Abort(.badRequest)
        }
        
        try CreateOfferRequest.validate(content: req)
        let createOfferRequest = try req.content.decode(CreateOfferRequest.self)
        
        // Check if listing exists and get seller
        guard let listing = try await Listing.find(listingID, on: req.db) else {
            throw Abort(.notFound, reason: "Listing not found")
        }
        
        // Check if buyer exists
        guard let buyer = try await User.find(createOfferRequest.buyerID, on: req.db) else {
            throw Abort(.notFound, reason: "Buyer not found")
        }
        
        // Constraint: Buyer != Seller
        if buyer.id == listing.$seller.id {
             throw Abort(.badRequest, reason: "You cannot make an offer on your own listing.")
        }
        
        let offer = Offer(
            amount: createOfferRequest.amount,
            status: .pending,
            listingID: listingID,
            buyerID: createOfferRequest.buyerID,
            createdAt: Date()
        )
        
        try await offer.save(on: req.db)
        offer.$buyer.value = buyer // Attach for DTO
        
        return offer.toDTO()
    }
    
    // GET /listings/:id/offers
    func getOffersHandler(_ req: Request) async throws -> [OfferResponse] {
        guard let listingIDStr = req.parameters.get("listingID"), let listingID = UUID(uuidString: listingIDStr) else {
            throw Abort(.badRequest)
        }
        
        // Verify listing exists? Optional but good practice.
        
        let offers = try await Offer.query(on: req.db)
            .filter(\.$listing.$id == listingID)
            .with(\.$buyer)
            .all()
            
        return offers.map { $0.toDTO() }
    }
    
    // PUT /offers/:id/accept
    func acceptHandler(_ req: Request) async throws -> OfferResponse {
        guard let offerIDStr = req.parameters.get("offerID"), let offerID = UUID(uuidString: offerIDStr) else {
            throw Abort(.badRequest)
        }
        
        guard let offer = try await Offer.query(on: req.db)
            .filter(\.$id == offerID)
            .with(\.$buyer)
            .first() else {
             throw Abort(.notFound)
        }
        
        // Can only accept pending offers? Or re-accept rejected? let's assume pending only or any non-accepted.
        // Requirement: "Accepter une offre rejette automatiquement toutes les autres offres de ce listing"
        
        offer.status = .accepted
        try await offer.save(on: req.db)
        
        // Reject others
        // Find other offers for same listing that are pending
        let otherOffers = try await Offer.query(on: req.db)
            .filter(\.$listing.$id == offer.$listing.id)
            .filter(\.$id != offerID)
            .filter(\.$status == .pending)
            .all()
            
        for otherOffer in otherOffers {
            otherOffer.status = .rejected
            try await otherOffer.save(on: req.db)
        }
        
        return offer.toDTO()
    }
    
    // PUT /offers/:id/reject
    func rejectHandler(_ req: Request) async throws -> OfferResponse {
        guard let offerIDStr = req.parameters.get("offerID"), let offerID = UUID(uuidString: offerIDStr) else {
            throw Abort(.badRequest)
        }
        
        guard let offer = try await Offer.query(on: req.db)
            .filter(\.$id == offerID)
            .with(\.$buyer)
            .first() else {
             throw Abort(.notFound)
        }
        
        offer.status = .rejected
        try await offer.save(on: req.db)
        
        return offer.toDTO()
    }
}
