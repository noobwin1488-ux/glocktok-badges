#import "TSApp.h"
#import <CommonCrypto/CommonDigest.h>
#import <QuartzCore/QuartzCore.h>
#import <fcntl.h>
#import <sys/stat.h>
#import <unistd.h>

@implementation UIColor (TSHex)
+ (UIColor *)ts_colorWithHex:(uint32_t)hex alpha:(CGFloat)alpha {
    return [UIColor colorWithRed:((hex >> 16) & 0xFF) / 255.0
                           green:((hex >> 8) & 0xFF) / 255.0
                            blue:(hex & 0xFF) / 255.0
                           alpha:alpha];
}
+ (UIColor *)ts_colorWithHex:(uint32_t)hex {
    return [self ts_colorWithHex:hex alpha:1.0];
}
@end

@implementation TSChangelogEntry
@end

@implementation TSBadgeItem
@end

@implementation TSTapGestureRecognizer
@end

static NSString *TSAppVersion(void) { return @"0.2"; }
NSString *TSAppVersionString(void) { return TSAppVersion(); }
static NSString *TSDefaultManifestURL(void) { return @"https://raw.githubusercontent.com/noobwin1488-ux/glocktok-badges/main/ios.json"; }
static NSURL *TSFallbackURL(void) { return [NSURL URLWithString:@"https://github.com/noobwin1488-ux/glocktok-badges/releases/download/femboytt-ios-v0.1/Femboytt-0.1-iOS.ipa"]; }
static NSURL *TSFallbackStoreURL(void) { return [NSURL URLWithString:@"https://github.com/noobwin1488-ux/glocktok-badges/releases/download/tumanstore-ios-v0.2/TumanStore-0.2-iOS.ipa"]; }

@implementation TSManifest
+ (TSManifest *)fallbackManifest {
    TSManifest *m = [[TSManifest alloc] init];
    m.version = @"0.1";
    m.versionCode = 1;
    m.url = TSFallbackURL();
    m.title = @"Femboytt 0.1 iOS";
    m.notes = @"Femboytt 0.1 для iOS: настройки в стиле Femboytt, ползунок скорости, вкладка региона, скрытие элементов интерфейса и фирменная иконка.";
    m.channel = @"Release";
    m.tiktokVersion = @"48.3.0";
    m.descriptionText = @"Femboytt — мод TikTok для iOS от @glock_tech1. Настройки в стиле Femboytt, ползунок скорости, скрытие элементов интерфейса и фирменная иконка. IPA устанавливается через TrollStore, ESign, Sideloadly или AltStore.";
    m.sha256 = @"";
    m.size = 0;
    TSChangelogEntry *e = [[TSChangelogEntry alloc] init];
    e.version = @"0.1";
    e.channel = @"Release";
    e.notes = @"Первый релиз Femboytt для iOS: настройки, ползунок скорости, регион, скрытие элементов интерфейса и фирменная иконка.";
    m.changelog = @[e];
    m.storeVersion = TSAppVersion();
    m.storeURL = TSFallbackStoreURL();
    m.storeNotes = @"TumanStore 0.2 для iOS: дизайн как в APK — Liquid Glass, тёмный фон и быстрая загрузка в 16 потоков с докачкой.";
    return m;
}
@end

static TSManifest * _Nullable TSParseManifest(NSData *data) {
    if (!data || data.length == 0) return nil;
    id root = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![root isKindOfClass:[NSDictionary class]]) return nil;
    NSDictionary *obj = (NSDictionary *)root;
    TSManifest *fallback = [TSManifest fallbackManifest];
    TSManifest *m = [[TSManifest alloc] init];
    m.version = [obj[@"version"] isKindOfClass:[NSString class]] ? obj[@"version"] : @"0.1";
    NSString *urlString = [obj[@"url"] isKindOfClass:[NSString class]] ? obj[@"url"] : @"";
    NSURL *url = urlString.length > 0 ? [NSURL URLWithString:urlString] : nil;
    m.url = url ?: fallback.url;
    NSDictionary *store = [obj[@"store"] isKindOfClass:[NSDictionary class]] ? obj[@"store"] : @{};
    NSString *storeURLString = [store[@"url"] isKindOfClass:[NSString class]] ? store[@"url"] : fallback.storeURL.absoluteString;
    m.storeURL = [NSURL URLWithString:storeURLString] ?: fallback.storeURL;
    NSMutableArray *changelog = [NSMutableArray array];
    if ([obj[@"changelog"] isKindOfClass:[NSArray class]]) {
        for (NSDictionary *item in obj[@"changelog"]) {
            if (![item isKindOfClass:[NSDictionary class]]) continue;
            TSChangelogEntry *entry = [[TSChangelogEntry alloc] init];
            entry.version = [item[@"version"] isKindOfClass:[NSString class]] ? item[@"version"] : @"";
            entry.channel = [item[@"channel"] isKindOfClass:[NSString class]] ? item[@"channel"] : @"";
            entry.notes = [item[@"notes"] isKindOfClass:[NSString class]] ? item[@"notes"] : @"";
            [changelog addObject:entry];
        }
    }
    m.changelog = changelog.count > 0 ? changelog : fallback.changelog;
    m.size = [obj[@"size"] isKindOfClass:[NSNumber class]] ? [obj[@"size"] longLongValue] : 0;
    m.versionCode = [obj[@"version_code"] isKindOfClass:[NSNumber class]] ? [obj[@"version_code"] integerValue] : 1;
    NSString *channel = [obj[@"channel"] isKindOfClass:[NSString class]] ? obj[@"channel"] : @"Release";
    m.channel = channel.length == 0 ? @"Release" : channel;
    m.title = [obj[@"title"] isKindOfClass:[NSString class]] ? obj[@"title"] : [NSString stringWithFormat:@"Femboytt %@ iOS", m.version];
    m.notes = [obj[@"notes"] isKindOfClass:[NSString class]] ? obj[@"notes"] : fallback.notes;
    m.tiktokVersion = [obj[@"tiktok_version"] isKindOfClass:[NSString class]] ? obj[@"tiktok_version"] : @"47.9.3";
    m.descriptionText = [obj[@"description"] isKindOfClass:[NSString class]] ? obj[@"description"] : fallback.descriptionText;
    m.sha256 = [obj[@"sha256"] isKindOfClass:[NSString class]] ? obj[@"sha256"] : @"";
    m.storeVersion = [store[@"version"] isKindOfClass:[NSString class]] ? store[@"version"] : TSAppVersion();
    m.storeNotes = [store[@"notes"] isKindOfClass:[NSString class]] ? store[@"notes"] : fallback.storeNotes;
    return m;
}

#pragma mark - Helpers

static NSString *TSComma(NSString *value) {
    return [value stringByReplacingOccurrencesOfString:@"." withString:@","];
}

UILabel *TSLabel(NSString *text, CGFloat size, UIFontWeight weight, UIColor *color, NSInteger lines, NSTextAlignment align) {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    label.numberOfLines = lines;
    label.textAlignment = align;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    [label setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisVertical];
    return label;
}

UIView *TSSpacer(CGFloat height) {
    UIView *view = [[UIView alloc] init];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    view.userInteractionEnabled = NO;
    [view.heightAnchor constraintEqualToConstant:height].active = YES;
    return view;
}

UIView *TSFlexSpacer(void) {
    UIView *view = [[UIView alloc] init];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    [view setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    [view setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    return view;
}

UIStackView *TSHStack(NSArray<UIView *> *views, CGFloat spacing, UIStackViewAlignment alignment) {
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:views];
    stack.axis = UILayoutConstraintAxisHorizontal;
    stack.alignment = alignment;
    stack.spacing = spacing;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    return stack;
}

UIStackView *TSVStack(NSArray<UIView *> *views, CGFloat spacing, UIStackViewAlignment alignment) {
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:views];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = alignment;
    stack.spacing = spacing;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    return stack;
}

UIView *TSGlassCard(UIStackView **outStack, CGFloat radius, UIColor *color, CGFloat tintAlpha, UIEdgeInsets padding) {
    TSGlassView *card = [[TSGlassView alloc] initWithColor:color radius:radius alpha:tintAlpha border:YES];
    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentFill;
    stack.spacing = 0;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:card.topAnchor constant:padding.top],
        [stack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:padding.left],
        [stack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-padding.right],
        [stack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-padding.bottom]
    ]];
    if (outStack) *outStack = stack;
    return card;
}

UIView *TSRoundView(UIColor *color, CGFloat radius) {
    UIView *view = [[UIView alloc] init];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    view.backgroundColor = color;
    view.layer.cornerRadius = radius;
    view.layer.cornerCurve = kCACornerCurveContinuous;
    view.layer.masksToBounds = YES;
    return view;
}

void TSRoundCorners(UIView *view, CGFloat radius) {
    view.layer.cornerRadius = radius;
    view.layer.cornerCurve = kCACornerCurveContinuous;
    view.layer.masksToBounds = YES;
}

UILabel *TSSection(NSString *title) {
    return TSLabel(title, 16, UIFontWeightMedium, TSThemeOnSurface(), 1, NSTextAlignmentNatural);
}

UIButton *TSPillButton(NSString *title, BOOL primary, CGFloat height, dispatch_block_t action) {
    TSGlassButton *button = [[TSGlassButton alloc] initWithFrame:CGRectZero];
    UIColor *base = primary ? TSThemePrimary() : TSThemeSecondaryContainer();
    [button applyGlassColor:base alpha:(primary ? 0.76 : 0.63) radius:MIN(24.0, height / 2.0)];
    button.contentEdgeInsets = UIEdgeInsetsMake(0, 20, 0, 20);
    button.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    [button setTitleColor:(primary ? TSThemeOnPrimary() : TSThemeOnSecondaryContainer()) forState:UIControlStateNormal];
    [button setTitleColor:[(primary ? TSThemeOnPrimary() : TSThemeOnSecondaryContainer()) colorWithAlphaComponent:0.55] forState:UIControlStateDisabled];
    [button setTitle:title forState:UIControlStateNormal];
    [button.heightAnchor constraintEqualToConstant:height].active = YES;
    [button addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull act) {
        if (action) action();
    }] forControlEvents:UIControlEventTouchUpInside];
    return button;
}

UIButton *TSGlassSymbolButton(NSString *symbol, NSString *fallback, CGFloat size, dispatch_block_t action) {
    TSGlassButton *button = [[TSGlassButton alloc] initWithFrame:CGRectZero];
    [button applyGlassColor:TSThemeSurfaceHigh() alpha:(0xA6 / 255.0) radius:16.0];
    UIImage *image = [UIImage systemImageNamed:symbol];
    if (image) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:size * 0.40 weight:UIImageSymbolWeightMedium];
        [button setImage:[image imageWithConfiguration:config] forState:UIControlStateNormal];
        button.tintColor = TSThemeOnSurface();
    } else {
        [button setTitle:fallback forState:UIControlStateNormal];
        [button setTitleColor:TSThemeOnSurface() forState:UIControlStateNormal];
        button.titleLabel.font = [UIFont systemFontOfSize:size * 0.42 weight:UIFontWeightMedium];
    }
    [button.widthAnchor constraintEqualToConstant:size].active = YES;
    [button.heightAnchor constraintEqualToConstant:size].active = YES;
    [button addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull act) {
        if (action) action();
    }] forControlEvents:UIControlEventTouchUpInside];
    return button;
}

UIButton *TSPlainButton(NSString *title, CGFloat size, UIFontWeight weight, UIColor *color, dispatch_block_t action) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.contentEdgeInsets = UIEdgeInsetsMake(8, 8, 8, 8);
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:color forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:size weight:weight];
    button.titleLabel.lineBreakMode = NSLineBreakByWordWrapping;
    button.titleLabel.numberOfLines = 0;
    button.titleLabel.textAlignment = NSTextAlignmentCenter;
    [button addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull act) {
        if (action) action();
    }] forControlEvents:UIControlEventTouchUpInside];
    return button;
}

UIView *TSChipWithLabel(NSString *text, UIColor *bg, UIColor *fg, UILabel * _Nullable * _Nullable outLabel) {
    UIView *container = TSRoundView(bg, 14);
    UILabel *label = TSLabel(text, 11, UIFontWeightMedium, fg, 1, NSTextAlignmentCenter);
    label.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.topAnchor constraintEqualToAnchor:container.topAnchor constant:5],
        [label.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-5],
        [label.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:12],
        [label.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-12]
    ]];
    [container setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [container setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [label setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    if (outLabel) *outLabel = label;
    return container;
}

UIView *TSChip(NSString *text, UIColor *bg, UIColor *fg) {
    return TSChipWithLabel(text, bg, fg, NULL);
}

UIImage * _Nullable TSBundleImage(NSString *name) {
    UIImage *image = [UIImage imageNamed:name];
    if (image) return image;
    NSString *path = [[NSBundle mainBundle] pathForResource:name ofType:@"png"];
    if (path) return [UIImage imageWithContentsOfFile:path];
    return nil;
}

UIImageView *TSAppIconView(CGFloat size, NSString *name) {
    UIImageView *view = [[UIImageView alloc] init];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    view.image = TSBundleImage(name) ?: [UIImage systemImageNamed:@"app.fill"];
    view.tintColor = TSThemePrimary();
    view.contentMode = UIViewContentModeScaleAspectFill;
    view.clipsToBounds = YES;
    view.layer.cornerRadius = size * 0.23;
    view.layer.cornerCurve = kCACornerCurveContinuous;
    view.backgroundColor = TSThemePrimaryContainer();
    [view.widthAnchor constraintEqualToConstant:size].active = YES;
    [view.heightAnchor constraintEqualToConstant:size].active = YES;
    return view;
}

NSString *TSFormatMB(long long bytes) {
    if (bytes < 0) bytes = 0;
    return [TSComma([NSString stringWithFormat:@"%.1f", (double)bytes / (1024.0 * 1024.0)]) stringByAppendingString:@" МБ"];
}

NSString *TSFormatBytes(long long bytes) {
    if (bytes <= 0) return @"0 Б";
    if (bytes < 1024) return [NSString stringWithFormat:@"%lld Б", bytes];
    if (bytes < 1024 * 1024) return [TSComma([NSString stringWithFormat:@"%.1f", bytes / 1024.0]) stringByAppendingString:@" КБ"];
    if (bytes < 1024LL * 1024LL * 1024LL) return TSFormatMB(bytes);
    return [TSComma([NSString stringWithFormat:@"%.2f", bytes / (1024.0 * 1024.0 * 1024.0)]) stringByAppendingString:@" ГБ"];
}

NSString *TSFormatSpeed(double bps) {
    if (bps <= 0 || !isfinite(bps)) return @"0,0 МБ/с";
    return [TSComma([NSString stringWithFormat:@"%.1f", bps / (1024.0 * 1024.0)]) stringByAppendingString:@" МБ/с"];
}

NSString *TSFormatETA(double seconds) {
    if (seconds <= 0 || !isfinite(seconds)) return @"—";
    long total = (long)ceil(seconds);
    if (total < 1) total = 1;
    if (total >= 60) {
        return [NSString stringWithFormat:@"%ld мин %ld с", total / 60, total % 60];
    }
    return [NSString stringWithFormat:@"%ld с", total];
}

NSString *TSCleanNickname(NSString *raw) {
    NSString *name = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    while ([name hasPrefix:@"@"]) {
        name = [name substringFromIndex:1];
        name = [name stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    }
    return name;
}

BOOL TSValidNickname(NSString *name) {
    if (name.length == 0 || name.length > 32) return NO;
    static NSRegularExpression *regex = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        regex = [NSRegularExpression regularExpressionWithPattern:@"^[\\p{L}\\p{N}._-]+$" options:0 error:nil];
    });
    return [regex firstMatchInString:name options:0 range:NSMakeRange(0, name.length)] != nil;
}

#pragma mark - StoreModel

@interface TSStoreModel ()
@property (nonatomic, strong, readwrite) TSManifest *manifest;
@property (nonatomic, assign) BOOL fetching;
@end

@implementation TSStoreModel {
    NSUserDefaults *_defaults;
}

+ (instancetype)shared {
    static TSStoreModel *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ instance = [[TSStoreModel alloc] init]; });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _defaults = [NSUserDefaults standardUserDefaults];
        _manifest = [TSManifest fallbackManifest];
        NSData *cached = [_defaults dataForKey:@"ios_manifest_json"];
        if (cached) {
            TSManifest *parsed = TSParseManifest(cached);
            if (parsed) {
                _manifest = parsed;
                _manifestLoaded = YES;
            }
        }
    }
    return self;
}

- (void)refreshManifest:(void (^)(BOOL ok))completion {
    if (self.fetching) return;
    self.fetching = YES;
    self.lastManifestCheck = [NSDate date];
    NSArray<NSString *> *mirrors = @[
        TSDefaultManifestURL(),
        @"https://gcore.jsdelivr.net/gh/noobwin1488-ux/glocktok-badges@main/ios.json",
        @"https://cdn.jsdelivr.net/gh/noobwin1488-ux/glocktok-badges@main/ios.json",
        @"https://raw.githack.com/noobwin1488-ux/glocktok-badges/main/ios.json",
        @"https://cdn.statically.io/gh/noobwin1488-ux/glocktok-badges/main/ios.json"
    ];
    [self tryFetchMirrors:mirrors index:0 completion:completion];
}

- (void)tryFetchMirrors:(NSArray<NSString *> *)mirrors index:(NSUInteger)index completion:(void (^)(BOOL ok))completion {
    if (index >= mirrors.count) {
        self.fetching = NO;
        if (completion) completion(NO);
        return;
    }
    NSURL *url = [NSURL URLWithString:mirrors[index]];
    if (!url) {
        [self tryFetchMirrors:mirrors index:index + 1 completion:completion];
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.cachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    request.timeoutInterval = 15;
    [request setValue:[NSString stringWithFormat:@"TumanStore-iOS/%@", TSAppVersion()] forHTTPHeaderField:@"User-Agent"];
    __weak typeof(self) weakSelf = self;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            __strong typeof(self) self = weakSelf;
            if (!self) return;
            NSInteger status = [response isKindOfClass:[NSHTTPURLResponse class]] ? ((NSHTTPURLResponse *)response).statusCode : 200;
            TSManifest *parsed = data ? TSParseManifest(data) : nil;
            if (parsed && status == 200) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    self.manifest = parsed;
                    self.manifestLoaded = YES;
                    [self->_defaults setObject:data forKey:@"ios_manifest_json"];
                    self.fetching = NO;
                    if (completion) completion(YES);
                });
            } else {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [self tryFetchMirrors:mirrors index:index + 1 completion:completion];
                });
            }
        }];
    [task resume];
}

- (void)fetchBadges:(void (^)(NSArray<TSBadgeItem *> *items))completion {
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:
        [NSURL URLWithString:@"https://raw.githubusercontent.com/noobwin1488-ux/glocktok-badges/main/badges.json"]];
    request.cachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    request.timeoutInterval = 15;
    [request setValue:[NSString stringWithFormat:@"TumanStore-iOS/%@", TSAppVersion()] forHTTPHeaderField:@"User-Agent"];
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            NSMutableArray *result = [NSMutableArray array];
            if (data) {
                id root = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
                if ([root isKindOfClass:[NSDictionary class]] && [root[@"badges"] isKindOfClass:[NSArray class]]) {
                    for (NSDictionary *item in root[@"badges"]) {
                        if (![item isKindOfClass:[NSDictionary class]]) continue;
                        TSBadgeItem *badge = [[TSBadgeItem alloc] init];
                        badge.title = [item[@"title_ru"] isKindOfClass:[NSString class]] ? item[@"title_ru"]
                            : ([item[@"title"] isKindOfClass:[NSString class]] ? item[@"title"] : @"Бейдж");
                        badge.text = [item[@"text_ru"] isKindOfClass:[NSString class]] ? item[@"text_ru"]
                            : ([item[@"text"] isKindOfClass:[NSString class]] ? item[@"text"] : @"");
                        badge.colour = [item[@"colour"] isKindOfClass:[NSString class]] ? item[@"colour"] : @"B388FF";
                        [result addObject:badge];
                    }
                }
            }
            NSArray *items = result.count > 10 ? [result subarrayWithRange:NSMakeRange(0, 10)] : [result copy];
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) completion(items);
            });
        }];
    [task resume];
}

- (NSString *)nickname { return [_defaults stringForKey:@"nickname"] ?: @""; }
- (void)setNickname:(NSString *)value { [_defaults setObject:value ?: @"" forKey:@"nickname"]; }
- (BOOL)verified { return self.nickname.length > 0; }
- (NSString *)pendingCode { return [_defaults stringForKey:@"pending_code"] ?: @""; }
- (void)setPendingCode:(NSString *)value { [_defaults setObject:value ?: @"" forKey:@"pending_code"]; }
- (NSTimeInterval)pendingUntil { return [_defaults doubleForKey:@"pending_until"]; }
- (void)setPendingUntil:(NSTimeInterval)value { [_defaults setDouble:value forKey:@"pending_until"]; }

- (void)logout {
    for (NSString *key in @[@"nickname", @"pending_code", @"pending_until", @"tiktok_id", @"avatar_url"]) {
        [_defaults removeObjectForKey:key];
    }
}

- (BOOL)compactUI { return [_defaults boolForKey:@"ui_compact"]; }
- (void)setCompactUI:(BOOL)value { [_defaults setBool:value forKey:@"ui_compact"]; }

- (NSURL *)downloadsDirectory {
    NSURL *docs = [[[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask] firstObject];
    if (!docs) docs = [NSURL fileURLWithPath:NSTemporaryDirectory()];
    return [docs URLByAppendingPathComponent:@"Downloads" isDirectory:YES];
}

- (NSString *)downloadFileName {
    return [NSString stringWithFormat:@"Femboytt-%@-iOS.ipa", self.manifest.version];
}

- (NSURL *)downloadDestination {
    return [self.downloadsDirectory URLByAppendingPathComponent:self.downloadFileName];
}

- (NSString *)downloadedVersion { return [_defaults stringForKey:@"downloaded_version"] ?: @""; }
- (void)setDownloadedVersion:(NSString *)value { [_defaults setObject:value ?: @"" forKey:@"downloaded_version"]; }
- (NSString *)downloadedPath { return [_defaults stringForKey:@"downloaded_path"] ?: @""; }
- (void)setDownloadedPath:(NSString *)value { [_defaults setObject:value ?: @"" forKey:@"downloaded_path"]; }
- (NSString *)lastError { return [_defaults stringForKey:@"last_error"] ?: @"нет"; }
- (void)setLastError:(NSString *)value { [_defaults setObject:value ?: @"нет" forKey:@"last_error"]; }

- (void)markDownloadedVersion:(NSString *)version url:(NSURL *)url {
    self.downloadedVersion = version;
    self.downloadedPath = url.path;
    [_defaults setObject:url.lastPathComponent forKey:@"downloaded_name"];
}

- (NSURL * _Nullable)downloadedFileURL {
    NSString *path = self.downloadedPath;
    if (path.length > 0 && [[NSFileManager defaultManager] fileExistsAtPath:path]) {
        return [NSURL fileURLWithPath:path];
    }
    NSURL *candidate = self.downloadDestination;
    if ([[NSFileManager defaultManager] fileExistsAtPath:candidate.path]) return candidate;
    return nil;
}

- (NSString *)downloadedName {
    NSURL *url = self.downloadedFileURL;
    if (url) return url.lastPathComponent;
    NSString *version = self.downloadedVersion.length > 0 ? self.downloadedVersion : self.manifest.version;
    return [NSString stringWithFormat:@"Femboytt-%@-iOS.ipa", version];
}

- (long long)downloadCacheBytes {
    long long total = 0;
    NSArray *items = [[NSFileManager defaultManager] contentsOfDirectoryAtURL:self.downloadsDirectory
        includingPropertiesForKeys:@[NSURLFileSizeKey] options:0 error:nil];
    for (NSURL *item in items) {
        NSNumber *size = nil;
        [item getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
        if (size) total += size.longLongValue;
    }
    return total;
}

- (void)clearDownloads {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray *items = [fm contentsOfDirectoryAtURL:self.downloadsDirectory includingPropertiesForKeys:nil options:0 error:nil];
    for (NSURL *item in items) [fm removeItemAtURL:item error:nil];
    self.downloadedVersion = @"";
    self.downloadedPath = @"";
    [_defaults removeObjectForKey:@"downloaded_name"];
    [[TSStoreDownloader shared] reset];
    self.lastError = @"нет";
}
@end

#pragma mark - StoreDownloader

static const long long TSDownloadChunkSize = 2LL * 1024LL * 1024LL;
static const NSInteger TSDownloadParallelLimit = 16;

@interface TSChunkState : NSObject
@property (nonatomic, assign) NSInteger index; // -2 probe, -1 single stream, >= 0 chunk
@property (nonatomic, assign) long long start;
@property (nonatomic, assign) long long end;
@property (nonatomic, assign) long long written;
@property (nonatomic, assign) NSInteger attempts;
@property (nonatomic, assign) NSInteger generation;
@property (nonatomic, assign) BOOL fatal;
@property (nonatomic, assign) BOOL retryable;
@property (nonatomic, copy, nullable) NSString *responseError;
@property (nonatomic, strong, nullable) NSURLSessionDataTask *task;
@end

@implementation TSChunkState
@end

@interface TSStoreDownloader () <NSURLSessionDataDelegate>
@property (nonatomic, assign, readwrite) BOOL isDownloading;
@property (nonatomic, assign, readwrite) BOOL canResume;
@property (nonatomic, assign, readwrite) BOOL verifying;
@property (nonatomic, assign, readwrite) double progress;
@property (nonatomic, assign, readwrite) long long totalBytes;
@property (nonatomic, assign, readwrite) long long downloadedBytes;
@property (nonatomic, assign, readwrite) double speedBps;
@property (nonatomic, strong, nullable, readwrite) NSURL *completedURL;

@property (nonatomic, strong) NSOperationQueue *queue;
@property (nonatomic, assign) NSInteger generation;
@property (nonatomic, strong, nullable) NSURLSession *session;
@property (nonatomic, strong, nullable) NSURL *pendingURL;
@property (nonatomic, strong, nullable) NSURL *destinationURL;
@property (nonatomic, copy) NSString *pendingVersion;
@property (nonatomic, copy) NSString *expectedSha;
@property (nonatomic, assign) long long expectedTotal;
@property (nonatomic, copy) NSString *partPath;
@property (nonatomic, copy) NSString *metaPath;
@property (nonatomic, assign) int fd;
@property (nonatomic, assign) NSInteger totalChunks;
@property (nonatomic, strong) NSMutableSet<NSNumber *> *doneChunks;
@property (nonatomic, strong) NSMutableArray<NSNumber *> *pendingIndices;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, TSChunkState *> *taskStates;
@property (nonatomic, strong) NSMutableSet<TSChunkState *> *activeStates;
@property (nonatomic, assign) BOOL singleMode;
@property (nonatomic, assign) BOOL cancelled;
@property (nonatomic, assign) CFTimeInterval uiLastNotify;
@property (nonatomic, assign) CFTimeInterval speedLastAt;
@property (nonatomic, assign) long long speedLastBytes;
@property (nonatomic, assign) NSInteger probeAttempts;
@property (nonatomic, assign) BOOL rangeSupported;
@end

@implementation TSStoreDownloader

+ (instancetype)shared {
    static TSStoreDownloader *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ instance = [[TSStoreDownloader alloc] init]; });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _queue = [[NSOperationQueue alloc] init];
        _queue.maxConcurrentOperationCount = 1;
        _queue.name = @"TumanStoreDownloader";
        _queue.qualityOfService = NSQualityOfServiceUserInitiated;
        _stage = @"";
        _message = @"";
        _errorText = @"";
        _pendingVersion = @"";
        _expectedSha = @"";
        _fd = -1;
        _doneChunks = [NSMutableSet set];
        _pendingIndices = [NSMutableArray array];
        _taskStates = [NSMutableDictionary dictionary];
        _activeStates = [NSMutableSet set];
    }
    return self;
}

- (void)reset {
    [self.queue addOperationWithBlock:^{
        self.generation += 1;
        self.cancelled = YES;
        [self cancelAllTasksOnQueue];
        [self closeFDOnQueue];
        if (self.session) {
            [self.session invalidateAndCancel];
            self.session = nil;
        }
        [self deletePartFilesOnQueue];
        self.isDownloading = NO;
        self.verifying = NO;
        self.canResume = NO;
        self.progress = 0;
        self.totalBytes = 0;
        self.downloadedBytes = 0;
        self.speedBps = 0;
        self.stage = @"";
        self.message = @"";
        self.errorText = @"";
        self.completedURL = nil;
        self.pendingURL = nil;
        self.destinationURL = nil;
        self.pendingVersion = @"";
        self.expectedSha = @"";
        self.expectedTotal = 0;
        self.doneChunks = [NSMutableSet set];
        self.pendingIndices = [NSMutableArray array];
        self.totalChunks = 0;
        self.singleMode = NO;
        self.cancelled = NO;
        [self notify];
    }];
}

- (NSString *)partPathForDestination:(NSURL *)destination {
    return [destination.path stringByAppendingString:@".part"];
}

- (NSString *)metaPathForDestination:(NSURL *)destination {
    return [[self partPathForDestination:destination] stringByAppendingString:@".meta"];
}

- (void)deletePartFilesOnQueue {
    NSMutableSet<NSString *> *paths = [NSMutableSet set];
    if (self.partPath.length > 0) [paths addObject:self.partPath];
    if (self.metaPath.length > 0) [paths addObject:self.metaPath];
    if (self.destinationURL) {
        [paths addObject:[self partPathForDestination:self.destinationURL]];
        [paths addObject:[self metaPathForDestination:self.destinationURL]];
    }
    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSString *path in paths) {
        if ([[NSFileManager defaultManager] fileExistsAtPath:path]) [fm removeItemAtPath:path error:nil];
    }
}

- (void)closeFDOnQueue {
    if (self.fd >= 0) {
        close(self.fd);
        self.fd = -1;
    }
}

- (void)cancelAllTasksOnQueue {
    for (TSChunkState *state in self.taskStates.allValues) {
        [state.task cancel];
    }
    [self.taskStates removeAllObjects];
    [self.activeStates removeAllObjects];
    [self.pendingIndices removeAllObjects];
}

- (NSDictionary * _Nullable)readMetaOnQueue {
    if (self.metaPath.length == 0) return nil;
    NSData *data = [NSData dataWithContentsOfFile:self.metaPath];
    if (!data) return nil;
    id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    return [obj isKindOfClass:[NSDictionary class]] ? (NSDictionary *)obj : nil;
}

- (void)writeMetaOnQueue {
    if (self.metaPath.length == 0 || !self.pendingURL) return;
    NSArray *sorted = [[self.doneChunks allObjects] sortedArrayUsingComparator:^NSComparisonResult(NSNumber *a, NSNumber *b) {
        return [a compare:b];
    }];
    NSDictionary *meta = @{
        @"url": self.pendingURL.absoluteString ?: @"",
        @"total": @(self.totalBytes),
        @"done": sorted
    };
    NSData *data = [NSJSONSerialization dataWithJSONObject:meta options:0 error:nil];
    if (data) [data writeToFile:self.metaPath options:NSDataWritingAtomic error:nil];
}

- (BOOL)loadResumeMetaOnQueueForURL:(NSURL *)url destination:(NSURL *)destination
                             total:(long long *)outTotal done:(NSMutableSet<NSNumber *> *)outDone {
    NSString *part = [self partPathForDestination:destination];
    NSString *metaPath = [self metaPathForDestination:destination];
    NSDictionary *meta = nil;
    NSData *metaData = [NSData dataWithContentsOfFile:metaPath];
    if (metaData) {
        id obj = [NSJSONSerialization JSONObjectWithData:metaData options:0 error:nil];
        if ([obj isKindOfClass:[NSDictionary class]]) meta = (NSDictionary *)obj;
    }
    if (!meta) return NO;
    if (![[meta[@"url"] description] isEqualToString:url.absoluteString ?: @""]) return NO;
    long long total = [meta[@"total"] isKindOfClass:[NSNumber class]] ? [meta[@"total"] longLongValue] : 0;
    if (total <= 0) return NO;
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:part]) return NO;
    NSDictionary *attrs = [fm attributesOfItemAtPath:part error:nil];
    if ([attrs[NSFileSize] longLongValue] != total) return NO;
    NSArray *doneArray = [meta[@"done"] isKindOfClass:[NSArray class]] ? meta[@"done"] : nil;
    if (!doneArray) return NO;
    long long chunks = (total + TSDownloadChunkSize - 1) / TSDownloadChunkSize;
    NSMutableSet *done = [NSMutableSet set];
    for (id item in doneArray) {
        if (![item isKindOfClass:[NSNumber class]]) continue;
        NSInteger idx = [item integerValue];
        if (idx >= 0 && idx < chunks) [done addObject:@(idx)];
    }
    if (done.count == 0 || done.count >= chunks) return NO;
    if (outTotal) *outTotal = total;
    if (outDone) [outDone addObjectsFromArray:done.allObjects];
    return YES;
}

- (long long)doneBytesForChunks:(NSSet<NSNumber *> *)done total:(long long)total {
    long long bytes = 0;
    for (NSNumber *num in done) {
        long long start = (long long)num.integerValue * TSDownloadChunkSize;
        long long end = MIN(total - 1, start + TSDownloadChunkSize - 1);
        if (end >= start) bytes += (end - start + 1);
    }
    return bytes;
}

- (BOOL)canResumeDownloadForURL:(NSURL *)url destination:(NSURL *)destination {
    if (self.isDownloading || self.verifying) return NO;
    NSMutableSet *done = [NSMutableSet set];
    return [self loadResumeMetaOnQueueForURL:url destination:destination total:NULL done:done];
}

- (void)startWithURL:(NSURL *)url destination:(NSURL *)destination
              sha256:(NSString *)sha256 version:(NSString *)version
                size:(long long)expectedSize {
    if (!url || !destination) return;
    [self.queue addOperationWithBlock:^{
        if (self.isDownloading || self.verifying) return;
        [self cancelAllTasksOnQueue];
        [self closeFDOnQueue];
        if (self.session) {
            [self.session invalidateAndCancel];
            self.session = nil;
        }
        self.generation += 1;
        self.cancelled = NO;
        self.pendingURL = url;
        self.destinationURL = destination;
        self.expectedSha = sha256 ?: @"";
        self.pendingVersion = version ?: @"";
        self.expectedTotal = expectedSize > 0 ? expectedSize : 0;
        self.partPath = [self partPathForDestination:destination];
        self.metaPath = [self metaPathForDestination:destination];
        self.errorText = @"";
        self.completedURL = nil;
        self.canResume = NO;
        self.doneChunks = [NSMutableSet set];
        self.pendingIndices = [NSMutableArray array];
        self.totalChunks = 0;
        self.singleMode = NO;
        self.probeAttempts = 0;
        self.rangeSupported = NO;
        self.speedBps = 0;
        self.speedLastAt = 0;
        self.speedLastBytes = 0;
        self.uiLastNotify = 0;
        self.totalBytes = 0;
        self.downloadedBytes = 0;
        self.progress = 0;
        self.stage = @"Скачивание Femboytt";
        self.message = @"Подключение к серверу…";
        self.isDownloading = YES;
        self.verifying = NO;

        NSFileManager *fm = [NSFileManager defaultManager];
        [fm createDirectoryAtURL:destination.URLByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];

        NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
        config.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
        config.timeoutIntervalForRequest = 30;
        config.timeoutIntervalForResource = 60 * 60;
        config.HTTPMaximumConnectionsPerHost = TSDownloadParallelLimit + 4;
        config.URLCache = nil;
        self.session = [NSURLSession sessionWithConfiguration:config delegate:self delegateQueue:self.queue];
        [self sendProbeOnQueue];
        [self notify];
    }];
}

- (NSMutableURLRequest *)baseRequestForURL:(NSURL *)url timeout:(NSTimeInterval)timeout {
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:timeout];
    [request setValue:@"identity" forHTTPHeaderField:@"Accept-Encoding"];
    [request setValue:[NSString stringWithFormat:@"TumanStore-iOS/%@", TSAppVersion()] forHTTPHeaderField:@"User-Agent"];
    return request;
}

- (void)sendProbeOnQueue {
    if (!self.session || !self.pendingURL) return;
    NSMutableURLRequest *request = [self baseRequestForURL:self.pendingURL timeout:20];
    [request setValue:@"bytes=0-0" forHTTPHeaderField:@"Range"];
    NSURLSessionDataTask *task = [self.session dataTaskWithRequest:request];
    TSChunkState *state = [[TSChunkState alloc] init];
    state.index = -2;
    state.generation = self.generation;
    state.task = task;
    self.taskStates[@(task.taskIdentifier)] = state;
    [task resume];
}

- (void)notify {
    dispatch_async(dispatch_get_main_queue(), ^{
        id<TSStoreDownloaderDelegate> delegate = self.delegate;
        if (delegate && [delegate respondsToSelector:@selector(downloadDidUpdate)]) {
            [delegate downloadDidUpdate];
        }
    });
}

- (void)publishProgressOnQueueForced:(BOOL)force {
    if (self.cancelled || !self.isDownloading) return;
    CFTimeInterval now = CACurrentMediaTime();
    long long got = self.downloadedBytes;
    if (self.speedLastAt > 0 && now > self.speedLastAt && got >= self.speedLastBytes) {
        double dt = now - self.speedLastAt;
        if (dt >= 0.25) {
            double inst = (double)(got - self.speedLastBytes) / dt;
            if (inst > 0 && isfinite(inst)) {
                self.speedBps = self.speedBps <= 0 ? inst : (self.speedBps * 0.72 + inst * 0.28);
            }
            self.speedLastAt = now;
            self.speedLastBytes = got;
        }
    } else {
        self.speedLastAt = now;
        self.speedLastBytes = got;
    }
    long long hint = self.totalBytes > 0 ? self.totalBytes : self.expectedTotal;
    if (hint > 0) {
        self.totalBytes = hint;
        double fraction = MIN(1.0, MAX(0.0, (double)got / (double)hint));
        self.progress = 0.97 * fraction;
    }
    self.stage = @"Скачивание Femboytt";
    if (!force && now - self.uiLastNotify < 0.12) return;
    self.uiLastNotify = now;
    [self notify];
}

- (void)failDownloadOnQueueWithReason:(NSString *)reason {
    if (self.cancelled) return;
    self.generation += 1;
    self.cancelled = YES;
    [self cancelAllTasksOnQueue];
    [self closeFDOnQueue];
    if (self.session) {
        [self.session invalidateAndCancel];
        self.session = nil;
    }
    self.isDownloading = NO;
    self.verifying = NO;
    self.speedBps = 0;
    BOOL resume = NO;
    long long total = 0;
    NSMutableSet *done = [NSMutableSet set];
    if (self.pendingURL && self.destinationURL && self.totalBytes >= 2LL * 1024LL * 1024LL) {
        resume = [self loadResumeMetaOnQueueForURL:self.pendingURL destination:self.destinationURL total:&total done:done];
    }
    if (resume && total > 0) {
        long long bytes = [self doneBytesForChunks:done total:total];
        self.canResume = bytes > 0;
        if (self.canResume) {
            self.totalBytes = total;
            self.downloadedBytes = bytes;
            self.progress = 0.97 * ((double)bytes / (double)total);
            self.stage = @"Загрузка прервана";
            self.message = @"Сеть прервалась. Нажмите «Продолжить загрузку».";
        }
    }
    if (!self.canResume) {
        [self deletePartFilesOnQueue];
        self.canResume = NO;
        self.totalBytes = 0;
        self.downloadedBytes = 0;
        self.progress = 0;
        self.stage = @"Ошибка загрузки";
        self.message = @"";
    }
    NSString *text = reason.length > 0 ? reason : @"ошибка загрузки";
    self.errorText = text;
    self.cancelled = NO;
    dispatch_async(dispatch_get_main_queue(), ^{
        [TSStoreModel shared].lastError = text;
    });
    [self notify];
}

- (void)cancel {
    [self.queue addOperationWithBlock:^{
        if (self.verifying) return;
        if (!self.isDownloading) return;
        self.generation += 1;
        self.cancelled = YES;
        [self cancelAllTasksOnQueue];
        [self closeFDOnQueue];
        if (self.session) {
            [self.session invalidateAndCancel];
            self.session = nil;
        }
        self.isDownloading = NO;
        self.verifying = NO;
        self.speedBps = 0;
        BOOL resume = NO;
        long long total = 0;
        NSMutableSet *done = [NSMutableSet set];
        if (self.pendingURL && self.destinationURL && self.totalBytes >= 2LL * 1024LL * 1024LL) {
            resume = [self loadResumeMetaOnQueueForURL:self.pendingURL destination:self.destinationURL total:&total done:done];
        }
        long long bytes = resume ? [self doneBytesForChunks:done total:total] : 0;
        if (resume && bytes > 0) {
            self.canResume = YES;
            self.totalBytes = total;
            self.downloadedBytes = bytes;
            self.progress = 0.97 * ((double)bytes / (double)total);
            self.stage = @"Загрузка приостановлена";
            self.message = @"Нажмите «Продолжить загрузку», чтобы докачать файл.";
            self.errorText = @"";
        } else {
            [self deletePartFilesOnQueue];
            self.canResume = NO;
            self.totalBytes = 0;
            self.downloadedBytes = 0;
            self.progress = 0;
            self.stage = @"Загрузка остановлена";
            self.message = @"";
            self.errorText = @"";
        }
        self.cancelled = NO;
        [self notify];
    }];
}

- (void)beginDownloadOnQueueWithTotal:(long long)total {
    if (self.cancelled) return;
    if (total <= 0) total = self.expectedTotal;
    if (total <= 0) {
        [self failDownloadOnQueueWithReason:@"сервер не сообщил размер файла"];
        return;
    }
    self.totalBytes = total;
    self.doneChunks = [NSMutableSet set];
    self.pendingIndices = [NSMutableArray array];
    self.taskStates = [NSMutableDictionary dictionary];
    self.activeStates = [NSMutableSet set];
    self.singleMode = NO;
    self.progress = 0;
    self.downloadedBytes = 0;
    self.speedBps = 0;
    self.speedLastAt = 0;
    self.speedLastBytes = 0;

    if (self.rangeSupported && total >= 2LL * 1024LL * 1024LL) {
        NSMutableSet *done = [NSMutableSet set];
        long long metaTotal = 0;
        BOOL resume = [self loadResumeMetaOnQueueForURL:self.pendingURL destination:self.destinationURL total:&metaTotal done:done];
        if (resume && metaTotal != total) resume = NO;
        if (resume) {
            self.doneChunks = done;
        } else {
            [self deletePartFilesOnQueue];
            self.doneChunks = [NSMutableSet set];
        }
        self.fd = open(self.partPath.fileSystemRepresentation, O_RDWR | O_CREAT, 0644);
        if (self.fd < 0) {
            [self failDownloadOnQueueWithReason:@"не удалось создать файл загрузки"];
            return;
        }
        if (!resume) {
            if (ftruncate(self.fd, (off_t)total) != 0) {
                [self failDownloadOnQueueWithReason:@"не удалось выделить место под IPA"];
                return;
            }
        }
        self.totalChunks = (NSInteger)((total + TSDownloadChunkSize - 1) / TSDownloadChunkSize);
        for (NSInteger i = 0; i < self.totalChunks; i++) {
            if (![self.doneChunks containsObject:@(i)]) [self.pendingIndices addObject:@(i)];
        }
        if (!resume) [self writeMetaOnQueue];
        long long already = [self doneBytesForChunks:self.doneChunks total:total];
        self.downloadedBytes = already;
        self.totalBytes = total;
        self.progress = 0.97 * ((double)already / (double)total);
        self.speedLastAt = CACurrentMediaTime();
        self.speedLastBytes = already;
        self.stage = @"Скачивание Femboytt";
        self.message = @"";
        self.canResume = NO;
        if (already >= total) {
            [self finishDownloadStageOnQueue];
            return;
        }
        [self pumpChunkTasksOnQueue];
        [self notify];
    } else {
        [self deletePartFilesOnQueue];
        self.singleMode = YES;
        self.totalChunks = 0;
        self.fd = open(self.partPath.fileSystemRepresentation, O_RDWR | O_CREAT | O_TRUNC, 0644);
        if (self.fd < 0) {
            [self failDownloadOnQueueWithReason:@"не удалось создать файл загрузки"];
            return;
        }
        if (ftruncate(self.fd, (off_t)total) != 0) {
            [self failDownloadOnQueueWithReason:@"не удалось выделить место под IPA"];
            return;
        }
        self.downloadedBytes = 0;
        self.progress = 0;
        self.speedLastAt = CACurrentMediaTime();
        self.speedLastBytes = 0;
        self.stage = @"Скачивание Femboytt";
        self.message = @"";
        TSChunkState *state = [[TSChunkState alloc] init];
        state.index = -1;
        state.start = 0;
        state.end = total - 1;
        state.written = 0;
        state.attempts = 0;
        state.generation = self.generation;
        [self.activeStates addObject:state];
        [self startStateOnQueue:state];
        [self notify];
    }
}

- (void)pumpChunkTasksOnQueue {
    if (self.cancelled || self.singleMode) return;
    while ((NSInteger)self.activeStates.count < TSDownloadParallelLimit && self.pendingIndices.count > 0) {
        NSNumber *num = self.pendingIndices.firstObject;
        [self.pendingIndices removeObjectAtIndex:0];
        NSInteger index = num.integerValue;
        if ([self.doneChunks containsObject:@(index)]) continue;
        TSChunkState *state = [[TSChunkState alloc] init];
        state.index = index;
        state.start = (long long)index * TSDownloadChunkSize;
        state.end = MIN(self.totalBytes - 1, state.start + TSDownloadChunkSize - 1);
        state.written = 0;
        state.attempts = 0;
        state.generation = self.generation;
        [self.activeStates addObject:state];
        [self startStateOnQueue:state];
    }
}

- (void)startStateOnQueue:(TSChunkState *)state {
    if (self.cancelled || !self.session || state.generation != self.generation) return;
    if (self.fd < 0) return;
    state.fatal = NO;
    state.retryable = NO;
    state.responseError = nil;

    NSMutableURLRequest *request = [self baseRequestForURL:self.pendingURL timeout:30];
    long long from = state.start + state.written;
    if (state.index >= 0) {
        if (from > state.end) {
            [self markStateCompleteOnQueue:state];
            return;
        }
        [request setValue:[NSString stringWithFormat:@"bytes=%lld-%lld", from, state.end] forHTTPHeaderField:@"Range"];
    } else {
        // Single stream fallback (small file or no Range support): retry fresh from byte 0.
        if (state.written > 0) {
            state.written = 0;
            self.downloadedBytes = 0;
            state.start = 0;
            if (self.fd >= 0) ftruncate(self.fd, 0);
            if (self.fd >= 0) ftruncate(self.fd, (off_t)(state.end + 1));
        }
    }
    NSURLSessionDataTask *task = [self.session dataTaskWithRequest:request];
    state.task = task;
    self.taskStates[@(task.taskIdentifier)] = state;
    [task resume];
}

- (void)markStateCompleteOnQueue:(TSChunkState *)state {
    if (self.cancelled || state.generation != self.generation) return;
    [self.taskStates removeObjectForKey:@(state.task.taskIdentifier)];
    state.task = nil;
    [self.activeStates removeObject:state];
    if (state.index >= 0) {
        [self.doneChunks addObject:@(state.index)];
        [self writeMetaOnQueue];
        if ((NSInteger)self.doneChunks.count >= self.totalChunks) {
            [self finishDownloadStageOnQueue];
            return;
        }
        [self pumpChunkTasksOnQueue];
        [self notify];
    } else {
        [self finishDownloadStageOnQueue];
    }
}

- (void)finishDownloadStageOnQueue {
    [self closeFDOnQueue];
    if (self.session) {
        [self.session finishTasksAndInvalidate];
        self.session = nil;
    }
    self.isDownloading = NO;
    self.verifying = YES;
    self.canResume = NO;
    self.progress = 0.98f;
    self.speedBps = 0;
    self.stage = @"Проверка IPA";
    self.message = [NSString stringWithFormat:@"Скачано %@ · проверка SHA256 и подготовка IPA…", TSFormatMB(self.totalBytes)];
    [self notify];

    NSInteger generation = self.generation;
    NSString *part = self.partPath;
    NSString *meta = self.metaPath;
    NSURL *destination = self.destinationURL;
    NSString *expected = self.expectedSha;
    NSString *version = self.pendingVersion;
    long long total = self.totalBytes;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *actual = [TSStoreDownloader sha256File:[NSURL fileURLWithPath:part]];
        BOOL ok = actual.length > 0;
        NSString *errorText = nil;
        if (expected.length > 0 && ![actual.lowercaseString isEqualToString:expected.lowercaseString]) {
            ok = NO;
            errorText = @"SHA256 не совпал: файл повреждён";
        }
        NSFileManager *fm = [NSFileManager defaultManager];
        if (ok && destination && [fm fileExistsAtPath:part]) {
            NSDictionary *attrs = [fm attributesOfItemAtPath:part error:nil];
            if (total > 0 && [attrs[NSFileSize] longLongValue] != total) {
                ok = NO;
                errorText = @"размер IPA не совпал";
            }
        } else if (ok) {
            ok = NO;
            errorText = @"файл загрузки не найден";
        }
        if (!ok) {
            if (errorText.length == 0) errorText = @"не удалось проверить IPA";
            [self.queue addOperationWithBlock:^{
                if (self.generation != generation) return;
                [fm removeItemAtPath:part error:nil];
                [fm removeItemAtPath:meta error:nil];
                self.verifying = NO;
                self.isDownloading = NO;
                self.progress = 0;
                self.totalBytes = 0;
                self.downloadedBytes = 0;
                self.stage = @"Ошибка проверки";
                self.message = @"";
                self.errorText = errorText;
                [TSStoreModel shared].lastError = errorText;
                [self notify];
            }];
            return;
        }
        [self.queue addOperationWithBlock:^{
            if (self.generation != generation) return;
            NSFileManager *manager = [NSFileManager defaultManager];
            NSError *moveError = nil;
            [manager createDirectoryAtURL:destination.URLByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
            if ([manager fileExistsAtPath:destination.path]) [manager removeItemAtURL:destination error:nil];
            BOOL moved = [manager moveItemAtURL:[NSURL fileURLWithPath:part] toURL:destination error:&moveError];
            if (!moved) {
                [manager removeItemAtPath:part error:nil];
                [manager removeItemAtPath:meta error:nil];
                NSString *reason = moveError.localizedDescription ?: @"не удалось сохранить IPA";
                self.verifying = NO;
                self.isDownloading = NO;
                self.progress = 0;
                self.totalBytes = 0;
                self.downloadedBytes = 0;
                self.stage = @"Ошибка сохранения";
                self.message = @"";
                self.errorText = reason;
                [TSStoreModel shared].lastError = reason;
                [self notify];
                return;
            }
            [manager removeItemAtPath:meta error:nil];
            self.verifying = NO;
            self.isDownloading = NO;
            self.canResume = NO;
            self.progress = 1;
            self.downloadedBytes = total;
            self.totalBytes = total;
            self.speedBps = 0;
            self.stage = @"Готово";
            self.message = [NSString stringWithFormat:@"IPA проверен · сохранён: %@", destination.lastPathComponent];
            self.errorText = @"";
            self.completedURL = destination;
            dispatch_async(dispatch_get_main_queue(), ^{
                [[TSStoreModel shared] markDownloadedVersion:version url:destination];
                [self notify];
            });
        }];
    });
}

- (void)handleTaskFailureOnQueue:(TSChunkState *)state reason:(NSString *)reason {
    if (self.cancelled || state.generation != self.generation) return;
    if (![self.activeStates containsObject:state]) return;
    NSInteger maxTries = state.index >= 0 ? 12 : 5;
    if (state.fatal || state.attempts >= maxTries) {
        [self failDownloadOnQueueWithReason:reason ?: @"ошибка загрузки"];
        return;
    }
    state.attempts += 1;
    NSTimeInterval delay = MIN(4.0, 0.4 * (double)state.attempts);
    if ([reason containsString:@"HTTP 429"]) delay = MAX(delay, 1.5);
    NSInteger generation = self.generation;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        [self.queue addOperationWithBlock:^{
            if (self.cancelled || generation != self.generation) return;
            if (![self.activeStates containsObject:state]) return;
            [self startStateOnQueue:state];
        }];
    });
}

#pragma mark - NSURLSessionDataDelegate

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
    willPerformHTTPRedirection:(NSHTTPURLResponse *)response
                    newRequest:(NSURLRequest *)request
             completionHandler:(void (^)(NSURLRequest * _Nullable))completionHandler {
    NSMutableURLRequest *next = [request mutableCopy];
    NSString *range = [task.originalRequest valueForHTTPHeaderField:@"Range"];
    if (range.length > 0) [next setValue:range forHTTPHeaderField:@"Range"];
    [next setValue:@"identity" forHTTPHeaderField:@"Accept-Encoding"];
    [next setValue:[NSString stringWithFormat:@"TumanStore-iOS/%@", TSAppVersion()] forHTTPHeaderField:@"User-Agent"];
    completionHandler(next);
}

- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)dataTask
    didReceiveResponse:(NSURLResponse *)response
     completionHandler:(void (^)(NSURLSessionResponseDisposition disposition))completionHandler {
    TSChunkState *state = self.taskStates[@(dataTask.taskIdentifier)];
    if (!state || self.cancelled || state.generation != self.generation) {
        completionHandler(NSURLSessionResponseCancel);
        return;
    }
    NSInteger status = [response isKindOfClass:[NSHTTPURLResponse class]] ? ((NSHTTPURLResponse *)response).statusCode : 0;
    NSString *contentRange = nil;
    if ([response isKindOfClass:[NSHTTPURLResponse class]]) {
        contentRange = ((NSHTTPURLResponse *)response).allHeaderFields[@"Content-Range"];
    }

    if (state.index == -2) {
        long long total = -1;
        NSString *error = nil;
        if (status == 206 && contentRange) {
            NSRange slash = [contentRange rangeOfString:@"/" options:NSBackwardsSearch];
            if (slash.location != NSNotFound) {
                NSString *tail = [[contentRange substringFromIndex:slash.location + 1] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
                if (![tail isEqualToString:@"*"]) total = [tail longLongValue];
            }
            if (total <= 0) error = @"сервер не сообщил размер файла";
        } else if (status == 200) {
            total = response.expectedContentLength;
            if (total <= 0) total = self.expectedTotal;
        } else if (status == 403 || status == 408 || status == 429 || status >= 500) {
            error = [NSString stringWithFormat:@"HTTP %ld", (long)status];
        } else {
            error = [NSString stringWithFormat:@"HTTP %ld", (long)status];
        }
        self.rangeSupported = (status == 206 && total > 0);
        [self.taskStates removeObjectForKey:@(dataTask.taskIdentifier)];
        state.task = nil;
        completionHandler(NSURLSessionResponseCancel);
        if (error && self.probeAttempts < 3 && (status == 403 || status == 408 || status == 429 || status >= 500)) {
            self.probeAttempts += 1;
            NSTimeInterval delay = 0.5 * self.probeAttempts;
            NSInteger generation = self.generation;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
                [self.queue addOperationWithBlock:^{
                    if (self.cancelled || generation != self.generation) return;
                    [self sendProbeOnQueue];
                }];
            });
            return;
        }
        if (error) {
            [self failDownloadOnQueueWithReason:[NSString stringWithFormat:@"не удалось подключиться: %@", error]];
        } else if (total <= 0) {
            [self failDownloadOnQueueWithReason:@"сервер не сообщил размер файла"];
        } else {
            [self beginDownloadOnQueueWithTotal:total];
        }
        return;
    }

    BOOL isSingle = state.index == -1;
    BOOL statusOk = isSingle ? (status == 200 || status == 206) : (status == 206);
    if (!statusOk) {
        NSString *error = [NSString stringWithFormat:@"HTTP %ld", (long)status];
        if (status == 403 || status == 408 || status == 429 || status >= 500) {
            state.retryable = YES;
        } else {
            state.fatal = YES;
            if (status == 200 && !isSingle) error = @"сервер не поддерживает загрузку по частям";
        }
        state.responseError = error;
        completionHandler(NSURLSessionResponseCancel);
        return;
    }
    if (!isSingle && contentRange.length > 0) {
        NSRange space = [contentRange rangeOfString:@" "];
        NSRange dash = [contentRange rangeOfString:@"-"];
        if (space.location != NSNotFound && dash.location != NSNotFound && dash.location > space.location) {
            NSString *startText = [[contentRange substringWithRange:NSMakeRange(space.location + 1, dash.location - space.location - 1)] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            long long headerStart = [startText longLongValue];
            long long expectedFrom = state.start + state.written;
            if (headerStart != expectedFrom) {
                state.retryable = YES;
                state.responseError = @"сервер вернул не тот диапазон";
                completionHandler(NSURLSessionResponseCancel);
                return;
            }
        }
    }
    completionHandler(NSURLSessionResponseAllow);
}

- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)dataTask didReceiveData:(NSData *)data {
    TSChunkState *state = self.taskStates[@(dataTask.taskIdentifier)];
    if (!state || self.cancelled || state.generation != self.generation) return;
    if (state.index == -2) return;
    if (self.fd < 0 || data.length == 0) return;
    off_t offset = (off_t)(state.start + state.written);
    const uint8_t *bytes = (const uint8_t *)data.bytes;
    size_t remaining = data.length;
    size_t done = 0;
    while (remaining > 0) {
        ssize_t n = pwrite(self.fd, bytes + done, remaining, offset + (off_t)done);
        if (n <= 0) {
            state.retryable = YES;
            state.responseError = @"ошибка записи файла";
            [dataTask cancel];
            return;
        }
        done += (size_t)n;
        remaining -= (size_t)n;
    }
    state.written += (long long)data.length;
    self.downloadedBytes += (long long)data.length;
    [self publishProgressOnQueueForced:NO];
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(nullable NSError *)error {
    TSChunkState *state = self.taskStates[@(task.taskIdentifier)];
    if (!state) return;
    [self.taskStates removeObjectForKey:@(task.taskIdentifier)];
    state.task = nil;
    if (self.cancelled || state.generation != self.generation) return;

    if (state.index == -2) {
        if (!self.activeStates.count) {
            [self failDownloadOnQueueWithReason:[NSString stringWithFormat:@"не удалось подключиться: %@", error.localizedDescription ?: @"сеть недоступна"]];
        }
        return;
    }

    if (state.fatal || state.retryable) {
        NSString *reason = state.responseError.length > 0 ? state.responseError : (error.localizedDescription ?: @"ошибка загрузки");
        [self handleTaskFailureOnQueue:state reason:reason];
        return;
    }
    long long expected = state.end - state.start + 1;
    if (error) {
        if (error.code == NSURLErrorCancelled) {
            [self handleTaskFailureOnQueue:state reason:@"загрузка прервана"];
        } else {
            [self handleTaskFailureOnQueue:state reason:(error.localizedDescription ?: @"ошибка сети")];
        }
        return;
    }
    if (state.written < expected) {
        [self handleTaskFailureOnQueue:state reason:@"кусок скачан не полностью"];
        return;
    }
    [self markStateCompleteOnQueue:state];
}

+ (NSString *)sha256File:(NSURL *)url {
    NSFileHandle *handle = [NSFileHandle fileHandleForReadingFromURL:url error:nil];
    if (!handle) return @"";
    CC_SHA256_CTX ctx;
    CC_SHA256_Init(&ctx);
    while (true) {
        @autoreleasepool {
            NSData *chunk = [handle readDataOfLength:1024 * 1024];
            if (chunk.length == 0) break;
            CC_SHA256_Update(&ctx, chunk.bytes, (CC_LONG)chunk.length);
        }
    }
    [handle closeFile];
    unsigned char digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256_Final(digest, &ctx);
    NSMutableString *hex = [NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH * 2];
    for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) [hex appendFormat:@"%02x", digest[i]];
    return hex;
}
@end
