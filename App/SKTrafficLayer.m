#import "SKTrafficLayer.h"
#import "SKLocalization.h"

@implementation SKTrafficEvent
@synthesize type = _type, title = _title, coordinate = _coordinate, congestionLevel = _congestionLevel;
- (void)dealloc { [_title release]; [super dealloc]; }
@end

@interface SKTrafficLayer ()
@property (nonatomic, retain) NSMutableArray *mutableEvents;
@property (nonatomic, assign, readwrite) NSInteger cityTrafficScore;
@end

@implementation SKTrafficLayer
@synthesize mutableEvents = _mutableEvents, cityTrafficScore = _cityTrafficScore;

+ (instancetype)shared {
    static SKTrafficLayer *layer = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        layer = [[SKTrafficLayer alloc] init];
    });
    return layer;
}

- (instancetype)init {
    if ((self = [super init])) {
        _mutableEvents = [[NSMutableArray alloc] init];
        _cityTrafficScore = 4;
    }
    return self;
}

- (NSArray *)events {
    return [[self.mutableEvents copy] autorelease];
}

- (void)refreshTrafficAround:(CLLocationCoordinate2D)coord completion:(void (^)(NSArray *, NSInteger))completion {
    NSString *query = [NSString stringWithFormat:
        @"[out:json][timeout:7];(node[\"highway\"~\"speed_camera|traffic_signals\"](around:3500,%f,%f);way[\"highway\"=\"construction\"](around:4500,%f,%f););out center 35;",
        coord.latitude, coord.longitude, coord.latitude, coord.longitude];

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"http://overpass-api.de/api/interpreter"]];
    [req setHTTPMethod:@"POST"];
    [req setTimeoutInterval:7.0];
    NSString *encoded = [query stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
    [req setHTTPBody:[[NSString stringWithFormat:@"data=%@", encoded] dataUsingEncoding:NSUTF8StringEncoding]];

    [NSURLConnection sendAsynchronousRequest:req queue:[NSOperationQueue mainQueue] completionHandler:^(NSURLResponse *resp, NSData *data, NSError *err) {
        NSMutableArray *userEvents = [NSMutableArray array];
        for (SKTrafficEvent *old in self.mutableEvents) {
            if (old.type == SKTrafficEventAccident) [userEvents addObject:old];
        }
        [self.mutableEvents removeAllObjects];
        [self.mutableEvents addObjectsFromArray:userEvents];

        BOOL isEn = [SKLocalization shared].isEnglish;
        NSInteger signalsCount = 0;
        if (data) {
            NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            for (NSDictionary *el in [json objectForKey:@"elements"]) {
                NSDictionary *tags = [el objectForKey:@"tags"];
                double lat = [el objectForKey:@"lat"] ? [[el objectForKey:@"lat"] doubleValue] : [[[el objectForKey:@"center"] objectForKey:@"lat"] doubleValue];
                double lon = [el objectForKey:@"lon"] ? [[el objectForKey:@"lon"] doubleValue] : [[[el objectForKey:@"center"] objectForKey:@"lon"] doubleValue];
                if (lat == 0 && lon == 0) continue;

                NSString *hw = [tags objectForKey:@"highway"];
                if ([hw isEqualToString:@"traffic_signals"]) {
                    signalsCount++;
                    if (signalsCount % 3 != 0) continue;
                    SKTrafficEvent *ev = [[[SKTrafficEvent alloc] init] autorelease];
                    ev.coordinate = CLLocationCoordinate2DMake(lat, lon);
                    ev.type = SKTrafficEventHeavyTraffic;
                    ev.title = isEn ? @"Dense Traffic" : @"Плотное движение";
                    ev.congestionLevel = 6;
                    [self.mutableEvents addObject:ev];
                } else if ([hw isEqualToString:@"speed_camera"]) {
                    SKTrafficEvent *ev = [[[SKTrafficEvent alloc] init] autorelease];
                    ev.coordinate = CLLocationCoordinate2DMake(lat, lon);
                    ev.type = SKTrafficEventCamera;
                    ev.title = isEn ? @"Speed Camera" : @"Камера";
                    ev.congestionLevel = 2;
                    [self.mutableEvents addObject:ev];
                } else {
                    SKTrafficEvent *ev = [[[SKTrafficEvent alloc] init] autorelease];
                    ev.coordinate = CLLocationCoordinate2DMake(lat, lon);
                    ev.type = SKTrafficEventRoadworks;
                    ev.title = isEn ? @"Roadworks" : @"Дорожные работы";
                    ev.congestionLevel = 7;
                    [self.mutableEvents addObject:ev];
                }
            }
        }

        NSDateComponents *comps = [[NSCalendar currentCalendar] components:NSHourCalendarUnit fromDate:[NSDate date]];
        NSInteger hour = [comps hour];
        BOOL rushHour = (hour >= 8 && hour <= 10) || (hour >= 17 && hour <= 20);
        NSInteger densityBonus = MIN(4, (NSInteger)(signalsCount / 4));
        self.cityTrafficScore = MIN(10, MAX(1, (rushHour ? 5 : 2) + densityBonus + (NSInteger)userEvents.count));

        if (completion) completion(self.events, self.cityTrafficScore);
    }];
}

- (void)reportUserEventAt:(CLLocationCoordinate2D)coord type:(SKTrafficEventType)type comment:(NSString *)comment {
    SKTrafficEvent *ev = [[[SKTrafficEvent alloc] init] autorelease];
    ev.coordinate = coord;
    ev.type = type;
    ev.title = comment.length > 0 ? comment : @"ДТП";
    ev.congestionLevel = 9;
    [self.mutableEvents addObject:ev];
    self.cityTrafficScore = MIN(10, self.cityTrafficScore + 1);
}

- (void)dealloc {
    [_mutableEvents release];
    [super dealloc];
}
@end
