
#pragma mark - Settings pages

static NSString *FBDiagnosticsText(void);

@interface FemboyttSettingsVC : UIViewController
@property (nonatomic, copy) NSString *page;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UIStackView *stack;
@property (nonatomic, strong) FBHeroView *hero;
@property (nonatomic, copy) NSString *latestVersion;
@property (nonatomic, copy) NSString *latestURL;
@property (nonatomic, weak) UILabel *updateStatusLabel;
@end

@interface FemboyttSettingsVC ()
- (void)rebuild;
- (void)reloadForTheme;
- (void)closeTapped;
@end

@implementation FemboyttSettingsVC

- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleLightContent; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = FBBgColor();
    UINavigationBarAppearance *ap = [[UINavigationBarAppearance alloc] init];
    [ap configureWithTransparentBackground];
    ap.backgroundColor = FBBgColor();
    ap.titleTextAttributes = @{NSForegroundColorAttributeName: FBTextColor()};
    ap.shadowColor = UIColor.clearColor;
    self.navigationController.navigationBar.standardAppearance = ap;
    self.navigationController.navigationBar.scrollEdgeAppearance = ap;
    self.navigationController.navigationBar.tintColor = FBTextColor();

    if ([self.page isEqualToString:@"root"]) {
        UIBarButtonItem *done = [[UIBarButtonItem alloc] initWithTitle:@"Готово"
                                                                 style:UIBarButtonItemStyleDone
                                                                target:self
                                                                action:@selector(closeTapped)];
        self.navigationItem.rightBarButtonItem = done;
    }

    _scroll = [[UIScrollView alloc] init];
    _scroll.translatesAutoresizingMaskIntoConstraints = NO;
    _scroll.alwaysBounceVertical = YES;
    _scroll.showsVerticalScrollIndicator = NO;
    [self.view addSubview:_scroll];

    _stack = [[UIStackView alloc] init];
    _stack.axis = UILayoutConstraintAxisVertical;
    _stack.spacing = 12;
    _stack.translatesAutoresizingMaskIntoConstraints = NO;
    [_scroll addSubview:_stack];

    [NSLayoutConstraint activateConstraints:@[
        [_scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [_scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [_stack.topAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.topAnchor constant:8],
        [_stack.bottomAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.bottomAnchor constant:-28],
        [_stack.leadingAnchor constraintEqualToAnchor:_scroll.frameLayoutGuide.leadingAnchor constant:16],
        [_stack.trailingAnchor constraintEqualToAnchor:_scroll.frameLayoutGuide.trailingAnchor constant:-16],
    ]];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(settingsChanged:)
                                                 name:@"FemboyttSettingsChanged"
                                               object:nil];
    [self rebuild];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)settingsChanged:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self reloadForTheme];
    });
}

- (void)reloadForTheme {
    self.view.backgroundColor = FBBgColor();
    UINavigationBarAppearance *ap = [[UINavigationBarAppearance alloc] init];
    [ap configureWithTransparentBackground];
    ap.backgroundColor = FBBgColor();
    ap.titleTextAttributes = @{NSForegroundColorAttributeName: FBTextColor()};
    ap.shadowColor = UIColor.clearColor;
    self.navigationController.navigationBar.standardAppearance = ap;
    self.navigationController.navigationBar.scrollEdgeAppearance = ap;
    self.navigationController.navigationBar.tintColor = FBTextColor();
    [self rebuild];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)pushPage:(NSString *)page {
    FemboyttSettingsVC *vc = [[FemboyttSettingsVC alloc] init];
    vc.page = page;
    [self.navigationController pushViewController:vc animated:YES];
}

- (NSString *)pageTitle {
    NSDictionary *titles = @{
        @"root": @"Femboytt", @"all": @"Все настройки", @"appearance": @"Оформление",
        @"icon": @"Значок приложения", @"feed": @"Лента и видео", @"speed": @"Скорость видео",
        @"downloads": @"Скачивание", @"region": @"Регион и страна", @"backup": @"Бэкап и сброс",
        @"update": @"Обновления", @"diagnostics": @"Диагностика", @"about": @"О проекте",
        @"social": @"Профиль и магазин", @"frames": @"Рамки", @"badges": @"Бейджи",
        @"nicks": @"Цветные ники", @"nickshop": @"Магазин ников", @"coins": @"Tcoins",
    };
    return titles[self.page] ?: @"Femboytt";
}

#pragma mark - Building blocks

- (UIView *)sectionLabel:(NSString *)text {
    UILabel *label = [[UILabel alloc] init];
    label.text = text.uppercaseString;
    label.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    label.textColor = FBSubColor();
    label.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *wrap = [[UIView alloc] init];
    [wrap addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:wrap.leadingAnchor constant:6],
        [label.trailingAnchor constraintEqualToAnchor:wrap.trailingAnchor constant:-6],
        [label.topAnchor constraintEqualToAnchor:wrap.topAnchor constant:8],
        [label.bottomAnchor constraintEqualToAnchor:wrap.bottomAnchor constant:-2],
    ]];
    return wrap;
}

- (UIView *)noteLabel:(NSString *)text {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightRegular];
    label.textColor = FBSubColor();
    label.numberOfLines = 0;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *wrap = [[UIView alloc] init];
    [wrap addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:wrap.leadingAnchor constant:8],
        [label.trailingAnchor constraintEqualToAnchor:wrap.trailingAnchor constant:-8],
        [label.topAnchor constraintEqualToAnchor:wrap.topAnchor constant:2],
        [label.bottomAnchor constraintEqualToAnchor:wrap.bottomAnchor constant:-2],
    ]];
    return wrap;
}

- (UIView *)divider {
    UIView *line = [[UIView alloc] init];
    line.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
    [line.heightAnchor constraintEqualToConstant:1].active = YES;
    return line;
}

- (UIView *)cardWithRows:(NSArray<UIView *> *)rows {
    UIStackView *inner = [[UIStackView alloc] initWithArrangedSubviews:rows];
    inner.axis = UILayoutConstraintAxisVertical;
    inner.spacing = 0;
    inner.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *card = [[UIView alloc] init];
    card.backgroundColor = FBCardColor();
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.06].CGColor;
    [card addSubview:inner];
    [NSLayoutConstraint activateConstraints:@[
        [inner.topAnchor constraintEqualToAnchor:card.topAnchor constant:4],
        [inner.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [inner.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16],
        [inner.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-4],
    ]];
    return card;
}

- (UIView *)rowWithTitle:(NSString *)title subtitle:(NSString *)subtitle
                 leading:(UIView *)leading trailing:(UIView *)trailing
                  action:(void (^)(void))action {
    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = title;
    titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    titleLabel.textColor = FBTextColor();
    titleLabel.numberOfLines = 0;
    UIStackView *texts = [[UIStackView alloc] init];
    texts.axis = UILayoutConstraintAxisVertical;
    texts.spacing = 2;
    [texts addArrangedSubview:titleLabel];
    if (subtitle.length > 0) {
        UILabel *sub = [[UILabel alloc] init];
        sub.text = subtitle;
        sub.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
        sub.textColor = FBSubColor();
        sub.numberOfLines = 0;
        [texts addArrangedSubview:sub];
    }
    NSMutableArray *items = [NSMutableArray array];
    if (leading) [items addObject:leading];
    [items addObject:texts];
    if (trailing) {
        [items addObject:trailing];
    } else if (action) {
        UIImageView *chevron = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.right"]];
        chevron.tintColor = [UIColor colorWithWhite:1.0 alpha:0.28];
        chevron.contentMode = UIViewContentModeScaleAspectFit;
        [chevron.widthAnchor constraintEqualToConstant:12].active = YES;
        [chevron.heightAnchor constraintEqualToConstant:18].active = YES;
        [items addObject:chevron];
    }
    UIStackView *inner = [[UIStackView alloc] initWithArrangedSubviews:items];
    inner.axis = UILayoutConstraintAxisHorizontal;
    inner.alignment = UIStackViewAlignmentCenter;
    inner.spacing = 12;
    inner.userInteractionEnabled = NO;
    inner.translatesAutoresizingMaskIntoConstraints = NO;
    [titleLabel setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];

    UIView *container;
    if (action) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
        button.translatesAutoresizingMaskIntoConstraints = NO;
        __weak typeof(self) weakSelf = self;
        __weak UIButton *weakButton = button;
        [button addAction:[UIAction actionWithHandler:^(__unused UIAction *a) {
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) return;
            weakButton.alpha = 0.55;
            [UIView animateWithDuration:0.16 animations:^{ weakButton.alpha = 1.0; }];
            action();
        }] forControlEvents:UIControlEventTouchUpInside];
        [button addSubview:inner];
        [NSLayoutConstraint activateConstraints:@[
            [inner.topAnchor constraintEqualToAnchor:button.topAnchor constant:11],
            [inner.bottomAnchor constraintEqualToAnchor:button.bottomAnchor constant:-11],
            [inner.leadingAnchor constraintEqualToAnchor:button.leadingAnchor],
            [inner.trailingAnchor constraintEqualToAnchor:button.trailingAnchor],
        ]];
        container = button;
    } else {
        container = [[UIView alloc] init];
        [container addSubview:inner];
        [NSLayoutConstraint activateConstraints:@[
            [inner.topAnchor constraintEqualToAnchor:container.topAnchor constant:11],
            [inner.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-11],
            [inner.leadingAnchor constraintEqualToAnchor:container.leadingAnchor],
            [inner.trailingAnchor constraintEqualToAnchor:container.trailingAnchor],
        ]];
    }
    return container;
}

- (UIView *)symbolBadge:(NSString *)symbol {
    UIView *box = [[UIView alloc] init];
    box.backgroundColor = FBCardColor2();
    box.layer.cornerRadius = 10;
    box.layer.cornerCurve = kCACornerCurveContinuous;
    box.translatesAutoresizingMaskIntoConstraints = NO;
    [box.widthAnchor constraintEqualToConstant:34].active = YES;
    [box.heightAnchor constraintEqualToConstant:34].active = YES;
    UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol]];
    icon.tintColor = FBPurple();
    icon.contentMode = UIViewContentModeScaleAspectFit;
    icon.translatesAutoresizingMaskIntoConstraints = NO;
    [box addSubview:icon];
    [NSLayoutConstraint activateConstraints:@[
        [icon.centerXAnchor constraintEqualToAnchor:box.centerXAnchor],
        [icon.centerYAnchor constraintEqualToAnchor:box.centerYAnchor],
        [icon.widthAnchor constraintEqualToConstant:18],
        [icon.heightAnchor constraintEqualToConstant:18],
    ]];
    return box;
}

- (UIView *)actionRow:(NSString *)title subtitle:(NSString *)subtitle symbol:(NSString *)symbol
               action:(void (^)(void))action {
    return [self rowWithTitle:title subtitle:subtitle leading:[self symbolBadge:symbol]
                     trailing:nil action:action];
}

- (UIView *)navRow:(NSString *)title subtitle:(NSString *)subtitle symbol:(NSString *)symbol page:(NSString *)page {
    __weak typeof(self) weakSelf = self;
    return [self rowWithTitle:title subtitle:subtitle leading:[self symbolBadge:symbol]
                     trailing:nil action:^{
        [weakSelf pushPage:page];
    }];
}

- (UIView *)switchRow:(NSString *)title subtitle:(NSString *)subtitle key:(NSString *)key
             fallback:(BOOL)fallback onChange:(void (^)(BOOL on))onChange {
    UISwitch *toggle = [[UISwitch alloc] init];
    toggle.onTintColor = FBPurple();
    toggle.on = FBReadBool(key, fallback);
    [toggle addAction:[UIAction actionWithHandler:^(UIAction *action) {
        UISwitch *sw = (UISwitch *)action.sender;
        FBWriteBool(key, sw.isOn);
        if (onChange) onChange(sw.isOn);
    }] forControlEvents:UIControlEventValueChanged];
    return [self rowWithTitle:title subtitle:subtitle leading:nil trailing:toggle action:nil];
}

- (UIButton *)pillButton:(NSString *)title selected:(BOOL)selected action:(void (^)(void))action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setTitle:title forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [button setTitleColor:selected ? FBHex(0x1B0D2B) : FBTextColor() forState:UIControlStateNormal];
    button.backgroundColor = selected ? FBPink() : FBCardColor2();
    button.layer.cornerRadius = 16;
    button.contentEdgeInsets = UIEdgeInsetsMake(7, 13, 7, 13);
    [button addAction:[UIAction actionWithHandler:^(__unused UIAction *a) { action(); }]
      forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)addPills:(NSArray<NSString *> *)titles selected:(NSString *)selectedTitle action:(void (^)(NSString *title))action {
    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.showsHorizontalScrollIndicator = NO;
    UIStackView *row = [[UIStackView alloc] init];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.spacing = 8;
    row.translatesAutoresizingMaskIntoConstraints = NO;
    for (NSString *title in titles) {
        BOOL on = [title isEqualToString:selectedTitle];
        UIButton *button = [self pillButton:title selected:on action:^{ action(title); }];
        button.translatesAutoresizingMaskIntoConstraints = NO;
        [row addArrangedSubview:button];
    }
    [scroll addSubview:row];
    [NSLayoutConstraint activateConstraints:@[
        [row.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [row.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor],
        [row.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor],
        [row.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor],
        [row.heightAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.heightAnchor],
        [scroll.heightAnchor constraintEqualToConstant:36],
    ]];
    [self.stack addArrangedSubview:scroll];
}
