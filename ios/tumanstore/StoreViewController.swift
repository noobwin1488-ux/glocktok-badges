import UIKit

final class StoreViewController: UIViewController, StoreDownloaderDelegate {
    enum Screen {
        case home
        case detail
        case settings
    }

    private let model = StoreModel.shared
    private let downloader = StoreDownloader.shared

    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private var screen: Screen = .home
    private var changelogExpanded = false
    private var tapLinks: [ObjectIdentifier: URL] = [:]

    // Detail screen dynamic controls
    private var detailProgressCard: UIView?
    private var detailProgressBar: UIProgressView?
    private var detailStageLabel: UILabel?
    private var detailPercentLabel: UILabel?
    private var detailInfoLabel: UILabel?
    private var detailDownloadButton: UIButton?
    private var detailSecondaryButton: UIButton?
    private var detailStatusLabel: UILabel?

    // Home dynamic controls
    private var homeVersionLabel: UILabel?
    private var homeSummaryLabel: UILabel?

    // Settings dynamic controls
    private var settingsStatusLabel: UILabel?
    private var settingsNotesLabel: UILabel?
    private var settingsDiagLabel: UILabel?
    private var settingsUpdateButton: UIButton?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.bg
        downloader.delegate = self

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true
        scrollView.showsVerticalScrollIndicator = false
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
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 18),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -28),
            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40)
        ])

        render()
        model.refreshManifest { [weak self] ok in
            guard let self = self else { return }
            if !ok {
                self.model.lastError = "Не удалось проверить обновления"
            }
            self.refreshDynamicUI()
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshDynamicUI()
    }

    private func gap(_ height: CGFloat) {
        stack.addArrangedSubview(makeSpacer(model.compactUI ? height * 0.7 : height))
    }

    private func add(_ view: UIView) {
        stack.addArrangedSubview(view)
    }

    private func render() {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        detailProgressCard = nil
        detailProgressBar = nil
        detailStageLabel = nil
        detailPercentLabel = nil
        detailInfoLabel = nil
        detailDownloadButton = nil
        detailSecondaryButton = nil
        detailStatusLabel = nil
        homeVersionLabel = nil
        homeSummaryLabel = nil
        settingsStatusLabel = nil
        settingsNotesLabel = nil
        settingsDiagLabel = nil
        settingsUpdateButton = nil
        stack.spacing = model.compactUI ? 10 : 14

        switch screen {
        case .home:
            buildHome()
        case .detail:
            buildDetail()
        case .settings:
            buildSettings()
        }
        refreshDynamicUI()
    }

    private func reloadPreservingScroll() {
        let offset = scrollView.contentOffset
        render()
        view.layoutIfNeeded()
        let maxY = max(0, scrollView.contentSize.height - scrollView.bounds.height)
        scrollView.setContentOffset(CGPoint(x: 0, y: min(offset.y, maxY)), animated: false)
    }

    private func switchTo(_ next: Screen) {
        screen = next
        render()
        scrollView.setContentOffset(.zero, animated: false)
        view.layoutIfNeeded()
    }

    // MARK: - Home

    private func buildHome() {
        let accountButton = makeSymbolButton("person.crop.circle", fallback: "👤") { [weak self] in
            self?.openAccount()
        }
        accountButton.accessibilityLabel = "Аккаунт TumanStore"
        let settingsButton = makeSymbolButton("gearshape.fill", fallback: "⚙") { [weak self] in
            self?.switchTo(.settings)
        }
        settingsButton.accessibilityLabel = "Настройки TumanStore"

        let title = makeLabel("TumanStore", size: 28, weight: .bold, lines: 1)
        let subtitle = makeLabel("Магазин приложений · Femboytt", size: 13, weight: .medium,
                                 color: Theme.variant, lines: 1)
        let titles = makeVStack([title, subtitle], spacing: 2)
        let header = makeHStack([titles, makeFlexSpacer(), accountButton, settingsButton], spacing: 10)
        add(header)
        gap(4)

        if model.verified {
            add(verifiedStrip())
        } else {
            add(loginPromptCard())
        }
        gap(4)

        add(makeSection("Приложения"))
        add(femboyttCard())
        add(otherAppCard(name: "Гирлянда для бара",
                         desc: "Светящиеся лампочки поверх нижней панели.",
                         link: URL(string: "https://t.me/perekupGLOCK")))
        add(otherAppCard(name: "Переливающиеся ники",
                         desc: "12 градиентных ников, выдаются через badges.json.",
                         link: URL(string: "https://raw.githubusercontent.com/noobwin1488-ux/glocktok-badges/main/badges.json")))
        gap(4)
        let footer = makeLabel("TumanStore \(StoreModel.appVersion) · iOS\nFemboytt для iOS · @glock_tech1",
                               size: 12, color: Theme.outline, align: .center)
        add(footer)
    }

    private func loginPromptCard() -> UIView {
        let (card, cardStack) = makeCard(radius: 24)
        cardStack.addArrangedSubview(makeLabel("Вход без пароля", size: 18, weight: .bold))
        cardStack.addArrangedSubview(makeLabel(
            "Укажите ник в TikTok, получите код и введите его в магазине. Пароль не нужен — бейдж «Аккаунт подтверждён» выдаётся сразу после ввода кода.",
            size: 13, color: Theme.variant))
        let button = makePillButton("Войти по коду", primary: true) { [weak self] in
            self?.openAccount()
        }
        cardStack.addArrangedSubview(button)
        return card
    }

    private func verifiedStrip() -> UIView {
        let (card, cardStack) = makeCard(radius: 24,
                                         padding: UIEdgeInsets(top: 13, left: 13, bottom: 13, right: 14))
        let avatar = AvatarView(size: 58)
        let nick = makeLabel("Подтверждённый аккаунт @\(model.nickname)", size: 15, weight: .semibold)
        let sub = makeLabel("Рамка профиля: «Золотое затмение»", size: 12, color: Theme.variant)
        let texts = makeVStack([nick, sub], spacing: 3)
        let arrow = makeLabel("›", size: 22, weight: .medium, color: Theme.primary, lines: 1)
        let row = makeHStack([avatar, texts, makeFlexSpacer(), arrow], spacing: 12)
        cardStack.addArrangedSubview(row)
        card.isUserInteractionEnabled = true
        card.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(onAccountTap)))
        return card
    }

    private func femboyttCard() -> UIView {
        let (card, cardStack) = makeCard(radius: 26,
                                         padding: UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 14))
        let icon = makeAppIconView(62)
        let name = makeLabel("Femboytt", size: 22, weight: .bold, lines: 1)
        let subtitle = makeLabel("Мод TikTok \(model.manifest.tiktokVersion) · iOS", size: 12.5, color: Theme.variant)
        let version = makeLabel("Версия \(model.manifest.version) · \(model.manifest.channel)",
                                size: 12.5, weight: .medium, color: Theme.primary)
        homeVersionLabel = version
        let titles = makeVStack([name, subtitle, version], spacing: 2)
        let arrow = makeLabel("›", size: 24, weight: .medium, color: Theme.primary, lines: 1)
        let row = makeHStack([icon, titles, arrow], spacing: 14)
        cardStack.addArrangedSubview(row)
        cardStack.spacing = 10
        let summary = makeLabel("", size: 12.5, color: Theme.variant)
        homeSummaryLabel = summary
        cardStack.addArrangedSubview(summary)
        card.isUserInteractionEnabled = true
        card.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(onOpenDetail)))
        return card
    }

    private func otherAppCard(name: String, desc: String, link: URL?) -> UIView {
        let (card, cardStack) = makeCard(radius: 22,
                                         padding: UIEdgeInsets(top: 14, left: 14, bottom: 14, right: 14))
        let badge = UIView()
        badge.translatesAutoresizingMaskIntoConstraints = false
        badge.backgroundColor = Theme.surfaceHighest
        badge.layer.cornerRadius = 15
        badge.layer.cornerCurve = .continuous
        badge.widthAnchor.constraint(equalToConstant: 48).isActive = true
        badge.heightAnchor.constraint(equalToConstant: 48).isActive = true
        let symbol = makeLabel(name.hasPrefix("Гирлянда") ? "✦" : "✧", size: 20, weight: .semibold,
                               color: Theme.primary, lines: 1, align: .center)
        badge.addSubview(symbol)
        NSLayoutConstraint.activate([
            symbol.centerXAnchor.constraint(equalTo: badge.centerXAnchor),
            symbol.centerYAnchor.constraint(equalTo: badge.centerYAnchor)
        ])
        let title = makeLabel(name, size: 16, weight: .semibold, lines: 1)
        let sub = makeLabel(desc, size: 12.5, color: Theme.variant)
        let texts = makeVStack([title, sub], spacing: 2)
        let arrow = makeLabel("›", size: 22, weight: .medium, color: Theme.primary, lines: 1)
        let row = makeHStack([badge, texts, arrow], spacing: 12)
        cardStack.addArrangedSubview(row)
        card.isUserInteractionEnabled = true
        let tap = UITapGestureRecognizer(target: self, action: #selector(onLinkTap(_:)))
        if let link = link {
            tapLinks[ObjectIdentifier(tap)] = link
        }
        card.addGestureRecognizer(tap)
        return card
    }

    // MARK: - Detail

    private func buildDetail() {
        let back = makeSymbolButton("chevron.left", fallback: "←") { [weak self] in
            self?.switchTo(.home)
        }
        back.accessibilityLabel = "Назад"
        let title = makeLabel("Femboytt", size: 20, weight: .semibold, lines: 1)
        add(makeHStack([back, title], spacing: 12))
        gap(2)

        let icon = makeAppIconView(78)
        let name = makeLabel("Femboytt", size: 25, weight: .bold, lines: 1)
        let subtitle = makeLabel("Мод TikTok \(model.manifest.tiktokVersion)", size: 13, weight: .medium,
                                 color: Theme.variant)
        let chips = makeHStack([
            makeChip("v\(model.manifest.version)", bg: Theme.primaryContainer, fg: Theme.onPrimaryContainer),
            makeChip(model.manifest.channel, bg: Theme.tertiaryContainer, fg: Theme.onSurface),
            makeChip("iOS IPA", bg: Theme.secondaryContainer, fg: Theme.onSecondaryContainer),
            makeFlexSpacer()
        ], spacing: 6)
        let texts = makeVStack([name, subtitle, chips], spacing: 6)
        let heroRow = makeHStack([icon, texts], spacing: 14, alignment: .top)
        let (hero, heroStack) = makeCard(radius: 26,
                                         padding: UIEdgeInsets(top: 18, left: 18, bottom: 18, right: 18))
        heroStack.addArrangedSubview(heroRow)
        add(hero)
        gap(0)

        // Progress panel
        let (progressCard, progressStack) = makeCard(radius: 20,
                                                     padding: UIEdgeInsets(top: 14, left: 16, bottom: 14, right: 16))
        progressStack.spacing = 7
        let stageLabel = makeLabel("Скачивание Femboytt", size: 13, weight: .semibold, color: Theme.primary)
        let percentLabel = makeLabel("0%", size: 13, weight: .semibold, color: Theme.primary,
                                     lines: 1, align: .right)
        percentLabel.setContentHuggingPriority(.required, for: .horizontal)
        let topRow = makeHStack([stageLabel, makeFlexSpacer(), percentLabel], spacing: 8)
        let bar = UIProgressView(progressViewStyle: .default)
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.trackTintColor = Theme.outlineVariant
        bar.progressTintColor = Theme.primary
        bar.layer.cornerRadius = 4
        bar.clipsToBounds = true
        bar.heightAnchor.constraint(equalToConstant: 8).isActive = true
        let infoLabel = makeLabel("", size: 12, color: Theme.variant)
        progressStack.addArrangedSubview(topRow)
        progressStack.addArrangedSubview(bar)
        progressStack.addArrangedSubview(infoLabel)
        detailProgressCard = progressCard
        detailProgressBar = bar
        detailStageLabel = stageLabel
        detailPercentLabel = percentLabel
        detailInfoLabel = infoLabel
        add(progressCard)

        let downloadButton = makePillButton("Скачать", primary: true, height: 52) { [weak self] in
            self?.onDownloadTapped()
        }
        downloadButton.accessibilityLabel = "Скачать или обновить Femboytt"
        detailDownloadButton = downloadButton
        add(downloadButton)

        let secondary = makePillButton("Скачать заново", primary: false, height: 46) { [weak self] in
            self?.onSecondaryTapped()
        }
        secondary.accessibilityLabel = "Дополнительное действие с IPA"
        detailSecondaryButton = secondary
        add(secondary)
        gap(0)

        add(makeSection("Версия"))
        let (versionCard, versionStack) = makeCard(radius: 20)
        let status = makeLabel("Проверяю последнюю версию…", size: 14, weight: .semibold, color: Theme.primary)
        detailStatusLabel = status
        let statusSub = makeLabel("Канал: \(model.manifest.channel) · установка через TrollStore, ESign, Sideloadly или AltStore",
                                  size: 12.5, color: Theme.variant)
        versionStack.addArrangedSubview(status)
        versionStack.addArrangedSubview(statusSub)
        add(versionCard)

        add(makeSection("Описание"))
        let (descCard, descStack) = makeCard(radius: 20)
        let desc = makeLabel(model.manifest.description, size: 14, color: Theme.variant)
        let spacing = NSMutableParagraphStyle()
        spacing.lineSpacing = 3
        desc.attributedText = NSAttributedString(
            string: model.manifest.description,
            attributes: [
                .font: UIFont.systemFont(ofSize: 14),
                .foregroundColor: Theme.variant,
                .paragraphStyle: spacing
            ])
        descStack.addArrangedSubview(desc)
        add(descCard)

        add(makeSection("Что нового"))
        let (notesCard, notesStack) = makeCard(radius: 20)
        let notes = makeLabel(model.manifest.notes, size: 14, color: Theme.variant)
        notesStack.addArrangedSubview(notes)
        add(notesCard)

        add(makeSection("Журнал изменений"))
        let (logCard, logStack) = makeCard(radius: 20)
        let entries = model.manifest.changelog
        let limit = changelogExpanded ? entries.size : min(3, entries.count)
        for i in 0..<limit {
            let entry = entries[i]
            var label = entry.version
            if !entry.channel.isEmpty {
                label = label.isEmpty ? entry.channel : "\(label) · \(entry.channel)"
            }
            let v = makeLabel(label, size: 14, weight: .semibold, color: Theme.primary)
            let t = makeLabel(entry.notes, size: 13.5, color: Theme.variant)
            let entryStack = makeVStack([v, t], spacing: 3)
            logStack.addArrangedSubview(entryStack)
            if i < limit - 1 {
                logStack.addArrangedSubview(makeSpacer(6))
            }
        }
        if entries.count > 3 {
            logStack.addArrangedSubview(makeSpacer(4))
            let toggle = makePillButton(changelogExpanded ? "Свернуть журнал" : "Показать все (\(entries.count))",
                                        primary: false, height: 42) { [weak self] in
                guard let self = self else { return }
                self.changelogExpanded = !self.changelogExpanded
                self.reloadPreservingScroll()
            }
            logStack.addArrangedSubview(toggle)
        }
        add(logCard)

        add(makeSection("Разработчик"))
        let (devCard, devStack) = makeCard(radius: 20,
                                           padding: UIEdgeInsets(top: 14, left: 14, bottom: 14, right: 14))
        let avatar = UIView()
        avatar.translatesAutoresizingMaskIntoConstraints = false
        avatar.backgroundColor = Theme.primaryContainer
        avatar.layer.cornerRadius = 23
        avatar.widthAnchor.constraint(equalToConstant: 46).isActive = true
        avatar.heightAnchor.constraint(equalToConstant: 46).isActive = true
        let g = makeLabel("G", size: 18, weight: .semibold, color: Theme.onPrimaryContainer,
                          lines: 1, align: .center)
        avatar.addSubview(g)
        NSLayoutConstraint.activate([
            g.centerXAnchor.constraint(equalTo: avatar.centerXAnchor),
            g.centerYAnchor.constraint(equalTo: avatar.centerYAnchor)
        ])
        let devName = makeLabel("@glock_tech1", size: 15, weight: .semibold)
        let devRole = makeLabel("Разработчик Femboytt · Telegram t.me/perekupGLOCK", size: 12.5, color: Theme.variant)
        let devTexts = makeVStack([devName, devRole], spacing: 2)
        let devArrow = makeLabel("›", size: 22, weight: .medium, color: Theme.primary, lines: 1)
        let devRow = makeHStack([avatar, devTexts, devArrow], spacing: 12)
        devStack.addArrangedSubview(devRow)
        devCard.isUserInteractionEnabled = true
        let devTap = UITapGestureRecognizer(target: self, action: #selector(onLinkTap(_:)))
        tapLinks[ObjectIdentifier(devTap)] = StoreModel.telegramURL
        devCard.addGestureRecognizer(devTap)
        add(devCard)
    }

    private func fileIsCurrent() -> Bool {
        return model.downloadedFileURL != nil && model.downloadedVersion == model.manifest.version
    }

    private func updateDetailDynamic() {
        guard let progressCard = detailProgressCard else { return }
        let active = downloader.isDownloading || downloader.resumeData != nil
            || downloader.progress > 0 || !downloader.stage.isEmpty
        progressCard.isHidden = !active
        if active {
            detailProgressBar?.setProgress(Float(downloader.progress), animated: false)
            detailPercentLabel?.text = "\(Int((downloader.progress * 100).rounded()))%"
            if downloader.isDownloading {
                detailStageLabel?.text = "Скачивание Femboytt"
                let got = formatBytes(downloader.downloadedBytes)
                let total = downloader.totalBytes > 0 ? formatBytes(downloader.totalBytes) : "…"
                var parts = ["\(got) / \(total)", formatSpeed(downloader.speedBps)]
                if downloader.totalBytes > 0 && downloader.downloadedBytes < downloader.totalBytes && downloader.speedBps > 0 {
                    let remain = Double(downloader.totalBytes - downloader.downloadedBytes) / downloader.speedBps
                    parts.append("осталось \(formatETA(remain))")
                }
                detailInfoLabel?.text = parts.joined(separator: " · ")
                detailInfoLabel?.textColor = Theme.variant
            } else if !downloader.errorText.isEmpty {
                detailStageLabel?.text = downloader.stage.isEmpty ? "Ошибка загрузки" : downloader.stage
                detailInfoLabel?.text = downloader.errorText
                detailInfoLabel?.textColor = Theme.error
            } else {
                detailStageLabel?.text = downloader.stage.isEmpty ? "Загрузка" : downloader.stage
                detailInfoLabel?.text = downloader.message
                detailInfoLabel?.textColor = Theme.variant
            }
        }

        if let status = detailStatusLabel {
            status.text = detailStatusText()
        }
        if let button = detailDownloadButton {
            let title: String
            if downloader.isDownloading {
                title = "Остановить загрузку"
            } else if downloader.resumeData != nil {
                title = "Продолжить загрузку"
            } else if fileIsCurrent() {
                title = "Поделиться IPA"
            } else if model.downloadedFileURL != nil && !model.downloadedVersion.isEmpty
                        && model.downloadedVersion != model.manifest.version {
                title = "Обновить до \(model.manifest.version)"
            } else {
                title = "Скачать \(model.manifest.version)"
            }
            button.setTitle(title, for: .normal)
        }
        if let secondary = detailSecondaryButton {
            if model.downloadedFileURL != nil && !downloader.isDownloading {
                secondary.isHidden = false
                if fileIsCurrent() {
                    secondary.setTitle("Скачать заново", for: .normal)
                } else {
                    secondary.setTitle("Поделиться IPA \(model.downloadedVersion)", for: .normal)
                }
            } else {
                secondary.isHidden = true
            }
        }
    }

    private func detailStatusText() -> String {
        let manifest = model.manifest
        if downloader.isDownloading {
            return "Скачивание Femboytt \(manifest.version)… \(Int((downloader.progress * 100).rounded()))%"
        }
        if let _ = model.downloadedFileURL {
            if model.downloadedVersion == manifest.version {
                return "Femboytt \(manifest.version) скачан · IPA готов к установке"
            }
            return "Скачан Femboytt \(model.downloadedVersion) · доступно обновление до \(manifest.version)"
        }
        if model.manifestLoaded {
            return "Версия \(manifest.version) · \(manifest.channel) · iOS IPA"
        }
        return "Проверяю последнюю версию…"
    }

    private func onDownloadTapped() {
        if downloader.isDownloading {
            downloader.cancel()
            refreshDynamicUI()
            return
        }
        if downloader.resumeData != nil {
            downloader.start(url: model.manifest.url,
                             destination: model.downloadDestination,
                             sha256: model.manifest.sha256,
                             version: model.manifest.version)
            refreshDynamicUI()
            return
        }
        if fileIsCurrent() {
            shareIPA()
            return
        }
        startFreshDownload()
    }

    private func startFreshDownload() {
        downloader.reset()
        downloader.start(url: model.manifest.url,
                         destination: model.downloadDestination,
                         sha256: model.manifest.sha256,
                         version: model.manifest.version)
        refreshDynamicUI()
    }

    private func onSecondaryTapped() {
        if fileIsCurrent() {
            startFreshDownload()
        } else if model.downloadedFileURL != nil {
            shareIPA()
        }
    }

    private func shareIPA() {
        guard let url = model.downloadedFileURL else { return }
        let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let pop = activity.popoverPresentationController {
            pop.sourceView = view
            pop.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        }
        present(activity, animated: true)
    }

    // MARK: - Settings

    private func buildSettings() {
        let back = makeSymbolButton("chevron.left", fallback: "←") { [weak self] in
            self?.switchTo(.home)
        }
        back.accessibilityLabel = "Назад"
        let title = makeLabel("Настройки", size: 20, weight: .semibold, lines: 1)
        add(makeHStack([back, title], spacing: 12))
        gap(2)

        add(makeSection("Вид"))
        let (lookCard, lookStack) = makeCard(radius: 20,
                                             padding: UIEdgeInsets(top: 14, left: 18, bottom: 14, right: 18))
        let compactLabel = makeLabel("Компактный интерфейс", size: 15, weight: .medium)
        let toggle = UISwitch()
        toggle.translatesAutoresizingMaskIntoConstraints = false
        toggle.onTintColor = Theme.primary
        toggle.isOn = model.compactUI
        toggle.addAction(UIAction { [weak self, weak toggle] _ in
            guard let self = self else { return }
            self.model.compactUI = toggle?.isOn ?? false
            self.reloadPreservingScroll()
        }, for: .valueChanged)
        compactLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let row = makeHStack([compactLabel, toggle], spacing: 10)
        lookStack.addArrangedSubview(row)
        lookStack.addArrangedSubview(makeLabel(
            "Размер текста следует системной настройке iOS. Шрифт и масштаб экрана тоже учитываются.",
            size: 12, color: Theme.variant))
        add(lookCard)

        add(makeSection("Обновление TumanStore"))
        let (selfCard, selfStack) = makeCard(radius: 20)
        let status = makeLabel("Проверяю последнюю версию TumanStore…", size: 14, weight: .semibold,
                               color: Theme.primary)
        settingsStatusLabel = status
        let notes = makeLabel("", size: 12.5, color: Theme.variant)
        settingsNotesLabel = notes
        let updateButton = makePillButton("Проверить снова", primary: true, height: 46) { [weak self] in
            self?.onStoreUpdateTapped()
        }
        settingsUpdateButton = updateButton
        selfStack.addArrangedSubview(status)
        selfStack.addArrangedSubview(notes)
        selfStack.addArrangedSubview(updateButton)
        add(selfCard)

        add(makeSection("Диагностика"))
        let (diagCard, diagStack) = makeCard(radius: 20)
        let diag = makeLabel("", size: 12.5, color: Theme.variant)
        settingsDiagLabel = diag
        diagStack.addArrangedSubview(diag)
        diagStack.addArrangedSubview(makeSpacer(2))
        diagStack.addArrangedSubview(makePillButton("Проверить обновления", primary: false, height: 44) { [weak self] in
            self?.checkUpdates()
        })
        diagStack.addArrangedSubview(makePillButton("Очистить кэш загрузок", primary: false, height: 44) { [weak self] in
            guard let self = self else { return }
            self.model.clearDownloads()
            self.reloadPreservingScroll()
            self.showAlert(title: "Кэш очищен", message: "Скачанные IPA и временные данные удалены.")
        })
        diagStack.addArrangedSubview(makePillButton("Скопировать ссылку на IPA", primary: false, height: 44) { [weak self] in
            guard let self = self else { return }
            UIPasteboard.general.string = self.model.manifest.url.absoluteString
            self.showAlert(title: "Ссылка скопирована", message: self.model.manifest.url.absoluteString)
        })
        diagStack.addArrangedSubview(makePillButton("Открыть релизы на GitHub", primary: false, height: 44) { [weak self] in
            self?.openLink(StoreModel.releasesPage)
        })
        add(diagCard)

        add(makeSection("О приложении"))
        let (aboutCard, aboutStack) = makeCard(radius: 20)
        aboutStack.addArrangedSubview(makeLabel(
            "TumanStore для iOS — магазин приложений Tuman. Скачивание Femboytt IPA с прогрессом, скоростью и докачкой, вход в аккаунт без пароля, бейджи и рамка профиля.",
            size: 13.5, color: Theme.variant))
        aboutStack.addArrangedSubview(makePillButton("Telegram @glock_tech1", primary: false, height: 44) { [weak self] in
            self?.openLink(StoreModel.telegramURL)
        })
        add(aboutCard)
    }

    private func updateSettingsDynamic() {
        let manifest = model.manifest
        if let status = settingsStatusLabel {
            if model.manifestLoaded {
                if manifest.storeVersion != StoreModel.appVersion {
                    status.text = "Доступно обновление TumanStore \(manifest.storeVersion)"
                } else {
                    status.text = "TumanStore \(StoreModel.appVersion) · последняя версия"
                }
            } else {
                status.text = "Не удалось проверить обновления"
            }
        }
        if let notes = settingsNotesLabel {
            if model.manifestLoaded {
                notes.text = manifest.storeNotes
            } else {
                notes.text = "Проверьте подключение к интернету и попробуйте снова."
            }
        }
        if let button = settingsUpdateButton {
            let hasUpdate = model.manifestLoaded && manifest.storeVersion != StoreModel.appVersion
            button.setTitle(hasUpdate ? "Скачать обновление \(manifest.storeVersion)" : "Проверить снова", for: .normal)
        }
        if let diag = settingsDiagLabel {
            diag.text = diagnosticsText()
        }
    }

    private func diagnosticsText() -> String {
        let manifest = model.manifest
        let versionText: String
        if model.manifestLoaded {
            versionText = "TumanStore: \(StoreModel.appVersion) (iOS) · в манифесте \(manifest.version)"
        } else {
            versionText = "TumanStore: \(StoreModel.appVersion) (iOS)"
        }
        let femboytt: String
        if let _ = model.downloadedFileURL {
            femboytt = "Femboytt IPA: скачано \(model.downloadedVersion) · \(model.downloadedName)"
        } else {
            femboytt = "Femboytt IPA: не скачано"
        }
        let updateState: String
        if let _ = model.downloadedFileURL {
            updateState = model.downloadedVersion == manifest.version ? "нет" : "доступно"
        } else {
            updateState = "нет"
        }
        let manifestSize = manifest.size > 0 ? formatBytes(manifest.size) : "неизвестно"
        return [
            versionText,
            "Femboytt: \(femboytt)",
            "В манифесте: \(manifest.version) (\(manifest.versionCode)) · \(manifestSize) · обновление: \(updateState)",
            "Кэш загрузок: \(formatBytes(model.downloadCacheBytes))",
            "Папка: \(model.downloadsDirectory.path)",
            "Последняя ошибка: \(model.lastError)"
        ].joined(separator: "\n")
    }

    private func onStoreUpdateTapped() {
        if model.manifestLoaded && model.manifest.storeVersion != StoreModel.appVersion {
            openLink(model.manifest.storeURL)
        } else {
            checkUpdates()
        }
    }

    private func checkUpdates() {
        model.refreshManifest { [weak self] ok in
            guard let self = self else { return }
            if !ok {
                self.model.lastError = "Не удалось проверить обновления"
            }
            self.refreshDynamicUI()
            if self.screen == .settings {
                if let diag = self.settingsDiagLabel {
                    diag.text = self.diagnosticsText()
                }
            }
        }
    }

    // MARK: - Dynamic refresh

    private func refreshDynamicUI() {
        switch screen {
        case .home:
            homeVersionLabel?.text = "Версия \(model.manifest.version) · \(model.manifest.channel)"
            if let summary = homeSummaryLabel {
                summary.text = homeSummaryText()
                summary.textColor = downloader.isDownloading ? Theme.primary : Theme.variant
            }
        case .detail:
            updateDetailDynamic()
        case .settings:
            updateSettingsDynamic()
        }
    }

    private func homeSummaryText() -> String {
        if downloader.isDownloading {
            return "Загрузка: \(Int((downloader.progress * 100).rounded()))% · \(formatSpeed(downloader.speedBps))"
        }
        if let _ = model.downloadedFileURL {
            if model.downloadedVersion == model.manifest.version {
                return "IPA скачан · Femboytt \(model.manifest.version) · нажмите, чтобы открыть"
            }
            return "Доступно обновление до \(model.manifest.version) · нажмите, чтобы открыть"
        }
        return "Нажмите, чтобы скачать IPA для iOS"
    }

    func downloadDidUpdate() {
        DispatchQueue.main.async { [weak self] in
            self?.refreshDynamicUI()
        }
    }

    // MARK: - Actions / helpers

    @objc private func onAccountTap() {
        openAccount()
    }

    @objc private func onOpenDetail() {
        switchTo(.detail)
    }

    @objc private func onLinkTap(_ gesture: UITapGestureRecognizer) {
        if let url = tapLinks[ObjectIdentifier(gesture)] {
            openLink(url)
        } else {
            openLink(StoreModel.releasesPage)
        }
    }

    private func openLink(_ url: URL) {
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }

    private func openAccount() {
        let controller = AccountViewController()
        controller.onChange = { [weak self] in
            self?.reloadPreservingScroll()
        }
        let nav = UINavigationController(rootViewController: controller)
        nav.setNavigationBarHidden(true, animated: false)
        nav.view.backgroundColor = Theme.bg
        nav.modalPresentationStyle = .pageSheet
        if let sheet = nav.sheetPresentationController {
            sheet.detents = [.large()]
            sheet.prefersGrabberVisible = true
            sheet.preferredCornerRadius = 28
        }
        present(nav, animated: true)
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Понятно", style: .default))
        present(alert, animated: true)
    }
}
