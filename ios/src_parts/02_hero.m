
#pragma mark - Branded hero banner (Android HeroWaves port)

static UIBezierPath *FBScallopedPath(CGFloat radius, NSInteger bumps, CGFloat depth) {
    UIBezierPath *path = [UIBezierPath bezierPath];
    const NSInteger steps = 96;
    for (NSInteger i = 0; i <= steps; i++) {
        CGFloat angle = (CGFloat)i / (CGFloat)steps * M_PI * 2.0;
        CGFloat r = radius + depth * sinf((float)(angle * (CGFloat)bumps));
        CGPoint point = CGPointMake(radius + r * cos(angle), radius + r * sin(angle));
        if (i == 0) [path moveToPoint:point];
        else [path addLineToPoint:point];
    }
    [path closePath];
    return path;
}

@interface FBHeroView : UIView
@property (nonatomic, strong) CAGradientLayer *gradient;
@property (nonatomic, strong) CAShapeLayer *cookieA;
@property (nonatomic, strong) CAShapeLayer *cookieB;
@property (nonatomic, strong) UIView *logoBox;
@property (nonatomic, strong) CAGradientLayer *logoGradient;
@property (nonatomic, assign) BOOL pressed;
@end

@implementation FBHeroView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = UIColor.clearColor;
    self.layer.cornerRadius = 28;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.masksToBounds = YES;

    _gradient = [CAGradientLayer layer];
    _gradient.colors = @[(id)FBHex(0x5B21B6).CGColor,
                         (id)FBHex(0x9D4EDD).CGColor,
                         (id)FBHex(0xD946EF).CGColor,
                         (id)FBHex(0xFF6BD6).CGColor];
    _gradient.locations = @[@0.0, @0.38, @0.72, @1.0];
    _gradient.startPoint = CGPointMake(0.0, 0.0);
    _gradient.endPoint = CGPointMake(1.0, 1.0);
    [self.layer addSublayer:_gradient];

    _cookieA = [CAShapeLayer layer];
    _cookieA.path = FBScallopedPath(88, 11, 5.5).CGPath;
    _cookieA.fillColor = [UIColor colorWithWhite:1.0 alpha:0.13].CGColor;
    _cookieA.bounds = CGRectMake(0, 0, 200, 200);
    [self.layer addSublayer:_cookieA];

    _cookieB = [CAShapeLayer layer];
    _cookieB.path = FBScallopedPath(70, 10, 5.0).CGPath;
    _cookieB.fillColor = [UIColor colorWithWhite:0.0 alpha:0.16].CGColor;
    _cookieB.bounds = CGRectMake(0, 0, 180, 180);
    [self.layer addSublayer:_cookieB];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"Femboytt";
    title.font = [UIFont systemFontOfSize:31 weight:UIFontWeightHeavy];
    title.textColor = FBHex(0xFBF7FF);
    title.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:title];

    UIView *chip1 = [self chipWithText:[NSString stringWithFormat:@"v%@", kFBVersion] solid:YES];
    UIView *chip2 = [self chipWithText:@"Release" solid:NO];
    UIStackView *chips = [[UIStackView alloc] initWithArrangedSubviews:@[chip1, chip2]];
    chips.axis = UILayoutConstraintAxisHorizontal;
    chips.spacing = 7;
    chips.alignment = UIStackViewAlignmentCenter;
    chips.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:chips];

    UILabel *platform = [[UILabel alloc] init];
    platform.text = [NSString stringWithFormat:@"TikTok %@  ·  iOS 15+", kFBTikTokVersion];
    platform.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium];
    platform.textColor = [UIColor colorWithWhite:1.0 alpha:0.74];
    platform.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:platform];

    _logoBox = [[UIView alloc] init];
    _logoBox.translatesAutoresizingMaskIntoConstraints = NO;
    _logoBox.layer.cornerRadius = 23;
    _logoBox.layer.cornerCurve = kCACornerCurveContinuous;
    _logoBox.layer.masksToBounds = YES;
    _logoBox.layer.borderWidth = 1.0;
    _logoBox.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.38].CGColor;
    _logoGradient = [CAGradientLayer layer];
    _logoGradient.colors = @[(id)FBHex(0x220A28).CGColor, (id)FBHex(0x3D1850).CGColor];
    _logoGradient.startPoint = CGPointMake(0, 0);
    _logoGradient.endPoint = CGPointMake(1, 1);
    [_logoBox.layer addSublayer:_logoGradient];
    [self addSubview:_logoBox];

    UIImageView *logo = [[UIImageView alloc] initWithImage:FBIconImage()];
    logo.contentMode = UIViewContentModeScaleAspectFit;
    logo.translatesAutoresizingMaskIntoConstraints = NO;
    if (![[NSBundle mainBundle] pathForResource:@"FemboyttIconBig" ofType:@"png"]) {
        logo.tintColor = UIColor.whiteColor;
    }
    [_logoBox addSubview:logo];

    [NSLayoutConstraint activateConstraints:@[
        [title.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:22],
        [title.topAnchor constraintEqualToAnchor:self.topAnchor constant:25],
        [chips.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],
        [chips.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:12],
        [platform.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],
        [platform.topAnchor constraintEqualToAnchor:chips.bottomAnchor constant:10],
        [platform.bottomAnchor constraintLessThanOrEqualToAnchor:self.bottomAnchor constant:-20],
        [_logoBox.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-20],
        [_logoBox.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        [_logoBox.widthAnchor constraintEqualToConstant:86],
        [_logoBox.heightAnchor constraintEqualToConstant:86],
        [logo.centerXAnchor constraintEqualToAnchor:_logoBox.centerXAnchor],
        [logo.centerYAnchor constraintEqualToAnchor:_logoBox.centerYAnchor],
        [logo.widthAnchor constraintEqualToAnchor:_logoBox.widthAnchor constant:-10],
        [logo.heightAnchor constraintEqualToAnchor:_logoBox.heightAnchor constant:-10],
        [self.heightAnchor constraintEqualToConstant:176],
    ]];
    return self;
}

- (UIView *)chipWithText:(NSString *)text solid:(BOOL)solid {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    label.textColor = solid ? FBHex(0x2D1250) : UIColor.whiteColor;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *pill = [[UIView alloc] init];
    pill.backgroundColor = solid ? FBHex(0xF7F1FF) : [UIColor colorWithWhite:0.0 alpha:0.22];
    pill.layer.cornerRadius = 12;
    [pill addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:pill.leadingAnchor constant:10],
        [label.trailingAnchor constraintEqualToAnchor:pill.trailingAnchor constant:-10],
        [label.topAnchor constraintEqualToAnchor:pill.topAnchor constant:4],
        [label.bottomAnchor constraintEqualToAnchor:pill.bottomAnchor constant:-4],
    ]];
    return pill;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _gradient.frame = self.bounds;
    _logoGradient.frame = _logoBox.bounds;
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    _cookieA.position = CGPointMake(-26, h - 16);
    _cookieB.position = CGPointMake(w + 18, 28);
    [CATransaction commit];
}

- (void)startBreathing {
    if (self.pressed) return;
    if (FBPerfOn()) return; // performance mode keeps the hero calm; press morph still works
    if ([_cookieA animationForKey:@"fb.breath"]) return;
    CABasicAnimation *breath = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    breath.fromValue = @(-0.12);
    breath.toValue = @(0.12);
    breath.duration = 6.0;
    breath.autoreverses = YES;
    breath.repeatCount = HUGE_VALF;
    breath.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [_cookieA addAnimation:breath forKey:@"fb.breath"];
    CABasicAnimation *breath2 = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    breath2.fromValue = @(0.16);
    breath2.toValue = @(-0.16);
    breath2.duration = 7.5;
    breath2.autoreverses = YES;
    breath2.repeatCount = HUGE_VALF;
    breath2.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [_cookieB addAnimation:breath2 forKey:@"fb.breath2"];
}

- (void)setPressMorph:(BOOL)pressed {
    if (_pressed == pressed) return;
    _pressed = pressed;
    [CATransaction begin];
    [CATransaction setAnimationDuration:0.28];
    [CATransaction setAnimationTimingFunction:[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut]];
    CGFloat scale = pressed ? 0.985 : 1.0;
    self.transform = CGAffineTransformMakeScale(scale, scale);
    if (pressed) {
        _gradient.locations = @[@0.06, @0.45, @0.78, @1.0];
        _cookieA.transform = CATransform3DConcat(CATransform3DMakeScale(1.12, 1.12, 1.0), CATransform3DMakeRotation(0.18, 0, 0, 1));
        _cookieB.transform = CATransform3DConcat(CATransform3DMakeScale(0.9, 0.9, 1.0), CATransform3DMakeRotation(-0.2, 0, 0, 1));
        _logoBox.transform = CGAffineTransformMakeScale(1.06, 1.06);
    } else {
        _gradient.locations = @[@0.0, @0.38, @0.72, @1.0];
        _cookieA.transform = CATransform3DIdentity;
        _cookieB.transform = CATransform3DIdentity;
        _logoBox.transform = CGAffineTransformIdentity;
    }
    [CATransaction commit];
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self setPressMorph:YES];
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self setPressMorph:NO];
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self setPressMorph:NO];
}
@end
