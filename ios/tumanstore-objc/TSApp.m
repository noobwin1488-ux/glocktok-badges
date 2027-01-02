#import "TSApp.h"
#import <CommonCrypto/CommonDigest.h>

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

static NSString *TSAppVersion(void) { return @"0.1"; }
static NSString *TSDefaultManifestURL(void) { return @"https://raw.githubusercontent.com/noobwin1488-ux/glocktok-badges/main/ios.json"; }
static NSURL *TSFallbackURL(void) { return [NSURL URLWithString:@"https://github.com/noobwin1488-ux/glocktok-badges/releases/download/femboytt-ios-v0.1/Femboytt-0.1-iOS.ipa"]; }
static NSURL *TSFallbackStoreURL(void) { return [NSURL URLWithString:@"https://github.com/noobwin1488-ux/glocktok-badges/releases/download/tumanstore-ios-v0.1/TumanStore-0.1-iOS.ipa"]; }

@implementation TSManifest
+ (TSManifest *)fallbackManifest {
    TSManifest *m = [[TSManifest alloc] init];
    m.version = @"0.1";
    m.versionCode = 1;
    m.url = TSFallbackURL();
    m.title = @"Femboytt 0.1 iOS";
    m.notes = @"Femboytt 0.1 для iOS: настройки в стиле Femboytt, ползунок скорости, вкладка региона, скрытие элементов интерфейса и фирменная иконка.";
    m.channel = @"Beta";
    m.tiktokVersion = @"48.3.0";
    m.descriptionText = @"Femboytt — мод TikTok для iOS от @glock_tech1. Настройки в стиле Femboytt, ползунок скорости, скрытие элементов интерфейса и фирменная иконка. IPA устанавливается через TrollStore, ESign, Sideloadly или AltStore.";
    m.sha256 = @"";
    m.size = 0;
    TSChangelogEntry *e = [[TSChangelogEntry alloc] init];
    e.version = @"0.1";
    e.channel = @"Beta";
    e.notes = @"Первый релиз Femboytt для iOS: настройки, ползунок скорости, регион, скрытие элементов интерфейса и фирменная иконка.";
    m.changelog = @[e];
    m.storeVersion = TSAppVersion();
    m.storeURL = TSFallbackStoreURL();
    m.storeNotes = @"Первый релиз TumanStore для iOS.";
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
    m.tiktokVersion = [obj[@"tiktok_version"] isKindOfClass:[NSString class]] ? obj[@"tiktok_version"] : @"48.3.0";
    m.descriptionText = [obj[@"description"] isKindOfClass:[NSString class]] ? obj[@"description"] : fallback.descriptionText;
    m.sha256 = [obj[@"sha256"] isKindOfClass:[NSString class]] ? obj[@"sha256"] : @"";
    m.storeVersion = [store[@"version"] isKindOfClass:[NSString class]] ? store[@"version"] : TSAppVersion();
    m.storeNotes = [store[@"notes"] isKindOfClass:[NSString class]] ? store[@"notes"] : fallback.storeNotes;
    return m;
}

#pragma mark - Helpers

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

UIView *TSCard(UIStackView **outStack, CGFloat radius, UIColor *color, BOOL border, UIEdgeInsets padding) {
    UIView *container = [[UIView alloc] init];
    container.translatesAutoresizingMaskIntoConstraints = NO;
    container.backgroundColor = color;
    container.layer.cornerRadius = radius;
    container.layer.cornerCurve = kCACornerCurveContinuous;
    if (border) {
        container.layer.borderWidth = 1;
        container.layer.borderColor = [TSThemeOutlineVariant() colorWithAlphaComponent:0.75].CGColor;
    }
    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentFill;
    stack.spacing = 10;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:container.topAnchor constant:padding.top],
        [stack.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:padding.left],
        [stack.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-padding.right],
        [stack.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-padding.bottom]
    ]];
    if (outStack) *outStack = stack;
    return container;
}

UILabel *TSSection(NSString *title) {
    return TSLabel(title, 13, UIFontWeightSemibold, TSThemeVariant(), 1, NSTextAlignmentNatural);
}

UIButton *TSPillButton(NSString *title, BOOL primary, CGFloat height, dispatch_block_t action) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    [button setTitle:title forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [button setTitleColor:primary ? TSThemeOnPrimary() : TSThemeOnSecondaryContainer() forState:UIControlStateNormal];
    button.backgroundColor = primary ? TSThemePrimary() : TSThemeSecondaryContainer();
    button.layer.cornerRadius = height / 2.0;
    button.layer.cornerCurve = kCACornerCurveContinuous;
    [button.heightAnchor constraintEqualToConstant:height].active = YES;
    [button addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull act) {
        if (action) action();
    }] forControlEvents:UIControlEventTouchUpInside];
    return button;
}

UIButton *TSSymbolButton(NSString *symbol, NSString *fallback, dispatch_block_t action) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    UIImage *image = [UIImage systemImageNamed:symbol];
    if (image) {
        [button setImage:image forState:UIControlStateNormal];
        button.tintColor = TSThemeOnSurface();
    } else {
        [button setTitle:fallback forState:UIControlStateNormal];
        [button setTitleColor:TSThemeOnSurface() forState:UIControlStateNormal];
        button.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    }
    button.backgroundColor = TSThemeSurfaceHigh();
    button.layer.cornerRadius = 15;
    button.layer.cornerCurve = kCACornerCurveContinuous;
    button.layer.borderWidth = 1;
    button.layer.borderColor = [TSThemeOutlineVariant() colorWithAlphaComponent:0.75].CGColor;
    [button.widthAnchor constraintEqualToConstant:44].active = YES;
    [button.heightAnchor constraintEqualToConstant:44].active = YES;
    [button addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull act) {
        if (action) action();
    }] forControlEvents:UIControlEventTouchUpInside];
    return button;
}

UIView *TSChip(NSString *text, UIColor *bg, UIColor *fg) {
    UILabel *label = TSLabel(text, 11, UIFontWeightSemibold, fg, 1, NSTextAlignmentNatural);
    UIView *container = [[UIView alloc] init];
    container.translatesAutoresizingMaskIntoConstraints = NO;
    container.backgroundColor = bg;
    container.layer.cornerRadius = 13;
    container.layer.cornerCurve = kCACornerCurveContinuous;
    [container addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.topAnchor constraintEqualToAnchor:container.topAnchor constant:5],
        [label.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-5],
        [label.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:11],
        [label.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-11]
    ]];
    return container;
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

NSString *TSFormatBytes(long long bytes) {
    if (bytes <= 0) return @"0 Б";
    double value = (double)bytes;
    if (value >= 1024.0 * 1024.0 * 1024.0) return [NSString stringWithFormat:@"%.2f ГБ", value / (1024.0 * 1024.0 * 1024.0)];
    if (value >= 1024.0 * 1024.0) return [NSString stringWithFormat:@"%.1f МБ", value / (1024.0 * 1024.0)];
    if (value >= 1024.0) return [NSString stringWithFormat:@"%.0f КБ", value / 1024.0];
    return [NSString stringWithFormat:@"%lld Б", bytes];
}

NSString *TSFormatSpeed(double bps) {
    if (bps <= 0) return @"0 МБ/с";
    return [NSString stringWithFormat:@"%.2f МБ/с", bps / (1024.0 * 1024.0)];
}

NSString *TSFormatETA(double seconds) {
    if (seconds <= 0 || !isfinite(seconds)) return @"—";
    NSInteger total = (NSInteger)llround(seconds);
    return [NSString stringWithFormat:@"%ld:%02ld", (long)(total / 60), (long)(total % 60)];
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

@interface TSStoreDownloader () <NSURLSessionDownloadDelegate>
@property (nonatomic, assign, readwrite) BOOL isDownloading;
@property (nonatomic, assign, readwrite) double progress;
@property (nonatomic, assign, readwrite) long long totalBytes;
@property (nonatomic, assign, readwrite) long long downloadedBytes;
@property (nonatomic, assign, readwrite) double speedBps;
@property (nonatomic, strong, nullable, readwrite) NSURL *completedURL;
@property (nonatomic, strong, nullable) NSURLSession *session;
@property (nonatomic, strong, nullable) NSURLSessionDownloadTask *task;
@property (nonatomic, strong, nullable) NSURL *destinationURL;
@property (nonatomic, copy) NSString *pendingVersion;
@property (nonatomic, copy) NSString *expectedSha;
@property (nonatomic, strong) NSDate *lastSampleTime;
@property (nonatomic, assign) long long lastSampleBytes;
@property (nonatomic, copy) NSString *moveError;
@property (nonatomic, copy) NSString *shaError;
@property (nonatomic, strong, nullable) NSURL *pendingURL;
@property (nonatomic, assign) BOOL wasResumeAttempt;
@property (nonatomic, assign) BOOL didRetryFresh;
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
        _stage = @"";
        _message = @"";
        _errorText = @"";
        _pendingVersion = @"";
        _expectedSha = @"";
        _moveError = @"";
        _shaError = @"";
        _lastSampleTime = [NSDate date];
    }
    return self;
}

- (void)reset {
    NSURLSessionDownloadTask *oldTask = self.task;
    self.task = nil;
    [self.session invalidateAndCancel];
    self.session = nil;
    [oldTask cancel];
    self.isDownloading = NO;
    self.progress = 0;
    self.totalBytes = 0;
    self.downloadedBytes = 0;
    self.speedBps = 0;
    self.stage = @"";
    self.message = @"";
    self.errorText = @"";
    self.resumeData = nil;
    self.completedURL = nil;
    self.moveError = @"";
    self.shaError = @"";
    self.wasResumeAttempt = NO;
    self.didRetryFresh = NO;
}

- (void)startWithURL:(NSURL *)url destination:(NSURL *)destination
              sha256:(NSString *)sha256 version:(NSString *)version {
    if (self.isDownloading) return;
    self.destinationURL = destination;
    self.expectedSha = sha256 ?: @"";
    self.pendingVersion = version ?: @"";
    self.pendingURL = url;
    self.errorText = @"";
    self.moveError = @"";
    self.shaError = @"";
    self.completedURL = nil;
    if (self.resumeData == nil) {
        self.progress = 0;
        self.totalBytes = 0;
        self.downloadedBytes = 0;
        self.speedBps = 0;
    } else {
        self.speedBps = 0;
    }
    BOOL resuming = self.resumeData != nil;
    self.wasResumeAttempt = resuming;
    if (!resuming) self.didRetryFresh = NO;
    self.lastSampleTime = [NSDate date];
    self.lastSampleBytes = 0;
    self.stage = @"Скачивание Femboytt";
    self.message = @"";
    self.isDownloading = YES;
    NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
    config.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    config.timeoutIntervalForRequest = 30;
    config.timeoutIntervalForResource = 60 * 60;
    NSURLSession *newSession = [NSURLSession sessionWithConfiguration:config delegate:self delegateQueue:[NSOperationQueue mainQueue]];
    self.session = newSession;
    if (self.resumeData != nil) {
        NSData *data = self.resumeData;
        self.resumeData = nil;
        self.task = [newSession downloadTaskWithResumeData:data];
    } else {
        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
        request.cachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
        [request setValue:[NSString stringWithFormat:@"TumanStore-iOS/%@", TSAppVersion()] forHTTPHeaderField:@"User-Agent"];
        self.task = [newSession downloadTaskWithRequest:request];
    }
    [self notify];
    [self.task resume];
}

- (void)cancel {
    if (!self.isDownloading || !self.task) return;
    self.stage = @"Останавливаю…";
    self.message = @"";
    [self notify];
    __weak typeof(self) weakSelf = self;
    [self.task cancelByProducingResumeData:^(NSData * _Nullable data) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(self) self = weakSelf;
            if (!self || self.completedURL != nil) return;
            self.resumeData = data;
            self.isDownloading = NO;
            self.stage = @"Загрузка приостановлена";
            self.message = @"Нажмите «Продолжить загрузку», чтобы докачать файл.";
            [self.session finishTasksAndInvalidate];
            self.session = nil;
            self.task = nil;
            [self notify];
        });
    }];
}

- (void)notify {
    if ([NSThread isMainThread]) {
        [self.delegate downloadDidUpdate];
    } else {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf.delegate downloadDidUpdate]; });
    }
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)downloadTask
    didWriteData:(int64_t)bytesWritten totalBytesWritten:(int64_t)totalBytesWritten
    totalBytesExpectedToWrite:(int64_t)totalBytesExpectedToWrite {
    self.downloadedBytes = totalBytesWritten;
    if (totalBytesExpectedToWrite > 0) {
        self.totalBytes = totalBytesExpectedToWrite;
        self.progress = MIN(1.0, MAX(0.0, (double)totalBytesWritten / (double)totalBytesExpectedToWrite));
    } else if (self.totalBytes > 0) {
        self.progress = MIN(1.0, (double)totalBytesWritten / (double)self.totalBytes);
    }
    NSDate *now = [NSDate date];
    NSTimeInterval dt = [now timeIntervalSinceDate:self.lastSampleTime];
    if (dt >= 0.25) {
        double delta = (double)(totalBytesWritten - self.lastSampleBytes);
        if (delta >= 0 && dt > 0) {
            double instant = delta / dt;
            self.speedBps = self.speedBps <= 0 ? instant : self.speedBps * 0.55 + instant * 0.45;
        }
        self.lastSampleTime = now;
        self.lastSampleBytes = totalBytesWritten;
        [self notify];
    }
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)downloadTask
    didFinishDownloadingToURL:(NSURL *)location {
    NSURL *destination = self.destinationURL;
    if (!destination) {
        self.moveError = @"Не задан путь сохранения";
        return;
    }
    NSFileManager *fm = [NSFileManager defaultManager];
    NSError *error = nil;
    [fm createDirectoryAtURL:destination.URLByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
    if ([fm fileExistsAtPath:destination.path]) [fm removeItemAtURL:destination error:nil];
    if (![fm moveItemAtURL:location toURL:destination error:&error]) {
        error = nil;
        if (![fm copyItemAtURL:location toURL:destination error:&error]) {
            self.moveError = [NSString stringWithFormat:@"Не удалось сохранить IPA: %@", error.localizedDescription ?: @"неизвестная ошибка"];
            return;
        }
    }
    if (self.expectedSha.length > 0) {
        NSString *actual = [TSStoreDownloader sha256File:destination];
        if ([actual.lowercaseString isEqualToString:self.expectedSha.lowercaseString] == NO) {
            [fm removeItemAtURL:destination error:nil];
            self.shaError = @"SHA256 не совпал: файл повреждён";
            return;
        }
    }
    self.completedURL = destination;
    [[TSStoreModel shared] markDownloadedVersion:self.pendingVersion url:destination];
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    if (self.task != task) return;
    [session finishTasksAndInvalidate];
    self.session = nil;
    self.task = nil;
    self.isDownloading = NO;
    if (error) {
        if (error.code == NSURLErrorCancelled) {
            [self notify];
            return;
        }
        if (self.wasResumeAttempt && !self.didRetryFresh && self.pendingURL && self.destinationURL) {
            self.didRetryFresh = YES;
            self.wasResumeAttempt = NO;
            self.resumeData = nil;
            self.speedBps = 0;
            [self startWithURL:self.pendingURL destination:self.destinationURL sha256:self.expectedSha version:self.pendingVersion];
            return;
        }
        NSData *data = error.userInfo[NSURLSessionDownloadTaskResumeData];
        if (data) {
            self.resumeData = data;
            self.stage = @"Загрузка прервана";
            self.message = @"Связь прервалась. Нажмите «Продолжить загрузку».";
        } else {
            self.stage = @"Ошибка загрузки";
            self.message = @"";
        }
        self.errorText = error.localizedDescription;
        [TSStoreModel shared].lastError = error.localizedDescription;
        [self notify];
        return;
    }
    if (self.moveError.length > 0) {
        self.errorText = self.moveError;
        self.stage = @"Ошибка сохранения";
        [TSStoreModel shared].lastError = self.moveError;
        [self notify];
        return;
    }
    if (self.shaError.length > 0) {
        self.errorText = self.shaError;
        self.stage = @"Ошибка проверки";
        [TSStoreModel shared].lastError = self.shaError;
        [self notify];
        return;
    }
    if (self.completedURL != nil) {
        self.progress = 1;
        if (self.totalBytes > 0) self.downloadedBytes = self.totalBytes;
        self.stage = @"Готово";
        self.message = [NSString stringWithFormat:@"IPA сохранён: %@", [TSStoreModel shared].downloadedName];
        self.speedBps = 0;
        [self notify];
    }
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
