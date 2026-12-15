#import "SKCompassView.h"
#import <QuartzCore/QuartzCore.h>

@interface SKCompassView ()
@property (nonatomic, retain) CALayer *needleLayer;
@property (nonatomic, assign) CGFloat smoothedHeading;
@property (nonatomic, assign) BOOL hasInitialHeading;
@end

@implementation SKCompassView
@synthesize needleLayer = _needleLayer;
@synthesize smoothedHeading = _smoothedHeading;
@synthesize hasInitialHeading = _hasInitialHeading;

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.90];
        self.layer.cornerRadius = frame.size.width / 2.0;
        self.layer.borderWidth = 1.5;
        self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.4].CGColor;

        CGFloat w = frame.size.width;
        CGFloat h = frame.size.height;
        CGFloat cx = w / 2.0;
        CGFloat cy = h / 2.0;

        // Внутренний слой для вращения: сам SKCompassView не меняет transform, чтобы frame не ломался
        self.needleLayer = [CALayer layer];
        self.needleLayer.frame = CGRectMake(0, 0, w, h);
        self.needleLayer.anchorPoint = CGPointMake(0.5, 0.5);
        self.needleLayer.position = CGPointMake(cx, cy);
        [self.layer addSublayer:self.needleLayer];

        UIBezierPath *nPath = [UIBezierPath bezierPath];
        [nPath moveToPoint:CGPointMake(cx, 5.0)];
        [nPath addLineToPoint:CGPointMake(cx - 4.5, cy)];
        [nPath addLineToPoint:CGPointMake(cx + 4.5, cy)];
        [nPath closePath];

        CAShapeLayer *northNeedle = [CAShapeLayer layer];
        northNeedle.path = nPath.CGPath;
        northNeedle.fillColor = [UIColor colorWithRed:0.95 green:0.20 blue:0.20 alpha:1.0].CGColor;
        [self.needleLayer addSublayer:northNeedle];

        UIBezierPath *sPath = [UIBezierPath bezierPath];
        [sPath moveToPoint:CGPointMake(cx, h - 5.0)];
        [sPath addLineToPoint:CGPointMake(cx - 4.5, cy)];
        [sPath addLineToPoint:CGPointMake(cx + 4.5, cy)];
        [sPath closePath];

        CAShapeLayer *southNeedle = [CAShapeLayer layer];
        southNeedle.path = sPath.CGPath;
        southNeedle.fillColor = [UIColor whiteColor].CGColor;
        [self.needleLayer addSublayer:southNeedle];

        CAShapeLayer *dot = [CAShapeLayer layer];
        dot.path = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(cx - 2.0, cy - 2.0, 4.0, 4.0)].CGPath;
        dot.fillColor = [UIColor darkGrayColor].CGColor;
        [self.needleLayer addSublayer:dot];
    }
    return self;
}

- (void)updateHeadingDegrees:(CGFloat)degrees {
    if (!self.hasInitialHeading) {
        self.smoothedHeading = degrees;
        self.hasInitialHeading = YES;
    } else {
        CGFloat diff = degrees - self.smoothedHeading;
        while (diff > 180.0) diff -= 360.0;
        while (diff < -180.0) diff += 360.0;
        self.smoothedHeading += diff * 0.30;
        if (self.smoothedHeading < 0) self.smoothedHeading += 360.0;
        if (self.smoothedHeading >= 360.0) self.smoothedHeading -= 360.0;
    }

    CGFloat radians = -self.smoothedHeading * M_PI / 180.0;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.needleLayer.transform = CATransform3DMakeRotation(radians, 0.0, 0.0, 1.0);
    [CATransaction commit];
}

- (void)dealloc {
    [_needleLayer release];
    [super dealloc];
}
@end
