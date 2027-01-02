
#pragma mark - Social store (badges, frames, nicknames, Tcoins)

static NSString *const kStoreCoins       = @"fbstore.coins.balance";
static NSString *const kStoreDevBonus    = @"fbstore.coins.devbonus";
static NSString *const kStoreDay         = @"fbstore.coins.day";
static NSString *const kStoreDayClaim    = @"fbstore.coins.dayclaim";
static NSString *const kStoreTapCount    = @"fbstore.coins.taps";
static NSString *const kStoreTapDay      = @"fbstore.coins.tapday";
static NSString *const kStoreOwnedNicks  = @"fbstore.nicks.owned";
static NSString *const kStoreNickCurrent = @"fbstore.nicks.current";
static NSString *const kStoreOwnedFrames = @"fbstore.frames.owned";
static NSString *const kStoreFrameWorn   = @"fbstore.frames.worn";
static NSString *const kStoreOwnedBadges = @"fbstore.badges.owned";
static NSString *const kStoreBadgeSel    = @"fbstore.badges.selected";
static NSString *const kStoreNewYearGift = @"fbstore.newyear.gift";
static NSString *const kStoreSocialRules = @"fbstore.social.rules";
static NSString *const kFBMyHandleKey    = @"femboytt.me.handle";
static NSString *const kFBMyNameKey      = @"femboytt.me.name";
static NSString *const kStoreGiftHandles = @"fbstore.newyear.handles";

static NSString *const kFBSocialChanged  = @"FemboyttSocialChanged";
static NSString *const kFBNickStyledAttr = @"FBNickStyled";

@class FBProfileTapTarget;
static void FBSocialWalkView(UIView *view);
static void FBInstallSocialHooks(void);
static void FBEnsureNickAnimator(void);
static void FBSocialRefreshLabels(void);

static NSString *FBDevUIDString(void) { return @"7713580848604677133"; }

static NSInteger FBReadInt(NSString *key, NSInteger fallback) {
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    return value ? [value integerValue] : fallback;
}
static void FBWriteInt(NSString *key, NSInteger value) {
    [[NSUserDefaults standardUserDefaults] setInteger:value forKey:key];
    [[NSUserDefaults standardUserDefaults] synchronize];
}
static NSMutableArray<NSString *> *FBReadStringArray(NSString *key) {
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    NSMutableArray *out = [NSMutableArray array];
    if ([value isKindOfClass:[NSArray class]]) {
        for (id one in (NSArray *)value) {
            if ([one isKindOfClass:[NSString class]]) [out addObject:one];
        }
    }
    return out;
}
static void FBWriteStringArray(NSString *key, NSArray<NSString *> *array) {
    [[NSUserDefaults standardUserDefaults] setObject:(array ?: @[]) forKey:key];
    [[NSUserDefaults standardUserDefaults] synchronize];
}
static NSString *FBTodayKey(void) {
    NSDateFormatter *fmt = [[NSDateFormatter alloc] init];
    fmt.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    fmt.dateFormat = @"yyyyMMdd";
    return [fmt stringFromDate:[NSDate date]];
}
static NSString *FBNormHandle(NSString *text) {
    if (![text isKindOfClass:[NSString class]]) return @"";
    NSMutableString *s = [text mutableCopy];
    [s replaceOccurrencesOfString:@"\uFFFC" withString:@"" options:0 range:NSMakeRange(0, s.length)];
    [s replaceOccurrencesOfString:@"\u2009" withString:@"" options:0 range:NSMakeRange(0, s.length)];
    NSString *trimmed = [s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    while ([trimmed hasPrefix:@"@"]) trimmed = [trimmed substringFromIndex:1];
    return trimmed.lowercaseString;
}

static void FBSocialNotify(void) {
    [[NSNotificationCenter defaultCenter] postNotificationName:kFBSocialChanged object:nil];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"FemboyttSettingsChanged" object:nil];
    FBSocialRefreshLabels();
}

static NSString *FBMyHandle(void) {
    return FBReadString(kFBMyHandleKey, @"");
}
static NSString *FBMyName(void) {
    return FBReadString(kFBMyNameKey, @"");
}
static BOOL FBIsDevHandle(NSString *handle) {
    NSString *n = FBNormHandle(handle);
    if ([n isEqualToString:@"glock_tech1"]) return YES;
    if ([n isEqualToString:FBNormHandle(@"@glock_tech1")]) return YES;
    NSDictionary *rules = [[NSUserDefaults standardUserDefaults] objectForKey:kStoreSocialRules];
    if ([rules isKindOfClass:[NSDictionary class]]) {
        for (id h in rules[@"dev_handles"]) if ([h isKindOfClass:[NSString class]] && [FBNormHandle(h) isEqualToString:n]) return YES;
        for (id h in rules[@"dev_names"]) if ([h isKindOfClass:[NSString class]] && [FBNormHandle(h) isEqualToString:n]) return YES;
    }
    return NO;
}
static BOOL FBIsInterceptorbmwHandle(NSString *handle) {
    NSString *n = FBNormHandle(handle);
    if ([n isEqualToString:@"interceptorbmw"]) return YES;
    NSDictionary *rules = [[NSUserDefaults standardUserDefaults] objectForKey:kStoreSocialRules];
    if ([rules isKindOfClass:[NSDictionary class]]) {
        for (id h in rules[@"interceptorbmw_handles"]) if ([h isKindOfClass:[NSString class]] && [FBNormHandle(h) isEqualToString:n]) return YES;
    }
    return NO;
}
static BOOL FBIsDevAccount(void) {
    return FBIsDevHandle(FBMyHandle());
}

static NSInteger FBCoinBalance(void) {
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    NSInteger balance = [d integerForKey:kStoreCoins];
    if (FBIsDevAccount() && ![d boolForKey:kStoreDevBonus]) {
        balance = MAX(balance, 1000000);
        [d setInteger:balance forKey:kStoreCoins];
        [d setBool:YES forKey:kStoreDevBonus];
        [d synchronize];
    }
    return balance;
}
static void FBAddCoins(NSInteger amount) {
    if (amount == 0) return;
    NSInteger next = MAX(0, FBCoinBalance() + amount);
    FBWriteInt(kStoreCoins, next);
}
static BOOL FBSpendCoins(NSInteger price) {
    if (price <= 0) return YES;
    if (FBCoinBalance() < price) return NO;
    FBAddCoins(-price);
    return YES;
}

// Catalog: dictionary keys id, name, price, asset, desc.
static NSArray<NSDictionary *> *FBFramesCatalog(void) {
    static NSArray *catalog;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        catalog = @[
            @{@"id": @"tu_newyear", @"name": @"Новый год", @"price": @0, @"asset": @"frame_tu_newyear.png", @"desc": @"Бесплатная новогодняя рамка"},
            @{@"id": @"tu_tuman", @"name": @"Туман", @"price": @900, @"asset": @"frame_tu_tuman.png", @"desc": @"Рамка Femboytt"},
            @{@"id": @"tu_orbita", @"name": @"Орбита", @"price": @1500, @"asset": @"frame_tu_orbita.png", @"desc": @"Рамка Femboytt"},
            @{@"id": @"tu_korona", @"name": @"Корона", @"price": @2500, @"asset": @"frame_tu_korona.png", @"desc": @"Рамка Femboytt"},
            @{@"id": @"tu_tern", @"name": @"Терн", @"price": @5000, @"asset": @"frame_tu_tern.png", @"desc": @"Лимитированная рамка"},
            @{@"id": @"tu_serebro", @"name": @"Серебро", @"price": @5000, @"asset": @"frame_tu_serebro.png", @"desc": @"Лимитированная рамка"},
            @{@"id": @"tu_cherep", @"name": @"Череп", @"price": @1, @"asset": @"frame_tu_cherep.png", @"desc": @"Единственная в своём роде"},
        ];
    });
    return catalog;
}
static NSArray<NSDictionary *> *FBBadgesCatalog(void) {
    static NSArray *catalog;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        catalog = @[
            @{@"id": @"tu_newyear", @"name": @"С Новым годом", @"price": @0, @"asset": @"badge_tu_newyear.png", @"desc": @"Новогодний бейдж Femboytt"},
            @{@"id": @"developer", @"name": @"Femboytt", @"price": @-1, @"asset": @"badge_tu_developer.png", @"desc": @"Разработчик Femboytt"},
            @{@"id": @"tu_verified", @"name": @"TumanStore", @"price": @-1, @"asset": @"badge_tu_verified.png", @"desc": @"Подтверждённый аккаунт"},
            @{@"id": @"tu_helper", @"name": @"Femboytt", @"price": @300, @"asset": @"badge_tu_helper.png", @"desc": @"Помогает развивать Femboytt"},
            @{@"id": @"tu_artist", @"name": @"Femboytt", @"price": @300, @"asset": @"badge_tu_artist.png", @"desc": @"Нарисовал иконку Femboytt"},
            @{@"id": @"tu_support", @"name": @"Femboytt", @"price": @500, @"asset": @"badge_tu_support.png", @"desc": @"Поддержал разработку Femboytt"},
        ];
    });
    return catalog;
}
static NSArray<NSDictionary *> *FBNicksCatalog(void) {
    static NSArray *catalog;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        catalog = @[
            @{@"id": @"nick_vip", @"name": @"Золотой VIP", @"price": @1200, @"shimmer": @YES, @"colors": @[@0xFFF5D76E, @0xFFFFF3C4, @0xFFF5D76E]},
            @{@"id": @"nick_red", @"name": @"Красный неон", @"price": @600, @"shimmer": @YES, @"colors": @[@0xFFFF6B6B, @0xFFFF2C55, @0xFFFF6B6B]},
            @{@"id": @"nick_cosmos", @"name": @"Фиолетовый космос", @"price": @750, @"shimmer": @YES, @"colors": @[@0xFFB388FF, @0xFFFF6EC7, @0xFFB388FF]},
            @{@"id": @"nick_rainbow", @"name": @"Радужный RGB", @"price": @1500, @"shimmer": @YES, @"colors": @[@0xFFFF5252, @0xFFFFD34D, @0xFF2EE66B, @0xFF4FC3F7, @0xFF9D4EDD, @0xFFFF5252]},
            @{@"id": @"nick_acid", @"name": @"Кислотный зелёный", @"price": @500, @"shimmer": @YES, @"colors": @[@0xFFCCFF00, @0xFF00FF66, @0xFFCCFF00]},
            @{@"id": @"nick_ice", @"name": @"Ледяной синий", @"price": @550, @"shimmer": @YES, @"colors": @[@0xFF4FC3F7, @0xFFB3E5FC, @0xFF4FC3F7]},
            @{@"id": @"nick_fire", @"name": @"Огненный градиент", @"price": @850, @"shimmer": @YES, @"colors": @[@0xFFFF5722, @0xFFFFB020, @0xFFFF5722]},
            @{@"id": @"nick_chrome", @"name": @"Тёмный хром", @"price": @700, @"shimmer": @YES, @"colors": @[@0xFFCFD8DC, @0xFF90A4AE, @0xFFCFD8DC]},
            @{@"id": @"nick_aurora", @"name": @"Аврора", @"price": @900, @"shimmer": @YES, @"colors": @[@0xFF00E5FF, @0xFF76FF03, @0xFFD500F9, @0xFF00E5FF]},
            @{@"id": @"nick_mint", @"name": @"Мятный лёд", @"price": @650, @"shimmer": @YES, @"colors": @[@0xFFB2FF59, @0xFF80DEEA, @0xFFB2FF59]},
            @{@"id": @"nick_sunset", @"name": @"Закат", @"price": @800, @"shimmer": @YES, @"colors": @[@0xFFFF7043, @0xFFFF4081, @0xFFFFC107, @0xFFFF7043]},
            @{@"id": @"nick_rosegold", @"name": @"Розовое золото", @"price": @1100, @"shimmer": @YES, @"colors": @[@0xFFFFD1DC, @0xFFFFB3C1, @0xFFF8BBD0, @0xFFFFD1DC]},
        ];
    });
    return catalog;
}
static NSDictionary *FBNickDef(NSString *nickId) {
    if (nickId.length == 0) return nil;
    for (NSDictionary *one in FBNicksCatalog()) if ([one[@"id"] isEqualToString:nickId]) return one;
    if ([nickId isEqualToString:@"nick_sky"]) return @{@"id": @"nick_sky", @"name": @"Небесно-салатовый", @"price": @-1, @"shimmer": @YES, @"colors": @[@0xFF4FC3F7, @0xFFB2FF59, @0xFF4FC3F7]};
    if ([nickId isEqualToString:@"nick_newyear"]) return @{@"id": @"nick_newyear", @"name": @"Новогодний красно-белый", @"price": @0, @"shimmer": @NO, @"colors": @[@0xFFFF2C55, @0xFFFFFFFF, @0xFFFF2C55]};
    if ([nickId isEqualToString:@"nick_lime"]) return @{@"id": @"nick_lime", @"name": @"Салатовый", @"price": @500, @"shimmer": @YES, @"colors": @[@0xFFB2FF59, @0xFF00E676, @0xFFB2FF59]};
    if ([nickId isEqualToString:@"nick_dev"]) return @{@"id": @"nick_dev", @"name": @"Разработчик", @"price": @-1, @"shimmer": @YES, @"colors": @[@0xFFFF2C55, @0xFF25D366, @0xFFFF2C55]};
    return nil;
}
static NSArray<NSNumber *> *FBNickColors(NSString *nickId) {
    NSDictionary *def = FBNickDef(nickId);
    return [def[@"colors"] isKindOfClass:[NSArray class]] ? def[@"colors"] : @[];
}

static BOOL FBNewYearGiftClaimed(void) {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kStoreNewYearGift];
}
static void FBClaimNewYearGift(void) {
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    [d setBool:YES forKey:kStoreNewYearGift];
    [d synchronize];
    NSMutableArray *badges = FBReadStringArray(kStoreOwnedBadges);
    if (![badges containsObject:@"tu_newyear"]) [badges addObject:@"tu_newyear"];
    FBWriteStringArray(kStoreOwnedBadges, badges);
    NSMutableArray *nicks = FBReadStringArray(kStoreOwnedNicks);
    if (![nicks containsObject:@"nick_newyear"]) [nicks addObject:@"nick_newyear"];
    FBWriteStringArray(kStoreOwnedNicks, nicks);
    NSMutableArray *frames = FBReadStringArray(kStoreOwnedFrames);
    if (![frames containsObject:@"tu_newyear"]) [frames addObject:@"tu_newyear"];
    FBWriteStringArray(kStoreOwnedFrames, frames);
    // Add the handle of this phone to the local gift list as well.
    NSString *mine = FBNormHandle(FBMyHandle());
    if (mine.length > 0) {
        NSMutableArray *handles = FBReadStringArray(kStoreGiftHandles);
        if (![handles containsObject:mine]) { [handles addObject:mine]; FBWriteStringArray(kStoreGiftHandles, handles); }
    }
    FBSocialNotify();
}

static BOOL FBOwnsFrame(NSString *frameId) {
    if ([frameId isEqualToString:@"tu_newyear"]) return YES;
    return [FBReadStringArray(kStoreOwnedFrames) containsObject:frameId];
}
static NSArray<NSString *> *FBOwnedFrames(void) {
    NSMutableArray *owned = FBReadStringArray(kStoreOwnedFrames);
    if (![owned containsObject:@"tu_newyear"]) [owned insertObject:@"tu_newyear" atIndex:0];
    return owned;
}
static BOOL FBBuyFrame(NSString *frameId) {
    for (NSDictionary *one in FBFramesCatalog()) {
        if (![one[@"id"] isEqualToString:frameId]) continue;
        if (FBOwnsFrame(frameId)) return YES;
        NSInteger price = [one[@"price"] integerValue];
        if (!FBSpendCoins(price)) return NO;
        NSMutableArray *owned = FBReadStringArray(kStoreOwnedFrames);
        if (![owned containsObject:frameId]) [owned addObject:frameId];
        FBWriteStringArray(kStoreOwnedFrames, owned);
        FBSocialNotify();
        return YES;
    }
    return NO;
}
static NSString *FBWornFrame(void) {
    NSString *worn = FBReadString(kStoreFrameWorn, @"");
    return (worn.length > 0 && FBOwnsFrame(worn)) ? worn : @"";
}
static void FBWearFrame(NSString *frameId) {
    if (frameId.length > 0 && !FBOwnsFrame(frameId)) return;
    FBWriteString(kStoreFrameWorn, frameId ?: @"");
    FBSocialNotify();
}

static NSArray<NSString *> *FBOwnedBadges(void) {
    NSMutableArray *owned = FBReadStringArray(kStoreOwnedBadges);
    if (FBIsDevAccount()) {
        for (NSString *b in @[@"developer", @"tu_verified"]) if (![owned containsObject:b]) [owned insertObject:b atIndex:0];
    }
    if (FBNewYearGiftClaimed() && ![owned containsObject:@"tu_newyear"]) [owned addObject:@"tu_newyear"];
    // remove duplicates preserving order
    NSMutableArray *out = [NSMutableArray array];
    for (NSString *b in owned) if (![out containsObject:b]) [out addObject:b];
    return out;
}
static NSDictionary *FBBadgeDef(NSString *badgeId) {
    for (NSDictionary *one in FBBadgesCatalog()) if ([one[@"id"] isEqualToString:badgeId]) return one;
    return nil;
}
static BOOL FBBuyBadge(NSString *badgeId) {
    NSDictionary *def = FBBadgeDef(badgeId);
    if (!def) return NO;
    if ([FBOwnedBadges() containsObject:badgeId]) return YES;
    NSInteger price = [def[@"price"] integerValue];
    if (price < 0) return NO;
    if (!FBSpendCoins(price)) return NO;
    NSMutableArray *owned = FBReadStringArray(kStoreOwnedBadges);
    if (![owned containsObject:badgeId]) [owned addObject:badgeId];
    FBWriteStringArray(kStoreOwnedBadges, owned);
    FBSocialNotify();
    return YES;
}
static NSString *FBBadgeSelectedId(void) {
    NSArray *owned = FBOwnedBadges();
    NSString *sel = FBReadString(kStoreBadgeSel, @"");
    if (sel.length > 0 && [owned containsObject:sel]) return sel;
    return owned.firstObject ?: @"";
}
static void FBSelectBadge(NSString *badgeId) {
    if (![FBOwnedBadges() containsObject:badgeId]) return;
    FBWriteString(kStoreBadgeSel, badgeId);
    FBSocialNotify();
    FBSocialRefreshLabels();
}

static NSArray<NSString *> *FBOwnedNicks(void) {
    NSMutableArray *out = [NSMutableArray array];
    for (NSString *n in FBReadStringArray(kStoreOwnedNicks)) {
        if (n.length && ![out containsObject:n] && FBNickDef(n)) [out addObject:n];
    }
    if (FBNewYearGiftClaimed() && ![out containsObject:@"nick_newyear"]) [out addObject:@"nick_newyear"];
    return out;
}
static NSString *FBNickCurrentId(void) {
    NSString *current = FBReadString(kStoreNickCurrent, @"");
    if (current.length == 0) return @"";
    if ([FBOwnedNicks() containsObject:current] || [current isEqualToString:@"nick_sky"]) return current;
    return @"";
}
static NSInteger FBColoredNickCount(void) {
    NSInteger count = (NSInteger)FBOwnedNicks().count;
    return count;
}
static void FBApplyNickname(NSString *nickId) {
    FBWriteString(kStoreNickCurrent, nickId ?: @"");
    FBSocialRefreshLabels();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        FBSocialRefreshLabels();
        [[NSNotificationCenter defaultCenter] postNotificationName:kFBSocialChanged object:nil];
    });
}

static UIImage *FBSocialImageNamed(NSString *filename) {
    if (filename.length == 0) return nil;
    NSString *path = [[NSBundle mainBundle] pathForResource:filename.stringByDeletingPathExtension
                                                     ofType:filename.pathExtension
                                                inDirectory:@"FemboyttAssets/margyt"];
    if (!path) path = [[NSBundle mainBundle] pathForResource:filename.stringByDeletingPathExtension ofType:filename.pathExtension];
    UIImage *img = path ? [UIImage imageWithContentsOfFile:path] : nil;
    return img ? [img imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal] : nil;
}

static void FBLoadSocialRules(void) {
    NSURL *url = [NSURL URLWithString:@"https://raw.githubusercontent.com/noobwin1488-ux/glocktok-badges/main/ios_social.json"];
    if (!url) return;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url
        completionHandler:^(NSData *data, __unused NSURLResponse *response, NSError *error) {
        if (error || !data) return;
        id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (![parsed isKindOfClass:[NSDictionary class]]) return;
        [[NSUserDefaults standardUserDefaults] setObject:parsed forKey:kStoreSocialRules];
        [[NSUserDefaults standardUserDefaults] synchronize];
        FBSocialRefreshLabels();
    }];
    [task resume];
}
static BOOL FBIsNewYearGiftHandle(NSString *handle) {
    NSString *n = FBNormHandle(handle);
    if (n.length == 0) return NO;
    if ([n isEqualToString:FBNormHandle(FBMyHandle())] && FBNewYearGiftClaimed()) return YES;
    NSString *myName = FBNormHandle(FBMyName());
    if (myName.length > 0 && [n isEqualToString:myName] && FBNewYearGiftClaimed()) return YES;
    if ([FBReadStringArray(kStoreGiftHandles) containsObject:n]) return YES;
    NSDictionary *rules = [[NSUserDefaults standardUserDefaults] objectForKey:kStoreSocialRules];
    if ([rules isKindOfClass:[NSDictionary class]]) {
        for (id h in rules[@"newyear_gift_handles"]) {
            if ([h isKindOfClass:[NSString class]] && [FBNormHandle(h) isEqualToString:n]) return YES;
        }
    }
    return NO;
}

// Which nickname style applies to a name, if any. Returns dictionary with colors/shimmer.
static NSDictionary *FBNickStyleForLabel(NSString *rawText) {
    NSString *plain = [rawText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (plain.length == 0) return nil;
    NSString *n = FBNormHandle(plain);
    if (n.length == 0) return nil;
    NSString *devMyName = FBNormHandle(FBMyName());
    if (FBIsDevHandle(plain) ||
        (FBIsDevAccount() && ([n isEqualToString:FBNormHandle(FBMyHandle())] ||
                              (devMyName.length > 0 && [n isEqualToString:devMyName])))) {
        return @{@"id": @"nick_dev", @"colors": @[@0xFFFF2C55, @0xFF25D366, @0xFFFF2C55], @"shimmer": @YES, @"own": @YES};
    }
    if (FBIsInterceptorbmwHandle(plain)) {
        return @{@"id": @"nick_sky", @"colors": @[@0xFF4FC3F7, @0xFFB2FF59, @0xFF4FC3F7], @"shimmer": @YES, @"own": @NO};
    }
    if (FBIsNewYearGiftHandle(plain)) {
        return @{@"id": @"nick_newyear", @"colors": @[@0xFFFF2C55, @0xFFFFFFFF, @0xFFFF2C55], @"shimmer": @NO, @"own": @YES};
    }
    NSString *myName = FBNormHandle(FBMyName());
    NSString *myHandle = FBNormHandle(FBMyHandle());
    BOOL own = (myName.length > 0 && [n isEqualToString:myName]) || (myHandle.length > 0 && [n isEqualToString:myHandle]);
    if (!own) return nil;
    NSString *current = FBNickCurrentId();
    if (current.length == 0) return nil;
    NSDictionary *def = FBNickDef(current);
    if (!def) return nil;
    if ([current isEqualToString:@"nick_newyear"] && !FBNewYearGiftClaimed()) return nil;
    return @{@"id": current, @"colors": def[@"colors"] ?: @[], @"shimmer": def[@"shimmer"] ?: @NO, @"own": @YES};
}

static NSInteger FBHexColor(NSNumber *num) { return [num integerValue]; }
static UIColor *FBColorFromHex(uint32_t hex) {
    return [UIColor colorWithRed:((hex >> 16) & 0xFF) / 255.0
                           green:((hex >> 8) & 0xFF) / 255.0
                            blue:(hex & 0xFF) / 255.0 alpha:1.0];
}
static UIColor *FBGradientColor(NSArray<NSNumber *> *hexes, CGFloat t) {
    if (hexes.count == 0) return UIColor.whiteColor;
    if (hexes.count == 1) return FBColorFromHex((uint32_t)FBHexColor(hexes[0]));
    t = t - floor(t);
    CGFloat scaled = t * (hexes.count - 1);
    NSInteger idx = (NSInteger)floor(scaled);
    if (idx >= (NSInteger)hexes.count - 1) idx = (NSInteger)hexes.count - 2;
    CGFloat f = scaled - idx;
    uint32_t a = (uint32_t)FBHexColor(hexes[idx]);
    uint32_t b = (uint32_t)FBHexColor(hexes[idx + 1]);
    CGFloat ar = ((a >> 16) & 0xFF) / 255.0, ag = ((a >> 8) & 0xFF) / 255.0, ab = (a & 0xFF) / 255.0;
    CGFloat br = ((b >> 16) & 0xFF) / 255.0, bg = ((b >> 8) & 0xFF) / 255.0, bb = (b & 0xFF) / 255.0;
    return [UIColor colorWithRed:ar + (br - ar) * f green:ag + (bg - ag) * f blue:ab + (bb - ab) * f alpha:1.0];
}

static NSArray<NSNumber *> *FBDotsPaletteForStyle(NSDictionary *style) {
    // Four dots are always different colours: start from the profile's nickname
    // palette and fill the rest with the Femboytt profile palette.
    NSArray<NSNumber *> *src = [style[@"colors"] isKindOfClass:[NSArray class]] ? style[@"colors"] : @[];
    NSArray<NSNumber *> *fallback = @[@0xFFFF6FA5, @0xFFB26BFF, @0xFF4FC3F7, @0xFFB2FF59];
    NSMutableArray<NSNumber *> *out = [NSMutableArray array];
    for (NSNumber *c in src) {
        if (out.count >= 4) break;
        if (![out containsObject:c]) [out addObject:c];
    }
    for (NSNumber *c in fallback) {
        if (out.count >= 4) break;
        if (![out containsObject:c]) [out addObject:c];
    }
    return out;
}

static UIImage *FBFourDotsImage(NSArray<NSNumber *> *palette, CGFloat size) {
    if (size <= 0) size = 20;
    UIGraphicsImageRendererFormat *fmt = [UIGraphicsImageRendererFormat defaultFormat];
    fmt.scale = UIScreen.mainScreen.scale;
    fmt.opaque = NO;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(size, size) format:fmt];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        CGContextRef c = ctx.CGContext;
        NSArray<NSNumber *> *pal = palette.count >= 4 ? palette : @[@0xFFFF6FA5, @0xFFB26BFF, @0xFF4FC3F7, @0xFFB2FF59];
        CGFloat r = size * 0.205;
        CGFloat centers[4][2] = {{size * 0.29, size * 0.29}, {size * 0.71, size * 0.29}, {size * 0.29, size * 0.71}, {size * 0.71, size * 0.71}};
        for (int i = 0; i < 4; i++) {
            uint32_t hex = (uint32_t)FBHexColor(pal[i % pal.count]);
            UIColor *base = FBColorFromHex(hex);
            UIColor *light = [base colorWithAlphaComponent:1.0];
            CGFloat cr = 0, cg = 0, cb = 0, ca = 0;
            [base getRed:&cr green:&cg blue:&cb alpha:&ca];
            UIColor *hi = [UIColor colorWithRed:MIN(1.0, cr + 0.18) green:MIN(1.0, cg + 0.18) blue:MIN(1.0, cb + 0.18) alpha:1.0];
            CGContextSaveGState(c);
            CGContextAddEllipseInRect(c, CGRectMake(centers[i][0] - r, centers[i][1] - r, r * 2, r * 2));
            CGContextClip(c);
            NSArray *colors = @[(__bridge id)hi.CGColor, (__bridge id)light.CGColor];
            CGGradientRef grad = CGGradientCreateWithColors(CGColorSpaceCreateDeviceRGB(), (__bridge CFArrayRef)colors, NULL);
            CGContextDrawLinearGradient(c, grad, CGPointMake(centers[i][0] - r, centers[i][1] - r), CGPointMake(centers[i][0] + r, centers[i][1] + r), 0);
            CGGradientRelease(grad);
            CGContextRestoreGState(c);
        }
    }];
}

static UIImage *FBBadgeImage(NSString *badgeId) {
    NSDictionary *def = FBBadgeDef(badgeId);
    if (!def) return nil;
    return FBSocialImageNamed(def[@"asset"]);
}

static NSAttributedString *FBStyledNickAttributed(NSString *plain, NSArray<NSNumber *> *colors, BOOL shimmer,
                                                   CFTimeInterval phase, UIFont *font, NSParagraphStyle *para,
                                                   BOOL appendBadges, BOOL ownProfile, NSDictionary *style) {
    if (plain.length == 0) return [[NSAttributedString alloc] initWithString:@""];
    UIFont *useFont = font ?: [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    NSMutableAttributedString *out = [[NSMutableAttributedString alloc] initWithString:plain];
    NSMutableParagraphStyle *ps = para ? [para mutableCopy] : [[NSMutableParagraphStyle alloc] init];
    [out addAttributes:@{NSFontAttributeName: useFont, NSParagraphStyleAttributeName: ps} range:NSMakeRange(0, out.length)];
    NSUInteger len = plain.length;
    CGFloat advance = shimmer ? (phase * 0.5) : 0.0;
    for (NSUInteger i = 0; i < len; i++) {
        unichar ch = [plain characterAtIndex:i];
        if (ch == '\n' || ch == '\r') continue;
        CGFloat t;
        if ([style[@"id"] isEqualToString:@"nick_newyear"]) {
            // red-white static alternating blocks
            t = ((CGFloat)i / MAX(1.0, (CGFloat)len - 1.0)) * 1.0;
            UIColor *col = (i % 2 == 0) ? FBColorFromHex(0xFFFF2C55) : UIColor.whiteColor;
            if (len > 3) col = FBGradientColor(@[@0xFFFF2C55, @0xFFFFFFFF, @0xFFFF2C55], t);
            [out addAttribute:NSForegroundColorAttributeName value:col range:NSMakeRange(i, 1)];
        } else {
            t = ((CGFloat)i / MAX(1.0, (CGFloat)len - 1.0)) * 0.9 + advance;
            UIColor *col = FBGradientColor(colors.count >= 2 ? colors : @[@0xFFB26BFF, @0xFFFF6BD6], t);
            [out addAttribute:NSForegroundColorAttributeName value:col range:NSMakeRange(i, 1)];
        }
    }
    if (appendBadges) {
        NSArray<NSString *> *owned = FBOwnedBadges();
        if (owned.count > 0) {
            CGFloat iconSize = round(useFont.pointSize * 0.86);
            NSMutableArray<NSString *> *toShow = [NSMutableArray array];
            if (owned.count >= 2) {
                NSString *sel = FBBadgeSelectedId();
                if (sel.length > 0) [toShow addObject:sel];
            } else {
                [toShow addObject:owned.firstObject];
            }
            for (NSString *badgeId in toShow) {
                UIImage *img = FBBadgeImage(badgeId);
                if (!img) continue;
                NSTextAttachment *att = [[NSTextAttachment alloc] init];
                att.image = img;
                att.bounds = CGRectMake(0, (useFont.descender - 1.0), iconSize, iconSize);
                [out appendAttributedString:[[NSAttributedString alloc] initWithString:@" " attributes:@{NSFontAttributeName: useFont}]];
                [out appendAttributedString:[NSAttributedString attributedStringWithAttachment:att]];
            }
            if (owned.count >= 2) {
                UIImage *dots = FBFourDotsImage(FBDotsPaletteForStyle(style), iconSize * 1.15);
                NSTextAttachment *att = [[NSTextAttachment alloc] init];
                att.image = dots;
                att.bounds = CGRectMake(0, (useFont.descender - 1.0), iconSize * 1.15, iconSize * 1.15);
                [out appendAttributedString:[[NSAttributedString alloc] initWithString:@" " attributes:@{NSFontAttributeName: useFont}]];
                [out appendAttributedString:[NSAttributedString attributedStringWithAttachment:att]];
            }
        }
    }
    [out addAttribute:kFBNickStyledAttr value:@YES range:NSMakeRange(0, out.length)];
    return out;
}

@interface FBNickState : NSObject
@property (nonatomic, weak) UILabel *label;
@property (nonatomic, copy) NSString *plain;
@property (nonatomic, copy) NSArray<NSNumber *> *colors;
@property (nonatomic, assign) BOOL shimmer;
@property (nonatomic, assign) BOOL appendBadges;
@property (nonatomic, assign) BOOL ownProfile;
@property (nonatomic, strong) NSDictionary *style;
@property (nonatomic, strong) UIFont *font;
@property (nonatomic, strong) NSParagraphStyle *para;
@property (nonatomic, assign) CFTimeInterval phase;
@end
@implementation FBNickState
@end

static const void *kFBNickStateKey = &kFBNickStateKey;
static NSHashTable<FBNickState *> *FBNickStates(void) {
    static NSHashTable *table;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        table = [NSHashTable weakObjectsHashTable];
    });
    return table;
}

static FBHookSlot fb_slot_labelSetText;
static FBHookSlot fb_slot_labelSetAttr;
static FBHookSlot fb_slot_imageSetImage;
static BOOL FBInLabelHook = NO;

@interface FBProfileTapTarget : NSObject
+ (void)handleTap:(UITapGestureRecognizer *)tap;
@end

static const void *kFBTapAddedKey = &kFBTapAddedKey;

static void FBApplyStateToLabel(FBNickState *state, BOOL initial) {
    UILabel *label = state.label;
    if (!label) return;
    NSAttributedString *styled = FBStyledNickAttributed(state.plain, state.colors, state.shimmer,
                                                        state.phase, state.font, state.para,
                                                        state.appendBadges, state.ownProfile, state.style);
    if (fb_slot_labelSetAttr.original) {
        ((void (*)(id, SEL, NSAttributedString *))fb_slot_labelSetAttr.original)(label, NSSelectorFromString(@"setAttributedText:"), styled);
    }
    if (initial && state.appendBadges && FBOwnedBadges().count >= 2) {
        // Tapping the badge row opens the badge chooser (four dots live there).
        if (!objc_getAssociatedObject(label, kFBTapAddedKey)) {
            objc_setAssociatedObject(label, kFBTapAddedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:[FBProfileTapTarget class] action:@selector(handleTap:)];
            tap.cancelsTouchesInView = NO;
            [label addGestureRecognizer:tap];
            label.userInteractionEnabled = YES;
        }
    }
}

@implementation FBProfileTapTarget
+ (void)handleTap:(__unused UITapGestureRecognizer *)tap {
    NSMutableArray *titles = [NSMutableArray array];
    NSMutableArray *ids = [NSMutableArray array];
    for (NSString *badgeId in FBOwnedBadges()) {
        NSDictionary *def = FBBadgeDef(badgeId);
        [titles addObject:def[@"name"] ?: badgeId];
        [ids addObject:badgeId];
    }
    if (titles.count == 0) return;
    UIViewController *top = FBTopViewController();
    if (!top) return;
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Значки"
                                                                   message:@"Выбери значок, который показывать у ника. Остальные спрятаны за четырьмя точками."
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSUInteger i = 0; i < titles.count; i++) {
        NSString *badgeId = ids[i];
        NSString *title = [titles[i] isEqualToString:FBBadgeSelectedId()] ? [titles[i] stringByAppendingString:@" ✓"] : titles[i];
        [sheet addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
            FBSelectBadge(badgeId);
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"Закрыть" style:UIAlertActionStyleCancel handler:nil]];
    if (sheet.popoverPresentationController) {
        sheet.popoverPresentationController.sourceView = top.view;
        sheet.popoverPresentationController.sourceRect = CGRectMake(top.view.bounds.size.width / 2, top.view.bounds.size.height / 2, 1, 1);
    }
    [top presentViewController:sheet animated:YES completion:nil];
}
@end

static void FBClearNickState(UILabel *label, NSString *plain) {
    FBNickState *old = objc_getAssociatedObject(label, kFBNickStateKey);
    if (!old) return;
    objc_setAssociatedObject(label, kFBNickStateKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (fb_slot_labelSetText.original && plain) {
        ((void (*)(id, SEL, NSString *))fb_slot_labelSetText.original)(label, NSSelectorFromString(@"setText:"), plain);
    }
}

static BOOL FBIsInsideInput(UIView *view) {
    UIView *v = view;
    for (int i = 0; i < 3 && v; i++) {
        if ([v isKindOfClass:[UITextField class]] || [v isKindOfClass:[UITextView class]]) return YES;
        v = v.superview;
    }
    return NO;
}

static void FBDecorateLabelFromText(UILabel *label, NSString *text, NSAttributedString *inputAttr) {
    if (!label || label.tag == 0xFB91) return;
    if (FBIsInsideInput(label)) return;
    NSString *plain = text ?: @"";
    NSDictionary *style = FBNickStyleForLabel(plain);
    if (!style) {
        FBClearNickState(label, plain);
        return;
    }
    NSArray *colors = style[@"colors"];
    if (![colors isKindOfClass:[NSArray class]] || colors.count == 0) return;
    UIFont *font = nil;
    NSParagraphStyle *para = nil;
    if (inputAttr.length > 0) {
        font = [inputAttr attribute:NSFontAttributeName atIndex:0 effectiveRange:NULL];
        para = [inputAttr attribute:NSParagraphStyleAttributeName atIndex:0 effectiveRange:NULL];
    }
    if (!font) font = label.font ?: [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    FBNickState *state = objc_getAssociatedObject(label, kFBNickStateKey);
    if (!state) {
        state = [[FBNickState alloc] init];
        state.label = label;
        objc_setAssociatedObject(label, kFBNickStateKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else if (!font && state.font) {
        font = state.font;
    }
    state.plain = plain;
    state.colors = colors;
    state.shimmer = [style[@"shimmer"] boolValue];
    state.style = style;
    state.font = font;
    state.para = para;
    BOOL own = [style[@"own"] boolValue] || ([style[@"id"] isEqualToString:@"nick_dev"] && FBIsDevAccount());
    state.ownProfile = own;
    state.appendBadges = own && FBOwnedBadges().count > 0;
    if (!state.phase) state.phase = 0.0;
    [[FBNickStates() allObjects] containsObject:state];
    if (state.shimmer) {
        if (![[FBNickStates() allObjects] containsObject:state]) [FBNickStates() addObject:state];
    } else {
        [FBNickStates() removeObject:state];
    }
    FBApplyStateToLabel(state, YES);
    if (state.shimmer) FBEnsureNickAnimator();
}

static void FBLabelSetTextHook(id self, SEL _cmd, NSString *text) {
    if (FBInLabelHook) {
        if (fb_slot_labelSetText.original) ((void (*)(id, SEL, NSString *))fb_slot_labelSetText.original)(self, _cmd, text);
        return;
    }
    FBInLabelHook = YES;
    if (fb_slot_labelSetText.original) ((void (*)(id, SEL, NSString *))fb_slot_labelSetText.original)(self, _cmd, text);
    FBInLabelHook = NO;
    if ([self isKindOfClass:[UILabel class]]) FBDecorateLabelFromText((UILabel *)self, text, nil);
}

static void FBLabelSetAttrHook(id self, SEL _cmd, NSAttributedString *attr) {
    if (FBInLabelHook) {
        if (fb_slot_labelSetAttr.original) ((void (*)(id, SEL, NSAttributedString *))fb_slot_labelSetAttr.original)(self, _cmd, attr);
        return;
    }
    BOOL ours = attr.length > 0 && [attr attribute:kFBNickStyledAttr atIndex:0 effectiveRange:NULL] != nil;
    FBInLabelHook = YES;
    if (fb_slot_labelSetAttr.original) ((void (*)(id, SEL, NSAttributedString *))fb_slot_labelSetAttr.original)(self, _cmd, attr);
    FBInLabelHook = NO;
    if (ours) return;
    if ([self isKindOfClass:[UILabel class]]) FBDecorateLabelFromText((UILabel *)self, attr.string, attr);
}

@interface FBNickAnimator : NSObject
+ (instancetype)shared;
- (void)tick:(CADisplayLink *)link;
@end
@implementation FBNickAnimator
+ (instancetype)shared {
    static FBNickAnimator *one;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ one = [[FBNickAnimator alloc] init]; });
    return one;
}
- (instancetype)init {
    self = [super init];
    if (self) {
        CADisplayLink *link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
        link.preferredFramesPerSecond = 15;
        [link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
        link.paused = YES;
        objc_setAssociatedObject(self, "link", link, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
- (void)tick:(CADisplayLink *)link {
    NSArray<FBNickState *> *states = [FBNickStates() allObjects];
    if (states.count == 0) { link.paused = YES; return; }
    BOOL anyVisible = NO;
    for (FBNickState *state in states) {
        if (!state.shimmer) continue;
        UILabel *label = state.label;
        if (!label || label.window == nil) continue;
        anyVisible = YES;
        state.phase += 0.022;
        if (state.phase > 1000.0) state.phase = 0.0;
        FBApplyStateToLabel(state, NO);
    }
    if (!anyVisible) link.paused = YES;
}
- (void)ensureRunning {
    CADisplayLink *link = objc_getAssociatedObject(self, "link");
    if (link) { link.paused = NO; }
}
@end

static void FBEnsureNickAnimator(void) {
    FBNickAnimator *anim = [FBNickAnimator shared];
    [anim ensureRunning];
}

static void FBSetBadgeViewFrame(UIImageView *avatar) {
    if (!avatar || avatar.tag == 0xFB91) return;
    NSString *cls = NSStringFromClass([avatar class]);
    NSString *sup = avatar.superview ? NSStringFromClass([avatar.superview class]) : @"";
    if (!([cls.lowercaseString containsString:@"avatar"] || [sup.lowercaseString containsString:@"avatar"])) return;
    UIView *parent = avatar.superview;
    if (!parent) return;
    NSString *frameId = FBWornFrame();
    UIImage *frameImg = nil;
    if (frameId.length > 0) {
        for (NSDictionary *one in FBFramesCatalog()) {
            if ([one[@"id"] isEqualToString:frameId]) { frameImg = FBSocialImageNamed(one[@"asset"]); break; }
        }
    }
    UIView *old = [parent viewWithTag:0xFBAF];
    if (!frameImg) { [old removeFromSuperview]; return; }
    UIImageView *overlay = (UIImageView *)old;
    if (!overlay) {
        overlay = [[UIImageView alloc] initWithImage:frameImg];
        overlay.tag = 0xFBAF;
        overlay.contentMode = UIViewContentModeScaleAspectFit;
        overlay.userInteractionEnabled = NO;
        overlay.translatesAutoresizingMaskIntoConstraints = NO;
        [parent addSubview:overlay];
        [parent bringSubviewToFront:overlay];
        // parent might clip the oversized frame; let it stick out like Android
        parent.layer.masksToBounds = NO;
        parent.clipsToBounds = NO;
        [NSLayoutConstraint activateConstraints:@[
            [overlay.centerXAnchor constraintEqualToAnchor:avatar.centerXAnchor],
            [overlay.centerYAnchor constraintEqualToAnchor:avatar.centerYAnchor],
            [overlay.widthAnchor constraintEqualToAnchor:avatar.widthAnchor multiplier:1.55],
            [overlay.heightAnchor constraintEqualToAnchor:avatar.heightAnchor multiplier:1.55],
        ]];
    } else if (overlay.image != frameImg) {
        overlay.image = frameImg;
    }
}

static void FBImageSetImageHook(id self, SEL _cmd, UIImage *image) {
    if (fb_slot_imageSetImage.original) ((void (*)(id, SEL, UIImage *))fb_slot_imageSetImage.original)(self, _cmd, image);
    if ([self isKindOfClass:[UIImageView class]]) FBSetBadgeViewFrame((UIImageView *)self);
}

static void FBSocialWalkView(UIView *view) {
    if (!view) return;
    if ([view isKindOfClass:[UILabel class]] && view.tag != 0xFB91) {
        UILabel *label = (UILabel *)view;
        FBNickState *old = objc_getAssociatedObject(label, kFBNickStateKey);
        NSString *plain = old ? old.plain : label.text;
        if (plain.length > 0) {
            if (old) {
                FBDecorateLabelFromText(label, plain, nil);
            } else if (label.attributedText.length > 0) {
                FBDecorateLabelFromText(label, plain, label.attributedText);
            } else {
                FBDecorateLabelFromText(label, plain, nil);
            }
        }
    }
    if ([view isKindOfClass:[UIImageView class]]) FBSetBadgeViewFrame((UIImageView *)view);
    for (UIView *child in view.subviews) FBSocialWalkView(child);
}

static void FBSocialRefreshLabels(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        FBEnsureNickAnimator();
        for (UIWindow *window in UIApplication.sharedApplication.windows) FBSocialWalkView(window);
    });
}

static void FBInstallSocialHooks(void) {
    Class labelClass = [UILabel class];
    FBHook(labelClass, NSSelectorFromString(@"setText:"), (IMP)FBLabelSetTextHook, &fb_slot_labelSetText);
    FBHook(labelClass, NSSelectorFromString(@"setAttributedText:"), (IMP)FBLabelSetAttrHook, &fb_slot_labelSetAttr);
    Class imageClass = [UIImageView class];
    FBHook(imageClass, NSSelectorFromString(@"setImage:"), (IMP)FBImageSetImageHook, &fb_slot_imageSetImage);
}
