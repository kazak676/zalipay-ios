//
//  ZPAPIClient.h
//  ZalipayIOS
//
//  Сетевой клиент каталога (протокол APK: /v1/vokino/catalog + /v1/session).
//

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@class ZPCatalogItem;

@interface ZPCatalogResponse : NSObject
@property (nonatomic, assign) NSInteger page;
@property (nonatomic, assign) BOOL hasNext;
@property (nonatomic, strong) NSArray *items; // ZPCatalogItem
@end

typedef void (^ZPCatalogCompletion)(ZPCatalogResponse *response, NSError *error);
typedef void (^ZPImageCompletion)(UIImage *image, NSError *error);

@interface ZPAPIClient : NSObject

+ (instancetype)sharedClient;

@property (nonatomic, copy) NSString *baseURL;      // default: https://api.zalipay.app
@property (nonatomic, copy) NSString *apiKey;       // optional X-Zalipay-Key (по умолчанию — ключ из APK)

- (void)reloadSettings;
- (NSURLSessionDataTask *)fetchCatalogWithKind:(NSString *)kind
                                          type:(NSString *)type
                                       section:(NSString *)section
                                          sort:(NSString *)sort
                                          page:(NSInteger)page
                                    completion:(ZPCatalogCompletion)completion;

- (NSURLSessionDataTask *)fetchCatalogWithParams:(NSDictionary *)params
                                             page:(NSInteger)page
                                       completion:(ZPCatalogCompletion)completion;

- (void)loadImageWithURLString:(NSString *)urlString completion:(ZPImageCompletion)completion;
- (UIImage *)cachedImageForURLString:(NSString *)urlString;

@end
