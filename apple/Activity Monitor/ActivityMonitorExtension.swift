import DeviceActivity

/// Shields an app again when its 15 minutes let through end.
class ActivityMonitorExtension: DeviceActivityMonitor {

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        ScreenTime.endLetThrough(activity)
    }
}
