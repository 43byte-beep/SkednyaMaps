#import "SKRelease10Manager.h"
#import "SKLocalization.h"
#import "SKTileLoader.h"
#import "SKLocalization.h"

NSString * const SKTilesNeedReloadNotification = @"SKTilesNeedReloadNotification";

static NSArray *SKServerNamesList(void) {
    static NSArray *names = nil;
    if (!names) {
        names = [[NSArray alloc] initWithObjects:
        @"OSM Germany (Основной)",
        @"Старый сервер (Beta 3)",
        @"OSM France Standard",
        @"OSM France Mirror B",
        @"OSM France Mirror C",
        @"OSM Humanitarian (HOT A)",
        @"OSM Humanitarian (HOT B)",
        @"OSM Humanitarian (HOT C)",
        @"OSM Classic Mirror A",
        @"OSM Classic Mirror B",
        @"OSM Classic Mirror C",
        @"ArcGIS World Street Map",
        @"ArcGIS World Imagery (Спутник)",
        @"ArcGIS World Topo Map",
        @"ArcGIS Dark Gray Base",
        @"ArcGIS Dark Gray Reference",
        @"ArcGIS Light Gray Base",
        @"ArcGIS Light Gray Reference",
        @"ArcGIS National Geographic",
        @"ArcGIS Ocean Basemap",
        @"ArcGIS Ocean Reference",
        @"ArcGIS Shaded Relief",
        @"ArcGIS Terrain Base",
        @"ArcGIS Physical Map",
        @"ArcGIS DeLorme World",
        @"ArcGIS USA Topo Maps",
        @"ArcGIS World Transportation",
        @"ArcGIS Boundaries & Places",
        @"ArcGIS Hillshade",
        @"ArcGIS Hillshade Dark",
        @"ArcGIS Services Street",
        @"ArcGIS Services Imagery",
        @"ArcGIS Services Topo",
        @"OpenTopoMap Mirror A",
        @"OpenTopoMap Mirror B",
        @"OpenTopoMap Mirror C",
        @"Wikimedia Maps Intl",
        @"Wikimedia Maps NoLabels",
        @"Memomaps ÖPNVKarte",
        @"CyclOSM Mirror A",
        @"CyclOSM Mirror B",
        @"CyclOSM Mirror C",
        @"OSM Bretagne (BZH)",
        @"OSM Occitan (OC)",
        @"OSM Basque (EU)",
        @"OSM Belgium",
        @"OSM Belgium FR",
        @"OSM Belgium NL",
        @"OSM Switzerland",
        @"OSM Sweden",
        @"OSM Sweden Base",
        @"OSM Taiwan",
        @"OSM Korea",
        @"OpenRailwayMap Standard",
        @"OpenRailwayMap MaxSpeed",
        @"OpenRailwayMap Signals",
        @"OpenSeaMap Seamark",
        @"Waymarked Trails Hiking",
        @"Waymarked Trails Cycling",
        @"Waymarked Trails MTB",
        @"Waymarked Trails Slopes",
        @"Stamen Toner HTTP",
        @"Stamen Toner Lite HTTP",
        @"Stamen Terrain HTTP",
        @"Stamen Watercolor HTTP",
        @"USGS National Map Topo",
        @"USGS Imagery Only",
        @"USGS Imagery Topo",
        @"USGS Shaded Relief",
        @"USGS Hydro Cached",
        @"Austria Basemap Standard",
        @"Austria Basemap Grau",
        @"Austria Basemap HighDPI",
        @"Austria Basemap Orthofoto",
        @"Vienna Stadtplan",
        @"SwissTopo Pixelkarte",
        @"SwissTopo Grau",
        @"SwissTopo SwissImage",
        @"Norway Kartverket Topo4",
        @"Norway Kartverket Graatone",
        @"Norway Kartverket Sjokart",
        @"Netherlands PDOK BRT",
        @"Netherlands PDOK Grijs",
        @"Netherlands PDOK Pastel",
        @"Japan GSI Standard",
        @"Japan GSI Pale",
        @"Japan GSI Photo",
        @"Japan GSI Blank",
        @"Japan GSI Relief",
        @"Spain IGN Base",
        @"Czech Mapy.cz Basic",
        @"Czech Mapy.cz Turist",
        @"Czech Mapy.cz Ophoto",
        @"Estonia Maa-amet Kaart",
        @"Estonia Maa-amet Foto",
        @"Canada GeoGratis CBMT",
        @"NASA GIBS Blue Marble",
        @"NASA GIBS MODIS Terra",
        @"NASA GIBS VIIRS Night",
        @"Yandex Map Classic",
        @"Yandex Satellite",
        @"2GIS Map Tiles",
        @"Sputnik Maps RU",
        @"Kosmosnimki IRS",
        @"Visicom Map RU",
        @"OpenPtMap Transit",
        @"Hillshading Eurasia",
        @"Wikimedia HikeBike",
        nil];
    }
    return names;
}

static NSArray *SKServerURLsList(void) {
    static NSArray *urls = nil;
    if (!urls) {
        urls = [[NSArray alloc] initWithObjects:
        @"http://tile.openstreetmap.de/tiles/osmde/{z}/{x}/{y}.png",
        @"http://tile.openstreetmap.org/{z}/{x}/{y}.png",
        @"http://a.tile.openstreetmap.fr/osmfr/{z}/{x}/{y}.png",
        @"http://b.tile.openstreetmap.fr/osmfr/{z}/{x}/{y}.png",
        @"http://c.tile.openstreetmap.fr/osmfr/{z}/{x}/{y}.png",
        @"http://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png",
        @"http://b.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png",
        @"http://c.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png",
        @"http://a.tile.openstreetmap.org/{z}/{x}/{y}.png",
        @"http://b.tile.openstreetmap.org/{z}/{x}/{y}.png",
        @"http://c.tile.openstreetmap.org/{z}/{x}/{y}.png",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/World_Topo_Map/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Base/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Reference/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/NatGeo_World_Map/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/Ocean/World_Ocean_Base/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/Ocean/World_Ocean_Reference/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/World_Shaded_Relief/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/World_Terrain_Base/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/World_Physical_Map/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/Specialty/DeLorme_World_Base_Map/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/USA_Topo_Maps/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Transportation/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/Elevation/World_Hillshade/MapServer/tile/{z}/{y}/{x}",
        @"http://server.arcgisonline.com/ArcGIS/rest/services/Elevation/World_Hillshade_Dark/MapServer/tile/{z}/{y}/{x}",
        @"http://services.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}",
        @"http://services.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}",
        @"http://services.arcgisonline.com/ArcGIS/rest/services/World_Topo_Map/MapServer/tile/{z}/{y}/{x}",
        @"http://a.tile.opentopomap.org/{z}/{x}/{y}.png",
        @"http://b.tile.opentopomap.org/{z}/{x}/{y}.png",
        @"http://c.tile.opentopomap.org/{z}/{x}/{y}.png",
        @"http://maps.wikimedia.org/osm-intl/{z}/{x}/{y}.png",
        @"http://maps.wikimedia.org/osm/{z}/{x}/{y}.png",
        @"http://tileserver.memomaps.de/tilegen/{z}/{x}/{y}.png",
        @"http://a.tile-cyclosm.openstreetmap.fr/cyclosm/{z}/{x}/{y}.png",
        @"http://b.tile-cyclosm.openstreetmap.fr/cyclosm/{z}/{x}/{y}.png",
        @"http://c.tile-cyclosm.openstreetmap.fr/cyclosm/{z}/{x}/{y}.png",
        @"http://tile.openstreetmap.bzh/br/{z}/{x}/{y}.png",
        @"http://tile.openstreetmap.bzh/oc/{z}/{x}/{y}.png",
        @"http://tile.openstreetmap.bzh/eu/{z}/{x}/{y}.png",
        @"http://tile.openstreetmap.be/osmbe/{z}/{x}/{y}.png",
        @"http://tile.openstreetmap.be/osmbe-fr/{z}/{x}/{y}.png",
        @"http://tile.openstreetmap.be/osmbe-nl/{z}/{x}/{y}.png",
        @"http://tile.osm.ch/switzerland/{z}/{x}/{y}.png",
        @"http://a.tile.openstreetmap.se/hydda/full/{z}/{x}/{y}.png",
        @"http://a.tile.openstreetmap.se/hydda/base/{z}/{x}/{y}.png",
        @"http://tile.openstreetmap.tw/tiles/{z}/{x}/{y}.png",
        @"http://tiles.osm.kr/hot/{z}/{x}/{y}.png",
        @"http://a.tiles.openrailwaymap.org/standard/{z}/{x}/{y}.png",
        @"http://a.tiles.openrailwaymap.org/maxspeed/{z}/{x}/{y}.png",
        @"http://a.tiles.openrailwaymap.org/signals/{z}/{x}/{y}.png",
        @"http://tiles.openseamap.org/seamark/{z}/{x}/{y}.png",
        @"http://tile.waymarkedtrails.org/hiking/{z}/{x}/{y}.png",
        @"http://tile.waymarkedtrails.org/cycling/{z}/{x}/{y}.png",
        @"http://tile.waymarkedtrails.org/mtb/{z}/{x}/{y}.png",
        @"http://tile.waymarkedtrails.org/slopes/{z}/{x}/{y}.png",
        @"http://tile.stamen.com/toner/{z}/{x}/{y}.png",
        @"http://tile.stamen.com/toner-lite/{z}/{x}/{y}.png",
        @"http://tile.stamen.com/terrain/{z}/{x}/{y}.jpg",
        @"http://tile.stamen.com/watercolor/{z}/{x}/{y}.jpg",
        @"http://basemap.nationalmap.gov/arcgis/rest/services/USGSTopo/MapServer/tile/{z}/{y}/{x}",
        @"http://basemap.nationalmap.gov/arcgis/rest/services/USGSImageryOnly/MapServer/tile/{z}/{y}/{x}",
        @"http://basemap.nationalmap.gov/arcgis/rest/services/USGSImageryTopo/MapServer/tile/{z}/{y}/{x}",
        @"http://basemap.nationalmap.gov/arcgis/rest/services/USGSShadedReliefOnly/MapServer/tile/{z}/{y}/{x}",
        @"http://basemap.nationalmap.gov/arcgis/rest/services/USGSHydroCached/MapServer/tile/{z}/{y}/{x}",
        @"http://maps1.wien.gv.at/basemap/geolandbasemap/normal/google3857/{z}/{y}/{x}.png",
        @"http://maps1.wien.gv.at/basemap/bmapgrau/normal/google3857/{z}/{y}/{x}.png",
        @"http://maps1.wien.gv.at/basemap/bmaphidpi/normal/google3857/{z}/{y}/{x}.jpeg",
        @"http://maps1.wien.gv.at/basemap/bmaporthofoto30cm/normal/google3857/{z}/{y}/{x}.jpeg",
        @"http://maps1.wien.gv.at/wmts/fmzk/pastell/google3857/{z}/{y}/{x}.jpeg",
        @"http://wmts.geo.admin.ch/1.0.0/ch.swisstopo.pixelkarte-farbe/default/current/3857/{z}/{x}/{y}.jpeg",
        @"http://wmts.geo.admin.ch/1.0.0/ch.swisstopo.pixelkarte-grau/default/current/3857/{z}/{x}/{y}.jpeg",
        @"http://wmts.geo.admin.ch/1.0.0/ch.swisstopo.swissimage/default/current/3857/{z}/{x}/{y}.jpeg",
        @"http://opencache.statkart.no/gatekeeper/gk/gk.open_gmaps?layers=topo4&zoom={z}&x={x}&y={y}",
        @"http://opencache.statkart.no/gatekeeper/gk/gk.open_gmaps?layers=topo4graatone&zoom={z}&x={x}&y={y}",
        @"http://opencache.statkart.no/gatekeeper/gk/gk.open_gmaps?layers=sjokartraster&zoom={z}&x={x}&y={y}",
        @"http://service.pdok.nl/brt/achtergrondkaart/wmts/v2_0/standaard/EPSG:3857/{z}/{x}/{y}.png",
        @"http://service.pdok.nl/brt/achtergrondkaart/wmts/v2_0/grijs/EPSG:3857/{z}/{x}/{y}.png",
        @"http://service.pdok.nl/brt/achtergrondkaart/wmts/v2_0/pastel/EPSG:3857/{z}/{x}/{y}.png",
        @"http://cyberjapandata.gsi.go.jp/xyz/std/{z}/{x}/{y}.png",
        @"http://cyberjapandata.gsi.go.jp/xyz/pale/{z}/{x}/{y}.png",
        @"http://cyberjapandata.gsi.go.jp/xyz/seamlessphoto/{z}/{x}/{y}.jpg",
        @"http://cyberjapandata.gsi.go.jp/xyz/blank/{z}/{x}/{y}.png",
        @"http://cyberjapandata.gsi.go.jp/xyz/relief/{z}/{x}/{y}.png",
        @"http://www.ign.es/wmts/ign-base?layer=IGNBaseTodo&style=default&tilematrixset=GoogleMapsCompatible&Service=WMTS&Request=GetTile&Version=1.0.0&Format=image/jpeg&TileMatrix={z}&TileCol={x}&TileRow={y}",
        @"http://mapserver.mapy.cz/base-m/{z}-{x}-{y}",
        @"http://mapserver.mapy.cz/turist-m/{z}-{x}-{y}",
        @"http://mapserver.mapy.cz/ophoto-m/{z}-{x}-{y}",
        @"http://tiles.maaamet.ee/tm/tms/1.0.0/kaart@GMC/{z}/{x}/{y}.png",
        @"http://tiles.maaamet.ee/tm/tms/1.0.0/foto@GMC/{z}/{x}/{y}.jpg",
        @"http://geoappext.nrcan.gc.ca/arcgis/rest/services/BaseMaps/CBMT3978/MapServer/tile/{z}/{y}/{x}",
        @"http://gibs.earthdata.nasa.gov/wmts/epsg3857/best/BlueMarble_NextGeneration/default/GoogleMapsCompatible_Level8/{z}/{y}/{x}.jpg",
        @"http://gibs.earthdata.nasa.gov/wmts/epsg3857/best/MODIS_Terra_CorrectedReflectance_TrueColor/default/2024-06-01/GoogleMapsCompatible_Level9/{z}/{y}/{x}.jpg",
        @"http://gibs.earthdata.nasa.gov/wmts/epsg3857/best/VIIRS_CityLights_2012/default/GoogleMapsCompatible_Level8/{z}/{y}/{x}.jpg",
        @"http://core-renderer-tiles.maps.yandex.net/tiles?l=map&x={x}&y={y}&z={z}&scale=1&lang=ru_RU",
        @"http://core-sat.maps.yandex.net/tiles?l=sat&x={x}&y={y}&z={z}&lang=ru_RU",
        @"http://tile2.maps.2gis.com/tiles?x={x}&y={y}&z={z}&v=1",
        @"http://tiles.maps.sputnik.ru/{z}/{x}/{y}.png",
        @"http://irs.gis-lab.info/?layers=irs&request=GetTile&z={z}&x={x}&y={y}",
        @"http://tms1.visicom.ua/2.0.0/planet3/base/{z}/{x}/{y}.png",
        @"http://openptmap.org/tiles/{z}/{x}/{y}.png",
        @"http://tiles.wmflabs.org/hillshading/{z}/{x}/{y}.png",
        @"http://tiles.wmflabs.org/hikebike/{z}/{x}/{y}.png",
        nil];
    }
    return urls;
}

@interface SKTileLoader ()
@property (nonatomic, retain) NSCache *memoryCache;
@property (nonatomic, retain) NSMutableSet *inFlightKeys;
@property (nonatomic, retain) NSMutableArray *pendingQueue;
@property (nonatomic, assign) NSInteger activeConnections;
@end

@implementation SKTileLoader
@synthesize darkModeEnabled = _darkModeEnabled;
@synthesize offlineModeEnabled = _offlineModeEnabled;
@synthesize autoDeleteOnExit = _autoDeleteOnExit;
@synthesize serverIndex = _serverIndex;
@synthesize customServerTemplate = _customServerTemplate;
@synthesize downloadTileLimit = _downloadTileLimit;
@synthesize memoryCache = _memoryCache;
@synthesize inFlightKeys = _inFlightKeys;
@synthesize pendingQueue = _pendingQueue;
@synthesize activeConnections = _activeConnections;

+ (NSInteger)totalServerCount {
    return (NSInteger)[SKServerNamesList() count];
}

+ (NSString *)serverNameAtIndex:(NSInteger)index {
    NSArray *names = SKServerNamesList();
    if (index >= 0 && index < (NSInteger)names.count) {
        return [names objectAtIndex:index];
    }
    return [names objectAtIndex:0];
}

+ (NSString *)serverURLTemplateAtIndex:(NSInteger)index {
    NSArray *urls = SKServerURLsList();
    if (index >= 0 && index < (NSInteger)urls.count) {
        return [urls objectAtIndex:index];
    }
    return [urls objectAtIndex:0];
}

+ (instancetype)shared {
    static SKTileLoader *loader = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        loader = [[SKTileLoader alloc] init];
    });
    return loader;
}

+ (instancetype)sharedLoader {
    return [self shared];
}

+ (UIImage *)cachedTileX:(NSInteger)x y:(NSInteger)y z:(NSInteger)z {
    return [[self shared] cachedTileX:x y:y z:z];
}

+ (UIImage *)tileForX:(NSInteger)x y:(NSInteger)y z:(NSInteger)z {
    return [[self shared] cachedTileX:x y:y z:z];
}

+ (void)loadTileX:(NSInteger)x y:(NSInteger)y z:(NSInteger)z completion:(void (^)(UIImage *image))completion {
    [[self shared] sk_loadTileX:x y:y z:z completion:completion];
}

- (instancetype)init {
    if ((self = [super init])) {
        _memoryCache = [[NSCache alloc] init];
        _memoryCache.countLimit = 36;
        _inFlightKeys = [[NSMutableSet alloc] init];
        _pendingQueue = [[NSMutableArray alloc] init];
        _activeConnections = 0;

        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        _darkModeEnabled = [ud boolForKey:@"SK_DarkMode"];
        _offlineModeEnabled = [ud boolForKey:@"SK_OfflineMode"];
        _autoDeleteOnExit = [ud boolForKey:@"SK_AutoDeleteOnExit"];
        _serverIndex = [ud integerForKey:@"SK_ServerIndexV5"];
        _customServerTemplate = [[ud stringForKey:@"SK_CustomServerURL"] copy];
        NSInteger savedLimit = [ud integerForKey:@"SK_DownloadTileLimit"];
        _downloadTileLimit = (savedLimit > 0) ? savedLimit : 85;

        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleAppExitNotification:)
                                                     name:UIApplicationDidEnterBackgroundNotification
                                                   object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleAppExitNotification:)
                                                     name:UIApplicationWillTerminateNotification
                                                   object:nil];
    }
    return self;
}

- (void)handleAppExitNotification:(NSNotification *)note {
    if (self.autoDeleteOnExit) {
        [self wipeAllCachedTiles];
    }
}

- (void)clearMemoryCacheAndNotify {
    [self.memoryCache removeAllObjects];
    [self.inFlightKeys removeAllObjects];
    [self.pendingQueue removeAllObjects];
    [[NSNotificationCenter defaultCenter] postNotificationName:SKTilesNeedReloadNotification object:nil];
}

- (void)setDarkModeEnabled:(BOOL)darkModeEnabled {
    _darkModeEnabled = darkModeEnabled;
    [[NSUserDefaults standardUserDefaults] setBool:darkModeEnabled forKey:@"SK_DarkMode"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self clearMemoryCacheAndNotify];
}

- (void)setOfflineModeEnabled:(BOOL)offlineModeEnabled {
    _offlineModeEnabled = offlineModeEnabled;
    [[NSUserDefaults standardUserDefaults] setBool:offlineModeEnabled forKey:@"SK_OfflineMode"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)setAutoDeleteOnExit:(BOOL)autoDeleteOnExit {
    _autoDeleteOnExit = autoDeleteOnExit;
    [[NSUserDefaults standardUserDefaults] setBool:autoDeleteOnExit forKey:@"SK_AutoDeleteOnExit"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)setServerIndex:(NSInteger)serverIndex {
    _serverIndex = serverIndex;
    [[NSUserDefaults standardUserDefaults] setInteger:serverIndex forKey:@"SK_ServerIndexV5"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self clearMemoryCacheAndNotify];
}

- (void)setCustomServerTemplate:(NSString *)customServerTemplate {
    if (_customServerTemplate != customServerTemplate) {
        [_customServerTemplate release];
        _customServerTemplate = [customServerTemplate copy];
        [[NSUserDefaults standardUserDefaults] setObject:_customServerTemplate forKey:@"SK_CustomServerURL"];
        [[NSUserDefaults standardUserDefaults] synchronize];
    }
}

- (void)setDownloadTileLimit:(NSInteger)downloadTileLimit {
    _downloadTileLimit = downloadTileLimit;
    [[NSUserDefaults standardUserDefaults] setInteger:downloadTileLimit forKey:@"SK_DownloadTileLimit"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (NSString *)currentServerDisplayName {
    BOOL en = [SKLocalization shared].isEnglish;
    if (self.serverIndex == -1) {
        return en ? @"Custom URL" : @"Свой сервер";
    }
    return [SKTileLoader serverNameAtIndex:self.serverIndex];
}

- (NSString *)tilesDirectory {
    NSString *docs = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) objectAtIndex:0];
    NSString *dir = [docs stringByAppendingPathComponent:@"OfflineTiles"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return dir;
}

- (UIImage *)applyDarkFilterToImage:(UIImage *)source {
    if (!source) return nil;
    CGSize size = source.size;
    UIGraphicsBeginImageContextWithOptions(size, YES, source.scale);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    [source drawInRect:CGRectMake(0, 0, size.width, size.height)];
    CGContextSetBlendMode(ctx, kCGBlendModeDifference);
    CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:0.90 alpha:1.0].CGColor);
    CGContextFillRect(ctx, CGRectMake(0, 0, size.width, size.height));
    UIImage *result = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return result ?: source;
}

- (NSURL *)formatTemplate:(NSString *)tmpl x:(NSInteger)x y:(NSInteger)y z:(NSInteger)z {
    if (tmpl.length < 5) return nil;
    NSString *s = [[tmpl stringByReplacingOccurrencesOfString:@"{z}" withString:[NSString stringWithFormat:@"%ld", (long)z]]
                   stringByReplacingOccurrencesOfString:@"{x}" withString:[NSString stringWithFormat:@"%ld", (long)x]];
    s = [s stringByReplacingOccurrencesOfString:@"{y}" withString:[NSString stringWithFormat:@"%ld", (long)y]];
    return [NSURL URLWithString:s];
}

- (NSArray *)candidateURLsForX:(NSInteger)x y:(NSInteger)y z:(NSInteger)z {
    NSMutableArray *list = [NSMutableArray arrayWithCapacity:4];
    NSString *primaryTmpl = (self.serverIndex == -1 && self.customServerTemplate.length > 5)
        ? self.customServerTemplate
        : [SKTileLoader serverURLTemplateAtIndex:self.serverIndex];

    NSURL *u0 = [self formatTemplate:primaryTmpl x:x y:y z:z];
    if (u0) [list addObject:u0];

    NSURL *u1 = [self formatTemplate:@"http://tile.openstreetmap.de/tiles/osmde/{z}/{x}/{y}.png" x:x y:y z:z];
    if (u1 && ![list containsObject:u1]) [list addObject:u1];

    NSURL *u2 = [self formatTemplate:@"http://a.tile.openstreetmap.fr/osmfr/{z}/{x}/{y}.png" x:x y:y z:z];
    if (u2 && ![list containsObject:u2]) [list addObject:u2];

    NSURL *u3 = [self formatTemplate:@"http://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}" x:x y:y z:z];
    if (u3 && ![list containsObject:u3]) [list addObject:u3];

    return list;
}

- (BOOL)isBuiltInDarkServer {
    if (self.serverIndex < 0) return NO;
    NSString *name = [[SKTileLoader serverNameAtIndex:self.serverIndex] lowercaseString];
    return ([name rangeOfString:@"dark"].location != NSNotFound || [name rangeOfString:@"night"].location != NSNotFound);
}

- (NSString *)diskPathForServer:(NSInteger)srvIdx x:(NSInteger)x y:(NSInteger)y z:(NSInteger)z {
    NSString *name = [NSString stringWithFormat:@"v5_s%ld_%ld_%ld_%ld.png", (long)srvIdx, (long)z, (long)x, (long)y];
    return [[self tilesDirectory] stringByAppendingPathComponent:name];
}

- (UIImage *)findAnyOfflineTileX:(NSInteger)x y:(NSInteger)y z:(NSInteger)z {
    NSString *primary = [self diskPathForServer:self.serverIndex x:x y:y z:z];
    UIImage *img = [UIImage imageWithContentsOfFile:primary];
    if (img) return img;

    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *dir = [self tilesDirectory];
    NSString *suffix = [NSString stringWithFormat:@"_%ld_%ld_%ld.png", (long)z, (long)x, (long)y];
    for (NSString *fn in [fm contentsOfDirectoryAtPath:dir error:nil]) {
        if ([fn hasSuffix:suffix]) {
            UIImage *alt = [UIImage imageWithContentsOfFile:[dir stringByAppendingPathComponent:fn]];
            if (alt) return alt;
        }
    }
    return nil;
}

- (UIImage *)cachedTileX:(NSInteger)x y:(NSInteger)y z:(NSInteger)z {
    BOOL shouldInvert = self.darkModeEnabled && ![self isBuiltInDarkServer];
    NSString *memKey = [NSString stringWithFormat:@"v5_s%ld_d%d_%ld_%ld_%ld", (long)self.serverIndex, shouldInvert ? 1 : 0, (long)z, (long)x, (long)y];

    UIImage *cached = [self.memoryCache objectForKey:memKey];
    if (cached) return cached;

    UIImage *diskImg = self.offlineModeEnabled
        ? [self findAnyOfflineTileX:x y:y z:z]
        : [UIImage imageWithContentsOfFile:[self diskPathForServer:self.serverIndex x:x y:y z:z]];

    if (diskImg && diskImg.size.width > 0) {
        UIImage *finalImg = shouldInvert ? [self applyDarkFilterToImage:diskImg] : diskImg;
        [self.memoryCache setObject:finalImg forKey:memKey];
        return finalImg;
    }
    return nil;
}

- (void)sk_loadTileX:(NSInteger)x y:(NSInteger)y z:(NSInteger)z completion:(void (^)(UIImage *))completion {
    UIImage *cached = [self cachedTileX:x y:y z:z];
    if (cached) {
        if (completion) completion(cached);
        return;
    }
    if (self.offlineModeEnabled) {
        if (completion) completion(nil);
        return;
    }

    BOOL shouldInvert = self.darkModeEnabled && ![self isBuiltInDarkServer];
    NSString *memKey = [NSString stringWithFormat:@"v5_s%ld_d%d_%ld_%ld_%ld", (long)self.serverIndex, shouldInvert ? 1 : 0, (long)z, (long)x, (long)y];
    if ([self.inFlightKeys containsObject:memKey]) return;
    [self.inFlightKeys addObject:memKey];

    NSDictionary *task = [NSDictionary dictionaryWithObjectsAndKeys:
        [NSNumber numberWithInteger:x], @"x",
        [NSNumber numberWithInteger:y], @"y",
        [NSNumber numberWithInteger:z], @"z",
        [NSNumber numberWithInteger:self.serverIndex], @"srv",
        memKey, @"key",
        [[completion copy] autorelease], @"cb",
        nil];

    // LIFO: самые свежие видимые тайлы ставятся в начало очереди
    [self.pendingQueue insertObject:task atIndex:0];
    if (self.pendingQueue.count > 48) {
        NSDictionary *dropped = [self.pendingQueue lastObject];
        [self.inFlightKeys removeObject:[dropped objectForKey:@"key"]];
        [self.pendingQueue removeLastObject];
    }
    [self pumpQueue];
}

- (void)pumpQueue {
    while (self.activeConnections < 6 && self.pendingQueue.count > 0) {
        NSDictionary *task = [[[self.pendingQueue objectAtIndex:0] retain] autorelease];
        [self.pendingQueue removeObjectAtIndex:0];

        NSInteger x = [[task objectForKey:@"x"] integerValue];
        NSInteger y = [[task objectForKey:@"y"] integerValue];
        NSInteger z = [[task objectForKey:@"z"] integerValue];
        NSInteger srv = [[task objectForKey:@"srv"] integerValue];
        NSString *memKey = [task objectForKey:@"key"];
        void (^cb)(UIImage *) = [task objectForKey:@"cb"];

        self.activeConnections++;
        NSArray *urls = [self candidateURLsForX:x y:y z:z];
        [self tryCandidateURLs:urls index:0 x:x y:y z:z srv:srv memKey:memKey completion:cb];
    }
}

- (void)tryCandidateURLs:(NSArray *)urls
                   index:(NSInteger)idx
                       x:(NSInteger)x
                       y:(NSInteger)y
                       z:(NSInteger)z
                     srv:(NSInteger)srv
                  memKey:(NSString *)memKey
              completion:(void (^)(UIImage *))completion {
    if (idx >= (NSInteger)urls.count) {
        self.activeConnections = MAX(0, self.activeConnections - 1);
        [self.inFlightKeys removeObject:memKey];
        if (completion) completion(nil);
        [self pumpQueue];
        return;
    }

    NSURL *url = [urls objectAtIndex:idx];
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    [req setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 6_1_3 like Mac OS X) AppleWebKit/536.26" forHTTPHeaderField:@"User-Agent"];
    [req setValue:@"image/png,image/jpeg,image/*,*/*" forHTTPHeaderField:@"Accept"];
    [req setTimeoutInterval:7.0];

    [NSURLConnection sendAsynchronousRequest:req queue:[NSOperationQueue mainQueue] completionHandler:^(NSURLResponse *resp, NSData *data, NSError *err) {
        NSInteger status = 200;
        if ([resp isKindOfClass:[NSHTTPURLResponse class]]) {
            status = [(NSHTTPURLResponse *)resp statusCode];
        }
        UIImage *img = (status == 200 && data && data.length > 180) ? [[SKRelease10Manager shared] processImageForLowRAMAndCompression:[UIImage imageWithData:data]] : nil;
        if (img && img.size.width > 0) {
            self.activeConnections = MAX(0, self.activeConnections - 1);
            [self.inFlightKeys removeObject:memKey];

            NSString *filePath = [self diskPathForServer:srv x:x y:y z:z];
            [data writeToFile:filePath atomically:YES];

            BOOL shouldInvert = self.darkModeEnabled && ![self isBuiltInDarkServer];
            UIImage *finalImg = shouldInvert ? [self applyDarkFilterToImage:img] : img;
            [self.memoryCache setObject:finalImg forKey:memKey];

            if (completion) completion(finalImg);
            [self pumpQueue];
        } else {
            [self tryCandidateURLs:urls index:idx + 1 x:x y:y z:z srv:srv memKey:memKey completion:completion];
        }
    }];
}

- (void)downloadRegionWithCenter:(CLLocationCoordinate2D)center
                        baseZoom:(NSInteger)baseZoom
                        progress:(void (^)(float progress, NSInteger done, NSInteger total))progress
                      completion:(void (^)(NSInteger downloadedCount))completion {
    NSInteger limit = self.downloadTileLimit > 0 ? self.downloadTileLimit : 85;
    NSInteger srv = self.serverIndex;
    BOOL shouldInvert = self.darkModeEnabled && ![self isBuiltInDarkServer];

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSMutableArray *queue = [NSMutableArray array];
        NSInteger startZ = MAX(8, MIN(15, baseZoom - 1));
        for (NSInteger z = startZ; z <= 16 && (NSInteger)queue.count < limit; z++) {
            double n = pow(2.0, z);
            NSInteger cx = (NSInteger)floor((center.longitude + 180.0) / 360.0 * n);
            double latRad = center.latitude * M_PI / 180.0;
            NSInteger cy = (NSInteger)floor((1.0 - log(tan(latRad) + 1.0 / cos(latRad)) / M_PI) / 2.0 * n);
            NSInteger maxR = (limit <= 30) ? 2 : ((limit <= 100) ? 3 : ((limit <= 250) ? 5 : 7));
            for (NSInteger r = 0; r <= maxR && (NSInteger)queue.count < limit; r++) {
                for (NSInteger dx = -r; dx <= r && (NSInteger)queue.count < limit; dx++) {
                    for (NSInteger dy = -r; dy <= r && (NSInteger)queue.count < limit; dy++) {
                        if (MAX(abs((int)dx), abs((int)dy)) != r) continue;
                        [queue addObject:[NSArray arrayWithObjects:
                            [NSNumber numberWithInteger:cx + dx],
                            [NSNumber numberWithInteger:cy + dy],
                            [NSNumber numberWithInteger:z], nil]];
                    }
                }
            }
        }

        NSInteger total = (NSInteger)queue.count;
        __block NSInteger done = 0;
        for (NSArray *tile in queue) {
            NSInteger tx = [[tile objectAtIndex:0] integerValue];
            NSInteger ty = [[tile objectAtIndex:1] integerValue];
            NSInteger tz = [[tile objectAtIndex:2] integerValue];
            NSArray *urls = [self candidateURLsForX:tx y:ty z:tz];
            for (NSURL *u in urls) {
                NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:u];
                [req setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 6_1_3 like Mac OS X)" forHTTPHeaderField:@"User-Agent"];
                [req setTimeoutInterval:7.0];
                NSURLResponse *resp = nil;
                NSData *data = [NSURLConnection sendSynchronousRequest:req returningResponse:&resp error:nil];
                NSInteger st = [resp isKindOfClass:[NSHTTPURLResponse class]] ? [(NSHTTPURLResponse *)resp statusCode] : 200;
                UIImage *img = (st == 200 && data && data.length > 180) ? [[SKRelease10Manager shared] processImageForLowRAMAndCompression:[UIImage imageWithData:data]] : nil;
                if (img && img.size.width > 0) {
                    UIImage *toSave = shouldInvert ? [self applyDarkFilterToImage:img] : img;
                    NSData *pngData = shouldInvert ? UIImagePNGRepresentation(toSave) : data;
                    [pngData writeToFile:[self diskPathForServer:srv x:tx y:ty z:tz] atomically:YES];
                    done++;
                    break;
                }
            }
            if (progress && total > 0) {
                float p = (float)(done) / (float)total;
                dispatch_async(dispatch_get_main_queue(), ^{ progress(p, done, total); });
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(done);
        });
    });
}

- (void)wipeAllCachedTiles {
    [self.memoryCache removeAllObjects];
    [self.inFlightKeys removeAllObjects];
    [self.pendingQueue removeAllObjects];
    [[NSURLCache sharedURLCache] removeAllCachedResponses];
    NSString *dir = [self tilesDirectory];
    [[NSFileManager defaultManager] removeItemAtPath:dir error:nil];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_customServerTemplate release];
    [_memoryCache release];
    [_inFlightKeys release];
    [_pendingQueue release];
    [super dealloc];
}
@end
