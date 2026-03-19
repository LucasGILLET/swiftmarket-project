import ArgumentParser
import Foundation

struct ListingsCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "listings", abstract: "List items for sale")

    @Option(help: "Page number")
    var page: Int = 1

    @Option(help: "Filter by category")
    var category: String?

    @Option(help: "Search query")
    var query: String?

    func run() async throws {
        let client = APIClient()
        
        do {
            let response = try await client.getListings(page: page, category: category, query: query)
            let listings = response.items
            
            if listings.isEmpty {
                print("No listings found.")
                return
            }

            print("Listings (page \(response.page)/\(response.totalPages) — \(response.totalCount) results)")
            print("─────────────────────────────────────────────────────────────────")
            print("ID                                    Title              Price     Category      Seller")
            
            for listing in listings {
                let id = listing.id.uuidString
                // Truncate title if too long for table
                var title = listing.title
                if title.count > 18 { title = String(title.prefix(17)) + "…" }
                title = title.padding(toLength: 18, withPad: " ", startingAt: 0)
                
                let price = String(format: "%.2f€", listing.price).padding(toLength: 9, withPad: " ", startingAt: 0)
                let category = listing.category.padding(toLength: 13, withPad: " ", startingAt: 0)
                let seller = listing.seller.username
                
                print("\(id)  \(title) \(price) \(category) \(seller)")
            }
            print("─────────────────────────────────────────────────────────────────")
            if response.page < response.totalPages {
                 print("Next page: swiftmarket listings --page \(response.page + 1)")
            }

        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct ListingCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "listing", abstract: "Get listing details")

    @Argument(help: "The listing ID")
    var id: UUID

    func run() async throws {
        let client = APIClient()
        
        do {
            let listing = try await client.getListing(id: id)
            print("""
            \(listing.title)
            ─────────────────────────────────────────
            Price:       \(String(format: "%.2f€", listing.price))
            Category:    \(listing.category)
            Description: \(listing.description)
            Seller:      \(listing.seller.username) (\(listing.seller.email))
            Posted:      \(formatDate(listing.createdAt))
            """)
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

struct PostCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "post", abstract: "Create a new listing")

    @Option(help: "Title of the item")
    var title: String

    @Option(help: "Description of the item")
    var desc: String

    @Option(help: "Price in Euros")
    var price: Double

    @Option(help: "Category")
    var category: String

    @Option(help: "Seller ID")
    var seller: UUID

    func run() async throws {
        let client = APIClient()
        let request = CreateListingRequest(
            title: title,
            description: desc,
            price: price,
            category: category,
            sellerID: seller
        )
        
        do {
            let listing = try await client.createListing(request)
            print("""
            Listing created successfully.
            ID:          \(listing.id)
            Title:       \(listing.title)
            Price:       \(String(format: "%.2f€", listing.price))
            Category:    \(listing.category)
            """)
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct DeleteCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "delete", abstract: "Delete a listing")

    @Argument(help: "The listing ID")
    var id: UUID

    func run() async throws {
        let client = APIClient()
        
        do {
            // Get listing first to show title? specification: `Listing "Mac mini M2" deleted.`
            let listing = try await client.getListing(id: id)
            try await client.deleteListing(id: id)
            print("Listing \"\(listing.title)\" deleted.")
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}
