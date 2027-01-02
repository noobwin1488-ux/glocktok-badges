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

#pragma mark - Settings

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

static BOOL FBReadBool(NSString *key, BOOL fallback) {
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    return value ? [value boolValue] : fallback;
}

static void FBWriteBool(NSString *key, BOOL value) {
    [[NSUserDefaults standardUserDefaults] setBool:value forKey:key];
}

static NSString *FBReadString(NSString *key, NSString *fallback) {
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    return [value isKindOfClass:[NSString class]] ? value : fallback;
}

static void FBWriteString(NSString *key, NSString *value) {
    [[NSUserDefaults standardUserDefaults] setObject:(value ?: @"") forKey:key];
}

static float FBReadFloat(NSString *key, float fallback) {
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    return value ? [value floatValue] : fallback;
}

static void FBWriteFloat(NSString *key, float value) {
    [[NSUserDefaults standardUserDefaults] setFloat:value forKey:key];
}

static inline BOOL FBNoAds(void)      { return FBReadBool(kFBNoAds, YES); }
static inline BOOL FBDownloadOn(void) { return FBReadBool(kFBDownload, YES); }
static inline BOOL FBAutoplayOn(void) { return FBReadBool(kFBAutoplay, NO); }
static inline BOOL FBProgressOn(void) { return FBReadBool(kFBProgress, YES); }
static inline BOOL FBHideUIOn(void)   { return FBReadBool(kFBHideUI, YES); }
static inline BOOL FBRegionOn(void)   { return FBReadBool(kFBRegion, NO); }
static inline BOOL FBSpeedOn(void)    { return FBReadBool(kFBSpeedOn, NO); }
static inline float FBSpeedValue(void) {
    float speed = FBReadFloat(kFBSpeed, 1.0f);
    if (speed < 0.25f) speed = 0.25f;
    if (speed > 5.0f) speed = 5.0f;
    return speed;
}

#pragma mark - Runtime hooking helpers

typedef struct {
    BOOL done;
    IMP original;
} FBHookSlot;

// Hooks an instance method. If the class inherits the method, adds an override
// to the class instead of changing the superclass implementation.
static BOOL FBHook(Class cls, SEL sel, IMP replacement, FBHookSlot *slot) {
    if (!cls || !sel || !replacement) return NO;
    if (slot && slot->done) return YES;
    Method method = class_getInstanceMethod(cls, sel);
    if (!method) return NO;
    IMP original = method_getImplementation(method);
    Class supercls = class_getSuperclass(cls);
    Method superMethod = supercls ? class_getInstanceMethod(supercls, sel) : NULL;
    if (superMethod == method) {
        if (!class_addMethod(cls, sel, replacement, method_getTypeEncoding(method))) {
            return NO;
        }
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
    @try {
        return [object valueForKey:key];
    } @catch (__unused NSException *exception) {
        return nil;
    }
}

static void FBSetValue(id object, NSString *key, id value) {
    if (!object) return;
    @try {
        [object setValue:value forKey:key];
    } @catch (__unused NSException *exception) {
    }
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
        // Some TikTok builds keep the model on the cell/controller instead.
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
                    if (success) {
                        FBAlert(@"Готово", @"Видео сохранено в Фото");
                    } else {
                        FBAlert(@"Ошибка", saveError.localizedDescription ?: @"Не удалось сохранить видео");
                    }
                }];
            }];
        }];
    [task resume];
}

static void FBToggleUI(void) {
    FBSetUIHidden(!FBUIHidden);
}

#pragma mark - Settings panel

@interface FemboyttSettingsVC : UIViewController
@end

@interface FemboyttSettingsVC ()
- (UIView *)cardWithRows:(NSArray<UIView *> *)rows;
- (UIView *)switchRow:(NSString *)title key:(NSString *)key fallback:(BOOL)fallback;
- (UITextField *)regionField:(NSString *)placeholder key:(NSString *)key;
- (void)closeTapped;
@end

@implementation FemboyttSettingsVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Femboytt";
    self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                             target:self
                             action:@selector(closeTapped)];

    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scroll];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 14;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:16],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.trailingAnchor constant:-16],
    ]];

    UILabel *header = [[UILabel alloc] init];
    header.text = @"Femboytt";
    header.font = [UIFont systemFontOfSize:28 weight:UIFontWeightBold];
    header.textAlignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:header];

    UILabel *sub = [[UILabel alloc] init];
    sub.text = @"Мод для TikTok • iOS 15+";
    sub.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    sub.textColor = [UIColor secondaryLabelColor];
    sub.textAlignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:sub];

    [stack addArrangedSubview:[self cardWithRows:@[
        [self switchRow:@"Убрать рекламу" key:kFBNoAds fallback:YES],
        [self switchRow:@"Скачивание без водяного знака" key:kFBDownload fallback:YES],
        [self switchRow:@"Полоса перемотки" key:kFBProgress fallback:YES],
        [self switchRow:@"Кнопка «Скрыть интерфейс»" key:kFBHideUI fallback:YES],
        [self switchRow:@"Автопереход к следующему видео" key:kFBAutoplay fallback:NO],
    ]]];

    UILabel *speedTitle = [[UILabel alloc] init];
    speedTitle.text = @"Скорость видео (0.25–5.00)";
    speedTitle.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];

    UILabel *speedValue = [[UILabel alloc] init];
    speedValue.font = [UIFont monospacedDigitSystemFontOfSize:15 weight:UIFontWeightSemibold];
    speedValue.textColor = [UIColor systemPinkColor];
    float currentSpeed = roundf(FBSpeedValue() / 0.05f) * 0.05f;
    speedValue.text = [NSString stringWithFormat:@"%.2fx", currentSpeed];

    UIStackView *speedLabels = [[UIStackView alloc] initWithArrangedSubviews:@[speedTitle, speedValue]];
    speedLabels.axis = UILayoutConstraintAxisHorizontal;
    speedLabels.distribution = UIStackViewDistributionEqualSpacing;
    speedLabels.alignment = UIStackViewAlignmentCenter;

    UISlider *slider = [[UISlider alloc] init];
    slider.minimumValue = 0.25f;
    slider.maximumValue = 5.0f;
    slider.value = currentSpeed;
    slider.continuous = YES;
    slider.minimumTrackTintColor = [UIColor systemPinkColor];
    __weak UISlider *weakSlider = slider;
    __weak UILabel *weakValue = speedValue;
    [slider addAction:[UIAction actionWithHandler:^(UIAction *action) {
        float value = roundf(weakSlider.value / 0.05f) * 0.05f;
        if (value < 0.25f) value = 0.25f;
        if (value > 5.0f) value = 5.0f;
        weakSlider.value = value;
        weakValue.text = [NSString stringWithFormat:@"%.2fx", value];
        FBWriteFloat(kFBSpeed, value);
    }] forControlEvents:UIControlEventValueChanged];

    UIStackView *speedStack = [[UIStackView alloc] initWithArrangedSubviews:@[
        [self switchRow:@"Включить скорость" key:kFBSpeedOn fallback:NO],
        speedLabels,
        slider,
    ]];
    speedStack.axis = UILayoutConstraintAxisVertical;
    speedStack.spacing = 8;
    [stack addArrangedSubview:[self cardWithRows:@[speedStack]]];

    UILabel *regionTitle = [[UILabel alloc] init];
    regionTitle.text = @"Регион (MCC / MNC / ISO)";
    regionTitle.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];

    UITextField *mcc = [self regionField:@"MCC (например 310)" key:kFBMcc];
    UITextField *mnc = [self regionField:@"MNC (например 260)" key:kFBMnc];
    UITextField *iso = [self regionField:@"ISO (например US)" key:kFBIso];

    UIStackView *regionFields = [[UIStackView alloc] initWithArrangedSubviews:@[mcc, mnc, iso]];
    regionFields.axis = UILayoutConstraintAxisHorizontal;
    regionFields.spacing = 6;
    regionFields.distribution = UIStackViewDistributionFillEqually;

    UIStackView *regionStack = [[UIStackView alloc] initWithArrangedSubviews:@[
        [self switchRow:@"Сменить регион" key:kFBRegion fallback:NO],
        regionTitle,
        regionFields,
    ]];
    regionStack.axis = UILayoutConstraintAxisVertical;
    regionStack.spacing = 8;
    [stack addArrangedSubview:[self cardWithRows:@[regionStack]]];

    UILabel *note = [[UILabel alloc] init];
    note.text = @"Настройки сохраняются сразу. Скорость и регион применяются после перезапуска видео или приложения.";
    note.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    note.textColor = [UIColor secondaryLabelColor];
    note.numberOfLines = 0;
    note.textAlignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:note];
}

- (UIView *)cardWithRows:(NSArray<UIView *> *)rows {
    UIStackView *inner = [[UIStackView alloc] initWithArrangedSubviews:rows];
    inner.axis = UILayoutConstraintAxisVertical;
    inner.spacing = 10;
    inner.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *card = [[UIView alloc] init];
    card.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
    card.layer.cornerRadius = 14;
    [card addSubview:inner];
    [NSLayoutConstraint activateConstraints:@[
        [inner.topAnchor constraintEqualToAnchor:card.topAnchor constant:12],
        [inner.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],
        [inner.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],
        [inner.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-12],
    ]];
    return card;
}

- (UIView *)switchRow:(NSString *)title key:(NSString *)key fallback:(BOOL)fallback {
    UILabel *label = [[UILabel alloc] init];
    label.text = title;
    label.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    label.numberOfLines = 0;

    UISwitch *toggle = [[UISwitch alloc] init];
    toggle.on = FBReadBool(key, fallback);
    __weak UISwitch *weakToggle = toggle;
    [toggle addAction:[UIAction actionWithHandler:^(UIAction *action) {
        FBWriteBool(key, weakToggle.isOn);
    }] forControlEvents:UIControlEventValueChanged];

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[label, toggle]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    row.spacing = 10;
    [label setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    return row;
}

- (UITextField *)regionField:(NSString *)placeholder key:(NSString *)key {
    UITextField *field = [[UITextField alloc] init];
    field.placeholder = placeholder;
    field.text = FBReadString(key, @"");
    field.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
    field.borderStyle = UITextBorderStyleRoundedRect;
    field.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.clearButtonMode = UITextFieldViewModeWhileEditing;
    NSLayoutConstraint *height = [field.heightAnchor constraintEqualToConstant:36];
    height.active = YES;
    [field addAction:[UIAction actionWithHandler:^(UIAction *action) {
        UITextField *field = (UITextField *)action.sender;
        FBWriteString(key, field.text ?: @"");
    }] forControlEvents:UIControlEventEditingChanged];
    return field;
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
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
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:settings];
        nav.modalPresentationStyle = UIModalPresentationPageSheet;
        if (@available(iOS 15.0, *)) {
            UISheetPresentationController *sheet = nav.sheetPresentationController;
            sheet.detents = @[[UISheetPresentationControllerDetent mediumDetent],
                              [UISheetPresentationControllerDetent largeDetent]];
            sheet.prefersGrabberVisible = YES;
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
// build trigger 2027-01-02
