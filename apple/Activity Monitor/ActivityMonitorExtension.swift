import DeviceActivity

/// Shields an app or a group again when its time let through ends, and takes
/// its countdown down.
class ActivityMonitorExtension: DeviceActivityMonitor {

    /// The time let through ends at the schedule's warning (ScreenTime.letThrough).
    override func intervalWillEndWarning(for activity: DeviceActivityName) {
        super.intervalWillEndWarning(for: activity)
        end(activity)
    }

    /// In case the warning never came.
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        end(activity)
    }

    private func end(_ activity: DeviceActivityName) {
        ScreenTime.endLetThrough(activity.rawValue)
        Countdown.endFinished()
    }
}
