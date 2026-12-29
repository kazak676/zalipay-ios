//
//  ZPCatalogViewController.m
//  ZalipayIOS
//

#import "ZPCatalogViewController.h"
#import "ZPColors.h"
#import "ZPAPIClient.h"
#import "ZPCatalogItem.h"
#import "ZPStreamResolver.h"
#import <QuartzCore/QuartzCore.h>
#import <AVKit/AVKit.h>
#import <AVFoundation/AVFoundation.h>

@interface ZPCatalogCell : UITableViewCell
@property (nonatomic, strong) UIImageView *posterView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UILabel *metaLabel;
@property (nonatomic, strong) UILabel *ratingLabel;
@property (nonatomic, strong) UIView *posterPlaceholder;
@property (nonatomic, strong) CAGradientLayer *placeholderGradient;
@property (nonatomic, strong) UILabel *initialsLabel;
@property (nonatomic, copy) NSString *currentPosterURL;
- (void)configureWithItem:(ZPCatalogItem *)item;
@end

@implementation ZPCatalogCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = ZPColorBackground();
        self.contentView.backgroundColor = ZPColorBackground();
        UIView *sel = [[UIView alloc] init];
        sel.backgroundColor = ZPColorSurface();
        self.selectedBackgroundView = sel;

        _posterPlaceholder = [[UIView alloc] initWithFrame:CGRectZero];
        _posterPlaceholder.backgroundColor = ZPColorCard();
        _posterPlaceholder.layer.cornerRadius = 6.0;
        _posterPlaceholder.clipsToBounds = YES;
        [self.contentView addSubview:_posterPlaceholder];

        _placeholderGradient = [CAGradientLayer layer];
        _placeholderGradient.colors = @[(id)ZPColorCard().CGColor, (id)ZPColorSurface().CGColor];
        [_posterPlaceholder.layer addSublayer:_placeholderGradient];

        _initialsLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _initialsLabel.font = [UIFont boldSystemFontOfSize:20.0];
        _initialsLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.18];
        _initialsLabel.textAlignment = NSTextAlignmentCenter;
        [_posterPlaceholder addSubview:_initialsLabel];

        _posterView = [[UIImageView alloc] initWithFrame:CGRectZero];
        _posterView.contentMode = UIViewContentModeScaleAspectFill;
        _posterView.clipsToBounds = YES;
        _posterView.layer.cornerRadius = 6.0;
        _posterView.backgroundColor = [UIColor clearColor];
        [self.contentView addSubview:_posterView];

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.font = [UIFont boldSystemFontOfSize:16.0];
        _titleLabel.textColor = ZPColorText();
        _titleLabel.numberOfLines = 2;
        [self.contentView addSubview:_titleLabel];

        _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _subtitleLabel.font = [UIFont systemFontOfSize:13.0];
        _subtitleLabel.textColor = ZPColorTextSecondary();
        _subtitleLabel.numberOfLines = 1;
        [self.contentView addSubview:_subtitleLabel];

        _metaLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _metaLabel.font = [UIFont systemFontOfSize:12.0];
        _metaLabel.textColor = ZPColorTextSecondary();
        _metaLabel.numberOfLines = 2;
        [self.contentView addSubview:_metaLabel];

        _ratingLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _ratingLabel.font = [UIFont boldSystemFontOfSize:13.0];
        _ratingLabel.textColor = [UIColor colorWithRed:120.0/255.0 green:220.0/255.0 blue:140.0/255.0 alpha:1.0];
        _ratingLabel.textAlignment = NSTextAlignmentRight;
        [self.contentView addSubview:_ratingLabel];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width;
    CGFloat h = self.contentView.bounds.size.height;
    CGFloat pad = 12.0;
    CGFloat posterW = 72.0;
    CGFloat posterH = h - 16.0;
    self.posterPlaceholder.frame = CGRectMake(pad, 8.0, posterW, posterH);
    self.placeholderGradient.frame = self.posterPlaceholder.bounds;
    self.initialsLabel.frame = self.posterPlaceholder.bounds;
    self.posterView.frame = self.posterPlaceholder.frame;

    CGFloat textX = pad + posterW + 12.0;
    CGFloat ratingW = 44.0;
    CGFloat textW = w - textX - pad - ratingW - 4.0;
    self.ratingLabel.frame = CGRectMake(w - pad - ratingW, 10.0, ratingW, 20.0);
    self.titleLabel.frame = CGRectMake(textX, 10.0, textW, 40.0);
    self.subtitleLabel.frame = CGRectMake(textX, 50.0, w - textX - pad, 18.0);
    self.metaLabel.frame = CGRectMake(textX, 70.0, w - textX - pad, 34.0);
}

- (NSString *)initialsForTitle:(NSString *)title {
    if (title.length == 0) return @"Z";
    NSArray *parts = [title componentsSeparatedByString:@" "];
    NSMutableString *s = [NSMutableString string];
    for (NSString *p in parts) {
        if (p.length > 0) {
            [s appendString:[[p substringToIndex:1] uppercaseString]];
            if (s.length >= 2) break;
        }
    }
    return s;
}

- (void)configureWithItem:(ZPCatalogItem *)item {
    self.titleLabel.text = [item displayTitle];
    self.subtitleLabel.text = [item displaySubtitle];
    self.ratingLabel.text = [item displayRating];

    NSMutableArray *meta = [NSMutableArray array];
    if (item.section.length > 0) [meta addObject:item.section];
    if (item.qualityMax.length > 0) [meta addObject:[item.qualityMax uppercaseString]];
    if (item.country.length > 0) [meta addObject:item.country];
    self.metaLabel.text = [meta componentsJoinedByString:@" · "];

    self.initialsLabel.text = [self initialsForTitle:[item displayTitle]];

    NSUInteger hv = [[[item displayTitle] lowercaseString] hash];
    CGFloat hue = (hv % 360) / 360.0;
    UIColor *c1 = [UIColor colorWithHue:hue saturation:0.35 brightness:0.28 alpha:1.0];
    UIColor *c2 = [UIColor colorWithHue:hue saturation:0.25 brightness:0.14 alpha:1.0];
    self.placeholderGradient.colors = @[(id)c1.CGColor, (id)c2.CGColor];

    NSString *posterURL = [item posterURLString];
    self.currentPosterURL = posterURL;
    self.posterView.image = nil;
    self.posterView.hidden = YES;
    self.initialsLabel.hidden = NO;

    if (posterURL.length > 0) {
        UIImage *cached = [[ZPAPIClient sharedClient] cachedImageForURLString:posterURL];
        if (cached) {
            self.posterView.image = cached;
            self.posterView.hidden = NO;
            self.initialsLabel.hidden = YES;
        } else {
            __weak typeof(self) weakSelf = self;
            [[ZPAPIClient sharedClient] loadImageWithURLString:posterURL completion:^(UIImage *image, NSError *error) {
                __strong typeof(weakSelf) strongSelf = weakSelf;
                if (!strongSelf || !image) return;
                if (![strongSelf.currentPosterURL isEqualToString:posterURL]) return;
                strongSelf.posterView.image = image;
                strongSelf.posterView.hidden = NO;
                strongSelf.initialsLabel.hidden = YES;
            }];
        }
    }
}

@end


@interface ZPCatalogViewController () <UITableViewDataSource, UITableViewDelegate, UIAlertViewDelegate>
@property (nonatomic, strong) NSArray *pendingStreams;
@property (nonatomic, strong) UISegmentedControl *typeControl;
@property (nonatomic, strong) UISegmentedControl *sortControl;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIRefreshControl *refreshControl;
@property (nonatomic, strong) NSMutableArray *items;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIActivityIndicatorView *footerSpinner;
@property (nonatomic, assign) NSInteger currentPage;
@property (nonatomic, assign) BOOL hasNext;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, strong) NSURLSessionDataTask *currentTask;
@property (nonatomic, assign) BOOL didLoad;
@end

@implementation ZPCatalogViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Каталог";
    self.view.backgroundColor = ZPColorBackground();
    self.edgesForExtendedLayout = UIRectEdgeNone;

    self.items = [NSMutableArray array];
    self.currentPage = 0;
    self.hasNext = YES;

    self.typeControl = [[UISegmentedControl alloc] initWithItems:@[@"Все", @"Фильмы", @"Сериалы"]];
    self.typeControl.selectedSegmentIndex = 0;
    self.typeControl.tintColor = ZPColorAccent();
    [self.typeControl addTarget:self action:@selector(filtersChanged) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:self.typeControl];

    self.sortControl = [[UISegmentedControl alloc] initWithItems:@[@"Популярное", @"Новинки", @"Рейтинг"]];
    self.sortControl.selectedSegmentIndex = 0;
    self.sortControl.tintColor = ZPColorAccent();
    [self.sortControl addTarget:self action:@selector(filtersChanged) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:self.sortControl];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.statusLabel.font = [UIFont systemFontOfSize:12.0];
    self.statusLabel.textColor = ZPColorTextSecondary();
    self.statusLabel.text = @"Готово к загрузке";
    [self.view addSubview:self.statusLabel];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.backgroundColor = ZPColorBackground();
    self.tableView.separatorColor = ZPColorSeparator();
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.rowHeight = 112.0;
    [self.view addSubview:self.tableView];

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = ZPColorAccent();
    [self.refreshControl addTarget:self action:@selector(reloadFromStart) forControlEvents:UIControlEventValueChanged];
    [self.tableView addSubview:self.refreshControl];

    self.footerSpinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhite];
    self.footerSpinner.hidesWhenStopped = YES;
    self.footerSpinner.frame = CGRectMake(0, 0, self.view.bounds.size.width, 44.0);
    self.tableView.tableFooterView = self.footerSpinner;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (!self.didLoad) {
        self.didLoad = YES;
        [self reloadFromStart];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat pad = 12.0;
    CGFloat y = 8.0;
    self.typeControl.frame = CGRectMake(pad, y, w - pad * 2, 30.0);
    y += 38.0;
    self.sortControl.frame = CGRectMake(pad, y, w - pad * 2, 30.0);
    y += 36.0;
    self.statusLabel.frame = CGRectMake(pad, y, w - pad * 2, 18.0);
    y += 22.0;
    self.tableView.frame = CGRectMake(0, y, w, self.view.bounds.size.height - y);
}

- (NSString *)selectedKind {
    switch (self.typeControl.selectedSegmentIndex) {
        case 1: return @"movie";   // как в APK (sh0.java): kind=movie
        case 2: return @"series";  // как в APK (sh0.java): kind=series
        default: return nil;
    }
}

- (NSString *)selectedSort {
    switch (self.sortControl.selectedSegmentIndex) {
        case 1: return @"new";
        case 2: return @"rating";
        default: return @"popular";
    }
}

- (void)filtersChanged {
    [self reloadFromStart];
}

- (void)reloadFromStart {
    [self.currentTask cancel];
    self.currentTask = nil;
    self.loading = NO;
    self.currentPage = 0;
    self.hasNext = YES;
    [self.items removeAllObjects];
    [self.tableView reloadData];
    [self loadNextPage];
}

- (void)loadNextPage {
    if (self.loading || !self.hasNext) return;
    self.loading = YES;

    NSInteger page = self.currentPage + 1;
    NSString *kind = [self selectedKind];
    NSString *sort = [self selectedSort];

    self.statusLabel.text = [NSString stringWithFormat:@"Загрузка... страница %ld (%@ / %@)", (long)page, kind.length ? kind : @"все", sort];
    self.statusLabel.textColor = ZPColorTextSecondary();
    if (self.items.count == 0) [self.footerSpinner startAnimating];

    __weak typeof(self) weakSelf = self;
    self.currentTask = [[ZPAPIClient sharedClient] fetchCatalogWithKind:kind type:nil section:nil sort:sort page:page completion:^(ZPCatalogResponse *response, NSError *error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        strongSelf.loading = NO;
        [strongSelf.footerSpinner stopAnimating];
        [strongSelf.refreshControl endRefreshing];

        if (error) {
            strongSelf.statusLabel.text = [NSString stringWithFormat:@"Ошибка: %@ (api.zalipay.app/v1/vokino/catalog)", error.localizedDescription];
            strongSelf.statusLabel.textColor = [UIColor colorWithRed:255.0/255.0 green:140.0/255.0 blue:140.0/255.0 alpha:1.0];
            [strongSelf.tableView reloadData];
            return;
        }

        strongSelf.currentPage = page;
        strongSelf.hasNext = response.hasNext;
        if (response.items.count > 0) {
            [strongSelf.items addObjectsFromArray:response.items];
        } else {
            strongSelf.hasNext = NO;
        }

        strongSelf.statusLabel.text = [NSString stringWithFormat:@"Загружено: %lu  |  стр. %ld  |  hasNext: %@  |  %@",
                                       (unsigned long)strongSelf.items.count,
                                       (long)strongSelf.currentPage,
                                       strongSelf.hasNext ? @"да" : @"нет",
                                       sort];
        strongSelf.statusLabel.textColor = [UIColor colorWithRed:120.0/255.0 green:220.0/255.0 blue:140.0/255.0 alpha:1.0];
        [strongSelf.tableView reloadData];
    }];
}

#pragma mark - Table

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cellId = @"ZPCatalogCell";
    ZPCatalogCell *cell = [tableView dequeueReusableCellWithIdentifier:cellId];
    if (!cell) {
        cell = [[ZPCatalogCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cellId];
    }
    ZPCatalogItem *item = self.items[indexPath.row];
    [cell configureWithItem:item];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    ZPCatalogItem *item = self.items[indexPath.row];
    [self resolveStreamsForItem:item];
}

- (void)resolveStreamsForItem:(ZPCatalogItem *)item {
    UIActivityIndicatorView *sp = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhiteLarge];
    sp.center = CGPointMake(self.view.bounds.size.width / 2.0, self.view.bounds.size.height / 2.0);
    sp.tag = 5011;
    [self.view addSubview:sp];
    [sp startAnimating];

    __weak typeof(self) weakSelf = self;
    [[ZPStreamResolver sharedResolver] resolveStreamsForItem:item completion:^(NSArray *streams, NSError *error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        [sp stopAnimating];
        [sp removeFromSuperview];

        if (error || streams.count == 0) {
            NSString *msg = error ? error.localizedDescription : @"Источники не найдены";
            UIAlertView *a = [[UIAlertView alloc] initWithTitle:[item displayTitle]
                                                        message:msg
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
            [a show];
            return;
        }

        strongSelf.pendingStreams = streams;
        ZPStream *first = streams[0];
        NSString *label = first.title.length > 0 ? first.title : (first.quality.length > 0 ? first.quality : @"—");
        NSString *msg = [NSString stringWithFormat:@"Найдено источников: %lu\n%@ · %@\n\n%@",
                         (unsigned long)streams.count,
                         first.provider,
                         label,
                         first.urlString];
        UIAlertView *a = [[UIAlertView alloc] initWithTitle:[item displayTitle]
                                                    message:msg
                                                   delegate:strongSelf
                                          cancelButtonTitle:@"Закрыть"
                                          otherButtonTitles:@"Смотреть", nil];
        a.tag = 7001;
        [a show];
    }];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (alertView.tag == 7001 && buttonIndex != alertView.cancelButtonIndex && self.pendingStreams.count > 0) {
        ZPStream *s = self.pendingStreams[0];
        [self playURLString:s.urlString];
    }
}

- (void)playURLString:(NSString *)urlString {
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) return;
    AVPlayer *player = [AVPlayer playerWithURL:url];
    AVPlayerViewController *vc = [[AVPlayerViewController alloc] init];
    vc.player = player;
    [self presentViewController:vc animated:YES completion:^{
        [player play];
    }];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (self.loading || !self.hasNext) return;
    CGFloat offsetY = scrollView.contentOffset.y;
    CGFloat contentH = scrollView.contentSize.height;
    CGFloat h = scrollView.bounds.size.height;
    if (offsetY > contentH - h - 200.0) {
        [self loadNextPage];
    }
}

@end
