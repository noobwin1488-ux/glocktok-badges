
#pragma mark - Social page builders (Frames, Badges, Colored nicks, Tcoins)

static UILabel *FBSocialPreviewLabel(NSString *title, NSArray<NSNumber *> *colors) {
    UILabel *label = [[UILabel alloc] init];
    label.tag = 0xFB91;
    label.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    label.numberOfLines = 1;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    NSAttributedString *styled = FBStyledNickAttributed(title, colors.count >= 2 ? colors : @[@0xFFB26BFF, @0xFFFF6BD6],
                                                        NO, 0.28, label.font, nil, NO, NO, @{@"id": @"preview"});
    label.attributedText = styled;
    return label;
}

static UIView *FBSocialThumb(NSString *asset, CGFloat side) {
    UIImageView *image = [[UIImageView alloc] initWithImage:FBSocialImageNamed(asset)];
    image.contentMode = UIViewContentModeScaleAspectFit;
    image.layer.cornerRadius = 12;
    image.layer.cornerCurve = kCACornerCurveContinuous;
    image.backgroundColor = FBCardColor2();
    image.clipsToBounds = YES;
    image.translatesAutoresizingMaskIntoConstraints = NO;
    [image.widthAnchor constraintEqualToConstant:side].active = YES;
    [image.heightAnchor constraintEqualToConstant:side].active = YES;
    return image;
}

static UILabel *FBSocialTrailingLabel(NSString *text) {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
    label.textColor = FBPink();
    label.textAlignment = NSTextAlignmentRight;
    label.numberOfLines = 2;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    [label setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    return label;
}

static NSString *FBFrameName(NSString *frameId) {
    for (NSDictionary *one in FBFramesCatalog()) if ([one[@"id"] isEqualToString:frameId]) return one[@"name"];
    return frameId ?: @"";
}

- (UITextField *)socialField:(NSString *)placeholder key:(NSString *)key {
    UITextField *field = [self regionField:placeholder key:key];
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.textAlignment = NSTextAlignmentLeft;
    field.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 1)];
    [field addAction:[UIAction actionWithHandler:^(UIAction *action) {
        UITextField *f = (UITextField *)action.sender;
        FBWriteString(key, f.text ?: @"");
        FBSocialRefreshLabels();
    }] forControlEvents:UIControlEventEditingChanged];
    return field;
}

- (void)buildSocial {
    __weak typeof(self) weakSelf = self;
    [self.stack addArrangedSubview:[self sectionLabel:@"Профиль и магазин"]];
    NSString *nickSubtitle = [NSString stringWithFormat:@"У тебя ников: %ld", (long)FBColoredNickCount()];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self navRow:@"Цветные ники" subtitle:nickSubtitle symbol:@"paintpalette.fill" page:@"nicks"],
        [self divider],
        [self navRow:@"Рамки" subtitle:[NSString stringWithFormat:@"Надето: %@", FBWornFrame().length ? FBFrameName(FBWornFrame()) : @"ничего"] symbol:@"photo.on.rectangle.angled" page:@"frames"],
        [self divider],
        [self navRow:@"Бейджи" subtitle:[NSString stringWithFormat:@"У тебя бейджей: %ld", (long)FBOwnedBadges().count] symbol:@"checkmark.seal.fill" page:@"badges"],
        [self divider],
        [self navRow:@"Магазин ников" subtitle:@"Купить цветной ник за Tcoins" symbol:@"sparkles" page:@"nickshop"],
        [self divider],
        [self navRow:@"Tcoins" subtitle:[NSString stringWithFormat:@"Баланс: %ld Tcoins", (long)FBCoinBalance()] symbol:@"circle.hexagongrid.fill" page:@"coins"],
    ]]];

    [self.stack addArrangedSubview:[self sectionLabel:@"Новогодний подарок"]];
    BOOL claimed = FBNewYearGiftClaimed();
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self rowWithTitle:@"Новогодний подарок Femboytt"
                  subtitle:claimed ? @"Получено: бейдж «С Новым годом», красно-белый ник и бесплатная рамка"
                                   : @"Забрать бесплатно: бейдж, красно-белый ник и новогодняя рамка"
                   leading:[self symbolBadge:@"gift.fill"]
                  trailing:FBSocialTrailingLabel(claimed ? @"Получено" : @"Забрать")
                    action:^{
            if (FBNewYearGiftClaimed()) {
                FBAlert(@"Подарок уже получен", @"Новогодние бейдж, ник и рамка уже в инвентаре.");
                return;
            }
            FBClaimNewYearGift();
            FBAlert(@"Подарок получен", @"Бейдж «С Новым годом», красно-белый ник и новогодняя рамка добавлены.");
            [weakSelf rebuild];
        }],
    ]]];

    [self.stack addArrangedSubview:[self sectionLabel:@"Твой аккаунт TikTok"]];
    UIView *handleRow = [self cardWithRows:@[
        [self noteLabel:@"Укажи свой @ник и отображаемое имя, чтобы мод знал, где применять выбранный цвет ника и бейджи."],
        [self socialField:@"@твой_ник" key:kFBMyHandleKey],
        [self socialField:@"Твоё имя в профиле" key:kFBMyNameKey],
    ]];
    [self.stack addArrangedSubview:handleRow];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Ник разработчика (@glock_tech1) всегда переливается зелёно-красным. @interceptorbmw всегда переливается голубым с салатовым. Эти два правила нельзя отключить. Если у тебя 2 цветных ника и больше, открой «Цветные ники» и выбери нужный — он применится за пару секунд."]];
}

- (void)buildFrames {
    __weak typeof(self) weakSelf = self;
    [self.stack addArrangedSubview:[self sectionLabel:@"Рамки на аватар"]];
    NSString *worn = FBWornFrame();
    NSMutableArray *rows = [NSMutableArray array];
    BOOL first = YES;
    for (NSDictionary *one in FBFramesCatalog()) {
        if (!first) [rows addObject:[self divider]];
        first = NO;
        NSString *fid = one[@"id"];
        BOOL owned = FBOwnsFrame(fid);
        BOOL isWorn = [worn isEqualToString:fid];
        NSInteger price = [one[@"price"] integerValue];
        NSString *subtitle;
        if (isWorn) subtitle = [NSString stringWithFormat:@"%@ · надета", one[@"desc"]];
        else if (owned) subtitle = [NSString stringWithFormat:@"%@ · нажми, чтобы надеть", one[@"desc"]];
        else subtitle = [NSString stringWithFormat:@"%@ · %ld Tcoins", one[@"desc"], (long)price];
        NSString *trailText = isWorn ? @"Надета" : (owned ? @"Есть" : [NSString stringWithFormat:@"%ld T", (long)price]);
        [rows addObject:[self rowWithTitle:one[@"name"] subtitle:subtitle
                                   leading:FBSocialThumb(one[@"asset"], 52)
                                  trailing:FBSocialTrailingLabel(trailText)
                                    action:^{
            if (isWorn) {
                FBWearFrame(@"");
                [weakSelf rebuild];
                return;
            }
            if (!owned) {
                NSInteger current = [one[@"price"] integerValue];
                if (FBCoinBalance() < current) {
                    FBAlert(@"Не хватает Tcoins", [NSString stringWithFormat:@"Нужно %ld Tcoins. Открой кошелёк Tcoins, забери бонус или выполняй задания.", (long)current]);
                    return;
                }
                if (!FBBuyFrame(fid)) {
                    FBAlert(@"Не удалось купить", @"Попробуй ещё раз.");
                    return;
                }
                FBWearFrame(fid);
                FBAlert(@"Рамка куплена", [NSString stringWithFormat:@"Рамка «%@» надета на аватар.", one[@"name"]]);
                [weakSelf rebuild];
                return;
            }
            FBWearFrame(fid);
            [weakSelf rebuild];
        }]];
    }
    [self.stack addArrangedSubview:[self cardWithRows:rows]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Новогодняя рамка «Новый год» бесплатна и доступна сразу. Остальные рамки покупаются за Tcoins и надеваются на аватар."]];
}

- (void)buildBadges {
    __weak typeof(self) weakSelf = self;
    [self.stack addArrangedSubview:[self sectionLabel:@"Бейджи"]];
    NSString *selected = FBBadgeSelectedId();
    NSMutableArray *rows = [NSMutableArray array];
    BOOL first = YES;
    for (NSDictionary *one in FBBadgesCatalog()) {
        if (!first) [rows addObject:[self divider]];
        first = NO;
        NSString *bid = one[@"id"];
        BOOL owned = [FBOwnedBadges() containsObject:bid];
        BOOL isSelected = [selected isEqualToString:bid];
        NSInteger price = [one[@"price"] integerValue];
        NSString *subtitle;
        if (isSelected) subtitle = [NSString stringWithFormat:@"%@ · выбран для показа", one[@"desc"]];
        else if (owned) subtitle = [NSString stringWithFormat:@"%@ · нажми, чтобы выбрать", one[@"desc"]];
        else if (price > 0) subtitle = [NSString stringWithFormat:@"%@ · %ld Tcoins", one[@"desc"], (long)price];
        else subtitle = [NSString stringWithFormat:@"%@ · особый значок", one[@"desc"]];
        NSString *trailText = isSelected ? @"Выбран" : (owned ? @"Есть" : (price > 0 ? [NSString stringWithFormat:@"%ld T", (long)price] : @""));
        [rows addObject:[self rowWithTitle:one[@"name"] subtitle:subtitle
                                   leading:FBSocialThumb(one[@"asset"], 46)
                                  trailing:trailText.length ? FBSocialTrailingLabel(trailText) : nil
                                    action:^{
            if (!owned) {
                if (price <= 0) {
                    FBAlert(@"Особый значок", @"Этот значок выдаётся автоматически. Новогодний бейдж можно получить в разделе «Новогодний подарок».");
                    return;
                }
                if (FBCoinBalance() < price) {
                    FBAlert(@"Не хватает Tcoins", [NSString stringWithFormat:@"Нужно %ld Tcoins.", (long)price]);
                    return;
                }
                if (!FBBuyBadge(bid)) {
                    FBAlert(@"Не удалось купить", @"Попробуй ещё раз.");
                    return;
                }
                FBSelectBadge(bid);
                FBAlert(@"Бейдж получен", [NSString stringWithFormat:@"Бейдж «%@» куплен и выбран.", one[@"desc"]]);
                [weakSelf rebuild];
                return;
            }
            FBSelectBadge(bid);
            [weakSelf rebuild];
        }]];
    }
    [self.stack addArrangedSubview:[self cardWithRows:rows]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Если у тебя 2 бейджа и больше, у ника показывается выбранный бейдж, а остальные прячутся за четырьмя цветными точками. Нажми на точки или на ник, чтобы открыть список и выбрать другой."]];
}

- (void)buildNicks {
    __weak typeof(self) weakSelf = self;
    NSArray<NSString *> *owned = FBOwnedNicks();
    NSString *current = FBNickCurrentId();
    [self.stack addArrangedSubview:[self sectionLabel:@"Цветные ники"]];
    UILabel *summary = [[UILabel alloc] init];
    summary.text = [NSString stringWithFormat:@"У тебя цветных ников: %ld", (long)owned.count];
    summary.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    summary.textColor = FBTextColor();
    summary.numberOfLines = 0;
    summary.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *summaryWrap = [[UIView alloc] init];
    [summaryWrap addSubview:summary];
    [NSLayoutConstraint activateConstraints:@[
        [summary.topAnchor constraintEqualToAnchor:summaryWrap.topAnchor constant:14],
        [summary.bottomAnchor constraintEqualToAnchor:summaryWrap.bottomAnchor constant:-14],
        [summary.leadingAnchor constraintEqualToAnchor:summaryWrap.leadingAnchor constant:16],
        [summary.trailingAnchor constraintEqualToAnchor:summaryWrap.trailingAnchor constant:-16],
    ]];
    [self.stack addArrangedSubview:[self cardWithRows:@[summaryWrap]]];

    if (owned.count == 0) {
        [self.stack addArrangedSubview:[self noteLabel:
            @"Пока нет ни одного цветного ника. Купи ник в магазине за Tcoins или забери новогодний подарок — красно-белый ник."]];
    } else {
        NSMutableArray *rows = [NSMutableArray array];
        BOOL first = YES;
        for (NSString *nickId in owned) {
            if (!first) [rows addObject:[self divider]];
            first = NO;
            NSDictionary *def = FBNickDef(nickId);
            NSString *name = def[@"name"] ?: nickId;
            BOOL isCurrent = [current isEqualToString:nickId];
            UILabel *preview = FBSocialPreviewLabel(name, FBNickColors(nickId));
            [rows addObject:[self rowWithTitle:name
                                      subtitle:isCurrent ? @"Применён сейчас" : @"Нажми, чтобы применить"
                                       leading:preview
                                      trailing:FBSocialTrailingLabel(isCurrent ? @"✓" : @"")
                                        action:^{
                FBApplyNickname(nickId);
                FBAlert(@"Ник применён", [NSString stringWithFormat:@"Ник «%@» применён. Изменения появятся в профиле в течение 5 секунд.", name]);
                [weakSelf rebuild];
            }]];
        }
        [self.stack addArrangedSubview:[self cardWithRows:rows]];
        [self.stack addArrangedSubview:[self cardWithRows:@[
            [self actionRow:@"Выключить цветной ник" subtitle:@"Вернуть обычный цвет ника" symbol:@"eye.slash" action:^{
                FBApplyNickname(@"");
                FBAlert(@"Ник применён", @"Цветной ник выключен.");
                [weakSelf rebuild];
            }],
        ]]];
    }
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self navRow:@"Купить ещё ники" subtitle:[NSString stringWithFormat:@"Tcoins: %ld", (long)FBCoinBalance()] symbol:@"sparkles" page:@"nickshop"],
    ]]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Выбранный ник применяется в течение 5 секунд. Ник разработчика и ник @interceptorbmw переливаются всегда, их нельзя выключить."]];
}

- (void)buildNickShop {
    __weak typeof(self) weakSelf = self;
    [self.stack addArrangedSubview:[self sectionLabel:@"Магазин цветных ников"]];
    NSMutableArray *rows = [NSMutableArray array];
    BOOL first = YES;
    for (NSDictionary *one in FBNicksCatalog()) {
        if (!first) [rows addObject:[self divider]];
        first = NO;
        NSString *nid = one[@"id"];
        BOOL owned = [FBOwnedNicks() containsObject:nid];
        NSInteger price = [one[@"price"] integerValue];
        UILabel *preview = FBSocialPreviewLabel(one[@"name"], one[@"colors"]);
        NSString *subtitle = owned ? @"Уже есть · нажми, чтобы применить" : [NSString stringWithFormat:@"%ld Tcoins · нажми, чтобы купить", (long)price];
        [rows addObject:[self rowWithTitle:one[@"name"] subtitle:subtitle leading:preview
                                  trailing:FBSocialTrailingLabel(owned ? @"Есть" : [NSString stringWithFormat:@"%ld T", (long)price])
                                    action:^{
            if (owned) {
                FBApplyNickname(nid);
                FBAlert(@"Ник применён", [NSString stringWithFormat:@"Ник «%@» применён.", one[@"name"]]);
                [weakSelf rebuild];
                return;
            }
            if (FBCoinBalance() < price) {
                FBAlert(@"Не хватает Tcoins", [NSString stringWithFormat:@"Нужно %ld Tcoins. Загляни в кошелёк Tcoins за бонусом и заданиями.", (long)price]);
                return;
            }
            if (!FBSpendCoins(price)) {
                FBAlert(@"Не удалось купить", @"Попробуй ещё раз.");
                return;
            }
            NSMutableArray *nicks = FBReadStringArray(kStoreOwnedNicks);
            if (![nicks containsObject:nid]) [nicks addObject:nid];
            FBWriteStringArray(kStoreOwnedNicks, nicks);
            FBApplyNickname(nid);
            FBAlert(@"Ник куплен", [NSString stringWithFormat:@"Ник «%@» куплен и применён.", one[@"name"]]);
            [weakSelf rebuild];
        }]];
    }
    [self.stack addArrangedSubview:[self cardWithRows:rows]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Цветные ники покупаются один раз и остаются в инвентаре. Ник разработчика и ник @interceptorbmw — особые, они не продаются."]];
}

- (void)redeemPromo {
    __weak typeof(self) weakSelf = self;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Промокод"
                                                                   message:@"Введи промокод Femboytt"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"GLOCK2026";
        tf.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Применить" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
        NSString *code = alert.textFields.firstObject.text.uppercaseString;
        code = [code stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (code.length == 0) return;
        NSString *usedKey = [@"fbstore.promo." stringByAppendingString:code];
        if ([[NSUserDefaults standardUserDefaults] boolForKey:usedKey]) {
            FBAlert(@"Промокод уже использован", @"Этот промокод уже активирован на этом телефоне.");
            return;
        }
        if ([code isEqualToString:@"GLOCK2026"]) {
            FBWriteBool(usedKey, YES);
            FBAddCoins(200);
            FBAlert(@"Промокод принят", @"Начислено +200 Tcoins.");
        } else if ([code isEqualToString:@"NEON2026"]) {
            FBWriteBool(usedKey, YES);
            NSMutableArray *nicks = FBReadStringArray(kStoreOwnedNicks);
            if (![nicks containsObject:@"nick_acid"]) [nicks addObject:@"nick_acid"];
            FBWriteStringArray(kStoreOwnedNicks, nicks);
            FBAlert(@"Промокод принят", @"Получен цветной ник «Кислотный зелёный».");
        } else if ([code isEqualToString:@"CROWN2026"]) {
            FBWriteBool(usedKey, YES);
            NSMutableArray *badges = FBReadStringArray(kStoreOwnedBadges);
            if (![badges containsObject:@"tu_helper"]) [badges addObject:@"tu_helper"];
            FBWriteStringArray(kStoreOwnedBadges, badges);
            FBAlert(@"Промокод принят", @"Получен бейдж «Помогает развивать Femboytt».");
        } else {
            FBAlert(@"Промокод не найден", @"Проверь код и попробуй ещё раз.");
            return;
        }
        [weakSelf rebuild];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)buildCoins {
    __weak typeof(self) weakSelf = self;
    NSInteger balance = FBCoinBalance();
    NSString *today = FBTodayKey();
    BOOL dailyTaken = [FBReadString(kStoreDay, @"") isEqualToString:today];

    UILabel *big = [[UILabel alloc] init];
    big.text = [NSString stringWithFormat:@"%ld", (long)balance];
    big.font = [UIFont monospacedDigitSystemFontOfSize:38 weight:UIFontWeightHeavy];
    big.textColor = FBPink();
    big.textAlignment = NSTextAlignmentCenter;
    UILabel *cap = [[UILabel alloc] init];
    cap.text = @"Tcoins на балансе";
    cap.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    cap.textColor = FBSubColor();
    cap.textAlignment = NSTextAlignmentCenter;
    UIStackView *wallet = [[UIStackView alloc] initWithArrangedSubviews:@[big, cap]];
    wallet.axis = UILayoutConstraintAxisVertical;
    wallet.spacing = 2;
    wallet.layoutMargins = UIEdgeInsetsMake(16, 12, 16, 12);
    wallet.layoutMarginsRelativeArrangement = YES;
    [self.stack addArrangedSubview:[self cardWithRows:@[wallet]]];

    [self.stack addArrangedSubview:[self sectionLabel:@"Заработать Tcoins"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self rowWithTitle:@"Ежедневный бонус"
                  subtitle:dailyTaken ? @"Бонус на сегодня уже получен" : @"+10 Tcoins один раз в день"
                   leading:[self symbolBadge:@"calendar.badge.plus"]
                  trailing:FBSocialTrailingLabel(dailyTaken ? @"Получено" : @"+10")
                    action:^{
            if ([FBReadString(kStoreDay, @"") isEqualToString:FBTodayKey()]) {
                FBAlert(@"Бонус уже получен", @"Возвращайся завтра за новым бонусом.");
                return;
            }
            FBWriteString(kStoreDay, FBTodayKey());
            FBAddCoins(10);
            FBAlert(@"Ежедневный бонус", @"Начислено +10 Tcoins.");
            [weakSelf rebuild];
        }],
        [self divider],
        [self rowWithTitle:@"Тапалка Tcoin"
                  subtitle:@"Каждые 10 тапов дают +1 Tcoin (до 500 тапов в день)"
                   leading:[self symbolBadge:@"hand.tap.fill"]
                  trailing:FBSocialTrailingLabel(@"+1")
                    action:^{
            NSString *day = FBTodayKey();
            NSInteger taps = 0;
            if ([FBReadString(kStoreTapDay, @"") isEqualToString:day]) taps = FBReadInt(kStoreTapCount, 0);
            if (taps >= 500) {
                FBAlert(@"Лимит на сегодня", @"500 тапов уже сделано. Возвращайся завтра.");
                return;
            }
            taps += 1;
            FBWriteString(kStoreTapDay, day);
            FBWriteInt(kStoreTapCount, taps);
            if (taps % 10 == 0) {
                FBAddCoins(1);
                FBAlert(@"Tcoin получен", @"+1 Tcoin за 10 тапов.");
            } else {
                FBAlert(@"Тап засчитан", [NSString stringWithFormat:@"До Tcoin: %ld тапов.", (long)(10 - (taps % 10))]);
            }
            [weakSelf rebuild];
        }],
        [self divider],
        [self actionRow:@"Промокод" subtitle:@"Ввести код и получить награду" symbol:@"ticket.fill" action:^{
            [weakSelf redeemPromo];
        }],
    ]]];

    [self.stack addArrangedSubview:[self sectionLabel:@"Магазин за Tcoins"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self navRow:@"Рамки" subtitle:[NSString stringWithFormat:@"Надето: %@", FBWornFrame().length ? FBFrameName(FBWornFrame()) : @"ничего"] symbol:@"photo.on.rectangle.angled" page:@"frames"],
        [self divider],
        [self navRow:@"Бейджи" subtitle:[NSString stringWithFormat:@"У тебя бейджей: %ld", (long)FBOwnedBadges().count] symbol:@"checkmark.seal.fill" page:@"badges"],
        [self divider],
        [self navRow:@"Цветные ники" subtitle:[NSString stringWithFormat:@"У тебя ников: %ld", (long)FBColoredNickCount()] symbol:@"paintpalette.fill" page:@"nickshop"],
        [self divider],
        [self navRow:@"Социальный профиль" subtitle:@"Новогодний подарок и настройки профиля" symbol:@"person.crop.circle" page:@"social"],
    ]]];

    [self.stack addArrangedSubview:[self noteLabel:
        @"Tcoins хранятся на этом телефоне. Разработчику @glock_tech1 начисляется 1 000 000 Tcoins для проверки магазина. За просмотр видео и лайки также можно получать Tcoins после подключения заданий."]];
}
