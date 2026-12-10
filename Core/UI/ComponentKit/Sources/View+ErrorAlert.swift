public import SwiftUI

extension View {

    /// Shows `error` in an alert and clears it when dismissed.
    public func errorAlert(_ error: Binding<any Error?>) -> some View {
        self.alert(
            ComponentKitStrings.Common.error,
            isPresented: Binding(
                get: { error.wrappedValue != nil },
                set: { isPresented in
                    if !isPresented {
                        error.wrappedValue = nil
                    }
                },
            ),
            presenting: error.wrappedValue,
        ) { _ in
            Button(ComponentKitStrings.Common.ok, role: .cancel) { }
        } message: { error in
            Text(error.localizedDescription)
        }
    }

}
