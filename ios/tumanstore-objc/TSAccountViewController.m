#import "TSApp.h"

@implementation TSAvatarView

- (instancetype)initWithSize:(CGFloat)size showBadge:(BOOL)showBadge {
    self = [super initWithFrame:CGRectMake(0, 0, size, size)];
    if (!self) return nil;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    [self.widthAnchor constraintEqualToConstant:size].active = YES;
    [self.heightAnchor constraintEqualToConstant:size].active = YES;
    self.backgroundColor = UIColor.clearColor;
    self.clipsToBounds = NO;

    CGFloat inset = MAX(4, size * 0.06);
    UIView *circle = [[UIView alloc] init];
    circle.translatesAutoresizingMaskIntoConstraints = NO;
    circle.backgroundColor = TSThemePrimaryContainer();
    circle.layer.cornerRadius = (size - inset * 2) / 2.0;
    circle.clipsToBounds = YES;
    [self addSubview:circle];
    [NSLayoutConstraint activateConstraints:@[
        [circle.topAnchor constraintEqualToAnchor:self.topAnchor constant:inset],
        [circle.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-inset],
        [circle.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:inset],
        [circle.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-inset]
    ]];

    NSString *nickname = [TSStoreModel shared].nickname;
    NSString *initial = nickname.length > 0 ? [[nickname substringToIndex:1] uppercaseString] : @"T";
    UILabel *glyph = [[UILabel alloc] init];
    glyph.translatesAutoresizingMaskIntoConstraints = NO;
    glyph.text = initial;
    glyph.font = [UIFont systemFontOfSize:size * 0.4 weight:UIFontWeightBold];
    glyph.textColor = TSThemeOnPrimaryContainer();
    glyph.textAlignment = NSTextAlignmentCenter;
    [circle addSubview:glyph];
    [NSLayoutConstraint activateConstraints:@[
        [glyph.centerXAnchor constraintEqualToAnchor:circle.centerXAnchor],
        [glyph.centerYAnchor constraintEqualToAnchor:circle.centerYAnchor]
    ]];

    UIImage *frameImage = TSBundleImage(@"frame_glock_tech1");
    if (frameImage) {
        UIImageView *frameView = [[UIImageView alloc] initWithImage:frameImage];
        frameView.translatesAutoresizingMaskIntoConstraints = NO;
        frameView.contentMode = UIViewContentModeScaleAspectFit;
        frameView.userInteractionEnabled = NO;
        [self addSubview:frameView];
        [NSLayoutConstraint activateConstraints:@[
            [frameView.topAnchor constraintEqualToAnchor:self.topAnchor constant:-size * 0.04],
            [frameView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:size * 0.04],
            [frameView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:-size * 0.04],
            [frameView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:size * 0.04]
        ]];
    }

    UIImage *badgeImage = showBadge ? TSBundleImage(@"verified_badge") : nil;
    if (badgeImage) {
        CGFloat badgeSize = size * 0.42;
        UIImageView *badge = [[UIImageView alloc] initWithImage:badgeImage];
        badge.translatesAutoresizingMaskIntoConstraints = NO;
        badge.contentMode = UIViewContentModeScaleAspectFit;
        [self addSubview:badge];
        [NSLayoutConstraint activateConstraints:@[
            [badge.widthAnchor constraintEqualToConstant:badgeSize],
            [badge.heightAnchor constraintEqualToConstant:badgeSize],
            [badge.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:size * 0.06],
            [badge.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-size * 0.02]
        ]];
    }
    return self;
}
@end

@interface TSAccountViewController ()
@property (nonatomic, strong) TSStoreModel *model;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *stack;
@property (nonatomic, assign) BOOL forceLogin;
@property (nonatomic, strong) UITextField *nicknameField;
@property (nonatomic, strong) UITextField *codeField;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIView *codeBox;
@property (nonatomic, strong) UILabel *codeLabel;
@property (nonatomic, copy) NSArray<TSBadgeItem *> *badges;
@property (nonatomic, assign) BOOL badgesLoaded;
@end

@implementation TSAccountViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.model = [TSStoreModel shared];
    self.badges = @[];
    self.view.backgroundColor = TSThemeBg();

    self.scrollView = [[UIScrollView alloc] init];
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.showsVerticalScrollIndicator = NO;
    self.scrollView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    self.scrollView.backgroundColor = TSThemeBg();
    [self.view addSubview:self.scrollView];

    self.stack = [[UIStackView alloc] init];
    self.stack.axis = UILayoutConstraintAxisVertical;
    self.stack.alignment = UIStackViewAlignmentFill;
    self.stack.spacing = 14;
    self.stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.scrollView addSubview:self.stack];

    UILayoutGuide *content = self.scrollView.contentLayoutGuide;
    UILayoutGuide *frame = self.scrollView.frameLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [self.scrollView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [self.scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.scrollView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [self.stack.topAnchor constraintEqualToAnchor:content.topAnchor constant:14],
        [self.stack.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [self.stack.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],
        [self.stack.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-28],
        [self.stack.widthAnchor constraintEqualToAnchor:frame.widthAnchor constant:-40]
    ]];

    [self render];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    __weak typeof(self) weakSelf = self;
    [self.model fetchBadges:^(NSArray<TSBadgeItem *> *items) {
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        self.badges = items;
        self.badgesLoaded = YES;
        if (self.model.verified && !self.forceLogin) [self renderPreservingScroll];
    }];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)keyboardWillChange:(NSNotification *)note {
    NSValue *value = note.userInfo[UIKeyboardFrameEndUserInfoKey];
    if (!value) return;
    CGRect frame = [value CGRectValue];
    CGRect converted = [self.view convertRect:frame fromView:nil];
    CGFloat overlap = MAX(0, self.view.bounds.size.height - converted.origin.y);
    self.scrollView.contentInset = UIEdgeInsetsMake(0, 0, overlap, 0);
    self.scrollView.verticalScrollIndicatorInsets = UIEdgeInsetsMake(0, 0, overlap, 0);
}

- (void)add:(UIView *)view {
    [self.stack addArrangedSubview:view];
}

- (void)render {
    for (UIView *view in [self.stack.arrangedSubviews copy]) {
        [self.stack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    self.nicknameField = nil;
    self.codeField = nil;
    self.statusLabel = nil;
    self.codeBox = nil;
    self.codeLabel = nil;

    UILabel *title = TSLabel(@"Аккаунт TumanStore", 20, UIFontWeightSemibold, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    __weak typeof(self) weakSelf = self;
    UIButton *close = TSSymbolButton(@"xmark", @"✕", ^{ [weakSelf dismissAccount]; });
    close.accessibilityLabel = @"Закрыть";
    [self add:TSHStack(@[title, TSFlexSpacer(), close], 10, UIStackViewAlignmentCenter)];
    [self add:TSSpacer(2)];

    if (self.model.verified && !self.forceLogin) {
        [self buildAccountView];
    } else {
        [self buildLoginView];
    }
}

- (void)renderPreservingScroll {
    CGPoint offset = self.scrollView.contentOffset;
    [self render];
    [self.view layoutIfNeeded];
    CGFloat maxY = MAX(0, self.scrollView.contentSize.height - self.scrollView.bounds.size.height);
    [self.scrollView setContentOffset:CGPointMake(0, MIN(offset.y, maxY)) animated:NO];
}

- (void)dismissAccount {
    __weak typeof(self) weakSelf = self;
    [self dismissViewControllerAnimated:YES completion:^{
        __strong typeof(self) self = weakSelf;
        if (self.onChange) self.onChange();
    }];
}

#pragma mark - Login

- (void)buildLoginView {
    __weak typeof(self) weakSelf = self;
    UIStackView *cardStack = nil;
    UIView *card = TSCard(&cardStack, 28, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(18, 18, 18, 18));
    cardStack.spacing = 12;
    [cardStack addArrangedSubview:TSLabel(@"TUMA STORE", 11, UIFontWeightBold, TSThemePrimary(), 1, NSTextAlignmentNatural)];
    [cardStack addArrangedSubview:TSLabel(@"Вход в аккаунт", 20, UIFontWeightBold, TSThemeOnSurface(), 0, NSTextAlignmentNatural)];
    [cardStack addArrangedSubview:TSLabel(@"Введите ник в TikTok, нажмите «Получить код в TikTok» — код появится здесь и скопируется в буфер. Введите этот код ниже: аккаунт зарегистрируется сразу, а бейдж «Аккаунт подтверждён» будет выдан автоматически.", 13, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural)];

    UITextField *nick = [self makeField:@"Ник в TikTok" keyboard:UIKeyboardTypeDefault];
    nick.autocapitalizationType = UITextAutocapitalizationTypeNone;
    nick.autocorrectionType = UITextAutocorrectionTypeNo;
    nick.returnKeyType = UIReturnKeyNext;
    [nick addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull act) {
        [weakSelf.codeField becomeFirstResponder];
    }] forControlEvents:UIControlEventEditingDidEndOnExit];
    self.nicknameField = nick;
    [cardStack addArrangedSubview:nick];

    UITextField *code = [self makeField:@"Код из TikTok" keyboard:UIKeyboardTypeNumberPad];
    code.textContentType = UITextContentTypeOneTimeCode;
    self.codeField = code;
    [cardStack addArrangedSubview:code];

    UIView *box = [[UIView alloc] init];
    box.translatesAutoresizingMaskIntoConstraints = NO;
    box.backgroundColor = TSThemeSurfaceHighest();
    box.layer.cornerRadius = 16;
    box.layer.cornerCurve = kCACornerCurveContinuous;
    UILabel *codeText = TSLabel(@"", 28, UIFontWeightBold, TSThemePrimary(), 1, NSTextAlignmentCenter);
    [box addSubview:codeText];
    [NSLayoutConstraint activateConstraints:@[
        [codeText.topAnchor constraintEqualToAnchor:box.topAnchor constant:12],
        [codeText.bottomAnchor constraintEqualToAnchor:box.bottomAnchor constant:-12],
        [codeText.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:12],
        [codeText.trailingAnchor constraintEqualToAnchor:box.trailingAnchor constant:-12]
    ]];
    box.hidden = YES;
    self.codeLabel = codeText;
    self.codeBox = box;
    [cardStack addArrangedSubview:box];

    UILabel *status = TSLabel(@"", 13, UIFontWeightMedium, TSThemePrimary(), 0, NSTextAlignmentNatural);
    status.hidden = YES;
    self.statusLabel = status;
    [cardStack addArrangedSubview:status];

    [cardStack addArrangedSubview:TSPillButton(@"Получить код в TikTok", YES, 50, ^{ [weakSelf onSendCode]; })];
    [cardStack addArrangedSubview:TSPillButton(@"Открыть TikTok", NO, 44, ^{ [weakSelf onOpenTikTok]; })];
    [cardStack addArrangedSubview:TSPillButton(@"Войти", NO, 46, ^{ [weakSelf onLogin]; })];

    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    cancel.translatesAutoresizingMaskIntoConstraints = NO;
    [cancel setTitle:self.model.verified ? @"Назад к аккаунту" : @"Отмена" forState:UIControlStateNormal];
    [cancel setTitleColor:TSThemePrimary() forState:UIControlStateNormal];
    cancel.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    [cancel.heightAnchor constraintEqualToConstant:40].active = YES;
    [cancel addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull act) {
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        if (self.model.verified) {
            self.forceLogin = NO;
            [self render];
        } else {
            [self dismissAccount];
        }
    }] forControlEvents:UIControlEventTouchUpInside];
    [cardStack addArrangedSubview:cancel];
    [self add:card];
    [self add:TSLabel(@"Пароль не нужен. Код действует 10 минут. Бейдж и рамка профиля «Золотое затмение» сохраняются на этом устройстве.", 12, UIFontWeightRegular, TSThemeOutline(), 0, NSTextAlignmentCenter)];
}

- (UITextField *)makeField:(NSString *)placeholder keyboard:(UIKeyboardType)keyboard {
    UITextField *field = [[UITextField alloc] init];
    field.translatesAutoresizingMaskIntoConstraints = NO;
    field.backgroundColor = TSThemeSurfaceHighest();
    field.layer.cornerRadius = 14;
    field.layer.cornerCurve = kCACornerCurveContinuous;
    field.layer.borderWidth = 1;
    field.layer.borderColor = TSThemeOutlineVariant().CGColor;
    field.textColor = TSThemeOnSurface();
    field.tintColor = TSThemePrimary();
    field.font = [UIFont systemFontOfSize:15];
    field.keyboardAppearance = UIKeyboardAppearanceDark;
    field.keyboardType = keyboard;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.attributedPlaceholder = [[NSAttributedString alloc] initWithString:placeholder attributes:@{
        NSForegroundColorAttributeName: TSThemeOutline()
    }];
    UIView *padding = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 48)];
    field.leftView = padding;
    field.leftViewMode = UITextFieldViewModeAlways;
    [field.heightAnchor constraintEqualToConstant:48].active = YES;
    return field;
}

- (void)setStatus:(NSString *)text error:(BOOL)error {
    self.statusLabel.text = text;
    self.statusLabel.textColor = error ? TSThemeError() : TSThemePrimary();
    self.statusLabel.hidden = text.length == 0;
}

- (void)onSendCode {
    NSString *name = TSCleanNickname(self.nicknameField.text ?: @"");
    if (name.length == 0) {
        [self setStatus:@"Введите ник в TikTok." error:YES];
        [self.nicknameField becomeFirstResponder];
        return;
    }
    if (!TSValidNickname(name)) {
        [self setStatus:@"Ник: буквы, цифры, точка, дефис или _ (до 32 символов)." error:YES];
        [self.nicknameField becomeFirstResponder];
        return;
    }
    NSString *code = [NSString stringWithFormat:@"%06u", arc4random_uniform(1000000)];
    self.model.pendingCode = code;
    self.model.pendingUntil = [[NSDate date] timeIntervalSince1970] + 600;
    UIPasteboard.generalPasteboard.string = code;
    self.codeLabel.text = code;
    self.codeBox.hidden = NO;
    [self setStatus:[NSString stringWithFormat:@"Код %@ скопирован в буфер. Откройте TikTok, затем вернитесь и введите код ниже.", code] error:NO];
    [self.codeField becomeFirstResponder];
}

- (void)onOpenTikTok {
    NSArray<NSString *> *schemes = @[@"snssdk1233://", @"tiktok://", @"musical_ly://"];
    for (NSString *scheme in schemes) {
        NSURL *url = [NSURL URLWithString:scheme];
        if (url && [[UIApplication sharedApplication] canOpenURL:url]) {
            [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
            return;
        }
    }
    [self setStatus:@"TikTok не установлен. Установите Femboytt из карточки магазина." error:YES];
}

- (void)onLogin {
    NSString *name = TSCleanNickname(self.nicknameField.text ?: @"");
    NSString *code = [(self.codeField.text ?: @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (name.length == 0) {
        [self setStatus:@"Введите ник в TikTok." error:YES];
        [self.nicknameField becomeFirstResponder];
        return;
    }
    if (!TSValidNickname(name)) {
        [self setStatus:@"Ник: буквы, цифры, точка, дефис или _ (до 32 символов)." error:YES];
        [self.nicknameField becomeFirstResponder];
        return;
    }
    if (code.length == 0) {
        [self setStatus:@"Введите код, который показал TikTok." error:YES];
        [self.codeField becomeFirstResponder];
        return;
    }
    NSString *pending = self.model.pendingCode;
    NSTimeInterval until = self.model.pendingUntil;
    if (pending.length == 0 || until < [[NSDate date] timeIntervalSince1970]) {
        [self setStatus:@"Код устарел. Нажмите «Получить код в TikTok» ещё раз." error:YES];
        return;
    }
    if (![pending isEqualToString:code]) {
        [self setStatus:@"Неверный код. Посмотрите код в табличке TikTok." error:YES];
        [self.codeField becomeFirstResponder];
        return;
    }
    self.model.nickname = name;
    self.model.pendingCode = @"";
    self.model.pendingUntil = 0;
    self.forceLogin = NO;
    [self.view endEditing:YES];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Аккаунт зарегистрирован"
                                                                   message:@"Бейдж подтверждённого аккаунта выдан!"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"Понятно" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        if (self.onChange) self.onChange();
        [self render];
        [self.scrollView setContentOffset:CGPointZero animated:NO];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

#pragma mark - Verified account

- (void)buildAccountView {
    __weak typeof(self) weakSelf = self;
    UIStackView *cardStack = nil;
    UIView *card = TSCard(&cardStack, 28, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(18, 18, 18, 18));
    cardStack.spacing = 12;
    cardStack.alignment = UIStackViewAlignmentFill;
    TSAvatarView *avatar = [[TSAvatarView alloc] initWithSize:108 showBadge:YES];
    [cardStack addArrangedSubview:TSHStack(@[TSFlexSpacer(), avatar, TSFlexSpacer()], 0, UIStackViewAlignmentCenter)];
    [cardStack addArrangedSubview:TSLabel([NSString stringWithFormat:@"@%@", self.model.nickname], 22, UIFontWeightBold, TSThemeOnSurface(), 1, NSTextAlignmentCenter)];

    UILabel *badgeLabel = TSLabel(@"✓ Аккаунт подтверждён", 13, UIFontWeightSemibold, TSThemeGreen(), 1, NSTextAlignmentNatural);
    UIView *badgePill = [[UIView alloc] init];
    badgePill.translatesAutoresizingMaskIntoConstraints = NO;
    badgePill.backgroundColor = TSThemeGreenBg();
    badgePill.layer.cornerRadius = 16;
    badgePill.layer.cornerCurve = kCACornerCurveContinuous;
    [badgePill addSubview:badgeLabel];
    [NSLayoutConstraint activateConstraints:@[
        [badgeLabel.topAnchor constraintEqualToAnchor:badgePill.topAnchor constant:7],
        [badgeLabel.bottomAnchor constraintEqualToAnchor:badgePill.bottomAnchor constant:-7],
        [badgeLabel.leadingAnchor constraintEqualToAnchor:badgePill.leadingAnchor constant:14],
        [badgeLabel.trailingAnchor constraintEqualToAnchor:badgePill.trailingAnchor constant:-14]
    ]];
    [cardStack addArrangedSubview:TSHStack(@[TSFlexSpacer(), badgePill, TSFlexSpacer()], 0, UIStackViewAlignmentCenter)];
    [cardStack addArrangedSubview:TSLabel(@"Аккаунт подтверждён · рамка: «Золотое затмение».", 13, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentCenter)];

    [cardStack addArrangedSubview:TSPillButton(@"Сменить аккаунт", NO, 46, ^{
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        self.forceLogin = YES;
        [self render];
        [self.scrollView setContentOffset:CGPointZero animated:NO];
    })];
    UIButton *logout = TSPillButton(@"Выйти из аккаунта", NO, 46, ^{
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        [self.model logout];
        self.forceLogin = NO;
        if (self.onChange) self.onChange();
        [self render];
    });
    [logout setTitleColor:TSThemeError() forState:UIControlStateNormal];
    [cardStack addArrangedSubview:logout];
    [self add:card];

    [self add:TSSection(@"Бейджи аккаунта")];
    UIStackView *badgeStack = nil;
    UIView *badgeCard = TSCard(&badgeStack, 20, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(18, 18, 18, 18));
    [badgeStack addArrangedSubview:TSLabel(@"Нажми на бейдж, чтобы посмотреть, что он значит.", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural)];
    [badgeStack addArrangedSubview:[self makeOwnBadgeRow]];
    if (self.badgesLoaded) {
        for (TSBadgeItem *item in self.badges) {
            [badgeStack addArrangedSubview:TSSpacer(4)];
            [badgeStack addArrangedSubview:[self makeBadgeRow:item]];
        }
        if (self.badges.count == 0) {
            [badgeStack addArrangedSubview:TSLabel(@"У аккаунта пока нет других бейджей.", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural)];
        }
    } else {
        [badgeStack addArrangedSubview:TSLabel(@"Загружаю остальные бейджи…", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural)];
    }
    [self add:badgeCard];
}

- (UIView *)makeOwnBadgeRow {
    UIImage *image = TSBundleImage(@"verified_badge") ?: [UIImage systemImageNamed:@"checkmark.seal.fill"];
    UIImageView *imageView = [[UIImageView alloc] initWithImage:image];
    imageView.translatesAutoresizingMaskIntoConstraints = NO;
    imageView.contentMode = UIViewContentModeScaleAspectFit;
    imageView.tintColor = TSThemePrimary();
    [imageView.widthAnchor constraintEqualToConstant:42].active = YES;
    [imageView.heightAnchor constraintEqualToConstant:42].active = YES;
    UILabel *title = TSLabel(@"Подтверждённый аккаунт", 14.5, UIFontWeightSemibold, TSThemeOnSurface(), 0, NSTextAlignmentNatural);
    UILabel *text = TSLabel([NSString stringWithFormat:@"Аккаунт @%@ зарегистрирован в TumanStore. Бейдж с облачком и луной выдаётся автоматически каждому аккаунту сразу после ввода кода из TikTok.", self.model.nickname],
                            12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    UIStackView *texts = TSVStack(@[title, text], 2, UIStackViewAlignmentFill);
    UIStackView *row = TSHStack(@[imageView, texts], 12, UIStackViewAlignmentTop);
    UIView *container = [[UIView alloc] init];
    container.translatesAutoresizingMaskIntoConstraints = NO;
    container.backgroundColor = TSThemeSurfaceHighest();
    container.layer.cornerRadius = 16;
    container.layer.cornerCurve = kCACornerCurveContinuous;
    [container addSubview:row];
    [NSLayoutConstraint activateConstraints:@[
        [row.topAnchor constraintEqualToAnchor:container.topAnchor constant:12],
        [row.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-12],
        [row.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:12],
        [row.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-12]
    ]];
    return container;
}

- (UIView *)makeBadgeRow:(TSBadgeItem *)item {
    unsigned int hex = 0xB388FF;
    [[NSScanner scannerWithString:item.colour ?: @""] scanHexInt:&hex];
    UIView *dot = [[UIView alloc] init];
    dot.translatesAutoresizingMaskIntoConstraints = NO;
    dot.backgroundColor = [UIColor ts_colorWithHex:hex];
    dot.layer.cornerRadius = 9;
    [dot.widthAnchor constraintEqualToConstant:18].active = YES;
    [dot.heightAnchor constraintEqualToConstant:18].active = YES;
    UILabel *title = TSLabel(item.title ?: @"Бейдж", 14, UIFontWeightSemibold, TSThemeOnSurface(), 0, NSTextAlignmentNatural);
    UILabel *text = TSLabel(item.text ?: @"", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    UIStackView *texts = TSVStack(@[title, text], 2, UIStackViewAlignmentFill);
    UIStackView *row = TSHStack(@[dot, texts], 12, UIStackViewAlignmentTop);
    UIView *container = [[UIView alloc] init];
    container.translatesAutoresizingMaskIntoConstraints = NO;
    container.backgroundColor = TSThemeSurfaceHighest();
    container.layer.cornerRadius = 16;
    container.layer.cornerCurve = kCACornerCurveContinuous;
    [container addSubview:row];
    [NSLayoutConstraint activateConstraints:@[
        [row.topAnchor constraintEqualToAnchor:container.topAnchor constant:11],
        [row.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-11],
        [row.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:12],
        [row.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-12]
    ]];
    return container;
}

@end
