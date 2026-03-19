import ArgumentParser
import Foundation

struct CreateUserCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "create-user", abstract: "Create a new user")

    @Option(name: .long, help: "The username")
    var username: String

    @Option(name: .long, help: "The user's email")
    var email: String

    func run() async throws {
        let client = APIClient()
        let request = CreateUserRequest(username: username, email: email)
        
        do {
            let user = try await client.createUser(request)
            print("""
            User created successfully.
            ID:       \(user.id)
            Username: \(user.username)
            Email:    \(user.email)
            """)
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct UsersCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "users", abstract: "List all users")

    func run() async throws {
        let client = APIClient()
        
        do {
            let users = try await client.getUsers()
            print("Users (\(users.count))")
            print("─────────────────────────────────────────────────────────────────")
            print("ID                                    Username   Email")
            for user in users {
                // Formatting minimal width for ID (UUID is 36 chars)
                let id = user.id.uuidString.padding(toLength: 36, withPad: " ", startingAt: 0)
                let username = user.username.padding(toLength: 10, withPad: " ", startingAt: 0)
                print("\(id)  \(username) \(user.email)")
            }
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct UserCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "user", abstract: "Get user details")

    @Argument(help: "The user ID")
    var id: UUID

    func run() async throws {
        let client = APIClient()
        
        do {
            let user = try await client.getUser(id: id)
            print("""
            \(user.username)
            Email:        \(user.email)
            Member since: \(formatDate(user.createdAt))
            """)
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
    
    private func formatDate(_ date: Date?) -> String {
        guard let date = date else { return "Unknown" }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

struct UserListingsCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "user-listings", abstract: "List listings for a user")
    
    @Argument(help: "The user ID")
    var id: UUID

    func run() async throws {
        let client = APIClient()
        
        do {
            let user = try await client.getUser(id: id)
            let listings = try await client.getUserListings(userID: id)
            
            print("Listings by \(user.username) (\(listings.count))")
            print("─────────────────────────────────────────────────────────────────")
            print("ID                                    Title              Price     Category")
            for listing in listings {
                 let currID = listing.id.uuidString
                 let title = listing.title.padding(toLength: 18, withPad: " ", startingAt: 0)
                 let price = String(format: "%.2f€", listing.price).padding(toLength: 9, withPad: " ", startingAt: 0)
                 let category = listing.category

                 print("\(currID)  \(title) \(price) \(category)")
            }
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}
