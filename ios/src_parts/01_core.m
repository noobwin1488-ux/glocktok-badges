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

static NSString *const kFBVersion = @"0.3";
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
