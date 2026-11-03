import ServiceManagement
import SwiftUI

struct LaunchAtLoginToggle: View {
	@State private var isEnabled = SMAppService.mainApp.status == .enabled

	var body: some View {
		Toggle("Launch at Login", isOn: $isEnabled)
			.onChange(of: isEnabled) { _, newValue in
				do {
					if newValue {
						try SMAppService.mainApp.register()
					} else {
						try SMAppService.mainApp.unregister()
					}
				} catch {
					isEnabled = SMAppService.mainApp.status == .enabled
				}
			}
	}
}
