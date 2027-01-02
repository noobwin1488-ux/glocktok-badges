import UIKit

final class AvatarView: UIView {
    init(size: CGFloat, showBadge: Bool = true) {
        super.init(frame: CGRect(x: 0, y: 0, width: size, height: size))
        translatesAutoresizingMaskIntoConstraints = false
        widthAnchor.constraint(equalToConstant: size).isActive = true
        heightAnchor.constraint(equalToConstant: size).isActive = true
        backgroundColor = .clear
        clipsToBounds = false

        let inset: CGFloat = max(4, size * 0.06)
        let circle = UIView()
        circle.translatesAutoresizingMaskIntoConstraints = false
        circle.backgroundColor = Theme.primaryContainer
        circle.layer.cornerRadius = (size - inset * 2) / 2
        circle.clipsToBounds = true
        addSubview(circle)
        NSLayoutConstraint.activate([
            circle.topAnchor.constraint(equalTo: topAnchor, constant: inset),
            circle.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -inset),
            circle.leadingAnchor.constraint(equalTo: leadingAnchor, constant: inset),
            circle.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -inset)
        ])

        let initial = String((StoreModel.shared.nickname.first ?? "T")).uppercased()
        let glyph = UILabel()
        glyph.translatesAutoresizingMaskIntoConstraints = false
        glyph.text = initial
        glyph.font = UIFont.systemFont(ofSize: size * 0.4, weight: .bold)
        glyph.textColor = Theme.onPrimaryContainer
        glyph.textAlignment = .center
        circle.addSubview(glyph)
        NSLayoutConstraint.activate([
            glyph.centerXAnchor.constraint(equalTo: circle.centerXAnchor),
            glyph.centerYAnchor.constraint(equalTo: circle.centerYAnchor)
        ])

        if let frameImage = bundleImage("frame_glock_tech1") {
            let frameView = UIImageView(image: frameImage)
            frameView.translatesAutoresizingMaskIntoConstraints = false
            frameView.contentMode = .scaleAspectFit
            frameView.isUserInteractionEnabled = false
            addSubview(frameView)
            NSLayoutConstraint.activate([
                frameView.topAnchor.constraint(equalTo: topAnchor, constant: -size * 0.04),
                frameView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: size * 0.04),
                frameView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: -size * 0.04),
                frameView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: size * 0.04)
            ])
        }

        if showBadge, let badgeImage = bundleImage("verified_badge") {
            let badgeSize = size * 0.42
            let badge = UIImageView(image: badgeImage)
            badge.translatesAutoresizingMaskIntoConstraints = false
            badge.contentMode = .scaleAspectFit
            addSubview(badge)
            NSLayoutConstraint.activate([
                badge.widthAnchor.constraint(equalToConstant: badgeSize),
                badge.heightAnchor.constraint(equalToConstant: badgeSize),
                badge.trailingAnchor.constraint(equalTo: trailingAnchor, constant: size * 0.06),
                badge.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -size * 0.02)
            ])
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

final class AccountViewController: UIViewController {
    private let model = StoreModel.shared
    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    var onChange: (() -> Void)?

    private var forceLogin = false
    private var nicknameField: UITextField?
    private var codeField: UITextField?
    private var statusLabel: UILabel?
    private var codeBox: UIView?
    private var codeLabel: UILabel?
    private var badges: [BadgeItem] = []
    private var badgesLoaded = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.bg

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true
        scrollView.showsVerticalScrollIndicator = false
        scrollView.keyboardDismissMode = .interactive
        scrollView.backgroundColor = Theme.bg
        view.addSubview(scrollView)

        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 14),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -28),
            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40)
        ])

        render()
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillChange(_:)),
                                               name: UIResponder.keyboardWillChangeFrameNotification, object: nil)

        model.fetchBadges { [weak self] items in
            guard let self = self else { return }
            self.badges = items
            self.badgesLoaded = true
            if self.model.verified && !self.forceLogin {
                self.renderPreservingScroll()
            }
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func keyboardWillChange(_ note: Notification) {
        guard let frame = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else {
            return
        }
        let converted = view.convert(frame, from: nil)
        let overlap = max(0, view.bounds.maxY - converted.minY)
        scrollView.contentInset.bottom = overlap
        scrollView.verticalScrollIndicatorInsets.bottom = overlap
    }

    private func add(_ view: UIView) {
        stack.addArrangedSubview(view)
    }

    private func render() {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        nicknameField = nil
        codeField = nil
        statusLabel = nil
        codeBox = nil
        codeLabel = nil

        let title = makeLabel("Аккаунт TumanStore", size: 20, weight: .semibold, lines: 1)
        let close = makeSymbolButton("xmark", fallback: "✕") { [weak self] in
            self?.dismissAccount()
        }
        close.accessibilityLabel = "Закрыть"
        add(makeHStack([title, makeFlexSpacer(), close], spacing: 10))
        add(makeSpacer(2))

        if model.verified && !forceLogin {
            buildAccountView()
        } else {
            buildLoginView()
        }
    }

    private func renderPreservingScroll() {
        let offset = scrollView.contentOffset
        render()
        view.layoutIfNeeded()
        let maxY = max(0, scrollView.contentSize.height - scrollView.bounds.height)
        scrollView.setContentOffset(CGPoint(x: 0, y: min(offset.y, maxY)), animated: false)
    }

    private func dismissAccount() {
        dismiss(animated: true) { [weak self] in
            self?.onChange?()
        }
    }

    // MARK: - Login (passwordless code)

    private func buildLoginView() {
        let (card, cardStack) = makeCard(radius: 28)
        cardStack.spacing = 12
        let kicker = makeLabel("TUMA STORE", size: 11, weight: .bold, color: Theme.primary, lines: 1)
        cardStack.addArrangedSubview(kicker)
        cardStack.addArrangedSubview(makeLabel("Вход в аккаунт", size: 20, weight: .bold))
        cardStack.addArrangedSubview(makeLabel(
            "Введите ник в TikTok, нажмите «Получить код в TikTok» — код появится здесь и скопируется в буфер. Введите этот код ниже: аккаунт зарегистрируется сразу, а бейдж «Аккаунт подтверждён» будет выдан автоматически.",
            size: 13, color: Theme.variant))

        let nick = makeField("Ник в TikTok")
        nick.autocapitalizationType = .none
        nick.autocorrectionType = .no
        nick.returnKeyType = .next
        nick.addAction(UIAction { [weak self] _ in self?.codeField?.becomeFirstResponder() }, for: .editingDidEndOnExit)
        nicknameField = nick
        cardStack.addArrangedSubview(nick)

        let code = makeField("Код из TikTok", keyboard: .numberPad)
        code.textContentType = .oneTimeCode
        codeField = code
        cardStack.addArrangedSubview(code)

        let box = UIView()
        box.translatesAutoresizingMaskIntoConstraints = false
        box.backgroundColor = Theme.surfaceHighest
        box.layer.cornerRadius = 16
        box.layer.cornerCurve = .continuous
        let codeText = makeLabel("", size: 28, weight: .bold, color: Theme.primary, lines: 1, align: .center)
        box.addSubview(codeText)
        NSLayoutConstraint.activate([
            codeText.topAnchor.constraint(equalTo: box.topAnchor, constant: 12),
            codeText.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -12),
            codeText.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 12),
            codeText.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -12)
        ])
        box.isHidden = true
        codeLabel = codeText
        codeBox = box
        cardStack.addArrangedSubview(box)

        let status = makeLabel("", size: 13, weight: .medium, color: Theme.primary)
        status.isHidden = true
        statusLabel = status
        cardStack.addArrangedSubview(status)

        let send = makePillButton("Получить код в TikTok", primary: true) { [weak self] in
            self?.onSendCode()
        }
        cardStack.addArrangedSubview(send)
        cardStack.addArrangedSubview(makePillButton("Открыть TikTok", primary: false, height: 44) { [weak self] in
            self?.onOpenTikTok()
        })
        cardStack.addArrangedSubview(makePillButton("Войти", primary: false, height: 46) { [weak self] in
            self?.onLogin()
        })
        let cancel = UIButton(type: .system)
        cancel.translatesAutoresizingMaskIntoConstraints = false
        cancel.setTitle(model.verified ? "Назад к аккаунту" : "Отмена", for: .normal)
        cancel.setTitleColor(Theme.primary, for: .normal)
        cancel.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        cancel.heightAnchor.constraint(equalToConstant: 40).isActive = true
        cancel.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            if self.model.verified {
                self.forceLogin = false
                self.render()
            } else {
                self.dismissAccount()
            }
        }, for: .touchUpInside)
        cardStack.addArrangedSubview(cancel)
        add(card)
        add(makeLabel("Пароль не нужен. Код действует 10 минут. Бейдж и рамка профиля «Золотое затмение» сохраняются на этом устройстве.",
                      size: 12, color: Theme.outline, align: .center))
    }

    private func makeField(_ placeholder: String, keyboard: UIKeyboardType = .default) -> UITextField {
        let field = UITextField()
        field.translatesAutoresizingMaskIntoConstraints = false
        field.backgroundColor = Theme.surfaceHighest
        field.layer.cornerRadius = 14
        field.layer.cornerCurve = .continuous
        field.layer.borderWidth = 1
        field.layer.borderColor = Theme.outlineVariant.cgColor
        field.textColor = Theme.onSurface
        field.tintColor = Theme.primary
        field.font = UIFont.systemFont(ofSize: 15)
        field.keyboardAppearance = .dark
        field.keyboardType = keyboard
        field.autocorrectionType = .no
        field.attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [.foregroundColor: Theme.outline]
        )
        let padding = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 48))
        field.leftView = padding
        field.leftViewMode = .always
        field.heightAnchor.constraint(equalToConstant: 48).isActive = true
        return field
    }

    private func cleanNickname(_ raw: String) -> String {
        var name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while name.hasPrefix("@") {
            name.removeFirst()
            name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return name
    }

    private func validNickname(_ name: String) -> Bool {
        if name.isEmpty || name.count > 32 { return false }
        return name.range(of: "^[\\p{L}\\p{N}._-]+$", options: .regularExpression) != nil
    }

    private func setStatus(_ text: String, error: Bool = false) {
        statusLabel?.text = text
        statusLabel?.textColor = error ? Theme.error : Theme.primary
        statusLabel?.isHidden = text.isEmpty
    }

    private func onSendCode() {
        let name = cleanNickname(nicknameField?.text ?? "")
        if name.isEmpty {
            setStatus("Введите ник в TikTok.", error: true)
            nicknameField?.becomeFirstResponder()
            return
        }
        if !validNickname(name) {
            setStatus("Ник: буквы, цифры, точка, дефис или _ (до 32 символов).", error: true)
            nicknameField?.becomeFirstResponder()
            return
        }
        let code = String(format: "%06d", Int.random(in: 0..<1000000))
        model.pendingCode = code
        model.pendingUntil = Date().timeIntervalSince1970 + 600
        UIPasteboard.general.string = code
        codeLabel?.text = code
        codeBox?.isHidden = false
        setStatus("Код \(code) скопирован в буфер. Откройте TikTok, затем вернитесь и введите код ниже.")
        codeField?.becomeFirstResponder()
    }

    private func onOpenTikTok() {
        let schemes = ["snssdk1233://", "tiktok://", "musical_ly://"]
        for scheme in schemes {
            if let url = URL(string: scheme), UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
                return
            }
        }
        setStatus("TikTok не установлен. Установите Femboytt из карточки магазина.", error: true)
    }

    private func onLogin() {
        let name = cleanNickname(nicknameField?.text ?? "")
        let code = (codeField?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            setStatus("Введите ник в TikTok.", error: true)
            nicknameField?.becomeFirstResponder()
            return
        }
        if !validNickname(name) {
            setStatus("Ник: буквы, цифры, точка, дефис или _ (до 32 символов).", error: true)
            nicknameField?.becomeFirstResponder()
            return
        }
        if code.isEmpty {
            setStatus("Введите код, который показал TikTok.", error: true)
            codeField?.becomeFirstResponder()
            return
        }
        let pending = model.pendingCode
        let until = model.pendingUntil
        if pending.isEmpty || until < Date().timeIntervalSince1970 {
            setStatus("Код устарел. Нажмите «Получить код в TikTok» ещё раз.", error: true)
            return
        }
        if pending != code {
            setStatus("Неверный код. Посмотрите код в табличке TikTok.", error: true)
            codeField?.becomeFirstResponder()
            return
        }
        model.nickname = name
        model.pendingCode = ""
        model.pendingUntil = 0
        forceLogin = false
        view.endEditing(true)
        let alert = UIAlertController(title: "Аккаунт зарегистрирован",
                                      message: "Бейдж подтверждённого аккаунта выдан!",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Понятно", style: .default) { [weak self] _ in
            guard let self = self else { return }
            self.onChange?()
            self.render()
            self.scrollView.setContentOffset(.zero, animated: false)
        })
        present(alert, animated: true)
    }

    // MARK: - Verified account view

    private func buildAccountView() {
        let (card, cardStack) = makeCard(radius: 28)
        cardStack.spacing = 12
        cardStack.alignment = .fill
        cardStack.addArrangedSubview(makeHStack([makeFlexSpacer(), AvatarView(size: 108), makeFlexSpacer()], spacing: 0))
        let nick = makeLabel("@\(model.nickname)", size: 22, weight: .bold, lines: 1, align: .center)
        cardStack.addArrangedSubview(nick)

        let badgeLabel = makeLabel("✓ Аккаунт подтверждён", size: 13, weight: .semibold, color: Theme.green, lines: 1)
        let badgePill = UIView()
        badgePill.translatesAutoresizingMaskIntoConstraints = false
        badgePill.backgroundColor = Theme.greenBg
        badgePill.layer.cornerRadius = 16
        badgePill.layer.cornerCurve = .continuous
        badgePill.addSubview(badgeLabel)
        NSLayoutConstraint.activate([
            badgeLabel.topAnchor.constraint(equalTo: badgePill.topAnchor, constant: 7),
            badgeLabel.bottomAnchor.constraint(equalTo: badgePill.bottomAnchor, constant: -7),
            badgeLabel.leadingAnchor.constraint(equalTo: badgePill.leadingAnchor, constant: 14),
            badgeLabel.trailingAnchor.constraint(equalTo: badgePill.trailingAnchor, constant: -14)
        ])
        cardStack.addArrangedSubview(makeHStack([makeFlexSpacer(), badgePill, makeFlexSpacer()], spacing: 0))
        cardStack.addArrangedSubview(makeLabel("Аккаунт подтверждён · рамка: «Золотое затмение».",
                                               size: 13, color: Theme.variant, align: .center))

        cardStack.addArrangedSubview(makePillButton("Сменить аккаунт", primary: false, height: 46) { [weak self] in
            guard let self = self else { return }
            self.forceLogin = true
            self.render()
            self.scrollView.setContentOffset(.zero, animated: false)
        })
        let logout = makePillButton("Выйти из аккаунта", primary: false, height: 46) { [weak self] in
            guard let self = self else { return }
            self.model.logout()
            self.forceLogin = false
            self.onChange?()
            self.render()
        }
        logout.setTitleColor(Theme.error, for: .normal)
        cardStack.addArrangedSubview(logout)
        add(card)

        add(makeSection("Бейджи аккаунта"))
        let (badgeCard, badgeStack) = makeCard(radius: 20)
        badgeStack.addArrangedSubview(makeLabel("Нажми на бейдж, чтобы посмотреть, что он значит.",
                                                size: 12.5, color: Theme.variant))
        badgeStack.addArrangedSubview(makeOwnBadgeRow())
        if badgesLoaded {
            for item in badges {
                badgeStack.addArrangedSubview(makeSpacer(4))
                badgeStack.addArrangedSubview(makeBadgeRow(item))
            }
            if badges.isEmpty {
                badgeStack.addArrangedSubview(makeLabel("У аккаунта пока нет других бейджей.",
                                                        size: 12.5, color: Theme.variant))
            }
        } else {
            badgeStack.addArrangedSubview(makeLabel("Загружаю остальные бейджи…", size: 12.5, color: Theme.variant))
        }
        add(badgeCard)
    }

    private func makeOwnBadgeRow() -> UIView {
        let imageView = UIImageView(image: bundleImage("verified_badge") ?? UIImage(systemName: "checkmark.seal.fill"))
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = Theme.primary
        imageView.widthAnchor.constraint(equalToConstant: 42).isActive = true
        imageView.heightAnchor.constraint(equalToConstant: 42).isActive = true
        let title = makeLabel("Подтверждённый аккаунт", size: 14.5, weight: .semibold)
        let text = makeLabel(
            "Аккаунт @\(model.nickname) зарегистрирован в TumanStore. Бейдж с облачком и луной выдаётся автоматически каждому аккаунту сразу после ввода кода из TikTok.",
            size: 12.5, color: Theme.variant)
        let texts = makeVStack([title, text], spacing: 2)
        let row = makeHStack([imageView, texts], spacing: 12, alignment: .top)
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.backgroundColor = Theme.surfaceHighest
        container.layer.cornerRadius = 16
        container.layer.cornerCurve = .continuous
        container.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -12),
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12)
        ])
        return container
    }

    private func makeBadgeRow(_ item: BadgeItem) -> UIView {
        let dot = UIView()
        dot.translatesAutoresizingMaskIntoConstraints = false
        dot.backgroundColor = UIColor(hex: UInt32(item.colour, radix: 16) ?? 0xB388FF)
        dot.layer.cornerRadius = 9
        dot.widthAnchor.constraint(equalToConstant: 18).isActive = true
        dot.heightAnchor.constraint(equalToConstant: 18).isActive = true
        let title = makeLabel(item.title, size: 14, weight: .semibold)
        let text = makeLabel(item.text, size: 12.5, color: Theme.variant)
        let texts = makeVStack([title, text], spacing: 2)
        let row = makeHStack([dot, texts], spacing: 12, alignment: .top)
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.backgroundColor = Theme.surfaceHighest
        container.layer.cornerRadius = 16
        container.layer.cornerCurve = .continuous
        container.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: container.topAnchor, constant: 11),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -11),
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12)
        ])
        return container
    }
}
