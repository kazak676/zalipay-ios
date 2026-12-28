//
//  ZPHomeViewController.m
//  ZalipayIOS
//

#import "ZPHomeViewController.h"
#import "ZPColors.h"
#import "ZPMovie.h"
#import "ZPPosterView.h"
#import "ZPAPIClient.h"
#import "ZPCatalogItem.h"
#import <QuartzCore/QuartzCore.h>

@interface ZPHomeSection : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *sort;
@property (nonatomic, strong) NSArray *movies; // ZPMovie fallback
@property (nonatomic, strong) NSArray *items;  // ZPCatalogItem loaded
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *moreButton;
@property (nonatomic, strong) UIScrollView *row;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UILabel *errorLabel;
@end

@implementation ZPHomeSection
@end

@interface ZPHomeViewController ()
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIView *contentView;
@property (nonatomic, strong) UIView *heroView;
@property (nonatomic, strong) CAGradientLayer *heroGradient;
@property (nonatomic, strong) CAGradientLayer *heroOverlay;
@property (nonatomic, strong) UILabel *heroBadge;
@property (nonatomic, strong) UILabel *heroTitle;
@property (nonatomic, strong) UILabel *heroSubtitle;
@property (nonatomic, strong) UIButton *heroPlayButton;
@property (nonatomic, strong) UIButton *heroFavButton;
@property (nonatomic, strong) UIImageView *heroImageView;
@property (nonatomic, strong) NSMutableArray *sections;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, assign) BOOL didLoad;
@end

@implementation ZPHomeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = ZPColorBackground();
    self.title = @"Залипай";
    self.edgesForExtendedLayout = UIRectEdgeNone;

    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Обновить" style:UIBarButtonItemStylePlain target:self action:@selector(reloadCatalog)];

    self.sections = [NSMutableArray array];

    self.scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.scrollView.backgroundColor = ZPColorBackground();
    self.scrollView.showsVerticalScrollIndicator = YES;
    self.scrollView.alwaysBounceVertical = YES;
    [self.view addSubview:self.scrollView];

    self.contentView = [[UIView alloc] initWithFrame:CGRectZero];
    [self.scrollView addSubview:self.contentView];

    [self buildHero];
    [self buildSections];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (!self.didLoad) {
        self.didLoad = YES;
        [self reloadCatalog];
    }
}

- (void)buildHero {
    self.heroView = [[UIView alloc] initWithFrame:CGRectZero];
    self.heroView.backgroundColor = ZPColorCard();
    self.heroView.clipsToBounds = YES;
    [self.contentView addSubview:self.heroView];

    self.heroGradient = [CAGradientLayer layer];
    self.heroGradient.colors = @[
        (id)[UIColor colorWithRed:70.0/255.0 green:20.0/255.0 blue:120.0/255.0 alpha:1.0].CGColor,
        (id)[UIColor colorWithRed:20.0/255.0 green:5.0/255.0 blue:45.0/255.0 alpha:1.0].CGColor,
        (id)[UIColor colorWithRed:10.0/255.0 green:0.0/255.0 blue:22.0/255.0 alpha:1.0].CGColor
    ];
    self.heroGradient.startPoint = CGPointMake(0.0, 0.0);
    self.heroGradient.endPoint = CGPointMake(1.0, 1.0);
    [self.heroView.layer addSublayer:self.heroGradient];

    self.heroImageView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.heroImageView.contentMode = UIViewContentModeScaleAspectFill;
    self.heroImageView.clipsToBounds = YES;
    self.heroImageView.alpha = 0.55;
    [self.heroView addSubview:self.heroImageView];

    self.heroOverlay = [CAGradientLayer layer];
    self.heroOverlay.colors = @[
        (id)[UIColor colorWithWhite:0 alpha:0.05].CGColor,
        (id)[UIColor colorWithWhite:0 alpha:0.20].CGColor,
        (id)[UIColor colorWithRed:16.0/255.0 green:0.0/255.0 blue:32.0/255.0 alpha:0.96].CGColor
    ];
    self.heroOverlay.locations = @[@0.0, @0.40, @1.0];
    self.heroOverlay.startPoint = CGPointMake(0.5, 0.0);
    self.heroOverlay.endPoint = CGPointMake(0.5, 1.0);
    [self.heroView.layer addSublayer:self.heroOverlay];

    self.heroBadge = [[UILabel alloc] initWithFrame:CGRectZero];
    self.heroBadge.text = @"  ЗАЛИПАЙ  ";
    self.heroBadge.font = [UIFont boldSystemFontOfSize:11.0];
    self.heroBadge.textColor = [UIColor whiteColor];
    self.heroBadge.backgroundColor = ZPColorAccent();
    self.heroBadge.layer.cornerRadius = 4.0;
    self.heroBadge.clipsToBounds = YES;
    [self.heroView addSubview:self.heroBadge];

    self.heroTitle = [[UILabel alloc] initWithFrame:CGRectZero];
    self.heroTitle.text = @"Фильмы и сериалы";
    self.heroTitle.font = [UIFont boldSystemFontOfSize:32.0];
    self.heroTitle.textColor = ZPColorText();
    self.heroTitle.adjustsFontSizeToFitWidth = YES;
    [self.heroView addSubview:self.heroTitle];

    self.heroSubtitle = [[UILabel alloc] initWithFrame:CGRectZero];
    self.heroSubtitle.text = @"Каталог загружается из API Залипая\n(как в Android-приложении)";
    self.heroSubtitle.font = [UIFont systemFontOfSize:14.0];
    self.heroSubtitle.textColor = ZPColorTextSecondary();
    self.heroSubtitle.numberOfLines = 2;
    [self.heroView addSubview:self.heroSubtitle];

    self.heroPlayButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.heroPlayButton setTitle:@"  Открыть каталог  " forState:UIControlStateNormal];
    [self.heroPlayButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.heroPlayButton.titleLabel.font = [UIFont boldSystemFontOfSize:15.0];
    self.heroPlayButton.backgroundColor = ZPColorAccent();
    self.heroPlayButton.layer.cornerRadius = 6.0;
    [self.heroPlayButton addTarget:self action:@selector(openCatalog) forControlEvents:UIControlEventTouchUpInside];
    [self.heroView addSubview:self.heroPlayButton];

    self.heroFavButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.heroFavButton setTitle:@"  Обновить  " forState:UIControlStateNormal];
    [self.heroFavButton setTitleColor:ZPColorText() forState:UIControlStateNormal];
    self.heroFavButton.titleLabel.font = [UIFont systemFontOfSize:14.0];
    self.heroFavButton.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    self.heroFavButton.layer.cornerRadius = 6.0;
    self.heroFavButton.layer.borderWidth = 1.0;
    self.heroFavButton.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;
    [self.heroFavButton addTarget:self action:@selector(reloadCatalog) forControlEvents:UIControlEventTouchUpInside];
    [self.heroView addSubview:self.heroFavButton];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.statusLabel.text = @"";
    self.statusLabel.font = [UIFont systemFontOfSize:12.0];
    self.statusLabel.textColor = ZPColorTextSecondary();
    self.statusLabel.numberOfLines = 2;
    [self.heroView addSubview:self.statusLabel];
}

- (NSArray *)fallbackSections {
    return @[
        @{
            @"title": @"Новинки",
            @"sort": @"new",
            @"items": @[
                [ZPMovie movieWithTitle:@"Дюна: Часть вторая" subtitle:@"2024 · Фантастика" rating:@"8.6" year:@"2024" badge:@"HD" color1:[UIColor colorWithRed:0.35 green:0.22 blue:0.12 alpha:1.0] color2:[UIColor colorWithRed:0.12 green:0.08 blue:0.06 alpha:1.0]],
                [ZPMovie movieWithTitle:@"Оппенгеймер" subtitle:@"2023 · Драма" rating:@"8.5" year:@"2023" badge:@"4K" color1:[UIColor colorWithRed:0.45 green:0.28 blue:0.10 alpha:1.0] color2:[UIColor colorWithRed:0.10 green:0.07 blue:0.05 alpha:1.0]],
                [ZPMovie movieWithTitle:@"Бедные-несчастные" subtitle:@"2023 · Комедия" rating:@"7.9" year:@"2023" badge:@"" color1:[UIColor colorWithRed:0.18 green:0.32 blue:0.38 alpha:1.0] color2:[UIColor colorWithRed:0.06 green:0.12 blue:0.16 alpha:1.0]],
                [ZPMovie movieWithTitle:@"Наполеон" subtitle:@"2023 · История" rating:@"6.4" year:@"2023" badge:@"" color1:[UIColor colorWithRed:0.20 green:0.20 blue:0.30 alpha:1.0] color2:[UIColor colorWithRed:0.08 green:0.08 blue:0.14 alpha:1.0]],
                [ZPMovie movieWithTitle:@"Годзилла и Конг" subtitle:@"2024 · Боевик" rating:@"6.2" year:@"2024" badge:@"NEW" color1:[UIColor colorWithRed:0.10 green:0.25 blue:0.35 alpha:1.0] color2:[UIColor colorWithRed:0.04 green:0.10 blue:0.16 alpha:1.0]]
            ]
        },
        @{
            @"title": @"Популярное",
            @"sort": @"popular",
            @"items": @[
                [ZPMovie movieWithTitle:@"Интерстеллар" subtitle:@"2014 · Фантастика" rating:@"8.7" year:@"2014" badge:@"" color1:[UIColor colorWithRed:0.08 green:0.18 blue:0.32 alpha:1.0] color2:[UIColor colorWithRed:0.02 green:0.06 blue:0.14 alpha:1.0]],
                [ZPMovie movieWithTitle:@"Бойцовский клуб" subtitle:@"1999 · Триллер" rating:@"8.8" year:@"1999" badge:@"" color1:[UIColor colorWithRed:0.30 green:0.18 blue:0.18 alpha:1.0] color2:[UIColor colorWithRed:0.10 green:0.06 blue:0.06 alpha:1.0]],
                [ZPMovie movieWithTitle:@"Матрица" subtitle:@"1999 · Фантастика" rating:@"8.7" year:@"1999" badge:@"" color1:[UIColor colorWithRed:0.05 green:0.28 blue:0.12 alpha:1.0] color2:[UIColor colorWithRed:0.02 green:0.10 blue:0.05 alpha:1.0]],
                [ZPMovie movieWithTitle:@"Начало" subtitle:@"2010 · Боевик" rating:@"8.8" year:@"2010" badge:@"" color1:[UIColor colorWithRed:0.22 green:0.22 blue:0.28 alpha:1.0] color2:[UIColor colorWithRed:0.08 green:0.08 blue:0.12 alpha:1.0]],
                [ZPMovie movieWithTitle:@"Паразиты" subtitle:@"2019 · Драма" rating:@"8.5" year:@"2019" badge:@"" color1:[UIColor colorWithRed:0.18 green:0.30 blue:0.18 alpha:1.0] color2:[UIColor colorWithRed:0.06 green:0.12 blue:0.06 alpha:1.0]]
            ]
        },
        @{
            @"title": @"Высокий рейтинг",
            @"sort": @"rating",
            @"items": @[
                [ZPMovie movieWithTitle:@"Во все тяжкие" subtitle:@"2008 · Криминал" rating:@"9.5" year:@"2008" badge:@"ТОП" color1:[UIColor colorWithRed:0.18 green:0.30 blue:0.12 alpha:1.0] color2:[UIColor colorWithRed:0.06 green:0.12 blue:0.04 alpha:1.0]],
                [ZPMovie movieWithTitle:@"Чернобыль" subtitle:@"2019 · История" rating:@"9.4" year:@"2019" badge:@"" color1:[UIColor colorWithRed:0.28 green:0.28 blue:0.24 alpha:1.0] color2:[UIColor colorWithRed:0.10 green:0.10 blue:0.08 alpha:1.0]],
                [ZPMovie movieWithTitle:@"Сёгун" subtitle:@"2024 · Драма" rating:@"8.7" year:@"2024" badge:@"NEW" color1:[UIColor colorWithRed:0.38 green:0.20 blue:0.10 alpha:1.0] color2:[UIColor colorWithRed:0.12 green:0.06 blue:0.04 alpha:1.0]],
                [ZPMovie movieWithTitle:@"Медведь" subtitle:@"2022 · Комедия" rating:@"8.6" year:@"2022" badge:@"" color1:[UIColor colorWithRed:0.20 green:0.24 blue:0.28 alpha:1.0] color2:[UIColor colorWithRed:0.08 green:0.10 blue:0.12 alpha:1.0]],
                [ZPMovie movieWithTitle:@"Настоящий детектив" subtitle:@"2014 · Детектив" rating:@"9.0" year:@"2014" badge:@"" color1:[UIColor colorWithRed:0.15 green:0.20 blue:0.18 alpha:1.0] color2:[UIColor colorWithRed:0.05 green:0.08 blue:0.07 alpha:1.0]]
            ]
        }
    ];
}

- (void)buildSections {
    for (UIView *v in [self.contentView.subviews copy]) {
        if (v != self.heroView) [v removeFromSuperview];
    }
    [self.sections removeAllObjects];

    NSArray *defs = [self fallbackSections];
    for (NSDictionary *def in defs) {
        ZPHomeSection *section = [[ZPHomeSection alloc] init];
        section.title = def[@"title"];
        section.sort = def[@"sort"];
        section.movies = def[@"items"];
        section.items = @[];

        section.titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        section.titleLabel.text = section.title;
        section.titleLabel.font = [UIFont boldSystemFontOfSize:20.0];
        section.titleLabel.textColor = ZPColorText();
        [self.contentView addSubview:section.titleLabel];

        section.moreButton = [UIButton buttonWithType:UIButtonTypeCustom];
        [section.moreButton setTitle:@"Все >" forState:UIControlStateNormal];
        [section.moreButton setTitleColor:ZPColorAccent() forState:UIControlStateNormal];
        section.moreButton.titleLabel.font = [UIFont systemFontOfSize:14.0];
        section.moreButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentRight;
        [section.moreButton addTarget:self action:@selector(openCatalog) forControlEvents:UIControlEventTouchUpInside];
        [self.contentView addSubview:section.moreButton];

        section.row = [[UIScrollView alloc] initWithFrame:CGRectZero];
        section.row.showsHorizontalScrollIndicator = NO;
        section.row.backgroundColor = [UIColor clearColor];
        [self.contentView addSubview:section.row];

        section.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhite];
        section.spinner.hidesWhenStopped = YES;
        [self.contentView addSubview:section.spinner];

        section.errorLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        section.errorLabel.font = [UIFont systemFontOfSize:12.0];
        section.errorLabel.textColor = ZPColorTextSecondary();
        section.errorLabel.hidden = YES;
        [self.contentView addSubview:section.errorLabel];

        [self fillSection:section withMovies:section.movies];
        [self.sections addObject:section];
    }
}

- (void)fillSection:(ZPHomeSection *)section withMovies:(NSArray *)movies {
    for (UIView *sub in [section.row.subviews copy]) [sub removeFromSuperview];
    section.items = @[];
    for (ZPMovie *movie in movies) {
        ZPPosterView *poster = [[ZPPosterView alloc] initWithFrame:CGRectZero];
        poster.movie = movie;
        [section.row addSubview:poster];
    }
    [self.view setNeedsLayout];
}

- (void)fillSection:(ZPHomeSection *)section withItems:(NSArray *)items {
    for (UIView *sub in [section.row.subviews copy]) [sub removeFromSuperview];
    section.items = items ? items : @[];
    for (ZPCatalogItem *item in items) {
        ZPPosterView *poster = [[ZPPosterView alloc] initWithFrame:CGRectZero];
        poster.item = item;
        [section.row addSubview:poster];
    }
    [self.view setNeedsLayout];
}

- (void)reloadCatalog {
    self.statusLabel.text = @"Загрузка каталога с api.zalipay.app ...";
    self.statusLabel.textColor = ZPColorTextSecondary();

    for (ZPHomeSection *section in self.sections) {
        section.errorLabel.hidden = YES;
        [section.spinner startAnimating];
    }

    __block NSInteger pending = self.sections.count;
    __block NSInteger okCount = 0;
    __weak typeof(self) weakSelf = self;

    for (ZPHomeSection *section in self.sections) {
        [[ZPAPIClient sharedClient] fetchCatalogWithParams:@{@"sort": (section.sort.length > 0 ? section.sort : @"popular")} page:1 completion:^(ZPCatalogResponse *response, NSError *error) {
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) return;
            [section.spinner stopAnimating];
            pending--;

            if (response.items.count > 0) {
                okCount++;
                [strongSelf fillSection:section withItems:response.items];
                [strongSelf updateHeroWithItem:[response.items firstObject]];
            } else if (error) {
                section.errorLabel.text = [NSString stringWithFormat:@"Ошибка: %@", error.localizedDescription];
                section.errorLabel.hidden = NO;
            } else {
                section.errorLabel.text = @"Пустой ответ";
                section.errorLabel.hidden = NO;
            }

            if (pending <= 0) {
                if (okCount > 0) {
                    strongSelf.statusLabel.text = [NSString stringWithFormat:@"Загружено секций: %ld/%ld (api.zalipay.app/v1/vokino/catalog)", (long)okCount, (long)strongSelf.sections.count];
                    strongSelf.statusLabel.textColor = [UIColor colorWithRed:120.0/255.0 green:220.0/255.0 blue:140.0/255.0 alpha:1.0];
                } else {
                    NSError *e = error;
                    strongSelf.statusLabel.text = [NSString stringWithFormat:@"Не удалось загрузить каталог. %@", e.localizedDescription ? e.localizedDescription : @"Проверьте сеть/доступ к api.zalipay.app"];
                    strongSelf.statusLabel.textColor = [UIColor colorWithRed:255.0/255.0 green:140.0/255.0 blue:140.0/255.0 alpha:1.0];
                }
                [strongSelf.view setNeedsLayout];
            }
        }];
    }
}

- (void)updateHeroWithItem:(ZPCatalogItem *)item {
    if (!item) return;
    if (self.heroTitle.tag == 777) return; // already set by a real item
    self.heroTitle.tag = 777;
    self.heroBadge.text = @"  НОВИНКА  ";
    self.heroTitle.text = [item displayTitle];
    NSString *sub = [item displaySubtitle];
    if (item.about.length > 0) {
        NSString *about = item.about;
        if (about.length > 90) about = [[about substringToIndex:90] stringByAppendingString:@"..."];
        self.heroSubtitle.text = [NSString stringWithFormat:@"%@\n%@", sub, about];
    } else {
        self.heroSubtitle.text = sub;
    }

    NSString *img = item.backdrop.length > 0 ? item.backdrop : [item posterURLString];
    if (img.length == 0 && item.tmdbBackdropPath.length > 0) {
        NSString *p = item.tmdbBackdropPath;
        if (![p hasPrefix:@"http"]) {
            if (![p hasPrefix:@"/"]) p = [@"/" stringByAppendingString:p];
            p = [@"https://image.tmdb.org/t/p/w780" stringByAppendingString:p];
        }
        img = p;
    }
    if (img.length > 0) {
        __weak typeof(self) weakSelf = self;
        [[ZPAPIClient sharedClient] loadImageWithURLString:img completion:^(UIImage *image, NSError *error) {
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf || !image) return;
            strongSelf.heroImageView.image = image;
        }];
    }
    [self.view setNeedsLayout];
}

- (void)openCatalog {
    if (self.tabBarController && self.tabBarController.viewControllers.count > 1) {
        self.tabBarController.selectedIndex = 1;
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    self.scrollView.frame = self.view.bounds;

    CGFloat pad = 16.0;
    CGFloat y = 0.0;

    CGFloat heroH = 320.0;
    if (w > 700) heroH = 420.0;
    self.heroView.frame = CGRectMake(0, 0, w, heroH);
    self.heroGradient.frame = self.heroView.bounds;
    self.heroImageView.frame = self.heroView.bounds;
    self.heroOverlay.frame = self.heroView.bounds;

    CGFloat heroTextW = MIN(w - pad * 2, 520.0);
    CGFloat heroBottom = heroH - 18.0;

    [self.heroPlayButton sizeToFit];
    CGFloat playW = self.heroPlayButton.bounds.size.width + 28.0;
    CGFloat playH = 42.0;
    [self.heroFavButton sizeToFit];
    CGFloat favW = self.heroFavButton.bounds.size.width + 24.0;
    CGFloat favH = 42.0;

    CGFloat buttonsY = heroBottom - playH;
    self.heroPlayButton.frame = CGRectMake(pad, buttonsY, playW, playH);
    self.heroFavButton.frame = CGRectMake(pad + playW + 10.0, buttonsY, favW, favH);

    CGFloat statusH = 16.0;
    CGFloat statusY = buttonsY - 6.0 - statusH;
    self.statusLabel.frame = CGRectMake(pad, statusY, w - pad * 2, statusH);

    CGFloat subtitleH = 40.0;
    CGFloat subtitleY = statusY - 6.0 - subtitleH;
    self.heroSubtitle.frame = CGRectMake(pad, subtitleY, heroTextW, subtitleH);

    CGFloat titleH = 40.0;
    CGFloat titleY = subtitleY - 6.0 - titleH;
    self.heroTitle.frame = CGRectMake(pad, titleY, heroTextW, titleH);

    [self.heroBadge sizeToFit];
    CGFloat badgeW = self.heroBadge.bounds.size.width + 14.0;
    self.heroBadge.frame = CGRectMake(pad, titleY - 10.0 - 22.0, badgeW, 22.0);

    y = heroH + 18.0;

    CGFloat posterW = 120.0;
    if (w > 400) posterW = 130.0;
    if (w > 700) posterW = 150.0;
    CGFloat posterH = posterW * 1.45;
    CGFloat rowH = posterH + 56.0;
    CGFloat gap = 12.0;

    for (ZPHomeSection *s in self.sections) {
        s.titleLabel.frame = CGRectMake(pad, y, w - pad * 2 - 60.0, 26.0);
        s.moreButton.frame = CGRectMake(w - pad - 60.0, y, 60.0, 26.0);
        s.spinner.frame = CGRectMake(w - pad - 84.0, y + 1.0, 20.0, 20.0);
        y += 28.0;
        s.errorLabel.frame = CGRectMake(pad, y, w - pad * 2, s.errorLabel.hidden ? 0 : 16.0);
        if (!s.errorLabel.hidden) y += 18.0;
        y += 6.0;

        s.row.frame = CGRectMake(0, y, w, rowH);
        CGFloat x = pad;
        for (UIView *sub in s.row.subviews) {
            if ([sub isKindOfClass:[ZPPosterView class]]) {
                sub.frame = CGRectMake(x, 0, posterW, rowH);
                x += posterW + gap;
            }
        }
        s.row.contentSize = CGSizeMake(x - gap + pad, rowH);
        y += rowH + 18.0;
    }

    y += 20.0;
    self.contentView.frame = CGRectMake(0, 0, w, y);
    self.scrollView.contentSize = CGSizeMake(w, y);
}

@end
