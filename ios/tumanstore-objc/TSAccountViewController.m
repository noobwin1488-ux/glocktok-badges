#import "TSApp.h"

#pragma mark - Avatar

@implementation TSAvatarView {
    CGFloat _size;
    UIImageView *_frameView;
    UIImageView *_badgeView;
}

@synthesize showsFrame = _showsFrame;
@synthesize showsBadge = _showsBadge;

- (instancetype)initWithSize:(CGFloat)size showBadge:(BOOL)showBadge {
    return [self initWithSize:size showBadge:showBadge showsFrame:NO];
}

- (instancetype)initWithSize:(CGFloat)size showBadge:(BOOL)showBadge showsFrame:(BOOL)showsFrame {
    self = [super initWithFrame:CGRectMake(0, 0, size, size)];
    if (!self) return nil;
    _size = size;
    _showsBadge = showBadge;
    _showsFrame = showsFrame;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    [self.widthAnchor constraintEqualToConstant:size].active = YES;
    [self.heightAnchor constraintEqualToConstant:size].active = YES;
    self.backgroundColor = UIColor.clearColor;
    self.clipsToBounds = NO;

    CGFloat inset = MAX(3.0, size * 0.055);
    UIView *circle = [[UIView alloc] init];
    circle.translatesAutoresizingMaskIntoConstraints = NO;
    circle.backgroundColor = TSThemePrimaryContainer();
    circle.layer.cornerRadius = (size - inset * 2.0) / 2.0;
    circle.layer.cornerCurve = kCACornerCurveContinuous;
    circle.layer.borderWidth = MAX(1.5, size * 0.025);
    circle.layer.borderColor = [TSThemePrimary() colorWithAlphaComponent:0.85].CGColor;
    circle.layer.masksToBounds = YES;
    [self addSubview:circle];
    [NSLayoutConstraint activateConstraints:@[
        [circle.topAnchor constraintEqualToAnchor:self.topAnchor constant:inset],
        [circle.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-inset],
        [circle.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:inset],
        [circle.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-inset]
    ]];

    NSString *nickname = [TSStoreModel shared].nickname;
    NSString *initial = nickname.length > 0 ? [[nickname substringToIndex:1] uppercaseString] : @"T";
    UILabel *glyph = TSLabel(initial, size * 0.40, UIFontWeightBold, TSThemeOnPrimaryContainer(), 1, NSTextAlignmentCenter);
    [circle addSubview:glyph];
    [NSLayoutConstraint activateConstraints:@[
        [glyph.centerXAnchor constraintEqualToAnchor:circle.centerXAnchor],
        [glyph.centerYAnchor constraintEqualToAnchor:circle.centerYAnchor]
    ]];

    if (showsFrame) {
        UIImage *frameImage = TSBundleImage(@"frame_glock_tech1");
        if (frameImage) {
            _frameView = [[UIImageView alloc] initWithImage:frameImage];
            _frameView.translatesAutoresizingMaskIntoConstraints = NO;
            _frameView.contentMode = UIViewContentModeScaleAspectFit;
            _frameView.userInteractionEnabled = NO;
            [self addSubview:_frameView];
            [NSLayoutConstraint activateConstraints:@[
                [_frameView.topAnchor constraintEqualToAnchor:self.topAnchor constant:-size * 0.05],
                [_frameView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:size * 0.05],
                [_frameView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:-size * 0.05],
                [_frameView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:size * 0.05]
            ]];
        }
    }

    if (showBadge) {
        CGFloat badgeSize = size * 0.42;
        UIImage *badgeImage = TSBundleImage(@"verified_badge");
        _badgeView = [[UIImageView alloc] init];
        _badgeView.translatesAutoresizingMaskIntoConstraints = NO;
        _badgeView.contentMode = UIViewContentModeScaleAspectFit;
        _badgeView.userInteractionEnabled = NO;
        if (badgeImage) {
            _badgeView.image = badgeImage;
        } else {
            UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:badgeSize * 0.8 weight:UIImageSymbolWeightSemibold];
            _badgeView.image = [UIImage systemImageNamed:@"checkmark.seal.fill" withConfiguration:config];
            _badgeView.tintColor = TSThemeGreen();
        }
        [self addSubview:_badgeView];
        [NSLayoutConstraint activateConstraints:@[
            [_badgeView.widthAnchor constraintEqualToConstant:badgeSize],
            [_badgeView.heightAnchor constraintEqualToConstant:badgeSize],
            [_badgeView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:size * 0.03],
            [_badgeView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-size * 0.01]
        ]];
    }
    return self;
}

@end

#pragma mark - Account controller

@interface TSAccountViewController () <UITextFieldDelegate>
@property (nonatomic, strong) TSStoreModel *model;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *stack;
@property (nonatomic, strong) TSGlassView *card;
@property (nonatomic, assign) BOOL forceLogin;
@property (nonatomic, strong, nullable) UITextField *nicknameField;
@property (nonatomic, strong, nullable) UITextField *codeField;
@property (nonatomic, strong, nullable) UILabel *statusLabel;
@property (nonatomic, copy) NSArray<TSBadgeItem *> *badges;
@property (nonatomic, assign) BOOL badgesLoaded;
@end

@implementation TSAccountViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.model = [TSStoreModel shared];
    self.badges = @[];
    self.view.opaque = NO;
    self.view.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.32];

    UIControl *dim = [[UIControl alloc] init];
    dim.translatesAutoresizingMaskIntoConstraints = NO;
    dim.backgroundColor = UIColor.clearColor;
    [dim addTarget:self action:@selector(onDimTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:dim];

    self.card = [[TSGlassView alloc] initWithColor:TSThemeSurfaceHigh() radius:28 alpha:0.985 border:YES];
    self.card.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.card];

    self.scrollView = [[UIScrollView alloc] init];
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.showsVerticalScrollIndicator = NO;
    self.scrollView.backgroundColor = UIColor.clearColor;
    self.scrollView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    self.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.card addSubview:self.scrollView];

    self.stack = [[UIStackView alloc] init];
    self.stack.axis = UILayoutConstraintAxisVertical;
    self.stack.alignment = UIStackViewAlignmentFill;
    self.stack.spacing = 0;
    self.stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.scrollView addSubview:self.stack];

    UILayoutGuide *content = self.scrollView.contentLayoutGuide;
    UILayoutGuide *frame = self.scrollView.frameLayoutGuide;
    NSLayoutConstraint *contentHeight = [self.scrollView.heightAnchor constraintEqualToAnchor:content.heightAnchor];
    contentHeight.priority = UILayoutPriorityDefaultHigh;

    [NSLayoutConstraint activateConstraints:@[
        [dim.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [dim.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [dim.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [dim.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [self.card.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.card.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],
        [self.card.widthAnchor constraintEqualToAnchor:self.view.widthAnchor multiplier:0.92],
        [self.card.topAnchor constraintGreaterThanOrEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:12],
        [self.card.bottomAnchor constraintLessThanOrEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor constant:-12],
        [self.card.heightAnchor constraintLessThanOrEqualToAnchor:self.view.heightAnchor multiplier:0.86],

        [self.scrollView.topAnchor constraintEqualToAnchor:self.card.topAnchor],
        [self.scrollView.bottomAnchor constraintEqualToAnchor:self.card.bottomAnchor],
        [self.scrollView.leadingAnchor constraintEqualToAnchor:self.card.leadingAnchor],
        [self.scrollView.trailingAnchor constraintEqualToAnchor:self.card.trailingAnchor],
        contentHeight,

        [self.stack.topAnchor constraintEqualToAnchor:content.topAnchor constant:24],
        [self.stack.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:24],
        [self.stack.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-24],
        [self.stack.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-16],
        [self.stack.widthAnchor constraintEqualToAnchor:frame.widthAnchor constant:-48]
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
    CGRect keyboard = [value CGRectValue];
    CGRect converted = [self.view convertRect:keyboard fromView:nil];
    CGFloat overlap = MAX(0, self.view.bounds.size.height - converted.origin.y);
    if (self.view.window == nil) overlap = 0;
    NSTimeInterval duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    [UIView animateWithDuration:duration animations:^{
        self.scrollView.contentInset = UIEdgeInsetsMake(0, 0, overlap, 0);
        self.scrollView.verticalScrollIndicatorInsets = UIEdgeInsetsMake(0, 0, overlap, 0);
    }];
}

- (void)onDimTapped {
    [self dismissAccount];
}

#pragma mark - Layout

- (void)add:(UIView *)view {
    [self.stack addArrangedSubview:view];
}

- (void)gap:(CGFloat)height {
    if (height > 0) [self.stack addArrangedSubview:TSSpacer(height)];
}

- (UIView *)padView:(UIView *)view left:(CGFloat)left right:(CGFloat)right {
    UIView *box = [[UIView alloc] init];
    box.translatesAutoresizingMaskIntoConstraints = NO;
    [box addSubview:view];
    [NSLayoutConstraint activateConstraints:@[
        [view.topAnchor constraintEqualToAnchor:box.topAnchor],
        [view.bottomAnchor constraintEqualToAnchor:box.bottomAnchor],
        [view.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:left],
        [view.trailingAnchor constraintEqualToAnchor:box.trailingAnchor constant:-right]
    ]];
    return box;
}

- (NSAttributedString *)attributed:(NSString *)text size:(CGFloat)size weight:(UIFontWeight)weight
                             color:(UIColor *)color lineSpacing:(CGFloat)lineSpacing {
    NSMutableParagraphStyle *style = [[NSMutableParagraphStyle alloc] init];
    style.lineSpacing = lineSpacing;
    style.lineBreakMode = NSLineBreakByWordWrapping;
    return [[NSAttributedString alloc] initWithString:text ?: @"" attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:size weight:weight],
        NSForegroundColorAttributeName: color,
        NSParagraphStyleAttributeName: style
    }];
}

- (void)render {
    for (UIView *view in [self.stack.arrangedSubviews copy]) {
        [self.stack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    self.nicknameField = nil;
    self.codeField = nil;
    self.statusLabel = nil;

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
    [self.view endEditing:YES];
    [self dismissViewControllerAnimated:YES completion:^{
        __strong typeof(self) self = weakSelf;
        if (self.onChange) self.onChange();
    }];
}

#pragma mark - Login

- (void)buildLoginView {
    __weak typeof(self) weakSelf = self;

    UILabel *kicker = TSLabel(@"TUMANSTORE", 11, UIFontWeightBold, TSThemePrimary(), 1, NSTextAlignmentNatural);
    kicker.attributedText = [[NSAttributedString alloc] initWithString:@"TUMANSTORE" attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:11 weight:UIFontWeightBold],
        NSForegroundColorAttributeName: TSThemePrimary(),
        NSKernAttributeName: @1.4
    }];
    [self add:kicker];
    [self gap:4];

    [self add:TSLabel(@"Вход в аккаунт", 24, UIFontWeightMedium, TSThemeOnSurface(), 0, NSTextAlignmentNatural)];
    [self gap:6];

    UILabel *hint = TSLabel(@"", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    hint.attributedText = [self attributed:@"Введите ник в TikTok, нажмите «Получить код в TikTok» — в TikTok появится табличка с кодом. Введите этот код здесь: аккаунт зарегистрируется сразу, а бейдж «Аккаунт подтверждён» будет выдан автоматически."
                                     size:12.5 weight:UIFontWeightRegular color:TSThemeVariant() lineSpacing:2.8];
    [self add:hint];
    [self gap:14];

    UITextField *nick = [self makeField:@"Ник в TikTok" keyboard:UIKeyboardTypeDefault];
    nick.autocapitalizationType = UITextAutocapitalizationTypeNone;
    nick.autocorrectionType = UITextAutocorrectionTypeNo;
    nick.returnKeyType = UIReturnKeyNext;
    nick.delegate = self;
    self.nicknameField = nick;
    [self add:nick];
    [self gap:10];

    UITextField *code = [self makeField:@"Код из TikTok" keyboard:UIKeyboardTypeNumberPad];
    code.textContentType = UITextContentTypeOneTimeCode;
    code.returnKeyType = UIReturnKeyDone;
    code.delegate = self;
    self.codeField = code;
    [self add:code];
    [self gap:6];

    UILabel *status = TSLabel(@"", 13, UIFontWeightMedium, TSThemePrimary(), 0, NSTextAlignmentNatural);
    status.hidden = YES;
    self.statusLabel = status;
    [self add:status];
    [self gap:12];

    [self add:TSPillButton(@"Получить код в TikTok", YES, 50, ^{ [weakSelf onSendCode]; })];
    [self gap:8];
    UIButton *submit = TSPillButton(@"Войти", NO, 50, ^{ [weakSelf onLogin]; });
    [self add:submit];
    [self gap:4];

    NSString *cancelTitle = self.model.verified ? @"Назад к аккаунту" : @"Отмена";
    UIButton *cancel = TSPlainButton(cancelTitle, 14, UIFontWeightMedium, TSThemePrimary(), ^{
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        if (self.model.verified) {
            self.forceLogin = NO;
            [self renderPreservingScroll];
        } else {
            [self dismissAccount];
        }
    });
    [cancel.heightAnchor constraintGreaterThanOrEqualToConstant:42].active = YES;
    [self add:cancel];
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
    field.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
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
    [field addTarget:self action:@selector(fieldEditingBegan:) forControlEvents:UIControlEventEditingDidBegin];
    [field addTarget:self action:@selector(fieldEditingEnded:) forControlEvents:UIControlEventEditingDidEnd];
    return field;
}

- (void)fieldEditingBegan:(UITextField *)field {
    field.layer.borderColor = TSThemePrimary().CGColor;
    field.layer.borderWidth = 1.5;
}

- (void)fieldEditingEnded:(UITextField *)field {
    field.layer.borderColor = TSThemeOutlineVariant().CGColor;
    field.layer.borderWidth = 1.0;
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    if (textField == self.nicknameField) {
        [self.codeField becomeFirstResponder];
        return NO;
    }
    [textField resignFirstResponder];
    return YES;
}

- (void)setStatus:(NSString *)text error:(BOOL)error {
    if (!self.statusLabel) return;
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

    BOOL openedTikTok = NO;
    NSArray<NSString *> *schemes = @[@"snssdk1233://", @"tiktok://", @"musical_ly://"];
    for (NSString *scheme in schemes) {
        NSURL *url = [NSURL URLWithString:scheme];
        if (url && [[UIApplication sharedApplication] canOpenURL:url]) {
            [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
            openedTikTok = YES;
            break;
        }
    }
    if (openedTikTok) {
        [self setStatus:[NSString stringWithFormat:@"Код %@ скопирован в буфер и отправлен в TikTok. Вернитесь сюда, введите его ниже и нажмите «Войти».", code] error:NO];
    } else {
        [self setStatus:[NSString stringWithFormat:@"Код %@ скопирован в буфер. Откройте TikTok, затем вернитесь и введите код ниже.", code] error:NO];
    }
    [self.codeField becomeFirstResponder];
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

    __weak typeof(self) weakSelf = self;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Аккаунт зарегистрирован"
                                                                   message:@"Бейдж подтверждённого аккаунта выдан!"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Понятно" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        if (self.onChange) self.onChange();
        [self render];
        [self.scrollView setContentOffset:CGPointZero animated:NO];
        [self.model fetchBadges:^(NSArray<TSBadgeItem *> *items) {
            __strong typeof(self) self = weakSelf;
            if (!self) return;
            self.badges = items;
            self.badgesLoaded = YES;
            if (self.model.verified && !self.forceLogin) [self renderPreservingScroll];
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

#pragma mark - Verified account

- (BOOL)hasProfileFrame {
    return [self.model.nickname caseInsensitiveCompare:@"glock_tech1"] == NSOrderedSame;
}

- (UIView *)verifiedChip {
    UIView *chip = TSRoundView(TSThemeSurfaceHighest(), 14);
    UIImage *badgeImage = TSBundleImage(@"verified_badge");
    UIImageView *icon = nil;
    if (badgeImage) {
        icon = [[UIImageView alloc] initWithImage:badgeImage];
        icon.contentMode = UIViewContentModeScaleAspectFit;
    } else {
        icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"checkmark.seal.fill"]];
        icon.contentMode = UIViewContentModeScaleAspectFit;
        icon.tintColor = TSThemeGreen();
    }
    icon.translatesAutoresizingMaskIntoConstraints = NO;
    [icon.widthAnchor constraintEqualToConstant:22].active = YES;
    [icon.heightAnchor constraintEqualToConstant:16].active = YES;

    UILabel *label = TSLabel(@"Подтверждённый аккаунт", 11.5, UIFontWeightMedium, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    UIStackView *row = TSHStack(@[icon, label], 5, UIStackViewAlignmentCenter);
    [chip addSubview:row];
    [NSLayoutConstraint activateConstraints:@[
        [row.topAnchor constraintEqualToAnchor:chip.topAnchor constant:5],
        [row.bottomAnchor constraintEqualToAnchor:chip.bottomAnchor constant:-5],
        [row.leadingAnchor constraintEqualToAnchor:chip.leadingAnchor constant:10],
        [row.trailingAnchor constraintEqualToAnchor:chip.trailingAnchor constant:-12]
    ]];
    [chip setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [chip setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    return chip;
}

- (void)buildAccountView {
    __weak typeof(self) weakSelf = self;
    BOOL frame = [self hasProfileFrame];

    TSAvatarView *avatar = [[TSAvatarView alloc] initWithSize:78 showBadge:YES showsFrame:frame];
    UILabel *kicker = TSLabel(@"АККАУНТ TUMANSTORE", 11, UIFontWeightBold, TSThemePrimary(), 1, NSTextAlignmentNatural);
    kicker.attributedText = [[NSAttributedString alloc] initWithString:@"АККАУНТ TUMANSTORE" attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:11 weight:UIFontWeightBold],
        NSForegroundColorAttributeName: TSThemePrimary(),
        NSKernAttributeName: @1.2
    }];
    UILabel *nick = TSLabel([NSString stringWithFormat:@"@%@", self.model.nickname], 22, UIFontWeightMedium, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    nick.lineBreakMode = NSLineBreakByTruncatingTail;
    UIView *chip = [self verifiedChip];
    UIStackView *chipRow = TSHStack(@[chip, TSFlexSpacer()], 0, UIStackViewAlignmentCenter);
    UIStackView *info = TSVStack(@[kicker, nick, TSSpacer(6), chipRow], 0, UIStackViewAlignmentFill);
    [info setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    UIView *infoBox = [self padView:info left:14 right:0];
    [infoBox setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    UIStackView *head = TSHStack(@[avatar, infoBox], 0, UIStackViewAlignmentCenter);
    [self add:head];
    [self gap:10];

    NSString *accountInfoText = [NSString stringWithFormat:@"Аккаунт подтверждён · рамка: %@",
                                 frame ? @"«Золотое затмение»" : @"обычная"];
    UILabel *accountInfo = TSLabel(accountInfoText, 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    accountInfo.attributedText = [self attributed:accountInfoText size:12.5 weight:UIFontWeightRegular color:TSThemeVariant() lineSpacing:2.4];
    [self add:accountInfo];
    [self gap:14];

    [self add:TSLabel(@"Бейджи аккаунта", 16, UIFontWeightMedium, TSThemeOnSurface(), 1, NSTextAlignmentNatural)];
    UILabel *badgeHint = TSLabel(@"Нажми на бейдж, чтобы посмотреть, что он значит.", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    badgeHint.attributedText = [self attributed:badgeHint.text size:12.5 weight:UIFontWeightRegular color:TSThemeVariant() lineSpacing:2.2];
    [self add:[self padView:badgeHint left:0 right:0]];
    [self gap:8];

    UIStackView *table = TSVStack(@[], 6, UIStackViewAlignmentFill);
    NSString *ownText = [NSString stringWithFormat:@"Аккаунт @%@ зарегистрирован в TumanStore. Бейдж с облачком и луной выдаётся автоматически каждому аккаунту сразу после ввода кода из TikTok.", self.model.nickname];
    [table addArrangedSubview:[self makeBadgeRowTitle:@"Подтверждённый аккаунт"
                                               text:ownText
                                             colour:@"71F29B"
                                            verified:YES]];
    if (self.badgesLoaded) {
        for (TSBadgeItem *item in self.badges) {
            [table addArrangedSubview:[self makeBadgeRowTitle:item.title ?: @"Бейдж"
                                                         text:item.text ?: @""
                                                       colour:item.colour ?: @"B388FF"
                                                     verified:NO]];
        }
        if (self.badges.count == 0) {
            UILabel *none = TSLabel(@"У аккаунта пока нет других бейджей.", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
            [table addArrangedSubview:[self padView:none left:10 right:10]];
        }
    } else {
        UILabel *wait = TSLabel(@"Загружаю остальные бейджи…", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
        [table addArrangedSubview:[self padView:wait left:10 right:10]];
    }
    [self add:table];
    [self gap:10];

    UIButton *switchAccount = TSPlainButton(@"Сменить аккаунт", 14, UIFontWeightMedium, TSThemePrimary(), ^{
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        [self.model logout];
        self.forceLogin = YES;
        [self render];
        [self.scrollView setContentOffset:CGPointZero animated:NO];
        if (self.onChange) self.onChange();
    });
    switchAccount.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    [switchAccount setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    [switchAccount setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    UIButton *close = TSPillButton(@"Закрыть", YES, 46, ^{ [weakSelf dismissAccount]; });
    [close setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [close setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    UIStackView *actions = TSHStack(@[switchAccount, close], 8, UIStackViewAlignmentCenter);
    [self add:actions];
    [self gap:2];

    UIButton *refresh = TSPlainButton(@"Обновить данные TikTok", 13, UIFontWeightMedium, TSThemePrimary(), ^{ [weakSelf refreshTikTokAccount]; });
    refresh.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    [refresh setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    [refresh setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    UIButton *logout = TSPlainButton(@"Выйти из аккаунта", 13, UIFontWeightMedium, TSThemeError(), ^{ [weakSelf logoutAccount]; });
    logout.contentHorizontalAlignment = UIControlContentHorizontalAlignmentRight;
    [logout setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [logout setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    UIStackView *second = TSHStack(@[refresh, logout], 8, UIStackViewAlignmentCenter);
    [self add:second];
}

- (UIView *)makeBadgeRowTitle:(NSString *)title text:(NSString *)text colour:(NSString *)colourHex verified:(BOOL)verified {
    UIView *row = [[UIView alloc] init];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    row.backgroundColor = verified ? TSThemeSurfaceHighest() : TSThemeSurfaceLow();
    row.layer.cornerRadius = 20;
    row.layer.cornerCurve = kCACornerCurveContinuous;
    row.layer.masksToBounds = YES;

    UIView *iconArea = nil;
    if (verified) {
        UIImage *image = TSBundleImage(@"verified_badge");
        UIImageView *imageView = [[UIImageView alloc] init];
        imageView.translatesAutoresizingMaskIntoConstraints = NO;
        imageView.contentMode = UIViewContentModeScaleAspectFit;
        if (image) {
            imageView.image = image;
        } else {
            imageView.image = [UIImage systemImageNamed:@"checkmark.seal.fill"];
            imageView.tintColor = TSThemeGreen();
        }
        [imageView.widthAnchor constraintEqualToConstant:32].active = YES;
        [imageView.heightAnchor constraintEqualToConstant:23].active = YES;
        iconArea = imageView;
    } else {
        unsigned int hex = 0xB388FF;
        [[NSScanner scannerWithString:colourHex ?: @""] scanHexInt:&hex];
        UIView *dot = TSRoundView([UIColor ts_colorWithHex:hex], 8);
        [dot.widthAnchor constraintEqualToConstant:16].active = YES;
        [dot.heightAnchor constraintEqualToConstant:16].active = YES;
        UIView *wrapper = [[UIView alloc] init];
        wrapper.translatesAutoresizingMaskIntoConstraints = NO;
        [wrapper addSubview:dot];
        [NSLayoutConstraint activateConstraints:@[
            [wrapper.widthAnchor constraintEqualToConstant:32],
            [dot.centerXAnchor constraintEqualToAnchor:wrapper.centerXAnchor],
            [dot.centerYAnchor constraintEqualToAnchor:wrapper.centerYAnchor],
            [dot.topAnchor constraintGreaterThanOrEqualToAnchor:wrapper.topAnchor],
            [dot.bottomAnchor constraintLessThanOrEqualToAnchor:wrapper.bottomAnchor]
        ]];
        iconArea = wrapper;
    }

    UILabel *titleLabel = TSLabel(title ?: @"Бейдж", 14, UIFontWeightMedium, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    UILabel *textLabel = TSLabel(text ?: @"", 12, UIFontWeightRegular, TSThemeVariant(), 1, NSTextAlignmentNatural);
    textLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    UIStackView *words = TSVStack(@[titleLabel, textLabel], 2, UIStackViewAlignmentFill);
    UIView *wordsBox = [self padView:words left:12 right:8];
    [wordsBox setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    UILabel *arrow = TSLabel(@"›", 22, UIFontWeightRegular, TSThemePrimary(), 1, NSTextAlignmentNatural);
    [arrow setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    UIStackView *content = TSHStack(@[iconArea, wordsBox, arrow], 0, UIStackViewAlignmentCenter);
    [row addSubview:content];
    [NSLayoutConstraint activateConstraints:@[
        [content.topAnchor constraintEqualToAnchor:row.topAnchor constant:12],
        [content.bottomAnchor constraintEqualToAnchor:row.bottomAnchor constant:-12],
        [content.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:12],
        [content.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-12]
    ]];

    UIButton *overlay = [UIButton buttonWithType:UIButtonTypeCustom];
    overlay.translatesAutoresizingMaskIntoConstraints = NO;
    overlay.backgroundColor = UIColor.clearColor;
    NSString *meaning = text ?: @"";
    [overlay addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull act) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title ?: @"Бейдж" message:meaning preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"Понятно" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    }] forControlEvents:UIControlEventTouchUpInside];
    [row addSubview:overlay];
    [NSLayoutConstraint activateConstraints:@[
        [overlay.topAnchor constraintEqualToAnchor:row.topAnchor],
        [overlay.bottomAnchor constraintEqualToAnchor:row.bottomAnchor],
        [overlay.leadingAnchor constraintEqualToAnchor:row.leadingAnchor],
        [overlay.trailingAnchor constraintEqualToAnchor:row.trailingAnchor]
    ]];
    return row;
}

- (void)refreshTikTokAccount {
    __weak typeof(self) weakSelf = self;
    [self.model fetchBadges:^(NSArray<TSBadgeItem *> *items) {
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        self.badges = items;
        self.badgesLoaded = YES;
        [self renderPreservingScroll];
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Данные TikTok обновлены"
                                                                       message:@"Бейджи аккаунта обновлены."
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"Понятно" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    }];
}

- (void)logoutAccount {
    [self.model logout];
    self.forceLogin = NO;
    [self.view endEditing:YES];
    if (self.onChange) self.onChange();
    __weak typeof(self) weakSelf = self;
    [self dismissViewControllerAnimated:YES completion:^{
        __strong typeof(self) self = weakSelf;
        if (self.onChange) self.onChange();
    }];
}

@end
