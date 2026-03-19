import Fluent

struct CreateOffer: AsyncMigration {
    func prepare(on database: any Database) async throws {
        // Create Enum type for status if database supports it (like Postgres), 
        // but for SQLite (default here probably), we use String.
        // Let's use string for simplicity and portability as requested validation.
        try await database.schema("offers")
            .id()
            .field("amount", .double, .required)
            .field("status", .string, .required)
            .field("listing_id", .uuid, .required)
            .field("buyer_id", .uuid, .required)
            .field("created_at", .datetime, .required)
            .foreignKey("listing_id", references: "listings", "id", onDelete: .cascade)
            .foreignKey("buyer_id", references: "users", "id", onDelete: .cascade)
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema("offers").delete()
    }
}
