#import "TSApp.h"

typedef NS_ENUM(NSInteger, TSScreen) {
    TSScreenHome,
    TSScreenDetail,
    TSScreenSettings
};

@interface TSStoreViewController () <TSStoreDownloaderDelegate>
@property (nonatomic, strong) TSStoreModel *model;
@property (nonatomic, strong) TSStoreDownloader *downloader;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *stack;
@property (nonatomic, assign) TSScreen screen;
@property (nonatomic, assign) BOOL changelogExpanded;

@property (nonatomic, strong) UIView *detailProgressCard;
@property (nonatomic, strong) UIProgressView *detailProgressBar;
@property (nonatomic, strong) UILabel *detailStageLabel;
@property (nonatomic, strong) UILabel *detailPercentLabel;
@property (nonatomic, strong) UILabel *detailInfoLabel;
@property (nonatomic, strong) UIButton *detailDownloadButton;
@property (nonatomic, strong) UIButton *detailSecondaryButton;
@property (nonatomic, strong) UILabel *detailStatusLabel;
@property (nonatomic, strong) UILabel *homeVersionLabel;
@property (nonatomic, strong) UILabel *homeSummaryLabel;
@property (nonatomic, strong) UILabel *settingsStatusLabel;
@property (nonatomic, strong) UILabel *settingsNotesLabel;
@property (nonatomic, strong) UILabel *settingsDiagLabel;
@property (nonatomic, strong) UIButton *settingsUpdateButton;
@end

@implementation TSStoreViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.model = [TSStoreModel shared];
    self.downloader = [TSStoreDownloader shared];
    self.view.backgroundColor = TSThemeBg();
    self.downloader.delegate = self;

    self.scrollView = [[UIScrollView alloc] init];
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.showsVerticalScrollIndicator = NO;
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
        if (!ok) self.model.lastError = @"Не удалось проверить обновления";
        [self refreshDynamicUI];
    }];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshDynamicUI];
}

- (void)gap:(CGFloat)height {
    [self.stack addArrangedSubview:TSSpacer(self.model.compactUI ? height * 0.7 : height)];
}

- (void)add:(UIView *)view {
    [self.stack addArrangedSubview:view];
}

- (void)render {
    for (UIView *view in [self.stack.arrangedSubviews copy]) {
        [self.stack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    self.detailProgressCard = nil;
    self.detailProgressBar = nil;
    self.detailStageLabel = nil;
    self.detailPercentLabel = nil;
    self.detailInfoLabel = nil;
    self.detailDownloadButton = nil;
    self.detailSecondaryButton = nil;
    self.detailStatusLabel = nil;
    self.homeVersionLabel = nil;
    self.homeSummaryLabel = nil;
    self.settingsStatusLabel = nil;
    self.settingsNotesLabel = nil;
    self.settingsDiagLabel = nil;
    self.settingsUpdateButton = nil;
    self.stack.spacing = self.model.compactUI ? 10 : 14;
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

#pragma mark - Home

- (void)buildHome {
    __weak typeof(self) weakSelf = self;
    UIButton *accountButton = TSSymbolButton(@"person.crop.circle", @"👤", ^{ [weakSelf openAccount]; });
    accountButton.accessibilityLabel = @"Аккаунт TumanStore";
    UIButton *settingsButton = TSSymbolButton(@"gearshape.fill", @"⚙", ^{ [weakSelf switchTo:TSScreenSettings]; });
    settingsButton.accessibilityLabel = @"Настройки TumanStore";

    UILabel *title = TSLabel(@"TumanStore", 28, UIFontWeightBold, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    UILabel *subtitle = TSLabel(@"Магазин приложений · Femboytt", 13, UIFontWeightMedium, TSThemeVariant(), 1, NSTextAlignmentNatural);
    UIStackView *titles = TSVStack(@[title, subtitle], 2, UIStackViewAlignmentFill);
    UIStackView *header = TSHStack(@[titles, TSFlexSpacer(), accountButton, settingsButton], 10, UIStackViewAlignmentCenter);
    [self add:header];
    [self gap:4];

    if (self.model.verified) {
        [self add:[self verifiedStrip]];
    } else {
        [self add:[self loginPromptCard]];
    }
    [self gap:4];

    [self add:TSSection(@"Приложения")];
    [self add:[self femboyttCard]];
    [self add:[self otherAppCardWithName:@"Гирлянда для бара"
                                    desc:@"Светящиеся лампочки поверх нижней панели."
                                    link:[NSURL URLWithString:@"https://t.me/perekupGLOCK"]]];
    [self add:[self otherAppCardWithName:@"Переливающиеся ники"
                                    desc:@"12 градиентных ников, выдаются через badges.json."
                                    link:[NSURL URLWithString:@"https://raw.githubusercontent.com/noobwin1488-ux/glocktok-badges/main/badges.json"]]];
    [self gap:4];
    UILabel *footer = TSLabel([NSString stringWithFormat:@"TumanStore %@ · iOS\nFemboytt для iOS · @glock_tech1", @"0.1"],
                              12, UIFontWeightRegular, TSThemeOutline(), 0, NSTextAlignmentCenter);
    [self add:footer];
}

- (UIView *)loginPromptCard {
    UIStackView *cardStack = nil;
    UIView *card = TSCard(&cardStack, 24, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(18, 18, 18, 18));
    [cardStack addArrangedSubview:TSLabel(@"Вход без пароля", 18, UIFontWeightBold, TSThemeOnSurface(), 0, NSTextAlignmentNatural)];
    [cardStack addArrangedSubview:TSLabel(@"Укажите ник в TikTok, получите код и введите его в магазине. Пароль не нужен — бейдж «Аккаунт подтверждён» выдаётся сразу после ввода кода.", 13, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural)];
    __weak typeof(self) weakSelf = self;
    [cardStack addArrangedSubview:TSPillButton(@"Войти по коду", YES, 50, ^{ [weakSelf openAccount]; })];
    return card;
}

- (UIView *)verifiedStrip {
    UIStackView *cardStack = nil;
    UIView *card = TSCard(&cardStack, 24, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(13, 13, 13, 14));
    TSAvatarView *avatar = [[TSAvatarView alloc] initWithSize:58 showBadge:YES];
    UILabel *nick = TSLabel([NSString stringWithFormat:@"Подтверждённый аккаунт @%@", self.model.nickname], 15, UIFontWeightSemibold, TSThemeOnSurface(), 0, NSTextAlignmentNatural);
    UILabel *sub = TSLabel(@"Рамка профиля: «Золотое затмение»", 12, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    UIStackView *texts = TSVStack(@[nick, sub], 3, UIStackViewAlignmentFill);
    UILabel *arrow = TSLabel(@"›", 22, UIFontWeightMedium, TSThemePrimary(), 1, NSTextAlignmentNatural);
    UIStackView *row = TSHStack(@[avatar, texts, TSFlexSpacer(), arrow], 12, UIStackViewAlignmentCenter);
    [cardStack addArrangedSubview:row];
    card.userInteractionEnabled = YES;
    [card addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onAccountTap)]];
    return card;
}

- (UIView *)femboyttCard {
    UIStackView *cardStack = nil;
    UIView *card = TSCard(&cardStack, 26, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(16, 16, 16, 14));
    UIImageView *icon = TSAppIconView(62, @"app_icon");
    UILabel *name = TSLabel(@"Femboytt", 22, UIFontWeightBold, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    UILabel *subtitle = TSLabel([NSString stringWithFormat:@"Мод TikTok %@ · iOS", self.model.manifest.tiktokVersion], 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    UILabel *version = TSLabel([NSString stringWithFormat:@"Версия %@ · %@", self.model.manifest.version, self.model.manifest.channel], 12.5, UIFontWeightMedium, TSThemePrimary(), 0, NSTextAlignmentNatural);
    self.homeVersionLabel = version;
    UIStackView *titles = TSVStack(@[name, subtitle, version], 2, UIStackViewAlignmentFill);
    UILabel *arrow = TSLabel(@"›", 24, UIFontWeightMedium, TSThemePrimary(), 1, NSTextAlignmentNatural);
    UIStackView *row = TSHStack(@[icon, titles, arrow], 14, UIStackViewAlignmentCenter);
    [cardStack addArrangedSubview:row];
    cardStack.spacing = 10;
    UILabel *summary = TSLabel(@"", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    self.homeSummaryLabel = summary;
    [cardStack addArrangedSubview:summary];
    card.userInteractionEnabled = YES;
    [card addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onOpenDetail)]];
    return card;
}

- (UIView *)otherAppCardWithName:(NSString *)name desc:(NSString *)desc link:(NSURL *)link {
    UIStackView *cardStack = nil;
    UIView *card = TSCard(&cardStack, 22, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(14, 14, 14, 14));
    UIView *badge = [[UIView alloc] init];
    badge.translatesAutoresizingMaskIntoConstraints = NO;
    badge.backgroundColor = TSThemeSurfaceHighest();
    badge.layer.cornerRadius = 15;
    badge.layer.cornerCurve = kCACornerCurveContinuous;
    [badge.widthAnchor constraintEqualToConstant:48].active = YES;
    [badge.heightAnchor constraintEqualToConstant:48].active = YES;
    UILabel *symbol = TSLabel([name hasPrefix:@"Гирлянда"] ? @"✦" : @"✧", 20, UIFontWeightSemibold,
                              TSThemePrimary(), 1, NSTextAlignmentCenter);
    [badge addSubview:symbol];
    [NSLayoutConstraint activateConstraints:@[
        [symbol.centerXAnchor constraintEqualToAnchor:badge.centerXAnchor],
        [symbol.centerYAnchor constraintEqualToAnchor:badge.centerYAnchor]
    ]];
    UILabel *title = TSLabel(name, 16, UIFontWeightSemibold, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    UILabel *sub = TSLabel(desc, 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    UIStackView *texts = TSVStack(@[title, sub], 2, UIStackViewAlignmentFill);
    UILabel *arrow = TSLabel(@"›", 22, UIFontWeightMedium, TSThemePrimary(), 1, NSTextAlignmentNatural);
    UIStackView *row = TSHStack(@[badge, texts, arrow], 12, UIStackViewAlignmentCenter);
    [cardStack addArrangedSubview:row];
    card.userInteractionEnabled = YES;
    TSTapGestureRecognizer *tap = [[TSTapGestureRecognizer alloc] initWithTarget:self action:@selector(onLinkTap:)];
    tap.url = link;
    [card addGestureRecognizer:tap];
    return card;
}

#pragma mark - Detail

- (void)buildDetail {
    __weak typeof(self) weakSelf = self;
    UIButton *back = TSSymbolButton(@"chevron.left", @"←", ^{ [weakSelf switchTo:TSScreenHome]; });
    back.accessibilityLabel = @"Назад";
    UILabel *title = TSLabel(@"Femboytt", 20, UIFontWeightSemibold, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    [self add:TSHStack(@[back, title], 12, UIStackViewAlignmentCenter)];
    [self gap:2];

    UIImageView *icon = TSAppIconView(78, @"app_icon");
    UILabel *name = TSLabel(@"Femboytt", 25, UIFontWeightBold, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    UILabel *subtitle = TSLabel([NSString stringWithFormat:@"Мод TikTok %@", self.model.manifest.tiktokVersion],
                                13, UIFontWeightMedium, TSThemeVariant(), 0, NSTextAlignmentNatural);
    UIStackView *chips = TSHStack(@[
        TSChip([NSString stringWithFormat:@"v%@", self.model.manifest.version], TSThemePrimaryContainer(), TSThemeOnPrimaryContainer()),
        TSChip(self.model.manifest.channel, TSThemeTertiaryContainer(), TSThemeOnSurface()),
        TSChip(@"iOS IPA", TSThemeSecondaryContainer(), TSThemeOnSecondaryContainer()),
        TSFlexSpacer()
    ], 6, UIStackViewAlignmentCenter);
    UIStackView *texts = TSVStack(@[name, subtitle, chips], 6, UIStackViewAlignmentFill);
    UIStackView *heroRow = TSHStack(@[icon, texts], 14, UIStackViewAlignmentTop);
    UIStackView *heroStack = nil;
    UIView *hero = TSCard(&heroStack, 26, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(18, 18, 18, 18));
    [heroStack addArrangedSubview:heroRow];
    [self add:hero];
    [self gap:0];

    UIStackView *progressStack = nil;
    UIView *progressCard = TSCard(&progressStack, 20, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(14, 16, 14, 16));
    progressStack.spacing = 7;
    UILabel *stageLabel = TSLabel(@"Скачивание Femboytt", 13, UIFontWeightSemibold, TSThemePrimary(), 0, NSTextAlignmentNatural);
    UILabel *percentLabel = TSLabel(@"0%", 13, UIFontWeightSemibold, TSThemePrimary(), 1, NSTextAlignmentRight);
    [percentLabel setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    UIStackView *topRow = TSHStack(@[stageLabel, TSFlexSpacer(), percentLabel], 8, UIStackViewAlignmentCenter);
    UIProgressView *bar = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    bar.translatesAutoresizingMaskIntoConstraints = NO;
    bar.trackTintColor = TSThemeOutlineVariant();
    bar.progressTintColor = TSThemePrimary();
    bar.layer.cornerRadius = 4;
    bar.clipsToBounds = YES;
    [bar.heightAnchor constraintEqualToConstant:8].active = YES;
    UILabel *infoLabel = TSLabel(@"", 12, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    [progressStack addArrangedSubview:topRow];
    [progressStack addArrangedSubview:bar];
    [progressStack addArrangedSubview:infoLabel];
    self.detailProgressCard = progressCard;
    self.detailProgressBar = bar;
    self.detailStageLabel = stageLabel;
    self.detailPercentLabel = percentLabel;
    self.detailInfoLabel = infoLabel;
    [self add:progressCard];

    UIButton *downloadButton = TSPillButton(@"Скачать", YES, 52, ^{ [weakSelf onDownloadTapped]; });
    downloadButton.accessibilityLabel = @"Скачать или обновить Femboytt";
    self.detailDownloadButton = downloadButton;
    [self add:downloadButton];

    UIButton *secondary = TSPillButton(@"Скачать заново", NO, 46, ^{ [weakSelf onSecondaryTapped]; });
    secondary.accessibilityLabel = @"Дополнительное действие с IPA";
    self.detailSecondaryButton = secondary;
    [self add:secondary];
    [self gap:0];

    [self add:TSSection(@"Версия")];
    UIStackView *versionStack = nil;
    UIView *versionCard = TSCard(&versionStack, 20, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(18, 18, 18, 18));
    UILabel *status = TSLabel(@"Проверяю последнюю версию…", 14, UIFontWeightSemibold, TSThemePrimary(), 0, NSTextAlignmentNatural);
    self.detailStatusLabel = status;
    UILabel *statusSub = TSLabel([NSString stringWithFormat:@"Канал: %@ · установка через TrollStore, ESign, Sideloadly или AltStore", self.model.manifest.channel],
                                 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    [versionStack addArrangedSubview:status];
    [versionStack addArrangedSubview:statusSub];
    [self add:versionCard];

    [self add:TSSection(@"Описание")];
    UIStackView *descStack = nil;
    UIView *descCard = TSCard(&descStack, 20, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(18, 18, 18, 18));
    UILabel *desc = TSLabel(self.model.manifest.descriptionText, 14, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    NSMutableParagraphStyle *spacing = [[NSMutableParagraphStyle alloc] init];
    spacing.lineSpacing = 3;
    desc.attributedText = [[NSAttributedString alloc] initWithString:self.model.manifest.descriptionText attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:14],
        NSForegroundColorAttributeName: TSThemeVariant(),
        NSParagraphStyleAttributeName: spacing
    }];
    [descStack addArrangedSubview:desc];
    [self add:descCard];

    [self add:TSSection(@"Что нового")];
    UIStackView *notesStack = nil;
    UIView *notesCard = TSCard(&notesStack, 20, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(18, 18, 18, 18));
    [notesStack addArrangedSubview:TSLabel(self.model.manifest.notes, 14, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural)];
    [self add:notesCard];

    [self add:TSSection(@"Журнал изменений")];
    UIStackView *logStack = nil;
    UIView *logCard = TSCard(&logStack, 20, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(18, 18, 18, 18));
    NSArray<TSChangelogEntry *> *entries = self.model.manifest.changelog;
    NSUInteger limit = self.changelogExpanded ? entries.count : MIN((NSUInteger)3, entries.count);
    for (NSUInteger i = 0; i < limit; i++) {
        TSChangelogEntry *entry = entries[i];
        NSString *label = entry.version ?: @"";
        if (entry.channel.length > 0) {
            label = label.length == 0 ? entry.channel : [NSString stringWithFormat:@"%@ · %@", label, entry.channel];
        }
        UILabel *v = TSLabel(label, 14, UIFontWeightSemibold, TSThemePrimary(), 0, NSTextAlignmentNatural);
        UILabel *t = TSLabel(entry.notes ?: @"", 13.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
        [logStack addArrangedSubview:TSVStack(@[v, t], 3, UIStackViewAlignmentFill)];
        if (i + 1 < limit) [logStack addArrangedSubview:TSSpacer(6)];
    }
    if (entries.count > 3) {
        [logStack addArrangedSubview:TSSpacer(4)];
        NSString *toggleTitle = self.changelogExpanded
            ? @"Свернуть журнал"
            : [NSString stringWithFormat:@"Показать все (%lu)", (unsigned long)entries.count];
        [logStack addArrangedSubview:TSPillButton(toggleTitle, NO, 42, ^{
            __strong typeof(self) self = weakSelf;
            if (!self) return;
            self.changelogExpanded = !self.changelogExpanded;
            [self reloadPreservingScroll];
        })];
    }
    [self add:logCard];

    [self add:TSSection(@"Разработчик")];
    UIStackView *devStack = nil;
    UIView *devCard = TSCard(&devStack, 20, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(14, 14, 14, 14));
    UIView *avatar = [[UIView alloc] init];
    avatar.translatesAutoresizingMaskIntoConstraints = NO;
    avatar.backgroundColor = TSThemePrimaryContainer();
    avatar.layer.cornerRadius = 23;
    [avatar.widthAnchor constraintEqualToConstant:46].active = YES;
    [avatar.heightAnchor constraintEqualToConstant:46].active = YES;
    UILabel *g = TSLabel(@"G", 18, UIFontWeightSemibold, TSThemeOnPrimaryContainer(), 1, NSTextAlignmentCenter);
    [avatar addSubview:g];
    [NSLayoutConstraint activateConstraints:@[
        [g.centerXAnchor constraintEqualToAnchor:avatar.centerXAnchor],
        [g.centerYAnchor constraintEqualToAnchor:avatar.centerYAnchor]
    ]];
    UILabel *devName = TSLabel(@"@glock_tech1", 15, UIFontWeightSemibold, TSThemeOnSurface(), 0, NSTextAlignmentNatural);
    UILabel *devRole = TSLabel(@"Разработчик Femboytt · Telegram t.me/perekupGLOCK", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    UIStackView *devTexts = TSVStack(@[devName, devRole], 2, UIStackViewAlignmentFill);
    UILabel *devArrow = TSLabel(@"›", 22, UIFontWeightMedium, TSThemePrimary(), 1, NSTextAlignmentNatural);
    UIStackView *devRow = TSHStack(@[avatar, devTexts, devArrow], 12, UIStackViewAlignmentCenter);
    [devStack addArrangedSubview:devRow];
    devCard.userInteractionEnabled = YES;
    TSTapGestureRecognizer *devTap = [[TSTapGestureRecognizer alloc] initWithTarget:self action:@selector(onLinkTap:)];
    devTap.url = [NSURL URLWithString:@"https://t.me/perekupGLOCK"];
    [devCard addGestureRecognizer:devTap];
    [self add:devCard];
}

- (BOOL)fileIsCurrent {
    return self.model.downloadedFileURL != nil && [self.model.downloadedVersion isEqualToString:self.model.manifest.version];
}

- (void)updateDetailDynamic {
    if (!self.detailProgressCard) return;
    BOOL active = self.downloader.isDownloading || self.downloader.resumeData != nil
        || self.downloader.progress > 0 || self.downloader.stage.length > 0;
    self.detailProgressCard.hidden = !active;
    if (active) {
        [self.detailProgressBar setProgress:(float)self.downloader.progress animated:NO];
        self.detailPercentLabel.text = [NSString stringWithFormat:@"%d%%", (int)llround(self.downloader.progress * 100)];
        if (self.downloader.isDownloading) {
            self.detailStageLabel.text = @"Скачивание Femboytt";
            NSString *got = TSFormatBytes(self.downloader.downloadedBytes);
            NSString *total = self.downloader.totalBytes > 0 ? TSFormatBytes(self.downloader.totalBytes) : @"…";
            NSMutableArray<NSString *> *parts = [NSMutableArray arrayWithObjects:
                [NSString stringWithFormat:@"%@ / %@", got, total],
                TSFormatSpeed(self.downloader.speedBps), nil];
            if (self.downloader.totalBytes > 0 && self.downloader.downloadedBytes < self.downloader.totalBytes
                && self.downloader.speedBps > 0) {
                double remain = (double)(self.downloader.totalBytes - self.downloader.downloadedBytes) / self.downloader.speedBps;
                [parts addObject:[NSString stringWithFormat:@"осталось %@", TSFormatETA(remain)]];
            }
            self.detailInfoLabel.text = [parts componentsJoinedByString:@" · "];
            self.detailInfoLabel.textColor = TSThemeVariant();
        } else if (self.downloader.errorText.length > 0) {
            self.detailStageLabel.text = self.downloader.stage.length == 0 ? @"Ошибка загрузки" : self.downloader.stage;
            self.detailInfoLabel.text = self.downloader.errorText;
            self.detailInfoLabel.textColor = TSThemeError();
        } else {
            self.detailStageLabel.text = self.downloader.stage.length == 0 ? @"Загрузка" : self.downloader.stage;
            self.detailInfoLabel.text = self.downloader.message;
            self.detailInfoLabel.textColor = TSThemeVariant();
        }
    }
    if (self.detailStatusLabel) self.detailStatusLabel.text = [self detailStatusText];
    if (self.detailDownloadButton) {
        NSString *title;
        if (self.downloader.isDownloading) {
            title = @"Остановить загрузку";
        } else if (self.downloader.resumeData != nil) {
            title = @"Продолжить загрузку";
        } else if ([self fileIsCurrent]) {
            title = @"Поделиться IPA";
        } else if (self.model.downloadedFileURL != nil && self.model.downloadedVersion.length > 0
                   && ![self.model.downloadedVersion isEqualToString:self.model.manifest.version]) {
            title = [NSString stringWithFormat:@"Обновить до %@", self.model.manifest.version];
        } else {
            title = [NSString stringWithFormat:@"Скачать %@", self.model.manifest.version];
        }
        [self.detailDownloadButton setTitle:title forState:UIControlStateNormal];
    }
    if (self.detailSecondaryButton) {
        if (self.model.downloadedFileURL != nil && !self.downloader.isDownloading) {
            self.detailSecondaryButton.hidden = NO;
            if ([self fileIsCurrent]) {
                [self.detailSecondaryButton setTitle:@"Скачать заново" forState:UIControlStateNormal];
            } else {
                [self.detailSecondaryButton setTitle:[NSString stringWithFormat:@"Поделиться IPA %@", self.model.downloadedVersion] forState:UIControlStateNormal];
            }
        } else {
            self.detailSecondaryButton.hidden = YES;
        }
    }
}

- (NSString *)detailStatusText {
    TSManifest *manifest = self.model.manifest;
    if (self.downloader.isDownloading) {
        return [NSString stringWithFormat:@"Скачивание Femboytt %@… %d%%", manifest.version, (int)llround(self.downloader.progress * 100)];
    }
    if (self.model.downloadedFileURL != nil) {
        if ([self.model.downloadedVersion isEqualToString:manifest.version]) {
            return [NSString stringWithFormat:@"Femboytt %@ скачан · IPA готов к установке", manifest.version];
        }
        return [NSString stringWithFormat:@"Скачан Femboytt %@ · доступно обновление до %@", self.model.downloadedVersion, manifest.version];
    }
    if (self.model.manifestLoaded) {
        return [NSString stringWithFormat:@"Версия %@ · %@ · iOS IPA", manifest.version, manifest.channel];
    }
    return @"Проверяю последнюю версию…";
}

- (void)onDownloadTapped {
    if (self.downloader.isDownloading) {
        [self.downloader cancel];
        [self refreshDynamicUI];
        return;
    }
    if (self.downloader.resumeData != nil) {
        [self.downloader startWithURL:self.model.manifest.url
                          destination:self.model.downloadDestination
                               sha256:self.model.manifest.sha256
                              version:self.model.manifest.version];
        [self refreshDynamicUI];
        return;
    }
    if ([self fileIsCurrent]) {
        [self shareIPA];
        return;
    }
    [self startFreshDownload];
}

- (void)startFreshDownload {
    [self.downloader reset];
    [self.downloader startWithURL:self.model.manifest.url
                      destination:self.model.downloadDestination
                           sha256:self.model.manifest.sha256
                          version:self.model.manifest.version];
    [self refreshDynamicUI];
}

- (void)onSecondaryTapped {
    if ([self fileIsCurrent]) {
        [self startFreshDownload];
    } else if (self.model.downloadedFileURL != nil) {
        [self shareIPA];
    }
}

- (void)shareIPA {
    NSURL *url = self.model.downloadedFileURL;
    if (!url) return;
    UIActivityViewController *activity = [[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil];
    if (activity.popoverPresentationController) {
        activity.popoverPresentationController.sourceView = self.view;
        activity.popoverPresentationController.sourceRect = CGRectMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2, 1, 1);
    }
    [self presentViewController:activity animated:YES completion:nil];
}

#pragma mark - Settings

- (void)buildSettings {
    __weak typeof(self) weakSelf = self;
    UIButton *back = TSSymbolButton(@"chevron.left", @"←", ^{ [weakSelf switchTo:TSScreenHome]; });
    back.accessibilityLabel = @"Назад";
    UILabel *title = TSLabel(@"Настройки", 20, UIFontWeightSemibold, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
    [self add:TSHStack(@[back, title], 12, UIStackViewAlignmentCenter)];
    [self gap:2];

    [self add:TSSection(@"Вид")];
    UIStackView *lookStack = nil;
    UIView *lookCard = TSCard(&lookStack, 20, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(14, 18, 14, 18));
    UILabel *compactLabel = TSLabel(@"Компактный интерфейс", 15, UIFontWeightMedium, TSThemeOnSurface(), 0, NSTextAlignmentNatural);
    UISwitch *toggle = [[UISwitch alloc] init];
    toggle.translatesAutoresizingMaskIntoConstraints = NO;
    toggle.onTintColor = TSThemePrimary();
    toggle.on = self.model.compactUI;
    [toggle addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull act) {
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        self.model.compactUI = toggle.isOn;
        [self reloadPreservingScroll];
    }] forControlEvents:UIControlEventValueChanged];
    [compactLabel setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    [lookStack addArrangedSubview:TSHStack(@[compactLabel, toggle], 10, UIStackViewAlignmentCenter)];
    [lookStack addArrangedSubview:TSLabel(@"Размер текста следует системной настройке iOS. Шрифт и масштаб экрана тоже учитываются.", 12, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural)];
    [self add:lookCard];

    [self add:TSSection(@"Обновление TumanStore")];
    UIStackView *selfStack = nil;
    UIView *selfCard = TSCard(&selfStack, 20, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(18, 18, 18, 18));
    UILabel *status = TSLabel(@"Проверяю последнюю версию TumanStore…", 14, UIFontWeightSemibold, TSThemePrimary(), 0, NSTextAlignmentNatural);
    self.settingsStatusLabel = status;
    UILabel *notes = TSLabel(@"", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    self.settingsNotesLabel = notes;
    UIButton *updateButton = TSPillButton(@"Проверить снова", YES, 46, ^{ [weakSelf onStoreUpdateTapped]; });
    self.settingsUpdateButton = updateButton;
    [selfStack addArrangedSubview:status];
    [selfStack addArrangedSubview:notes];
    [selfStack addArrangedSubview:updateButton];
    [self add:selfCard];

    [self add:TSSection(@"Диагностика")];
    UIStackView *diagStack = nil;
    UIView *diagCard = TSCard(&diagStack, 20, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(18, 18, 18, 18));
    UILabel *diag = TSLabel(@"", 12.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural);
    self.settingsDiagLabel = diag;
    [diagStack addArrangedSubview:diag];
    [diagStack addArrangedSubview:TSSpacer(2)];
    [diagStack addArrangedSubview:TSPillButton(@"Проверить обновления", NO, 44, ^{ [weakSelf checkUpdates]; })];
    [diagStack addArrangedSubview:TSPillButton(@"Очистить кэш загрузок", NO, 44, ^{
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        [self.model clearDownloads];
        [self reloadPreservingScroll];
        [self showAlertWithTitle:@"Кэш очищен" message:@"Скачанные IPA и временные данные удалены."];
    })];
    [diagStack addArrangedSubview:TSPillButton(@"Скопировать ссылку на IPA", NO, 44, ^{
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        UIPasteboard.generalPasteboard.string = self.model.manifest.url.absoluteString;
        [self showAlertWithTitle:@"Ссылка скопирована" message:self.model.manifest.url.absoluteString];
    })];
    [diagStack addArrangedSubview:TSPillButton(@"Открыть релизы на GitHub", NO, 44, ^{
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        [self openLink:[NSURL URLWithString:@"https://github.com/noobwin1488-ux/glocktok-badges/releases"]];
    })];
    [self add:diagCard];

    [self add:TSSection(@"О приложении")];
    UIStackView *aboutStack = nil;
    UIView *aboutCard = TSCard(&aboutStack, 20, TSThemeSurfaceHigh(), YES, UIEdgeInsetsMake(18, 18, 18, 18));
    [aboutStack addArrangedSubview:TSLabel(@"TumanStore для iOS — магазин приложений Tuman. Скачивание Femboytt IPA с прогрессом, скоростью и докачкой, вход в аккаунт без пароля, бейджи и рамка профиля.", 13.5, UIFontWeightRegular, TSThemeVariant(), 0, NSTextAlignmentNatural)];
    [aboutStack addArrangedSubview:TSPillButton(@"Telegram @glock_tech1", NO, 44, ^{
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        [self openLink:[NSURL URLWithString:@"https://t.me/perekupGLOCK"]];
    })];
    [self add:aboutCard];
}

- (void)updateSettingsDynamic {
    TSManifest *manifest = self.model.manifest;
    if (self.settingsStatusLabel) {
        if (self.model.manifestLoaded) {
            if (![manifest.storeVersion isEqualToString:@"0.1"]) {
                self.settingsStatusLabel.text = [NSString stringWithFormat:@"Доступно обновление TumanStore %@", manifest.storeVersion];
            } else {
                self.settingsStatusLabel.text = @"TumanStore 0.1 · последняя версия";
            }
        } else {
            self.settingsStatusLabel.text = @"Не удалось проверить обновления";
        }
    }
    if (self.settingsNotesLabel) {
        self.settingsNotesLabel.text = self.model.manifestLoaded ? manifest.storeNotes : @"Проверьте подключение к интернету и попробуйте снова.";
    }
    if (self.settingsUpdateButton) {
        BOOL hasUpdate = self.model.manifestLoaded && ![manifest.storeVersion isEqualToString:@"0.1"];
        [self.settingsUpdateButton setTitle:hasUpdate ? [NSString stringWithFormat:@"Скачать обновление %@", manifest.storeVersion] : @"Проверить снова"
                                   forState:UIControlStateNormal];
    }
    if (self.settingsDiagLabel) self.settingsDiagLabel.text = [self diagnosticsText];
}

- (NSString *)diagnosticsText {
    TSManifest *manifest = self.model.manifest;
    NSString *versionText = self.model.manifestLoaded
        ? [NSString stringWithFormat:@"TumanStore: 0.1 (iOS) · в манифесте %@", manifest.version]
        : @"TumanStore: 0.1 (iOS)";
    NSString *femboytt;
    if (self.model.downloadedFileURL != nil) {
        femboytt = [NSString stringWithFormat:@"Femboytt IPA: скачано %@ · %@", self.model.downloadedVersion, self.model.downloadedName];
    } else {
        femboytt = @"Femboytt IPA: не скачано";
    }
    NSString *updateState = @"нет";
    if (self.model.downloadedFileURL != nil) {
        updateState = [self.model.downloadedVersion isEqualToString:manifest.version] ? @"нет" : @"доступно";
    }
    NSString *manifestSize = manifest.size > 0 ? TSFormatBytes(manifest.size) : @"неизвестно";
    NSArray<NSString *> *lines = @[
        versionText,
        [NSString stringWithFormat:@"Femboytt: %@", femboytt],
        [NSString stringWithFormat:@"В манифесте: %@ (%ld) · %@ · обновление: %@", manifest.version, (long)manifest.versionCode, manifestSize, updateState],
        [NSString stringWithFormat:@"Кэш загрузок: %@", TSFormatBytes(self.model.downloadCacheBytes)],
        [NSString stringWithFormat:@"Папка: %@", self.model.downloadsDirectory.path],
        [NSString stringWithFormat:@"Последняя ошибка: %@", self.model.lastError]
    ];
    return [lines componentsJoinedByString:@"\n"];
}

- (void)onStoreUpdateTapped {
    if (self.model.manifestLoaded && ![self.model.manifest.storeVersion isEqualToString:@"0.1"]) {
        [self openLink:self.model.manifest.storeURL];
    } else {
        [self checkUpdates];
    }
}

- (void)checkUpdates {
    __weak typeof(self) weakSelf = self;
    [self.model refreshManifest:^(BOOL ok) {
        __strong typeof(self) self = weakSelf;
        if (!self) return;
        if (!ok) self.model.lastError = @"Не удалось проверить обновления";
        [self refreshDynamicUI];
        if (self.screen == TSScreenSettings && self.settingsDiagLabel) {
            self.settingsDiagLabel.text = [self diagnosticsText];
        }
    }];
}

#pragma mark - Dynamic refresh

- (void)refreshDynamicUI {
    switch (self.screen) {
        case TSScreenHome:
            self.homeVersionLabel.text = [NSString stringWithFormat:@"Версия %@ · %@", self.model.manifest.version, self.model.manifest.channel];
            if (self.homeSummaryLabel) {
                self.homeSummaryLabel.text = [self homeSummaryText];
                self.homeSummaryLabel.textColor = self.downloader.isDownloading ? TSThemePrimary() : TSThemeVariant();
            }
            break;
        case TSScreenDetail:
            [self updateDetailDynamic];
            break;
        case TSScreenSettings:
            [self updateSettingsDynamic];
            break;
    }
}

- (NSString *)homeSummaryText {
    if (self.downloader.isDownloading) {
        return [NSString stringWithFormat:@"Загрузка: %d%% · %@",
                (int)llround(self.downloader.progress * 100), TSFormatSpeed(self.downloader.speedBps)];
    }
    if (self.model.downloadedFileURL != nil) {
        if ([self.model.downloadedVersion isEqualToString:self.model.manifest.version]) {
            return [NSString stringWithFormat:@"IPA скачан · Femboytt %@ · нажмите, чтобы открыть", self.model.manifest.version];
        }
        return [NSString stringWithFormat:@"Доступно обновление до %@ · нажмите, чтобы открыть", self.model.manifest.version];
    }
    return @"Нажмите, чтобы скачать IPA для iOS";
}

- (void)downloadDidUpdate {
    if ([NSThread isMainThread]) {
        [self refreshDynamicUI];
    } else {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf refreshDynamicUI]; });
    }
}

#pragma mark - Actions / helpers

- (void)onAccountTap {
    [self openAccount];
}

- (void)onOpenDetail {
    [self switchTo:TSScreenDetail];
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
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:controller];
    [nav setNavigationBarHidden:YES animated:NO];
    nav.view.backgroundColor = TSThemeBg();
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    UISheetPresentationController *sheet = nav.sheetPresentationController;
    if (sheet) {
        sheet.detents = @[[UISheetPresentationControllerDetent largeDetent]];
        sheet.prefersGrabberVisible = YES;
        sheet.preferredCornerRadius = 28;
    }
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)showAlertWithTitle:(NSString *)title message:(NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Понятно" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
