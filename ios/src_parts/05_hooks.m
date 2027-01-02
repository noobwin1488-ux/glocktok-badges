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
    [text appendFormat:@"  UILabel text/attr: %d/%d\n", fb_slot_labelSetText.done, fb_slot_labelSetAttr.done];
    [text appendFormat:@"  UIImageView image: %d\n", fb_slot_imageSetImage.done];
    [text appendFormat:@"  Бейджи: %ld · Ники: %ld · Tcoins: %ld\n", (long)FBOwnedBadges().count, (long)FBColoredNickCount(), (long)FBCoinBalance()];
    [text appendFormat:@"  Новогодний подарок: %@\n", FBNewYearGiftClaimed() ? @"получен" : @"не получен"];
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
        FBInstallSocialHooks();
        FBLoadSocialRules();
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        FBInstallHooks();
        FBInstallSocialHooks();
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
                        FBSocialRefreshLabels();
                    }];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ FBInstallFabIfNeeded(); });
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.5 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ FBInstallFabIfNeeded(); });
    });
}
