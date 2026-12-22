import SwiftData

extension ModelContext {
    /// Deletes the models at once, or leaves them all in place if saving fails.
    func deleteAndSave(_ models: [any PersistentModel]) throws {
        for model in models {
            delete(model)
        }
        do {
            try save()
        } catch {
            rollback()
            throw error
        }
    }
}
