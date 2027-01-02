#import "TSApp.h"
#import <QuartzCore/QuartzCore.h>

static UIColor *TSBlendColor(UIColor *from, UIColor *to, CGFloat amount) {
    CGFloat r1 = 0, g1 = 0, b1 = 0, a1 = 0;
    CGFloat r2 = 0, g2 = 0, b2 = 0, a2 = 0;
    if (![from getRed:&r1 green:&g1 blue:&b1 alpha:&a1]) {
        r1 = g1 = b1 = 0.5; a1 = 1;
    }
    if (![to getRed:&r2 green:&g2 blue:&b2 alpha:&a2]) {
        r2 = g2 = b2 = 0.5; a2 = 1;
    }
    return [UIColor colorWithRed:r1 + (r2 - r1) * amount
                           green:g1 + (g2 - g1) * amount
                            blue:b1 + (b2 - b1) * amount
                           alpha:a1 + (a2 - a1) * amount];
}

#pragma mark - Liquid backdrop

@implementation TSLiquidBackdropView {
    NSArray<CAGradientLayer *> *_blobs;
    BOOL _started;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = TSThemeBg();
    self.clipsToBounds = YES;
    self.userInteractionEnabled = NO;

    NSArray<NSNumber *> *colors = @[
        @0x8E6BFF, @0x5B2BB5, @0xB388FF, @0x6D3FD1
    ];
    NSMutableArray *blobs = [NSMutableArray array];
    for (NSNumber *value in colors) {
        CAGradientLayer *layer = [CAGradientLayer layer];
        layer.type = kCAGradientLayerRadial;
        UIColor *colour = [UIColor ts_colorWithHex:value.unsignedIntValue];
        layer.colors = @[
            (__bridge id)[[colour colorWithAlphaComponent:0.52] CGColor],
            (__bridge id)[[colour colorWithAlphaComponent:0.24] CGColor],
            (__bridge id)[[colour colorWithAlphaComponent:0.0] CGColor]
        ];
        layer.locations = @[@0.0, @0.48, @1.0];
        layer.startPoint = CGPointMake(0.5, 0.5);
        layer.endPoint = CGPointMake(1.0, 1.0);
        layer.opacity = 0.88;
        [self.layer addSublayer:layer];
        [blobs addObject:layer];
    }
    _blobs = blobs;
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize size = self.bounds.size;
    if (size.width <= 0 || size.height <= 0) return;
    CGFloat blobSize = MAX(size.width, size.height) * 0.95;
    NSArray<NSValue *> *centres = @[
        [NSValue valueWithCGPoint:CGPointMake(size.width * 0.10, size.height * 0.16)],
        [NSValue valueWithCGPoint:CGPointMake(size.width * 0.94, size.height * 0.40)],
        [NSValue valueWithCGPoint:CGPointMake(size.width * 0.18, size.height * 0.82)],
        [NSValue valueWithCGPoint:CGPointMake(size.width * 0.90, size.height * 0.92)]
    ];
    for (NSUInteger i = 0; i < _blobs.count; i++) {
        CAGradientLayer *layer = _blobs[i];
        CGPoint base = [centres[i] CGPointValue];
        layer.bounds = CGRectMake(0, 0, blobSize, blobSize);
        layer.position = base;
    }
    if (!_started && self.window) {
        _started = YES;
        [self startAnimationsWithSize:size];
    }
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.window && !_started) {
        _started = YES;
        [self startAnimationsWithSize:self.bounds.size];
    }
}

- (void)startAnimationsWithSize:(CGSize)size {
    if (size.width <= 0 || size.height <= 0) return;
    if (UIAccessibilityIsReduceMotionEnabled()) return;
    CGFloat travel[4] = {70, 84, 66, 78};
    CFTimeInterval durations[4] = {17.0, 21.0, 19.0, 23.0};
    for (NSUInteger i = 0; i < _blobs.count; i++) {
        CAGradientLayer *layer = _blobs[i];
        CGPoint base = layer.position;
        CGFloat dx = travel[i] * ((i % 2 == 0) ? 1 : -1);
        CGFloat dy = travel[i] * ((i < 2) ? 0.72 : -0.68);

        CAKeyframeAnimation *position = [CAKeyframeAnimation animationWithKeyPath:@"position"];
        position.values = @[
            [NSValue valueWithCGPoint:base],
            [NSValue valueWithCGPoint:CGPointMake(base.x + dx, base.y + dy * 0.35)],
            [NSValue valueWithCGPoint:CGPointMake(base.x + dx * 0.55, base.y + dy)],
            [NSValue valueWithCGPoint:CGPointMake(base.x - dx * 0.35, base.y + dy * 0.55)],
            [NSValue valueWithCGPoint:base]
        ];
        position.keyTimes = @[@0.0, @0.28, @0.52, @0.78, @1.0];
        position.duration = durations[i];
        position.repeatCount = HUGE_VALF;
        position.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [layer addAnimation:position forKey:@"liquid-drift"];

        CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"opacity"];
        pulse.fromValue = @0.62;
        pulse.toValue = @0.96;
        pulse.duration = 4.2 + i * 0.7;
        pulse.autoreverses = YES;
        pulse.repeatCount = HUGE_VALF;
        pulse.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [layer addAnimation:pulse forKey:@"liquid-pulse"];

        CABasicAnimation *scale = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
        scale.fromValue = @0.90;
        scale.toValue = @1.14;
        scale.duration = 8.0 + i * 1.3;
        scale.autoreverses = YES;
        scale.repeatCount = HUGE_VALF;
        scale.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [layer addAnimation:scale forKey:@"liquid-scale"];
    }
}
@end

#pragma mark - Glass card

@implementation TSGlassView {
    CAGradientLayer *_fillLayer;
    CAGradientLayer *_highlightLayer;
}

- (instancetype)initWithColor:(UIColor *)color radius:(CGFloat)radius alpha:(CGFloat)alpha border:(BOOL)border {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    self.backgroundColor = UIColor.clearColor;
    self.opaque = NO;
    _baseColor = color;
    _tintAlpha = alpha;
    _glassRadius = radius;
    _showsBorder = border;

    self.layer.cornerRadius = radius;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.masksToBounds = YES;

    _fillLayer = [CAGradientLayer layer];
    _fillLayer.startPoint = CGPointMake(0.0, 0.0);
    _fillLayer.endPoint = CGPointMake(1.0, 1.0);
    [self.layer addSublayer:_fillLayer];

    _highlightLayer = [CAGradientLayer layer];
    _highlightLayer.colors = @[
        (__bridge id)[[UIColor colorWithWhite:1.0 alpha:0.10] CGColor],
        (__bridge id)[[UIColor colorWithWhite:1.0 alpha:0.025] CGColor],
        (__bridge id)[[UIColor colorWithWhite:1.0 alpha:0.0] CGColor]
    ];
    _highlightLayer.locations = @[@0.0, @0.35, @0.7];
    _highlightLayer.startPoint = CGPointMake(0.0, 0.0);
    _highlightLayer.endPoint = CGPointMake(0.6, 1.0);
    [self.layer addSublayer:_highlightLayer];

    if (border) {
        self.layer.borderWidth = 1.0 / UIScreen.mainScreen.scale;
        self.layer.borderColor = [[UIColor colorWithWhite:1.0 alpha:0.16] CGColor];
    }
    [self updateGlassColors];
    return self;
}

- (void)setBaseColor:(UIColor *)baseColor {
    _baseColor = baseColor;
    [self updateGlassColors];
}

- (void)setTintAlpha:(CGFloat)tintAlpha {
    _tintAlpha = tintAlpha;
    [self updateGlassColors];
}

- (void)setGlassRadius:(CGFloat)glassRadius {
    _glassRadius = glassRadius;
    self.layer.cornerRadius = glassRadius;
}

- (void)setShowsBorder:(BOOL)showsBorder {
    _showsBorder = showsBorder;
    self.layer.borderWidth = showsBorder ? 1.0 / UIScreen.mainScreen.scale : 0.0;
    self.layer.borderColor = showsBorder ? [[UIColor colorWithWhite:1.0 alpha:0.16] CGColor] : nil;
}

- (void)updateGlassColors {
    UIColor *base = _baseColor ?: TSThemeSurfaceHigh();
    UIColor *top = TSBlendColor(base, [UIColor whiteColor], 0.12);
    UIColor *bottom = TSBlendColor(base, [UIColor blackColor], 0.16);
    _fillLayer.colors = @[
        (__bridge id)[[top colorWithAlphaComponent:_tintAlpha] CGColor],
        (__bridge id)[[base colorWithAlphaComponent:_tintAlpha] CGColor],
        (__bridge id)[[bottom colorWithAlphaComponent:_tintAlpha] CGColor]
    ];
    _fillLayer.locations = @[@0.0, @0.42, @1.0];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _fillLayer.frame = self.bounds;
    _highlightLayer.frame = self.bounds;
    self.layer.cornerRadius = _glassRadius;
    [CATransaction commit];
}
@end

#pragma mark - Glass button

@interface TSGlassButton ()
@property (nonatomic, strong) UIColor *baseColor;
@property (nonatomic, assign) CGFloat tintAlpha;
@property (nonatomic, assign) CGFloat glassRadius;
@end

@implementation TSGlassButton {
    CAGradientLayer *_fillLayer;
    CAGradientLayer *_highlightLayer;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) [self setupGlass];
    return self;
}

- (void)setupGlass {
    if (_fillLayer) return;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    self.backgroundColor = UIColor.clearColor;
    self.layer.masksToBounds = YES;
    self.layer.cornerCurve = kCACornerCurveContinuous;

    _fillLayer = [CAGradientLayer layer];
    _fillLayer.startPoint = CGPointMake(0.0, 0.0);
    _fillLayer.endPoint = CGPointMake(1.0, 1.0);
    [self.layer insertSublayer:_fillLayer atIndex:0];

    _highlightLayer = [CAGradientLayer layer];
    _highlightLayer.colors = @[
        (__bridge id)[[UIColor colorWithWhite:1.0 alpha:0.22] CGColor],
        (__bridge id)[[UIColor colorWithWhite:1.0 alpha:0.04] CGColor],
        (__bridge id)[[UIColor colorWithWhite:1.0 alpha:0.0] CGColor]
    ];
    _highlightLayer.locations = @[@0.0, @0.38, @0.75];
    _highlightLayer.startPoint = CGPointMake(0.0, 0.0);
    _highlightLayer.endPoint = CGPointMake(0.55, 1.0);
    [self.layer insertSublayer:_highlightLayer above:_fillLayer];

    self.layer.borderWidth = 1.0 / UIScreen.mainScreen.scale;
    self.layer.borderColor = [[UIColor colorWithWhite:1.0 alpha:0.22] CGColor];
    self.adjustsImageWhenHighlighted = NO;
}

- (void)applyGlassColor:(UIColor *)color alpha:(CGFloat)alpha radius:(CGFloat)radius {
    self.baseColor = color;
    self.tintAlpha = alpha;
    self.glassRadius = radius;
    UIColor *top = TSBlendColor(color, [UIColor whiteColor], 0.16);
    UIColor *bottom = TSBlendColor(color, [UIColor blackColor], 0.17);
    _fillLayer.colors = @[
        (__bridge id)[[top colorWithAlphaComponent:alpha] CGColor],
        (__bridge id)[[color colorWithAlphaComponent:alpha] CGColor],
        (__bridge id)[[bottom colorWithAlphaComponent:alpha] CGColor]
    ];
    _fillLayer.locations = @[@0.0, @0.45, @1.0];
    self.layer.cornerRadius = radius;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _fillLayer.frame = self.bounds;
    _highlightLayer.frame = self.bounds;
    self.layer.cornerRadius = self.glassRadius > 0 ? self.glassRadius : CGRectGetHeight(self.bounds) / 2.0;
    [CATransaction commit];
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.12 delay:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{
        self.alpha = highlighted ? 0.76 : 1.0;
        self.transform = highlighted ? CGAffineTransformMakeScale(0.975, 0.975) : CGAffineTransformIdentity;
    } completion:nil];
}

- (void)setEnabled:(BOOL)enabled {
    [super setEnabled:enabled];
    self.alpha = enabled ? 1.0 : 0.65;
}
@end

#pragma mark - Progress bar

@implementation TSProgressBarView {
    CADisplayLink *_link;
    CFTimeInterval _lastTime;
    float _phase;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    self.backgroundColor = UIColor.clearColor;
    self.opaque = NO;
    self.contentMode = UIViewContentModeRedraw;
    _progress = 0;
    _indeterminate = YES;
    return self;
}

- (void)dealloc {
    [_link invalidate];
}

- (void)setProgress:(float)progress indeterminate:(BOOL)indeterminate {
    _progress = MAX(0.0f, MIN(1.0f, progress));
    _indeterminate = indeterminate;
    [self syncAnimation];
    [self setNeedsDisplay];
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self syncAnimation];
}

- (void)syncAnimation {
    if (_indeterminate && self.window) {
        if (!_link) {
            _lastTime = CACurrentMediaTime();
            _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
            [_link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
        }
    } else if (_link) {
        [_link invalidate];
        _link = nil;
    }
}

- (void)tick:(CADisplayLink *)link {
    CFTimeInterval now = CACurrentMediaTime();
    CFTimeInterval dt = now - _lastTime;
    _lastTime = now;
    _phase += (float)(dt / 1.3);
    if (_phase >= 1.0f) _phase -= 1.0f;
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    if (w <= 0 || h <= 0) return;
    CGFloat trackH = 8.0;
    CGFloat top = (h - trackH) / 2.0;
    CGFloat radius = trackH / 2.0;
    CGRect box = CGRectMake(0, top, w, trackH);

    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;
    CGContextSetShouldAntialias(ctx, true);

    UIBezierPath *track = [UIBezierPath bezierPathWithRoundedRect:box cornerRadius:radius];
    [[UIColor ts_colorWithHex:0x2A2140] setFill];
    [track fill];

    CGContextSaveGState(ctx);
    [track addClip];
    if (_indeterminate) {
        CGFloat seg = MAX(48.0, w * 0.32);
        CGFloat x = _phase * (w + seg) - seg;
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGFloat comps[12] = {
            0xB3/255.0, 0x88/255.0, 0xFF/255.0, 0.0,
            0xB3/255.0, 0x88/255.0, 0xFF/255.0, 1.0,
            0xEA/255.0, 0xDD/255.0, 0xFF/255.0, 0.0
        };
        CGFloat locs[3] = {0.0, 0.5, 1.0};
        CGGradientRef gradient = CGGradientCreateWithColorComponents(space, comps, locs, 3);
        CGContextDrawLinearGradient(ctx, gradient,
            CGPointMake(x, 0), CGPointMake(x + seg, 0),
            kCGGradientDrawsBeforeStartLocation | kCGGradientDrawsAfterEndLocation);
        CGGradientRelease(gradient);
        CGColorSpaceRelease(space);
    } else if (_progress > 0.0f) {
        CGFloat end = MAX(1.0, w * _progress);
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGFloat comps[12] = {
            0x8E/255.0, 0x6B/255.0, 0xFF/255.0, 1.0,
            0xB3/255.0, 0x88/255.0, 0xFF/255.0, 1.0,
            0xEA/255.0, 0xDD/255.0, 0xFF/255.0, 1.0
        };
        CGFloat locs[3] = {0.0, 0.55, 1.0};
        CGGradientRef gradient = CGGradientCreateWithColorComponents(space, comps, locs, 3);
        CGContextDrawLinearGradient(ctx, gradient,
            CGPointMake(0, 0), CGPointMake(MAX(end, 1.0), 0),
            kCGGradientDrawsBeforeStartLocation);
        CGGradientRelease(gradient);
        CGColorSpaceRelease(space);

        CGContextSetFillColorWithColor(ctx, [[UIColor colorWithWhite:1.0 alpha:0.40] CGColor]);
        CGFloat bx = w * 0.80;
        CGContextFillRect(ctx, CGRectMake(bx - 0.5, top - 2.0, 1.0, trackH + 4.0));
    }
    CGContextRestoreGState(ctx);

    UIBezierPath *stroke = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(box, 0.5, 0.5) cornerRadius:radius];
    [[UIColor colorWithWhite:1.0 alpha:0.13] setStroke];
    stroke.lineWidth = 1.0;
    [stroke stroke];
}
@end

#pragma mark - Glass switch

@implementation TSGlassSwitch {
    UIView *_track;
    UIView *_knob;
    BOOL _animating;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    self.backgroundColor = UIColor.clearColor;

    _track = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 52, 32)];
    _track.userInteractionEnabled = NO;
    _track.layer.cornerRadius = 16;
    _track.layer.cornerCurve = kCACornerCurveContinuous;
    _track.layer.borderWidth = 1.0 / UIScreen.mainScreen.scale;
    _track.layer.borderColor = [[UIColor colorWithWhite:1.0 alpha:0.16] CGColor];
    [self addSubview:_track];

    _knob = [[UIView alloc] initWithFrame:CGRectMake(4, 3, 26, 26)];
    _knob.userInteractionEnabled = NO;
    _knob.backgroundColor = [UIColor ts_colorWithHex:0xF3EDFB];
    _knob.layer.cornerRadius = 13;
    _knob.layer.shadowColor = [UIColor blackColor].CGColor;
    _knob.layer.shadowOpacity = 0.28;
    _knob.layer.shadowRadius = 2;
    _knob.layer.shadowOffset = CGSizeMake(0, 1);
    [_track addSubview:_knob];

    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    [self addTarget:self action:@selector(toggle) forControlEvents:UIControlEventTouchUpInside];
    [self updateAppearanceAnimated:NO];
    return self;
}

- (void)didMoveToSuperview {
    [super didMoveToSuperview];
    [self invalidateIntrinsicContentSize];
}

- (CGSize)intrinsicContentSize {
    return CGSizeMake(52, 32);
}

- (void)setOn:(BOOL)on {
    [self setOn:on animated:NO];
}

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    if (_on == on) return;
    _on = on;
    [self updateAppearanceAnimated:animated];
}

- (void)updateAppearanceAnimated:(BOOL)animated {
    _track.backgroundColor = _on ? TSThemePrimary() : [UIColor ts_colorWithHex:0x241C35];
    CGRect knobFrame = _on ? CGRectMake(22, 3, 26, 26) : CGRectMake(4, 3, 26, 26);
    self.accessibilityTraits = UIAccessibilityTraitButton | (_on ? UIAccessibilityTraitSelected : 0);
    if (animated) {
        [UIView animateWithDuration:0.18 delay:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{
            self->_knob.frame = knobFrame;
        } completion:nil];
    } else {
        _knob.frame = knobFrame;
    }
}

- (void)toggle {
    [self setOn:!self.on animated:YES];
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}
@end
