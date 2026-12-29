import Observation

@Observable
final class InstallOperation: Identifiable {
    let id: String           // = package token
    var status: OperationStatus
    var progress: Double = 0.0 // 0.0 to 1.0
    var currentStep: String = "Starting..."
    var task: Task<Void, Never>?
    
    init(id: String, status: OperationStatus, progress: Double = 0.0, currentStep: String = "Starting...", task: Task<Void, Never>? = nil) {
        self.id = id
        self.status = status
        self.progress = progress
        self.currentStep = currentStep
        self.task = task
    }
}

enum OperationStatus: Equatable {
    case pending
    case running
    case succeeded
    case failed(String)     // error message
    
    static func == (lhs: OperationStatus, rhs: OperationStatus) -> Bool {
        switch (lhs, rhs) {
        case (.pending, .pending), (.running, .running), (.succeeded, .succeeded):
            return true
        case (.failed(let l), .failed(let r)):
            return l == r
        default:
            return false
        }
    }
}
