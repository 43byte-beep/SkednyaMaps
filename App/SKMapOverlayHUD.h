#import <UIKit/UIKit.h>
#import <CoreLocation/CoreLocation.h>

@class SKMapView;

@interface SKMapOverlayHUD : UIView <CLLocationManagerDelegate, UIAlertViewDelegate>
+ (void)attachToMapView:(SKMapView *)mapView;
- (void)syncWithMapZoom:(NSInteger)zoom
                centerX:(double)centerX
                centerY:(double)centerY
                 hasPin:(BOOL)hasPin
                 pinLat:(double)pinLat
                 pinLon:(double)pinLon;
@end
