import Combine
import ScreenHelperCore

/// The one object every overlay shares.
final class FixerState: ObservableObject {
    @Published var model: FixerModel

    var onApply: () -> Void = {}
    var onClose: () -> Void = {}

    init(model: FixerModel) {
        self.model = model
    }

    func send(_ action: FixerAction) {
        switch action {
        case .apply: onApply()
        case .close: onClose()
        default: model.reduce(action)
        }
    }
}
