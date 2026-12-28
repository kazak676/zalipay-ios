//
//  ZPMovie.m
//  ZalipayIOS
//

#import "ZPMovie.h"

@implementation ZPMovie

+ (instancetype)movieWithTitle:(NSString *)title
                      subtitle:(NSString *)subtitle
                        rating:(NSString *)rating
                          year:(NSString *)year
                         badge:(NSString *)badge
                       color1:(UIColor *)color1
                       color2:(UIColor *)color2 {
    ZPMovie *m = [[ZPMovie alloc] init];
    m.title = title;
    m.subtitle = subtitle;
    m.rating = rating;
    m.year = year;
    m.badge = badge;
    m.posterColor1 = color1;
    m.posterColor2 = color2;
    return m;
}

@end
