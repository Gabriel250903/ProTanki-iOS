import UIKit
import WebKit
import CoreMotion
import Security

class ViewController: UIViewController, WKNavigationDelegate, WKScriptMessageHandler {
    private var webView: WKWebView!
    private var packButton: UIButton!
    private var banOverlayView: UIView?
    private var isDeviceBanned = false

    private let gatekeeperUrl = "https://textureswapper-gatekeeper.flytoxp.workers.dev"
    private let gatekeeperApiKey = "ts-gk-84823a89d9c0c6d91365df8241ce7ba8"
    private let banDefaultsKey = "ts_ios_ban_state"
    private let deviceIdKeychainAccount = "ts_ios_device_id"
    private let deviceIdDefaultsKey = "ts_ios_device_id"
    private let ptModeDefaultsKey = "ts_ios_pt_button_mode"
    private let ptPosXDefaultsKey = "ts_ios_pt_button_x"
    private let ptPosYDefaultsKey = "ts_ios_pt_button_y"
    private let bgMuteDefaultsKey = "ts_ios_bg_mute_audio"
    private let targetURL = URL(string: "https://play-protanki.com/")!

    private let motionManager = CMMotionManager()
    private var gyroEnabled = false
    private var gyroAccYaw: Double = 0
    private var gyroAccPitch: Double = 0
    private var lastGyroDispatchTime: TimeInterval = 0

    private lazy var hapticLight = UIImpactFeedbackGenerator(style: .light)
    private lazy var hapticMedium = UIImpactFeedbackGenerator(style: .medium)

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        UIApplication.shared.isIdleTimerDisabled = true
        UIDevice.current.isBatteryMonitoringEnabled = true

        setupLifecycleObservers()
        setupWebView()
        setupFloatingButton()
        applyPersistedBanIfActive()
        verifyDeviceBanStatus()

        webView.load(URLRequest(url: targetURL))
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        motionManager.stopGyroUpdates()
        webView?.configuration.userContentController.removeScriptMessageHandler(forName: "proTankiHost")
    }

    private func setupLifecycleObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onAppDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onAppWillResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onBatteryChanged),
            name: UIDevice.batteryLevelDidChangeNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onBatteryChanged),
            name: UIDevice.batteryStateDidChangeNotification,
            object: nil
        )
    }

    @objc private func onAppDidBecomeActive() {
        updateGyroRegistration()
        if UserDefaults.standard.bool(forKey: bgMuteDefaultsKey) {
            webView?.evaluateJavaScript("window.__tsSetBgMute&&window.__tsSetBgMute(false)", completionHandler: nil)
        }
    }

    @objc private func onAppWillResignActive() {
        motionManager.stopGyroUpdates()
        if UserDefaults.standard.bool(forKey: bgMuteDefaultsKey) {
            webView?.evaluateJavaScript("window.__tsSetBgMute&&window.__tsSetBgMute(true)", completionHandler: nil)
        }
    }

    @objc private func onBatteryChanged() {
        let (level, charging) = readBatteryState()
        webView?.evaluateJavaScript(
            "window.__tsIosUpdateBattery&&window.__tsIosUpdateBattery(\(level),\(charging ? "true" : "false"))",
            completionHandler: nil
        )
    }

    private func readBatteryState() -> (Int, Bool) {
        let rawLevel = UIDevice.current.batteryLevel
        let pct = rawLevel >= 0 ? Int((rawLevel * 100.0).rounded()) : -1
        let st = UIDevice.current.batteryState
        let charging = (st == .charging || st == .full)
        return (pct, charging)
    }

    private func currentPackButtonMode() -> String {
        let stored = UserDefaults.standard.string(forKey: ptModeDefaultsKey)
        if stored == "visible" || stored == "ghost" || stored == "hidden" {
            return stored!
        }
        return "visible"
    }

    private func applyPackButtonMode(_ mode: String) {
        guard packButton != nil else { return }
        if isDeviceBanned {
            packButton.isHidden = true
            return
        }
        switch mode {
        case "ghost":
            packButton.isHidden = false
            packButton.alpha = 0.02
        case "hidden":
            packButton.isHidden = true
        default:
            packButton.isHidden = false
            packButton.alpha = 0.50
        }
    }

    private func buildInitScript() -> String {
        let (batteryLevel, batteryCharging) = readBatteryState()
        let info = Bundle.main.infoDictionary
        let appVersion = (info?["CFBundleShortVersionString"] as? String) ?? "1.0.0"
        let buildNumber = (info?["CFBundleVersion"] as? String) ?? "1"
        let payload: [String: Any] = [
            "packButtonMode": currentPackButtonMode(),
            "gyroAvailable": motionManager.isGyroAvailable,
            "bgMuteAudio": UserDefaults.standard.bool(forKey: bgMuteDefaultsKey),
            "batteryLevel": batteryLevel,
            "batteryCharging": batteryCharging,
            "appVersion": appVersion,
            "buildNumber": buildNumber,
            "deviceModel": UIDevice.current.model,
            "systemVersion": UIDevice.current.systemVersion
        ]
        if let data = try? JSONSerialization.data(withJSONObject: payload),
           let json = String(data: data, encoding: .utf8) {
            return "window.__tsIosHostInit=\(json);"
        }
        return "window.__tsIosHostInit={};"
    }

    private func loadBundledScript(named name: String) -> String? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "js"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return nil
        }
        return text
    }

    private func setupWebView() {
        let userContent = WKUserContentController()
        userContent.add(self, name: "proTankiHost")

        userContent.addUserScript(WKUserScript(
            source: buildInitScript(),
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        ))

        if let preHooks = loadBundledScript(named: "ios_pre_hooks") {
            userContent.addUserScript(WKUserScript(
                source: preHooks,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true
            ))
        }

        if let controlsScript = loadBundledScript(named: "mobile_controls_only") {
            userContent.addUserScript(WKUserScript(
                source: controlsScript,
                injectionTime: .atDocumentEnd,
                forMainFrameOnly: true
            ))
        }

        let config = WKWebViewConfiguration()
        config.userContentController = userContent
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default()

        webView = WKWebView(frame: view.bounds, configuration: config)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.navigationDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never

        view.addSubview(webView)
    }

    private func setupFloatingButton() {
        let size: CGFloat = 46
        let defaults = UserDefaults.standard
        let initialX = defaults.object(forKey: ptPosXDefaultsKey) as? CGFloat ?? (view.bounds.width - size - 18)
        let initialY = defaults.object(forKey: ptPosYDefaultsKey) as? CGFloat ?? 18

        packButton = UIButton(type: .custom)
        packButton.frame = CGRect(
            x: min(max(initialX, 0), max(0, view.bounds.width - size)),
            y: min(max(initialY, 0), max(0, view.bounds.height - size)),
            width: size,
            height: size
        )
        packButton.autoresizingMask = [.flexibleLeftMargin, .flexibleBottomMargin]
        packButton.setTitle("PT", for: .normal)
        packButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 13)
        packButton.setTitleColor(.white, for: .normal)
        packButton.backgroundColor = UIColor(red: 24/255, green: 26/255, blue: 34/255, alpha: 0.72)
        packButton.layer.cornerRadius = size / 2
        packButton.layer.borderWidth = 1.5
        packButton.layer.borderColor = UIColor(red: 76/255, green: 194/255, blue: 255/255, alpha: 0.85).cgColor

        packButton.addTarget(self, action: #selector(onPackButtonTapped), for: .touchUpInside)

        let pan = UIPanGestureRecognizer(target: self, action: #selector(onPackButtonDragged(_:)))
        packButton.addGestureRecognizer(pan)

        view.addSubview(packButton)
        applyPackButtonMode(currentPackButtonMode())
    }

    @objc private func onPackButtonTapped() {
        let js = """
        (function(){
            if (window.__postfxUI && typeof window.__postfxUI.toggle === 'function') {
                window.__postfxUI.toggle();
            } else if (typeof window.__tsOpenMobileSettings === 'function') {
                window.__tsOpenMobileSettings();
            } else {
                window.dispatchEvent(new KeyboardEvent('keydown', {
                    key: 'F8',
                    code: 'F8',
                    keyCode: 119,
                    which: 119,
                    bubbles: true,
                    cancelable: true
                }));
            }
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    @objc private func onPackButtonDragged(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: view)
        let isGhost = currentPackButtonMode() == "ghost"
        switch gesture.state {
        case .began:
            packButton.alpha = isGhost ? 0.25 : 0.90
        case .changed:
            let halfW = packButton.bounds.width / 2
            let halfH = packButton.bounds.height / 2
            let newX = min(max(packButton.center.x + translation.x, halfW), view.bounds.width - halfW)
            let newY = min(max(packButton.center.y + translation.y, halfH), view.bounds.height - halfH)
            packButton.center = CGPoint(x: newX, y: newY)
            gesture.setTranslation(.zero, in: view)
        case .ended, .cancelled:
            packButton.alpha = isGhost ? 0.02 : 0.50
            UserDefaults.standard.set(packButton.frame.origin.x, forKey: ptPosXDefaultsKey)
            UserDefaults.standard.set(packButton.frame.origin.y, forKey: ptPosYDefaultsKey)
        default:
            break
        }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "proTankiHost",
              let body = message.body as? [String: Any],
              let action = body["action"] as? String else {
            return
        }
        switch action {
        case "setPackButtonMode":
            let raw = (body["mode"] as? String) ?? "visible"
            let normalized = (raw == "ghost" || raw == "hidden") ? raw : "visible"
            UserDefaults.standard.set(normalized, forKey: ptModeDefaultsKey)
            applyPackButtonMode(normalized)
        case "setGyroEnabled":
            gyroEnabled = (body["enabled"] as? Bool) ?? false
            updateGyroRegistration()
        case "setBgMuteAudioEnabled":
            let enabled = (body["enabled"] as? Bool) ?? false
            UserDefaults.standard.set(enabled, forKey: bgMuteDefaultsKey)
        case "haptic":
            let ms = (body["ms"] as? NSNumber)?.intValue ?? 10
            if ms >= 15 {
                hapticMedium.impactOccurred()
            } else {
                hapticLight.impactOccurred()
            }
        case "clearHttpCache":
            let types = Set([WKWebsiteDataTypeDiskCache, WKWebsiteDataTypeMemoryCache])
            WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: Date(timeIntervalSince1970: 0)) {}
        default:
            break
        }
    }

    private func updateGyroRegistration() {
        motionManager.stopGyroUpdates()
        gyroAccYaw = 0
        gyroAccPitch = 0
        lastGyroDispatchTime = 0
        guard gyroEnabled, motionManager.isGyroAvailable,
              UIApplication.shared.applicationState == .active else {
            return
        }
        motionManager.gyroUpdateInterval = 1.0 / 60.0
        motionManager.startGyroUpdates(to: .main) { [weak self] data, _ in
            guard let self = self, self.gyroEnabled, let data = data else { return }
            let now = CACurrentMediaTime()
            if self.lastGyroDispatchTime == 0 {
                self.lastGyroDispatchTime = now
                return
            }
            let dt = now - self.lastGyroDispatchTime
            if dt <= 0 || dt > 0.25 {
                self.lastGyroDispatchTime = now
                return
            }

            let orientation = self.view.window?.windowScene?.interfaceOrientation ?? .landscapeRight
            let sign: Double = (orientation == .landscapeLeft) ? -1.0 : 1.0
            self.gyroAccYaw += (-data.rotationRate.x * sign) * dt
            self.gyroAccPitch += (-data.rotationRate.y * sign) * dt
            self.lastGyroDispatchTime = now

            if abs(self.gyroAccYaw) > 0.0001 || abs(self.gyroAccPitch) > 0.0001 {
                let yaw = self.gyroAccYaw
                let pitch = self.gyroAccPitch
                self.gyroAccYaw = 0
                self.gyroAccPitch = 0
                self.webView.evaluateJavaScript(
                    "window.__tsOnGyro&&window.__tsOnGyro(\(yaw),\(pitch))",
                    completionHandler: nil
                )
            }
        }
    }

    private func readKeychainDeviceId() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Bundle.main.bundleIdentifier ?? "com.protanki.customclient",
            kSecAttrAccount as String: deviceIdKeychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let str = String(data: data, encoding: .utf8),
              str.count == 64 else {
            return nil
        }
        return str
    }

    private func saveKeychainDeviceId(_ id: String) {
        guard let data = id.data(using: .utf8) else { return }
        let service = Bundle.main.bundleIdentifier ?? "com.protanki.customclient"
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: deviceIdKeychainAccount
        ]
        let attrs: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, attrs as CFDictionary)
        if status == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            SecItemAdd(addQuery as CFDictionary, nil)
        }
    }

    private func getOrCreateDeviceId() -> String {
        if let kc = readKeychainDeviceId() {
            return kc
        }
        let defaults = UserDefaults.standard
        if let existing = defaults.string(forKey: deviceIdDefaultsKey),
           existing.count == 64 {
            saveKeychainDeviceId(existing)
            return existing
        }
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        let hex = bytes.map { String(format: "%02x", $0) }.joined()
        saveKeychainDeviceId(hex)
        defaults.set(hex, forKey: deviceIdDefaultsKey)
        return hex
    }

    private func isIsoExpired(_ expiresAt: String?) -> Bool {
        guard let str = expiresAt, !str.isEmpty else { return false }
        let fmt = ISO8601DateFormatter()
        fmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = fmt.date(from: str) ?? ISO8601DateFormatter().date(from: str) {
            return d <= Date()
        }
        return false
    }

    private func applyPersistedBanIfActive() {
        guard let dict = UserDefaults.standard.dictionary(forKey: banDefaultsKey),
              let active = dict["isBanned"] as? Bool, active else {
            return
        }
        let isTemp = dict["isTemporary"] as? Bool ?? false
        let expiresAt = dict["expiresAt"] as? String
        if isTemp && isIsoExpired(expiresAt) {
            UserDefaults.standard.removeObject(forKey: banDefaultsKey)
            return
        }
        let reason = dict["reason"] as? String ?? "Your access to TextureSwapper has been suspended."
        let scope = dict["scope"] as? String ?? "device"
        showBanOverlay(reason: reason, isTemporary: isTemp, expiresAt: expiresAt, scope: scope)
    }

    private func verifyDeviceBanStatus() {
        let deviceId = getOrCreateDeviceId()
        let ts = Int(Date().timeIntervalSince1970 * 1000)
        guard let url = URL(string: "\(gatekeeperUrl)/check/\(deviceId)?t=\(ts)") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.cachePolicy = .reloadIgnoringLocalCacheData
        req.setValue(gatekeeperApiKey, forHTTPHeaderField: "X-Api-Key")

        URLSession.shared.dataTask(with: req) { [weak self] data, response, error in
            guard let self = self, error == nil, let http = response as? HTTPURLResponse else { return }
            if http.statusCode == 403 {
                var reason = "Your access to TextureSwapper has been suspended."
                var isTemp = false
                var expiresAt: String? = nil
                var scope = "device"
                if let data = data,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    if let r = json["reason"] as? String, !r.isEmpty { reason = r }
                    isTemp = json["isTemporary"] as? Bool ?? false
                    expiresAt = json["expiresAt"] as? String
                    if let s = json["scope"] as? String, !s.isEmpty { scope = s }
                }
                let record: [String: Any] = [
                    "isBanned": true,
                    "reason": reason,
                    "isTemporary": isTemp,
                    "expiresAt": expiresAt ?? "",
                    "scope": scope
                ]
                UserDefaults.standard.set(record, forKey: self.banDefaultsKey)
                DispatchQueue.main.async {
                    self.showBanOverlay(reason: reason, isTemporary: isTemp, expiresAt: expiresAt, scope: scope)
                }
            } else if (200...299).contains(http.statusCode) {
                UserDefaults.standard.removeObject(forKey: self.banDefaultsKey)
                DispatchQueue.main.async {
                    self.clearBanOverlayIfNeeded()
                }
            }
        }.resume()
    }

    private func showBanOverlay(reason: String, isTemporary: Bool, expiresAt: String?, scope: String) {
        isDeviceBanned = true
        packButton?.isHidden = true
        if banOverlayView != nil { return }

        let overlay = UIView(frame: view.bounds)
        overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        overlay.backgroundColor = UIColor(red: 10/255, green: 12/255, blue: 18/255, alpha: 0.96)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 10
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false

        let scopeLabel = UILabel()
        scopeLabel.text = scope == "license" ? "ACCOUNT / LICENSE BAN" : (scope == "ip" ? "NETWORK / IP BAN" : "DEVICE BAN")
        scopeLabel.font = UIFont.boldSystemFont(ofSize: 11)
        scopeLabel.textColor = UIColor(red: 248/255, green: 113/255, blue: 113/255, alpha: 1)

        let titleLabel = UILabel()
        titleLabel.text = "Access Suspended"
        titleLabel.font = UIFont.boldSystemFont(ofSize: 22)
        titleLabel.textColor = .white

        let reasonLabel = UILabel()
        reasonLabel.text = reason
        reasonLabel.font = UIFont.systemFont(ofSize: 14)
        reasonLabel.textColor = UIColor(red: 203/255, green: 213/255, blue: 225/255, alpha: 1)
        reasonLabel.numberOfLines = 0
        reasonLabel.textAlignment = .center

        let expiryLabel = UILabel()
        expiryLabel.text = (isTemporary && !(expiresAt ?? "").isEmpty) ? "Expires: \(expiresAt!)" : "Permanent Suspension"
        expiryLabel.font = UIFont.systemFont(ofSize: 12)
        expiryLabel.textColor = UIColor(red: 252/255, green: 165/255, blue: 165/255, alpha: 1)

        stack.addArrangedSubview(scopeLabel)
        stack.addArrangedSubview(titleLabel)
        stack.addArrangedSubview(reasonLabel)
        stack.addArrangedSubview(expiryLabel)
        overlay.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: overlay.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: overlay.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: overlay.trailingAnchor, constant: -32)
        ])

        view.addSubview(overlay)
        banOverlayView = overlay
    }

    private func clearBanOverlayIfNeeded() {
        guard isDeviceBanned else { return }
        isDeviceBanned = false
        banOverlayView?.removeFromSuperview()
        banOverlayView = nil
        applyPackButtonMode(currentPackButtonMode())
        webView.reload()
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        if let host = navigationAction.request.url?.host?.lowercased(),
           host == "play-protanki.com" || host.hasSuffix(".play-protanki.com") {
            decisionHandler(.allow)
        } else {
            decisionHandler(.cancel)
        }
    }
}
