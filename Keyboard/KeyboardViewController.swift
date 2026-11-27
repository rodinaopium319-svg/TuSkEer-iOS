import UIKit

final class KeyboardViewController: UIInputViewController {
    private enum RunState { case idle, running, pausePending, paused, waitingSend }

    private var settings = TSettings.load()
    private var state: RunState = .idle { didSet { updateStatus() } }
    private var sentences: [String] = []
    private var index = 0
    private var task: Task<Void, Never>?
    private var tapBuffer = ""

    private var layer = 0 // 0 arabic, 1 numbers, 2 english
    private let status = UILabel()
    private let toggleButton = UIButton(type: .system)
    private let stopButton = UIButton(type: .system)
    private let rowsStack = UIStackView()
    private var keyButtons: [String: UIButton] = [:]
    private var globeButton: UIButton?
    private var returnButton: UIButton?

    private let arabic = ["ضصثقفغعهخحج", "شسيبلاتنمكط", "ئءؤرىةوزظ"]
    private let numbers = ["1234567890", "-/:;()$&@\"", ".,?!'،؟"]
    private let english = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.82, green: 0.83, blue: 0.85, alpha: 1)
        let h = view.heightAnchor.constraint(equalToConstant: 291)
        h.priority = .defaultHigh
        h.isActive = true
        buildUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        settings = TSettings.load()
        updateStatus()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // The keyboard process is only reliable while it is on screen.
        task?.cancel()
        if state == .running || state == .pausePending || state == .waitingSend { state = .paused }
    }

    override func textDidChange(_ textInput: UITextInput?) {
        returnButton?.setTitle(returnTitle(), for: .normal)
    }

    // MARK: UI

    private func buildUI() {
        view.subviews.forEach { $0.removeFromSuperview() }
        keyButtons = [:]

        status.font = .systemFont(ofSize: 13, weight: .medium)
        status.textColor = .darkGray
        status.textAlignment = .center
        toggleButton.setTitle("▶︎", for: .normal)
        toggleButton.addTarget(self, action: #selector(toggleRun), for: .touchUpInside)
        stopButton.setTitle("■", for: .normal)
        stopButton.addTarget(self, action: #selector(stopRun), for: .touchUpInside)
        let bar = UIStackView(arrangedSubviews: [stopButton, status, toggleButton])
        bar.axis = .horizontal
        bar.distribution = .fill
        stopButton.widthAnchor.constraint(equalToConstant: 44).isActive = true
        toggleButton.widthAnchor.constraint(equalToConstant: 44).isActive = true

        rowsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        rowsStack.axis = .vertical
        rowsStack.spacing = 11
        rowsStack.distribution = .fillEqually
        let rows = layer == 0 ? arabic : (layer == 1 ? numbers : english)
        for (i, r) in rows.enumerated() {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 6
            row.distribution = .fillEqually
            row.semanticContentAttribute = .forceLeftToRight
            for ch in r { row.addArrangedSubview(makeKey(String(ch))) }
            if i == 2 {
                let del = makeSpecial("⌫", #selector(deleteTapped))
                row.addArrangedSubview(del)
            }
            rowsStack.addArrangedSubview(row)
        }
        // bottom row
        let bottom = UIStackView()
        bottom.axis = .horizontal
        bottom.spacing = 6
        bottom.semanticContentAttribute = .forceLeftToRight
        let layerKey = makeSpecial(layer == 0 ? "123" : "ا", #selector(layerTapped))
        let globe = makeSpecial("🌐", nil)
        globe.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        globeButton = globe
        let langKey = makeSpecial("EN", #selector(langTapped))
        let space = makeKey(" ", title: "مسافة")
        let ret = makeSpecial(returnTitle(), #selector(returnTapped))
        returnButton = ret
        ret.backgroundColor = UIColor.systemBlue
        ret.setTitleColor(.white, for: .normal)
        [layerKey, globe, langKey, space, ret].forEach { bottom.addArrangedSubview($0) }
        layerKey.widthAnchor.constraint(equalToConstant: 48).isActive = true
        globe.widthAnchor.constraint(equalToConstant: 40).isActive = true
        langKey.widthAnchor.constraint(equalToConstant: 40).isActive = true
        ret.widthAnchor.constraint(equalToConstant: 80).isActive = true
        rowsStack.addArrangedSubview(bottom)

        let main = UIStackView(arrangedSubviews: [bar, rowsStack])
        main.axis = .vertical
        main.spacing = 4
        main.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(main)
        NSLayoutConstraint.activate([
            main.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            main.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 3),
            main.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -3),
            main.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -6),
            bar.heightAnchor.constraint(equalToConstant: 28)
        ])
        updateStatus()
    }

    private func styleKey(_ b: UIButton, special: Bool) {
        b.backgroundColor = special ? UIColor(red: 0.68, green: 0.70, blue: 0.74, alpha: 1) : .white
        b.setTitleColor(.black, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: special ? 16 : 23)
        b.layer.cornerRadius = 5
        b.layer.shadowColor = UIColor(white: 0.54, alpha: 1).cgColor
        b.layer.shadowOffset = CGSize(width: 0, height: 1)
        b.layer.shadowOpacity = 1
        b.layer.shadowRadius = 0
    }

    private func makeKey(_ ch: String, title: String? = nil) -> UIButton {
        let b = UIButton(type: .custom)
        b.setTitle(title ?? ch, for: .normal)
        if title != nil { b.titleLabel?.font = .systemFont(ofSize: 15) }
        styleKey(b, special: false)
        if title != nil { b.titleLabel?.font = .systemFont(ofSize: 15) }
        b.accessibilityIdentifier = ch
        b.addTarget(self, action: #selector(keyTapped(_:)), for: .touchUpInside)
        keyButtons[ch] = b
        return b
    }

    private func makeSpecial(_ title: String, _ action: Selector?) -> UIButton {
        let b = UIButton(type: .custom)
        b.setTitle(title, for: .normal)
        styleKey(b, special: true)
        if let a = action { b.addTarget(self, action: a, for: .touchUpInside) }
        return b
    }

    private func returnTitle() -> String {
        switch textDocumentProxy.returnKeyType {
        case .send: return "إرسال"
        case .go: return "اذهب"
        case .search: return "بحث"
        default: return "↵"
        }
    }

    private func updateStatus() {
        let total = sentences.count
        switch state {
        case .idle: status.text = "جاهز · \(settings.sentences.count) جملة"; toggleButton.setTitle("▶︎", for: .normal)
        case .running: status.text = "يكتب \(min(index + 1, total))/\(total)"; toggleButton.setTitle("⏸", for: .normal)
        case .pausePending: status.text = "سيتوقف بعد الجملة"; toggleButton.setTitle("⏸", for: .normal)
        case .paused: status.text = "متوقف \(index + 1)/\(total)"; toggleButton.setTitle("▶︎", for: .normal)
        case .waitingSend: status.text = "اضغط ارسال في التطبيق"; toggleButton.setTitle("⏸", for: .normal)
        }
    }

    // MARK: Key handling

    @objc private func keyTapped(_ b: UIButton) {
        guard let ch = b.accessibilityIdentifier else { return }
        textDocumentProxy.insertText(ch)
        tapBuffer.append(ch)
        let trig = settings.trigger
        if tapBuffer.count > 40 { tapBuffer = String(tapBuffer.suffix(40)) }
        if !trig.isEmpty, tapBuffer.hasSuffix(trig) {
            // Swallow the trigger word: remove what was just typed, then toggle.
            for _ in 0..<trig.count { textDocumentProxy.deleteBackward() }
            tapBuffer = ""
            toggleRun()
        }
    }

    @objc private func deleteTapped() {
        textDocumentProxy.deleteBackward()
        if !tapBuffer.isEmpty { tapBuffer.removeLast() }
    }

    @objc private func returnTapped() { textDocumentProxy.insertText("\n"); tapBuffer = "" }

    @objc private func layerTapped() { layer = layer == 0 ? 1 : 0; buildUI() }
    @objc private func langTapped() { layer = layer == 2 ? 0 : 2; buildUI() }

    private func flash(_ ch: String) {
        guard let b = keyButtons[ch] else { return }
        let old = b.backgroundColor
        b.backgroundColor = UIColor(white: 0.85, alpha: 1)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { b.backgroundColor = old }
    }

    // MARK: Run control (same idea as the Windows scheduler: pause only at a sentence boundary)

    @objc private func toggleRun() {
        switch state {
        case .idle:
            settings = TSettings.load()
            sentences = settings.sentences
            index = 0
            guard !sentences.isEmpty else { status.text = "افتح التطبيق وضع اسكريبت"; return }
            start()
        case .paused:
            settings = TSettings.load()
            sentences = settings.sentences
            if index >= sentences.count { index = 0 }
            guard !sentences.isEmpty else { return }
            start()
        case .running, .waitingSend:
            state = .pausePending
        case .pausePending:
            state = .running // cancel the pending pause
        }
    }

    @objc private func stopRun() {
        task?.cancel()
        state = .idle
        index = 0
    }

    private func start() {
        state = .running
        task = Task { @MainActor [weak self] in await self?.runLoop() }
    }

    private func pause(ms: Int) async {
        if ms <= 0 { await Task.yield(); return }
        try? await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000)
    }

    private func runLoop() async {
        while index < sentences.count, !Task.isCancelled {
            await type(sentences[index])
            if Task.isCancelled { return }
            await finishSentence()
            if Task.isCancelled { return }
            index += 1
            if state == .pausePending { state = .paused; return }
            if state == .waitingSend { state = .running }
            updateStatus()
            await pause(ms: settings.betweenMs)
        }
        if !Task.isCancelled { state = .idle; index = 0 }
    }

    private func type(_ sentence: String) async {
        let chars = Array(sentence) // Character = grapheme cluster, so Arabic marks and emoji stay whole
        var i = 0
        while i < chars.count, !Task.isCancelled {
            settings.delayMs = TSettings.load().delayMs // live speed changes from the app
            if settings.repeatEnabled {
                var j = i + 1
                while j < chars.count, chars[j] == chars[i] { j += 1 }
                if j - i >= settings.repeatThreshold {
                    textDocumentProxy.insertText(String(chars[i..<j].map { String($0) }.joined()))
                    i = j
                    if i < chars.count { await pause(ms: settings.delayMs) }
                    continue
                }
            }
            let c = String(chars[i])
            flash(c)
            textDocumentProxy.insertText(c)
            i += 1
            if i < chars.count { await pause(ms: settings.delayMs) }
        }
    }

    private func finishSentence() async {
        if settings.appendEnabled, !settings.appendText.isEmpty {
            textDocumentProxy.insertText(settings.appendText)
        }
        if settings.autoSend { textDocumentProxy.insertText("\n") }
        await pause(ms: 700)
        if Task.isCancelled { return }
        if textDocumentProxy.hasText {
            // Return did not send (host treats it as a newline). Undo it and wait for the user to tap Send.
            if settings.autoSend { textDocumentProxy.deleteBackward() }
            let prev = state
            state = .waitingSend
            while textDocumentProxy.hasText, !Task.isCancelled { await pause(ms: 150) }
            if state == .waitingSend { state = prev == .pausePending ? .pausePending : .running }
        }
    }
}
