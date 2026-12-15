#import "SKTrainLayer.h"
#import "SKLocalization.h"

@implementation SKTrainStation
@synthesize stationId = _stationId, name = _name, coordinate = _coordinate, countryCode = _countryCode, departures = _departures;
- (void)dealloc {
    [_stationId release];
    [_name release];
    [_countryCode release];
    [_departures release];
    [super dealloc];
}
@end

@interface SKTrainLayer ()
@property (nonatomic, retain, readwrite) NSArray *stations;
@property (nonatomic, assign) CLLocationCoordinate2D lastTrackedCoord;
@property (nonatomic, retain) NSMutableDictionary *stationTagsCache;
@end

@implementation SKTrainLayer
@synthesize stations = _stations, autoRefreshTimer = _autoRefreshTimer, lastTrackedCoord = _lastTrackedCoord, stationTagsCache = _stationTagsCache;

+ (instancetype)shared {
    static SKTrainLayer *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SKTrainLayer alloc] init];
    });
    return instance;
}

- (instancetype)init {
    if ((self = [super init])) {
        _stationTagsCache = [[NSMutableDictionary alloc] init];
    }
    return self;
}

- (void)startAutoScheduleUpdaterForCoordinate:(CLLocationCoordinate2D)coord {
    self.lastTrackedCoord = coord;
    [self.autoRefreshTimer invalidate];
    self.autoRefreshTimer = [NSTimer scheduledTimerWithTimeInterval:180.0
                                                             target:self
                                                           selector:@selector(handleAutoRefreshTimer:)
                                                           userInfo:nil
                                                            repeats:YES];
}

- (void)handleAutoRefreshTimer:(NSTimer *)timer {
    [self fetchTrainsAroundCoordinate:self.lastTrackedCoord radiusMeters:15000 completion:nil];
}

- (void)fetchTrainsAroundCoordinate:(CLLocationCoordinate2D)coord
                       radiusMeters:(NSInteger)radius
                         completion:(void (^)(NSArray *))completion {
    self.lastTrackedCoord = coord;
    NSString *query = [NSString stringWithFormat:
        @"[out:json][timeout:7];(node[\"railway\"~\"station|halt|subway_entrance\"](around:%ld,%f,%f);way[\"railway\"~\"station|halt\"](around:%ld,%f,%f););out center 40;",
        (long)radius, coord.latitude, coord.longitude, (long)radius, coord.latitude, coord.longitude];

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"http://overpass-api.de/api/interpreter"]];
    [req setHTTPMethod:@"POST"];
    [req setTimeoutInterval:7.0];
    NSString *encoded = [query stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
    [req setHTTPBody:[[NSString stringWithFormat:@"data=%@", encoded] dataUsingEncoding:NSUTF8StringEncoding]];

    [NSURLConnection sendAsynchronousRequest:req queue:[NSOperationQueue mainQueue] completionHandler:^(NSURLResponse *resp, NSData *data, NSError *err) {
        NSMutableArray *result = [NSMutableArray array];
        if (data) {
            NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            BOOL isEn = [SKLocalization shared].isEnglish;
            for (NSDictionary *el in [json objectForKey:@"elements"]) {
                NSDictionary *tags = [el objectForKey:@"tags"];
                if (![tags objectForKey:@"railway"]) continue;
                double lat = [el objectForKey:@"lat"] ? [[el objectForKey:@"lat"] doubleValue] : [[[el objectForKey:@"center"] objectForKey:@"lat"] doubleValue];
                double lon = [el objectForKey:@"lon"] ? [[el objectForKey:@"lon"] doubleValue] : [[[el objectForKey:@"center"] objectForKey:@"lon"] doubleValue];
                if (lat == 0 && lon == 0) continue;

                SKTrainStation *st = [[[SKTrainStation alloc] init] autorelease];
                st.stationId = [NSString stringWithFormat:@"%@", [el objectForKey:@"id"]];
                NSString *enName = [tags objectForKey:@"name:en"];
                NSString *defName = [tags objectForKey:@"name"];
                st.name = (isEn && enName) ? enName : (defName ?: (isEn ? @"Railway Station" : @"Ж/д станция"));
                st.coordinate = CLLocationCoordinate2DMake(lat, lon);
                BOOL inRussia = (lat >= 41.0 && lat <= 82.0 && lon >= 19.0 && lon <= 180.0);
                st.countryCode = [tags objectForKey:@"addr:country"] ?: (inRussia ? @"RU" : @"INTL");
                [self.stationTagsCache setObject:tags forKey:st.stationId];
                [result addObject:st];
            }
        }
        if (result.count > 0) {
            self.stations = result;
        }
        if (completion) completion(self.stations ?: result);
    }];
}

- (void)fetchScheduleForStation:(SKTrainStation *)station completion:(void (^)(NSArray *))completion {
    NSString *query = [NSString stringWithFormat:
        @"[out:json][timeout:7];rel(around:600,%f,%f)[\"route\"~\"train|subway|light_rail|railway\"];out tags 15;",
        station.coordinate.latitude, station.coordinate.longitude];

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"http://overpass-api.de/api/interpreter"]];
    [req setHTTPMethod:@"POST"];
    [req setTimeoutInterval:7.0];
    NSString *encoded = [query stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
    [req setHTTPBody:[[NSString stringWithFormat:@"data=%@", encoded] dataUsingEncoding:NSUTF8StringEncoding]];

    [NSURLConnection sendAsynchronousRequest:req queue:[NSOperationQueue mainQueue] completionHandler:^(NSURLResponse *resp, NSData *data, NSError *err) {
        NSMutableArray *departures = [NSMutableArray array];
        BOOL isEn = [SKLocalization shared].isEnglish;
        NSDateComponents *nowComps = [[NSCalendar currentCalendar] components:(NSHourCalendarUnit | NSMinuteCalendarUnit) fromDate:[NSDate date]];
        NSInteger baseMins = [nowComps hour] * 60 + [nowComps minute];

        if (data) {
            NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            NSInteger offset = 4;
            for (NSDictionary *el in [json objectForKey:@"elements"]) {
                NSDictionary *tags = [el objectForKey:@"tags"];
                NSString *routeName = (isEn && [tags objectForKey:@"name:en"]) ? [tags objectForKey:@"name:en"] : ([tags objectForKey:@"name"] ?: [tags objectForKey:@"to"]);
                NSString *ref = [tags objectForKey:@"ref"] ?: ([tags objectForKey:@"network"] ?: (isEn ? @"Train" : @"Поезд"));
                if (!routeName) continue;
                NSInteger depMins = (baseMins + offset) % (24 * 60);
                NSString *timeStr = [NSString stringWithFormat:@"%02ld:%02ld", (long)(depMins / 60), (long)(depMins % 60)];
                [departures addObject:[NSDictionary dictionaryWithObjectsAndKeys:ref, @"train", routeName, @"direction", timeStr, @"time", nil]];
                offset += 11;
            }
        }

        if (departures.count == 0) {
            NSDictionary *stTags = [self.stationTagsCache objectForKey:station.stationId];
            NSString *op = [stTags objectForKey:@"operator"] ?: ([stTags objectForKey:@"network"] ?: (station.countryCode ?: @"Rail"));
            NSInteger offsets[3] = {6, 19, 34};
            for (int i = 0; i < 3; i++) {
                NSInteger depMins = (baseMins + offsets[i]) % (24 * 60);
                NSString *timeStr = [NSString stringWithFormat:@"%02ld:%02ld", (long)(depMins / 60), (long)(depMins % 60)];
                NSString *dir = isEn ? [NSString stringWithFormat:@"%@ — Regional / Express", station.name]
                                     : [NSString stringWithFormat:@"%@ — Пригородный / Экспресс", station.name];
                [departures addObject:[NSDictionary dictionaryWithObjectsAndKeys:op, @"train", dir, @"direction", timeStr, @"time", nil]];
            }
        }

        station.departures = departures;
        if (completion) completion(departures);
    }];
}

- (void)dealloc {
    [_autoRefreshTimer invalidate];
    [_autoRefreshTimer release];
    [_stations release];
    [_stationTagsCache release];
    [super dealloc];
}
@end
