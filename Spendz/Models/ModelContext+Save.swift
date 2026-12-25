import SwiftData

extension ModelContext {
    /// Saves, or undoes every unsaved change when saving fails.
    func saveOrRollback() throws {
        do {
            try save()
        } catch {
            rollback()
            throw error
        }
    }

    /// Deletes the models at once, or leaves them all in place if saving fails.
    func deleteAndSave(_ models: [any PersistentModel]) throws {
        for model in models {
            delete(model)
        }
        try saveOrRollback()
    }
}
