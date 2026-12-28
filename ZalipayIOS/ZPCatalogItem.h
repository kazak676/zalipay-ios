//
//  ZPCatalogItem.h
//  ZalipayIOS
//
//  Модель элемента каталога (VokinoItemDto из APK).
//

#import <Foundation/Foundation.h>

@interface ZPCatalogItem : NSObject

@property (nonatomic, copy) NSString *ident;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *originalName;
@property (nonatomic, strong) NSNumber *year;
@property (nonatomic, copy) NSString *about;
@property (nonatomic, copy) NSString *genre;
@property (nonatomic, copy) NSString *country;
@property (nonatomic, strong) NSNumber *age;
@property (nonatomic, strong) NSNumber *runtime;
@property (nonatomic, strong) NSNumber *ratingKp;
@property (nonatomic, strong) NSNumber *ratingImdb;
@property (nonatomic, strong) NSNumber *zpRating;
@property (nonatomic, copy) NSString *poster;
@property (nonatomic, copy) NSString *backdrop;
@property (nonatomic, copy) NSString *tmdbPosterPath;
@property (nonatomic, copy) NSString *tmdbBackdropPath;
@property (nonatomic, strong) NSNumber *kpId;
@property (nonatomic, strong) NSNumber *tmdbId;
@property (nonatomic, copy) NSString *imdbId;
@property (nonatomic, copy) NSString *section;
@property (nonatomic, copy) NSString *qualityMax;
@property (nonatomic, assign) BOOL isSeries;
@property (nonatomic, assign) BOOL available;
@property (nonatomic, strong) NSNumber *detailsId;

+ (instancetype)itemFromDictionary:(NSDictionary *)dict;
- (NSString *)displayTitle;
- (NSString *)displaySubtitle;
- (NSString *)displayRating;
- (NSString *)posterURLString;
- (NSString *)detailsPath; // "movie/{id}" or "serial/{id}"

@end
