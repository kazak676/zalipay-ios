//
//  ZPAPIClient.m
//  ZalipayIOS
//
//  Протокол APK: X-Zalipay-Key → 401 key_expired → /v1/session (HMAC) →
//  ZPS1 (AES-GCM) → ticket/kd/key → /v1/vokino/catalog (+kd, X-Zp-Ticket) →
//  ZPE2 (AES-GCM) → gzip → JSON.
//

#import "ZPAPIClient.h"
#import "ZPCatalogItem.h"
#import "ZPAESGCM.h"
#import <CommonCrypto/CommonHMAC.h>
#import <Security/Security.h>
#import <zlib.h>

static NSString * const ZPDefaultsBaseURLKey = @"zp_api_base_url";
static NSString * const ZPDefaultsApiKeyKey  = @"zp_api_key";

static NSString * const ZPDefaultZalipayKey = @"zXRrhnczhWNeRnqkLiyGeNFv44f7mnntksA1nlU2HNk";
static NSString * const ZPSessionSecretB64  = @"QfgPyGI098H2unX/SUbQCa/qzwbqeMmOAJDKhrLUlcU=";
static NSString * const ZPAppVersion        = @"261219";
static NSString * const ZPSessionAAD        = @"zalipay-session/1";
static NSString * const ZPCatalogPath       = @"/v1/vokino/catalog";

@implementation ZPCatalogResponse
@end

#pragma mark - helpers

static NSData *ZPHMAC(NSData *key, NSData *msg) {
    uint8_t out[CC_SHA256_DIGEST_LENGTH];
    CCHmac(kCCHmacAlgSHA256, key.bytes, key.length, msg.bytes, msg.length, out);
    return [NSData dataWithBytes:out length:CC_SHA256_DIGEST_LENGTH];
}

static NSString *ZPHexString(NSData *data) {
    const uint8_t *b = data.bytes;
    NSMutableString *s = [NSMutableString stringWithCapacity:data.length * 2];
    for (NSUInteger i = 0; i < data.length; i++) [s appendFormat:@"%02x", b[i]];
    return s;
}

static NSData *ZPRandomBytes(NSUInteger n) {
    NSMutableData *d = [NSMutableData dataWithLength:n];
    SecRandomCopyBytes(kSecRandomDefault, n, d.mutableBytes);
    return d;
}

static NSData *ZPBase64Decode(NSString *s) {
    if (s.length == 0) return nil;
    return [[NSData alloc] initWithBase64EncodedString:s options:0];
}

static NSData *ZPGunzip(NSData *data) {
    if (data.length == 0) return nil;
    z_stream strm;
    memset(&strm, 0, sizeof(strm));
    if (inflateInit2(&strm, 16 + MAX_WBITS) != Z_OK) return nil;
    strm.next_in = (Bytef *)data.bytes;
    strm.avail_in = (uInt)data.length;
    NSMutableData *out = [NSMutableData data];
    uint8_t buf[4096];
    int status;
    do {
        strm.next_out = buf;
        strm.avail_out = sizeof(buf);
        status = inflate(&strm, Z_NO_FLUSH);
        if (status != Z_OK && status != Z_STREAM_END) {
            inflateEnd(&strm);
            return nil;
        }
        NSUInteger have = sizeof(buf) - strm.avail_out;
        if (have > 0) [out appendBytes:buf length:have];
    } while (status != Z_STREAM_END);
    inflateEnd(&strm);
    return out;
}

static BOOL ZPHasPrefix(NSData *data, const char *prefix, NSUInteger len) {
    if (data.length < len) return NO;
    return memcmp(data.bytes, prefix, len) == 0;
}

#pragma mark -

@interface ZPAPIClient () <NSURLSessionDelegate, NSURLSessionTaskDelegate>
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, strong) NSCache *imageCache;
@property (nonatomic, strong) NSMutableDictionary *imageCallbacks;

@property (nonatomic, copy) NSString *sessionTicket;
@property (nonatomic, strong) NSData *sessionKey;
@property (nonatomic, assign) NSInteger sessionKd;
@property (nonatomic, assign) NSTimeInterval sessionExpires;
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
    self.apiKey = (key.length > 0) ? key : ZPDefaultZalipayKey;
}

- (BOOL)shouldTrustHost:(NSString *)host {
    if (host.length == 0) return NO;
    NSString *h = [host lowercaseString];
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
    while ([s hasSuffix:@"/"]) s = [s substringToIndex:s.length - 1];
    return s;
}

#pragma mark - session

- (NSData *)sessionMacKey {
    // o91.b(d(4), "zalipay-session/1")
    NSData *raw = ZPBase64Decode(ZPSessionSecretB64);
    if (raw.length != 32) return nil;
    uint8_t zeros[32] = {0};
    NSData *k1 = ZPHMAC([NSData dataWithBytes:zeros length:32], raw);
    NSMutableData *msg = [[ZPSessionAAD dataUsingEncoding:NSUTF8StringEncoding] mutableCopy];
    uint8_t one = 0x01;
    [msg appendBytes:&one length:1];
    return ZPHMAC(k1, msg);
}

- (void)ensureSessionWithCompletion:(void (^)(NSError *error))completion {
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    if (self.sessionTicket.length > 0 && self.sessionKey.length == 32 && now < self.sessionExpires) {
        completion(nil);
        return;
    }

    NSData *macKey = [self sessionMacKey];
    if (!macKey) {
        completion([NSError errorWithDomain:@"ZPAPIClient" code:-10 userInfo:@{NSLocalizedDescriptionKey: @"Нет ключа сессии"}]);
        return;
    }

    NSString *d = ZPHexString(ZPRandomBytes(16));
    NSString *n = ZPHexString(ZPRandomBytes(16));
    NSString *reqStr = [NSString stringWithFormat:@"req|%@|%@|%@", d, n, ZPAppVersion];
    NSString *p = ZPHexString(ZPHMAC(macKey, [reqStr dataUsingEncoding:NSUTF8StringEncoding]));

    NSString *base = [self trimTrailingSlash:self.baseURL ?: @""];
    NSString *urlStr = [NSString stringWithFormat:@"%@/v1/session?d=%@&n=%@&v=%@&p=%@", base, d, n, ZPAppVersion, p];
    NSURL *url = [NSURL URLWithString:urlStr];
    if (!url) {
        completion([NSError errorWithDomain:@"ZPAPIClient" code:-11 userInfo:@{NSLocalizedDescriptionKey: @"Некорректный URL сессии"}]);
        return;
    }

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    [req setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    [req setValue:@"Cache-Control" forHTTPHeaderField:@"no-store"];

    NSURLSessionDataTask *task = [self.session dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(error); });
            return;
        }
        NSHTTPURLResponse *http = (NSHTTPURLResponse *)response;
        if ([http isKindOfClass:[NSHTTPURLResponse class]] && http.statusCode >= 400) {
            NSString *msg = [NSString stringWithFormat:@"session HTTP %ld", (long)http.statusCode];
            NSError *err = [NSError errorWithDomain:@"ZPAPIClient" code:http.statusCode userInfo:@{NSLocalizedDescriptionKey: msg}];
            dispatch_async(dispatch_get_main_queue(), ^{ completion(err); });
            return;
        }
        if (!ZPHasPrefix(data, "ZPS1", 4) || data.length < 4 + 12 + 16) {
            NSError *err = [NSError errorWithDomain:@"ZPAPIClient" code:-12 userInfo:@{NSLocalizedDescriptionKey: @"Сессия: неожиданный ответ"}];
            dispatch_async(dispatch_get_main_queue(), ^{ completion(err); });
            return;
        }

        NSString *respStr = [NSString stringWithFormat:@"resp|%@|%@", d, n];
        NSData *respKey = ZPHMAC(macKey, [respStr dataUsingEncoding:NSUTF8StringEncoding]);
        NSData *nonce = [NSData dataWithBytes:(const uint8_t *)data.bytes + 4 length:12];
        NSData *ct = [NSData dataWithBytes:(const uint8_t *)data.bytes + 16 length:data.length - 16];
        NSMutableData *plain = [NSMutableData dataWithLength:ct.length - 16];
        const char *aad = [ZPSessionAAD UTF8String];
        int ok = zp_aes256_gcm_decrypt(respKey.bytes, nonce.bytes, (const uint8_t *)aad, strlen(aad),
                                       ct.bytes, ct.length, plain.mutableBytes);
        if (!ok) {
            NSError *err = [NSError errorWithDomain:@"ZPAPIClient" code:-13 userInfo:@{NSLocalizedDescriptionKey: @"Сессия: не расшифровалась"}];
            dispatch_async(dispatch_get_main_queue(), ^{ completion(err); });
            return;
        }

        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:plain options:0 error:nil];
        if (![json isKindOfClass:[NSDictionary class]]) {
            NSError *err = [NSError errorWithDomain:@"ZPAPIClient" code:-14 userInfo:@{NSLocalizedDescriptionKey: @"Сессия: плохой JSON"}];
            dispatch_async(dispatch_get_main_queue(), ^{ completion(err); });
            return;
        }

        self.sessionKd = [json[@"kd"] integerValue];
        self.sessionTicket = [json[@"ticket"] isKindOfClass:[NSString class]] ? json[@"ticket"] : nil;
        self.sessionKey = ZPBase64Decode(json[@"key"]);
        double renew = [json[@"renew_in"] doubleValue];
        if (renew <= 0) renew = 3600;
        self.sessionExpires = [[NSDate date] timeIntervalSince1970] + renew - 60.0;

        dispatch_async(dispatch_get_main_queue(), ^{ completion(nil); });
    }];
    [task resume];
}

#pragma mark - URLs

- (NSURL *)catalogURLWithParams:(NSDictionary *)params page:(NSInteger)page kd:(NSInteger)kd {
    NSString *base = [self trimTrailingSlash:self.baseURL ?: @""];
    NSString *path = [base stringByAppendingString:ZPCatalogPath];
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
    if (kd > 0) {
        [queryItems addObject:[NSURLQueryItem queryItemWithName:@"kd" value:[NSString stringWithFormat:@"%ld", (long)kd]]];
    }

    components.queryItems = queryItems;
    return components.URL;
}

#pragma mark - catalog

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

    __weak typeof(self) weakSelf = self;
    [self ensureSessionWithCompletion:^(NSError *sessionError) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        if (sessionError) {
            if (completion) completion(nil, sessionError);
            return;
        }
        [strongSelf performCatalogWithParams:params page:page completion:completion];
    }];
    return nil;
}

- (void)performCatalogWithParams:(NSDictionary *)params page:(NSInteger)page completion:(ZPCatalogCompletion)completion {
    NSURL *url = [self catalogURLWithParams:params page:page kd:self.sessionKd];
    if (!url) {
        if (completion) {
            NSError *err = [NSError errorWithDomain:@"ZPAPIClient" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"Некорректный URL каталога"}];
            dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, err); });
        }
        return;
    }

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.HTTPMethod = @"GET";
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    [request setValue:@"ZalipayIOS/1.2.2 (iOS 8; Zaliport)" forHTTPHeaderField:@"User-Agent"];
    if (self.apiKey.length > 0) [request setValue:self.apiKey forHTTPHeaderField:@"X-Zalipay-Key"];
    if (self.sessionTicket.length > 0) [request setValue:self.sessionTicket forHTTPHeaderField:@"X-Zp-Ticket"];

    NSURLSessionDataTask *task = [self.session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) {
            dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(nil, error); });
            return;
        }

        NSHTTPURLResponse *http = (NSHTTPURLResponse *)response;
        NSInteger status = [http isKindOfClass:[NSHTTPURLResponse class]] ? http.statusCode : 0;
        if (status >= 400) {
            // сессия могла протухнуть — сбросим её
            if (status == 401) {
                self.sessionTicket = nil;
                self.sessionExpires = 0;
            }
            NSString *msg = [NSString stringWithFormat:@"HTTP %ld %@", (long)status, [self shortBodyString:data]];
            NSError *err = [NSError errorWithDomain:@"ZPAPIClient" code:status userInfo:@{NSLocalizedDescriptionKey: msg}];
            dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(nil, err); });
            return;
        }

        NSData *payload = data;
        if (ZPHasPrefix(data, "ZPE2", 4)) {
            if (data.length < 21 + 16) { if (completion) completion(nil, [NSError errorWithDomain:@"ZPAPIClient" code:-20 userInfo:@{NSLocalizedDescriptionKey: @"Короткий ответ каталога"}]); return; }
            NSMutableData *aad = [NSMutableData dataWithBytes:data.bytes length:9];
            [aad appendData:[ZPCatalogPath dataUsingEncoding:NSUTF8StringEncoding]];
            NSData *nonce = [NSData dataWithBytes:(const uint8_t *)data.bytes + 9 length:12];
            NSData *ct = [NSData dataWithBytes:(const uint8_t *)data.bytes + 21 length:data.length - 21];
            NSMutableData *plain = [NSMutableData dataWithLength:ct.length - 16];
            int ok = zp_aes256_gcm_decrypt(self.sessionKey.bytes, nonce.bytes, aad.bytes, aad.length,
                                           ct.bytes, ct.length, plain.mutableBytes);
            if (!ok) {
                NSError *err = [NSError errorWithDomain:@"ZPAPIClient" code:-21 userInfo:@{NSLocalizedDescriptionKey: @"Каталог: не расшифровался"}];
                dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(nil, err); });
                return;
            }
            payload = plain;
            if (payload.length >= 2 && ((const uint8_t *)payload.bytes)[0] == 0x1f && ((const uint8_t *)payload.bytes)[1] == 0x8b) {
                NSData *gunzip = ZPGunzip(payload);
                if (gunzip) payload = gunzip;
            }
        }

        NSDictionary *dict = [NSJSONSerialization JSONObjectWithData:payload options:0 error:nil];
        if (![dict isKindOfClass:[NSDictionary class]]) {
            NSError *err = [NSError errorWithDomain:@"ZPAPIClient" code:-22 userInfo:@{NSLocalizedDescriptionKey: @"Каталог: плохой JSON"}];
            dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(nil, err); });
            return;
        }

        ZPCatalogResponse *resp = [[ZPCatalogResponse alloc] init];
        resp.page = [dict[@"page"] integerValue];
        resp.hasNext = [dict[@"has_next"] boolValue] || [dict[@"hasNext"] boolValue];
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

        dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(resp, nil); });
    }];
    [task resume];
}

#pragma mark - images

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
            if (image) [self.imageCache setObject:image forKey:urlString];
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
        for (ZPImageCompletion cb in callbacks) cb(image, error);
    });
}


#pragma mark - VeoVeo lookup

- (void)veoveoLookupWithQuery:(NSString *)query completion:(void (^)(NSDictionary *json, NSError *error))completion {
    __weak typeof(self) weakSelf = self;
    [self ensureSessionWithCompletion:^(NSError *sessionError) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        if (sessionError) { if (completion) completion(nil, sessionError); return; }

        NSString *urlStr = [NSString stringWithFormat:@"https://sync.zalipay.app/v1/veoveo/lookup?%@&kd=%ld",
                            query, (long)strongSelf.sessionKd];
        NSURL *url = [NSURL URLWithString:urlStr];
        NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
        [req setValue:@"ZalipayTV/1.2.2" forHTTPHeaderField:@"User-Agent"];
        [req setValue:@"application/json" forHTTPHeaderField:@"Accept"];
        if (strongSelf.sessionTicket.length > 0) [req setValue:strongSelf.sessionTicket forHTTPHeaderField:@"X-Zp-Ticket"];
        if (strongSelf.apiKey.length > 0) [req setValue:strongSelf.apiKey forHTTPHeaderField:@"X-Zalipay-Key"];

        [[strongSelf.session dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            if (error) { dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(nil, error); }); return; }
            NSHTTPURLResponse *http = (NSHTTPURLResponse *)response;
            if ([http isKindOfClass:[NSHTTPURLResponse class]] && http.statusCode >= 400) {
                NSString *msg = [NSString stringWithFormat:@"veoveo lookup HTTP %ld", (long)http.statusCode];
                NSError *err = [NSError errorWithDomain:@"ZPAPIClient" code:http.statusCode userInfo:@{NSLocalizedDescriptionKey: msg}];
                dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(nil, err); });
                return;
            }
            NSData *plain = data;
            if (ZPHasPrefix(data, "ZPE2", 4) && data.length > 21 + 16 && strongSelf.sessionKey.length == 32) {
                NSMutableData *aad = [NSMutableData dataWithBytes:data.bytes length:9];
                [aad appendData:[@"/v1/veoveo/lookup" dataUsingEncoding:NSUTF8StringEncoding]];
                NSData *nonce = [NSData dataWithBytes:(const uint8_t *)data.bytes + 9 length:12];
                NSData *ct = [NSData dataWithBytes:(const uint8_t *)data.bytes + 21 length:data.length - 21];
                NSMutableData *out = [NSMutableData dataWithLength:ct.length - 16];
                int ok = zp_aes256_gcm_decrypt(strongSelf.sessionKey.bytes, nonce.bytes, aad.bytes, aad.length,
                                               ct.bytes, ct.length, out.mutableBytes);
                if (ok) plain = out;
            }
            NSDictionary *json = [NSJSONSerialization JSONObjectWithData:plain options:0 error:nil];
            if (![json isKindOfClass:[NSDictionary class]]) {
                NSError *err = [NSError errorWithDomain:@"ZPAPIClient" code:-30 userInfo:@{NSLocalizedDescriptionKey: @"veoveo lookup: плохой ответ"}];
                dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(nil, err); });
                return;
            }
            dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion((NSDictionary *)json, nil); });
        }] resume];
    }];
}

@end
