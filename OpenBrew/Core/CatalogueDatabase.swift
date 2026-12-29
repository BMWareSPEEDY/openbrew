import Foundation
import SQLite3

/// A local SQLite database manager for caching and searching the Homebrew catalogue.
///
/// `CatalogueDatabase` provides persistent storage for thousands of packages, enabling
/// near-instant search results using optimized SQL queries rather than in-memory filtering.
@MainActor
final class CatalogueDatabase {
    /// The singleton instance of the database manager.
    static let shared = CatalogueDatabase()
    private var db: OpaquePointer?
    
    private init() {
        let path = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("OpenBrew", isDirectory: true)
        
        if !FileManager.default.fileExists(atPath: path.path) {
            try? FileManager.default.createDirectory(at: path, withIntermediateDirectories: true)
        }
        
        let dbPath = path.appendingPathComponent("catalogue.sqlite").path
        initialize(at: dbPath)
    }
    
    /// Internal initializer for testing purposes.
    init(path: String) {
        initialize(at: path)
    }
    
    private func initialize(at path: String) {
        if sqlite3_open(path, &db) == SQLITE_OK {
            createTable()
        }
    }
    
    private func createTable() {
        let sql = """
        CREATE TABLE IF NOT EXISTS packages (
            id TEXT PRIMARY KEY,
            token TEXT,
            name TEXT,
            desc TEXT,
            homepage TEXT,
            version TEXT,
            kind TEXT,
            searchContent TEXT,
            appNames TEXT,
            dependencies TEXT
        );
        CREATE INDEX IF NOT EXISTS idx_search ON packages(searchContent);
        """
        
        var error: UnsafeMutablePointer<Int8>?
        if sqlite3_exec(db, sql, nil, nil, &error) != SQLITE_OK {
            if let msg = error {
                print("SQLite Error: \(String(cString: msg))")
                sqlite3_free(error)
            }
        }
    }
    
    /// Persists a collection of packages to the database in a single transaction.
    /// - Parameter packages: The array of `Package` objects to save.
    func savePackages(_ packages: [Package]) {
        // Clear old data
        sqlite3_exec(db, "DELETE FROM packages", nil, nil, nil)
        
        let sql = "INSERT INTO packages (id, token, name, desc, homepage, version, kind, searchContent, appNames, dependencies) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK {
            sqlite3_exec(db, "BEGIN TRANSACTION", nil, nil, nil)
            
            for pkg in packages {
                sqlite3_bind_text(statement, 1, (pkg.id as NSString).utf8String, -1, nil)
                sqlite3_bind_text(statement, 2, (pkg.token as NSString).utf8String, -1, nil)
                sqlite3_bind_text(statement, 3, (pkg.name as NSString).utf8String, -1, nil)
                sqlite3_bind_text(statement, 4, (pkg.desc as NSString).utf8String, -1, nil)
                sqlite3_bind_text(statement, 5, (pkg.homepage as NSString).utf8String, -1, nil)
                sqlite3_bind_text(statement, 6, (pkg.version as NSString).utf8String, -1, nil)
                sqlite3_bind_text(statement, 7, (pkg.kind.rawValue as NSString).utf8String, -1, nil)
                sqlite3_bind_text(statement, 8, (pkg.searchContent as NSString).utf8String, -1, nil)
                
                let apps = pkg.appNames?.joined(separator: "|") ?? ""
                sqlite3_bind_text(statement, 9, (apps as NSString).utf8String, -1, nil)
                
                let deps = pkg.dependencies?.joined(separator: "|") ?? ""
                sqlite3_bind_text(statement, 10, (deps as NSString).utf8String, -1, nil)
                
                sqlite3_step(statement)
                sqlite3_reset(statement)
            }
            
            sqlite3_exec(db, "END TRANSACTION", nil, nil, nil)
        }
        sqlite3_finalize(statement)
    }
    
    /// Performs an optimized search across the package catalogue.
    /// - Parameter query: The search string (supports multi-word components).
    /// - Returns: An array of matching `Package` objects, limited to 1000 results.
    func search(query: String) -> [Package] {
        if query.isEmpty { return fetchAll() }
        
        let components = query.lowercased().components(separatedBy: .whitespaces).filter { !$0.isEmpty }
        if components.isEmpty { return fetchAll() }
        
        // Build LIKE clauses for each component
        let likeClauses = components.map { _ in "searchContent LIKE ?" }.joined(separator: " AND ")
        let sql = "SELECT * FROM packages WHERE \(likeClauses) LIMIT 1000"
        
        var statement: OpaquePointer?
        var results: [Package] = []
        
        if sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK {
            for (index, component) in components.enumerated() {
                let pattern = "%\(component)%"
                sqlite3_bind_text(statement, Int32(index + 1), (pattern as NSString).utf8String, -1, nil)
            }
            
            while sqlite3_step(statement) == SQLITE_ROW {
                results.append(parseRow(statement!))
            }
        }
        sqlite3_finalize(statement)
        return results
    }
    
    func fetchAll() -> [Package] {
        let sql = "SELECT * FROM packages ORDER BY name ASC"
        var statement: OpaquePointer?
        var results: [Package] = []
        
        if sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK {
            while sqlite3_step(statement) == SQLITE_ROW {
                results.append(parseRow(statement!))
            }
        }
        sqlite3_finalize(statement)
        return results
    }
    
    private func parseRow(_ statement: OpaquePointer) -> Package {
        let id = String(cString: sqlite3_column_text(statement, 0))
        let token = String(cString: sqlite3_column_text(statement, 1))
        let name = String(cString: sqlite3_column_text(statement, 2))
        let desc = String(cString: sqlite3_column_text(statement, 3))
        let homepage = String(cString: sqlite3_column_text(statement, 4))
        let version = String(cString: sqlite3_column_text(statement, 5))
        let kindStr = String(cString: sqlite3_column_text(statement, 6))
        
        let appNamesStr = String(cString: sqlite3_column_text(statement, 8))
        let appNames = appNamesStr.isEmpty ? nil : appNamesStr.components(separatedBy: "|")
        
        let depsStr = String(cString: sqlite3_column_text(statement, 9))
        let dependencies = depsStr.isEmpty ? nil : depsStr.components(separatedBy: "|")
        
        return Package(
            id: id,
            token: token,
            name: name,
            desc: desc,
            homepage: homepage,
            version: version,
            kind: PackageKind(rawValue: kindStr) ?? .formula,
            appNames: appNames,
            dependencies: dependencies
        )
    }
}
