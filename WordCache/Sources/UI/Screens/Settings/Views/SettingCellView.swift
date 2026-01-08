import SwiftUI

struct SettingCellView<Accessory: View>: View {

    private let title: String
    private let action: (() -> Void)?
    private let accessory: Accessory

    init(title: String,
         action: (() -> Void)? = nil,
         @ViewBuilder accessory: () -> Accessory) {
        self.title = title
        self.action = action
        self.accessory = accessory()
    }

    var body: some View {
        Group {
            if let action = self.action {
                Button {
                    action()
                } label: {
                    self.content
                }
            } else {
                self.content
            }
        }
    }

    private var content: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text(self.title)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)
            }

            Spacer()

            self.accessory
        }
        .padding(.vertical, 6)
    }

}
