import Vapor
import Fluent

struct UserController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let usersRoute = routes.grouped("users")
        usersRoute.post(use: createHandler)
        usersRoute.get(use: getAllHandler)
        usersRoute.get(":userID", use: getHandler)
        usersRoute.get(":userID", "listings", use: getListingsHandler)
    }
    
    func createHandler(_ req: Request) async throws -> Response {
        try CreateUserRequest.validate(content: req)
        let createUserRequest = try req.content.decode(CreateUserRequest.self)
        let user = User(
            username: createUserRequest.username,
            email: createUserRequest.email,
            createdAt: Date()
        )
        try await user.save(on: req.db)
        return try await user.toDTO().encodeResponse(status: .created, for: req)
    }
    
    func getAllHandler(_ req: Request) async throws -> [UserResponse] {
        let users = try await User.query(on: req.db).all()
        return users.map { $0.toDTO() }
    }
    
    func getHandler(_ req: Request) async throws -> UserResponse {
        guard let user = try await User.find(req.parameters.get("userID"), on: req.db) else {
            throw Abort(.notFound)
        }
        return user.toDTO()
    }
    
    func getListingsHandler(_ req: Request) async throws -> [ListingResponse] {
        guard let user = try await User.find(req.parameters.get("userID"), on: req.db) else {
            throw Abort(.notFound)
        }
        
        let listings = try await user.$listings.query(on: req.db).all()
        return listings.map { listing in
            listing.$seller.value = user
            return listing.toDTO()
        }
    }
}