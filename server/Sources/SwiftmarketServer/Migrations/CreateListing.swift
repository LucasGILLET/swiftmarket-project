import Fluent
struct CreateListing: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema("listings")
            .id()
            .field("title", .string, .required)
            .field("description", .string, .required)
            .field("price", .double, .required)
            .field("category", .string, .required)
            .field("seller_id", .uuid, .required)
            .field("created_at", .datetime, .required)
            .foreignKey("seller_id", references: "users", "id", onDelete: .cascade)
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema("listings").delete()
    }
}