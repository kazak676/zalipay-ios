//
//  ZPCatalogItem.m
//  ZalipayIOS
//

#import "ZPCatalogItem.h"

static id ZPNullToNil(id value) {
    if (value == [NSNull null]) return nil;
    return value;
}

static NSString *ZPString(id value) {
    value = ZPNullToNil(value);
    if ([value isKindOfClass:[NSString class]]) return (NSString *)value;
    if ([value isKindOfClass:[NSNumber class]]) return [(NSNumber *)value stringValue];
    return nil;
}

static NSNumber *ZPNumber(id value) {
    value = ZPNullToNil(value);
    if ([value isKindOfClass:[NSNumber class]]) return (NSNumber *)value;
    if ([value isKindOfClass:[NSString class]]) {
        double d = [(NSString *)value doubleValue];
        return [NSNumber numberWithDouble:d];
    }
    return nil;
}

static BOOL ZPBool(id value) {
    value = ZPNullToNil(value);
    if ([value isKindOfClass:[NSNumber class]]) return [(NSNumber *)value boolValue];
    return NO;
}

@implementation ZPCatalogItem

+ (instancetype)itemFromDictionary:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    ZPCatalogItem *item = [[ZPCatalogItem alloc] init];
    item.ident = ZPString(dict[@"ident"]);
    item.isSeries = ZPBool(dict[@"is_series"]);
    item.name = ZPString(dict[@"name"]);
    item.originalName = ZPString(dict[@"original_name"]);
    item.year = ZPNumber(dict[@"year"]);
    item.about = ZPString(dict[@"about"]);
    item.genre = ZPString(dict[@"genre"]);
    item.country = ZPString(dict[@"country"]);
    item.age = ZPNumber(dict[@"age"]);
    item.runtime = ZPNumber(dict[@"runtime"]);
    item.ratingKp = ZPNumber(dict[@"rating_kp"]);
    item.ratingImdb = ZPNumber(dict[@"rating_imdb"]);
    item.zpRating = ZPNumber(dict[@"zp_rating"]);
    item.poster = ZPString(dict[@"poster"]);
    item.backdrop = ZPString(dict[@"backdrop"]);
    item.tmdbPosterPath = ZPString(dict[@"tmdb_poster_path"]);
    item.tmdbBackdropPath = ZPString(dict[@"tmdb_backdrop_path"]);
    item.kpId = ZPNumber(dict[@"kp_id"]);
    item.tmdbId = ZPNumber(dict[@"tmdb_id"]);
    item.imdbId = ZPString(dict[@"imdb_id"]);
    item.section = ZPString(dict[@"section"]);
    item.qualityMax = ZPString(dict[@"quality_max"]);
    item.available = ZPBool(dict[@"available"]);
    item.detailsId = ZPNumber(dict[@"id"]);
    return item;
}

- (NSString *)displayTitle {
    if (self.name.length > 0) return self.name;
    if (self.originalName.length > 0) return self.originalName;
    return @"Без названия";
}

- (NSString *)displaySubtitle {
    NSMutableArray *parts = [NSMutableArray array];
    if (self.year && [self.year integerValue] > 0) {
        [parts addObject:[NSString stringWithFormat:@"%@", self.year]];
    }
    if (self.genre.length > 0) {
        // genre may be comma-separated; take first
        NSArray *genres = [self.genre componentsSeparatedByString:@","];
        NSString *first = [[genres firstObject] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (first.length > 0) [parts addObject:first];
    } else if (self.section.length > 0) {
        [parts addObject:self.section];
    }
    if (parts.count == 0) return self.isSeries ? @"Сериал" : @"Фильм";
    return [parts componentsJoinedByString:@" · "];
}

- (NSString *)displayRating {
    NSNumber *r = self.ratingKp;
    if (!r || [r doubleValue] <= 0.01) r = self.ratingImdb;
    if (!r || [r doubleValue] <= 0.01) r = self.zpRating;
    if (!r || [r doubleValue] <= 0.01) return @"";
    double v = [r doubleValue];
    if (v >= 10.0) return @"10";
    return [NSString stringWithFormat:@"%.1f", v];
}

- (NSString *)posterURLString {
    if (self.poster.length > 0) return self.poster;
    if (self.tmdbPosterPath.length > 0) {
        NSString *p = self.tmdbPosterPath;
        if ([p hasPrefix:@"http://"] || [p hasPrefix:@"https://"]) return p;
        if (![p hasPrefix:@"/"]) p = [@"/" stringByAppendingString:p];
        return [@"https://image.tmdb.org/t/p/w342" stringByAppendingString:p];
    }
    if (self.backdrop.length > 0) return self.backdrop;
    if (self.tmdbBackdropPath.length > 0) {
        NSString *p = self.tmdbBackdropPath;
        if ([p hasPrefix:@"http://"] || [p hasPrefix:@"https://"]) return p;
        if (![p hasPrefix:@"/"]) p = [@"/" stringByAppendingString:p];
        return [@"https://image.tmdb.org/t/p/w500" stringByAppendingString:p];
    }
    return nil;
}

- (NSString *)detailsPath {
    NSNumber *ident = self.detailsId ? self.detailsId : self.kpId;
    if (!ident || [ident integerValue] <= 0) return nil;
    return [NSString stringWithFormat:@"%@/%@", self.isSeries ? @"serial" : @"movie", ident];
}

@end
