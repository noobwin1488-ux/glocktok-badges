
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
