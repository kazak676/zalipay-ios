//
//  ZPAPIClient.m
//  ZalipayIOS
//

#import "ZPAPIClient.h"
#import "ZPCatalogItem.h"

static NSString * const ZPDefaultsBaseURLKey = @"zp_api_base_url";
static NSString * const ZPDefaultsApiKeyKey  = @"zp_api_key";

@implementation ZPCatalogResponse
@end

@interface ZPAPIClient () <NSURLSessionDelegate, NSURLSessionTaskDelegate>
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, strong) NSCache *imageCache;
@property (nonatomic, strong) NSMutableDictionary *imageCallbacks; // url -> array of callbacks
@end

@implementation ZPAPIClient

+ (instancetype)sharedClient {
    static ZPAPIClient *client = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        client = [[ZPAPIClient alloc] init];
    });
    return client;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
        config.timeoutIntervalForRequest = 20.0;
        config.timeoutIntervalForResource = 30.0;
        config.HTTPAdditionalHeaders = @{
            @"Accept": @"application/json",
            @"User-Agent": @"ZalipayIOS/1.2.2 (iOS 8; Zaliport)"
        };
        self.session = [NSURLSession sessionWithConfiguration:config delegate:self delegateQueue:nil];
        self.imageCache = [[NSCache alloc] init];
        self.imageCache.countLimit = 300;
        self.imageCallbacks = [NSMutableDictionary dictionary];
        [self reloadSettings];
    }
    return self;
}

- (void)reloadSettings {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    NSString *base = [d stringForKey:ZPDefaultsBaseURLKey];
    NSString *key = [d stringForKey:ZPDefaultsApiKeyKey];
    self.baseURL = (base.length > 0) ? base : @"https://api.zalipay.app";
    self.apiKey = (key.length > 0) ? key : nil;
}

- (BOOL)shouldTrustHost:(NSString *)host {
    if (host.length == 0) return NO;
    NSString *h = [host lowercaseString];
    // Ограничиваем обход SSL только нашими API/картинками (помогает на iOS 8 эмуляторе со старым trust store).
    if ([h isEqualToString:@"api.zalipay.app"]) return YES;
    if ([h hasSuffix:@".zalipay.app"]) return YES;
    if ([h isEqualToString:@"image.tmdb.org"]) return YES;
    if ([h hasSuffix:@".tmdb.org"]) return YES;
    return NO;
}

- (void)URLSession:(NSURLSession *)session didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge
 completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition disposition, NSURLCredential *credential))completionHandler {
    NSString *host = challenge.protectionSpace.host;
    if ([challenge.protectionSpace.authenticationMethod isEqualToString:NSURLAuthenticationMethodServerTrust] &&
        [self shouldTrustHost:host]) {
        SecTrustRef trust = challenge.protectionSpace.serverTrust;
        if (trust) {
            NSURLCredential *credential = [NSURLCredential credentialForTrust:trust];
            if (completionHandler) completionHandler(NSURLSessionAuthChallengeUseCredential, credential);
            return;
        }
    }
    if (completionHandler) completionHandler(NSURLSessionAuthChallengePerformDefaultHandling, nil);
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge
 completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition disposition, NSURLCredential *credential))completionHandler {
    [self URLSession:session didReceiveChallenge:challenge completionHandler:completionHandler];
}

- (NSString *)trimTrailingSlash:(NSString *)s {
    if (s.length == 0) return s;
    while ([s hasSuffix:@"/"]) {
        s = [s substringToIndex:s.length - 1];
    }
    return s;
}

- (NSURL *)catalogURLWithParams:(NSDictionary *)params page:(NSInteger)page {
    NSString *base = [self trimTrailingSlash:self.baseURL ? self.baseURL : @""];
    NSString *path = [NSString stringWithFormat:@"%@/v1/vokino/catalog", base];
    NSURLComponents *components = [NSURLComponents componentsWithString:path];
    if (!components) return nil;

    NSMutableArray *queryItems = [NSMutableArray array];
    NSArray *orderedKeys = @[@"kind", @"type", @"section", @"genre", @"genre_and", @"nogenre",
                             @"country", @"nocountry", @"year_from", @"year_to", @"rating_from",
                             @"quality", @"sort", @"order", @"age_max"];
    NSMutableSet *used = [NSMutableSet set];
    for (NSString *key in orderedKeys) {
        id val = params[key];
        if (!val) continue;
        [used addObject:key];
        NSString *sval = [val isKindOfClass:[NSString class]] ? (NSString *)val : [val stringValue];
        if (sval.length == 0) continue;
        [queryItems addObject:[NSURLQueryItem queryItemWithName:key value:sval]];
    }
    for (NSString *key in params) {
        if ([used containsObject:key]) continue;
        id val = params[key];
        if (!val) continue;
        NSString *sval = [val isKindOfClass:[NSString class]] ? (NSString *)val : [val stringValue];
        if (sval.length == 0) continue;
        [queryItems addObject:[NSURLQueryItem queryItemWithName:key value:sval]];
    }

    NSInteger p = page >= 1 ? page : 1;
    [queryItems addObject:[NSURLQueryItem queryItemWithName:@"page" value:[NSString stringWithFormat:@"%ld", (long)p]]];

    components.queryItems = queryItems;
    return components.URL;
}

- (NSURLSessionDataTask *)fetchCatalogWithKind:(NSString *)kind
                                          type:(NSString *)type
                                       section:(NSString *)section
                                          sort:(NSString *)sort
                                          page:(NSInteger)page
                                    completion:(ZPCatalogCompletion)completion {
    NSMutableDictionary *params = [NSMutableDictionary dictionary];
    if (kind.length > 0) params[@"kind"] = kind;
    if (type.length > 0) params[@"type"] = type;
    if (section.length > 0) params[@"section"] = section;
    params[@"sort"] = (sort.length > 0) ? sort : @"popular";
    return [self fetchCatalogWithParams:params page:page completion:completion];
}

- (NSString *)shortBodyString:(NSData *)data {
    if (data.length == 0) return @"";
    NSString *s = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!s) s = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding];
    if (!s) return @"<binary>";
    s = [s stringByReplacingOccurrencesOfString:@"\n" withString:@" "];
    if (s.length > 300) s = [[s substringToIndex:300] stringByAppendingString:@"..."];
    return s;
}

- (NSURLSessionDataTask *)fetchCatalogWithParams:(NSDictionary *)params
                                             page:(NSInteger)page
                                       completion:(ZPCatalogCompletion)completion {
    [self reloadSettings];
    NSURL *url = [self catalogURLWithParams:params page:page];
    if (!url) {
        if (completion) {
            NSError *err = [NSError errorWithDomain:@"ZPAPIClient" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"Некорректный URL каталога"}];
            dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, err); });
        }
        return nil;
    }

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.HTTPMethod = @"GET";
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    [request setValue:@"ZalipayIOS/1.2.2 (iOS 8; Zaliport)" forHTTPHeaderField:@"User-Agent"];
    if (self.apiKey.length > 0) {
        [request setValue:self.apiKey forHTTPHeaderField:@"X-Zalipay-Key"];
    }

    NSURLSessionDataTask *task = [self.session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) completion(nil, error);
            });
            return;
        }

        NSHTTPURLResponse *http = (NSHTTPURLResponse *)response;
        NSInteger status = 0;
        NSString *gate = nil;
        if ([http isKindOfClass:[NSHTTPURLResponse class]]) {
            status = http.statusCode;
            id gateVal = http.allHeaderFields[@"X-Zp-Gate"];
            if (!gateVal) gateVal = http.allHeaderFields[@"x-zp-gate"];
            if ([gateVal isKindOfClass:[NSString class]]) gate = (NSString *)gateVal;
        }
        if (status >= 400) {
            NSString *body = [self shortBodyString:data];
            NSMutableString *msg = [NSMutableString stringWithFormat:@"HTTP %ld", (long)status];
            if (gate.length > 0) [msg appendFormat:@" (X-Zp-Gate: %@)", gate];
            if (body.length > 0) [msg appendFormat:@"\n%@", body];
            if (status == 401) {
                [msg appendString:@"\n\nКлюч API истёк/не принят. В APK ключ берётся из нативной lib (pm4/CodecTable) и обновляется через gate. Введите актуальный X-Zalipay-Key в Профиле."];
            }
            NSError *err = [NSError errorWithDomain:@"ZPAPIClient" code:status userInfo:@{NSLocalizedDescriptionKey: msg}];
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) completion(nil, err);
            });
            return;
        }

        NSError *parseError = nil;
        id json = nil;
        if (data.length > 0) {
            json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&parseError];
        }
        if (parseError || ![json isKindOfClass:[NSDictionary class]]) {
            if (!parseError) {
                parseError = [NSError errorWithDomain:@"ZPAPIClient" code:-2 userInfo:@{NSLocalizedDescriptionKey: @"Некорректный ответ сервера"}];
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) completion(nil, parseError);
            });
            return;
        }

        NSDictionary *dict = (NSDictionary *)json;
        ZPCatalogResponse *resp = [[ZPCatalogResponse alloc] init];
        resp.page = [dict[@"page"] integerValue];
        resp.hasNext = [dict[@"hasNext"] boolValue];

        NSArray *itemsJson = dict[@"items"];
        NSMutableArray *items = [NSMutableArray array];
        if ([itemsJson isKindOfClass:[NSArray class]]) {
            for (id obj in itemsJson) {
                if ([obj isKindOfClass:[NSDictionary class]]) {
                    ZPCatalogItem *item = [ZPCatalogItem itemFromDictionary:(NSDictionary *)obj];
                    if (item) [items addObject:item];
                }
            }
        }
        resp.items = items;

        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(resp, nil);
        });
    }];
    [task resume];
    return task;
}

- (UIImage *)cachedImageForURLString:(NSString *)urlString {
    if (urlString.length == 0) return nil;
    return [self.imageCache objectForKey:urlString];
}

- (void)loadImageWithURLString:(NSString *)urlString completion:(ZPImageCompletion)completion {
    if (urlString.length == 0) {
        if (completion) completion(nil, nil);
        return;
    }
    UIImage *cached = [self.imageCache objectForKey:urlString];
    if (cached) {
        if (completion) completion(cached, nil);
        return;
    }

    @synchronized(self.imageCallbacks) {
        NSMutableArray *arr = self.imageCallbacks[urlString];
        if (arr) {
            if (completion) [arr addObject:[completion copy]];
            return;
        }
        arr = [NSMutableArray array];
        if (completion) [arr addObject:[completion copy]];
        self.imageCallbacks[urlString] = arr;
    }

    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        [self finishImageLoad:urlString image:nil error:nil];
        return;
    }

    NSURLSessionDataTask *task = [self.session dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        UIImage *image = nil;
        if (data.length > 0 && !error) {
            image = [UIImage imageWithData:data];
            if (image) {
                [self.imageCache setObject:image forKey:urlString];
            }
        }
        [self finishImageLoad:urlString image:image error:error];
    }];
    [task resume];
}

- (void)finishImageLoad:(NSString *)urlString image:(UIImage *)image error:(NSError *)error {
    NSArray *callbacks = nil;
    @synchronized(self.imageCallbacks) {
        callbacks = [self.imageCallbacks[urlString] copy];
        [self.imageCallbacks removeObjectForKey:urlString];
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        for (ZPImageCompletion cb in callbacks) {
            cb(image, error);
        }
    });
}

@end
