//
//  ZPPosterView.m
//  ZalipayIOS
//

#import "ZPPosterView.h"
#import "ZPColors.h"
#import "ZPAPIClient.h"
#import <QuartzCore/QuartzCore.h>

@interface ZPPosterView ()
@property (nonatomic, strong) CAGradientLayer *gradient;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *metaLabel;
@property (nonatomic, strong) UILabel *ratingLabel;
@property (nonatomic, strong) UILabel *badgeLabel;
@property (nonatomic, strong) UIView *badgeContainer;
@property (nonatomic, strong) UIView *posterContainer;
@property (nonatomic, strong) UILabel *initialsLabel;
@property (nonatomic, strong) UIImageView *posterImageView;
@property (nonatomic, copy) NSString *currentPosterURL;
@end

@implementation ZPPosterView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];

        _posterContainer = [[UIView alloc] initWithFrame:CGRectZero];
        _posterContainer.backgroundColor = ZPColorCard();
        _posterContainer.layer.cornerRadius = 8.0;
        _posterContainer.layer.masksToBounds = YES;
        [self addSubview:_posterContainer];

        _gradient = [CAGradientLayer layer];
        _gradient.startPoint = CGPointMake(0.2, 0.0);
        _gradient.endPoint = CGPointMake(0.8, 1.0);
        [_posterContainer.layer addSublayer:_gradient];

        _initialsLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _initialsLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.18];
        _initialsLabel.font = [UIFont boldSystemFontOfSize:34.0];
        _initialsLabel.textAlignment = NSTextAlignmentCenter;
        [_posterContainer addSubview:_initialsLabel];

        _posterImageView = [[UIImageView alloc] initWithFrame:CGRectZero];
        _posterImageView.contentMode = UIViewContentModeScaleAspectFill;
        _posterImageView.clipsToBounds = YES;
        _posterImageView.backgroundColor = [UIColor clearColor];
        [_posterContainer addSubview:_posterImageView];

        _badgeContainer = [[UIView alloc] initWithFrame:CGRectZero];
        _badgeContainer.backgroundColor = ZPColorAccent();
        _badgeContainer.layer.cornerRadius = 4.0;
        _badgeContainer.hidden = YES;
        [_posterContainer addSubview:_badgeContainer];

        _badgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _badgeLabel.textColor = [UIColor whiteColor];
        _badgeLabel.font = [UIFont boldSystemFontOfSize:10.0];
        _badgeLabel.textAlignment = NSTextAlignmentCenter;
        [_badgeContainer addSubview:_badgeLabel];

        _ratingLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _ratingLabel.textColor = [UIColor colorWithRed:120.0/255.0 green:220.0/255.0 blue:140.0/255.0 alpha:1.0];
        _ratingLabel.font = [UIFont boldSystemFontOfSize:12.0];
        _ratingLabel.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.45];
        _ratingLabel.textAlignment = NSTextAlignmentCenter;
        _ratingLabel.layer.cornerRadius = 4.0;
        _ratingLabel.layer.masksToBounds = YES;
        [_posterContainer addSubview:_ratingLabel];

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.textColor = ZPColorText();
        _titleLabel.font = [UIFont systemFontOfSize:13.0];
        _titleLabel.numberOfLines = 2;
        [self addSubview:_titleLabel];

        _metaLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _metaLabel.textColor = ZPColorTextSecondary();
        _metaLabel.font = [UIFont systemFontOfSize:11.0];
        [self addSubview:_metaLabel];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    CGFloat posterH = w * 1.45;
    self.posterContainer.frame = CGRectMake(0, 0, w, posterH);
    self.gradient.frame = self.posterContainer.bounds;
    self.posterImageView.frame = self.posterContainer.bounds;
    self.initialsLabel.frame = self.posterContainer.bounds;

    if (!self.badgeContainer.hidden) {
        [self.badgeLabel sizeToFit];
        CGFloat bw = self.badgeLabel.bounds.size.width + 10.0;
        CGFloat bh = 18.0;
        self.badgeContainer.frame = CGRectMake(6, 6, bw, bh);
        self.badgeLabel.frame = self.badgeContainer.bounds;
    }

    if (self.ratingLabel.text.length > 0) {
        CGFloat rw = 38.0;
        CGFloat rh = 20.0;
        self.ratingLabel.frame = CGRectMake(w - rw - 6, posterH - rh - 6, rw, rh);
        self.ratingLabel.hidden = NO;
    } else {
        self.ratingLabel.hidden = YES;
    }

    CGFloat textY = posterH + 6.0;
    self.titleLabel.frame = CGRectMake(0, textY, w, 34.0);
    self.metaLabel.frame = CGRectMake(0, textY + 34.0, w, 14.0);
}

- (void)setMovie:(ZPMovie *)movie {
    _movie = movie;
    _item = nil;
    self.currentPosterURL = nil;
    self.posterImageView.image = nil;
    self.posterImageView.hidden = YES;
    self.titleLabel.text = movie.title;
    self.metaLabel.text = movie.subtitle;
    self.ratingLabel.text = movie.rating;
    self.badgeLabel.text = movie.badge;
    self.badgeContainer.hidden = (movie.badge.length == 0);
    self.initialsLabel.text = [self initialsForTitle:movie.title];
    self.initialsLabel.hidden = NO;

    UIColor *c1 = movie.posterColor1 ? movie.posterColor1 : ZPColorCard();
    UIColor *c2 = movie.posterColor2 ? movie.posterColor2 : ZPColorSurface();
    self.gradient.colors = @[(id)c1.CGColor, (id)c2.CGColor];
    [self setNeedsLayout];
}

- (void)setItem:(ZPCatalogItem *)item {
    _item = item;
    _movie = nil;
    self.titleLabel.text = [item displayTitle];
    self.metaLabel.text = [item displaySubtitle];
    self.ratingLabel.text = [item displayRating];

    NSString *badge = @"";
    if (item.qualityMax.length > 0) badge = [item.qualityMax uppercaseString];
    else if (item.isSeries) badge = @"СЕРИАЛ";
    self.badgeLabel.text = badge;
    self.badgeContainer.hidden = (badge.length == 0);
    self.initialsLabel.text = [self initialsForTitle:[item displayTitle]];

    // deterministic gradient from title
    NSUInteger h = [[[item displayTitle] lowercaseString] hash];
    CGFloat hue = (h % 360) / 360.0;
    UIColor *c1 = [UIColor colorWithHue:hue saturation:0.35 brightness:0.28 alpha:1.0];
    UIColor *c2 = [UIColor colorWithHue:hue saturation:0.25 brightness:0.14 alpha:1.0];
    self.gradient.colors = @[(id)c1.CGColor, (id)c2.CGColor];

    NSString *posterURL = [item posterURLString];
    self.currentPosterURL = posterURL;
    self.posterImageView.image = nil;
    self.posterImageView.hidden = YES;
    self.initialsLabel.hidden = NO;

    if (posterURL.length > 0) {
        UIImage *cached = [[ZPAPIClient sharedClient] cachedImageForURLString:posterURL];
        if (cached) {
            self.posterImageView.image = cached;
            self.posterImageView.hidden = NO;
            self.initialsLabel.hidden = YES;
        } else {
            __weak typeof(self) weakSelf = self;
            [[ZPAPIClient sharedClient] loadImageWithURLString:posterURL completion:^(UIImage *image, NSError *error) {
                __strong typeof(weakSelf) strongSelf = weakSelf;
                if (!strongSelf) return;
                if (!image) return;
                if (![strongSelf.currentPosterURL isEqualToString:posterURL]) return;
                strongSelf.posterImageView.image = image;
                strongSelf.posterImageView.hidden = NO;
                strongSelf.initialsLabel.hidden = YES;
            }];
        }
    }

    [self setNeedsLayout];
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

@end
