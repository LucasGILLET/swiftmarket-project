import ArgumentParser
import Foundation

struct OfferCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "offer", abstract: "Make an offer on a listing")

    @Argument(help: "The listing ID")
    var listingID: UUID

    @Option(help: "Amount in Euros")
    var amount: Double

    @Option(help: "Buyer ID")
    var buyer: UUID

    func run() async throws {
        let client = APIClient()
        
        do {
            let listing = try await client.getListing(id: listingID)
            let offer = try await client.createOffer(listingID: listingID, amount: amount, buyerID: buyer)
            print("""
            Offer sent successfully.
            ID:      \(offer.id)
            Listing: \(listing.title)
            Amount:  \(String(format: "%.2f€", offer.amount))
            Status:  \(offer.status)
            """)
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct OffersCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "offers", abstract: "List offers for a listing")

    @Argument(help: "The listing ID")
    var listingID: UUID

    func run() async throws {
        let client = APIClient()
        
        do {
            let offers = try await client.getOffers(listingID: listingID)
            
            // Getting listing details for better display ? Optionally
            // For now just list offers
            if offers.isEmpty {
                print("No offers found for this listing.")
                return
            }

            print("Offers (\(offers.count))")
            print("─────────────────────────────────────────────────────────────────")
            print("ID                                    Buyer      Amount     Status")
            
            for offer in offers {
                let id = offer.id.uuidString
                let buyer = offer.buyer.username.padding(toLength: 10, withPad: " ", startingAt: 0)
                let amount = String(format: "%.2f€", offer.amount).padding(toLength: 10, withPad: " ", startingAt: 0)
                let status = offer.status
                
                print("\(id)  \(buyer) \(amount) \(status)")
            }
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct AcceptOfferCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "accept", abstract: "Accept an offer")

    @Argument(help: "The offer ID")
    var offerID: UUID

    func run() async throws {
        let client = APIClient()
        
        do {
            let offer = try await client.acceptOffer(offerID: offerID)
            let listing = try await client.getListing(id: offer.listingID)
            print("""
            Offer accepted.
            Listing: \(listing.title)
            Buyer:   \(offer.buyer.username)
            Amount:  \(String(format: "%.2f€", offer.amount))
            """)
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct RejectOfferCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "reject", abstract: "Reject an offer")

    @Argument(help: "The offer ID")
    var offerID: UUID

    func run() async throws {
        let client = APIClient()
        
        do {
            let offer = try await client.rejectOffer(offerID: offerID)
            print("Offer from \(offer.buyer.username) rejected.")
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}
