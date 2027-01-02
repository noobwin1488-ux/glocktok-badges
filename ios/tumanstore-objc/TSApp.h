#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface UIColor (TSHex)
+ (UIColor *)ts_colorWithHex:(uint32_t)hex alpha:(CGFloat)alpha;
+ (UIColor *)ts_colorWithHex:(uint32_t)hex;
@end

@interface TSManifest : NSObject
@property (nonatomic, copy) NSString *version;
@property (nonatomic, assign) NSInteger versionCode;
@property (nonatomic, strong) NSURL *url;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *notes;
@property (nonatomic, copy) NSString *channel;
@property (nonatomic, copy) NSString *tiktokVersion;
@property (nonatomic, copy) NSString *descriptionText;
@property (nonatomic, copy) NSString *sha256;
@property (nonatomic, assign) long long size;
@property (nonatomic, copy) NSArray *changelog; // TSChangelogEntry
@property (nonatomic, copy) NSString *storeVersion;
@property (nonatomic, strong) NSURL *storeURL;
@property (nonatomic, copy) NSString *storeNotes;
+ (TSManifest *)fallbackManifest;
@end

@interface TSChangelogEntry : NSObject
@property (nonatomic, copy) NSString *version;
@property (nonatomic, copy) NSString *channel;
@property (nonatomic, copy) NSString *notes;
@end

@interface TSBadgeItem : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *text;
@property (nonatomic, copy) NSString *colour;
@end

@interface TSStoreModel : NSObject
@property (nonatomic, strong, readonly) TSManifest *manifest;
@property (nonatomic, assign) BOOL manifestLoaded;
@property (nonatomic, strong, nullable) NSDate *lastManifestCheck;
@property (nonatomic, assign) BOOL refreshing;

@property (nonatomic, copy) NSString *nickname;
@property (nonatomic, readonly) BOOL verified;
@property (nonatomic, copy) NSString *pendingCode;
@property (nonatomic, assign) NSTimeInterval pendingUntil;

@property (nonatomic, assign) BOOL compactUI;
@property (nonatomic, readonly) NSURL *downloadsDirectory;
@property (nonatomic, readonly) NSString *downloadFileName;
@property (nonatomic, readonly) NSURL *downloadDestination;
@property (nonatomic, copy) NSString *downloadedVersion;
@property (nonatomic, copy) NSString *downloadedPath;
@property (nonatomic, copy) NSString *lastError;
@property (nonatomic, readonly, nullable) NSURL *downloadedFileURL;
@property (nonatomic, readonly) NSString *downloadedName;
@property (nonatomic, readonly) long long downloadCacheBytes;

+ (instancetype)shared;
- (void)refreshManifest:(void (^)(BOOL ok))completion;
- (void)fetchBadges:(void (^)(NSArray<TSBadgeItem *> *items))completion;
- (void)logout;
- (void)markDownloadedVersion:(NSString *)version url:(NSURL *)url;
- (void)clearDownloads;
@end

@protocol TSStoreDownloaderDelegate <NSObject>
- (void)downloadDidUpdate;
@end

@interface TSStoreDownloader : NSObject
@property (nonatomic, weak, nullable) id<TSStoreDownloaderDelegate> delegate;
@property (nonatomic, assign, readonly) BOOL isDownloading;
@property (nonatomic, assign, readonly) BOOL canResume;
@property (nonatomic, assign, readonly) BOOL verifying;
@property (nonatomic, assign, readonly) double progress; // overall 0..1, as in the Android build
@property (nonatomic, assign, readonly) long long totalBytes;
@property (nonatomic, assign, readonly) long long downloadedBytes;
@property (nonatomic, assign, readonly) double speedBps;
@property (nonatomic, copy) NSString *stage;
@property (nonatomic, copy) NSString *message;
@property (nonatomic, copy) NSString *errorText;
@property (nonatomic, strong, nullable, readonly) NSURL *completedURL;

+ (instancetype)shared;
- (void)reset;
- (void)startWithURL:(NSURL *)url destination:(NSURL *)destination
              sha256:(NSString *)sha256 version:(NSString *)version
                size:(long long)expectedSize;
- (void)cancel;
- (BOOL)canResumeDownloadForURL:(NSURL *)url destination:(NSURL *)destination;
+ (NSString *)sha256File:(NSURL *)url;
@end

static inline UIColor *TSThemeBg(void) { return [UIColor ts_colorWithHex:0x000000]; }
static inline UIColor *TSThemeSurface(void) { return [UIColor ts_colorWithHex:0x0A070F]; }
static inline UIColor *TSThemeSurfaceLow(void) { return [UIColor ts_colorWithHex:0x08060D]; }
static inline UIColor *TSThemeSurfaceHigh(void) { return [UIColor ts_colorWithHex:0x14101D]; }
static inline UIColor *TSThemeSurfaceHighest(void) { return [UIColor ts_colorWithHex:0x1F1830]; }
static inline UIColor *TSThemeOnSurface(void) { return [UIColor ts_colorWithHex:0xF3EDFB]; }
static inline UIColor *TSThemeVariant(void) { return [UIColor ts_colorWithHex:0xCFC3DD]; }
static inline UIColor *TSThemeOutline(void) { return [UIColor ts_colorWithHex:0x9B8FAE]; }
static inline UIColor *TSThemeOutlineVariant(void) { return [UIColor ts_colorWithHex:0x33294A]; }
static inline UIColor *TSThemePrimary(void) { return [UIColor ts_colorWithHex:0xB388FF]; }
static inline UIColor *TSThemeOnPrimary(void) { return [UIColor ts_colorWithHex:0x2B0A55]; }
static inline UIColor *TSThemePrimaryContainer(void) { return [UIColor ts_colorWithHex:0x5B2BB5]; }
static inline UIColor *TSThemeOnPrimaryContainer(void) { return [UIColor ts_colorWithHex:0xEBDDFF]; }
static inline UIColor *TSThemeSecondaryContainer(void) { return [UIColor ts_colorWithHex:0x37264D]; }
static inline UIColor *TSThemeOnSecondaryContainer(void) { return [UIColor ts_colorWithHex:0xE9DDFF]; }
static inline UIColor *TSThemeTertiaryContainer(void) { return [UIColor ts_colorWithHex:0x4E2D7D]; }
static inline UIColor *TSThemeOnTertiaryContainer(void) { return [UIColor ts_colorWithHex:0xF0DBFF]; }
static inline UIColor *TSThemeError(void) { return [UIColor ts_colorWithHex:0xF2B8B5]; }
static inline UIColor *TSThemeGreen(void) { return [UIColor ts_colorWithHex:0x71F29B]; }
static inline UIColor *TSThemeGreenBg(void) { return [UIColor ts_colorWithHex:0x163A25]; }

#pragma mark - Shared UI

UILabel *TSLabel(NSString *text, CGFloat size, UIFontWeight weight, UIColor *color, NSInteger lines, NSTextAlignment align);
UIView *TSSpacer(CGFloat height);
UIView *TSFlexSpacer(void);
UIStackView *TSHStack(NSArray<UIView *> *views, CGFloat spacing, UIStackViewAlignment alignment);
UIStackView *TSVStack(NSArray<UIView *> *views, CGFloat spacing, UIStackViewAlignment alignment);
UIView *TSGlassCard(UIStackView * _Nullable * _Nullable outStack, CGFloat radius, UIColor *color, CGFloat tintAlpha, UIEdgeInsets padding);
UIView *TSRoundView(UIColor *color, CGFloat radius);
void TSRoundCorners(UIView *view, CGFloat radius);
UILabel *TSSection(NSString *title);
UIButton *TSPillButton(NSString *title, BOOL primary, CGFloat height, dispatch_block_t action);
UIButton *TSGlassSymbolButton(NSString *symbol, NSString *fallback, CGFloat size, dispatch_block_t action);
UIButton *TSPlainButton(NSString *title, CGFloat size, UIFontWeight weight, UIColor *color, dispatch_block_t action);
UIView *TSChip(NSString *text, UIColor *bg, UIColor *fg);
UIView *TSChipWithLabel(NSString *text, UIColor *bg, UIColor *fg, UILabel * _Nullable * _Nullable outLabel);
UIImage * _Nullable TSBundleImage(NSString *name);
UIImageView *TSAppIconView(CGFloat size, NSString *name);
NSString *TSFormatBytes(long long bytes);
NSString *TSFormatMB(long long bytes);
NSString *TSAppVersionString(void);
NSString *TSFormatSpeed(double bps);
NSString *TSFormatETA(double seconds);
NSString *TSCleanNickname(NSString *raw);
BOOL TSValidNickname(NSString *name);

#pragma mark - Liquid Glass components

@interface TSLiquidBackdropView : UIView
@end

@interface TSGlassView : UIView
@property (nonatomic, strong) UIColor *baseColor;
@property (nonatomic, assign) CGFloat tintAlpha;
@property (nonatomic, assign) CGFloat glassRadius;
@property (nonatomic, assign) BOOL showsBorder;
- (instancetype)initWithColor:(UIColor *)color radius:(CGFloat)radius alpha:(CGFloat)alpha border:(BOOL)border;
@end

@interface TSProgressBarView : UIView
@property (nonatomic, assign) float progress;
@property (nonatomic, assign) BOOL indeterminate;
- (void)setProgress:(float)progress indeterminate:(BOOL)indeterminate;
@end

@interface TSGlassSwitch : UIControl
@property (nonatomic, assign, getter=isOn) BOOL on;
- (void)setOn:(BOOL)on animated:(BOOL)animated;
@end

@interface TSGlassButton : UIButton
- (void)applyGlassColor:(UIColor *)color alpha:(CGFloat)alpha radius:(CGFloat)radius;
@end

@interface TSTapGestureRecognizer : UITapGestureRecognizer
@property (nonatomic, strong, nullable) NSURL *url;
@end

@interface TSAvatarView : UIView
@property (nonatomic, assign) BOOL showsFrame;
@property (nonatomic, assign) BOOL showsBadge;
- (instancetype)initWithSize:(CGFloat)size showBadge:(BOOL)showBadge;
- (instancetype)initWithSize:(CGFloat)size showBadge:(BOOL)showBadge showsFrame:(BOOL)showsFrame;
@end

@interface TSAccountViewController : UIViewController
@property (nonatomic, copy, nullable) dispatch_block_t onChange;
@end

@interface TSStoreViewController : UIViewController
@end

NS_ASSUME_NONNULL_END
