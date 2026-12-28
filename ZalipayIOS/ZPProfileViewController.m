//
//  ZPProfileViewController.m
//  ZalipayIOS
//

#import "ZPProfileViewController.h"
#import "ZPColors.h"
#import "ZPAPIClient.h"
#import "ZPCatalogItem.h"
#import "ZPProfileStore.h"
#import "ZPOnboardingViewController.h"

static NSString * const ZPDefaultsBaseURLKey = @"zp_api_base_url";
static NSString * const ZPDefaultsApiKeyKey  = @"zp_api_key";

@interface ZPProfileViewController () <UITableViewDataSource, UITableViewDelegate, UIAlertViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSArray *sections;
@property (nonatomic, strong) UIView *headerView;
@property (nonatomic, assign) NSInteger editingMode; // 1=baseURL, 2=apiKey
@end

@implementation ZPProfileViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Профиль";
    self.view.backgroundColor = ZPColorBackground();
    self.edgesForExtendedLayout = UIRectEdgeNone;

    [self rebuildSections];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleGrouped];
    self.tableView.backgroundColor = ZPColorBackground();
    self.tableView.separatorColor = ZPColorSeparator();
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.view addSubview:self.tableView];

    [self buildHeader];
    self.tableView.tableHeaderView = self.headerView;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self rebuildSections];
    [self updateHeader];
    [self.tableView reloadData];
}

- (void)updateHeader {
    ZPProfile *p = [[ZPProfileStore sharedStore] currentProfile];
    NSString *name = p ? p.name : @"Профиль";
    UILabel *nameLabel = (UILabel *)[self.headerView viewWithTag:1002];
    if ([nameLabel isKindOfClass:[UILabel class]]) nameLabel.text = name;
    UILabel *letter = (UILabel *)[self.headerView viewWithTag:1003];
    if ([letter isKindOfClass:[UILabel class]]) {
        letter.text = name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"П";
    }
}

- (NSString *)currentBaseURL {
    NSString *v = [[NSUserDefaults standardUserDefaults] stringForKey:ZPDefaultsBaseURLKey];
    return v.length > 0 ? v : @"https://api.zalipay.app";
}

- (NSString *)currentApiKeyMasked {
    NSString *v = [[NSUserDefaults standardUserDefaults] stringForKey:ZPDefaultsApiKeyKey];
    if (v.length == 0) return @"не задан";
    if (v.length <= 8) return @"***";
    return [NSString stringWithFormat:@"%@...%@", [v substringToIndex:4], [v substringFromIndex:v.length - 4]];
}

- (void)rebuildSections {
    self.sections = @[
        @{
            @"title": @"АККАУНТ",
            @"items": @[
                @{@"title": @"Мой профиль", @"detail": [[[ZPProfileStore sharedStore] currentProfile] name] ?: @"Профиль", @"action": @""},
                @{@"title": @"История", @"detail": @"", @"action": @""},
                @{@"title": @"Избранное", @"detail": @"", @"action": @""}
            ]
        },
        @{
            @"title": @"ПРОФИЛИ",
            @"items": @[
                @{@"title": @"Новый профиль", @"detail": @"", @"action": @"newprofile"},
                @{@"title": @"Сменить профиль", @"detail": [NSString stringWithFormat:@"%lu", (unsigned long)[[ZPProfileStore sharedStore] profiles].count], @"action": @"switchprofile"}
            ]
        },
        @{
            @"title": @"API (КАТАЛОГ)",
            @"items": @[
                @{@"title": @"Base URL", @"detail": [self currentBaseURL], @"action": @"base"},
                @{@"title": @"X-Zalipay-Key", @"detail": [self currentApiKeyMasked], @"action": @"key"},
                @{@"title": @"Сбросить API настройки", @"detail": @"", @"action": @"reset"},
                @{@"title": @"Проверить загрузку", @"detail": @"", @"action": @"test"}
            ]
        },
        @{
            @"title": @"НАСТРОЙКИ",
            @"items": @[
                @{@"title": @"Плеер", @"detail": @"", @"action": @""},
                @{@"title": @"Качество видео", @"detail": @"Авто", @"action": @""},
                @{@"title": @"Язык", @"detail": @"Русский", @"action": @""}
            ]
        },
        @{
            @"title": @"О ПРИЛОЖЕНИИ",
            @"items": @[
                @{@"title": @"Версия", @"detail": @"1.2.2 (код 261219)", @"action": @""},
                @{@"title": @"Залипай", @"detail": @"Фильмы и сериалы", @"action": @""}
            ]
        }
    ];
}

- (void)buildHeader {
    CGFloat w = self.view.bounds.size.width;
    if (w <= 0) w = 320.0;
    self.headerView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 170.0)];
    self.headerView.backgroundColor = ZPColorBackground();

    UIView *avatar = [[UIView alloc] initWithFrame:CGRectMake((w - 72.0) / 2.0, 24.0, 72.0, 72.0)];
    avatar.backgroundColor = ZPColorCard();
    avatar.layer.cornerRadius = 36.0;
    avatar.layer.borderWidth = 2.0;
    avatar.layer.borderColor = ZPColorAccent().CGColor;
    avatar.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    avatar.tag = 1001;
    [self.headerView addSubview:avatar];

    UILabel *avatarLetter = [[UILabel alloc] initWithFrame:avatar.bounds];
    avatarLetter.tag = 1003;
    avatarLetter.text = @"П";
    avatarLetter.font = [UIFont boldSystemFontOfSize:30.0];
    avatarLetter.textColor = ZPColorAccent();
    avatarLetter.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:avatarLetter];

    UILabel *name = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 104.0, w - 40.0, 26.0)];
    name.tag = 1002;
    name.text = [[[ZPProfileStore sharedStore] currentProfile] name] ?: @"Профиль";
    name.font = [UIFont boldSystemFontOfSize:20.0];
    name.textColor = ZPColorText();
    name.textAlignment = NSTextAlignmentCenter;
    name.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.headerView addSubview:name];

    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 132.0, w - 40.0, 20.0)];
    sub.text = @"Локальный профиль · это устройство";
    sub.font = [UIFont systemFontOfSize:13.0];
    sub.textColor = ZPColorTextSecondary();
    sub.textAlignment = NSTextAlignmentCenter;
    sub.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.headerView addSubview:sub];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.tableView.frame = self.view.bounds;
    if (self.headerView && fabs(self.headerView.bounds.size.width - self.view.bounds.size.width) > 1.0) {
        CGFloat w = self.view.bounds.size.width;
        CGRect f = self.headerView.frame;
        f.size.width = w;
        self.headerView.frame = f;
        UIView *avatar = [self.headerView viewWithTag:1001];
        if (avatar) {
            avatar.frame = CGRectMake((w - 72.0) / 2.0, 24.0, 72.0, 72.0);
        }
        self.tableView.tableHeaderView = self.headerView;
    }
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return self.sections.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self.sections[section][@"items"] count];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return self.sections[section][@"title"];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return 48.0;
}

- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section {
    if ([view isKindOfClass:[UITableViewHeaderFooterView class]]) {
        UITableViewHeaderFooterView *hv = (UITableViewHeaderFooterView *)view;
        hv.textLabel.textColor = ZPColorTextSecondary();
        hv.textLabel.font = [UIFont boldSystemFontOfSize:12.0];
    }
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cellId = @"ProfileCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellId];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:cellId];
        cell.textLabel.font = [UIFont systemFontOfSize:16.0];
        cell.detailTextLabel.font = [UIFont systemFontOfSize:13.0];
        UIView *sel = [[UIView alloc] init];
        sel.backgroundColor = ZPColorCard();
        cell.selectedBackgroundView = sel;
    }
    NSDictionary *item = self.sections[indexPath.section][@"items"][indexPath.row];
    cell.textLabel.text = item[@"title"];
    NSString *detail = item[@"detail"];
    NSString *action = item[@"action"];
    cell.detailTextLabel.text = detail;
    cell.detailTextLabel.numberOfLines = 1;

    if ([action isEqualToString:@"test"] || [action isEqualToString:@"reset"] || [action isEqualToString:@"base"] || [action isEqualToString:@"key"]) {
        cell.backgroundColor = ZPColorSurface();
        cell.textLabel.textColor = ZPColorAccent();
        cell.detailTextLabel.textColor = ZPColorTextSecondary();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    } else if (detail.length == 0) {
        cell.backgroundColor = ZPColorSurface();
        cell.textLabel.textColor = ZPColorText();
        cell.detailTextLabel.textColor = ZPColorTextSecondary();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    } else {
        cell.backgroundColor = ZPColorSurface();
        cell.textLabel.textColor = ZPColorText();
        cell.detailTextLabel.textColor = ZPColorTextSecondary();
        if ([item[@"title"] isEqualToString:@"Версия"] || [item[@"title"] isEqualToString:@"Залипай"]) {
            cell.accessoryType = UITableViewCellAccessoryNone;
        } else {
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        }
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *item = self.sections[indexPath.section][@"items"][indexPath.row];
    NSString *action = item[@"action"];

    if ([action isEqualToString:@"base"]) {
        self.editingMode = 1;
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Base URL"
                                                        message:@"Например: https://api.zalipay.app"
                                                       delegate:self
                                              cancelButtonTitle:@"Отмена"
                                              otherButtonTitles:@"Сохранить", nil];
        alert.alertViewStyle = UIAlertViewStylePlainTextInput;
        UITextField *tf = [alert textFieldAtIndex:0];
        tf.text = [self currentBaseURL];
        tf.keyboardType = UIKeyboardTypeURL;
        [alert show];
        return;
    }
    if ([action isEqualToString:@"key"]) {
        self.editingMode = 2;
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"X-Zalipay-Key"
                                                        message:@"Ключ API (из APK / актуальный). Оставьте пустым, чтобы не отправлять."
                                                       delegate:self
                                              cancelButtonTitle:@"Отмена"
                                              otherButtonTitles:@"Сохранить", nil];
        alert.alertViewStyle = UIAlertViewStylePlainTextInput;
        UITextField *tf = [alert textFieldAtIndex:0];
        tf.text = [[NSUserDefaults standardUserDefaults] stringForKey:ZPDefaultsApiKeyKey];
        tf.autocorrectionType = UITextAutocorrectionTypeNo;
        tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
        [alert show];
        return;
    }
    if ([action isEqualToString:@"reset"]) {
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:ZPDefaultsBaseURLKey];
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:ZPDefaultsApiKeyKey];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [[ZPAPIClient sharedClient] reloadSettings];
        [self rebuildSections];
        [self.tableView reloadData];
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Сброшено"
                                                        message:@"Base URL и X-Zalipay-Key сброшены к значениям по умолчанию."
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        [alert show];
        return;
    }
    if ([action isEqualToString:@"test"]) {
        [self testCatalog];
        return;
    }
    if ([action isEqualToString:@"newprofile"]) {
        ZPOnboardingViewController *onb = [[ZPOnboardingViewController alloc] init];
        onb.standalone = YES;
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:onb];
        nav.navigationBar.barTintColor = ZPColorBackground();
        nav.navigationBar.tintColor = ZPColorAccent();
        nav.navigationBar.barStyle = UIBarStyleBlack;
        nav.navigationBar.translucent = NO;
        [self presentViewController:nav animated:YES completion:nil];
        return;
    }
    if ([action isEqualToString:@"switchprofile"]) {
        NSArray *profiles = [[ZPProfileStore sharedStore] profiles];
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Профили" message:nil delegate:self cancelButtonTitle:@"Отмена" otherButtonTitles:nil];
        alert.tag = 9001;
        for (ZPProfile *pr in profiles) [alert addButtonWithTitle:pr.name];
        [alert show];
        return;
    }
}

- (void)alertView:(UIAlertView *)alertView didDismissWithButtonIndex:(NSInteger)buttonIndex {
    if (alertView.tag == 9001) {
        if (buttonIndex != alertView.cancelButtonIndex) {
            [[ZPProfileStore sharedStore] selectProfileAtIndex:buttonIndex - 1];
            [self updateHeader];
            [self rebuildSections];
            [self.tableView reloadData];
        }
        return;
    }
    if (buttonIndex != alertView.firstOtherButtonIndex) return;
    NSString *text = [[alertView textFieldAtIndex:0].text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (self.editingMode == 1) {
        if (text.length == 0) text = @"https://api.zalipay.app";
        [[NSUserDefaults standardUserDefaults] setObject:text forKey:ZPDefaultsBaseURLKey];
    } else if (self.editingMode == 2) {
        if (text.length > 0) {
            [[NSUserDefaults standardUserDefaults] setObject:text forKey:ZPDefaultsApiKeyKey];
        } else {
            [[NSUserDefaults standardUserDefaults] removeObjectForKey:ZPDefaultsApiKeyKey];
        }
    }
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[ZPAPIClient sharedClient] reloadSettings];
    [self rebuildSections];
    [self.tableView reloadData];
    self.editingMode = 0;
}

- (void)testCatalog {
    UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhiteLarge];
    spinner.center = CGPointMake(self.view.bounds.size.width / 2.0, self.view.bounds.size.height / 2.0);
    spinner.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [self.view addSubview:spinner];
    [spinner startAnimating];

    __weak typeof(self) weakSelf = self;
    [[ZPAPIClient sharedClient] fetchCatalogWithParams:@{@"sort": @"popular"} page:1 completion:^(ZPCatalogResponse *response, NSError *error) {
        [spinner stopAnimating];
        [spinner removeFromSuperview];
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        if (error) {
            UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Ошибка загрузки"
                                                            message:error.localizedDescription
                                                           delegate:nil
                                                  cancelButtonTitle:@"OK"
                                                  otherButtonTitles:nil];
            [alert show];
            return;
        }
        ZPCatalogItem *first = response.items.count > 0 ? response.items[0] : nil;
        NSString *msg = [NSString stringWithFormat:@"OK. Страница: %ld, items: %lu, hasNext: %@\n\nПервый: %@",
                         (long)response.page,
                         (unsigned long)response.items.count,
                         response.hasNext ? @"да" : @"нет",
                         first ? [first displayTitle] : @"-"];
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Каталог"
                                                        message:msg
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        [alert show];
    }];
}

@end
