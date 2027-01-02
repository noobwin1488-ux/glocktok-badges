#import "TSApp.h"

typedef NS_ENUM(NSInteger, TSScreen) {
    TSScreenHome,
    TSScreenDetail,
    TSScreenSettings
};

@interface TSStoreViewController () <TSStoreDownloaderDelegate, UIGestureRecognizerDelegate>
@property (nonatomic, strong) TSStoreModel *model;
@property (nonatomic, strong) TSStoreDownloader *downloader;
@property (nonatomic, strong) TSLiquidBackdropView *backdrop;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *stack;
@property (nonatomic, assign) TSScreen screen;
@property (nonatomic, assign) BOOL changelogExpanded;
@property (nonatomic, assign) BOOL notesExpanded;
@property (nonatomic, assign) BOOL manifestChecked;
@property (nonatomic, assign) BOOL manifestOk;

// Home
@property (nonatomic, strong, nullable) UILabel *homeSubtitleLabel;
@property (nonatomic, strong, nullable) UILabel *homeChannelLabel;
@property (nonatomic, strong, nullable) UILabel *homeStatusLabel;
@property (nonatomic, strong, nullable) UILabel *homeNotesLabel;

// Detail
@property (nonatomic, strong, nullable) UILabel *detailSubtitleLabel;
@property (nonatomic, strong, nullable) UILabel *detailChannelLabel;
@property (nonatomic, strong, nullable) UILabel *detailInstalledChipLabel;
@property (nonatomic, strong, nullable) UILabel *detailDescriptionLabel;
@property (nonatomic, strong, nullable) UILabel *detailStatusLabel;
@property (nonatomic, strong, nullable) UILabel *detailVersionSubLabel;
@property (nonatomic, strong, nullable) UILabel *detailNotesLabel;
@property (nonatomic, strong, nullable) UIButton *detailNotesToggle;

// Settings
@property (nonatomic, strong, nullable) UILabel *settingsStatusLabel;
@property (nonatomic, strong, nullable) UILabel *settingsNotesLabel;
@property (nonatomic, strong, nullable) UIButton *settingsUpdateButton;
@property (nonatomic, strong, nullable) UILabel *settingsDiagLabel;
@property (nonatomic, strong, nullable) TSGlassSwitch *compactSwitch;

// Shared progress / action button (home or detail)
@property (nonatomic, strong, nullable) UIView *progressWrap;
@property (nonatomic, strong, nullable) TSProgressBarView *progressBar;
@property (nonatomic, strong, nullable) UIView *step1View;
@property (nonatomic, strong, nullable) UILabel *step1Label;
@property (nonatomic, strong, nullable) UIView *step2View;
@property (nonatomic, strong, nullable) UILabel *step2Label;
@property (nonatomic, strong, nullable) UILabel *stageLabel;
@property (nonatomic, strong, nullable) UILabel *percentLabel;
@property (nonatomic, strong, nullable) UILabel *infoLabel;
@property (nonatomic, strong, nullable) UIButton *primaryButton;
@end

@implementation TSStoreViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.model = [TSStoreModel shared];
    self.downloader = [TSStoreDownloader shared];
    self.view.backgroundColor = TSThemeBg();
    self.downloader.delegate = self;

    self.backdrop = [[TSLiquidBackdropView alloc] init];
    self.backdrop.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.backdrop];

    self.scrollView = [[UIScrollView alloc] init];
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.showsVerticalScrollIndicator = NO;
    self.scrollView.backgroundColor = UIColor.clearColor;
    self.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.view addSubview:self.scrollView];

    self.stack = [[UIStackView alloc] init];
    self.stack.axis = UILayoutConstraintAxisVertical;
    self.stack.alignment = UIStackViewAlignmentFill;
    self.stack.spacing = 0;
    self.stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.scrollView addSubview:self.stack];

    UILayoutGuide *content = self.scrollView.contentLayoutGuide;
    UILayoutGuide *frame = self.scrollView.frameLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [self.backdrop.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [self.backdrop.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.backdrop.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.backdrop.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [self.scrollView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [self.scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.scrollView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [self.stack.topAnchor constraintEqualToAnchor:content.topAnchor constant:18],
        [self.stack.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [self.stack.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],
        [self.stack.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-28],
        [self.stack.widthAnchor constraintEqualToAnchor:frame.widthAnchor constant:-40]
    ]];

    [self render];
    __weak typeof(self) weakSelf = self;
    [self.model refreshManifest:^(BOOL ok) {
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        self.manifestChecked = YES;
        self.manifestOk = ok;
        if (!ok) self.model.lastError = @"Не удалось проверить обновления";
        if (self.screen == TSScreenDetail && ok) {
            [self reloadPreservingScroll];
        } else {
            [self refreshDynamicUI];
        }
    }];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshDynamicUI];
}

#pragma mark - Layout helpers

- (void)add:(UIView *)view {
    [self.stack addArrangedSubview:view];
}

- (void)gap:(CGFloat)height {
    if (height > 0) [self.stack addArrangedSubview:TSSpacer(height)];
}

- (void)addSectionHeading:(NSString *)title {
    UIView *wrapper = [[UIView alloc] init];
    wrapper.translatesAutoresizingMaskIntoConstraints = NO;
    UILabel *label = TSSection(title);
    [wrapper addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.topAnchor constraintEqualToAnchor:wrapper.topAnchor constant:6],
        [label.bottomAnchor constraintEqualToAnchor:wrapper.bottomAnchor constant:-8],
        [label.leadingAnchor constraintEqualToAnchor:wrapper.leadingAnchor],
        [label.trailingAnchor constraintEqualToAnchor:wrapper.trailingAnchor]
    ]];
    [self.stack addArrangedSubview:wrapper];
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

- (void)setAttributedText:(NSString *)text forLabel:(UILabel *)label size:(CGFloat)size
                    color:(UIColor *)color lineSpacing:(CGFloat)lineSpacing {
    if (!label) return;
    label.attributedText = [self attributed:text ?: @"" size:size weight:UIFontWeightRegular color:color lineSpacing:lineSpacing];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(nonnull UITouch *)touch {
    UIView *view = touch.view;
    while (view) {
        if ([view isKindOfClass:[UIControl class]]) return NO;
        view = view.superview;
    }
    return YES;
}

#pragma mark - Render

- (void)clearRefs {
    self.homeSubtitleLabel = nil;
    self.homeChannelLabel = nil;
    self.homeStatusLabel = nil;
    self.homeNotesLabel = nil;
    self.detailSubtitleLabel = nil;
    self.detailChannelLabel = nil;
    self.detailInstalledChipLabel = nil;
    self.detailDescriptionLabel = nil;
    self.detailStatusLabel = nil;
    self.detailVersionSubLabel = nil;
    self.detailNotesLabel = nil;
    self.detailNotesToggle = nil;
    self.settingsStatusLabel = nil;
    self.settingsNotesLabel = nil;
    self.settingsUpdateButton = nil;
    self.settingsDiagLabel = nil;
    self.compactSwitch = nil;
    self.progressWrap = nil;
    self.progressBar = nil;
    self.step1View = nil;
    self.step1Label = nil;
    self.step2View = nil;
    self.step2Label = nil;
    self.stageLabel = nil;
    self.percentLabel = nil;
    self.infoLabel = nil;
    self.primaryButton = nil;
}

- (void)render {
    for (UIView *view in [self.stack.arrangedSubviews copy]) {
        [self.stack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    [self clearRefs];
    switch (self.screen) {
        case TSScreenHome: [self buildHome]; break;
        case TSScreenDetail: [self buildDetail]; break;
        case TSScreenSettings: [self buildSettings]; break;
    }
    [self refreshDynamicUI];
}

- (void)reloadPreservingScroll {
    CGPoint offset = self.scrollView.contentOffset;
    [self render];
    [self.view layoutIfNeeded];
    CGFloat maxY = MAX(0, self.scrollView.contentSize.height - self.scrollView.bounds.size.height);
    [self.scrollView setContentOffset:CGPointMake(0, MIN(offset.y, maxY)) animated:NO];
}

- (void)switchTo:(TSScreen)next {
    self.screen = next;
    [self render];
    [self.scrollView setContentOffset:CGPointZero animated:NO];
    [self.view layoutIfNeeded];
}

#pragma mark - Content helpers

- (NSString *)tiktokSubtitle {
    NSString *v = [self.model.manifest.tiktokVersion stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return [NSString stringWithFormat:@"Мод TikTok %@", v.length > 0 ? v : @"47.9.3"];
}

- (NSString *)channelLabel {
    NSString *c = [self.model.manifest.channel stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (c.length == 0 || [c caseInsensitiveCompare:@"beta"] == NSOrderedSame) return @"Release";
    return c;
}

- (NSString *)descriptionText {
    NSString *d = [self.model.manifest.descriptionText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return d.length > 0 ? d : [TSManifest fallbackManifest].descriptionText;
}

- (NSString *)notesText {
    TSManifest *m = self.model.manifest;
    NSString *n = [m.notes stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (n.length > 0) return n;
    if (m.changelog.count > 0) {
        TSChangelogEntry *entry = m.changelog.firstObject;
        if (entry && entry.notes.length > 0) return entry.notes;
    }
    return [TSManifest fallbackManifest].notes;
}

- (NSString *)detailDisplayedNotes {
    NSString *full = [self notesText];
    if (full.length <= 500 || self.notesExpanded) return full;
    return [[full substringToIndex:499] stringByAppendingString:@"…"];
}

- (NSString *)versionStatusText {
    TSManifest *m = self.model.manifest;
    if (self.model.downloadedFileURL != nil) {
        if ([self.model.downloadedVersion isEqualToString:m.version]) {
            return [NSString stringWithFormat:@"Версия %@ · скачано", m.version];
        }
        return [NSString stringWithFormat:@"Версия %@ · доступно обновление", m.version];
    }
    if (!self.model.manifestLoaded) return @"Проверяю последнюю версию…";
    return [NSString stringWithFormat:@"Версия %@ · iOS IPA", m.version];
}

- (UIView *)accountButtonWithSize:(CGFloat)size {
    __weak typeof(self) weakSelf = self;
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.backgroundColor = UIColor.clearColor;
    [button.widthAnchor constraintEqualToConstant:size].active = YES;
    [button.heightAnchor constraintEqualToConstant:size].active = YES;
    TSAvatarView *avatar = [[TSAvatarView alloc] initWithSize:size showBadge:self.model.verified showsFrame:NO];
    avatar.userInteractionEnabled = NO;
    [button addSubview:avatar];
    [NSLayoutConstraint activateConstraints:@[
        [avatar.centerXAnchor constraintEqualToAnchor:button.centerXAnchor],
        [avatar.centerYAnchor constraintEqualToAnchor:button.centerYAnchor]
    ]];
    button.accessibilityLabel = self.model.verified
        ? [NSString stringWithFormat:@"Подтверждённый аккаунт @%@", self.model.nickname]
        : @"Войти в аккаунт";
    [button addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull act) {
        [weakSelf openAccount];
    }] forControlEvents:UIControlEventTouchUpInside];
    return button;
}

#pragma mark - Home

- (void)buildHome {
    __weak typeof(self) weakSelf = self;
    UILabel *title = TSLabel(@"TumanStore", 30, UIFontWeightMedium, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    title.attributedText = [[NSAttributedString alloc] initWithString:@"TumanStore" attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:30 weight:UIFontWeightMedium],
        NSForegroundColorAttributeName: TSThemeOnSurface(),
        NSKernAttributeName: @(-0.3)
    }];
    UILabel *subtitle = TSLabel(@"Магазин приложений · Femboytt", 13.5, UIFontWeightRegular, TSThemeVariant(), 1, NSTextAlignmentNatural);
    self.homeSubtitleLabel = subtitle;
    UIStackView *titles = TSVStack(@[title, subtitle], 2, UIStackViewAlignmentFill);

    UIButton *settingsButton = TSGlassSymbolButton(@"gearshape.fill", @"⚙", 46, ^{
        [weakSelf switchTo:TSScreenSettings];
    });
    settingsButton.accessibilityLabel = @"Настройки TumanStore";
    UIView *accountButton = [self accountButtonWithSize:58];
    UIStackView *header = TSHStack(@[titles, TSFlexSpacer(), settingsButton, accountButton], 8, UIStackViewAlignmentCenter);
    [self add:header];
    [self gap:18];
    [self add:[self buildHomeCard]];
    [self gap:14];

    NSString *footerText = self.model.verified
        ? [NSString stringWithFormat:@"Аккаунт @%@ подтверждён. Нажми на иконку сверху справа, чтобы открыть его.", self.model.nickname]
        : @"Нажми на иконку сверху справа, чтобы войти в аккаунт TumanStore.";
    UILabel *footer = TSLabel(footerText, 13.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentCenter);
    footer.attributedText = [self attributed:footerText size:13.5 weight:UIFontWeightRegular color:TSThemeVariant() lineSpacing:2.2];
    [self add:footer];
}

- (UIView *)buildHomeCard {
    __weak typeof(self) weakSelf = self;
    UIStackView *cardStack = nil;
    UIView *card = TSGlassCard(&cardStack, 28, TSThemeSurfaceHigh(), 0xAC / 255.0, UIEdgeInsetsMake(20, 20, 20, 20));

    UIImageView *icon = TSAppIconView(58, @"app_icon");
    UILabel *name = TSLabel(@"Femboytt", 22, UIFontWeightMedium, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    UILabel *subtitle = TSLabel([self tiktokSubtitle], 13, UIFontWeightRegular, TSThemeVariant(), 1, NSTextAlignmentNatural);
    self.homeSubtitleLabel = subtitle;
    UIStackView *titles = TSVStack(@[name, subtitle], 2, UIStackViewAlignmentFill);
    UIView *titlesBox = [self padView:titles left:14 right:8];
    UILabel *channelLabel = nil;
    UIView *channelChip = TSChipWithLabel([self channelLabel], TSThemeTertiaryContainer(), TSThemeOnTertiaryContainer(), &channelLabel);
    self.homeChannelLabel = channelLabel;
    UIStackView *top = TSHStack(@[icon, titlesBox, TSFlexSpacer(), channelChip], 0, UIStackViewAlignmentCenter);
    [cardStack addArrangedSubview:top];
    [cardStack addArrangedSubview:TSSpacer(14)];

    UILabel *desc = TSLabel(@"Призрак, подарки, коины, Material 3 и обновления прямо из магазина.", 14, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    desc.attributedText = [self attributed:desc.text size:14 weight:UIFontWeightRegular color:TSThemeVariant() lineSpacing:2.8];
    [cardStack addArrangedSubview:desc];
    [cardStack addArrangedSubview:TSSpacer(14)];

    UIView *infoBox = TSRoundView(TSThemeSurfaceHighest(), 16);
    UIStackView *infoStack = [[UIStackView alloc] init];
    infoStack.axis = UILayoutConstraintAxisVertical;
    infoStack.alignment = UIStackViewAlignmentFill;
    infoStack.spacing = 0;
    infoStack.translatesAutoresizingMaskIntoConstraints = NO;
    [infoBox addSubview:infoStack];
    [NSLayoutConstraint activateConstraints:@[
        [infoStack.topAnchor constraintEqualToAnchor:infoBox.topAnchor constant:12],
        [infoStack.bottomAnchor constraintEqualToAnchor:infoBox.bottomAnchor constant:-12],
        [infoStack.leadingAnchor constraintEqualToAnchor:infoBox.leadingAnchor constant:14],
        [infoStack.trailingAnchor constraintEqualToAnchor:infoBox.trailingAnchor constant:-14]
    ]];
    UILabel *status = TSLabel(@"Проверяю последнюю версию…", 13, UIFontWeightMedium, TSThemePrimary(), 0, NSTextAlignmentNatural);
    self.homeStatusLabel = status;
    UILabel *notes = TSLabel(@"", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    self.homeNotesLabel = notes;
    [infoStack addArrangedSubview:status];
    [infoStack addArrangedSubview:TSSpacer(4)];
    [infoStack addArrangedSubview:notes];
    [cardStack addArrangedSubview:infoBox];
    [cardStack addArrangedSubview:TSSpacer(16)];

    [cardStack addArrangedSubview:[self buildProgressBox]];
    UIButton *button = TSPillButton(@"Скачать", YES, 52, ^{ [weakSelf onPrimaryTapped]; });
    button.accessibilityLabel = @"Скачать или обновить Femboytt";
    self.primaryButton = button;
    [cardStack addArrangedSubview:button];
    [cardStack addArrangedSubview:TSSpacer(10)];

    UIButton *more = TSPlainButton(@"Описание, версия, что нового и журнал изменений ›", 12.5, UIFontWeightMedium, TSThemePrimary(), ^{
        [weakSelf openDetail];
    });
    more.accessibilityLabel = @"Описание, версия, что нового и журнал изменений";
    [cardStack addArrangedSubview:more];

    card.userInteractionEnabled = YES;
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(openDetail)];
    tap.delegate = self;
    tap.cancelsTouchesInView = NO;
    [card addGestureRecognizer:tap];
    return card;
}

#pragma mark - Progress box

- (UIView *)buildProgressBox {
    UIView *wrapper = [[UIView alloc] init];
    wrapper.translatesAutoresizingMaskIntoConstraints = NO;
    UIStackView *outer = [[UIStackView alloc] init];
    outer.axis = UILayoutConstraintAxisVertical;
    outer.alignment = UIStackViewAlignmentFill;
    outer.spacing = 0;
    outer.translatesAutoresizingMaskIntoConstraints = NO;
    [wrapper addSubview:outer];
    [NSLayoutConstraint activateConstraints:@[
        [outer.topAnchor constraintEqualToAnchor:wrapper.topAnchor],
        [outer.bottomAnchor constraintEqualToAnchor:wrapper.bottomAnchor],
        [outer.leadingAnchor constraintEqualToAnchor:wrapper.leadingAnchor],
        [outer.trailingAnchor constraintEqualToAnchor:wrapper.trailingAnchor]
    ]];
    self.progressWrap = wrapper;

    UIView *box = TSRoundView(TSThemeSurfaceHighest(), 20);
    UIStackView *inner = [[UIStackView alloc] init];
    inner.axis = UILayoutConstraintAxisVertical;
    inner.alignment = UIStackViewAlignmentFill;
    inner.spacing = 0;
    inner.translatesAutoresizingMaskIntoConstraints = NO;
    [box addSubview:inner];
    [NSLayoutConstraint activateConstraints:@[
        [inner.topAnchor constraintEqualToAnchor:box.topAnchor constant:14],
        [inner.bottomAnchor constraintEqualToAnchor:box.bottomAnchor constant:-14],
        [inner.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:16],
        [inner.trailingAnchor constraintEqualToAnchor:box.trailingAnchor constant:-16]
    ]];

    // Two stage chips with an arrow in the middle, equal widths.
    UIView *steps = [[UIView alloc] init];
    steps.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *step1 = TSRoundView([UIColor ts_colorWithHex:0x241C35], 12);
    UILabel *step1Label = TSLabel(@"1 · Скачивание", 11, UIFontWeightMedium, TSThemeOutline(), 2, NSTextAlignmentCenter);
    [step1 addSubview:step1Label];
    UIView *step2 = TSRoundView([UIColor ts_colorWithHex:0x241C35], 12);
    UILabel *step2Label = TSLabel(@"2 · Проверка IPA", 11, UIFontWeightMedium, TSThemeOutline(), 2, NSTextAlignmentCenter);
    [step2 addSubview:step2Label];
    UILabel *arrow = TSLabel(@"→", 12, UIFontWeightRegular, TSThemeOutline(), 1, NSTextAlignmentCenter);
    [steps addSubview:step1];
    [steps addSubview:arrow];
    [steps addSubview:step2];
    [NSLayoutConstraint activateConstraints:@[
        [step1.topAnchor constraintEqualToAnchor:steps.topAnchor],
        [step1.bottomAnchor constraintEqualToAnchor:steps.bottomAnchor],
        [step1.leadingAnchor constraintEqualToAnchor:steps.leadingAnchor],
        [step1.widthAnchor constraintEqualToAnchor:step2.widthAnchor],
        [arrow.leadingAnchor constraintEqualToAnchor:step1.trailingAnchor constant:6],
        [arrow.trailingAnchor constraintEqualToAnchor:step2.leadingAnchor constant:-6],
        [arrow.centerYAnchor constraintEqualToAnchor:steps.centerYAnchor],
        [step2.topAnchor constraintEqualToAnchor:steps.topAnchor],
        [step2.bottomAnchor constraintEqualToAnchor:steps.bottomAnchor],
        [step2.trailingAnchor constraintEqualToAnchor:steps.trailingAnchor],
        [step1Label.topAnchor constraintEqualToAnchor:step1.topAnchor constant:6],
        [step1Label.bottomAnchor constraintEqualToAnchor:step1.bottomAnchor constant:-6],
        [step1Label.leadingAnchor constraintEqualToAnchor:step1.leadingAnchor constant:10],
        [step1Label.trailingAnchor constraintEqualToAnchor:step1.trailingAnchor constant:-10],
        [step2Label.topAnchor constraintEqualToAnchor:step2.topAnchor constant:6],
        [step2Label.bottomAnchor constraintEqualToAnchor:step2.bottomAnchor constant:-6],
        [step2Label.leadingAnchor constraintEqualToAnchor:step2.leadingAnchor constant:10],
        [step2Label.trailingAnchor constraintEqualToAnchor:step2.trailingAnchor constant:-10]
    ]];
    self.step1View = step1;
    self.step1Label = step1Label;
    self.step2View = step2;
    self.step2Label = step2Label;
    [inner addArrangedSubview:steps];
    [inner addArrangedSubview:TSSpacer(10)];

    UILabel *stage = TSLabel(@"Скачивание Femboytt", 14.5, UIFontWeightMedium, TSThemeOnSurface(), 0, NSTextAlignmentNatural);
    UILabel *percent = TSLabel(@"0%", 14.5, UIFontWeightMedium, TSThemePrimary(), 1, NSTextAlignmentRight);
    [percent setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [percent setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    self.stageLabel = stage;
    self.percentLabel = percent;
    UIStackView *titleRow = TSHStack(@[stage, percent], 10, UIStackViewAlignmentCenter);
    [inner addArrangedSubview:titleRow];
    [inner addArrangedSubview:TSSpacer(8)];

    TSProgressBarView *bar = [[TSProgressBarView alloc] init];
    [bar setProgress:0 indeterminate:YES];
    [bar.heightAnchor constraintEqualToConstant:18].active = YES;
    self.progressBar = bar;
    [inner addArrangedSubview:bar];
    [inner addArrangedSubview:TSSpacer(6)];

    UILabel *info = TSLabel(@"", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    self.infoLabel = info;
    [inner addArrangedSubview:info];

    [outer addArrangedSubview:box];
    [outer addArrangedSubview:TSSpacer(12)];
    return wrapper;
}

#pragma mark - Detail

- (void)buildDetail {
    __weak typeof(self) weakSelf = self;
    UIButton *back = TSGlassSymbolButton(@"chevron.left", @"←", 48, ^{
        [weakSelf switchTo:TSScreenHome];
    });
    back.accessibilityLabel = @"Назад";
    UILabel *topTitle = TSLabel(@"О приложении", 18, UIFontWeightMedium, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    UIView *titleBox = [self padView:topTitle left:14 right:0];
    [titleBox setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    UIView *accountButton = [self accountButtonWithSize:50];
    UIStackView *topBar = TSHStack(@[back, titleBox, accountButton], 0, UIStackViewAlignmentCenter);
    [self add:topBar];
    [self gap:18];

    UIImageView *icon = TSAppIconView(96, @"app_icon");
    UILabel *name = TSLabel(@"Femboytt", 26, UIFontWeightMedium, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    UILabel *subtitle = TSLabel([self tiktokSubtitle], 14, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    self.detailSubtitleLabel = subtitle;
    UILabel *channelLabel = nil;
    UIView *channelChip = TSChipWithLabel([self channelLabel], TSThemeTertiaryContainer(), TSThemeOnTertiaryContainer(), &channelLabel);
    self.detailChannelLabel = channelLabel;
    UILabel *installedLabel = nil;
    UIView *installedChip = TSChipWithLabel(@"Не скачано", TSThemeSecondaryContainer(), TSThemeOnSecondaryContainer(), &installedLabel);
    self.detailInstalledChipLabel = installedLabel;
    UIStackView *chips = TSHStack(@[channelChip, installedChip, TSFlexSpacer()], 8, UIStackViewAlignmentCenter);
    UIStackView *heroText = TSVStack(@[name, TSSpacer(2), subtitle, TSSpacer(8), chips], 0, UIStackViewAlignmentFill);
    UIView *heroTextBox = [self padView:heroText left:16 right:0];
    UIStackView *hero = TSHStack(@[icon, heroTextBox, TSFlexSpacer()], 0, UIStackViewAlignmentCenter);
    [self add:hero];
    [self gap:18];

    [self add:[self buildProgressBox]];
    UIButton *button = TSPillButton(@"Скачать", YES, 52, ^{ [weakSelf onPrimaryTapped]; });
    button.accessibilityLabel = @"Скачать или обновить Femboytt";
    self.primaryButton = button;
    [self add:button];
    [self gap:18];

    [self addSectionHeading:@"Описание"];
    UIStackView *descStack = nil;
    UIView *descCard = TSGlassCard(&descStack, 20, TSThemeSurfaceHigh(), 0xA0 / 255.0, UIEdgeInsetsMake(16, 18, 16, 18));
    UILabel *desc = TSLabel(@"", 14.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    self.detailDescriptionLabel = desc;
    [descStack addArrangedSubview:desc];
    [self add:descCard];
    [self gap:14];

    [self addSectionHeading:@"Версия"];
    UIStackView *versionStack = nil;
    UIView *versionCard = TSGlassCard(&versionStack, 20, TSThemeSurfaceHigh(), 0xA0 / 255.0, UIEdgeInsetsMake(16, 18, 16, 18));
    UILabel *status = TSLabel(@"Проверяю последнюю версию…", 14, UIFontWeightMedium, TSThemePrimary(), 0, NSTextAlignmentNatural);
    self.detailStatusLabel = status;
    UILabel *versionSub = TSLabel(@"", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    self.detailVersionSubLabel = versionSub;
    [versionStack addArrangedSubview:status];
    [versionStack addArrangedSubview:TSSpacer(4)];
    [versionStack addArrangedSubview:versionSub];
    [self add:versionCard];
    [self gap:14];

    [self addSectionHeading:@"Что нового"];
    UIStackView *notesStack = nil;
    UIView *notesCard = TSGlassCard(&notesStack, 20, TSThemeSurfaceHigh(), 0xA0 / 255.0, UIEdgeInsetsMake(16, 18, 16, 18));
    UILabel *notes = TSLabel(@"", 14, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    self.detailNotesLabel = notes;
    [notesStack addArrangedSubview:notes];
    UIButton *notesToggle = TSPlainButton(@"Показать полностью", 13, UIFontWeightMedium, TSThemePrimary(), ^{
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        self.notesExpanded = !self.notesExpanded;
        [self refreshDynamicUI];
    });
    notesToggle.contentEdgeInsets = UIEdgeInsetsMake(8, 0, 0, 8);
    notesToggle.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    notesToggle.accessibilityLabel = @"Показать полный список изменений";
    self.detailNotesToggle = notesToggle;
    [notesStack addArrangedSubview:notesToggle];
    [self add:notesCard];
    [self gap:14];

    [self addSectionHeading:@"Журнал изменений"];
    UIStackView *logCardStack = nil;
    UIView *logCard = TSGlassCard(&logCardStack, 20, TSThemeSurfaceHigh(), 0xA0 / 255.0, UIEdgeInsetsMake(16, 18, 16, 18));
    UIStackView *logList = TSVStack(@[], 0, UIStackViewAlignmentFill);
    NSArray<TSChangelogEntry *> *entries = self.model.manifest.changelog;
    if (entries.count == 0) entries = [TSManifest fallbackManifest].changelog;
    NSUInteger limit = self.changelogExpanded ? entries.count : MIN((NSUInteger)3, entries.count);
    for (NSUInteger i = 0; i < limit; i++) {
        TSChangelogEntry *entry = entries[i];
        NSString *labelText = entry.version ?: @"";
        if (entry.channel.length > 0) {
            labelText = labelText.length == 0 ? entry.channel : [NSString stringWithFormat:@"%@ · %@", labelText, entry.channel];
        }
        UILabel *v = TSLabel(labelText, 14, UIFontWeightMedium, TSThemePrimary(), 0, NSTextAlignmentNatural);
        UILabel *t = TSLabel(entry.notes ?: @"", 13.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
        t.attributedText = [self attributed:entry.notes ?: @"" size:13.5 weight:UIFontWeightRegular color:TSThemeVariant() lineSpacing:2.5];
        UIStackView *entryStack = TSVStack(@[v, t], 2, UIStackViewAlignmentFill);
        UIView *entryView = [[UIView alloc] init];
        entryView.translatesAutoresizingMaskIntoConstraints = NO;
        [entryView addSubview:entryStack];
        [NSLayoutConstraint activateConstraints:@[
            [entryStack.topAnchor constraintEqualToAnchor:entryView.topAnchor constant:8],
            [entryStack.bottomAnchor constraintEqualToAnchor:entryView.bottomAnchor constant:-8],
            [entryStack.leadingAnchor constraintEqualToAnchor:entryView.leadingAnchor],
            [entryStack.trailingAnchor constraintEqualToAnchor:entryView.trailingAnchor]
        ]];
        [logList addArrangedSubview:entryView];
    }
    if (entries.count > 3) {
        NSString *toggleTitle = self.changelogExpanded
            ? @"Свернуть журнал"
            : [NSString stringWithFormat:@"Показать все (%lu)", (unsigned long)entries.count];
        UIButton *toggle = TSPlainButton(toggleTitle, 13, UIFontWeightMedium, TSThemePrimary(), ^{
            __strong typeof(self) self = weakSelf;
            if (!self) return;
            self.changelogExpanded = !self.changelogExpanded;
            [self reloadPreservingScroll];
        });
        toggle.contentEdgeInsets = UIEdgeInsetsMake(10, 8, 4, 8);
        [logList addArrangedSubview:toggle];
    }
    [logCardStack addArrangedSubview:logList];
    [self add:logCard];
    [self gap:14];

    [self addSectionHeading:@"Разработчик"];
    UIStackView *devStack = nil;
    UIView *devCard = TSGlassCard(&devStack, 20, TSThemeSurfaceHigh(), 0xA0 / 255.0, UIEdgeInsetsMake(14, 16, 14, 16));
    UIView *avatar = TSRoundView(TSThemePrimaryContainer(), 23);
    [avatar.widthAnchor constraintEqualToConstant:46].active = YES;
    [avatar.heightAnchor constraintEqualToConstant:46].active = YES;
    UILabel *g = TSLabel(@"G", 18, UIFontWeightMedium, TSThemeOnPrimaryContainer(), 1, NSTextAlignmentCenter);
    [avatar addSubview:g];
    [NSLayoutConstraint activateConstraints:@[
        [g.centerXAnchor constraintEqualToAnchor:avatar.centerXAnchor],
        [g.centerYAnchor constraintEqualToAnchor:avatar.centerYAnchor]
    ]];
    UILabel *devName = TSLabel(@"@glock_tech1", 15, UIFontWeightMedium, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    UILabel *devRole = TSLabel(@"Разработчик Femboytt · Telegram t.me/perekupGLOCK", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    devRole.attributedText = [self attributed:devRole.text size:12.5 weight:UIFontWeightRegular color:TSThemeVariant() lineSpacing:2];
    UIStackView *devTexts = TSVStack(@[devName, TSSpacer(2), devRole], 0, UIStackViewAlignmentFill);
    UIView *devTextBox = [self padView:devTexts left:12 right:8];
    [devTextBox setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    UILabel *arrow = TSLabel(@"›", 22, UIFontWeightRegular, TSThemePrimary(), 1, NSTextAlignmentNatural);
    UIStackView *devRow = TSHStack(@[avatar, devTextBox, arrow], 0, UIStackViewAlignmentCenter);
    [devStack addArrangedSubview:devRow];
    devCard.userInteractionEnabled = YES;
    TSTapGestureRecognizer *devTap = [[TSTapGestureRecognizer alloc] initWithTarget:self action:@selector(onLinkTap:)];
    devTap.url = [NSURL URLWithString:@"https://t.me/perekupGLOCK"];
    devTap.delegate = self;
    [devCard addGestureRecognizer:devTap];
    [self add:devCard];
}

- (void)openDetail {
    self.notesExpanded = NO;
    self.changelogExpanded = NO;
    [self switchTo:TSScreenDetail];
}

#pragma mark - Settings

- (void)buildSettings {
    __weak typeof(self) weakSelf = self;
    UIButton *back = TSGlassSymbolButton(@"chevron.left", @"←", 48, ^{
        [weakSelf switchTo:TSScreenHome];
    });
    back.accessibilityLabel = @"Назад";
    UILabel *title = TSLabel(@"Настройки", 20, UIFontWeightMedium, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    UIView *titleBox = [self padView:title left:14 right:0];
    [titleBox setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    UIStackView *topBar = TSHStack(@[back, titleBox, TSFlexSpacer()], 0, UIStackViewAlignmentCenter);
    [self add:topBar];
    [self gap:16];

    [self addSectionHeading:@"Вид"];
    UIStackView *lookStack = nil;
    UIView *lookCard = TSGlassCard(&lookStack, 20, TSThemeSurfaceHigh(), 0xA0 / 255.0, UIEdgeInsetsMake(14, 18, 14, 18));
    UILabel *compactLabel = TSLabel(@"Компактный интерфейс", 15, UIFontWeightMedium, TSThemeOnSurface(), 0, NSTextAlignmentNatural);
    TSGlassSwitch *compactSwitch = [[TSGlassSwitch alloc] init];
    compactSwitch.on = self.model.compactUI;
    [compactSwitch setOn:self.model.compactUI animated:NO];
    compactSwitch.accessibilityLabel = @"Компактный интерфейс";
    [compactSwitch addTarget:self action:@selector(onCompactChanged:) forControlEvents:UIControlEventValueChanged];
    self.compactSwitch = compactSwitch;
    UIStackView *compactRow = TSHStack(@[compactLabel, TSFlexSpacer(), compactSwitch], 10, UIStackViewAlignmentCenter);
    compactRow.userInteractionEnabled = YES;
    UITapGestureRecognizer *rowTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onCompactRowTapped:)];
    rowTap.delegate = self;
    [compactRow addGestureRecognizer:rowTap];
    [lookStack addArrangedSubview:compactRow];
    [lookStack addArrangedSubview:TSSpacer(6)];
    UILabel *lookHint = TSLabel(@"Размер текста следует системной настройке iOS. Шрифт и масштаб экрана тоже учитываются.", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    lookHint.attributedText = [self attributed:lookHint.text size:12.5 weight:UIFontWeightRegular color:TSThemeVariant() lineSpacing:2.2];
    [lookStack addArrangedSubview:lookHint];
    [self add:lookCard];
    [self gap:14];

    [self addSectionHeading:@"Обновление TumanStore"];
    UIStackView *selfStack = nil;
    UIView *selfCard = TSGlassCard(&selfStack, 20, TSThemeSurfaceHigh(), 0xA0 / 255.0, UIEdgeInsetsMake(16, 18, 16, 18));
    UILabel *status = TSLabel(@"Проверяю последнюю версию TumanStore…", 14, UIFontWeightMedium, TSThemePrimary(), 0, NSTextAlignmentNatural);
    self.settingsStatusLabel = status;
    UILabel *notes = TSLabel(@"", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    self.settingsNotesLabel = notes;
    UIButton *updateButton = TSPillButton(@"Проверить снова", YES, 46, ^{ [weakSelf onStoreUpdateTapped]; });
    self.settingsUpdateButton = updateButton;
    [selfStack addArrangedSubview:status];
    [selfStack addArrangedSubview:TSSpacer(4)];
    [selfStack addArrangedSubview:notes];
    [selfStack addArrangedSubview:TSSpacer(10)];
    [selfStack addArrangedSubview:updateButton];
    [self add:selfCard];
    [self gap:14];

    [self addSectionHeading:@"Диагностика"];
    UIStackView *diagStack = nil;
    UIView *diagCard = TSGlassCard(&diagStack, 20, TSThemeSurfaceHigh(), 0xA0 / 255.0, UIEdgeInsetsMake(16, 18, 16, 18));
    UILabel *diag = TSLabel(@"", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    self.settingsDiagLabel = diag;
    [diagStack addArrangedSubview:diag];
    [diagStack addArrangedSubview:TSSpacer(12)];
    [diagStack addArrangedSubview:TSPillButton(@"Проверить обновления", YES, 46, ^{ [weakSelf checkUpdates]; })];
    [diagStack addArrangedSubview:TSSpacer(8)];
    [diagStack addArrangedSubview:TSPillButton(@"Очистить кэш загрузок", NO, 46, ^{ [weakSelf clearCacheTapped]; })];
    [diagStack addArrangedSubview:TSSpacer(8)];
    [diagStack addArrangedSubview:TSPillButton(@"Скопировать ссылку на IPA", NO, 46, ^{ [weakSelf copyLinkTapped]; })];
    [diagStack addArrangedSubview:TSSpacer(8)];
    [diagStack addArrangedSubview:TSPillButton(@"Открыть релиз на GitHub", NO, 46, ^{ [weakSelf openReleases]; })];
    [self add:diagCard];
}

- (void)onCompactChanged:(TSGlassSwitch *)sender {
    self.model.compactUI = sender.isOn;
    [self reloadPreservingScroll];
}

- (void)onCompactRowTapped:(UITapGestureRecognizer *)gesture {
    if (self.compactSwitch) {
        [self.compactSwitch sendActionsForControlEvents:UIControlEventTouchUpInside];
    }
}

- (void)onStoreUpdateTapped {
    NSString *current = TSAppVersionString();
    TSManifest *m = self.model.manifest;
    BOOL hasUpdate = self.model.manifestLoaded && m.storeVersion.length > 0 && ![m.storeVersion isEqualToString:current];
    if (hasUpdate && m.storeURL) {
        [self openLink:m.storeURL];
    } else {
        [self checkUpdates];
    }
}

- (void)checkUpdates {
    __weak typeof(self) weakSelf = self;
    [self.model refreshManifest:^(BOOL ok) {
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        self.manifestChecked = YES;
        self.manifestOk = ok;
        if (!ok) self.model.lastError = @"Не удалось проверить обновления";
        if (self.screen == TSScreenDetail && ok) {
            [self reloadPreservingScroll];
        } else {
            [self refreshDynamicUI];
        }
    }];
}

- (void)clearCacheTapped {
    if (self.downloader.isDownloading || self.downloader.verifying) {
        [self showAlertWithTitle:@"Сначала останови загрузку" message:@"Дождитесь окончания или отмените текущую загрузку."];
        return;
    }
    [self.model clearDownloads];
    [self reloadPreservingScroll];
    [self showAlertWithTitle:@"Кэш загрузок очищен" message:@"Скачанные IPA и временные данные удалены."];
}

- (void)copyLinkTapped {
    NSString *link = self.model.manifest.url.absoluteString;
    if (link.length == 0) link = @"https://github.com/noobwin1488-ux/glocktok-badges/releases";
    UIPasteboard.generalPasteboard.string = link;
    [self showAlertWithTitle:@"Ссылка скопирована" message:link];
}

- (void)openReleases {
    [self openLink:[NSURL URLWithString:@"https://github.com/noobwin1488-ux/glocktok-badges/releases"]];
}

#pragma mark - Dynamic UI

- (void)refreshDynamicUI {
    switch (self.screen) {
        case TSScreenHome: [self updateHomeDynamic]; break;
        case TSScreenDetail: [self updateDetailDynamic]; break;
        case TSScreenSettings: [self updateSettingsDynamic]; break;
    }
    [self updateProgressAndButton];
}

- (void)updateHomeDynamic {
    TSManifest *m = self.model.manifest;
    if (self.homeSubtitleLabel) self.homeSubtitleLabel.text = [self tiktokSubtitle];
    if (self.homeChannelLabel) self.homeChannelLabel.text = [self channelLabel];
    if (self.homeStatusLabel) self.homeStatusLabel.text = [self versionStatusText];
    if (self.homeNotesLabel) {
        NSString *notes = [self notesText];
        self.homeNotesLabel.attributedText = [self attributed:notes size:12.5 weight:UIFontWeightRegular color:TSThemeVariant() lineSpacing:2.4];
        self.homeNotesLabel.hidden = notes.length == 0;
    }
    (void)m;
}

- (void)updateDetailDynamic {
    TSManifest *m = self.model.manifest;
    if (self.detailSubtitleLabel) self.detailSubtitleLabel.text = [self tiktokSubtitle];
    if (self.detailChannelLabel) self.detailChannelLabel.text = [self channelLabel];
    if (self.detailInstalledChipLabel) {
        self.detailInstalledChipLabel.text = self.model.downloadedFileURL != nil ? @"Скачано" : @"Не скачано";
    }
    if (self.detailDescriptionLabel) {
        [self setAttributedText:[self descriptionText] forLabel:self.detailDescriptionLabel size:14.5 color:TSThemeVariant() lineSpacing:3.2];
    }
    if (self.detailStatusLabel) self.detailStatusLabel.text = [self versionStatusText];
    if (self.detailVersionSubLabel) {
        NSString *sub = [NSString stringWithFormat:@"Канал: %@ · установка через TrollStore, ESign или AltStore", [self channelLabel]];
        [self setAttributedText:sub forLabel:self.detailVersionSubLabel size:12.5 color:TSThemeVariant() lineSpacing:2.2];
    }
    NSString *fullNotes = [self notesText];
    if (self.detailNotesLabel) {
        [self setAttributedText:[self detailDisplayedNotes] forLabel:self.detailNotesLabel size:14 color:TSThemeVariant() lineSpacing:3.2];
    }
    if (self.detailNotesToggle) {
        self.detailNotesToggle.hidden = fullNotes.length <= 500;
        [self.detailNotesToggle setTitle:(self.notesExpanded ? @"Свернуть" : @"Показать полностью") forState:UIControlStateNormal];
    }
    (void)m;
}

- (void)updateSettingsDynamic {
    TSManifest *m = self.model.manifest;
    NSString *current = TSAppVersionString();
    if (self.settingsStatusLabel) {
        if (self.model.manifestLoaded) {
            NSString *storeVersion = m.storeVersion.length > 0 ? m.storeVersion : current;
            BOOL update = ![storeVersion isEqualToString:current];
            self.settingsStatusLabel.text = [NSString stringWithFormat:@"Установлено: %@ (iOS) · в манифесте: %@%@",
                current, storeVersion, update ? @" · доступно обновление" : @" · последняя версия"];
        } else if (self.manifestChecked && !self.manifestOk) {
            self.settingsStatusLabel.text = @"Не удалось проверить обновление TumanStore";
        } else {
            self.settingsStatusLabel.text = @"Проверяю последнюю версию TumanStore…";
        }
    }
    if (self.settingsNotesLabel) {
        NSString *notes = self.model.manifestLoaded ? (m.storeNotes ?: @"") : @"";
        [self setAttributedText:notes forLabel:self.settingsNotesLabel size:12.5 color:TSThemeVariant() lineSpacing:2.2];
        self.settingsNotesLabel.hidden = notes.length == 0;
    }
    if (self.settingsUpdateButton) {
        BOOL hasUpdate = self.model.manifestLoaded && m.storeVersion.length > 0 && ![m.storeVersion isEqualToString:current];
        NSString *title = hasUpdate
            ? [NSString stringWithFormat:@"Обновить TumanStore до %@", m.storeVersion]
            : @"Проверить снова";
        [self.settingsUpdateButton setTitle:title forState:UIControlStateNormal];
    }
    if (self.settingsDiagLabel) {
        [self setAttributedText:[self diagnosticsText] forLabel:self.settingsDiagLabel size:12.5 color:TSThemeVariant() lineSpacing:2.2];
    }
    if (self.compactSwitch) {
        [self.compactSwitch setOn:self.model.compactUI animated:YES];
    }
}

- (NSString *)diagnosticsText {
    TSManifest *m = self.model.manifest;
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    [lines addObject:[NSString stringWithFormat:@"TumanStore: %@ (iOS)", TSAppVersionString()]];
    if (self.model.downloadedFileURL != nil) {
        [lines addObject:[NSString stringWithFormat:@"Femboytt IPA: скачано %@ · %@", self.model.downloadedVersion, self.model.downloadedName]];
    } else {
        [lines addObject:@"Femboytt IPA: не скачано"];
    }
    if (self.model.manifestLoaded) {
        NSString *manifestSize = m.size > 0 ? TSFormatBytes(m.size) : @"неизвестно";
        [lines addObject:[NSString stringWithFormat:@"В манифесте: %@ (%ld) · %@", m.version, (long)m.versionCode, manifestSize]];
    }
    NSString *updateState = @"нет";
    if (self.model.downloadedFileURL != nil) {
        updateState = [self.model.downloadedVersion isEqualToString:m.version] ? @"нет" : @"доступно";
    }
    [lines addObject:[NSString stringWithFormat:@"Обновление Femboytt: %@", updateState]];
    [lines addObject:[NSString stringWithFormat:@"Кэш загрузок: %@", TSFormatBytes(self.model.downloadCacheBytes)]];
    [lines addObject:[NSString stringWithFormat:@"Папка: %@", self.model.downloadsDirectory.path]];
    [lines addObject:[NSString stringWithFormat:@"Последняя ошибка: %@", self.model.lastError]];
    return [lines componentsJoinedByString:@"\n"];
}

#pragma mark - Progress / button

- (void)styleStepView:(UIView *)view label:(UILabel *)label text:(NSString *)text finished:(BOOL)finished active:(BOOL)active {
    if (!view || !label) return;
    label.text = text;
    if (active) {
        view.backgroundColor = TSThemePrimary();
        label.textColor = TSThemeOnPrimary();
    } else if (finished) {
        view.backgroundColor = TSThemePrimaryContainer();
        label.textColor = TSThemeOnPrimaryContainer();
    } else {
        view.backgroundColor = [UIColor ts_colorWithHex:0x241C35];
        label.textColor = TSThemeOutline();
    }
}

- (BOOL)hasResumablePart {
    if (self.downloader.canResume) return YES;
    if (self.downloader.isDownloading || self.downloader.verifying) return NO;
    return [self.downloader canResumeDownloadForURL:self.model.manifest.url destination:self.model.downloadDestination];
}

- (void)updateProgressAndButton {
    TSStoreDownloader *d = self.downloader;
    TSManifest *m = self.model.manifest;
    BOOL active = d.isDownloading || d.verifying || d.canResume || d.errorText.length > 0;
    if (self.progressWrap) {
        self.progressWrap.hidden = !active;
        if (active) {
            double p = MAX(0.0, MIN(1.0, d.progress));
            BOOL done = p >= 0.999;
            NSInteger stage = (d.verifying || done) ? 1 : 0;
            BOOL paused = !d.isDownloading && !d.verifying && d.canResume;
            BOOL errorState = !d.isDownloading && !d.verifying && d.errorText.length > 0;

            NSString *stageText;
            if (done) stageText = @"Готово · IPA готов к установке";
            else if (d.verifying) stageText = @"Проверка IPA";
            else if (errorState) stageText = d.stage.length > 0 ? d.stage : @"Ошибка загрузки";
            else if (paused) stageText = @"Скачивание приостановлено";
            else stageText = @"Скачивание Femboytt";
            if (self.stageLabel) self.stageLabel.text = stageText;
            if (self.percentLabel) self.percentLabel.text = [NSString stringWithFormat:@"%ld%%", (long)llround(p * 100.0)];

            [self styleStepView:self.step1View label:self.step1Label
                           text:(stage > 0 ? @"✓ Скачивание" : @"1 · Скачивание")
                       finished:(stage > 0)
                         active:(stage == 0 && !done && !errorState)];
            [self styleStepView:self.step2View label:self.step2Label
                           text:(done ? @"✓ Проверка IPA" : @"2 · Проверка IPA")
                       finished:done
                         active:(stage == 1 && !done)];

            if (self.progressBar) {
                BOOL indeterminate = (d.isDownloading && d.totalBytes <= 0) || (d.verifying && !done);
                [self.progressBar setProgress:(float)p indeterminate:indeterminate];
            }

            NSString *infoText = @"";
            UIColor *infoColor = TSThemeVariant();
            long long hint = d.totalBytes > 0 ? d.totalBytes : m.size;
            long long got = d.downloadedBytes;
            if (d.verifying) {
                infoText = d.message ?: @"";
            } else if (done) {
                infoText = d.message ?: @"IPA проверен · можно устанавливать";
            } else if (d.isDownloading) {
                NSMutableString *line = [NSMutableString string];
                if (hint > 0) {
                    [line appendFormat:@"%@ / %@", TSFormatMB(got), TSFormatMB(hint)];
                } else {
                    [line appendString:TSFormatMB(got)];
                }
                if (d.speedBps > 0.01 && (got > 0 || d.canResume)) {
                    [line appendFormat:@" · %@", TSFormatSpeed(d.speedBps)];
                    if (hint > 0 && got < hint && d.speedBps > 0) {
                        double remaining = (double)(hint - got) / d.speedBps;
                        [line appendFormat:@" · осталось ~%@", TSFormatETA(remaining)];
                    }
                } else {
                    [line appendString:@" · подключение…"];
                }
                infoText = line;
            } else if (errorState) {
                infoText = d.errorText;
                infoColor = TSThemeError();
            } else if (paused) {
                infoText = d.message ?: @"Нажмите «Продолжить загрузку», чтобы докачать файл.";
            } else if (d.message.length > 0) {
                infoText = d.message;
            }
            if (self.infoLabel) {
                self.infoLabel.attributedText = [self attributed:infoText size:12.5 weight:UIFontWeightRegular color:infoColor lineSpacing:2.2];
                self.infoLabel.hidden = infoText.length == 0;
            }
        }
    }

    if (self.primaryButton) {
        NSString *title;
        BOOL enabled = YES;
        if (d.verifying) {
            title = @"Проверка IPA…";
            enabled = NO;
        } else if (d.isDownloading) {
            title = @"Отмена загрузки";
        } else if ([self hasResumablePart]) {
            title = [NSString stringWithFormat:@"Продолжить загрузку %@", m.version];
        } else if ([self fileIsCurrent]) {
            title = @"Поделиться IPA";
        } else if (self.model.downloadedFileURL != nil && self.model.downloadedVersion.length > 0
                   && ![self.model.downloadedVersion isEqualToString:m.version]) {
            title = [NSString stringWithFormat:@"Обновить до %@", m.version];
        } else {
            title = [NSString stringWithFormat:@"Скачать %@", m.version];
        }
        [self.primaryButton setTitle:title forState:UIControlStateNormal];
        self.primaryButton.enabled = enabled;
        self.primaryButton.accessibilityLabel = title;
    }
}

- (BOOL)fileIsCurrent {
    return self.model.downloadedFileURL != nil
        && [self.model.downloadedVersion isEqualToString:self.model.manifest.version];
}

#pragma mark - Actions

- (void)onPrimaryTapped {
    if (self.downloader.verifying) return;
    if (self.downloader.isDownloading) {
        [self.downloader cancel];
        [self refreshDynamicUI];
        return;
    }
    if ([self hasResumablePart]) {
        [self.downloader startWithURL:self.model.manifest.url
                          destination:self.model.downloadDestination
                               sha256:self.model.manifest.sha256
                              version:self.model.manifest.version
                                 size:self.model.manifest.size];
        [self refreshDynamicUI];
        return;
    }
    if ([self fileIsCurrent]) {
        [self shareIPA];
        return;
    }
    [self.downloader startWithURL:self.model.manifest.url
                      destination:self.model.downloadDestination
                           sha256:self.model.manifest.sha256
                          version:self.model.manifest.version
                             size:self.model.manifest.size];
    [self refreshDynamicUI];
}

- (void)shareIPA {
    NSURL *url = self.model.downloadedFileURL;
    if (!url) return;
    UIActivityViewController *activity = [[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil];
    if (activity.popoverPresentationController) {
        activity.popoverPresentationController.sourceView = self.primaryButton ?: self.view;
        activity.popoverPresentationController.sourceRect = self.primaryButton ? self.primaryButton.bounds : CGRectMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2, 1, 1);
    }
    [self presentViewController:activity animated:YES completion:nil];
}

- (void)onLinkTap:(UITapGestureRecognizer *)gesture {
    NSURL *url = [gesture isKindOfClass:[TSTapGestureRecognizer class]] ? ((TSTapGestureRecognizer *)gesture).url : nil;
    [self openLink:url ?: [NSURL URLWithString:@"https://github.com/noobwin1488-ux/glocktok-badges/releases"]];
}

- (void)openLink:(NSURL *)url {
    if (!url) return;
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)openAccount {
    TSAccountViewController *controller = [[TSAccountViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    controller.onChange = ^{ [weakSelf reloadPreservingScroll]; };
    controller.modalPresentationStyle = UIModalPresentationOverFullScreen;
    controller.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    [self presentViewController:controller animated:YES completion:nil];
}

- (void)showAlertWithTitle:(NSString *)title message:(NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Понятно" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)downloadDidUpdate {
    if ([NSThread isMainThread]) {
        [self refreshDynamicUI];
    } else {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf refreshDynamicUI]; });
    }
}

@end
