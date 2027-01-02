import UIKit

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: alpha
        )
    }
}

enum Theme {
    static let bg = UIColor(hex: 0x000000)
    static let surface = UIColor(hex: 0x0A070F)
    static let surfaceHigh = UIColor(hex: 0x14101D)
    static let surfaceHighest = UIColor(hex: 0x1F1830)
    static let onSurface = UIColor(hex: 0xF3EDFB)
    static let variant = UIColor(hex: 0xCFC3DD)
    static let outline = UIColor(hex: 0x9B8FAE)
    static let outlineVariant = UIColor(hex: 0x33294A)
    static let primary = UIColor(hex: 0xB388FF)
    static let onPrimary = UIColor(hex: 0x2B0A55)
    static let primaryContainer = UIColor(hex: 0x5B2BB5)
    static let onPrimaryContainer = UIColor(hex: 0xEBDDFF)
    static let secondaryContainer = UIColor(hex: 0x37264D)
    static let onSecondaryContainer = UIColor(hex: 0xE9DDFF)
    static let tertiaryContainer = UIColor(hex: 0x4E2D7D)
    static let error = UIColor(hex: 0xF2B8B5)
    static let green = UIColor(hex: 0x71F29B)
    static let greenBg = UIColor(hex: 0x163A25)
}

func makeLabel(_ text: String, size: CGFloat, weight: UIFont.Weight = .regular,
               color: UIColor = Theme.onSurface, lines: Int = 0,
               align: NSTextAlignment = .natural) -> UILabel {
    let label = UILabel()
    label.text = text
    label.font = UIFont.systemFont(ofSize: size, weight: weight)
    label.textColor = color
    label.numberOfLines = lines
    label.textAlignment = align
    label.translatesAutoresizingMaskIntoConstraints = false
    label.setContentCompressionResistancePriority(.required, for: .vertical)
    return label
}

func makeSpacer(_ height: CGFloat) -> UIView {
    let view = UIView()
    view.translatesAutoresizingMaskIntoConstraints = false
    view.heightAnchor.constraint(equalToConstant: height).isActive = true
    return view
}

func makeFlexSpacer() -> UIView {
    let view = UIView()
    view.translatesAutoresizingMaskIntoConstraints = false
    view.setContentHuggingPriority(.defaultLow, for: .horizontal)
    view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    return view
}

func makeHStack(_ views: [UIView], spacing: CGFloat = 10,
                alignment: UIStackView.Alignment = .center) -> UIStackView {
    let stack = UIStackView(arrangedSubviews: views)
    stack.axis = .horizontal
    stack.alignment = alignment
    stack.spacing = spacing
    stack.translatesAutoresizingMaskIntoConstraints = false
    return stack
}

func makeVStack(_ views: [UIView], spacing: CGFloat = 10,
                alignment: UIStackView.Alignment = .fill) -> UIStackView {
    let stack = UIStackView(arrangedSubviews: views)
    stack.axis = .vertical
    stack.alignment = alignment
    stack.spacing = spacing
    stack.translatesAutoresizingMaskIntoConstraints = false
    return stack
}

func makeCard(radius: CGFloat = 22, color: UIColor = Theme.surfaceHigh,
              border: Bool = true, padding: UIEdgeInsets = UIEdgeInsets(top: 18, left: 18, bottom: 18, right: 18))
              -> (UIView, UIStackView) {
    let container = UIView()
    container.translatesAutoresizingMaskIntoConstraints = false
    container.backgroundColor = color
    container.layer.cornerRadius = radius
    container.layer.cornerCurve = .continuous
    if border {
        container.layer.borderWidth = 1
        container.layer.borderColor = Theme.outlineVariant.withAlphaComponent(0.75).cgColor
    }
    let stack = UIStackView()
    stack.axis = .vertical
    stack.alignment = .fill
    stack.spacing = 10
    stack.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(stack)
    NSLayoutConstraint.activate([
        stack.topAnchor.constraint(equalTo: container.topAnchor, constant: padding.top),
        stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: padding.left),
        stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -padding.right),
        stack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -padding.bottom)
    ])
    return (container, stack)
}

func makeSection(_ title: String) -> UILabel {
    return makeLabel(title, size: 13, weight: .semibold, color: Theme.variant, lines: 1)
}

func makePillButton(_ title: String, primary: Bool = true, height: CGFloat = 50,
                    action: @escaping () -> Void) -> UIButton {
    let button = UIButton(type: .system)
    button.translatesAutoresizingMaskIntoConstraints = false
    button.setTitle(title, for: .normal)
    button.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
    button.setTitleColor(primary ? Theme.onPrimary : Theme.onSecondaryContainer, for: .normal)
    button.backgroundColor = primary ? Theme.primary : Theme.secondaryContainer
    button.layer.cornerRadius = height / 2
    button.layer.cornerCurve = .continuous
    button.heightAnchor.constraint(equalToConstant: height).isActive = true
    button.addAction(UIAction { _ in action() }, for: .touchUpInside)
    return button
}

func makeSymbolButton(_ symbol: String, fallback: String, action: @escaping () -> Void) -> UIButton {
    let button = UIButton(type: .system)
    button.translatesAutoresizingMaskIntoConstraints = false
    if let image = UIImage(systemName: symbol) {
        button.setImage(image, for: .normal)
        button.tintColor = Theme.onSurface
    } else {
        button.setTitle(fallback, for: .normal)
        button.setTitleColor(Theme.onSurface, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
    }
    button.backgroundColor = Theme.surfaceHigh
    button.layer.cornerRadius = 15
    button.layer.cornerCurve = .continuous
    button.layer.borderWidth = 1
    button.layer.borderColor = Theme.outlineVariant.withAlphaComponent(0.75).cgColor
    button.widthAnchor.constraint(equalToConstant: 44).isActive = true
    button.heightAnchor.constraint(equalToConstant: 44).isActive = true
    button.addAction(UIAction { _ in action() }, for: .touchUpInside)
    return button
}

func makeChip(_ text: String, bg: UIColor, fg: UIColor) -> UIView {
    let label = makeLabel(text, size: 11, weight: .semibold, color: fg, lines: 1)
    label.translatesAutoresizingMaskIntoConstraints = true
    let container = UIView()
    container.translatesAutoresizingMaskIntoConstraints = false
    container.backgroundColor = bg
    container.layer.cornerRadius = 13
    container.layer.cornerCurve = .continuous
    container.addSubview(label)
    NSLayoutConstraint.activate([
        label.topAnchor.constraint(equalTo: container.topAnchor, constant: 5),
        label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -5),
        label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 11),
        label.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -11)
    ])
    return container
}

func bundleImage(_ name: String) -> UIImage? {
    if let image = UIImage(named: name) {
        return image
    }
    if let url = Bundle.main.url(forResource: name, withExtension: "png"),
       let data = try? Data(contentsOf: url) {
        return UIImage(data: data)
    }
    return nil
}

func makeAppIconView(_ size: CGFloat, name: String = "app_icon") -> UIImageView {
    let view = UIImageView()
    view.translatesAutoresizingMaskIntoConstraints = false
    view.image = bundleImage(name) ?? UIImage(systemName: "app.fill")
    view.tintColor = Theme.primary
    view.contentMode = .scaleAspectFill
    view.clipsToBounds = true
    view.layer.cornerRadius = size * 0.23
    view.layer.cornerCurve = .continuous
    view.backgroundColor = Theme.primaryContainer
    view.widthAnchor.constraint(equalToConstant: size).isActive = true
    view.heightAnchor.constraint(equalToConstant: size).isActive = true
    return view
}

func formatBytes(_ bytes: Int64) -> String {
    if bytes <= 0 { return "0 Б" }
    let value = Double(bytes)
    if value >= 1024 * 1024 * 1024 {
        return String(format: "%.2f ГБ", value / (1024 * 1024 * 1024))
    }
    if value >= 1024 * 1024 {
        return String(format: "%.1f МБ", value / (1024 * 1024))
    }
    if value >= 1024 {
        return String(format: "%.0f КБ", value / 1024)
    }
    return "\(bytes) Б"
}

func formatSpeed(_ bps: Double) -> String {
    if bps <= 0 { return "0 МБ/с" }
    return String(format: "%.2f МБ/с", bps / (1024 * 1024))
}

func formatETA(_ seconds: Double) -> String {
    if seconds <= 0 || !seconds.isFinite { return "—" }
    let total = Int(seconds.rounded())
    let m = total / 60
    let s = total % 60
    return String(format: "%d:%02d", m, s)
}

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let root = StoreViewController()
        let nav = UINavigationController(rootViewController: root)
        nav.setNavigationBarHidden(true, animated: false)
        nav.view.backgroundColor = Theme.bg
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.overrideUserInterfaceStyle = .dark
        window.backgroundColor = Theme.bg
        window.rootViewController = nav
        self.window = window
        window.makeKeyAndVisible()
        return true
    }
}
