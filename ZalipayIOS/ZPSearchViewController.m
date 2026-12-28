//
//  ZPSearchViewController.m
//  ZalipayIOS
//

#import "ZPSearchViewController.h"
#import "ZPColors.h"

@interface ZPSearchViewController () <UISearchBarDelegate, UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSArray *suggestions;
@property (nonatomic, strong) UILabel *hintLabel;
@end

@implementation ZPSearchViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Поиск";
    self.view.backgroundColor = ZPColorBackground();
    self.edgesForExtendedLayout = UIRectEdgeNone;

    self.suggestions = @[
        @"Дюна: Часть вторая",
        @"Сёгун",
        @"Оппенгеймер",
        @"Во все тяжкие",
        @"Интерстеллар",
        @"Медведь",
        @"Наполеон",
        @"Настоящий детектив"
    ];

    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectZero];
    self.searchBar.placeholder = @"Фильмы, сериалы, персоны";
    self.searchBar.delegate = self;
    self.searchBar.barTintColor = ZPColorBackground();
    self.searchBar.backgroundColor = ZPColorBackground();
    // iOS 7/8 style
    self.searchBar.searchBarStyle = UISearchBarStyleMinimal;
    [self.searchBar sizeToFit];

    // Make text field readable on dark background
    for (UIView *sub in self.searchBar.subviews) {
        for (UIView *sub2 in sub.subviews) {
            if ([sub2 isKindOfClass:[UITextField class]]) {
                UITextField *tf = (UITextField *)sub2;
                tf.textColor = ZPColorText();
                tf.backgroundColor = ZPColorCard();
                tf.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"Фильмы, сериалы, персоны" attributes:@{NSForegroundColorAttributeName: ZPColorTextSecondary()}];
            }
        }
    }

    [self.view addSubview:self.searchBar];

    self.hintLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.hintLabel.text = @"Популярные запросы";
    self.hintLabel.textColor = ZPColorTextSecondary();
    self.hintLabel.font = [UIFont boldSystemFontOfSize:13.0];
    [self.view addSubview:self.hintLabel];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.backgroundColor = ZPColorBackground();
    self.tableView.separatorColor = ZPColorSeparator();
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    UIView *footer = [[UIView alloc] initWithFrame:CGRectZero];
    self.tableView.tableFooterView = footer;
    [self.view addSubview:self.tableView];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat pad = 8.0;
    self.searchBar.frame = CGRectMake(0, pad, w, 44.0);
    self.hintLabel.frame = CGRectMake(16.0, pad + 52.0, w - 32.0, 24.0);
    CGFloat tableY = pad + 52.0 + 28.0;
    self.tableView.frame = CGRectMake(0, tableY, w, self.view.bounds.size.height - tableY);
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.suggestions.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cellId = @"SearchCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellId];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cellId];
        cell.backgroundColor = ZPColorBackground();
        cell.textLabel.textColor = ZPColorText();
        cell.textLabel.font = [UIFont systemFontOfSize:16.0];
        UIView *sel = [[UIView alloc] init];
        sel.backgroundColor = ZPColorSurface();
        cell.selectedBackgroundView = sel;
    }
    cell.textLabel.text = [NSString stringWithFormat:@"🔎  %@", self.suggestions[indexPath.row]];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    self.searchBar.text = self.suggestions[indexPath.row];
    [self.searchBar resignFirstResponder];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
}

@end
