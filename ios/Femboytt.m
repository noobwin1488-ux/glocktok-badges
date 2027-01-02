// Femboytt for iOS — pure Objective-C runtime hooks, no Theos/Substrate.
// Build: clang -target arm64-apple-ios15.0 -fobjc-arc -dynamiclib Femboytt.m \
//   -framework Foundation -framework UIKit -framework Photos \
//   -framework CoreTelephony -framework AVFoundation -framework QuartzCore \
//   -o Femboytt.dylib

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <Photos/Photos.h>
#import <AVFoundation/AVFoundation.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreTelephony/CTCarrier.h>
#import <objc/runtime.h>
#import <math.h>

#pragma mark - Version and settings

static NSString *const kFBVersion = @"0.2";
static NSString *const kFBTikTokVersion = @"48.3.0";

static NSString *const kFBNoAds      = @"femboytt.noads";
static NSString *const kFBDownload   = @"femboytt.download";
static NSString *const kFBAutoplay   = @"femboytt.autoplay";
static NSString *const kFBProgress   = @"femboytt.progress";
static NSString *const kFBHideUI     = @"femboytt.hideui";
static NSString *const kFBRegion     = @"femboytt.region";
static NSString *const kFBMcc        = @"femboytt.region.mcc";
static NSString *const kFBMnc        = @"femboytt.region.mnc";
static NSString *const kFBIso        = @"femboytt.region.iso";
static NSString *const kFBSpeedOn    = @"femboytt.speed.on";
static NSString *const kFBSpeed      = @"femboytt.speed";
static NSString *const kFBFabX       = @"femboytt.fab.x";
static NSString *const kFBFabY       = @"femboytt.fab.y";
static NSString *const kFBPerf       = @"femboytt.performance";
static NSString *const kFBGhost      = @"femboytt.ghost";
static NSString *const kFBAmoled     = @"femboytt.amoled";
static NSString *const kFBIcon       = @"femboytt.icon";

static BOOL FBReadBool(NSString *key, BOOL fallback) {
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    return value ? [value boolValue] : fallback;
}
static void FBWriteBool(NSString *key, BOOL value) {
    [[NSUserDefaults standardUserDefaults] setBool:value forKey:key];
    [[NSUserDefaults standardUserDefaults] synchronize];
}
static NSString *FBReadString(NSString *key, NSString *fallback) {
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    return [value isKindOfClass:[NSString class]] ? value : fallback;
}
static void FBWriteString(NSString *key, NSString *value) {
    [[NSUserDefaults standardUserDefaults] setObject:(value ?: @"") forKey:key];
    [[NSUserDefaults standardUserDefaults] synchronize];
}
static float FBReadFloat(NSString *key, float fallback) {
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    return value ? [value floatValue] : fallback;
}
static void FBWriteFloat(NSString *key, float value) {
    [[NSUserDefaults standardUserDefaults] setFloat:value forKey:key];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

static inline BOOL FBNoAds(void)      { return FBReadBool(kFBNoAds, YES); }
static inline BOOL FBDownloadOn(void) { return FBReadBool(kFBDownload, YES); }
static inline BOOL FBAutoplayOn(void) { return FBReadBool(kFBAutoplay, NO); }
static inline BOOL FBProgressOn(void) { return FBReadBool(kFBProgress, YES); }
static inline BOOL FBHideUIOn(void)   { return FBReadBool(kFBHideUI, YES); }
static inline BOOL FBRegionOn(void)   { return FBReadBool(kFBRegion, NO); }
static inline BOOL FBSpeedOn(void)    { return FBReadBool(kFBSpeedOn, NO); }
static inline BOOL FBPerfOn(void)     { return FBReadBool(kFBPerf, YES); }
static inline BOOL FBBoolGhost(void)  { return FBReadBool(kFBGhost, NO); }
static inline float FBSpeedValue(void) {
    float speed = FBReadFloat(kFBSpeed, 1.0f);
    if (speed < 0.25f) speed = 0.25f;
    if (speed > 5.0f) speed = 5.0f;
    return speed;
}
static void FBResetSettings(void) {
    NSDictionary *all = [[NSUserDefaults standardUserDefaults] dictionaryRepresentation];
    for (NSString *key in all.allKeys) {
        if ([key hasPrefix:@"femboytt."]) {
            [[NSUserDefaults standardUserDefaults] removeObjectForKey:key];
        }
    }
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:kFBPerf];
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:kFBNoAds];
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:kFBDownload];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

#pragma mark - Colours

static UIColor *FBHex(uint32_t hex) {
    return [UIColor colorWithRed:((hex >> 16) & 0xFF) / 255.0
                           green:((hex >> 8) & 0xFF) / 255.0
                            blue:(hex & 0xFF) / 255.0 alpha:1.0];
}
static UIColor *FBBgColor(void) {
    return FBReadBool(kFBAmoled, NO) ? UIColor.blackColor : FBHex(0x0B0812);
}
static UIColor *FBCardColor(void) {
    return FBReadBool(kFBAmoled, NO) ? FBHex(0x0E0B14) : FBHex(0x17131F);
}
static UIColor *FBCardColor2(void) {
    return FBReadBool(kFBAmoled, NO) ? FBHex(0x15111D) : FBHex(0x201A2C);
}
static UIColor *FBPurple(void)   { return FBHex(0xB26BFF); }
static UIColor *FBPink(void)     { return FBHex(0xFF6BD6); }
static UIColor *FBTextColor(void) { return FBHex(0xF7F1FF); }
static UIColor *FBSubColor(void)  { return FBHex(0xA79CB8); }

#pragma mark - Runtime hooking helpers

typedef struct {
    BOOL done;
    IMP original;
} FBHookSlot;

static BOOL FBHook(Class cls, SEL sel, IMP replacement, FBHookSlot *slot) {
    if (!cls || !sel || !replacement) return NO;
    if (slot && slot->done) return YES;
    Method method = class_getInstanceMethod(cls, sel);
    if (!method) return NO;
    IMP original = method_getImplementation(method);
    Class supercls = class_getSuperclass(cls);
    Method superMethod = supercls ? class_getInstanceMethod(supercls, sel) : NULL;
    if (superMethod == method) {
        if (!class_addMethod(cls, sel, replacement, method_getTypeEncoding(method))) return NO;
    } else {
        method_setImplementation(method, replacement);
    }
    if (slot) {
        slot->original = original;
        slot->done = YES;
    }
    return YES;
}

static id FBValue(id object, NSString *key) {
    if (!object) return nil;
    @try { return [object valueForKey:key]; }
    @catch (__unused NSException *exception) { return nil; }
}
static void FBSetValue(id object, NSString *key, id value) {
    if (!object) return;
    @try { [object setValue:value forKey:key]; }
    @catch (__unused NSException *exception) { }
}
static BOOL FBResponds(id object, NSString *selectorName) {
    return object && [object respondsToSelector:NSSelectorFromString(selectorName)];
}
static void FBVoidCall(id object, NSString *selectorName) {
    if (!FBResponds(object, selectorName)) return;
    SEL sel = NSSelectorFromString(selectorName);
    IMP imp = [object methodForSelector:sel];
    if (imp) ((void (*)(id, SEL))imp)(object, sel);
}

#pragma mark - Shared UI state

static const NSInteger kFBFabTag = 0xFB00;
static const NSInteger kFBDownloadTag = 0xFB01;
static const NSInteger kFBHideTag = 0xFB02;

static __weak UIViewController *FBFeedContainerVC = nil;
static __weak UIButton *FBFabButton = nil;
static BOOL FBUIHidden = NO;

static UIViewController *FBTopViewController(void) {
    UIWindow *window = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        for (UIWindow *candidate in windowScene.windows) {
            if (candidate.isKeyWindow) { window = candidate; break; }
        }
        if (!window) window = windowScene.windows.firstObject;
        if (window) break;
    }
    if (!window) window = UIApplication.sharedApplication.windows.firstObject;
    UIViewController *vc = window.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    while (vc) {
        if ([vc isKindOfClass:[UINavigationController class]]) {
            vc = ((UINavigationController *)vc).visibleViewController;
        } else if ([vc isKindOfClass:[UITabBarController class]]) {
            vc = ((UITabBarController *)vc).selectedViewController;
        } else {
            break;
        }
    }
    return vc;
}
static UIWindow *FBKeyWindow(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        for (UIWindow *candidate in windowScene.windows) {
            if (candidate.isKeyWindow) return candidate;
        }
        if (windowScene.windows.firstObject) return windowScene.windows.firstObject;
    }
    return UIApplication.sharedApplication.windows.firstObject;
}
static void FBAlert(NSString *title, NSString *message) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *top = FBTopViewController();
        if (!top) return;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                       message:message
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [top presentViewController:alert animated:YES completion:nil];
    });
}
static UIImage *FBIconImage(void) {
    NSString *path = [[NSBundle mainBundle] pathForResource:@"FemboyttIconBig" ofType:@"png"];
    if (path) {
        UIImage *image = [UIImage imageWithContentsOfFile:path];
        if (image) return [image imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
    }
    return [UIImage systemImageNamed:@"pawprint.fill"];
}
static UIButton *FBOverlayButton(NSString *symbol, NSInteger tag) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.tag = tag;
    button.frame = CGRectMake(0, 0, 40, 40);
    button.tintColor = UIColor.whiteColor;
    button.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.38];
    button.layer.cornerRadius = 20;
    button.clipsToBounds = YES;
    button.translatesAutoresizingMaskIntoConstraints = NO;
    [button setImage:[UIImage systemImageNamed:symbol] forState:UIControlStateNormal];
    return button;
}

#pragma mark - Feature actions

static void FBSetUIHidden(BOOL hidden) {
    FBUIHidden = hidden;
    UIViewController *vc = FBFeedContainerVC;
    if (vc) {
        SEL sel = NSSelectorFromString(@"setAccessoriesHidden:");
        if ([vc respondsToSelector:sel]) {
            IMP imp = [vc methodForSelector:sel];
            if (imp) ((void (*)(id, SEL, BOOL))imp)(vc, sel, hidden);
        }
        id tab = FBValue(vc, @"tabControl");
        if ([tab isKindOfClass:[UIView class]]) [(UIView *)tab setHidden:hidden];
        id special = FBValue(vc, @"specialEventEntranceView");
        if ([special isKindOfClass:[UIView class]]) [(UIView *)special setHidden:hidden];
    }
    if (hidden) {
        FBWriteBool(kFBHideUI, YES);
    }
}

static void FBApplyGhost(BOOL on) {
    FBWriteBool(kFBGhost, on);
    if (on) FBSetUIHidden(YES);
}

static void FBApplyPerformance(BOOL on) {
    FBWriteBool(kFBPerf, on);
    [[NSNotificationCenter defaultCenter] postNotificationName:@"FemboyttSettingsChanged" object:nil];
}

static void FBApplyThemeChange(void) {
    [[NSNotificationCenter defaultCenter] postNotificationName:@"FemboyttSettingsChanged" object:nil];
}

static NSString *FBDownloadURLForModel(id model) {
    NSString *url = nil;
    id video = FBValue(model, @"video");
    id playURL = FBValue(video, @"playURL");
    id list = FBValue(playURL, @"originURLList");
    if ([list isKindOfClass:[NSArray class]] && [(NSArray *)list count] > 0) {
        id first = [(NSArray *)list firstObject];
        if ([first isKindOfClass:[NSString class]]) url = first;
    }
    if (url.length == 0) {
        id downloadURL = FBValue(video, @"downloadURL");
        id dlist = FBValue(downloadURL, @"originURLList");
        if ([dlist isKindOfClass:[NSArray class]] && [(NSArray *)dlist count] > 0) {
            id first = [(NSArray *)dlist firstObject];
            if ([first isKindOfClass:[NSString class]]) url = first;
        }
    }
    return url;
}

static void FBDownloadCurrentVideo(id interactionVC) {
    id model = FBValue(interactionVC, @"model");
    NSString *urlString = FBDownloadURLForModel(model);
    if (urlString.length == 0 && interactionVC) {
        id awemeModel = FBValue(interactionVC, @"awemeModel");
        urlString = FBDownloadURLForModel(awemeModel);
    }
    if (urlString.length == 0) {
        FBAlert(@"Не удалось", @"Ссылка на видео не найдена");
        return;
    }
    if ([urlString containsString:@".m3u8"]) {
        FBAlert(@"Не поддерживается", @"Потоковый формат .m3u8 не скачивается");
        return;
    }
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        FBAlert(@"Не удалось", @"Некорректная ссылка на видео");
        return;
    }
    NSURLSessionDownloadTask *task = [[NSURLSession sharedSession]
        downloadTaskWithURL:url
          completionHandler:^(NSURL *location, NSURLResponse *response, NSError *error) {
            if (error || !location) {
                FBAlert(@"Ошибка скачивания", error.localizedDescription ?: @"Не удалось скачать видео");
                return;
            }
            NSString *tmp = [NSTemporaryDirectory()
                stringByAppendingPathComponent:[NSString stringWithFormat:@"femboytt-%@.mp4", NSUUID.UUID.UUIDString]];
            NSError *moveError = nil;
            [[NSFileManager defaultManager] moveItemAtURL:location
                                                    toURL:[NSURL fileURLWithPath:tmp]
                                                    error:&moveError];
            if (moveError) {
                FBAlert(@"Ошибка", moveError.localizedDescription ?: @"Не удалось сохранить файл");
                return;
            }
            [PHPhotoLibrary requestAuthorizationForAccessLevel:PHAccessLevelAddOnly
                                                      handler:^(PHAuthorizationStatus status) {
                if (status != PHAuthorizationStatusAuthorized && status != PHAuthorizationStatusLimited) {
                    [[NSFileManager defaultManager] removeItemAtPath:tmp error:nil];
                    FBAlert(@"Нет доступа к Фото", @"Разрешите доступ к медиатеке в Настройках");
                    return;
                }
                [[PHPhotoLibrary sharedPhotoLibrary] performChanges:^{
                    PHAssetCreationRequest *request = [PHAssetCreationRequest creationRequestForAsset];
                    [request addResourceWithType:PHAssetResourceTypeVideo
                                         fileURL:[NSURL fileURLWithPath:tmp]
                                         options:nil];
                } completionHandler:^(BOOL success, NSError *saveError) {
                    [[NSFileManager defaultManager] removeItemAtPath:tmp error:nil];
                    if (success) FBAlert(@"Готово", @"Видео сохранено в Фото");
                    else FBAlert(@"Ошибка", saveError.localizedDescription ?: @"Не удалось сохранить видео");
                }];
            }];
        }];
    [task resume];
}

static void FBToggleUI(void) {
    FBSetUIHidden(!FBUIHidden);
}

#pragma mark - Branded hero banner (Android HeroWaves port)

static UIBezierPath *FBScallopedPath(CGFloat radius, NSInteger bumps, CGFloat depth) {
    UIBezierPath *path = [UIBezierPath bezierPath];
    const NSInteger steps = 96;
    for (NSInteger i = 0; i <= steps; i++) {
        CGFloat angle = (CGFloat)i / (CGFloat)steps * M_PI * 2.0;
        CGFloat r = radius + depth * sinf((float)(angle * (CGFloat)bumps));
        CGPoint point = CGPointMake(radius + r * cos(angle), radius + r * sin(angle));
        if (i == 0) [path moveToPoint:point];
        else [path addLineToPoint:point];
    }
    [path closePath];
    return path;
}

@interface FBHeroView : UIView
@property (nonatomic, strong) CAGradientLayer *gradient;
@property (nonatomic, strong) CAShapeLayer *cookieA;
@property (nonatomic, strong) CAShapeLayer *cookieB;
@property (nonatomic, strong) UIView *logoBox;
@property (nonatomic, strong) CAGradientLayer *logoGradient;
@property (nonatomic, assign) BOOL pressed;
@end

@implementation FBHeroView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = UIColor.clearColor;
    self.layer.cornerRadius = 28;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.masksToBounds = YES;

    _gradient = [CAGradientLayer layer];
    _gradient.colors = @[(id)FBHex(0x5B21B6).CGColor,
                         (id)FBHex(0x9D4EDD).CGColor,
                         (id)FBHex(0xD946EF).CGColor,
                         (id)FBHex(0xFF6BD6).CGColor];
    _gradient.locations = @[@0.0, @0.38, @0.72, @1.0];
    _gradient.startPoint = CGPointMake(0.0, 0.0);
    _gradient.endPoint = CGPointMake(1.0, 1.0);
    [self.layer addSublayer:_gradient];

    _cookieA = [CAShapeLayer layer];
    _cookieA.path = FBScallopedPath(88, 11, 5.5).CGPath;
    _cookieA.fillColor = [UIColor colorWithWhite:1.0 alpha:0.13].CGColor;
    _cookieA.bounds = CGRectMake(0, 0, 200, 200);
    [self.layer addSublayer:_cookieA];

    _cookieB = [CAShapeLayer layer];
    _cookieB.path = FBScallopedPath(70, 10, 5.0).CGPath;
    _cookieB.fillColor = [UIColor colorWithWhite:0.0 alpha:0.16].CGColor;
    _cookieB.bounds = CGRectMake(0, 0, 180, 180);
    [self.layer addSublayer:_cookieB];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"Femboytt";
    title.font = [UIFont systemFontOfSize:31 weight:UIFontWeightHeavy];
    title.textColor = FBHex(0xFBF7FF);
    title.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:title];

    UIView *chip1 = [self chipWithText:[NSString stringWithFormat:@"v%@", kFBVersion] solid:YES];
    UIView *chip2 = [self chipWithText:@"Release" solid:NO];
    UIStackView *chips = [[UIStackView alloc] initWithArrangedSubviews:@[chip1, chip2]];
    chips.axis = UILayoutConstraintAxisHorizontal;
    chips.spacing = 7;
    chips.alignment = UIStackViewAlignmentCenter;
    chips.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:chips];

    UILabel *platform = [[UILabel alloc] init];
    platform.text = [NSString stringWithFormat:@"TikTok %@  ·  iOS 15+", kFBTikTokVersion];
    platform.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium];
    platform.textColor = [UIColor colorWithWhite:1.0 alpha:0.74];
    platform.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:platform];

    _logoBox = [[UIView alloc] init];
    _logoBox.translatesAutoresizingMaskIntoConstraints = NO;
    _logoBox.layer.cornerRadius = 23;
    _logoBox.layer.cornerCurve = kCACornerCurveContinuous;
    _logoBox.layer.masksToBounds = YES;
    _logoBox.layer.borderWidth = 1.0;
    _logoBox.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.38].CGColor;
    _logoGradient = [CAGradientLayer layer];
    _logoGradient.colors = @[(id)FBHex(0x220A28).CGColor, (id)FBHex(0x3D1850).CGColor];
    _logoGradient.startPoint = CGPointMake(0, 0);
    _logoGradient.endPoint = CGPointMake(1, 1);
    [_logoBox.layer addSublayer:_logoGradient];
    [self addSubview:_logoBox];

    UIImageView *logo = [[UIImageView alloc] initWithImage:FBIconImage()];
    logo.contentMode = UIViewContentModeScaleAspectFit;
    logo.translatesAutoresizingMaskIntoConstraints = NO;
    if (![[NSBundle mainBundle] pathForResource:@"FemboyttIconBig" ofType:@"png"]) {
        logo.tintColor = UIColor.whiteColor;
    }
    [_logoBox addSubview:logo];

    [NSLayoutConstraint activateConstraints:@[
        [title.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:22],
        [title.topAnchor constraintEqualToAnchor:self.topAnchor constant:25],
        [chips.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],
        [chips.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:12],
        [platform.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],
        [platform.topAnchor constraintEqualToAnchor:chips.bottomAnchor constant:10],
        [platform.bottomAnchor constraintLessThanOrEqualToAnchor:self.bottomAnchor constant:-20],
        [_logoBox.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-20],
        [_logoBox.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        [_logoBox.widthAnchor constraintEqualToConstant:86],
        [_logoBox.heightAnchor constraintEqualToConstant:86],
        [logo.centerXAnchor constraintEqualToAnchor:_logoBox.centerXAnchor],
        [logo.centerYAnchor constraintEqualToAnchor:_logoBox.centerYAnchor],
        [logo.widthAnchor constraintEqualToAnchor:_logoBox.widthAnchor constant:-10],
        [logo.heightAnchor constraintEqualToAnchor:_logoBox.heightAnchor constant:-10],
        [self.heightAnchor constraintEqualToConstant:176],
    ]];
    return self;
}

- (UIView *)chipWithText:(NSString *)text solid:(BOOL)solid {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    label.textColor = solid ? FBHex(0x2D1250) : UIColor.whiteColor;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *pill = [[UIView alloc] init];
    pill.backgroundColor = solid ? FBHex(0xF7F1FF) : [UIColor colorWithWhite:0.0 alpha:0.22];
    pill.layer.cornerRadius = 12;
    [pill addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:pill.leadingAnchor constant:10],
        [label.trailingAnchor constraintEqualToAnchor:pill.trailingAnchor constant:-10],
        [label.topAnchor constraintEqualToAnchor:pill.topAnchor constant:4],
        [label.bottomAnchor constraintEqualToAnchor:pill.bottomAnchor constant:-4],
    ]];
    return pill;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _gradient.frame = self.bounds;
    _logoGradient.frame = _logoBox.bounds;
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    _cookieA.position = CGPointMake(-26, h - 16);
    _cookieB.position = CGPointMake(w + 18, 28);
    [CATransaction commit];
}

- (void)startBreathing {
    if (self.pressed) return;
    if (FBPerfOn()) return; // performance mode keeps the hero calm; press morph still works
    if ([_cookieA animationForKey:@"fb.breath"]) return;
    CABasicAnimation *breath = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    breath.fromValue = @(-0.12);
    breath.toValue = @(0.12);
    breath.duration = 6.0;
    breath.autoreverses = YES;
    breath.repeatCount = HUGE_VALF;
    breath.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [_cookieA addAnimation:breath forKey:@"fb.breath"];
    CABasicAnimation *breath2 = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    breath2.fromValue = @(0.16);
    breath2.toValue = @(-0.16);
    breath2.duration = 7.5;
    breath2.autoreverses = YES;
    breath2.repeatCount = HUGE_VALF;
    breath2.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [_cookieB addAnimation:breath2 forKey:@"fb.breath2"];
}

- (void)setPressMorph:(BOOL)pressed {
    if (_pressed == pressed) return;
    _pressed = pressed;
    [CATransaction begin];
    [CATransaction setAnimationDuration:0.28];
    [CATransaction setAnimationTimingFunction:[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut]];
    CGFloat scale = pressed ? 0.985 : 1.0;
    self.transform = CGAffineTransformMakeScale(scale, scale);
    if (pressed) {
        _gradient.locations = @[@0.06, @0.45, @0.78, @1.0];
        _cookieA.transform = CATransform3DConcat(CATransform3DMakeScale(1.12, 1.12, 1.0), CATransform3DMakeRotation(0.18, 0, 0, 1));
        _cookieB.transform = CATransform3DConcat(CATransform3DMakeScale(0.9, 0.9, 1.0), CATransform3DMakeRotation(-0.2, 0, 0, 1));
        _logoBox.transform = CGAffineTransformMakeScale(1.06, 1.06);
    } else {
        _gradient.locations = @[@0.0, @0.38, @0.72, @1.0];
        _cookieA.transform = CATransform3DIdentity;
        _cookieB.transform = CATransform3DIdentity;
        _logoBox.transform = CGAffineTransformIdentity;
    }
    [CATransaction commit];
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self setPressMorph:YES];
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self setPressMorph:NO];
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self setPressMorph:NO];
}
@end

#pragma mark - Countries (same list as Android Margy.COUNTRIES)

static NSString *const FBCountriesCSV =
    @"us|310|410|AT&T|United States\n"
    @"nl|204|08|KPN|Netherlands\n"
    @"gb|234|30|EE|United Kingdom\n"
    @"de|262|01|Telekom|Germany\n"
    @"fr|208|01|Orange|France\n"
    @"es|214|01|Movistar|Spain\n"
    @"it|222|01|TIM|Italy\n"
    @"se|240|01|Telia|Sweden\n"
    @"pl|260|03|Orange|Poland\n"
    @"ua|255|03|Kyivstar|Ukraine\n"
    @"kz|401|01|Beeline|Kazakhstan\n"
    @"ru|250|01|MTS|Russia\n"
    @"tr|286|01|Turkcell|Turkey\n"
    @"br|724|06|Vivo|Brazil\n"
    @"mx|334|03|Telcel|Mexico\n"
    @"ca|302|220|Telus|Canada\n"
    @"au|505|01|Telstra|Australia\n"
    @"jp|440|10|NTT Docomo|Japan\n"
    @"kr|450|05|SK Telecom|South Korea\n"
    @"in|404|10|Airtel|India\n"
    @"id|510|10|Telkomsel|Indonesia\n"
    @"vn|452|01|Viettel|Vietnam\n"
    @"th|520|01|AIS|Thailand\n"
    @"ph|515|02|Globe|Philippines\n"
    @"by|257|01|A1|Belarus\n"
    @"md|259|01|Orange|Moldova\n"
    @"ge|282|01|Geocell|Georgia\n"
    @"am|283|01|Beeline|Armenia\n"
    @"az|400|01|Azercell|Azerbaijan\n"
    @"uz|434|04|Beeline|Uzbekistan\n"
    @"kg|437|01|Beeline|Kyrgyzstan\n"
    @"tj|436|01|Babilon|Tajikistan\n"
    @"lt|246|01|Telia|Lithuania\n"
    @"lv|247|01|LMT|Latvia\n"
    @"ee|248|01|Telia|Estonia\n"
    @"fi|244|91|Elisa|Finland\n"
    @"no|242|01|Telenor|Norway\n"
    @"dk|238|01|TDC|Denmark\n"
    @"ie|272|01|Vodafone|Ireland\n"
    @"pt|268|01|Vodafone|Portugal\n"
    @"gr|202|01|Cosmote|Greece\n"
    @"cz|230|01|T-Mobile|Czechia\n"
    @"sk|231|01|Orange|Slovakia\n"
    @"hu|216|30|Telekom|Hungary\n"
    @"ro|226|01|Vodafone|Romania\n"
    @"bg|284|01|A1|Bulgaria\n"
    @"rs|220|03|Telekom|Serbia\n"
    @"hr|219|01|T-Mobile|Croatia\n"
    @"at|232|01|A1|Austria\n"
    @"ch|228|01|Swisscom|Switzerland\n"
    @"be|206|01|Proximus|Belgium\n"
    @"il|425|01|Partner|Israel\n"
    @"ae|424|02|Etisalat|United Arab Emirates\n"
    @"sa|420|01|STC|Saudi Arabia\n"
    @"eg|602|01|Orange|Egypt\n"
    @"za|655|10|Vodacom|South Africa\n"
    @"ng|621|30|MTN|Nigeria\n"
    @"ar|722|34|Personal|Argentina\n"
    @"cl|730|01|Entel|Chile\n"
    @"co|732|01|Claro|Colombia\n"
    @"pe|716|06|Movistar|Peru\n"
    @"nz|530|01|Vodafone|New Zealand\n"
    @"my|502|12|Maxis|Malaysia\n"
    @"sg|525|01|Singtel|Singapore\n"
    @"pk|410|01|Mobilink|Pakistan\n"
    @"bd|470|01|Grameenphone|Bangladesh\n"
    @"cn|460|00|China Mobile|China\n"
    @"tw|466|92|Chunghwa|Taiwan\n"
    @"hk|454|00|CSL|Hong Kong\n"
    @"mo|455|01|CTM|Macau\n"
    @"mn|428|99|Mobicom|Mongolia\n"
    @"lk|413|02|Dialog|Sri Lanka\n"
    @"np|429|01|Nepal Telecom|Nepal\n"
    @"mm|414|01|MPT|Myanmar\n"
    @"kh|456|01|Cellcard|Cambodia\n"
    @"la|457|01|LTC|Laos\n"
    @"af|412|01|AWCC|Afghanistan\n"
    @"ir|432|11|MCI|Iran\n"
    @"iq|418|20|Zain|Iraq\n"
    @"jo|416|01|Zain|Jordan\n"
    @"lb|415|01|Alfa|Lebanon\n"
    @"sy|417|01|Syriatel|Syria\n"
    @"kw|419|02|Zain|Kuwait\n"
    @"qa|427|01|Ooredoo|Qatar\n"
    @"bh|426|01|Batelco|Bahrain\n"
    @"om|422|02|Omantel|Oman\n"
    @"ye|421|01|SabaFon|Yemen\n"
    @"cy|280|01|Cytamobile|Cyprus\n"
    @"mt|278|01|Vodafone|Malta\n"
    @"is|274|01|Siminn|Iceland\n"
    @"lu|270|01|POST|Luxembourg\n"
    @"si|293|41|Telekom|Slovenia\n"
    @"ba|218|90|BH Telecom|Bosnia and Herzegovina\n"
    @"me|297|01|One|Montenegro\n"
    @"mk|294|01|Telekom|North Macedonia\n"
    @"al|276|01|One|Albania\n"
    @"ma|604|00|Orange|Morocco\n"
    @"dz|603|01|Mobilis|Algeria\n"
    @"tn|605|02|Tunisie Telecom|Tunisia\n"
    @"ly|606|00|Libyana|Libya\n"
    @"sd|634|01|Zain|Sudan\n"
    @"et|636|01|Ethio Telecom|Ethiopia\n"
    @"ke|639|02|Safaricom|Kenya\n"
    @"tz|640|04|Vodacom|Tanzania\n"
    @"ug|641|01|Airtel|Uganda\n"
    @"rw|635|10|MTN|Rwanda\n"
    @"gh|620|01|MTN|Ghana\n"
    @"ci|612|03|Orange|Cote d'Ivoire\n"
    @"sn|608|01|Orange|Senegal\n"
    @"cm|624|01|MTN|Cameroon\n"
    @"ao|631|02|Unitel|Angola\n"
    @"zm|645|01|Airtel|Zambia\n"
    @"zw|648|04|Econet|Zimbabwe\n"
    @"mz|643|04|Vodacom|Mozambique\n"
    @"mg|646|04|Telma|Madagascar\n"
    @"cd|630|01|Vodacom|DR Congo\n"
    @"ve|734|04|Movistar|Venezuela\n"
    @"ec|740|00|Movistar|Ecuador\n"
    @"bo|736|02|Entel|Bolivia\n"
    @"py|744|02|Claro|Paraguay\n"
    @"uy|748|01|Antel|Uruguay\n"
    @"cr|712|01|Kolbi|Costa Rica\n"
    @"pa|714|01|+Movil|Panama\n"
    @"gt|704|01|Claro|Guatemala\n"
    @"hn|708|02|Tigo|Honduras\n"
    @"sv|706|01|Claro|El Salvador\n"
    @"ni|710|21|Claro|Nicaragua\n"
    @"do|370|02|Claro|Dominican Republic\n"
    @"cu|368|01|Cubacel|Cuba\n"
    @"jm|338|050|Digicel|Jamaica\n"
    @"pr|330|110|Claro|Puerto Rico\n"
    @"tt|374|12|bmobile|Trinidad and Tobago\n"
    @"fj|542|01|Vodafone|Fiji\n"
    @"pg|537|03|Digicel|Papua New Guinea\n"
    @"tm|438|01|MTS|Turkmenistan\n"
    @"mv|472|01|Dhiraagu|Maldives\n"
    @"bt|402|11|B-Mobile|Bhutan\n"
    @"bn|528|11|DST|Brunei\n"
    @"gl|290|01|Tusass|Greenland\n"
    @"ad|213|03|Andorra Telecom|Andorra\n"
    @"mc|212|01|Monaco Telecom|Monaco\n"
    @"li|295|01|Swisscom|Liechtenstein\n"
    @"sm|292|01|TIM|San Marino\n"
    @"xx|001|01|Двойка|Страна невыученных уроков\n"
    @"aq|001|03|Penguin Mobile|Antarctica\n"
    @"xa|001|02|Poseidon|Atlantis\n"
    @"xp|999|99|Jolly Roger|Pirate Republic\n";

static NSArray<NSArray<NSString *> *> *FBCountryRows(void) {
    static NSArray *rows = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSMutableArray *list = [NSMutableArray array];
        for (NSString *line in [FBCountriesCSV componentsSeparatedByString:@"\n"]) {
            NSArray *parts = [line componentsSeparatedByString:@"|"];
            if (parts.count >= 5) [list addObject:parts];
        }
        rows = list;
    });
    return rows;
}

static NSArray<NSString *> *FBCountryLabels(void) {
    static NSArray *labels = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSMutableArray *list = [NSMutableArray array];
        for (NSArray<NSString *> *row in FBCountryRows()) {
            [list addObject:[NSString stringWithFormat:@"%@ — %@ · %@", row[4], row[3], row[0].uppercaseString]];
        }
        labels = list;
    });
    return labels;
}

static NSArray<NSString *> *FBCountryRowForISO(NSString *iso) {
    NSString *needle = (iso ?: @"us").lowercaseString;
    for (NSArray<NSString *> *row in FBCountryRows()) {
        if ([row[0].lowercaseString isEqualToString:needle]) return row;
    }
    return FBCountryRows().firstObject;
}

static void FBApplyCountry(NSArray<NSString *> *row) {
    if (row.count < 5) return;
    FBWriteString(kFBIso, row[0]);
    FBWriteString(kFBMcc, row[1]);
    FBWriteString(kFBMnc, row[2]);
}

#pragma mark - Country picker (147 presets from Android)

@interface FBCountryPickerVC : UIViewController <UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate>
@property (nonatomic, strong) NSArray<NSArray<NSString *> *> *allRows;
@property (nonatomic, strong) NSArray<NSArray<NSString *> *> *rows;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UISearchBar *search;
@end

@implementation FBCountryPickerVC

- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleLightContent; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Страна и оператор";
    self.view.backgroundColor = FBBgColor();
    self.allRows = FBCountryRows();
    self.rows = self.allRows;

    UINavigationBarAppearance *ap = [[UINavigationBarAppearance alloc] init];
    [ap configureWithTransparentBackground];
    ap.backgroundColor = FBBgColor();
    ap.titleTextAttributes = @{NSForegroundColorAttributeName: FBTextColor()};
    ap.shadowColor = UIColor.clearColor;
    self.navigationController.navigationBar.standardAppearance = ap;
    self.navigationController.navigationBar.scrollEdgeAppearance = ap;
    self.navigationController.navigationBar.tintColor = FBTextColor();

    _search = [[UISearchBar alloc] init];
    _search.delegate = self;
    _search.placeholder = @"Поиск страны или оператора";
    _search.searchBarStyle = UISearchBarStyleMinimal;
    _search.tintColor = FBPink();
    _search.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_search];

    _table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    _table.dataSource = self;
    _table.delegate = self;
    _table.backgroundColor = FBBgColor();
    _table.separatorColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    _table.rowHeight = 58;
    _table.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    _table.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_table];

    [NSLayoutConstraint activateConstraints:@[
        [_search.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [_search.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:8],
        [_search.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-8],
        [_table.topAnchor constraintEqualToAnchor:_search.bottomAnchor],
        [_table.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_table.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_table.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    NSString *needle = [searchText stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].lowercaseString;
    if (needle.length == 0) {
        self.rows = self.allRows;
    } else {
        NSMutableArray *filtered = [NSMutableArray array];
        for (NSArray<NSString *> *row in self.allRows) {
            NSString *haystack = [NSString stringWithFormat:@"%@ %@ %@ %@", row[0], row[1], row[3], row[4]].lowercaseString;
            if ([haystack containsString:needle]) [filtered addObject:row];
        }
        self.rows = filtered;
    }
    [_table reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)self.rows.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *ident = @"country";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:ident];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:ident];
    NSArray<NSString *> *row = self.rows[(NSUInteger)indexPath.row];
    uint32_t hex = 0x17131F;
    cell.backgroundColor = FBHex(hex);
    cell.textLabel.text = row[4];
    cell.textLabel.textColor = FBTextColor();
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · MCC %@ · MNC %@ · %@", row[0].uppercaseString, row[1], row[2], row[3]];
    cell.detailTextLabel.textColor = FBSubColor();
    cell.detailTextLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    cell.accessoryType = [row[0] isEqualToString:FBReadString(kFBIso, @"us")] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    cell.tintColor = FBPink();
    UIView *selected = [[UIView alloc] init];
    selected.backgroundColor = [FBPurple() colorWithAlphaComponent:0.20];
    cell.selectedBackgroundView = selected;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSArray<NSString *> *row = self.rows[(NSUInteger)indexPath.row];
    FBApplyCountry(row);
    FBWriteBool(kFBRegion, YES);
    [self.navigationController popViewControllerAnimated:YES];
}

@end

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

#pragma mark - Page builders (part 1)

static NSArray<NSArray<NSString *> *> *FBIconChoices(void) {
    return @[
        @[@"", @"Стандартная"],
        @[@"FemboyttAlt01", @"Неоновая"],
        @[@"FemboyttAlt02", @"Золотая"],
        @[@"FemboyttAlt03", @"Ледяная"],
        @[@"FemboyttAlt04", @"Космическая"],
        @[@"FemboyttAlt05", @"Ретро"],
        @[@"FemboyttAlt06", @"Огненная"],
        @[@"FemboyttAlt07", @"Кровавая"],
        @[@"FemboyttAlt08", @"Лесная"],
        @[@"FemboyttAlt09", @"Призрачная"],
        @[@"FemboyttAlt10", @"Музыкальная"],
    ];
}

static NSString *FBCurrentIconName(void) {
    NSString *alt = UIApplication.sharedApplication.alternateIconName;
    if (alt.length > 0) return alt;
    return FBReadString(kFBIcon, @"");
}

static NSString *FBCurrentIconLabel(void) {
    NSString *current = FBCurrentIconName();
    for (NSArray<NSString *> *row in FBIconChoices()) {
        if ([row[0] isEqualToString:current]) return row[1];
    }
    return @"Стандартная";
}

- (UIButton *)quickTile:(NSString *)title symbol:(NSString *)symbol on:(BOOL)on action:(void (^)(void))action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.backgroundColor = FBCardColor();
    button.layer.cornerRadius = 20;
    button.layer.cornerCurve = kCACornerCurveContinuous;
    button.layer.borderWidth = on ? 1.4 : 1.0;
    button.layer.borderColor = (on ? [FBPurple() colorWithAlphaComponent:0.75].CGColor
                                  : [UIColor colorWithWhite:1.0 alpha:0.06].CGColor);
    button.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *badge = [[UIView alloc] init];
    badge.backgroundColor = on ? [FBPurple() colorWithAlphaComponent:0.22] : FBCardColor2();
    badge.layer.cornerRadius = 15;
    badge.translatesAutoresizingMaskIntoConstraints = NO;
    badge.userInteractionEnabled = NO;
    UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol]];
    icon.tintColor = on ? FBPink() : FBSubColor();
    icon.contentMode = UIViewContentModeScaleAspectFit;
    icon.translatesAutoresizingMaskIntoConstraints = NO;
    [badge addSubview:icon];
    [button addSubview:badge];

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = title;
    titleLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
    titleLabel.textColor = FBTextColor();
    titleLabel.numberOfLines = 2;
    titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    titleLabel.userInteractionEnabled = NO;
    [button addSubview:titleLabel];

    UILabel *state = [[UILabel alloc] init];
    state.text = on ? @"ВКЛ" : @"ВЫКЛ";
    state.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightBold];
    state.textColor = on ? FBPink() : [UIColor colorWithWhite:1.0 alpha:0.35];
    state.translatesAutoresizingMaskIntoConstraints = NO;
    state.userInteractionEnabled = NO;
    [button addSubview:state];

    [NSLayoutConstraint activateConstraints:@[
        [button.heightAnchor constraintEqualToConstant:96],
        [badge.leadingAnchor constraintEqualToAnchor:button.leadingAnchor constant:14],
        [badge.topAnchor constraintEqualToAnchor:button.topAnchor constant:13],
        [badge.widthAnchor constraintEqualToConstant:30],
        [badge.heightAnchor constraintEqualToConstant:30],
        [icon.centerXAnchor constraintEqualToAnchor:badge.centerXAnchor],
        [icon.centerYAnchor constraintEqualToAnchor:badge.centerYAnchor],
        [icon.widthAnchor constraintEqualToConstant:16],
        [icon.heightAnchor constraintEqualToConstant:16],
        [state.trailingAnchor constraintEqualToAnchor:button.trailingAnchor constant:-12],
        [state.centerYAnchor constraintEqualToAnchor:badge.centerYAnchor],
        [titleLabel.leadingAnchor constraintEqualToAnchor:button.leadingAnchor constant:14],
        [titleLabel.trailingAnchor constraintEqualToAnchor:button.trailingAnchor constant:-12],
        [titleLabel.topAnchor constraintEqualToAnchor:badge.bottomAnchor constant:12],
    ]];
    [button addAction:[UIAction actionWithHandler:^(__unused UIAction *a) { action(); }]
      forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)buildRoot {
    _hero = [[FBHeroView alloc] init];
    _hero.translatesAutoresizingMaskIntoConstraints = NO;
    [self.stack addArrangedSubview:_hero];
    [_hero startBreathing];

    [self.stack addArrangedSubview:[self sectionLabel:@"Быстрый выбор"]];

    __weak typeof(self) weakSelf = self;
    NSArray<UIButton *> *row1 = @[
        [self quickTile:@"Без водяного знака" symbol:@"arrow.down.to.line" on:FBDownloadOn() action:^{
            FBWriteBool(kFBDownload, !FBDownloadOn());
            [weakSelf rebuild];
        }],
        [self quickTile:@"Без рекламы в ленте" symbol:@"nosign" on:FBNoAds() action:^{
            FBWriteBool(kFBNoAds, !FBNoAds());
            [weakSelf rebuild];
        }],
    ];
    NSArray<UIButton *> *row2 = @[
        [self quickTile:@"Режим призрака" symbol:@"eye.slash" on:FBBoolGhost() action:^{
            BOOL on = !FBBoolGhost();
            FBApplyGhost(on);
            if (!on) {
                FBUIHidden = NO;
                FBSetUIHidden(NO);
            }
            [weakSelf rebuild];
        }],
        [self quickTile:@"Режим производительности" symbol:@"speedometer" on:FBPerfOn() action:^{
            FBApplyPerformance(!FBPerfOn());
        }],
    ];
    for (NSArray<UIButton *> *pair in @[row1, row2]) {
        UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:pair];
        row.axis = UILayoutConstraintAxisHorizontal;
        row.spacing = 10;
        row.distribution = UIStackViewDistributionFillEqually;
        [self.stack addArrangedSubview:row];
    }

    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self rowWithTitle:@"Все настройки Femboytt"
                  subtitle:@"Иконка, лента, скорость, регион, бэкап и диагностика"
                   leading:[self symbolBadge:@"slider.horizontal.3"]
                  trailing:nil
                    action:^{ [weakSelf pushPage:@"all"]; }],
    ]]];

    [self.stack addArrangedSubview:[self noteLabel:
        @"Настройки сохраняются сразу. Волновая анимация карточки работает даже при включённом режиме производительности — нажми и удерживай её."]];
}

- (void)buildAll {
    __weak typeof(self) weakSelf = self;
    NSString *speedText = FBSpeedOn() ? [NSString stringWithFormat:@"%.2f×", FBSpeedValue()] : @"выключена";
    NSArray *country = FBCountryRowForISO(FBReadString(kFBIso, @"us"));

    [self.stack addArrangedSubview:[self sectionLabel:@"Оформление"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self navRow:@"Значок приложения" subtitle:FBCurrentIconLabel() symbol:@"app.badge" page:@"icon"],
        [self divider],
        [self navRow:@"Фон и тема" subtitle:FBReadBool(kFBAmoled, NO) ? @"AMOLED-чёрный" : @"Тёмный градиент"
                symbol:@"circle.lefthalf.filled" page:@"appearance"],
    ]]];

    [self.stack addArrangedSubview:[self sectionLabel:@"Лента и видео"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self navRow:@"Лента и видео" subtitle:@"Реклама, перемотка, автопереход, призрак"
                symbol:@"play.rectangle" page:@"feed"],
        [self divider],
        [self navRow:@"Скорость видео" subtitle:speedText symbol:@"gauge.with.dots.needle.67percent" page:@"speed"],
        [self divider],
        [self navRow:@"Скачивание" subtitle:FBDownloadOn() ? @"Без водяного знака · в Фото" : @"Выключено"
                symbol:@"square.and.arrow.down" page:@"downloads"],
    ]]];

    [self.stack addArrangedSubview:[self sectionLabel:@"Регион"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self navRow:@"Регион и страна"
             subtitle:[NSString stringWithFormat:@"%@ · %@", country[4], country[3]]
             symbol:@"globe.europe.africa" page:@"region"],
    ]]];

    [self.stack addArrangedSubview:[self sectionLabel:@"Данные"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self navRow:@"Бэкап и сброс" subtitle:@"Экспорт, импорт, сброс настроек"
                symbol:@"externaldrive" page:@"backup"],
    ]]];

    [self.stack addArrangedSubview:[self sectionLabel:@"О моде"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self navRow:@"Обновления" subtitle:[NSString stringWithFormat:@"Femboytt %@ · TikTok %@", kFBVersion, kFBTikTokVersion]
                symbol:@"arrow.triangle.2.circlepath" page:@"update"],
        [self divider],
        [self navRow:@"Диагностика" subtitle:@"Хуки, версия iOS и TikTok" symbol:@"stethoscope" page:@"diagnostics"],
        [self divider],
        [self navRow:@"О проекте" subtitle:@"Femboytt для iOS" symbol:@"info.circle" page:@"about"],
    ]]];
    (void)weakSelf;
}

- (void)buildAppearance {
    __weak typeof(self) weakSelf = self;
    [self.stack addArrangedSubview:[self sectionLabel:@"Значок приложения"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self navRow:@"Выбрать значок" subtitle:FBCurrentIconLabel() symbol:@"app.badge" page:@"icon"],
    ]]];

    [self.stack addArrangedSubview:[self sectionLabel:@"Фон"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self switchRow:@"AMOLED-чёрный фон" subtitle:@"Чистый чёрный фон в настройках Femboytt вместо тёмно-фиолетового"
                   key:kFBAmoled fallback:NO onChange:^(__unused BOOL on) {
            FBApplyThemeChange();
        }],
    ]]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Тема Femboytt всегда тёмная, как в Android-версии. Режим производительности отключает фоновое «дыхание» узоров, но не отменяет волновую анимацию нажатия."]];
    (void)weakSelf;
}

- (void)buildIcon {
    NSString *current = FBCurrentIconName();
    NSMutableArray *rows = [NSMutableArray array];
    NSArray *choices = FBIconChoices();
    for (NSUInteger i = 0; i < choices.count; i++) {
        if (i > 0) [rows addObject:[self divider]];
        NSArray<NSString *> *choice = choices[i];
        NSString *name = choice[0];
        BOOL selected = [name isEqualToString:current];
        UIImage *preview = nil;
        NSString *file = [NSString stringWithFormat:@"%@@3x", name.length ? name : @"FemboyttIcon"];
        NSString *path = [[NSBundle mainBundle] pathForResource:file ofType:@"png"];
        if (path) preview = [UIImage imageWithContentsOfFile:path];
        if (!preview) preview = FBIconImage();
        UIImageView *thumb = [[UIImageView alloc] initWithImage:preview];
        thumb.contentMode = UIViewContentModeScaleAspectFill;
        thumb.layer.cornerRadius = 9;
        thumb.layer.cornerCurve = kCACornerCurveContinuous;
        thumb.clipsToBounds = YES;
        thumb.translatesAutoresizingMaskIntoConstraints = NO;
        [thumb.widthAnchor constraintEqualToConstant:38].active = YES;
        [thumb.heightAnchor constraintEqualToConstant:38].active = YES;
        UIView *trailing = nil;
        if (selected) {
            UIImageView *check = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"checkmark.circle.fill"]];
            check.tintColor = FBPink();
            check.translatesAutoresizingMaskIntoConstraints = NO;
            [check.widthAnchor constraintEqualToConstant:22].active = YES;
            [check.heightAnchor constraintEqualToConstant:22].active = YES;
            trailing = check;
        }
        __weak typeof(self) weakSelf = self;
        [rows addObject:[self rowWithTitle:choice[1]
                                  subtitle:name.length ? @"Нажми, чтобы сменить значок" : @"Исходный значок Femboytt"
                                   leading:thumb
                                  trailing:trailing
                                    action:^{
            [weakSelf applyIconName:name];
        }]];
    }
    [self.stack addArrangedSubview:[self sectionLabel:@"Значок на главном экране"]];
    [self.stack addArrangedSubview:[self cardWithRows:rows]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"iOS покажет системное подтверждение после выбора. Значок меняется без переустановки приложения."]];
}

- (void)applyIconName:(NSString *)name {
    UIApplication *app = UIApplication.sharedApplication;
    if (!app.supportsAlternateIcons) {
        FBAlert(@"Недоступно", @"В этой сборке не объявлены альтернативные значки. Пересоберите IPA новым патчером.");
        return;
    }
    NSString *target = name.length ? name : nil;
    __weak typeof(self) weakSelf = self;
    [app setAlternateIconName:target completionHandler:^(NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) {
                FBAlert(@"Не удалось сменить значок", error.localizedDescription ?: @"Неизвестная ошибка");
                return;
            }
            FBWriteString(kFBIcon, name ?: @"");
            [weakSelf rebuild];
        });
    }];
}

- (void)buildFeed {
    __weak typeof(self) weakSelf = self;
    [self.stack addArrangedSubview:[self sectionLabel:@"Лента"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self switchRow:@"Убрать рекламу" subtitle:@"Рекламные вставки в ленте скрываются" key:kFBNoAds fallback:YES onChange:nil],
        [self divider],
        [self switchRow:@"Полоса перемотки" subtitle:@"Показывать и разрешать перетаскивание полосы" key:kFBProgress fallback:YES onChange:nil],
        [self divider],
        [self switchRow:@"Кнопка «Скрыть интерфейс»" subtitle:@"Плавающая кнопка поверх видео" key:kFBHideUI fallback:YES onChange:nil],
        [self divider],
        [self switchRow:@"Автопереход к следующему видео" subtitle:@"После окончания ролика листать дальше" key:kFBAutoplay fallback:NO onChange:nil],
    ]]];

    [self.stack addArrangedSubview:[self sectionLabel:@"Режимы"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self switchRow:@"Режим производительности"
               subtitle:@"Включён по умолчанию: убирает фоновое «дыхание» hero-карточки и лишние эффекты. Волновая анимация нажатия продолжает работать."
                   key:kFBPerf fallback:YES onChange:^(BOOL on) {
            FBApplyPerformance(on);
        }],
        [self divider],
        [self switchRow:@"Режим призрака"
               subtitle:@"Прячет элементы интерфейса ленты и вкладки. Никто не увидит, что ты читаешь или смотришь профиль."
                   key:kFBGhost fallback:NO onChange:^(BOOL on) {
            FBApplyGhost(on);
            if (!on) {
                FBUIHidden = NO;
                FBSetUIHidden(NO);
            }
            [weakSelf rebuild];
        }],
    ]]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Спонсор-блок, синхронизация серий, ИИ-помощник и подарки пока работают только в Android-версии Femboytt."]];
}

- (void)buildSpeed {
    [self.stack addArrangedSubview:[self sectionLabel:@"Скорость воспроизведения"]];
    __weak typeof(self) weakSelf = self;

    UISwitch *toggle = [[UISwitch alloc] init];
    toggle.onTintColor = FBPurple();
    toggle.on = FBSpeedOn();
    __weak UISwitch *weakToggle = toggle;
    [toggle addAction:[UIAction actionWithHandler:^(__unused UIAction *a) {
        FBWriteBool(kFBSpeedOn, weakToggle.isOn);
        [weakSelf rebuild];
    }] forControlEvents:UIControlEventValueChanged];

    float current = roundf(FBSpeedValue() / 0.05f) * 0.05f;
    UILabel *valueLabel = [[UILabel alloc] init];
    valueLabel.text = [NSString stringWithFormat:@"%.2f×", current];
    valueLabel.font = [UIFont monospacedDigitSystemFontOfSize:30 weight:UIFontWeightHeavy];
    valueLabel.textColor = FBPink();
    valueLabel.textAlignment = NSTextAlignmentCenter;

    UISlider *slider = [[UISlider alloc] init];
    slider.minimumValue = 0.25f;
    slider.maximumValue = 5.0f;
    slider.value = current;
    slider.continuous = YES;
    slider.minimumTrackTintColor = FBPink();
    slider.maximumTrackTintColor = FBCardColor2();
    __weak UISlider *weakSlider = slider;
    __weak UILabel *weakLabel = valueLabel;
    [slider addAction:[UIAction actionWithHandler:^(__unused UIAction *a) {
        float value = roundf(weakSlider.value / 0.05f) * 0.05f;
        if (value < 0.25f) value = 0.25f;
        if (value > 5.0f) value = 5.0f;
        weakSlider.value = value;
        weakLabel.text = [NSString stringWithFormat:@"%.2f×", value];
        FBWriteFloat(kFBSpeed, value);
    }] forControlEvents:UIControlEventValueChanged];

    UIStackView *sliderRow = [[UIStackView alloc] initWithArrangedSubviews:@[valueLabel, slider]];
    sliderRow.axis = UILayoutConstraintAxisHorizontal;
    sliderRow.alignment = UIStackViewAlignmentCenter;
    sliderRow.spacing = 12;
    [valueLabel.widthAnchor constraintEqualToConstant:92].active = YES;
    UIView *sliderWrap = [[UIView alloc] init];
    sliderRow.translatesAutoresizingMaskIntoConstraints = NO;
    [sliderWrap addSubview:sliderRow];
    [NSLayoutConstraint activateConstraints:@[
        [sliderRow.topAnchor constraintEqualToAnchor:sliderWrap.topAnchor constant:8],
        [sliderRow.bottomAnchor constraintEqualToAnchor:sliderWrap.bottomAnchor constant:-6],
        [sliderRow.leadingAnchor constraintEqualToAnchor:sliderWrap.leadingAnchor],
        [sliderRow.trailingAnchor constraintEqualToAnchor:sliderWrap.trailingAnchor],
    ]];

    UIView *toggleRow = [self rowWithTitle:@"Включить скорость" subtitle:@"Применяется к AVPlayer в ленте"
                                    leading:nil trailing:toggle action:nil];
    [self.stack addArrangedSubview:[self cardWithRows:@[toggleRow, [self divider], sliderWrap]]];

    [self.stack addArrangedSubview:[self noteLabel:[NSString stringWithFormat:@"Допустимый диапазон 0.25–5.00×, шаг 0.05. Сейчас: %.2f×.", current]]];
    NSArray<NSString *> *presets = @[@"0.5", @"0.75", @"1.00", @"1.25", @"1.50", @"2.00", @"3.00", @"5.00"];
    NSMutableArray *titles = [NSMutableArray array];
    for (NSString *p in presets) [titles addObject:[NSString stringWithFormat:@"%@×", p]];
    NSString *selected = nil;
    for (NSString *t in titles) {
        if ([t isEqualToString:[NSString stringWithFormat:@"%.2f×", current]]) selected = t;
    }
    [self addPills:titles selected:selected action:^(NSString *title) {
        float value = [[title stringByReplacingOccurrencesOfString:@"×" withString:@""] floatValue];
        if (value < 0.25f) value = 0.25f;
        if (value > 5.0f) value = 5.0f;
        FBWriteFloat(kFBSpeed, value);
        FBWriteBool(kFBSpeedOn, YES);
        [weakSelf rebuild];
    }];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Выбранная скорость применяется ко всем видео. После переключения ролика мод выставит её заново."]];
}

#pragma mark - Page builders (part 2)

- (void)buildDownloads {
    [self.stack addArrangedSubview:[self sectionLabel:@"Скачивание"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self switchRow:@"Скачивание без водяного знака"
               subtitle:@"Кнопка скачивания поверх видео сохраняет оригинал в Фото"
                   key:kFBDownload fallback:YES onChange:nil],
    ]]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Кнопка со стрелкой вниз появляется справа в ленте. При первом сохранении iOS попросит доступ к медиатеке (только добавление). Потоковые .m3u8 не скачиваются."]];
}

- (void)buildRegion {
    __weak typeof(self) weakSelf = self;
    NSArray<NSString *> *row = FBCountryRowForISO(FBReadString(kFBIso, @"us"));
    [self.stack addArrangedSubview:[self sectionLabel:@"Регион"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self switchRow:@"Сменить регион"
               subtitle:@"Подменяет MCC, MNC и ISO у CTCarrier. Применяется после перезапуска TikTok."
                   key:kFBRegion fallback:NO onChange:nil],
        [self divider],
        [self rowWithTitle:@"Страна и оператор"
                  subtitle:[NSString stringWithFormat:@"%@ · %@ · MCC %@ / MNC %@", row[4], row[3], row[1], row[2]]
                   leading:[self symbolBadge:@"globe.europe.africa"]
                  trailing:nil
                    action:^{
            FBCountryPickerVC *picker = [[FBCountryPickerVC alloc] init];
            [weakSelf.navigationController pushViewController:picker animated:YES];
        }],
    ]]];

    UILabel *manualTitle = [[UILabel alloc] init];
    manualTitle.text = @"Ручные значения";
    manualTitle.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    manualTitle.textColor = FBTextColor();
    manualTitle.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *manualWrap = [[UIView alloc] init];
    [manualWrap addSubview:manualTitle];
    [NSLayoutConstraint activateConstraints:@[
        [manualTitle.leadingAnchor constraintEqualToAnchor:manualWrap.leadingAnchor],
        [manualTitle.trailingAnchor constraintEqualToAnchor:manualWrap.trailingAnchor],
        [manualTitle.topAnchor constraintEqualToAnchor:manualWrap.topAnchor constant:8],
        [manualTitle.bottomAnchor constraintEqualToAnchor:manualWrap.bottomAnchor constant:-4],
    ]];

    UITextField *mcc = [self regionField:@"MCC" key:kFBMcc];
    UITextField *mnc = [self regionField:@"MNC" key:kFBMnc];
    UITextField *iso = [self regionField:@"ISO" key:kFBIso];
    UIStackView *fields = [[UIStackView alloc] initWithArrangedSubviews:@[mcc, mnc, iso]];
    fields.axis = UILayoutConstraintAxisHorizontal;
    fields.spacing = 8;
    fields.distribution = UIStackViewDistributionFillEqually;
    UIView *fieldWrap = [[UIView alloc] init];
    fields.translatesAutoresizingMaskIntoConstraints = NO;
    [fieldWrap addSubview:fields];
    [NSLayoutConstraint activateConstraints:@[
        [fields.topAnchor constraintEqualToAnchor:fieldWrap.topAnchor],
        [fields.bottomAnchor constraintEqualToAnchor:fieldWrap.bottomAnchor constant:-8],
        [fields.leadingAnchor constraintEqualToAnchor:fieldWrap.leadingAnchor],
        [fields.trailingAnchor constraintEqualToAnchor:fieldWrap.trailingAnchor],
    ]];
    [self.stack addArrangedSubview:[self cardWithRows:@[manualWrap, fieldWrap]]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Список стран полностью совпадает с Android-версией (147 записей, включая скрытые). Выбор страны заполняет MCC/MNC/ISO и включает смену региона."]];
}

- (UITextField *)regionField:(NSString *)placeholder key:(NSString *)key {
    UITextField *field = [[UITextField alloc] init];
    field.placeholder = placeholder;
    field.text = FBReadString(key, @"");
    field.textColor = FBTextColor();
    field.font = [UIFont monospacedDigitSystemFontOfSize:14 weight:UIFontWeightMedium];
    field.backgroundColor = FBCardColor2();
    field.layer.cornerRadius = 12;
    field.layer.cornerCurve = kCACornerCurveContinuous;
    field.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.textAlignment = NSTextAlignmentCenter;
    field.attributedPlaceholder = [[NSAttributedString alloc]
        initWithString:placeholder attributes:@{NSForegroundColorAttributeName: FBSubColor()}];
    field.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 8, 1)];
    field.leftViewMode = UITextFieldViewModeAlways;
    field.rightView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 8, 1)];
    field.rightViewMode = UITextFieldViewModeAlways;
    [field.heightAnchor constraintEqualToConstant:42].active = YES;
    [field addAction:[UIAction actionWithHandler:^(UIAction *action) {
        UITextField *f = (UITextField *)action.sender;
        FBWriteString(key, f.text ?: @"");
    }] forControlEvents:UIControlEventEditingChanged];
    return field;
}

- (void)buildBackup {
    __weak typeof(self) weakSelf = self;
    [self.stack addArrangedSubview:[self sectionLabel:@"Резервная копия"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self actionRow:@"Экспорт настроек" subtitle:@"JSON копируется в буфер и открывается меню «Поделиться»" symbol:@"square.and.arrow.up" action:^{
            [weakSelf exportSettings];
        }],
        [self divider],
        [self actionRow:@"Импорт настроек" subtitle:@"Вставь JSON из буфера обмена и нажми сюда" symbol:@"square.and.arrow.down" action:^{
            [weakSelf importSettings];
        }],
    ]]];

    [self.stack addArrangedSubview:[self sectionLabel:@"Сброс"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self actionRow:@"Сбросить все настройки" subtitle:@"Вернуть значения по умолчанию (реклама и водяной знак выключены)" symbol:@"arrow.counterclockwise" action:^{
            [weakSelf confirmReset];
        }],
    ]]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Экспортируются только настройки Femboytt. Личные данные TikTok, аккаунт и кэш не затрагиваются."]];
}

- (NSDictionary *)settingsDictionary {
    NSMutableDictionary *out = [NSMutableDictionary dictionary];
    NSDictionary *all = [[NSUserDefaults standardUserDefaults] dictionaryRepresentation];
    for (NSString *key in all.allKeys) {
        if ([key hasPrefix:@"femboytt."]) out[key] = all[key];
    }
    return out;
}

- (void)exportSettings {
    NSDictionary *dict = [self settingsDictionary];
    NSError *error = nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:dict options:NSJSONWritingPrettyPrinted error:&error];
    if (error || !data) {
        FBAlert(@"Ошибка экспорта", error.localizedDescription ?: @"Не удалось сохранить настройки");
        return;
    }
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    UIPasteboard.generalPasteboard.string = text;
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"Femboytt-backup.json"];
    [data writeToFile:path atomically:YES];
    UIActivityViewController *share = [[UIActivityViewController alloc]
        initWithActivityItems:@[[NSURL fileURLWithPath:path], text] applicationActivities:nil];
    if (share.popoverPresentationController) {
        share.popoverPresentationController.sourceView = self.view;
        share.popoverPresentationController.sourceRect = CGRectMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2, 1, 1);
    }
    [self presentViewController:share animated:YES completion:nil];
}

- (void)importSettings {
    NSString *text = UIPasteboard.generalPasteboard.string;
    if (text.length == 0) {
        FBAlert(@"Буфер пуст", @"Скопируй JSON из экспорта или резервной копии, затем повтори импорт.");
        return;
    }
    NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
    id parsed = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
    if (![parsed isKindOfClass:[NSDictionary class]]) {
        FBAlert(@"Ошибка импорта", @"В буфере обмена нет корректного JSON настроек Femboytt.");
        return;
    }
    NSInteger count = 0;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    for (id key in (NSDictionary *)parsed) {
        if (![key isKindOfClass:[NSString class]] || ![key hasPrefix:@"femboytt."]) continue;
        [defaults setObject:((NSDictionary *)parsed)[key] forKey:key];
        count++;
    }
    [defaults synchronize];
    FBApplyPerformance(FBPerfOn());
    if (FBBoolGhost()) FBSetUIHidden(YES);
    [self rebuild];
    FBAlert(@"Готово", [NSString stringWithFormat:@"Импортировано настроек: %ld", (long)count]);
}

- (void)confirmReset {
    __weak typeof(self) weakSelf = self;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Сбросить настройки?"
                                                                   message:@"Все настройки Femboytt вернутся к значениям по умолчанию."
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Сбросить" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *a) {
        FBResetSettings();
        [[UIApplication sharedApplication] setAlternateIconName:nil completionHandler:^(__unused NSError *error) {}];
        FBApplyPerformance(YES);
        [weakSelf rebuild];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)buildAbout {
    __weak typeof(self) weakSelf = self;
    NSString *ios = UIDevice.currentDevice.systemVersion;
    [self.stack addArrangedSubview:[self sectionLabel:@"Femboytt для iOS"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self infoRow:@"Версия мода" value:[NSString stringWithFormat:@"%@ (Beta)", kFBVersion]],
        [self divider],
        [self infoRow:@"База TikTok" value:kFBTikTokVersion],
        [self divider],
        [self infoRow:@"Устройство" value:[NSString stringWithFormat:@"%@ · iOS %@", UIDevice.currentDevice.model, ios]],
        [self divider],
        [self infoRow:@"Автор" value:@"@glock_tech1"],
    ]]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self actionRow:@"Открыть релизы на GitHub" subtitle:@"github.com/noobwin1488-ux/glocktok-badges/releases" symbol:@"link" action:^{
            NSURL *url = [NSURL URLWithString:@"https://github.com/noobwin1488-ux/glocktok-badges/releases"];
            if (url) [UIApplication.sharedApplication openURL:url options:@{} completionHandler:nil];
        }],
    ]]];
    [self.stack addArrangedSubview:[self sectionLabel:@"Только в Android-версии"]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Бейджи, рамки и подарки, Tcoins, кастомные шрифты и темы, значки профиля, подписи и серии, ИИ-помощник, спонсор-блок, плагины, скрытие вкладок «Друзья/Подписки», очистка ссылок, вибрация в ритм и расширенные жесты пока недоступны на iOS: для них нужны хуки в нативные классы TikTok, которых нет в Android-сборке."]];
    (void)weakSelf;
}

- (UIView *)infoRow:(NSString *)title value:(NSString *)value {
    UILabel *left = [[UILabel alloc] init];
    left.text = title;
    left.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    left.textColor = FBTextColor();
    UILabel *right = [[UILabel alloc] init];
    right.text = value;
    right.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    right.textColor = FBSubColor();
    right.textAlignment = NSTextAlignmentRight;
    right.numberOfLines = 0;
    [left setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [right setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[left, right]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    row.spacing = 12;
    row.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *wrap = [[UIView alloc] init];
    [wrap addSubview:row];
    [NSLayoutConstraint activateConstraints:@[
        [row.topAnchor constraintEqualToAnchor:wrap.topAnchor constant:13],
        [row.bottomAnchor constraintEqualToAnchor:wrap.bottomAnchor constant:-13],
        [row.leadingAnchor constraintEqualToAnchor:wrap.leadingAnchor],
        [row.trailingAnchor constraintEqualToAnchor:wrap.trailingAnchor],
    ]];
    return wrap;
}

- (void)buildDiagnostics {
    [self.stack addArrangedSubview:[self sectionLabel:@"Отчёт"]];
    UITextView *text = [[UITextView alloc] init];
    text.text = FBDiagnosticsText();
    text.editable = NO;
    text.scrollEnabled = NO;
    text.backgroundColor = FBCardColor();
    text.textColor = FBTextColor();
    text.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightRegular];
    text.layer.cornerRadius = 20;
    text.layer.cornerCurve = kCACornerCurveContinuous;
    text.textContainerInset = UIEdgeInsetsMake(14, 12, 14, 12);
    [self.stack addArrangedSubview:text];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self actionRow:@"Скопировать отчёт" subtitle:@"Пригодится для багрепорта" symbol:@"doc.on.doc" action:^{
            UIPasteboard.generalPasteboard.string = text.text;
            FBAlert(@"Скопировано", @"Отчёт диагностики в буфере обмена.");
        }],
    ]]];
}

- (void)buildUpdate {
    __weak typeof(self) weakSelf = self;
    UILabel *status = [[UILabel alloc] init];
    status.text = [NSString stringWithFormat:@"Установлена версия %@ (Beta).", kFBVersion];
    status.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    status.textColor = FBTextColor();
    status.numberOfLines = 0;
    status.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *statusWrap = [[UIView alloc] init];
    [statusWrap addSubview:status];
    [NSLayoutConstraint activateConstraints:@[
        [status.topAnchor constraintEqualToAnchor:statusWrap.topAnchor constant:12],
        [status.bottomAnchor constraintEqualToAnchor:statusWrap.bottomAnchor constant:-12],
        [status.leadingAnchor constraintEqualToAnchor:statusWrap.leadingAnchor constant:2],
        [status.trailingAnchor constraintEqualToAnchor:statusWrap.trailingAnchor constant:-2],
    ]];
    _updateStatusLabel = status;
    [self.stack addArrangedSubview:[self sectionLabel:@"Обновления"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self actionRow:@"Проверить обновления" subtitle:@"Сверка с ios.json на GitHub" symbol:@"arrow.triangle.2.circlepath" action:^{
            [weakSelf checkUpdates];
        }],
        [self divider],
        statusWrap,
    ]]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Проверка идёт по публичному манифесту релизов. IPA устанавливается через AltStore, ESign, Sideloadly или TrollStore."]];
}

- (void)checkUpdates {
    UILabel *label = _updateStatusLabel;
    if (label) label.text = @"Проверяем обновления…";
    NSURL *url = [NSURL URLWithString:@"https://raw.githubusercontent.com/noobwin1488-ux/glocktok-badges/main/ios.json"];
    __weak typeof(self) weakSelf = self;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url
        completionHandler:^(NSData *data, __unused NSURLResponse *response, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            FemboyttSettingsVC *strong = weakSelf;
            if (!strong) return;
            UILabel *status = strong.updateStatusLabel;
            if (error || !data) {
                if (status) status.text = [NSString stringWithFormat:@"Не удалось проверить: %@", error.localizedDescription ?: @"нет сети"];
                return;
            }
            id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            if (![parsed isKindOfClass:[NSDictionary class]]) {
                if (status) status.text = @"Сервер вернул некорректный ответ.";
                return;
            }
            NSString *version = [parsed[@"version"] isKindOfClass:[NSString class]] ? parsed[@"version"] : @"";
            NSString *download = [parsed[@"url"] isKindOfClass:[NSString class]] ? parsed[@"url"] : @"";
            strong.latestVersion = version;
            strong.latestURL = download;
            if (version.length == 0) {
                if (status) status.text = @"В манифесте нет номера версии.";
            } else if ([version compare:kFBVersion options:NSNumericSearch] == NSOrderedDescending) {
                if (status) status.text = [NSString stringWithFormat:@"Доступна версия %@. Нажми «Скачать обновление».", version];
                NSString *notes = [parsed[@"notes"] isKindOfClass:[NSString class]] ? parsed[@"notes"] : nil;
                UIAlertController *alert = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"Доступно обновление %@", version]
                                                                               message:notes ?: @"Открыть страницу загрузки?"
                                                                        preferredStyle:UIAlertControllerStyleAlert];
                [alert addAction:[UIAlertAction actionWithTitle:@"Позже" style:UIAlertActionStyleCancel handler:nil]];
                if (download.length > 0) {
                    [alert addAction:[UIAlertAction actionWithTitle:@"Скачать" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
                        NSURL *u = [NSURL URLWithString:download];
                        if (u) [UIApplication.sharedApplication openURL:u options:@{} completionHandler:nil];
                    }]];
                }
                [strong presentViewController:alert animated:YES completion:nil];
            } else {
                if (status) status.text = [NSString stringWithFormat:@"Установлена последняя версия (%@).", kFBVersion];
            }
        });
    }];
    [task resume];
}

- (void)rebuild {
    for (UIView *view in self.stack.arrangedSubviews.copy) {
        [self.stack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    self.title = [self pageTitle];
    self.view.backgroundColor = FBBgColor();
    if ([self.page isEqualToString:@"root"]) [self buildRoot];
    else if ([self.page isEqualToString:@"all"]) [self buildAll];
    else if ([self.page isEqualToString:@"appearance"]) [self buildAppearance];
    else if ([self.page isEqualToString:@"icon"]) [self buildIcon];
    else if ([self.page isEqualToString:@"feed"]) [self buildFeed];
    else if ([self.page isEqualToString:@"speed"]) [self buildSpeed];
    else if ([self.page isEqualToString:@"downloads"]) [self buildDownloads];
    else if ([self.page isEqualToString:@"region"]) [self buildRegion];
    else if ([self.page isEqualToString:@"backup"]) [self buildBackup];
    else if ([self.page isEqualToString:@"about"]) [self buildAbout];
    else if ([self.page isEqualToString:@"diagnostics"]) [self buildDiagnostics];
    else if ([self.page isEqualToString:@"update"]) [self buildUpdate];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (self.isViewLoaded && self.stack) [self rebuild];
}

@end

static void FBShowSettings(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *top = FBTopViewController();
        if (!top || [top isKindOfClass:[FemboyttSettingsVC class]] ||
            ([top isKindOfClass:[UINavigationController class]] &&
             [((UINavigationController *)top).topViewController isKindOfClass:[FemboyttSettingsVC class]])) {
            return;
        }
        FemboyttSettingsVC *settings = [[FemboyttSettingsVC alloc] init];
        settings.page = @"root";
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:settings];
        nav.modalPresentationStyle = UIModalPresentationPageSheet;
        if (@available(iOS 15.0, *)) {
            UISheetPresentationController *sheet = nav.sheetPresentationController;
            sheet.detents = @[[UISheetPresentationControllerDetent mediumDetent],
                              [UISheetPresentationControllerDetent largeDetent]];
            sheet.prefersGrabberVisible = YES;
            sheet.preferredCornerRadius = 28;
        }
        [top presentViewController:nav animated:YES completion:nil];
    });
}
#pragma mark - Floating button

@interface FBFabPanTarget : NSObject
@property (nonatomic, weak) UIButton *button;
- (void)handlePan:(UIPanGestureRecognizer *)gesture;
@end

@implementation FBFabPanTarget
- (void)handlePan:(UIPanGestureRecognizer *)gesture {
    UIView *view = gesture.view;
    UIView *parent = view.superview;
    if (!view || !parent) return;
    CGPoint translation = [gesture translationInView:parent];
    CGPoint center = CGPointMake(view.center.x + translation.x, view.center.y + translation.y);
    CGFloat halfW = view.bounds.size.width / 2.0;
    CGFloat halfH = view.bounds.size.height / 2.0;
    CGFloat topInset = parent.safeAreaInsets.top + 8.0;
    center.x = MAX(halfW + 6.0, MIN(parent.bounds.size.width - halfW - 6.0, center.x));
    center.y = MAX(halfH + topInset, MIN(parent.bounds.size.height - halfH - 12.0, center.y));
    view.center = center;
    [gesture setTranslation:CGPointZero inView:parent];
    if (gesture.state == UIGestureRecognizerStateEnded) {
        FBWriteFloat(kFBFabX, (float)center.x);
        FBWriteFloat(kFBFabY, (float)center.y);
    }
}
@end

static FBFabPanTarget *FBPanTarget = nil;

static void FBInstallFabIfNeeded(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *window = FBKeyWindow();
        if (!window) return;
        UIButton *existing = (UIButton *)[window viewWithTag:kFBFabTag];
        if (existing) {
            FBFabButton = existing;
            return;
        }
        UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
        button.tag = kFBFabTag;
        CGFloat size = 46.0;
        CGFloat savedX = FBReadFloat(kFBFabX, 0);
        CGFloat savedY = FBReadFloat(kFBFabY, 0);
        CGFloat defaultX = window.bounds.size.width - size - 10.0;
        CGFloat defaultY = window.safeAreaInsets.top + 64.0;
        if (savedX > 0 && savedY > 0 && savedX <= window.bounds.size.width &&
            savedY <= window.bounds.size.height) {
            button.center = CGPointMake(savedX, savedY);
        } else {
            button.center = CGPointMake(defaultX + size / 2.0, defaultY + size / 2.0);
        }
        button.bounds = CGRectMake(0, 0, size, size);
        button.layer.cornerRadius = size / 2.0;
        button.clipsToBounds = YES;
        button.backgroundColor = [UIColor colorWithRed:0.72 green:0.42 blue:1.0 alpha:1.0];
        button.layer.shadowColor = UIColor.blackColor.CGColor;
        button.layer.shadowOpacity = 0.25;
        button.layer.shadowRadius = 6.0;
        button.layer.shadowOffset = CGSizeMake(0, 2);
        UIImage *icon = FBIconImage();
        if (icon) {
            [button setImage:icon forState:UIControlStateNormal];
            button.imageView.contentMode = UIViewContentModeScaleAspectFill;
            if (![[NSBundle mainBundle] pathForResource:@"FemboyttIconBig" ofType:@"png"]) {
                button.tintColor = UIColor.whiteColor;
            }
        }
        [button addAction:[UIAction actionWithHandler:^(UIAction *action) {
            FBShowSettings();
        }] forControlEvents:UIControlEventTouchUpInside];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] init];
        if (!FBPanTarget) FBPanTarget = [[FBFabPanTarget alloc] init];
        FBPanTarget.button = button;
        [pan addTarget:FBPanTarget action:@selector(handlePan:)];
        [button addGestureRecognizer:pan];

        [window addSubview:button];
        FBFabButton = button;
    });
}

#pragma mark - Swizzle hooks

static FBHookSlot fb_slot_isAds;
static FBHookSlot fb_slot_progressDraggable;
static FBHookSlot fb_slot_progressVisible;
static FBHookSlot fb_slot_interactionViewDidLoad;
static FBHookSlot fb_slot_interactionSetModel;
static FBHookSlot fb_slot_feedViewDidLoad;
static FBHookSlot fb_slot_loop1;
static FBHookSlot fb_slot_loop2;
static FBHookSlot fb_slot_loop3;
static FBHookSlot fb_slot_mcc;
static FBHookSlot fb_slot_mnc;
static FBHookSlot fb_slot_iso;
static FBHookSlot fb_slot_setRate;
static FBHookSlot fb_slot_play;

static NSString *FBDiagnosticsText(void) {
    NSBundle *bundle = [NSBundle mainBundle];
    NSString *tiktokVersion = [bundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: kFBTikTokVersion;
    NSMutableString *text = [NSMutableString string];
    [text appendFormat:@"Femboytt %@ (Beta) для iOS\n", kFBVersion];
    [text appendFormat:@"TikTok: %@\niOS: %@\nУстройство: %@\n", tiktokVersion, UIDevice.currentDevice.systemVersion, UIDevice.currentDevice.model];
    [text appendFormat:@"Значок: %@\n", FBCurrentIconLabel()];
    [text appendFormat:@"Регион: %@ (%@/%@/%@)\n", FBRegionOn() ? @"вкл" : @"выкл", FBReadString(kFBMcc, @""), FBReadString(kFBMnc, @""), FBReadString(kFBIso, @"")];
    [text appendFormat:@"Скорость: %@ (%.2f×)\n", FBSpeedOn() ? @"вкл" : @"выкл", FBSpeedValue()];
    [text appendFormat:@"Производительность: %@\nПризрак: %@\n", FBPerfOn() ? @"вкл" : @"выкл", FBBoolGhost() ? @"вкл" : @"выкл"];
    [text appendString:@"\nХуки:\n"];
    [text appendFormat:@"  AWEAwemeModel.isAds: %@\n", fb_slot_isAds.done ? @"да" : @"нет"];
    [text appendFormat:@"  progressBar: %@\n", fb_slot_progressDraggable.done ? @"да" : @"нет"];
    [text appendFormat:@"  AWEPlayInteractionViewController: %@\n", fb_slot_interactionViewDidLoad.done ? @"да" : @"нет"];
    [text appendFormat:@"  AWEFeedContainerViewController: %@\n", fb_slot_feedViewDidLoad.done ? @"да" : @"нет"];
    [text appendFormat:@"  loop/autoplay: %d/%d/%d\n", fb_slot_loop1.done, fb_slot_loop2.done, fb_slot_loop3.done];
    [text appendFormat:@"  CTCarrier: %d/%d/%d\n", fb_slot_mcc.done, fb_slot_mnc.done, fb_slot_iso.done];
    [text appendFormat:@"  AVPlayer: %d/%d\n", fb_slot_setRate.done, fb_slot_play.done];
    return text;
}


static BOOL FBIsAds(id self, SEL _cmd) {
    if (FBNoAds()) return NO;
    if (!fb_slot_isAds.original) return NO;
    return ((BOOL (*)(id, SEL))fb_slot_isAds.original)(self, _cmd);
}

static BOOL FBProgressDraggable(id self, SEL _cmd) {
    if (FBProgressOn()) return YES;
    if (!fb_slot_progressDraggable.original) return NO;
    return ((BOOL (*)(id, SEL))fb_slot_progressDraggable.original)(self, _cmd);
}

static BOOL FBProgressVisible(id self, SEL _cmd) {
    if (FBProgressOn()) return YES;
    if (!fb_slot_progressVisible.original) return NO;
    return ((BOOL (*)(id, SEL))fb_slot_progressVisible.original)(self, _cmd);
}

static void FBInteractionViewDidLoad(id self, SEL _cmd) {
    if (fb_slot_interactionViewDidLoad.original) {
        ((void (*)(id, SEL))fb_slot_interactionViewDidLoad.original)(self, _cmd);
    }
    UIViewController *vc = (UIViewController *)self;
    UIView *view = vc.view;
    if (!view) return;
    if (FBDownloadOn() && ![view viewWithTag:kFBDownloadTag]) {
        UIButton *button = FBOverlayButton(@"square.and.arrow.down", kFBDownloadTag);
        __weak UIViewController *weakVC = vc;
        [button addAction:[UIAction actionWithHandler:^(UIAction *action) {
            FBDownloadCurrentVideo(weakVC);
        }] forControlEvents:UIControlEventTouchUpInside];
        [view addSubview:button];
        [NSLayoutConstraint activateConstraints:@[
            [button.trailingAnchor constraintEqualToAnchor:view.safeAreaLayoutGuide.trailingAnchor constant:-10],
            [button.topAnchor constraintEqualToAnchor:view.safeAreaLayoutGuide.topAnchor constant:132],
            [button.widthAnchor constraintEqualToConstant:40],
            [button.heightAnchor constraintEqualToConstant:40],
        ]];
    }
    if (FBHideUIOn() && ![view viewWithTag:kFBHideTag]) {
        UIButton *button = FBOverlayButton(@"eye.slash.fill", kFBHideTag);
        [button addAction:[UIAction actionWithHandler:^(UIAction *action) {
            FBToggleUI();
        }] forControlEvents:UIControlEventTouchUpInside];
        [view addSubview:button];
        [NSLayoutConstraint activateConstraints:@[
            [button.trailingAnchor constraintEqualToAnchor:view.safeAreaLayoutGuide.trailingAnchor constant:-10],
            [button.topAnchor constraintEqualToAnchor:view.safeAreaLayoutGuide.topAnchor constant:180],
            [button.widthAnchor constraintEqualToConstant:40],
            [button.heightAnchor constraintEqualToConstant:40],
        ]];
    }
}

static void FBInteractionSetModel(id self, SEL _cmd, id model) {
    if (fb_slot_interactionSetModel.original) {
        ((void (*)(id, SEL, id))fb_slot_interactionSetModel.original)(self, _cmd, model);
    }
}

static void FBFeedViewDidLoad(id self, SEL _cmd) {
    if ([self isKindOfClass:[UIViewController class]]) FBFeedContainerVC = (UIViewController *)self;
    if (fb_slot_feedViewDidLoad.original) {
        ((void (*)(id, SEL))fb_slot_feedViewDidLoad.original)(self, _cmd);
    }
}

static BOOL FBScrollToNextFrom(id playerObject) {
    id container = FBValue(playerObject, @"container");
    UIViewController *vc = nil;
    if ([container isKindOfClass:[UIViewController class]]) {
        vc = (UIViewController *)container;
    }
    id current = container;
    for (int i = 0; i < 8 && current && !vc; i++) {
        if ([current isKindOfClass:[UIViewController class]]) {
            vc = (UIViewController *)current;
            break;
        }
        current = FBValue(current, @"parentViewController");
    }
    UIViewController *candidate = vc;
    if (!candidate) candidate = FBFeedContainerVC;
    for (int i = 0; i < 10 && candidate; i++) {
        if (FBResponds(candidate, @"scrollToNextVideo")) {
            FBVoidCall(candidate, @"scrollToNextVideo");
            return YES;
        }
        if (FBResponds(candidate, @"scrollToNextVideoAnimated")) {
            FBVoidCall(candidate, @"scrollToNextVideoAnimated");
            return YES;
        }
        candidate = candidate.parentViewController;
    }
    return NO;
}

static void FBHandleLoop(id self, SEL _cmd, id arg, FBHookSlot *slot) {
    if (FBAutoplayOn()) {
        if (FBScrollToNextFrom(self)) return;
        [[NSNotificationCenter defaultCenter] postNotificationName:@"AWEAwemeScrollToNextVideoNotification"
                                                            object:nil];
    }
    if (slot && slot->original) {
        ((void (*)(id, SEL, id))slot->original)(self, _cmd, arg);
    }
}

static void FBLoop1(id self, SEL _cmd, id arg) { FBHandleLoop(self, _cmd, arg, &fb_slot_loop1); }
static void FBLoop2(id self, SEL _cmd, id arg) { FBHandleLoop(self, _cmd, arg, &fb_slot_loop2); }
static void FBLoop3(id self, SEL _cmd, id arg) { FBHandleLoop(self, _cmd, arg, &fb_slot_loop3); }

static NSString *FBHookString(NSString *key, id self, SEL _cmd, FBHookSlot *slot) {
    if (FBRegionOn()) {
        NSString *value = [FBReadString(key, @"") stringByTrimmingCharactersInSet:
                           [NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (value.length > 0) return value;
    }
    if (slot && slot->original) {
        return ((NSString *(*)(id, SEL))slot->original)(self, _cmd);
    }
    return nil;
}

static NSString *FBMobileCountryCode(id self, SEL _cmd) {
    return FBHookString(kFBMcc, self, _cmd, &fb_slot_mcc);
}

static NSString *FBMobileNetworkCode(id self, SEL _cmd) {
    return FBHookString(kFBMnc, self, _cmd, &fb_slot_mnc);
}

static NSString *FBISOCountryCode(id self, SEL _cmd) {
    return FBHookString(kFBIso, self, _cmd, &fb_slot_iso);
}

static void FBSetRate(id self, SEL _cmd, float rate) {
    if (FBSpeedOn() && fabsf(rate - 1.0f) < 0.001f) {
        rate = FBSpeedValue();
    }
    if (fb_slot_setRate.original) {
        ((void (*)(id, SEL, float))fb_slot_setRate.original)(self, _cmd, rate);
    }
}

static void FBPlay(id self, SEL _cmd) {
    if (fb_slot_play.original) {
        ((void (*)(id, SEL))fb_slot_play.original)(self, _cmd);
    }
    if (FBSpeedOn()) {
        float speed = FBSpeedValue();
        if (fabsf(speed - 1.0f) > 0.001f) {
            SEL setRate = NSSelectorFromString(@"setRate:");
            if ([self respondsToSelector:setRate]) {
                IMP imp = [self methodForSelector:setRate];
                if (imp) ((void (*)(id, SEL, float))imp)(self, setRate, speed);
            }
        }
    }
}

static void FBInstallHooks(void) {
    Class aweme = NSClassFromString(@"AWEAwemeModel");
    FBHook(aweme, NSSelectorFromString(@"isAds"), (IMP)FBIsAds, &fb_slot_isAds);
    FBHook(aweme, NSSelectorFromString(@"progressBarDraggable"), (IMP)FBProgressDraggable, &fb_slot_progressDraggable);
    FBHook(aweme, NSSelectorFromString(@"progressBarVisible"), (IMP)FBProgressVisible, &fb_slot_progressVisible);

    Class interaction = NSClassFromString(@"AWEPlayInteractionViewController");
    FBHook(interaction, NSSelectorFromString(@"viewDidLoad"), (IMP)FBInteractionViewDidLoad, &fb_slot_interactionViewDidLoad);
    FBHook(interaction, NSSelectorFromString(@"setModel:"), (IMP)FBInteractionSetModel, &fb_slot_interactionSetModel);

    Class feed = NSClassFromString(@"AWEFeedContainerViewController");
    FBHook(feed, NSSelectorFromString(@"viewDidLoad"), (IMP)FBFeedViewDidLoad, &fb_slot_feedViewDidLoad);

    Class player1 = NSClassFromString(@"AWEPlayVideoPlayerController");
    FBHook(player1, NSSelectorFromString(@"playerWillLoopPlaying:"), (IMP)FBLoop1, &fb_slot_loop1);
    Class player2 = NSClassFromString(@"TTKFeedAutoScrollModeComponent");
    FBHook(player2, NSSelectorFromString(@"playerWillLoopPlay:"), (IMP)FBLoop2, &fb_slot_loop2);
    Class player3 = NSClassFromString(@"AWEAwemeDisplayPlayerController");
    FBHook(player3, NSSelectorFromString(@"playerWillLoopPlaying:"), (IMP)FBLoop3, &fb_slot_loop3);

    Class carrier = NSClassFromString(@"CTCarrier");
    FBHook(carrier, NSSelectorFromString(@"mobileCountryCode"), (IMP)FBMobileCountryCode, &fb_slot_mcc);
    FBHook(carrier, NSSelectorFromString(@"mobileNetworkCode"), (IMP)FBMobileNetworkCode, &fb_slot_mnc);
    FBHook(carrier, NSSelectorFromString(@"isoCountryCode"), (IMP)FBISOCountryCode, &fb_slot_iso);

    Class avPlayer = NSClassFromString(@"AVPlayer");
    FBHook(avPlayer, NSSelectorFromString(@"setRate:"), (IMP)FBSetRate, &fb_slot_setRate);
    FBHook(avPlayer, NSSelectorFromString(@"play"), (IMP)FBPlay, &fb_slot_play);

    NSLog(@"[Femboytt] hooks: aweme=%d interaction=%d feed=%d players=%d/%d/%d carrier=%d/%d/%d avplayer=%d/%d",
          fb_slot_isAds.done, fb_slot_interactionViewDidLoad.done, fb_slot_feedViewDidLoad.done,
          fb_slot_loop1.done, fb_slot_loop2.done, fb_slot_loop3.done,
          fb_slot_mcc.done, fb_slot_mnc.done, fb_slot_iso.done,
          fb_slot_setRate.done, fb_slot_play.done);
}

static id FBWindowObserver = nil;
static id FBAppObserver = nil;

__attribute__((constructor))
static void FemboyttInit(void) {
    @autoreleasepool {
        FBInstallHooks();
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        FBInstallHooks();
        FBInstallFabIfNeeded();
        FBWindowObserver = [[NSNotificationCenter defaultCenter]
            addObserverForName:UIWindowDidBecomeKeyNotification
                        object:nil
                         queue:[NSOperationQueue mainQueue]
                    usingBlock:^(__unused NSNotification *note) {
                        FBInstallFabIfNeeded();
                    }];
        FBAppObserver = [[NSNotificationCenter defaultCenter]
            addObserverForName:UIApplicationDidBecomeActiveNotification
                        object:nil
                         queue:[NSOperationQueue mainQueue]
                    usingBlock:^(__unused NSNotification *note) {
                        FBInstallFabIfNeeded();
                    }];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ FBInstallFabIfNeeded(); });
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.5 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ FBInstallFabIfNeeded(); });
    });
}
