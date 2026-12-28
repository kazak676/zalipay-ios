//
//  ZPMovie.h
//  ZalipayIOS
//

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@interface ZPMovie : NSObject

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *rating;
@property (nonatomic, copy) NSString *year;
@property (nonatomic, copy) NSString *badge;
@property (nonatomic, strong) UIColor *posterColor1;
@property (nonatomic, strong) UIColor *posterColor2;

+ (instancetype)movieWithTitle:(NSString *)title
                      subtitle:(NSString *)subtitle
                        rating:(NSString *)rating
                          year:(NSString *)year
                         badge:(NSString *)badge
                       color1:(UIColor *)color1
                       color2:(UIColor *)color2;

@end
