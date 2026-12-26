import DeviceActivity

/// Shields an app or a group again when its 15 minutes let through end, and takes its
/// countdown down.
class ActivityMonitorExtension: DeviceActivityMonitor {

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        ScreenTime.endLetThrough(activity)
        Countdown.endFinished()
    }
}
