import Foundation
import CryptoKit

struct ChangelogEntry {
    let version: String
    let channel: String
    let notes: String
}

struct BadgeItem {
    let title: String
    let text: String
    let colour: String
}

struct IOSManifest {
    var version: String
    var versionCode: Int
    var url: URL
    var title: String
    var notes: String
    var channel: String
    var tiktokVersion: String
    var description: String
    var sha256: String
    var size: Int64
    var changelog: [ChangelogEntry]
    var storeVersion: String
    var storeURL: URL
    var storeNotes: String
}

final class StoreModel {
    static let shared = StoreModel()

    static let appVersion = "0.1"
    static let defaultManifest = "https://raw.githubusercontent.com/noobwin1488-ux/glocktok-badges/main/ios.json"
    static let badgesURL = URL(string: "https://raw.githubusercontent.com/noobwin1488-ux/glocktok-badges/main/badges.json")!
    static let releasesPage = URL(string: "https://github.com/noobwin1488-ux/glocktok-badges/releases")!
    static let telegramURL = URL(string: "https://t.me/perekupGLOCK")!

    static let fallbackURL = URL(string: "https://github.com/noobwin1488-ux/glocktok-badges/releases/download/femboytt-ios-v0.1/Femboytt-0.1-iOS.ipa")!
    static let fallbackStoreURL = URL(string: "https://github.com/noobwin1488-ux/glocktok-badges/releases/download/tumanstore-ios-v0.1/TumanStore-0.1-iOS.ipa")!

    static let fallbackManifest = IOSManifest(
        version: "0.1",
        versionCode: 1,
        url: StoreModel.fallbackURL,
        title: "Femboytt 0.1 iOS",
        notes: "Femboytt 0.1 для iOS: настройки в стиле Femboytt, ползунок скорости, вкладка региона, скрытие элементов интерфейса и фирменная иконка.",
        channel: "Beta",
        tiktokVersion: "48.3.0",
        description: "Femboytt — мод TikTok для iOS от @glock_tech1. Настройки в стиле Femboytt, ползунок скорости, скрытие элементов интерфейса и фирменная иконка. IPA устанавливается через TrollStore, ESign, Sideloadly или AltStore.",
        sha256: "",
        size: 0,
        changelog: [
            ChangelogEntry(version: "0.1", channel: "Beta",
                           notes: "Первый релиз Femboytt для iOS: настройки, ползунок скорости, регион, скрытие элементов интерфейса и фирменная иконка.")
        ],
        storeVersion: "0.1",
        storeURL: StoreModel.fallbackStoreURL,
        storeNotes: "Первый релиз TumanStore для iOS."
    )

    private let defaults = UserDefaults.standard
    private let cacheKey = "ios_manifest_json"
    private var fetching = false

    var manifest: IOSManifest = StoreModel.fallbackManifest
    var manifestLoaded = false
    var lastManifestCheck: Date?

    private init() {
        if let data = defaults.data(forKey: cacheKey), let parsed = StoreModel.parse(data) {
            manifest = parsed
            manifestLoaded = true
        }
    }

    static func parse(_ data: Data) -> IOSManifest? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        let version = (obj["version"] as? String) ?? "0.1"
        let urlString = (obj["url"] as? String) ?? ""
        guard let url = URL(string: urlString.isEmpty ? StoreModel.fallbackURL.absoluteString : urlString) else {
            return nil
        }
        let store = obj["store"] as? [String: Any] ?? [:]
        let storeURLString = (store["url"] as? String) ?? StoreModel.fallbackStoreURL.absoluteString
        let storeURL = URL(string: storeURLString) ?? StoreModel.fallbackStoreURL
        var changelog: [ChangelogEntry] = []
        if let raw = obj["changelog"] as? [[String: Any]] {
            for item in raw {
                changelog.append(ChangelogEntry(
                    version: item["version"] as? String ?? "",
                    channel: item["channel"] as? String ?? "",
                    notes: item["notes"] as? String ?? ""
                ))
            }
        }
        if changelog.isEmpty {
            changelog = StoreModel.fallbackManifest.changelog
        }
        let size: Int64
        if let n = obj["size"] as? NSNumber { size = n.int64Value } else { size = 0 }
        let code: Int
        if let n = obj["version_code"] as? NSNumber { code = n.intValue } else { code = 1 }
        let channel = (obj["channel"] as? String) ?? "Release"
        return IOSManifest(
            version: version,
            versionCode: code,
            url: url,
            title: (obj["title"] as? String) ?? "Femboytt \(version) iOS",
            notes: (obj["notes"] as? String) ?? StoreModel.fallbackManifest.notes,
            channel: channel.isEmpty ? "Release" : channel,
            tiktokVersion: (obj["tiktok_version"] as? String) ?? "48.3.0",
            description: (obj["description"] as? String) ?? StoreModel.fallbackManifest.description,
            sha256: (obj["sha256"] as? String) ?? "",
            size: size,
            changelog: changelog,
            storeVersion: (store["version"] as? String) ?? StoreModel.appVersion,
            storeURL: storeURL,
            storeNotes: (store["notes"] as? String) ?? StoreModel.fallbackManifest.storeNotes
        )
    }

    func refreshManifest(completion: @escaping (Bool) -> Void) {
        if fetching {
            return
        }
        fetching = true
        lastManifestCheck = Date()
        let mirrors = [
            StoreModel.defaultManifest,
            "https://gcore.jsdelivr.net/gh/noobwin1488-ux/glocktok-badges@main/ios.json",
            "https://cdn.jsdelivr.net/gh/noobwin1488-ux/glocktok-badges@main/ios.json",
            "https://raw.githack.com/noobwin1488-ux/glocktok-badges/main/ios.json",
            "https://cdn.statically.io/gh/noobwin1488-ux/glocktok-badges/main/ios.json"
        ]
        tryFetch(mirrors: mirrors, index: 0, completion: completion)
    }

    private func tryFetch(mirrors: [String], index: Int, completion: @escaping (Bool) -> Void) {
        if index >= mirrors.count {
            fetching = false
            completion(false)
            return
        }
        guard let url = URL(string: mirrors[index]) else {
            tryFetch(mirrors: mirrors, index: index + 1, completion: completion)
            return
        }
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 15
        request.setValue("TumanStore-iOS/\(StoreModel.appVersion)", forHTTPHeaderField: "User-Agent")
        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }
            if let data = data, let parsed = StoreModel.parse(data),
               ((response as? HTTPURLResponse)?.statusCode ?? 200) == 200 {
                DispatchQueue.main.async {
                    self.manifest = parsed
                    self.manifestLoaded = true
                    self.defaults.set(data, forKey: self.cacheKey)
                    self.fetching = false
                    completion(true)
                }
            } else {
                DispatchQueue.main.async {
                    self.tryFetch(mirrors: mirrors, index: index + 1, completion: completion)
                }
            }
        }
        task.resume()
    }

    func fetchBadges(completion: @escaping ([BadgeItem]) -> Void) {
        var request = URLRequest(url: StoreModel.badgesURL)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 15
        URLSession.shared.dataTask(with: request) { data, _, _ in
            var result: [BadgeItem] = []
            if let data = data,
               let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let raw = obj["badges"] as? [[String: Any]] {
                for item in raw {
                    let title = (item["title_ru"] as? String) ?? (item["title"] as? String) ?? "Бейдж"
                    let text = (item["text_ru"] as? String) ?? (item["text"] as? String) ?? ""
                    let colour = (item["colour"] as? String) ?? "B388FF"
                    result.append(BadgeItem(title: title, text: text, colour: colour))
                }
            }
            DispatchQueue.main.async {
                completion(Array(result.prefix(10)))
            }
        }.resume()
    }

    // MARK: - Account

    var nickname: String {
        get { defaults.string(forKey: "nickname") ?? "" }
        set { defaults.set(newValue, forKey: "nickname") }
    }

    var verified: Bool {
        return !nickname.isEmpty
    }

    var pendingCode: String {
        get { defaults.string(forKey: "pending_code") ?? "" }
        set { defaults.set(newValue, forKey: "pending_code") }
    }

    var pendingUntil: TimeInterval {
        get { defaults.double(forKey: "pending_until") }
        set { defaults.set(newValue, forKey: "pending_until") }
    }

    func logout() {
        defaults.removeObject(forKey: "nickname")
        defaults.removeObject(forKey: "pending_code")
        defaults.removeObject(forKey: "pending_until")
        defaults.removeObject(forKey: "tiktok_id")
        defaults.removeObject(forKey: "avatar_url")
    }

    // MARK: - Downloads

    var compactUI: Bool {
        get { defaults.bool(forKey: "ui_compact") }
        set { defaults.set(newValue, forKey: "ui_compact") }
    }

    var downloadsDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return docs.appendingPathComponent("Downloads", isDirectory: true)
    }

    var downloadFileName: String {
        return "Femboytt-\(manifest.version)-iOS.ipa"
    }

    var downloadDestination: URL {
        return downloadsDirectory.appendingPathComponent(downloadFileName)
    }

    var downloadedVersion: String {
        get { defaults.string(forKey: "downloaded_version") ?? "" }
        set { defaults.set(newValue, forKey: "downloaded_version") }
    }

    var downloadedPath: String {
        get { defaults.string(forKey: "downloaded_path") ?? "" }
        set { defaults.set(newValue, forKey: "downloaded_path") }
    }

    var lastError: String {
        get { defaults.string(forKey: "last_error") ?? "нет" }
        set { defaults.set(newValue, forKey: "last_error") }
    }

    func markDownloaded(version: String, url: URL) {
        downloadedVersion = version
        downloadedPath = url.path
        defaults.set(url.lastPathComponent, forKey: "downloaded_name")
    }

    var downloadedFileURL: URL? {
        let path = downloadedPath
        if !path.isEmpty, FileManager.default.fileExists(atPath: path) {
            return URL(fileURLWithPath: path)
        }
        let candidate = downloadDestination
        if FileManager.default.fileExists(atPath: candidate.path) {
            return candidate
        }
        return nil
    }

    var downloadedName: String {
        if let url = downloadedFileURL { return url.lastPathComponent }
        return "Femboytt-\(downloadedVersion.isEmpty ? manifest.version : downloadedVersion)-iOS.ipa"
    }

    var downloadCacheBytes: Int64 {
        let dir = downloadsDirectory
        var total: Int64 = 0
        if let items = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.fileSizeKey]) {
            for item in items {
                if let values = try? item.resourceValues(forKeys: [.fileSizeKey]),
                   let size = values.fileSize {
                    total += Int64(size)
                }
            }
        }
        return total
    }

    func clearDownloads() {
        let fm = FileManager.default
        let dir = downloadsDirectory
        if let items = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
            for item in items {
                try? fm.removeItem(at: item)
            }
        }
        downloadedVersion = ""
        downloadedPath = ""
        defaults.removeObject(forKey: "downloaded_name")
        StoreDownloader.shared.reset()
        lastError = "нет"
    }
}

protocol StoreDownloaderDelegate: AnyObject {
    func downloadDidUpdate()
}

final class StoreDownloader: NSObject, URLSessionDownloadDelegate {
    static let shared = StoreDownloader()

    weak var delegate: StoreDownloaderDelegate?
    private(set) var isDownloading = false
    private(set) var progress: Double = 0
    private(set) var totalBytes: Int64 = 0
    private(set) var downloadedBytes: Int64 = 0
    private(set) var speedBps: Double = 0
    var stage: String = ""
    var message: String = ""
    var errorText: String = ""
    var resumeData: Data?
    private(set) var completedURL: URL?

    private var session: URLSession?
    private var task: URLSessionDownloadTask?
    private var destinationURL: URL?
    private var pendingVersion: String = ""
    private var expectedSha: String = ""
    private var lastSampleTime = Date()
    private var lastSampleBytes: Int64 = 0
    private var moveError: String = ""
    private var shaError: String = ""
    private var pendingURL: URL?
    private var wasResumeAttempt = false
    private var didRetryFresh = false

    private override init() {
        super.init()
    }

    func reset() {
        let oldTask = task
        task = nil
        session?.invalidateAndCancel()
        session = nil
        oldTask?.cancel()
        isDownloading = false
        progress = 0
        totalBytes = 0
        downloadedBytes = 0
        speedBps = 0
        stage = ""
        message = ""
        errorText = ""
        resumeData = nil
        completedURL = nil
    }

    func start(url: URL, destination: URL, sha256: String, version: String) {
        if isDownloading { return }
        destinationURL = destination
        expectedSha = sha256
        pendingVersion = version
        pendingURL = url
        errorText = ""
        moveError = ""
        shaError = ""
        completedURL = nil
        if resumeData == nil {
            progress = 0
            totalBytes = 0
            downloadedBytes = 0
            speedBps = 0
        } else {
            // Resuming: URLSession will report fresh progress from the resumed task.
            speedBps = 0
        }
        let resuming = resumeData != nil
        wasResumeAttempt = resuming
        if !resuming {
            didRetryFresh = false
        }
        lastSampleTime = Date()
        lastSampleBytes = 0
        stage = "Скачивание Femboytt"
        message = ""
        isDownloading = true
        let config = URLSessionConfiguration.default
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60 * 60
        let newSession = URLSession(configuration: config, delegate: self, delegateQueue: OperationQueue.main)
        session = newSession
        if let data = resumeData {
            resumeData = nil
            task = newSession.downloadTask(withResumeData: data)
        } else {
            var request = URLRequest(url: url)
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.setValue("TumanStore-iOS/\(StoreModel.appVersion)", forHTTPHeaderField: "User-Agent")
            task = newSession.downloadTask(with: request)
        }
        notify()
        task?.resume()
    }

    func cancel() {
        guard isDownloading, let task = task else { return }
        stage = "Останавливаю…"
        message = ""
        notify()
        task.cancel(byProducingResumeData: { [weak self] data in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if self.completedURL == nil {
                    self.resumeData = data
                    self.isDownloading = false
                    self.stage = "Загрузка приостановлена"
                    self.message = "Нажмите «Продолжить загрузку», чтобы докачать файл."
                    self.session?.finishTasksAndInvalidate()
                    self.session = nil
                    self.task = nil
                    self.notify()
                }
            }
        })
    }

    private func notify() {
        delegate?.downloadDidUpdate()
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        downloadedBytes = totalBytesWritten
        if totalBytesExpectedToWrite > 0 {
            totalBytes = totalBytesExpectedToWrite
            progress = min(1.0, max(0.0, Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)))
        } else if totalBytes > 0 {
            progress = min(1.0, Double(totalBytesWritten) / Double(totalBytes))
        }
        let now = Date()
        let dt = now.timeIntervalSince(lastSampleTime)
        if dt >= 0.25 {
            let delta = Double(totalBytesWritten - lastSampleBytes)
            if delta >= 0 && dt > 0 {
                let instant = delta / dt
                speedBps = speedBps <= 0 ? instant : speedBps * 0.55 + instant * 0.45
            }
            lastSampleTime = now
            lastSampleBytes = totalBytesWritten
            notify()
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {
        guard let destination = destinationURL else {
            moveError = "Не задан путь сохранения"
            return
        }
        let fm = FileManager.default
        do {
            try fm.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
            if fm.fileExists(atPath: destination.path) {
                try fm.removeItem(at: destination)
            }
            do {
                try fm.moveItem(at: location, to: destination)
            } catch {
                try fm.copyItem(at: location, to: destination)
            }
            if !expectedSha.isEmpty {
                let actual = StoreDownloader.sha256File(destination)
                if actual.lowercased() != expectedSha.lowercased() {
                    try? fm.removeItem(at: destination)
                    shaError = "SHA256 не совпал: файл повреждён"
                    return
                }
            }
            completedURL = destination
            StoreModel.shared.markDownloaded(version: pendingVersion, url: destination)
        } catch {
            moveError = "Не удалось сохранить IPA: \(error.localizedDescription)"
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard self.task === task else { return }
        session.finishTasksAndInvalidate()
        self.session = nil
        self.task = nil
        isDownloading = false
        if let error = error {
            let ns = error as NSError
            if ns.code == NSURLErrorCancelled {
                notify()
                return
            }
            // A saved resume blob can become unusable after the file changes on
            // the server. In that case restart the download from scratch once.
            if wasResumeAttempt && !didRetryFresh, let url = pendingURL, let dest = destinationURL {
                didRetryFresh = true
                wasResumeAttempt = false
                resumeData = nil
                speedBps = 0
                start(url: url, destination: dest, sha256: expectedSha, version: pendingVersion)
                return
            }
            if let data = ns.userInfo["NSURLSessionDownloadTaskResumeData"] as? Data {
                resumeData = data
                stage = "Загрузка прервана"
                message = "Связь прервалась. Нажмите «Продолжить загрузку»."
            } else {
                stage = "Ошибка загрузки"
                message = ""
            }
            errorText = error.localizedDescription
            StoreModel.shared.lastError = error.localizedDescription
            notify()
            return
        }
        if !moveError.isEmpty {
            errorText = moveError
            stage = "Ошибка сохранения"
            StoreModel.shared.lastError = moveError
            notify()
            return
        }
        if !shaError.isEmpty {
            errorText = shaError
            stage = "Ошибка проверки"
            StoreModel.shared.lastError = shaError
            notify()
            return
        }
        if completedURL != nil {
            progress = 1
            if totalBytes > 0 { downloadedBytes = totalBytes }
            stage = "Готово"
            message = "IPA сохранён: \(StoreModel.shared.downloadedName)"
            speedBps = 0
            notify()
        }
    }

    static func sha256File(_ url: URL) -> String {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return "" }
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            let data: Data?
            do {
                data = try handle.read(upToCount: 1024 * 1024)
            } catch {
                break
            }
            guard let chunk = data, !chunk.isEmpty else { break }
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
