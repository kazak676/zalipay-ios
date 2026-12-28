//
//  ZPPosterView.h
//  ZalipayIOS
//

#import <UIKit/UIKit.h>
#import "ZPMovie.h"
#import "ZPCatalogItem.h"

@interface ZPPosterView : UIControl

@property (nonatomic, strong) ZPMovie *movie;
@property (nonatomic, strong) ZPCatalogItem *item;

- (instancetype)initWithFrame:(CGRect)frame;

@end
