#import "SKSavedPlacesManager.h"

@implementation SKSavedPlace
@synthesize identifier = _identifier;
@synthesize label = _label;
@synthesize address = _address;
@synthesize coordinate = _coordinate;

- (void)dealloc {
    [_identifier release];
    [_label release];
    [_address release];
    [super dealloc];
}
@end

@implementation SKSavedPlacesManager

+ (instancetype)shared {
    static SKSavedPlacesManager *mgr = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        mgr = [[SKSavedPlacesManager alloc] init];
    });
    return mgr;
}

- (NSString *)storagePath {
    NSString *docs = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) objectAtIndex:0];
    return [docs stringByAppendingPathComponent:@"saved_places.json"];
}

- (NSArray *)allPlaces {
    NSData *data = [NSData dataWithContentsOfFile:[self storagePath]];
    if (!data) return [NSArray array];
    NSArray *raw = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    NSMutableArray *list = [NSMutableArray array];
    for (NSDictionary *d in raw) {
        SKSavedPlace *p = [[[SKSavedPlace alloc] init] autorelease];
        p.identifier = [d objectForKey:@"id"];
        p.label = [d objectForKey:@"label"];
        p.address = [d objectForKey:@"address"];
        p.coordinate = CLLocationCoordinate2DMake([[d objectForKey:@"lat"] doubleValue], [[d objectForKey:@"lon"] doubleValue]);
        [list addObject:p];
    }
    return list;
}

- (SKSavedPlace *)homePlace {
    for (SKSavedPlace *p in [self allPlaces]) {
        if ([p.identifier isEqualToString:@"home"]) return p;
    }
    return nil;
}

- (SKSavedPlace *)workPlace {
    for (SKSavedPlace *p in [self allPlaces]) {
        if ([p.identifier isEqualToString:@"work"]) return p;
    }
    return nil;
}

- (void)savePlaceWithId:(NSString *)identifier label:(NSString *)label address:(NSString *)address coordinate:(CLLocationCoordinate2D)coord {
    NSMutableArray *arr = [NSMutableArray array];
    NSString *targetId = identifier ?: [[NSUUID UUID] UUIDString];
    for (SKSavedPlace *existing in [self allPlaces]) {
        if (![existing.identifier isEqualToString:targetId]) {
            [arr addObject:[NSDictionary dictionaryWithObjectsAndKeys:
                existing.identifier, @"id",
                existing.label, @"label",
                existing.address ?: @"", @"address",
                [NSNumber numberWithDouble:existing.coordinate.latitude], @"lat",
                [NSNumber numberWithDouble:existing.coordinate.longitude], @"lon",
                nil]];
        }
    }
    [arr addObject:[NSDictionary dictionaryWithObjectsAndKeys:
        targetId, @"id",
        label, @"label",
        address ?: @"", @"address",
        [NSNumber numberWithDouble:coord.latitude], @"lat",
        [NSNumber numberWithDouble:coord.longitude], @"lon",
        nil]];
    NSData *json = [NSJSONSerialization dataWithJSONObject:arr options:NSJSONWritingPrettyPrinted error:nil];
    [json writeToFile:[self storagePath] atomically:YES];
}

- (void)removePlaceWithId:(NSString *)identifier {
    NSMutableArray *arr = [NSMutableArray array];
    for (SKSavedPlace *existing in [self allPlaces]) {
        if (![existing.identifier isEqualToString:identifier]) {
            [arr addObject:[NSDictionary dictionaryWithObjectsAndKeys:
                existing.identifier, @"id",
                existing.label, @"label",
                existing.address ?: @"", @"address",
                [NSNumber numberWithDouble:existing.coordinate.latitude], @"lat",
                [NSNumber numberWithDouble:existing.coordinate.longitude], @"lon",
                nil]];
        }
    }
    NSData *json = [NSJSONSerialization dataWithJSONObject:arr options:NSJSONWritingPrettyPrinted error:nil];
    [json writeToFile:[self storagePath] atomically:YES];
}
@end
