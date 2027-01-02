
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
    [self.stack addArrangedSubview:[self sectionLabel:@"Профиль и магазин"]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"В iOS 0.3 добавлены рамки, бейджи, цветные ники и Tcoins: новогодний подарок, магазин, 4 цветные точки и выбор ника. Инвентарь и Tcoins хранятся локально на этом телефоне. Цвета ников и бейджи применяются к подписям с узнаваемым ником; на некоторых нативных экранах TikTok разметка может отличаться."]];
    [self.stack addArrangedSubview:[self sectionLabel:@"Только в Android-версии"]];
    [self.stack addArrangedSubview:[self noteLabel:
        @"Кастомные шрифты и темы, значки профиля, подписи и серии, ИИ-помощник, спонсор-блок, плагины, скрытие вкладок «Друзья/Подписки», очистка ссылок, вибрация в ритм и расширенные жесты пока недоступны на iOS."]];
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
    else if ([self.page isEqualToString:@"social"]) [self buildSocial];
    else if ([self.page isEqualToString:@"frames"]) [self buildFrames];
    else if ([self.page isEqualToString:@"badges"]) [self buildBadges];
    else if ([self.page isEqualToString:@"nicks"]) [self buildNicks];
    else if ([self.page isEqualToString:@"nickshop"]) [self buildNickShop];
    else if ([self.page isEqualToString:@"coins"]) [self buildCoins];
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
