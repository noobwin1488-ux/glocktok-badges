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
@property (nonatomic, assign, readonly) double progress;
@property (nonatomic, assign, readonly) long long totalBytes;
@property (nonatomic, assign, readonly) long long downloadedBytes;
@property (nonatomic, assign, readonly) double speedBps;
@property (nonatomic, copy) NSString *stage;
@property (nonatomic, copy) NSString *message;
@property (nonatomic, copy) NSString *errorText;
@property (nonatomic, strong, nullable) NSData *resumeData;
@property (nonatomic, strong, nullable, readonly) NSURL *completedURL;

+ (instancetype)shared;
- (void)reset;
- (void)startWithURL:(NSURL *)url destination:(NSURL *)destination
              sha256:(NSString *)sha256 version:(NSString *)version;
- (void)cancel;
+ (NSString *)sha256File:(NSURL *)url;
@end

static inline UIColor *TSThemeBg(void) { return [UIColor ts_colorWithHex:0x000000]; }
static inline UIColor *TSThemeSurface(void) { return [UIColor ts_colorWithHex:0x0A070F]; }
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
static inline UIColor *TSThemeError(void) { return [UIColor ts_colorWithHex:0xF2B8B5]; }
static inline UIColor *TSThemeGreen(void) { return [UIColor ts_colorWithHex:0x71F29B]; }
static inline UIColor *TSThemeGreenBg(void) { return [UIColor ts_colorWithHex:0x163A25]; }

UILabel *TSLabel(NSString *text, CGFloat size, UIFontWeight weight, UIColor *color, NSInteger lines, NSTextAlignment align);
UIView *TSSpacer(CGFloat height);
UIView *TSFlexSpacer(void);
UIStackView *TSHStack(NSArray<UIView *> *views, CGFloat spacing, UIStackViewAlignment alignment);
UIStackView *TSVStack(NSArray<UIView *> *views, CGFloat spacing, UIStackViewAlignment alignment);
UIView *TSCard(UIStackView * _Nullable * _Nullable outStack, CGFloat radius, UIColor *color, BOOL border, UIEdgeInsets padding);
UILabel *TSSection(NSString *title);
UIButton *TSPillButton(NSString *title, BOOL primary, CGFloat height, dispatch_block_t action);
UIButton *TSSymbolButton(NSString *symbol, NSString *fallback, dispatch_block_t action);
UIView *TSChip(NSString *text, UIColor *bg, UIColor *fg);
UIImage * _Nullable TSBundleImage(NSString *name);
UIImageView *TSAppIconView(CGFloat size, NSString *name);
NSString *TSFormatBytes(long long bytes);
NSString *TSFormatSpeed(double bps);
NSString *TSFormatETA(double seconds);
NSString *TSCleanNickname(NSString *raw);
BOOL TSValidNickname(NSString *name);

@interface TSTapGestureRecognizer : UITapGestureRecognizer
@property (nonatomic, strong, nullable) NSURL *url;
@end

@interface TSAvatarView : UIView
- (instancetype)initWithSize:(CGFloat)size showBadge:(BOOL)showBadge;
@end

@interface TSAccountViewController : UIViewController
@property (nonatomic, copy, nullable) dispatch_block_t onChange;
@end

@interface TSStoreViewController : UIViewController
@end

NS_ASSUME_NONNULL_END
