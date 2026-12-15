#import "SKRouteManager.h"
#import "SKLocalization.h"

@implementation SKRouteStep
@synthesize instruction = _instruction, arrowSymbol = _arrowSymbol, distanceMeters = _distanceMeters, coordinate = _coordinate;
- (void)dealloc { [_instruction release]; [_arrowSymbol release]; [super dealloc]; }
@end

@implementation SKRoute
@synthesize polylinePoints = _polylinePoints, steps = _steps, totalDistanceMeters = _totalDistanceMeters, totalDurationSeconds = _totalDurationSeconds, startCoordinate = _startCoordinate, endCoordinate = _endCoordinate;
- (void)dealloc { [_polylinePoints release]; [_steps release]; [super dealloc]; }
@end

@interface SKRouteManager ()
@property (nonatomic, retain, readwrite) SKRoute *activeRoute;
@property (nonatomic, assign, readwrite) BOOL isNavigating;
@property (nonatomic, assign) SKTransportMode activeMode;
@property (nonatomic, assign) NSInteger currentStepIndex;
@property (nonatomic, assign) NSTimeInterval lastRerouteTimestamp;
@property (nonatomic, retain) NSMutableDictionary *geocodeCache;
@property (nonatomic, copy) void (^stepUpdateBlock)(SKRouteStep *step, CLLocationDistance distanceToTurn);
@property (nonatomic, copy) void (^rerouteBlock)(void);
@end

@implementation SKRouteManager
@synthesize activeRoute = _activeRoute, isNavigating = _isNavigating, activeMode = _activeMode, currentStepIndex = _currentStepIndex, lastRerouteTimestamp = _lastRerouteTimestamp, geocodeCache = _geocodeCache, stepUpdateBlock = _stepUpdateBlock, rerouteBlock = _rerouteBlock;

+ (instancetype)shared {
    static SKRouteManager *mgr = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        mgr = [[SKRouteManager alloc] init];
    });
    return mgr;
}

- (instancetype)init {
    if ((self = [super init])) {
        _geocodeCache = [[NSMutableDictionary alloc] init];
    }
    return self;
}

- (void)geocodeQuery:(NSString *)query
       nearCoordinate:(CLLocationCoordinate2D)near
           completion:(void (^)(CLLocationCoordinate2D coord, NSString *displayName, BOOL found))completion {
    NSString *trimmed = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        if (completion) completion(CLLocationCoordinate2DMake(0, 0), nil, NO);
        return;
    }

    // Проверка на ввод координат вида "55.75, 37.61"
    NSArray *parts = [trimmed componentsSeparatedByString:@","];
    if (parts.count == 2) {
        double lat = [[parts objectAtIndex:0] doubleValue];
        double lon = [[parts objectAtIndex:1] doubleValue];
        if (lat != 0.0 && lon != 0.0 && lat >= -85.0 && lat <= 85.0 && lon >= -180.0 && lon <= 180.0) {
            if (completion) completion(CLLocationCoordinate2DMake(lat, lon), trimmed, YES);
            return;
        }
    }

    NSString *cacheKey = [trimmed lowercaseString];
    NSDictionary *cached = [self.geocodeCache objectForKey:cacheKey];
    if (cached) {
        double lat = [[cached objectForKey:@"lat"] doubleValue];
        double lon = [[cached objectForKey:@"lon"] doubleValue];
        NSString *name = [cached objectForKey:@"name"];
        if (completion) completion(CLLocationCoordinate2DMake(lat, lon), name, YES);
        return;
    }

    NSString *q = [trimmed stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
    NSString *viewbox = @"";
    if (near.latitude != 0 || near.longitude != 0) {
        viewbox = [NSString stringWithFormat:@"&viewbox=%f,%f,%f,%f",
                   near.longitude - 1.5, near.latitude + 1.5, near.longitude + 1.5, near.latitude - 1.5];
    }
    NSString *urlStr = [NSString stringWithFormat:@"http://nominatim.openstreetmap.org/search?format=json&limit=1&q=%@%@", q, viewbox];
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:urlStr]];
    [req setValue:@"SkednyaMaps/4.0 (iOS 6.1)" forHTTPHeaderField:@"User-Agent"];
    [req setTimeoutInterval:6.0];

    [NSURLConnection sendAsynchronousRequest:req queue:[NSOperationQueue mainQueue] completionHandler:^(NSURLResponse *resp, NSData *data, NSError *err) {
        if (data && data.length > 5) {
            NSArray *arr = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            if ([arr isKindOfClass:[NSArray class]] && arr.count > 0) {
                NSDictionary *first = [arr objectAtIndex:0];
                double lat = [[first objectForKey:@"lat"] doubleValue];
                double lon = [[first objectForKey:@"lon"] doubleValue];
                NSString *name = [first objectForKey:@"display_name"] ?: trimmed;
                [self.geocodeCache setObject:[NSDictionary dictionaryWithObjectsAndKeys:
                    [NSNumber numberWithDouble:lat], @"lat",
                    [NSNumber numberWithDouble:lon], @"lon",
                    name, @"name", nil] forKey:cacheKey];
                if (completion) completion(CLLocationCoordinate2DMake(lat, lon), name, YES);
                return;
            }
        }
        if (completion) completion(CLLocationCoordinate2DMake(0, 0), nil, NO);
    }];
}

- (NSString *)arrowForModifier:(NSString *)mod type:(NSString *)type {
    if ([type isEqualToString:@"arrive"]) return @"🏁";
    if ([type isEqualToString:@"roundabout"] || [type isEqualToString:@"rotary"]) return @"↻";
    if ([mod isEqualToString:@"uturn"]) return @"↶";
    if ([mod isEqualToString:@"sharp left"] || [mod isEqualToString:@"left"]) return @"←";
    if ([mod isEqualToString:@"slight left"]) return @"↖";
    if ([mod isEqualToString:@"sharp right"] || [mod isEqualToString:@"right"]) return @"→";
    if ([mod isEqualToString:@"slight right"]) return @"↗";
    return @"↑";
}

- (NSString *)humanInstructionForType:(NSString *)type modifier:(NSString *)mod street:(NSString *)street {
    BOOL en = [SKLocalization shared].isEnglish;
    NSString *base = nil;
    if ([type isEqualToString:@"arrive"]) {
        base = en ? @"Arrive at destination" : @"Вы прибыли в пункт назначения";
    } else if ([type isEqualToString:@"depart"]) {
        base = en ? @"Head out" : @"Начните движение";
    } else if ([type isEqualToString:@"roundabout"] || [type isEqualToString:@"rotary"]) {
        base = en ? @"Enter roundabout" : @"Въезд на кольцо";
    } else if ([mod isEqualToString:@"uturn"]) {
        base = en ? @"Make a U-turn" : @"Развернитесь";
    } else if ([mod isEqualToString:@"sharp left"]) {
        base = en ? @"Sharp left" : @"Резко налево";
    } else if ([mod isEqualToString:@"left"]) {
        base = en ? @"Turn left" : @"Поверните налево";
    } else if ([mod isEqualToString:@"slight left"]) {
        base = en ? @"Keep left" : @"Держитесь левее";
    } else if ([mod isEqualToString:@"sharp right"]) {
        base = en ? @"Sharp right" : @"Резко направо";
    } else if ([mod isEqualToString:@"right"]) {
        base = en ? @"Turn right" : @"Поверните направо";
    } else if ([mod isEqualToString:@"slight right"]) {
        base = en ? @"Keep right" : @"Держитесь правее";
    } else {
        base = en ? @"Continue straight" : @"Двигайтесь прямо";
    }

    if (street.length > 0 && ![type isEqualToString:@"arrive"]) {
        return [NSString stringWithFormat:en ? @"%@ onto %@" : @"%@ на %@", base, street];
    }
    return base;
}

- (SKRoute *)parseOSRMData:(NSData *)data from:(CLLocationCoordinate2D)fromCoord to:(CLLocationCoordinate2D)toCoord {
    if (!data || data.length < 10) return nil;
    NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![json isKindOfClass:[NSDictionary class]]) return nil;
    NSArray *routes = [json objectForKey:@"routes"];
    if (![routes isKindOfClass:[NSArray class]] || routes.count == 0) return nil;

    NSDictionary *r0 = [routes objectAtIndex:0];
    NSDictionary *geom = [r0 objectForKey:@"geometry"];
    NSArray *coords = [geom objectForKey:@"coordinates"];
    if (![coords isKindOfClass:[NSArray class]] || coords.count < 2) return nil;

    // Прореживание до <= 260 точек для мгновенной отрисовки на iOS 6
    NSInteger count = (NSInteger)coords.count;
    NSInteger stride = MAX(1, count / 250);
    NSMutableArray *poly = [NSMutableArray arrayWithCapacity:(count / stride) + 2];
    for (NSInteger i = 0; i < count; i += stride) {
        NSArray *pair = [coords objectAtIndex:i];
        if (pair.count >= 2) {
            double lon = [[pair objectAtIndex:0] doubleValue];
            double lat = [[pair objectAtIndex:1] doubleValue];
            [poly addObject:[[[CLLocation alloc] initWithLatitude:lat longitude:lon] autorelease]];
        }
    }
    NSArray *lastPair = [coords lastObject];
    if (lastPair.count >= 2) {
        [poly addObject:[[[CLLocation alloc] initWithLatitude:[[lastPair objectAtIndex:1] doubleValue]
                                                   longitude:[[lastPair objectAtIndex:0] doubleValue]] autorelease]];
    }

    NSMutableArray *parsedSteps = [NSMutableArray array];
    NSArray *legs = [r0 objectForKey:@"legs"];
    for (NSDictionary *leg in legs) {
        for (NSDictionary *st in [leg objectForKey:@"steps"]) {
            NSDictionary *man = [st objectForKey:@"maneuver"];
            NSString *type = [man objectForKey:@"type"] ?: @"";
            NSString *mod = [man objectForKey:@"modifier"] ?: @"";
            NSString *street = [st objectForKey:@"name"] ?: @"";
            NSArray *locArr = [man objectForKey:@"location"];

            SKRouteStep *step = [[[SKRouteStep alloc] init] autorelease];
            step.distanceMeters = [[st objectForKey:@"distance"] doubleValue];
            step.arrowSymbol = [self arrowForModifier:mod type:type];
            step.instruction = [self humanInstructionForType:type modifier:mod street:street];
            if ([locArr isKindOfClass:[NSArray class]] && locArr.count >= 2) {
                step.coordinate = CLLocationCoordinate2DMake([[locArr objectAtIndex:1] doubleValue], [[locArr objectAtIndex:0] doubleValue]);
            }
            [parsedSteps addObject:step];
        }
    }

    SKRoute *route = [[[SKRoute alloc] init] autorelease];
    route.polylinePoints = poly;
    route.steps = parsedSteps;
    route.totalDistanceMeters = [[r0 objectForKey:@"distance"] doubleValue];
    route.totalDurationSeconds = [[r0 objectForKey:@"duration"] doubleValue];
    route.startCoordinate = fromCoord;
    route.endCoordinate = toCoord;
    return route;
}

- (SKRoute *)fallbackDirectRouteFrom:(CLLocationCoordinate2D)fromCoord to:(CLLocationCoordinate2D)toCoord mode:(SKTransportMode)mode {
    CLLocation *a = [[[CLLocation alloc] initWithLatitude:fromCoord.latitude longitude:fromCoord.longitude] autorelease];
    CLLocation *b = [[[CLLocation alloc] initWithLatitude:toCoord.latitude longitude:toCoord.longitude] autorelease];
    CLLocationDistance dist = [a distanceFromLocation:b];
    double speed = (mode == SKTransportWalking) ? 1.35 : ((mode == SKTransportCycling) ? 4.5 : 11.0);

    SKRouteStep *s1 = [[[SKRouteStep alloc] init] autorelease];
    s1.arrowSymbol = @"↑";
    s1.instruction = [SKLocalization shared].isEnglish ? @"Follow straight line to destination" : @"Двигайтесь по направлению к цели";
    s1.distanceMeters = dist;
    s1.coordinate = toCoord;

    SKRoute *r = [[[SKRoute alloc] init] autorelease];
    r.polylinePoints = [NSArray arrayWithObjects:a, b, nil];
    r.steps = [NSArray arrayWithObject:s1];
    r.totalDistanceMeters = dist;
    r.totalDurationSeconds = dist / speed;
    r.startCoordinate = fromCoord;
    r.endCoordinate = toCoord;
    return r;
}

- (void)calculateRouteFrom:(CLLocationCoordinate2D)fromCoord
                        to:(CLLocationCoordinate2D)toCoord
                      mode:(SKTransportMode)mode
                completion:(void (^)(SKRoute *route, NSError *error))completion {
    self.activeMode = mode;
    NSString *profile = (mode == SKTransportWalking) ? @"foot" : ((mode == SKTransportCycling) ? @"bike" : @"driving");
    NSString *primaryStr = [NSString stringWithFormat:
        @"http://router.project-osrm.org/route/v1/%@/%f,%f;%f,%f?overview=simplified&geometries=geojson&steps=true",
        profile, fromCoord.longitude, fromCoord.latitude, toCoord.longitude, toCoord.latitude];

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:primaryStr]];
    [req setValue:@"SkednyaMaps/4.0" forHTTPHeaderField:@"User-Agent"];
    [req setTimeoutInterval:6.0];

    [NSURLConnection sendAsynchronousRequest:req queue:[NSOperationQueue mainQueue] completionHandler:^(NSURLResponse *resp, NSData *data, NSError *err) {
        SKRoute *route = [self parseOSRMData:data from:fromCoord to:toCoord];
        if (route) {
            self.activeRoute = route;
            self.currentStepIndex = 0;
            if (completion) completion(route, nil);
            return;
        }

        // Резервный сервер OSRM Germany
        NSString *fbProfile = (mode == SKTransportWalking) ? @"routed-foot" : ((mode == SKTransportCycling) ? @"routed-bike" : @"routed-car");
        NSString *fbStr = [NSString stringWithFormat:
            @"http://routing.openstreetmap.de/%@/route/v1/driving/%f,%f;%f,%f?overview=simplified&geometries=geojson&steps=true",
            fbProfile, fromCoord.longitude, fromCoord.latitude, toCoord.longitude, toCoord.latitude];
        NSMutableURLRequest *fbReq = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:fbStr]];
        [fbReq setTimeoutInterval:6.0];

        [NSURLConnection sendAsynchronousRequest:fbReq queue:[NSOperationQueue mainQueue] completionHandler:^(NSURLResponse *resp2, NSData *data2, NSError *err2) {
            SKRoute *fbRoute = [self parseOSRMData:data2 from:fromCoord to:toCoord];
            if (!fbRoute) {
                fbRoute = [self fallbackDirectRouteFrom:fromCoord to:toCoord mode:mode];
            }
            self.activeRoute = fbRoute;
            self.currentStepIndex = 0;
            if (completion) completion(fbRoute, nil);
        }];
    }];
}

- (void)startTurnByTurnNavigationWithRoute:(SKRoute *)route
                              onStepUpdate:(void (^)(SKRouteStep *step, CLLocationDistance distanceToTurn))onStepUpdate
                                 onReroute:(void (^)(void))onReroute {
    self.activeRoute = route;
    self.isNavigating = YES;
    self.currentStepIndex = (route.steps.count > 1) ? 1 : 0;
    self.stepUpdateBlock = onStepUpdate;
    self.rerouteBlock = onReroute;

    if (route.steps.count > 0 && self.stepUpdateBlock) {
        SKRouteStep *first = [route.steps objectAtIndex:self.currentStepIndex];
        self.stepUpdateBlock(first, first.distanceMeters);
    }
}

- (void)stopNavigation {
    self.isNavigating = NO;
    self.activeRoute = nil;
    self.stepUpdateBlock = nil;
    self.rerouteBlock = nil;
}

- (void)updateUserLocation:(CLLocation *)location {
    if (!self.isNavigating || !self.activeRoute || !location) return;
    NSArray *steps = self.activeRoute.steps;
    if (steps.count == 0) return;

    if (self.currentStepIndex < (NSInteger)steps.count) {
        SKRouteStep *step = [steps objectAtIndex:self.currentStepIndex];
        CLLocation *target = [[[CLLocation alloc] initWithLatitude:step.coordinate.latitude longitude:step.coordinate.longitude] autorelease];
        CLLocationDistance dist = [location distanceFromLocation:target];
        if (dist < 32.0 && self.currentStepIndex + 1 < (NSInteger)steps.count) {
            self.currentStepIndex++;
            step = [steps objectAtIndex:self.currentStepIndex];
            target = [[[CLLocation alloc] initWithLatitude:step.coordinate.latitude longitude:step.coordinate.longitude] autorelease];
            dist = [location distanceFromLocation:target];
        }
        if (self.stepUpdateBlock) {
            self.stepUpdateBlock(step, dist);
        }
    }

    // Проверка отклонения от маршрута с защитой от спама запросами (не чаще 1 раза в 14 сек)
    CLLocationDistance minDist = 999999.0;
    for (CLLocation *pt in self.activeRoute.polylinePoints) {
        CLLocationDistance d = [location distanceFromLocation:pt];
        if (d < minDist) minDist = d;
    }
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    if (minDist > 75.0 && (now - self.lastRerouteTimestamp) > 14.0) {
        self.lastRerouteTimestamp = now;
        if (self.rerouteBlock) self.rerouteBlock();
        CLLocationCoordinate2D dest = self.activeRoute.endCoordinate;
        [self calculateRouteFrom:location.coordinate to:dest mode:self.activeMode completion:^(SKRoute *route, NSError *error) {
            if (route) {
                self.currentStepIndex = (route.steps.count > 1) ? 1 : 0;
            }
        }];
    }
}

- (void)dealloc {
    [_activeRoute release];
    [_geocodeCache release];
    [_stepUpdateBlock release];
    [_rerouteBlock release];
    [super dealloc];
}
@end
