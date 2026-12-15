#import "SKSnowOverlayView.h"
#import <QuartzCore/QuartzCore.h>

@interface SKSnowOverlayView ()
@property (nonatomic, retain) CAEmitterLayer *emitter;
@end

@implementation SKSnowOverlayView
@synthesize emitter = _emitter;

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
    }
    return self;
}

- (UIImage *)snowflakeImage {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(12, 12), NO, 0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:1.0 alpha:0.9].CGColor);
    CGContextFillEllipseInRect(ctx, CGRectMake(2, 2, 8, 8));
    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return img;
}

- (void)setSnowEnabled:(BOOL)enabled {
    [[NSUserDefaults standardUserDefaults] setBool:enabled forKey:@"SK_SnowTheme"];
    if (!enabled) {
        [self.emitter removeFromSuperlayer];
        self.emitter = nil;
        return;
    }
    if (self.emitter) return;

    CAEmitterLayer *em = [CAEmitterLayer layer];
    em.emitterPosition = CGPointMake(self.bounds.size.width / 2.0, -10);
    em.emitterSize = CGSizeMake(self.bounds.size.width, 1);
    em.emitterShape = kCAEmitterLayerLine;

    CAEmitterCell *flake = [CAEmitterCell emitterCell];
    flake.contents = (id)[self snowflakeImage].CGImage;
    flake.birthRate = 28.0;
    flake.lifetime = 12.0;
    flake.velocity = 45.0;
    flake.velocityRange = 25.0;
    flake.emissionLongitude = M_PI;
    flake.emissionRange = 0.25;
    flake.scale = 0.5;
    flake.scaleRange = 0.4;
    flake.alphaSpeed = -0.06;

    em.emitterCells = [NSArray arrayWithObject:flake];
    [self.layer addSublayer:em];
    self.emitter = em;
}

- (void)dealloc {
    [_emitter release];
    [super dealloc];
}
@end
