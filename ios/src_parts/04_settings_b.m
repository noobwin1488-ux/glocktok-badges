
#pragma mark - Page builders (part 1)

static NSString *FBFrameName(NSString *frameId);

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

    [self.stack addArrangedSubview:[self sectionLabel:@"Профиль и магазин"]];
    NSMutableArray *socialRows = [NSMutableArray arrayWithObjects:
        [self navRow:@"Цветные ники" subtitle:[NSString stringWithFormat:@"У тебя ников: %ld", (long)FBColoredNickCount()]
                symbol:@"paintpalette.fill" page:@"nicks"],
        [self divider],
        [self navRow:@"Рамки и бейджи" subtitle:[NSString stringWithFormat:@"Рамка: %@ · Бейджей: %ld", FBWornFrame().length ? FBFrameName(FBWornFrame()) : @"нет", (long)FBOwnedBadges().count]
                symbol:@"checkmark.seal.fill" page:@"social"],
        nil];
    if (!FBNewYearGiftClaimed()) {
        [socialRows addObject:[self divider]];
        [socialRows addObject:[self navRow:@"Новогодний подарок" subtitle:@"Бесплатные бейдж, ник и рамка"
                                   symbol:@"gift.fill" page:@"social"]];
    }
    [socialRows addObject:[self divider]];
    [socialRows addObject:[self navRow:@"Tcoins" subtitle:[NSString stringWithFormat:@"Баланс: %ld", (long)FBCoinBalance()]
                               symbol:@"circle.hexagongrid.fill" page:@"coins"]];
    [self.stack addArrangedSubview:[self cardWithRows:socialRows]];

    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self rowWithTitle:@"Все настройки Femboytt"
                  subtitle:@"Профиль, магазин, иконка, лента, скорость, регион, бэкап и диагностика"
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

    [self.stack addArrangedSubview:[self sectionLabel:@"Профиль и магазин"]];
    [self.stack addArrangedSubview:[self cardWithRows:@[
        [self navRow:@"Профиль и магазин" subtitle:@"Новогодний подарок, рамки, бейджи, ники и Tcoins"
                symbol:@"person.crop.circle" page:@"social"],
        [self divider],
        [self navRow:@"Цветные ники" subtitle:[NSString stringWithFormat:@"У тебя ников: %ld", (long)FBColoredNickCount()]
                symbol:@"paintpalette.fill" page:@"nicks"],
        [self divider],
        [self navRow:@"Рамки" subtitle:[NSString stringWithFormat:@"Надето: %@", FBWornFrame().length ? FBFrameName(FBWornFrame()) : @"ничего"]
                symbol:@"photo.on.rectangle.angled" page:@"frames"],
        [self divider],
        [self navRow:@"Бейджи" subtitle:[NSString stringWithFormat:@"У тебя бейджей: %ld", (long)FBOwnedBadges().count]
                symbol:@"checkmark.seal.fill" page:@"badges"],
        [self divider],
        [self navRow:@"Tcoins" subtitle:[NSString stringWithFormat:@"Баланс: %ld Tcoins", (long)FBCoinBalance()]
                symbol:@"circle.hexagongrid.fill" page:@"coins"],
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
