//
//  ZPFavoritesViewController.m
//  ZalipayIOS
//

#import "ZPFavoritesViewController.h"
#import "ZPColors.h"

@interface ZPFavoritesViewController ()
@property (nonatomic, strong) UILabel *iconLabel;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@end

@implementation ZPFavoritesViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Избранное";
    self.view.backgroundColor = ZPColorBackground();
    self.edgesForExtendedLayout = UIRectEdgeNone;

    self.iconLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.iconLabel.text = @"☆";
    self.iconLabel.font = [UIFont systemFontOfSize:64.0];
    self.iconLabel.textColor = ZPColorAccent();
    self.iconLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.iconLabel];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.titleLabel.text = @"Пока пусто";
    self.titleLabel.font = [UIFont boldSystemFontOfSize:22.0];
    self.titleLabel.textColor = ZPColorText();
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.titleLabel];

    self.subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.subtitleLabel.text = @"Фильмы и сериалы, которые вы добавите\nв избранное, появятся здесь.";
    self.subtitleLabel.font = [UIFont systemFontOfSize:15.0];
    self.subtitleLabel.textColor = ZPColorTextSecondary();
    self.subtitleLabel.textAlignment = NSTextAlignmentCenter;
    self.subtitleLabel.numberOfLines = 0;
    [self.view addSubview:self.subtitleLabel];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat contentH = 180.0;
    CGFloat y = (h - contentH) / 2.0 - 40.0;
    if (y < 40.0) y = 40.0;
    self.iconLabel.frame = CGRectMake(20.0, y, w - 40.0, 72.0);
    self.titleLabel.frame = CGRectMake(20.0, y + 80.0, w - 40.0, 30.0);
    self.subtitleLabel.frame = CGRectMake(32.0, y + 118.0, w - 64.0, 50.0);
}

@end
