#import "SKRelease10Manager.h"
#import <QuartzCore/QuartzCore.h>
#import <QuartzCore/QuartzCore.h>
#import "SKMapOverlayHUD.h"
#import "SKMapView.h"
#import "SKLocalization.h"
#import "SKTileLoader.h"
#import "SKTrainLayer.h"
#import "SKTrafficLayer.h"
#import "SKRouteManager.h"
#import "SKRouteSetupViewController.h"
#import "SKSavedPlacesManager.h"
#import "SKCompassView.h"
#import "SKSnowOverlayView.h"
#import "SKSettingsViewController.h"

@interface SKMapOverlayHUD () <CLLocationManagerDelegate, UIAlertViewDelegate, SKRouteSetupDelegate>
@property (nonatomic, assign) SKMapView *mapView;
@property (nonatomic, retain) CLLocationManager *locMgr;
@property (nonatomic, assign) CLLocationCoordinate2D userCoord;
@property (nonatomic, assign) BOOL hasUserCoord;
@property (nonatomic, assign) BOOL didAutoCenterOnFirstGPS;

@property (nonatomic, assign) NSInteger zoom;
@property (nonatomic, assign) double centerX;
@property (nonatomic, assign) double centerY;
@property (nonatomic, assign) CLLocationCoordinate2D currentMapCenterCoord;
@property (nonatomic, assign) CLLocationCoordinate2D lastFetchedCenterCoord;
@property (nonatomic, assign) BOOL hasPin;
@property (nonatomic, assign) double pinLat;
@property (nonatomic, assign) double pinLon;

@property (nonatomic, retain) SKSnowOverlayView *snowView;
@property (nonatomic, retain) SKCompassView *compassView;
@property (nonatomic, retain) UIButton *gpsButton;
@property (nonatomic, retain) UILabel *trafficBadgeLabel;
@property (nonatomic, retain) UIView *navBanner;
@property (nonatomic, retain) UILabel *navTurnBadgeLabel;
@property (nonatomic, retain) UILabel *navInstructionLabel;
@property (nonatomic, retain) UIView *toolbarView;
@property (nonatomic, retain) UIButton *routeToolbarBtn;
@property (nonatomic, retain) UIButton *placesToolbarBtn;
@property (nonatomic, retain) UIButton *eventToolbarBtn;
@property (nonatomic, retain) NSMutableArray *dynamicPins;
@property (nonatomic, retain) NSTimer *autoTrafficTimer;

@property (nonatomic, copy) NSString *routeStartName;
@property (nonatomic, copy) NSString *routeEndName;
@end

@implementation SKMapOverlayHUD
@synthesize mapView = _mapView, locMgr = _locMgr, userCoord = _userCoord, hasUserCoord = _hasUserCoord, didAutoCenterOnFirstGPS = _didAutoCenterOnFirstGPS;
@synthesize zoom = _zoom, centerX = _centerX, centerY = _centerY, currentMapCenterCoord = _currentMapCenterCoord, lastFetchedCenterCoord = _lastFetchedCenterCoord, hasPin = _hasPin, pinLat = _pinLat, pinLon = _pinLon;
@synthesize snowView = _snowView, compassView = _compassView, gpsButton = _gpsButton, trafficBadgeLabel = _trafficBadgeLabel, navBanner = _navBanner, navTurnBadgeLabel = _navTurnBadgeLabel, navInstructionLabel = _navInstructionLabel, toolbarView = _toolbarView, routeToolbarBtn = _routeToolbarBtn, placesToolbarBtn = _placesToolbarBtn, eventToolbarBtn = _eventToolbarBtn, dynamicPins = _dynamicPins, autoTrafficTimer = _autoTrafficTimer;
@synthesize routeStartName = _routeStartName, routeEndName = _routeEndName;

+ (void)attachToMapView:(SKMapView *)mapView {
    if (!mapView) return;
    for (UIView *sub in mapView.subviews) {
        if ([sub isKindOfClass:[SKMapOverlayHUD class]]) return;
    }
    SKMapOverlayHUD *hud = [[[SKMapOverlayHUD alloc] initWithFrame:mapView.bounds] autorelease];
    hud.mapView = mapView;
    hud.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [mapView addSubview:hud];
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        _dynamicPins = [[NSMutableArray alloc] init];
        _zoom = 12;
        _currentMapCenterCoord = CLLocationCoordinate2DMake(55.7558, 37.6173);

        _snowView = [[SKSnowOverlayView alloc] initWithFrame:self.bounds];
        _snowView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [_snowView setSnowEnabled:[[NSUserDefaults standardUserDefaults] boolForKey:@"SK_SnowTheme"]];
        [self addSubview:_snowView];

        // Компактный однострочный баннер поворота (высота 32 pt)
        _navBanner = [[UIView alloc] initWithFrame:CGRectMake(8, 24, frame.size.width - 16, 32)];
        _navBanner.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        _navBanner.backgroundColor = [UIColor colorWithRed:0.08 green:0.46 blue:0.22 alpha:0.95];
        _navBanner.layer.cornerRadius = 7.0;
        _navBanner.hidden = YES;

        _navTurnBadgeLabel = [[UILabel alloc] initWithFrame:CGRectMake(6, 3, 66, 26)];
        _navTurnBadgeLabel.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.28];
        _navTurnBadgeLabel.textColor = [UIColor yellowColor];
        _navTurnBadgeLabel.font = [UIFont boldSystemFontOfSize:11.5];
        _navTurnBadgeLabel.textAlignment = NSTextAlignmentCenter;
        _navTurnBadgeLabel.layer.cornerRadius = 5.0;
        _navTurnBadgeLabel.clipsToBounds = YES;
        [_navBanner addSubview:_navTurnBadgeLabel];

        _navInstructionLabel = [[UILabel alloc] initWithFrame:CGRectMake(76, 3, frame.size.width - 122, 26)];
        _navInstructionLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        _navInstructionLabel.backgroundColor = [UIColor clearColor];
        _navInstructionLabel.textColor = [UIColor whiteColor];
        _navInstructionLabel.font = [UIFont boldSystemFontOfSize:11.5];
        _navInstructionLabel.adjustsFontSizeToFitWidth = YES;
        _navInstructionLabel.minimumScaleFactor = 0.78;
        [_navBanner addSubview:_navInstructionLabel];

        UIButton *stopBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        stopBtn.frame = CGRectMake(frame.size.width - 42, 4, 24, 24);
        stopBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
        stopBtn.backgroundColor = [UIColor colorWithRed:0.85 green:0.18 blue:0.18 alpha:1.0];
        stopBtn.layer.cornerRadius = 5.0;
        stopBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
        [stopBtn setTitle:@"×" forState:UIControlStateNormal];
        [stopBtn addTarget:self action:@selector(stopNavigationTapped) forControlEvents:UIControlEventTouchUpInside];
        [_navBanner addSubview:stopBtn];
        [self addSubview:_navBanner];

        // Индикатор пробок слева ниже верхних кнопок
        _trafficBadgeLabel = [[UILabel alloc] initWithFrame:CGRectMake(10, 72, 108, 24)];
        _trafficBadgeLabel.backgroundColor = [UIColor colorWithRed:0.82 green:0.18 blue:0.18 alpha:0.90];
        _trafficBadgeLabel.textColor = [UIColor whiteColor];
        _trafficBadgeLabel.font = [UIFont boldSystemFontOfSize:11];
        _trafficBadgeLabel.textAlignment = NSTextAlignmentCenter;
        _trafficBadgeLabel.layer.cornerRadius = 6.0;
        _trafficBadgeLabel.clipsToBounds = YES;
        _trafficBadgeLabel.text = @"Пробки: 4 б.";
        [self addSubview:_trafficBadgeLabel];

        // Компас справа ниже всех верхних кнопок SKMapView
        _compassView = [[SKCompassView alloc] initWithFrame:CGRectMake(frame.size.width - 44, 72, 36, 36)];
        _compassView.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleBottomMargin;
        [_compassView addTarget:self action:@selector(compassTapped) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_compassView];

        // Кнопка «Моё местоположение» сразу под компасом
        _gpsButton = [[UIButton buttonWithType:UIButtonTypeCustom] retain];
        _gpsButton.frame = CGRectMake(frame.size.width - 44, 114, 36, 36);
        _gpsButton.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleBottomMargin;
        _gpsButton.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.90];
        _gpsButton.layer.cornerRadius = 18.0;
        _gpsButton.layer.borderWidth = 1.5;
        _gpsButton.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.4].CGColor;
        _gpsButton.titleLabel.font = [UIFont boldSystemFontOfSize:15];
        [_gpsButton setTitle:@"◎" forState:UIControlStateNormal];
        [_gpsButton setTitleColor:[UIColor colorWithRed:0.25 green:0.68 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
        [_gpsButton addTarget:self action:@selector(centerOnUserLocationTapped) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_gpsButton];

        // Нижняя панель из 3 кнопок
        _toolbarView = [[UIView alloc] initWithFrame:CGRectMake(10, frame.size.height - 118, frame.size.width - 20, 34)];
        _toolbarView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
        _toolbarView.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.86];
        _toolbarView.layer.cornerRadius = 8.0;

        CGFloat w = (_toolbarView.bounds.size.width - 16) / 3.0;
        _routeToolbarBtn = [[self makeActionButtonWithTitle:@"Маршрут" frame:CGRectMake(4, 3, w, 28) action:@selector(routeButtonTapped)] retain];
        _placesToolbarBtn = [[self makeActionButtonWithTitle:@"Дом / Места" frame:CGRectMake(8 + w, 3, w, 28) action:@selector(placesButtonTapped)] retain];
        _eventToolbarBtn = [[self makeActionButtonWithTitle:@"+ Событие" frame:CGRectMake(12 + w * 2, 3, w, 28) action:@selector(reportEventTapped)] retain];
        [_toolbarView addSubview:_routeToolbarBtn];
        [_toolbarView addSubview:_placesToolbarBtn];
        [_toolbarView addSubview:_eventToolbarBtn];
        [self addSubview:_toolbarView];

        _locMgr = [[CLLocationManager alloc] init];
        _locMgr.delegate = self;
        _locMgr.desiredAccuracy = kCLLocationAccuracyBest;
        _locMgr.distanceFilter = 5.0;
        _locMgr.headingFilter = 2.0;
        [_locMgr startUpdatingLocation];
        if ([CLLocationManager headingAvailable]) {
            [_locMgr startUpdatingHeading];
        }

        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onSettingsChanged) name:SKSettingsChangedNotification object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onLanguageChanged) name:SKLanguageDidChangeNotification object:nil];

        _autoTrafficTimer = [[NSTimer scheduledTimerWithTimeInterval:90.0 target:self selector:@selector(periodicAutoRefresh) userInfo:nil repeats:YES] retain];
        [self updateLocalizedTitles];
        [self refreshLayersAround:_currentMapCenterCoord];
    }
    return self;
}

- (UIButton *)makeActionButtonWithTitle:(NSString *)title frame:(CGRect)frame action:(SEL)sel {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
    btn.frame = frame;
    btn.backgroundColor = [UIColor colorWithWhite:0.24 alpha:0.95];
    btn.layer.cornerRadius = 6.0;
    btn.titleLabel.font = [UIFont boldSystemFontOfSize:11.5];
    [btn setTitle:title forState:UIControlStateNormal];
    [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [btn addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    return btn;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;

    self.navBanner.frame = CGRectMake(8.0, 24.0, w - 16.0, 32.0);

    // Определяем нижний край верхних кнопок SKMapView, чтобы компас и бейдж пробок не перекрывались
    CGFloat topClearY = 68.0;
    if (self.mapView) {
        for (UIView *sub in self.mapView.subviews) {
            if (sub == self || sub.hidden || sub.alpha < 0.05) continue;
            CGRect f = sub.frame;
            if (f.origin.y < 120.0 && f.size.height > 10.0 && f.size.height < 110.0) {
                CGFloat bottom = CGRectGetMaxY(f) + 8.0;
                if (bottom > topClearY) topClearY = bottom;
            }
        }
    }
    if (!self.navBanner.hidden) {
        CGFloat bannerBottom = CGRectGetMaxY(self.navBanner.frame) + 6.0;
        if (bannerBottom > topClearY) topClearY = bannerBottom;
    }

    BOOL showTraffic = ![[NSUserDefaults standardUserDefaults] objectForKey:@"SK_ShowTraffic"] || [[NSUserDefaults standardUserDefaults] boolForKey:@"SK_ShowTraffic"];
    self.trafficBadgeLabel.hidden = !showTraffic || !self.navBanner.hidden;
    self.trafficBadgeLabel.frame = CGRectMake(10.0, topClearY, 108.0, 24.0);

    CGFloat compassY = topClearY + 54.0;
    self.compassView.frame = CGRectMake(w - 44.0, compassY, 36.0, 36.0);
    self.gpsButton.frame = CGRectMake(w - 44.0, compassY + 42.0, 36.0, 36.0);

    self.toolbarView.frame = CGRectMake(10.0, h - 118.0, w - 20.0, 34.0);
    CGFloat btnW = (self.toolbarView.bounds.size.width - 16.0) / 3.0;
    self.routeToolbarBtn.frame = CGRectMake(4.0, 3.0, btnW, 28.0);
    self.placesToolbarBtn.frame = CGRectMake(8.0 + btnW, 3.0, btnW, 28.0);
    self.eventToolbarBtn.frame = CGRectMake(12.0 + btnW * 2.0, 3.0, btnW, 28.0);
    [self sk_setupOrUpdateFPSCounter];
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (hit == self || hit == self.snowView) {
        return nil;
    }
    return hit;
}

- (void)syncWithMapZoom:(NSInteger)zoom centerX:(double)centerX centerY:(double)centerY hasPin:(BOOL)hasPin pinLat:(double)pinLat pinLon:(double)pinLon {
    self.zoom = zoom;
    self.centerX = centerX;
    self.centerY = centerY;
    self.hasPin = hasPin;
    self.pinLat = pinLat;
    self.pinLon = pinLon;

    double n = pow(2.0, zoom);
    double nx = (centerX <= 1.5 && centerY <= 1.5) ? centerX : (centerX / n);
    double ny = (centerX <= 1.5 && centerY <= 1.5) ? centerY : (centerY / n);
    double lon = nx * 360.0 - 180.0;
    double latRad = atan(sinh(M_PI * (1.0 - 2.0 * ny)));
    double lat = latRad * 180.0 / M_PI;

    if (lat >= -85.0 && lat <= 85.0 && lon >= -180.0 && lon <= 180.0) {
        self.currentMapCenterCoord = CLLocationCoordinate2DMake(lat, lon);
        [[NSUserDefaults standardUserDefaults] setDouble:lat forKey:@"SK_LastMapLat"];
        [[NSUserDefaults standardUserDefaults] setDouble:lon forKey:@"SK_LastMapLon"];
        [[NSUserDefaults standardUserDefaults] setInteger:zoom forKey:@"SK_LastMapZoom"];

        CLLocation *cur = [[[CLLocation alloc] initWithLatitude:lat longitude:lon] autorelease];
        CLLocation *prev = [[[CLLocation alloc] initWithLatitude:self.lastFetchedCenterCoord.latitude longitude:self.lastFetchedCenterCoord.longitude] autorelease];
        if ([cur distanceFromLocation:prev] > 3500.0) {
            [self refreshLayersAround:self.currentMapCenterCoord];
        }
    }

    [self rebuildOverlayMarkers];
    if ([SKRouteManager shared].activeRoute) {
        [self setNeedsDisplay];
    }
}

- (CGPoint)screenPointForCoordinate:(CLLocationCoordinate2D)coord {
    double n = pow(2.0, self.zoom);
    double tx = (coord.longitude + 180.0) / 360.0 * n;
    double latRad = coord.latitude * M_PI / 180.0;
    double ty = (1.0 - log(tan(latRad) + 1.0 / cos(latRad)) / M_PI) / 2.0 * n;

    double cx = (self.centerX <= 1.5 && self.centerY <= 1.5) ? (self.centerX * n) : self.centerX;
    double cy = (self.centerX <= 1.5 && self.centerY <= 1.5) ? (self.centerY * n) : self.centerY;

    double px = self.bounds.size.width / 2.0 + (tx - cx) * 256.0;
    double py = self.bounds.size.height / 2.0 + (ty - cy) * 256.0;
    return CGPointMake(px, py);
}

- (void)drawRect:(CGRect)rect {
    SKRoute *route = [SKRouteManager shared].activeRoute;
    if (!route || route.polylinePoints.count < 2) return;

    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSetLineWidth(ctx, 5.0);
    CGContextSetLineCap(ctx, kCGLineCapRound);
    CGContextSetLineJoin(ctx, kCGLineJoinRound);
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.10 green:0.52 blue:1.0 alpha:0.95].CGColor);

    CGRect clipBounds = CGRectInset(self.bounds, -120.0, -120.0);
    BOOL penDown = NO;
    for (CLLocation *loc in route.polylinePoints) {
        CGPoint pt = [self screenPointForCoordinate:loc.coordinate];
        if (!CGRectContainsPoint(clipBounds, pt)) {
            penDown = NO;
            continue;
        }
        if (!penDown) {
            CGContextMoveToPoint(ctx, pt.x, pt.y);
            penDown = YES;
        } else {
            CGContextAddLineToPoint(ctx, pt.x, pt.y);
        }
    }
    CGContextStrokePath(ctx);

    CGPoint pStart = [self screenPointForCoordinate:route.startCoordinate];
    if (CGRectContainsPoint(clipBounds, pStart)) {
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:0.15 green:0.78 blue:0.30 alpha:1.0].CGColor);
        CGContextFillEllipseInRect(ctx, CGRectMake(pStart.x - 6, pStart.y - 6, 12, 12));
    }
    CGPoint pEnd = [self screenPointForCoordinate:route.endCoordinate];
    if (CGRectContainsPoint(clipBounds, pEnd)) {
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:0.92 green:0.20 blue:0.20 alpha:1.0].CGColor);
        CGContextFillEllipseInRect(ctx, CGRectMake(pEnd.x - 7, pEnd.y - 7, 14, 14));
    }
}

- (void)rebuildOverlayMarkers {
    for (UIView *v in self.dynamicPins) {
        [v removeFromSuperview];
    }
    [self.dynamicPins removeAllObjects];

    BOOL showTrains = ![[NSUserDefaults standardUserDefaults] objectForKey:@"SK_ShowTrains"] || [[NSUserDefaults standardUserDefaults] boolForKey:@"SK_ShowTrains"];
    BOOL showTraffic = ![[NSUserDefaults standardUserDefaults] objectForKey:@"SK_ShowTraffic"] || [[NSUserDefaults standardUserDefaults] boolForKey:@"SK_ShowTraffic"];

    if (showTrains) {
        NSArray *stations = [SKTrainLayer shared].stations;
        for (NSInteger i = 0; i < (NSInteger)stations.count; i++) {
            SKTrainStation *st = [stations objectAtIndex:i];
            CGPoint pt = [self screenPointForCoordinate:st.coordinate];
            if (!CGRectContainsPoint(CGRectInset(self.bounds, -25, -25), pt)) continue;

            UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
            btn.frame = CGRectMake(pt.x - 12, pt.y - 12, 24, 24);
            btn.backgroundColor = [UIColor colorWithRed:0.1 green:0.45 blue:0.88 alpha:0.95];
            btn.layer.cornerRadius = 12.0;
            btn.layer.borderWidth = 1.5;
            btn.layer.borderColor = [UIColor whiteColor].CGColor;
            btn.titleLabel.font = [UIFont boldSystemFontOfSize:9.5];
            [btn setTitle:@"ЖД" forState:UIControlStateNormal];
            btn.tag = 1000 + i;
            [btn addTarget:self action:@selector(trainStationTapped:) forControlEvents:UIControlEventTouchUpInside];
            [self addSubview:btn];
            [self.dynamicPins addObject:btn];
        }
    }

    if (showTraffic) {
        NSArray *events = [SKTrafficLayer shared].events;
        for (SKTrafficEvent *ev in events) {
            CGPoint pt = [self screenPointForCoordinate:ev.coordinate];
            if (!CGRectContainsPoint(CGRectInset(self.bounds, -25, -25), pt)) continue;

            UILabel *badge = [[[UILabel alloc] initWithFrame:CGRectMake(pt.x - 9, pt.y - 9, 18, 18)] autorelease];
            if (ev.type == SKTrafficEventCamera) {
                badge.backgroundColor = [UIColor darkGrayColor];
                badge.text = @"К";
            } else if (ev.type == SKTrafficEventHeavyTraffic) {
                badge.backgroundColor = [UIColor colorWithRed:0.85 green:0.2 blue:0.15 alpha:0.9];
                badge.text = @"П";
            } else {
                badge.backgroundColor = [UIColor orangeColor];
                badge.text = @"!";
            }
            badge.textColor = [UIColor whiteColor];
            badge.font = [UIFont boldSystemFontOfSize:9.5];
            badge.textAlignment = NSTextAlignmentCenter;
            badge.layer.cornerRadius = 9.0;
            badge.clipsToBounds = YES;
            [self addSubview:badge];
            [self.dynamicPins addObject:badge];
        }
    }
}

- (void)trainStationTapped:(UIButton *)sender {
    NSInteger idx = sender.tag - 1000;
    NSArray *stations = [SKTrainLayer shared].stations;
    if (idx < 0 || idx >= (NSInteger)stations.count) return;
    SKTrainStation *st = [stations objectAtIndex:idx];

    [[SKTrainLayer shared] fetchScheduleForStation:st completion:^(NSArray *departures) {
        NSMutableString *msg = [NSMutableString string];
        NSInteger limit = MIN(6, (NSInteger)departures.count);
        for (NSInteger i = 0; i < limit; i++) {
            NSDictionary *d = [departures objectAtIndex:i];
            [msg appendFormat:@"%@ — %@ (%@)\n", [d objectForKey:@"time"], [d objectForKey:@"direction"], [d objectForKey:@"train"]];
        }
        UIAlertView *av = [[[UIAlertView alloc] initWithTitle:st.name message:msg delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil] autorelease];
        [av show];
    }];
}

- (void)moveMapToCoordinate:(CLLocationCoordinate2D)coord setPin:(BOOL)setPin {
    if ([self.mapView respondsToSelector:@selector(setCenterLatitude:longitude:)]) {
        [self.mapView setCenterLatitude:coord.latitude longitude:coord.longitude];
    }
    if (setPin && [self.mapView respondsToSelector:@selector(setPinLatitude:longitude:)]) {
        [self.mapView setPinLatitude:coord.latitude longitude:coord.longitude];
    }
}

- (void)centerOnUserLocationTapped {
    BOOL en = [SKLocalization shared].isEnglish;
    if (!self.hasUserCoord) {
        [self.locMgr stopUpdatingLocation];
        [self.locMgr startUpdatingLocation];
        UIAlertView *av = [[[UIAlertView alloc] initWithTitle:@"GPS"
                                                      message:en ? @"Determining GPS location..." : @"Определение точной геопозиции..."
                                                     delegate:nil
                                            cancelButtonTitle:@"OK"
                                            otherButtonTitles:nil] autorelease];
        [av show];
        return;
    }
    [self moveMapToCoordinate:self.userCoord setPin:NO];
}

- (UIViewController *)topHostViewController {
    UIResponder *r = self.mapView;
    while (r) {
        if ([r isKindOfClass:[UIViewController class]]) return (UIViewController *)r;
        r = [r nextResponder];
    }
    return [UIApplication sharedApplication].keyWindow.rootViewController;
}

- (void)routeButtonTapped {
    SKRouteSetupViewController *vc = [[[SKRouteSetupViewController alloc] init] autorelease];
    vc.delegate = self;
    vc.hasUserCoord = self.hasUserCoord;
    vc.userCoord = self.userCoord;
    vc.mapCenterCoord = self.currentMapCenterCoord;
    vc.hasPin = self.hasPin;
    vc.pinCoord = CLLocationCoordinate2DMake(self.pinLat, self.pinLon);

    UINavigationController *nav = [[[UINavigationController alloc] initWithRootViewController:vc] autorelease];
    if ([SKTileLoader shared].darkModeEnabled) {
        nav.navigationBar.barStyle = UIBarStyleBlack;
    }
    [[self topHostViewController] presentViewController:nav animated:YES completion:nil];
}

- (void)routeSetupDidBuildRoute:(SKRoute *)route startLabel:(NSString *)startLabel endLabel:(NSString *)endLabel {
    self.routeStartName = startLabel;
    self.routeEndName = endLabel;
    [self setNeedsDisplay];

    double km = route.totalDistanceMeters / 1000.0;
    NSInteger mins = MAX(1, (NSInteger)(route.totalDurationSeconds / 60.0));
    self.navBanner.hidden = NO;
    [self setNeedsLayout];

    self.navTurnBadgeLabel.text = [NSString stringWithFormat:@"%.1f км", km];
    self.navInstructionLabel.text = [NSString stringWithFormat:@"%ld мин • %@ → %@", (long)mins, startLabel, endLabel];

    [[SKRouteManager shared] startTurnByTurnNavigationWithRoute:route onStepUpdate:^(SKRouteStep *step, CLLocationDistance distanceToTurn) {
        NSString *distStr = (distanceToTurn >= 1000.0)
            ? [NSString stringWithFormat:@"%.1fкм", distanceToTurn / 1000.0]
            : [NSString stringWithFormat:@"%ldм", (long)distanceToTurn];
        self.navTurnBadgeLabel.text = [NSString stringWithFormat:@"%@ %@", step.arrowSymbol ?: @"↑", distStr];
        self.navInstructionLabel.text = step.instruction;
    } onReroute:^{
        self.navInstructionLabel.text = [SKLocalization shared].isEnglish ? @"Recalculating..." : @"Перестроение...";
    }];
}

- (void)stopNavigationTapped {
    [[SKRouteManager shared] stopNavigation];
    self.navBanner.hidden = YES;
    [self setNeedsLayout];
    [self setNeedsDisplay];
}

- (void)placesButtonTapped {
    BOOL en = [SKLocalization shared].isEnglish;
    SKSavedPlace *home = [[SKSavedPlacesManager shared] homePlace];
    SKSavedPlace *work = [[SKSavedPlacesManager shared] workPlace];

    NSString *homeStatus = home ? [NSString stringWithFormat:@"%.4f, %.4f", home.coordinate.latitude, home.coordinate.longitude] : (en ? @"not set" : @"не задан");
    NSString *workStatus = work ? [NSString stringWithFormat:@"%.4f, %.4f", work.coordinate.latitude, work.coordinate.longitude] : (en ? @"not set" : @"не задана");

    NSString *msg = [NSString stringWithFormat:
        en ? @"Home: %@\nWork: %@" : @"Дом: %@\nРабота: %@",
        homeStatus, workStatus];

    UIAlertView *av = [[[UIAlertView alloc] initWithTitle:en ? @"Home & Saved Places" : @"Дом и Мои места"
                                                  message:msg
                                                 delegate:self
                                        cancelButtonTitle:en ? @"Cancel" : @"Отмена"
                                        otherButtonTitles:
                        en ? @"Go to Home" : @"Перейти: Дом",
                        en ? @"Go to Work" : @"Перейти: Работа",
                        en ? @"Save Center as Home" : @"Сохранить центр как Дом",
                        en ? @"Save Center as Work" : @"Сохранить центр как Работа",
                        nil] autorelease];
    [av show];
}

- (void)reportEventTapped {
    CLLocationCoordinate2D target = self.hasPin ? CLLocationCoordinate2DMake(self.pinLat, self.pinLon) : self.currentMapCenterCoord;
    [[SKTrafficLayer shared] reportUserEventAt:target type:SKTrafficEventAccident comment:@"ДТП"];
    [self rebuildOverlayMarkers];
    BOOL en = [SKLocalization shared].isEnglish;
    self.trafficBadgeLabel.text = en ? [NSString stringWithFormat:@"Traffic: %ld/10", (long)[SKTrafficLayer shared].cityTrafficScore]
                                       : [NSString stringWithFormat:@"Пробки: %ld б.", (long)[SKTrafficLayer shared].cityTrafficScore];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (buttonIndex == alertView.cancelButtonIndex) return;
    if (buttonIndex == 1) {
        SKSavedPlace *home = [[SKSavedPlacesManager shared] homePlace];
        if (home) [self moveMapToCoordinate:home.coordinate setPin:YES];
    } else if (buttonIndex == 2) {
        SKSavedPlace *work = [[SKSavedPlacesManager shared] workPlace];
        if (work) [self moveMapToCoordinate:work.coordinate setPin:YES];
    } else if (buttonIndex == 3) {
        CLLocationCoordinate2D c = self.hasPin ? CLLocationCoordinate2DMake(self.pinLat, self.pinLon) : self.currentMapCenterCoord;
        [[SKSavedPlacesManager shared] savePlaceWithId:@"home" label:@"Дом" address:@"Дом" coordinate:c];
    } else if (buttonIndex == 4) {
        CLLocationCoordinate2D c = self.hasPin ? CLLocationCoordinate2DMake(self.pinLat, self.pinLon) : self.currentMapCenterCoord;
        [[SKSavedPlacesManager shared] savePlaceWithId:@"work" label:@"Работа" address:@"Работа" coordinate:c];
    }
}

- (void)compassTapped {
    [self.compassView updateHeadingDegrees:0];
}

- (void)periodicAutoRefresh {
    [self refreshLayersAround:self.currentMapCenterCoord];
}

- (void)refreshLayersAround:(CLLocationCoordinate2D)coord {
    self.lastFetchedCenterCoord = coord;
    BOOL showTrains = ![[NSUserDefaults standardUserDefaults] objectForKey:@"SK_ShowTrains"] || [[NSUserDefaults standardUserDefaults] boolForKey:@"SK_ShowTrains"];
    BOOL showTraffic = ![[NSUserDefaults standardUserDefaults] objectForKey:@"SK_ShowTraffic"] || [[NSUserDefaults standardUserDefaults] boolForKey:@"SK_ShowTraffic"];

    if (showTrains) {
        [[SKTrainLayer shared] startAutoScheduleUpdaterForCoordinate:coord];
        [[SKTrainLayer shared] fetchTrainsAroundCoordinate:coord radiusMeters:15000 completion:^(NSArray *stations) {
            [self rebuildOverlayMarkers];
        }];
    }
    if (showTraffic) {
        [[SKTrafficLayer shared] refreshTrafficAround:coord completion:^(NSArray *events, NSInteger score) {
            BOOL isEn = [SKLocalization shared].isEnglish;
            self.trafficBadgeLabel.text = isEn ? [NSString stringWithFormat:@"Traffic: %ld/10", (long)score]
                                               : [NSString stringWithFormat:@"Пробки: %ld б.", (long)score];
            [self rebuildOverlayMarkers];
        }];
    }
}

- (void)handleFreshLocation:(CLLocation *)loc {
    if (!loc || loc.horizontalAccuracy < 0) return;
    NSTimeInterval age = -[loc.timestamp timeIntervalSinceNow];
    if (age > 15.0) return;
    if (loc.horizontalAccuracy > 800.0 && self.hasUserCoord) return;

    self.userCoord = loc.coordinate;
    self.hasUserCoord = YES;
    [[SKRouteManager shared] updateUserLocation:loc];

    if (!self.didAutoCenterOnFirstGPS) {
        self.didAutoCenterOnFirstGPS = YES;
        [self moveMapToCoordinate:loc.coordinate setPin:NO];
        [self refreshLayersAround:loc.coordinate];
    }
}

- (void)locationManager:(CLLocationManager *)manager didUpdateLocations:(NSArray *)locations {
    [self handleFreshLocation:[locations lastObject]];
}

- (void)locationManager:(CLLocationManager *)manager didUpdateToLocation:(CLLocation *)newLocation fromLocation:(CLLocation *)oldLocation {
    [self handleFreshLocation:newLocation];
}

- (void)locationManager:(CLLocationManager *)manager didUpdateHeading:(CLHeading *)newHeading {
    if (newHeading.headingAccuracy < 0) return;
    CLLocationDirection heading = (newHeading.trueHeading >= 0) ? newHeading.trueHeading : newHeading.magneticHeading;
    [self.compassView updateHeadingDegrees:heading];
}

- (void)updateLocalizedTitles {
    BOOL en = [SKLocalization shared].isEnglish;
    [self.routeToolbarBtn setTitle:en ? @"Route" : @"Маршрут" forState:UIControlStateNormal];
    [self.placesToolbarBtn setTitle:en ? @"Home / Places" : @"Дом / Места" forState:UIControlStateNormal];
    [self.eventToolbarBtn setTitle:en ? @"+ Event" : @"+ Событие" forState:UIControlStateNormal];
}

- (void)onSettingsChanged {
    [self.snowView setSnowEnabled:[[NSUserDefaults standardUserDefaults] boolForKey:@"SK_SnowTheme"]];
    [self updateLocalizedTitles];
    [self setNeedsLayout];
    [self rebuildOverlayMarkers];
    [self refreshLayersAround:self.currentMapCenterCoord];
}

- (void)onLanguageChanged {
    [self updateLocalizedTitles];
    [self refreshLayersAround:self.currentMapCenterCoord];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_autoTrafficTimer invalidate];
    [_autoTrafficTimer release];
    [_locMgr stopUpdatingLocation];
    [_locMgr stopUpdatingHeading];
    [_locMgr release];
    [_snowView release];
    [_compassView release];
    [_gpsButton release];
    [_trafficBadgeLabel release];
    [_navBanner release];
    [_navTurnBadgeLabel release];
    [_navInstructionLabel release];
    [_toolbarView release];
    [_routeToolbarBtn release];
    [_placesToolbarBtn release];
    [_eventToolbarBtn release];
    [_dynamicPins release];
    [_routeStartName release];
    [_routeEndName release];
    [super dealloc];
}

#pragma mark - Release 1.0 FPS Counter & Theme Hooks

static UILabel *s_fpsLabel = nil;
static CADisplayLink *s_fpsLink = nil;
static CFTimeInterval s_fpsLastTime = 0;
static NSUInteger s_fpsFrameCount = 0;

- (void)sk_setupOrUpdateFPSCounter {
    BOOL enabled = [SKRelease10Manager shared].fpsEnabled;
    if (!enabled) {
        if (s_fpsLink) {
            [s_fpsLink invalidate];
            s_fpsLink = nil;
        }
        if (s_fpsLabel) {
            s_fpsLabel.hidden = YES;
        }
        return;
    }

    if (!s_fpsLabel) {
        s_fpsLabel = [[UILabel alloc] initWithFrame:CGRectMake(10, 74, 68, 20)];
        s_fpsLabel.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.68];
        s_fpsLabel.textColor = [UIColor colorWithRed:0.25 green:0.95 blue:0.45 alpha:1.0];
        s_fpsLabel.font = [UIFont boldSystemFontOfSize:11.0];
        s_fpsLabel.textAlignment = NSTextAlignmentCenter;
        s_fpsLabel.layer.cornerRadius = 5.0;
        s_fpsLabel.layer.masksToBounds = YES;
        s_fpsLabel.userInteractionEnabled = NO;
        s_fpsLabel.text = @"60 FPS";
        [self addSubview:s_fpsLabel];
    }

    s_fpsLabel.hidden = NO;
    [self bringSubviewToFront:s_fpsLabel];

    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    NSInteger pos = [SKRelease10Manager shared].fpsPosition;
    if (pos == 0) {
        s_fpsLabel.frame = CGRectMake(10.0, 74.0, 68.0, 20.0); // Top-Left
    } else if (pos == 1) {
        s_fpsLabel.frame = CGRectMake(w - 78.0, 74.0, 68.0, 20.0); // Top-Right
    } else if (pos == 2) {
        s_fpsLabel.frame = CGRectMake(10.0, h - 144.0, 68.0, 20.0); // Bottom-Left
    } else {
        s_fpsLabel.frame = CGRectMake(w - 78.0, h - 144.0, 68.0, 20.0); // Bottom-Right
    }

    UIColor *customBg = [[SKRelease10Manager shared] themeColorForKey:@"panelBg" fallback:nil];
    if (customBg) self.toolbarView.backgroundColor = customBg;
    UIColor *customText = [[SKRelease10Manager shared] themeColorForKey:@"accent" fallback:nil];
    if (customText) s_fpsLabel.textColor = customText;

    if (!s_fpsLink) {
        s_fpsLastTime = 0;
        s_fpsFrameCount = 0;
        s_fpsLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(sk_onFPSDisplayLink:)];
        [s_fpsLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    }
}

- (void)sk_onFPSDisplayLink:(CADisplayLink *)link {
    if (![SKRelease10Manager shared].fpsEnabled) {
        [self sk_setupOrUpdateFPSCounter];
        return;
    }
    if (s_fpsLastTime == 0) {
        s_fpsLastTime = link.timestamp;
        return;
    }
    s_fpsFrameCount++;
    CFTimeInterval delta = link.timestamp - s_fpsLastTime;
    if (delta >= 0.5) {
        double fps = (double)s_fpsFrameCount / delta;
        if (fps > 60.0) fps = 60.0;
        s_fpsLabel.text = [NSString stringWithFormat:@"%.0f FPS", fps];
        s_fpsFrameCount = 0;
        s_fpsLastTime = link.timestamp;
    }
}

@end
