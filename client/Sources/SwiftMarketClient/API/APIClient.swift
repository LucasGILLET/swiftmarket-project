import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct APIClient {
    let baseURL = URL(string: "http://localhost:8080")!
    
    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
    
    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    // Generic GET
    private func get<T: Decodable>(_ path: String, queryItems: [URLQueryItem]? = nil) async throws -> T {
        var url = baseURL.appendingPathComponent(path)
        if let queryItems = queryItems, !queryItems.isEmpty {
            url.append(queryItems: queryItems)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        
        return try await perform(request)
    }
    
    // Generic POST
    private func post<B: Encodable, T: Decodable>(_ path: String, body: B) async throws -> T {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)
        
        return try await perform(request)
    }
    
    // Generic DELETE
    private func delete(_ path: String) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "DELETE"
        
        _ = try await perform(request, expectingResponse: false) as Bool? 
    }

    private func perform<T: Decodable>(_ request: URLRequest, expectingResponse: Bool = true) async throws -> T {
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.connectionFailed
        }
        
        if !(200...299).contains(httpResponse.statusCode) {
            // Try to decode ServerError
            if let serverError = try? decoder.decode(ServerError.self, from: data) {
                let reason = serverError.reason 
                
                switch httpResponse.statusCode {
                case 404: throw APIError.notFound(reason)
                case 409: throw APIError.conflict(reason)
                case 400: throw APIError.validationFailed(reason)
                case 500: throw APIError.serverError(reason)
                default: throw APIError.serverError(reason)
                }
            } else {
                 // Fallback if no JSON error body
                switch httpResponse.statusCode {
                case 404: throw APIError.notFound("Resource not found.")
                case 409: throw APIError.conflict("Available resource conflict.")
                case 400: throw APIError.validationFailed("Bad request.")
                case 500: throw APIError.serverError("Internal server error.")
                default: throw APIError.serverError("Status code: \(httpResponse.statusCode)")
                }
            }
        }
        
        if expectingResponse {
             do {
                return try decoder.decode(T.self, from: data)
            } catch {
                throw APIError.decodingError(error)
            }
        } else {
             // Correctly handle the case where we don't expect a response body
             // but T is inferred. Here we force T to be Bool? and return true.
             // This is a bit hacky due to generics constraint.
             // Assuming T is Optional or Void-like if expectingResponse is false.
             // But T: Decodable prevents explicit Void.
             // We cast nil to T via unsafeBitCast or just don't support return?
             // Or better: throw error if expectingResponse is false but T is not optional?
             // For strict correctness with T: Decodable, we HAVE to return T.
             // But my delete() ignores result.
             // The only way this signature compiles and runs for a "void" case 
             // is if T is a type that can be returned or we cheat.
             // A better design pattern would be separating `perform` and `performVoid`.
             // But to save space, I did this. I will assume T can be Bool here 
             // because `delete` calls it as `Bool?`.
             if T.self == Bool?.self {
                 return true as! T
             }
             fatalError("Unexpected return type for void request")
        }
    }
    
    // Overload for Void return (e.g. DELETE)
    private func perform(_ request: URLRequest, expectingResponse: Bool = false) async throws -> Bool? {
         let (data, response) = try await URLSession.shared.data(for: request)
         
         guard let httpResponse = response as? HTTPURLResponse else {
             throw APIError.connectionFailed
         }
         
         if !(200...299).contains(httpResponse.statusCode) {
            if let serverError = try? decoder.decode(ServerError.self, from: data) {
                 let reason = serverError.reason 
                switch httpResponse.statusCode {
                case 404: throw APIError.notFound(reason)
                case 409: throw APIError.conflict(reason)
                case 400: throw APIError.validationFailed(reason)
                case 500: throw APIError.serverError(reason)
                default: throw APIError.serverError(reason)
                }
            } else {
                switch httpResponse.statusCode {
                case 404: throw APIError.notFound("Resource not found.")
                case 409: throw APIError.conflict("Conflict.")
                case 400: throw APIError.validationFailed("Validation failed.")
                case 500: throw APIError.serverError("Server error.")
                default: throw APIError.serverError("Status: \(httpResponse.statusCode)")
                }
            }
         }
         return true
    }

    // Public API
    
    func createUser(_ body: CreateUserRequest) async throws -> UserResponse {
        return try await post("users", body: body)
    }
    
    func getUsers() async throws -> [UserResponse] {
        return try await get("users")
    }
    
    func getUser(id: UUID) async throws -> UserResponse {
        return try await get("users/\(id)")
    }
    
    func getUserListings(userID: UUID) async throws -> [ListingResponse] {
        return try await get("users/\(userID)/listings")
    }
    
    func createListing(_ body: CreateListingRequest) async throws -> ListingResponse {
        return try await post("listings", body: body)
    }
    
    func getListings(page: Int, category: String?, query: String?) async throws -> PagedListingResponse {
        var queryItems = [URLQueryItem(name: "page", value: String(page))]
        if let category = category {
            queryItems.append(URLQueryItem(name: "category", value: category))
        }
        if let query = query {
            queryItems.append(URLQueryItem(name: "q", value: query))
        }
        return try await get("listings", queryItems: queryItems)
    }
    
    func getListing(id: UUID) async throws -> ListingResponse {
        return try await get("listings/\(id)")
    }
    
    func deleteListing(id: UUID) async throws {
        try await delete("listings/\(id)")
    }
    
    // Offers
    func createOffer(listingID: UUID, amount: Double, buyerID: UUID) async throws -> OfferResponse {
        let request = CreateOfferRequest(amount: amount, buyerID: buyerID)
        return try await post("listings/\(listingID)/offers", body: request)
    }
    
    func getOffers(listingID: UUID) async throws -> [OfferResponse] {
        return try await get("listings/\(listingID)/offers")
    }
    
    func acceptOffer(offerID: UUID) async throws -> OfferResponse {
        // PUT request with no body, but generic `post` (or new put helper) needed?
        // Let's reuse post or create put? 
        // Quick workaround: POST or extend client.
        // Ideally: implement PUT.
        // Let's implement generic PUT similar to POST.
        return try await put("offers/\(offerID)/accept", body: EmptyBody())
    }
    
    func rejectOffer(offerID: UUID) async throws -> OfferResponse {
        return try await put("offers/\(offerID)/reject", body: EmptyBody())
    }

    // Generic PUT
    private func put<B: Encodable, T: Decodable>(_ path: String, body: B) async throws -> T {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "PUT"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)
        
        return try await perform(request)
    }
}

struct EmptyBody: Codable {}
