// import Sparkle
import Foundation
import Combine

class UpdaterController: NSObject, ObservableObject {
    @Published var dummy: Bool = false
    // private let controller: SPUStandardUpdaterController
    
    override init() {
        super.init()
        // self.controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    }
    
    func checkForUpdates() {
        // controller.checkForUpdates(nil)
    }
}
