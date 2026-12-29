import XCTest
@testable import OpenBrew

@MainActor
final class CatalogueDatabaseTests: XCTestCase {
    var database: CatalogueDatabase!
    
    override func setUp() {
        super.setUp()
        // Use an in-memory database for testing
        database = CatalogueDatabase(path: ":memory:")
    }
    
    override func tearDown() {
        database = nil
        super.tearDown()
    }
    
    func testSaveAndFetchAll() {
        let packages = [
            Package(id: "1", token: "git", name: "Git", desc: "Version control", homepage: "", version: "2.0", kind: .formula, appNames: nil, dependencies: nil),
            Package(id: "2", token: "docker", name: "Docker", desc: "Containerization", homepage: "", version: "1.0", kind: .cask, appNames: nil, dependencies: nil)
        ]
        
        database.savePackages(packages)
        let fetched = database.fetchAll()
        
        XCTAssertEqual(fetched.count, 2)
        XCTAssertEqual(fetched.first?.token, "docker") // Ordered by name (ASC)
        XCTAssertEqual(fetched.last?.token, "git")
    }
    
    func testSearch() {
        let packages = [
            Package(id: "1", token: "git", name: "Git", desc: "Distributed version control system", homepage: "", version: "2.0", kind: .formula, appNames: nil, dependencies: nil),
            Package(id: "2", token: "gh", name: "GitHub CLI", desc: "GitHub command-line tool", homepage: "", version: "1.0", kind: .formula, appNames: nil, dependencies: nil),
            Package(id: "3", token: "vscode", name: "VS Code", desc: "Code editor", homepage: "", version: "1.0", kind: .cask, appNames: nil, dependencies: nil)
        ]
        
        database.savePackages(packages)
        
        // Test single word search
        let results1 = database.search(query: "git")
        XCTAssertEqual(results1.count, 2) // Git, GitHub CLI
        
        // Test multi-word search
        let results2 = database.search(query: "code editor")
        XCTAssertEqual(results2.count, 1)
        XCTAssertEqual(results2.first?.token, "vscode")
        
        // Test case insensitivity (handled by SQL usually, or our searchContent logic)
        let results3 = database.search(query: "GIT")
        XCTAssertEqual(results3.count, 2)
    }
    
    func testClearOnSave() {
        let pkg1 = [Package(id: "1", token: "p1", name: "P1", desc: "", homepage: "", version: "", kind: .formula, appNames: nil, dependencies: nil)]
        let pkg2 = [Package(id: "2", token: "p2", name: "P2", desc: "", homepage: "", version: "", kind: .formula, appNames: nil, dependencies: nil)]
        
        database.savePackages(pkg1)
        database.savePackages(pkg2)
        
        let fetched = database.fetchAll()
        XCTAssertEqual(fetched.count, 1)
        XCTAssertEqual(fetched.first?.token, "p2")
    }
}
