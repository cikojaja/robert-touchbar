// Robert TouchBar (Robert Live) — native macOS Touch Bar companion for MacBook Pro
// Fully customizable via ~/.robert-touchbar/config.json (accent color, subtitle, verbs, apps, weather, dual clocks).
// 2 swipeable OLED pages + instant Apple Typing Bar toggle:
//   Page 1: All-in-one HUD (Big Smooth Robert + rotating verb + Weather/Dual Clocks/Battery + Timer + Gold Waveform)
//   Page 2: 1-Tap App Launcher with native macOS app icons
//   Tap ⌨ (or swipe past Page 2): Instant macOS native typing / autocorrect bar

#import <Cocoa/Cocoa.h>
#import <IOKit/ps/IOPowerSources.h>
#import <IOKit/ps/IOPSKeys.h>

extern void DFRSystemModalShowsCloseBoxWhenFrontMost(BOOL show);
extern void DFRElementSetControlStripPresenceForIdentifier(NSTouchBarItemIdentifier identifier, BOOL present);

@interface NSTouchBarItem (PrivateDFR)
+ (void)addSystemTrayItem:(NSTouchBarItem *)item;
+ (void)removeSystemTrayItem:(NSTouchBarItem *)item;
@end

@interface NSTouchBar (PrivateDFR)
+ (void)presentSystemModalTouchBar:(NSTouchBar *)touchBar systemTrayItemIdentifier:(NSTouchBarItemIdentifier)identifier;
+ (void)dismissSystemModalTouchBar:(NSTouchBar *)touchBar;
+ (void)minimizeSystemModalTouchBar:(NSTouchBar *)touchBar;
@end

typedef NS_ENUM(NSInteger, RobertMood) {
  RobertMoodIdle = 0,
  RobertMoodWorking = 1,
  RobertMoodDone = 2,
  RobertMoodNeeds = 3,
};

static NSTouchBarItemIdentifier const kTrayItemID = @"com.cikojaja.robert-touchbar.tray";
static NSTouchBarItemIdentifier const kMainItemID = @"com.cikojaja.robert-touchbar.main";

static NSColor *RLColor(CGFloat r, CGFloat g, CGFloat b, CGFloat a) {
  return [NSColor colorWithSRGBRed:r/255.0 green:g/255.0 blue:b/255.0 alpha:a];
}

static void ParseHexRGB(NSString *hex, CGFloat *outR, CGFloat *outG, CGFloat *outB) {
  *outR = 201; *outG = 146; *outB = 62; // Default Pre-Dawn Gold #C9923E
  if (![hex isKindOfClass:[NSString class]]) return;
  NSString *clean = [[hex stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]
                     stringByReplacingOccurrencesOfString:@"#" withString:@""];
  if (clean.length != 6) return;
  unsigned int rgb = 0;
  if ([[NSScanner scannerWithString:clean] scanHexInt:&rgb]) {
    *outR = (CGFloat)((rgb >> 16) & 0xFF);
    *outG = (CGFloat)((rgb >> 8) & 0xFF);
    *outB = (CGFloat)(rgb & 0xFF);
  }
}

// ============================================================================
// Big Smooth Robert Renderer (edge-to-edge 42x30 logical canvas)
// ============================================================================
static void DrawSmoothRobert(NSRect rect, RobertMood mood, double t, BOOL monochrome, CGFloat ar, CGFloat ag, CGFloat ab) {
  CGContextRef ctx = [[NSGraphicsContext currentContext] CGContext];
  if (!ctx) return;
  CGContextSaveGState(ctx);

  CGFloat scale = MIN(rect.size.width / 42.0, rect.size.height / 30.0);
  CGFloat ox = rect.origin.x + (rect.size.width - 42.0 * scale) * 0.5;
  CGFloat oy = rect.origin.y + (rect.size.height - 30.0 * scale) * 0.5;

  CGFloat bobY = (mood == RobertMoodWorking && !monochrome) ? sin(t * 3.8) * 0.85 : 0.0;
  CGContextTranslateCTM(ctx, ox, oy + bobY * scale);
  CGContextScaleCTM(ctx, scale, scale);

  #define FY(y, h) (30.0 - (y) - (h))

  CGFloat pulse = (mood == RobertMoodWorking) ? (0.76 + 0.24 * (0.5 + 0.5 * sin(t * 3.6))) : 1.0;

  NSColor *rimColor;
  if (monochrome) {
    rimColor = [NSColor labelColor];
  } else if (mood == RobertMoodDone) {
    rimColor = RLColor(52, 211, 153, 1.0);
  } else if (mood == RobertMoodNeeds) {
    rimColor = RLColor(251, 191, 36, 1.0);
  } else if (mood == RobertMoodIdle) {
    rimColor = RLColor(ar * 0.72, ag * 0.72, ab * 0.72, 0.85);
  } else {
    rimColor = RLColor(ar, ag, ab, pulse);
  }

  // Signature ear fin on right side
  NSBezierPath *fin = [NSBezierPath bezierPath];
  [fin moveToPoint:NSMakePoint(33.5, 30.0 - 9.0)];
  [fin lineToPoint:NSMakePoint(40.5, 30.0 - 3.5)];
  [fin lineToPoint:NSMakePoint(39.0, 30.0 - 20.5)];
  [fin lineToPoint:NSMakePoint(33.5, 30.0 - 21.5)];
  [fin closePath];
  [[rimColor colorWithAlphaComponent:monochrome ? 0.9 : 0.95] setFill];
  [fin fill];

  // Matte-black rounded TV head shell
  NSBezierPath *shell = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(2.0, FY(1.5, 27.0), 33.5, 27.0) xRadius:8.5 yRadius:8.5];
  if (monochrome) {
    [rimColor setStroke];
    shell.lineWidth = 2.4;
    [shell stroke];
  } else {
    [RLColor(22, 22, 24, 1.0) setFill];
    [shell fill];
    [RLColor(52, 52, 56, 1.0) setStroke];
    shell.lineWidth = 1.1;
    [shell stroke];

    NSBezierPath *screen = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(5.2, FY(4.5, 21.0), 27.1, 21.0) xRadius:5.8 yRadius:5.8];
    [RLColor(4, 4, 4, 1.0) setFill];
    [screen fill];

    CGContextSaveGState(ctx);
    CGContextSetShadowWithColor(ctx, CGSizeZero, mood == RobertMoodWorking ? 3.8 : 2.2, [rimColor colorWithAlphaComponent:0.65].CGColor);
    [rimColor setStroke];
    screen.lineWidth = 2.0;
    [screen stroke];
    CGContextRestoreGState(ctx);
  }

  NSColor *eyeColor = monochrome ? [NSColor labelColor] : (mood == RobertMoodIdle ? RLColor(214, 199, 178, 0.85) : RLColor(255, 247, 230, 1.0));

  if (mood == RobertMoodDone && !monochrome) {
    [eyeColor setStroke];
    for (int i = 0; i < 2; i++) {
      CGFloat bx = (i == 0) ? 10.6 : 21.2;
      NSBezierPath *arc = [NSBezierPath bezierPath];
      [arc moveToPoint:NSMakePoint(bx, 30.0 - 16.5)];
      [arc curveToPoint:NSMakePoint(bx + 6.4, 30.0 - 16.5)
          controlPoint1:NSMakePoint(bx + 1.8, 30.0 - 9.8)
          controlPoint2:NSMakePoint(bx + 4.6, 30.0 - 9.8)];
      arc.lineWidth = 2.8;
      arc.lineCapStyle = NSLineCapStyleRound;
      [arc stroke];
    }
  } else if (mood == RobertMoodIdle && !monochrome) {
    [eyeColor setFill];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(10.8, FY(14.5, 3.0), 6.0, 3.0) xRadius:1.5 yRadius:1.5] fill];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(21.2, FY(14.5, 3.0), 6.0, 3.0) xRadius:1.5 yRadius:1.5] fill];

    double phase = fmod(t * 0.45, 1.0);
    CGFloat zAlpha = sin(phase * M_PI) * 0.95;
    NSDictionary *zAttr = @{
      NSFontAttributeName: [NSFont systemFontOfSize:8.5 weight:NSFontWeightBold],
      NSForegroundColorAttributeName: RLColor(ar, ag, ab, zAlpha)
    };
    [@"z" drawAtPoint:NSMakePoint(32.5 + phase * 3.0, 30.0 - 9.5 + phase * 5.0) withAttributes:zAttr];
  } else if (mood == RobertMoodNeeds && !monochrome) {
    [eyeColor setFill];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(11.0, FY(9.0, 12.0), 5.6, 12.0) xRadius:2.8 yRadius:2.8] fill];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(21.4, FY(9.0, 12.0), 5.6, 12.0) xRadius:2.8 yRadius:2.8] fill];

    CGFloat bs = 0.92 + 0.1 * sin(t * 5.0);
    NSBezierPath *badge = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(35.0 - 5.5 * bs, FY(6.0 + 5.5 * bs - 5.5, 11.0 * bs), 11.0 * bs, 11.0 * bs)];
    [RLColor(245, 158, 11, 1.0) setFill];
    [badge fill];
    NSDictionary *exAttr = @{
      NSFontAttributeName: [NSFont systemFontOfSize:8.5 weight:NSFontWeightHeavy],
      NSForegroundColorAttributeName: RLColor(10, 10, 10, 1.0)
    };
    [@"!" drawAtPoint:NSMakePoint(33.2, 30.0 - 11.0) withAttributes:exAttr];
  } else {
    CGFloat glanceX = monochrome ? 0.0 : sin(t * 2.1) * 1.9;
    double blinkCycle = fmod(t, 3.5);
    CGFloat eyeH = (!monochrome && blinkCycle > 3.33 && blinkCycle < 3.46) ? 1.8 : 11.2;
    CGFloat eyeY = 15.0 - eyeH * 0.5;

    [eyeColor setFill];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(11.4 + glanceX, FY(eyeY, eyeH), 5.4, eyeH) xRadius:MIN(2.7, eyeH * 0.5) yRadius:MIN(2.7, eyeH * 0.5)] fill];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(21.4 + glanceX, FY(eyeY, eyeH), 5.4, eyeH) xRadius:MIN(2.7, eyeH * 0.5) yRadius:MIN(2.7, eyeH * 0.5)] fill];
  }

  #undef FY
  CGContextRestoreGState(ctx);
}

static NSImage *MakeRobertImage(NSSize size, RobertMood mood, BOOL monochrome, CGFloat ar, CGFloat ag, CGFloat ab) {
  NSImage *img = [NSImage imageWithSize:size flipped:NO drawingHandler:^BOOL(NSRect dstRect) {
    DrawSmoothRobert(dstRect, mood, 0.0, monochrome, ar, ag, ab);
    return YES;
  }];
  [img setTemplate:monochrome];
  return img;
}

static NSString *WeatherEmoji(NSInteger code) {
  if (code == 0) return @"☀️";
  if (code <= 3) return @"⛅️";
  if (code == 45 || code == 48) return @"🌫";
  if (code >= 51 && code <= 67) return @"🌧";
  if (code >= 71 && code <= 77) return @"❄️";
  if (code >= 80 && code <= 82) return @"🌦";
  if (code >= 95) return @"⛈";
  return @"☁️";
}

static NSString *WeatherLabel(NSInteger code) {
  if (code == 0) return @"Clear";
  if (code <= 2) return @"Partly cloudy";
  if (code == 3) return @"Cloudy";
  if (code == 45 || code == 48) return @"Fog";
  if (code >= 51 && code <= 57) return @"Drizzle";
  if (code >= 61 && code <= 67) return @"Rain";
  if (code >= 71 && code <= 77) return @"Snow";
  if (code >= 80 && code <= 82) return @"Showers";
  if (code >= 95) return @"Storm";
  return @"Weather";
}

static NSString *BatteryString(void) {
  CFTypeRef info = IOPSCopyPowerSourcesInfo();
  if (!info) return @"";
  CFArrayRef list = IOPSCopyPowerSourcesList(info);
  NSString *out = @"";
  if (list && CFArrayGetCount(list) > 0) {
    NSDictionary *d = (__bridge NSDictionary *)IOPSGetPowerSourceDescription(info, CFArrayGetValueAtIndex(list, 0));
    NSNumber *cap = d[@kIOPSCurrentCapacityKey];
    NSString *state = d[@kIOPSPowerSourceStateKey];
    BOOL charging = [state isEqualToString:@kIOPSACPowerValue];
    if (cap) out = [NSString stringWithFormat:@"%@ %ld%%", charging ? @"⚡" : @"🔋", (long)[cap integerValue]];
  }
  if (list) CFRelease(list);
  CFRelease(info);
  return out;
}

// ============================================================================
// Full-Width Swipeable Touch Bar Canvas
// ============================================================================
@protocol RobertSwipeBarDelegate <NSObject>
- (void)barDidTapRobertOrVerb;
- (void)barDidTapAppAtIndex:(NSInteger)idx;
- (void)barDidRequestSystemTypingBar;
@end

@interface RobertSwipeBarView : NSView
@property (nonatomic, weak) id<RobertSwipeBarDelegate> delegate;
@property (nonatomic) NSInteger page;
@property (nonatomic) RobertMood mood;
@property (nonatomic) double phase;
@property (nonatomic) CGFloat accentR;
@property (nonatomic) CGFloat accentG;
@property (nonatomic) CGFloat accentB;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *verb;
@property (nonatomic, copy) NSString *flashMessage;
@property (nonatomic) NSInteger elapsedSeconds;
@property (nonatomic) NSInteger activeSessions;

@property (nonatomic, copy) NSString *weatherCity;
@property (nonatomic, copy) NSString *weatherPill;
@property (nonatomic, copy) NSString *weatherDetail;
@property (nonatomic, copy) NSString *clock1Label;
@property (nonatomic, copy) NSString *clock1Time;
@property (nonatomic, copy) NSString *clock2Label;
@property (nonatomic, copy) NSString *clock2Time;
@property (nonatomic, copy) NSString *batteryStr;

@property (nonatomic, strong) NSArray<NSDictionary *> *launcherApps;
@property (nonatomic, strong) NSArray<NSImage *> *launcherIcons;

@property (nonatomic) CGFloat swipeStartX;
@property (nonatomic) CGFloat swipeOffset;
@property (nonatomic) BOOL trackingTouch;
@property (nonatomic) BOOL didSwipe;
@property (nonatomic, strong) NSMutableArray<NSDictionary *> *hitTargets;
@end

@implementation RobertSwipeBarView

- (instancetype)initWithFrame:(NSRect)frameRect {
  self = [super initWithFrame:frameRect];
  if (self) {
    self.allowedTouchTypes = NSTouchTypeMaskDirect;
    self.wantsRestingTouches = NO;
    self.hitTargets = [NSMutableArray array];
    self.accentR = 201; self.accentG = 146; self.accentB = 62;
  }
  return self;
}

- (NSSize)intrinsicContentSize {
  return NSMakeSize(596, 30);
}

- (void)drawPill:(NSRect)r title:(NSString *)title bg:(NSColor *)bg border:(NSColor *)border fg:(NSColor *)fg tag:(NSString *)tag payload:(NSString *)payload {
  NSBezierPath *p = [NSBezierPath bezierPathWithRoundedRect:r xRadius:6.5 yRadius:6.5];
  [bg setFill];
  [p fill];
  if (border) {
    [border setStroke];
    p.lineWidth = 1.0;
    [p stroke];
  }
  NSDictionary *attr = @{
    NSFontAttributeName: [NSFont systemFontOfSize:12.0 weight:NSFontWeightMedium],
    NSForegroundColorAttributeName: fg,
  };
  NSSize ts = [title sizeWithAttributes:attr];
  [title drawAtPoint:NSMakePoint(r.origin.x + (r.size.width - ts.width) * 0.5,
                                 r.origin.y + (r.size.height - ts.height) * 0.5 + 0.5)
      withAttributes:attr];
  if (tag) {
    [self.hitTargets addObject:@{@"rect": [NSValue valueWithRect:r], @"tag": tag, @"payload": payload ?: @""}];
  }
}

- (void)drawRect:(NSRect)dirtyRect {
  [self.hitTargets removeAllObjects];
  CGFloat W = self.bounds.size.width;
  CGFloat H = self.bounds.size.height;
  CGFloat ar = self.accentR, ag = self.accentG, ab = self.accentB;

  CGContextRef ctx = [[NSGraphicsContext currentContext] CGContext];
  CGContextSaveGState(ctx);
  CGFloat drag = MAX(-24.0, MIN(24.0, self.swipeOffset * 0.35));
  CGContextTranslateCTM(ctx, drag, 0);

  CGFloat dotsW = 54.0;
  CGFloat contentW = W - dotsW;

  if (self.page == 0) {
    // ===== PAGE 1: ALL-IN-ONE ROBERT HUD (Robert + Verb + Weather/Clocks/Battery + Timer + Waveform) =====
    DrawSmoothRobert(NSMakeRect(2, 0, 44, H), self.mood, self.phase, NO, ar, ag, ab);
    [self.hitTargets addObject:@{@"rect": [NSValue valueWithRect:NSMakeRect(0, 0, 174, H)], @"tag": @"verb", @"payload": @""}];

    NSString *top = self.flashMessage.length ? self.flashMessage : (self.verb ?: @"Standing by");
    NSColor *dotColor = (self.mood == RobertMoodWorking) ? RLColor(ar, ag, ab, 1.0)
                      : (self.mood == RobertMoodDone)    ? RLColor(52, 211, 153, 1.0)
                      : (self.mood == RobertMoodNeeds)   ? RLColor(251, 191, 36, 1.0)
                      : RLColor(92, 92, 100, 1.0);

    NSDictionary *topAttr = @{
      NSFontAttributeName: [NSFont systemFontOfSize:12.5 weight:NSFontWeightSemibold],
      NSForegroundColorAttributeName: self.flashMessage.length ? RLColor(ar, ag, ab, 1.0) : RLColor(255, 247, 230, 1.0),
    };
    // Truncate cleanly if a custom verb is super long so it never touches the center pill
    NSRect verbRect = NSMakeRect(51, 13.5, 114, 16);
    NSSize topSize = [top sizeWithAttributes:topAttr];
    [top drawWithRect:verbRect options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingTruncatesLastVisibleLine attributes:topAttr];

    CGFloat dotX = MIN(51 + topSize.width + 5.5, 168);
    [dotColor setFill];
    [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(dotX, 18.2, 5.6, 5.6)] fill];

    [(self.subtitle.length ? self.subtitle : @"Robert Live") drawAtPoint:NSMakePoint(51, 1.5) withAttributes:@{
      NSFontAttributeName: [NSFont systemFontOfSize:9.5 weight:NSFontWeightMedium],
      NSForegroundColorAttributeName: RLColor(125, 125, 134, 1.0),
    }];

    // ----- CENTER CAPSULE: Weather + Dual Clocks + Battery (between Robert and Live Timer!) -----
    CGFloat waveW = 72.0;
    CGFloat timerW = 54.0;
    CGFloat timerRight = contentW - waveW - 14.0;
    CGFloat timerLeft = timerRight - timerW;
    CGFloat centerX = 178.0;
    CGFloat centerW = MAX(150.0, timerLeft - centerX - 8.0);
    NSRect centerBox = NSMakeRect(centerX, 1.0, centerW, H - 2.0);

    NSBezierPath *cap = [NSBezierPath bezierPathWithRoundedRect:centerBox xRadius:6.5 yRadius:6.5];
    [RLColor(20, 20, 24, 1.0) setFill];
    [cap fill];
    [RLColor(42, 42, 48, 1.0) setStroke];
    cap.lineWidth = 0.9;
    [cap stroke];

    NSMutableParagraphStyle *cps = [[NSMutableParagraphStyle alloc] init];
    cps.alignment = NSTextAlignmentCenter;

    NSString *wPill = self.weatherPill.length ? self.weatherPill : @"🌤 --°";
    NSString *c1 = [NSString stringWithFormat:@"%@ %@", self.clock1Label ?: @"🏠", self.clock1Time ?: @"--:--"];
    NSString *c2 = [NSString stringWithFormat:@"%@ %@", self.clock2Label ?: @"🌍", self.clock2Time ?: @"--:--"];
    NSString *midTop = [NSString stringWithFormat:@"%@  ·  %@  ·  %@", wPill, c1, c2];
    [midTop drawInRect:NSMakeRect(centerX + 3, 13.5, centerW - 6, 15) withAttributes:@{
      NSFontAttributeName: [NSFont monospacedDigitSystemFontOfSize:10.5 weight:NSFontWeightSemibold],
      NSForegroundColorAttributeName: RLColor(242, 238, 228, 1.0),
      NSParagraphStyleAttributeName: cps,
    }];

    NSString *city = self.weatherCity.length ? self.weatherCity : @"Weather";
    NSString *bat  = self.batteryStr.length ? self.batteryStr : @"🔋 --%";
    NSString *midSub = self.weatherDetail.length
      ? [NSString stringWithFormat:@"%@ · %@ · %@", city, self.weatherDetail, bat]
      : [NSString stringWithFormat:@"%@ · %@", city, bat];
    [midSub drawInRect:NSMakeRect(centerX + 3, 1.5, centerW - 6, 12) withAttributes:@{
      NSFontAttributeName: [NSFont systemFontOfSize:9.2 weight:NSFontWeightMedium],
      NSForegroundColorAttributeName: RLColor(138, 142, 150, 1.0),
      NSParagraphStyleAttributeName: cps,
    }];

    // ----- RIGHT SIDE: Live Timer + 11-Bar Gold Waveform -----
    NSString *timeStr, *subStr;
    NSColor *timeColor;
    if (self.mood == RobertMoodWorking) {
      timeStr = [NSString stringWithFormat:@"%02ld:%02ld", (long)(self.elapsedSeconds / 60), (long)(self.elapsedSeconds % 60)];
      timeColor = RLColor(ar, ag, ab, 1.0);
      subStr = [NSString stringWithFormat:@"%ld active", (long)MAX(1, self.activeSessions)];
    } else if (self.mood == RobertMoodDone) {
      timeStr = [NSString stringWithFormat:@"%02ld:%02ld", (long)(self.elapsedSeconds / 60), (long)(self.elapsedSeconds % 60)];
      timeColor = RLColor(52, 211, 153, 1.0);
      subStr = @"ready";
    } else if (self.mood == RobertMoodNeeds) {
      timeStr = @"•••";
      timeColor = RLColor(251, 191, 36, 1.0);
      subStr = @"waiting";
    } else {
      timeStr = @"—";
      timeColor = RLColor(100, 100, 108, 1.0);
      subStr = @"standby";
    }

    NSMutableParagraphStyle *rps = [[NSMutableParagraphStyle alloc] init];
    rps.alignment = NSTextAlignmentRight;

    [timeStr drawInRect:NSMakeRect(timerLeft, 13.5, timerW, 16) withAttributes:@{
      NSFontAttributeName: [NSFont monospacedDigitSystemFontOfSize:12.5 weight:NSFontWeightSemibold],
      NSForegroundColorAttributeName: timeColor,
      NSParagraphStyleAttributeName: rps,
    }];
    [subStr drawInRect:NSMakeRect(timerLeft, 1.5, timerW, 13) withAttributes:@{
      NSFontAttributeName: [NSFont systemFontOfSize:9.5 weight:NSFontWeightRegular],
      NSForegroundColorAttributeName: RLColor(115, 115, 124, 1.0),
      NSParagraphStyleAttributeName: rps,
    }];

    [RLColor(40, 40, 44, 1.0) setFill];
    NSRectFill(NSMakeRect(timerRight + 6, 5, 1, H - 10));

    // Live OLED Waveform (11 bars tinted with accentColor)
    const NSInteger bars = 11;
    CGFloat barW = 2.8;
    CGFloat barGap = 3.2;
    CGFloat totalWaveW = bars * barW + (bars - 1) * barGap;
    CGFloat wx = timerRight + 12.0 + (waveW - totalWaveW) * 0.5;
    double t = self.phase;

    CGContextSaveGState(ctx);
    if (self.mood == RobertMoodWorking) {
      CGContextSetShadowWithColor(ctx, CGSizeZero, 3.0, RLColor(ar, ag, ab, 0.55).CGColor);
    }
    for (NSInteger i = 0; i < bars; i++) {
      double norm = (double)(i - (bars - 1) * 0.5) / ((bars - 1) * 0.5);
      double env = 1.0 - 0.58 * norm * norm;
      CGFloat bh = 3.0;
      NSColor *bc;

      if (self.mood == RobertMoodWorking) {
        double w1 = 0.5 + 0.5 * sin(t * 5.2 + i * 0.72);
        double w2 = 0.5 + 0.5 * sin(t * 8.4 - i * 1.15);
        double energy = 0.22 + 0.78 * (0.6 * w1 + 0.4 * w2);
        bh = MAX(3.5, (CGFloat)(env * energy * 22.0));
        CGFloat hi = MIN(1.0, bh / 20.0);
        bc = RLColor(MIN(255, ar + (255 - ar) * 0.7 * hi),
                     MIN(255, ag + (245 - ag) * 0.65 * hi),
                     MIN(255, ab + (210 - ab) * 0.6 * hi), 0.95);
      } else if (self.mood == RobertMoodDone) {
        double breathe = 0.5 + 0.5 * sin(t * 2.0 + i * 0.45);
        bh = (CGFloat)(3.5 + env * breathe * 5.5);
        bc = RLColor(52, 211, 153, 0.82);
      } else if (self.mood == RobertMoodNeeds) {
        double pulse = pow(0.5 + 0.5 * sin(t * 4.5), 2.0);
        bh = (CGFloat)(3.5 + env * pulse * 14.0);
        bc = RLColor(251, 191, 36, 0.9);
      } else {
        double calm = 0.5 + 0.5 * sin(t * 1.1 + i * 0.55);
        bh = (CGFloat)(2.6 + env * calm * 2.2);
        bc = RLColor(ar * 0.6, ag * 0.6, ab * 0.6, 0.65);
      }

      CGFloat bx = wx + i * (barW + barGap);
      CGFloat by = (H - bh) * 0.5;
      [bc setFill];
      [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(bx, by, barW, bh) xRadius:1.4 yRadius:1.4] fill];
    }
    CGContextRestoreGState(ctx);

  } else {
    // ===== PAGE 2: CUSTOMIZABLE 1-TAP APP LAUNCHER WITH REAL MACOS LOGOS =====
    DrawSmoothRobert(NSMakeRect(2, 1, 38, H - 2), self.mood, self.phase, NO, ar, ag, ab);
    [self.hitTargets addObject:@{@"rect": [NSValue valueWithRect:NSMakeRect(0, 0, 42, H)], @"tag": @"page", @"payload": @"0"}];

    NSUInteger count = MIN((NSUInteger)4, self.launcherApps.count);
    CGFloat x = 48.0;
    CGFloat gap = 7.0;
    CGFloat avail = contentW - x - 6.0;
    CGFloat btnW = count > 0 ? floor((avail - gap * (count - 1)) / count) : avail;

    for (NSUInteger i = 0; i < count; i++) {
      NSDictionary *a = self.launcherApps[i];
      NSString *label = [a[@"label"] isKindOfClass:[NSString class]] ? a[@"label"] : @"App";
      NSRect r = NSMakeRect(x, 1.5, btnW, H - 3);
      NSBezierPath *p = [NSBezierPath bezierPathWithRoundedRect:r xRadius:6.5 yRadius:6.5];
      [RLColor(26, 26, 30, 1.0) setFill];
      [p fill];
      [RLColor(54, 54, 60, 1.0) setStroke];
      p.lineWidth = 1.0;
      [p stroke];

      NSImage *icon = (i < self.launcherIcons.count) ? self.launcherIcons[i] : nil;
      NSDictionary *attr = @{
        NSFontAttributeName: [NSFont systemFontOfSize:12.0 weight:NSFontWeightMedium],
        NSForegroundColorAttributeName: RLColor(242, 242, 245, 1.0),
      };
      NSSize ts = [label sizeWithAttributes:attr];
      CGFloat iconSz = 20.0;
      CGFloat spacing = 6.0;
      CGFloat totalW = (icon ? (iconSz + spacing) : 0) + ts.width;
      CGFloat startX = r.origin.x + (r.size.width - totalW) * 0.5;

      if (icon) {
        [icon drawInRect:NSMakeRect(startX, r.origin.y + (r.size.height - iconSz) * 0.5, iconSz, iconSz)
                fromRect:NSZeroRect
               operation:NSCompositingOperationSourceOver
                fraction:1.0];
        startX += iconSz + spacing;
      }
      [label drawAtPoint:NSMakePoint(startX, r.origin.y + (r.size.height - ts.height) * 0.5 + 0.5) withAttributes:attr];

      [self.hitTargets addObject:@{@"rect": [NSValue valueWithRect:r], @"tag": @"app", @"payload": [NSString stringWithFormat:@"%lu", (unsigned long)i]}];
      x += btnW + gap;
    }
  }

  CGContextRestoreGState(ctx);

  // Page Indicator Dots (● ○) + 1-tap Apple Typing Bar button (⌨) on far right
  CGFloat dotStartX = W - 46.0;
  for (NSInteger i = 0; i < 2; i++) {
    BOOL active = (i == self.page);
    CGFloat r = active ? 3.0 : 2.0;
    CGFloat cx = dotStartX + i * 10.5;
    CGFloat cy = H * 0.5;
    [(active ? RLColor(ar, ag, ab, 1.0) : RLColor(82, 82, 90, 1.0)) setFill];
    [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(cx - r, cy - r, r * 2, r * 2)] fill];
  }
  [self.hitTargets addObject:@{@"rect": [NSValue valueWithRect:NSMakeRect(W - 54, 0, 24, H)], @"tag": @"next_page", @"payload": @""}];

  // 1-tap ⌨ button → minimizes straight to macOS native typing / autocorrect bar
  [self drawPill:NSMakeRect(W - 28, 2.5, 26, H - 5)
           title:@"⌨"
              bg:RLColor(28, 28, 32, 1.0)
          border:RLColor(58, 58, 66, 1.0)
              fg:RLColor(225, 225, 232, 1.0)
             tag:@"typing_bar" payload:@""];
}

// ---------- Direct Finger Swipe & Tap on Touch Bar ----------
- (void)touchesBeganWithEvent:(NSEvent *)event {
  NSTouch *touch = [[event touchesMatchingPhase:NSTouchPhaseBegan inView:self] anyObject];
  if (!touch) return;
  self.swipeStartX = [touch locationInView:self].x;
  self.swipeOffset = 0;
  self.trackingTouch = YES;
  self.didSwipe = NO;
}

- (void)touchesMovedWithEvent:(NSEvent *)event {
  if (!self.trackingTouch) return;
  NSTouch *touch = [[event touchesMatchingPhase:NSTouchPhaseMoved inView:self] anyObject];
  if (!touch) return;
  CGFloat dx = [touch locationInView:self].x - self.swipeStartX;
  self.swipeOffset = dx;
  if (fabs(dx) > 12.0) self.didSwipe = YES;
  [self setNeedsDisplay:YES];
}

- (void)touchesEndedWithEvent:(NSEvent *)event {
  if (!self.trackingTouch) return;
  NSTouch *touch = [[event touchesMatchingPhase:NSTouchPhaseEnded inView:self] anyObject];
  NSPoint pt = touch ? [touch locationInView:self] : NSZeroPoint;
  CGFloat dx = touch ? (pt.x - self.swipeStartX) : self.swipeOffset;

  self.trackingTouch = NO;
  self.swipeOffset = 0;

  if (dx < -22.0) {
    if (self.page == 1) {
      // Swiping left past Page 2 drops straight into Apple's native Typing / Autocorrect Touch Bar!
      self.page = 0;
      [self.delegate barDidRequestSystemTypingBar];
    } else {
      self.page = 1;
      [self setNeedsDisplay:YES];
    }
    return;
  }
  if (dx > 22.0)  { self.page = (self.page + 1) % 2; [self setNeedsDisplay:YES]; return; }

  if (!self.didSwipe && touch) [self handleTapAt:pt];
  [self setNeedsDisplay:YES];
}

- (void)touchesCancelledWithEvent:(NSEvent *)event {
  self.trackingTouch = NO;
  self.swipeOffset = 0;
  [self setNeedsDisplay:YES];
}

- (void)handleTapAt:(NSPoint)pt {
  for (NSDictionary *t in self.hitTargets) {
    NSRect r = [t[@"rect"] rectValue];
    if (NSPointInRect(pt, r)) {
      NSString *tag = t[@"tag"];
      NSString *payload = t[@"payload"];
      if ([tag isEqualToString:@"verb"]) {
        [self.delegate barDidTapRobertOrVerb];
      } else if ([tag isEqualToString:@"app"]) {
        [self.delegate barDidTapAppAtIndex:[payload integerValue]];
      } else if ([tag isEqualToString:@"next_page"]) {
        self.page = (self.page + 1) % 2;
      } else if ([tag isEqualToString:@"page"]) {
        self.page = [payload integerValue];
      } else if ([tag isEqualToString:@"typing_bar"]) {
        self.page = 0;
        [self.delegate barDidRequestSystemTypingBar];
      }
      return;
    }
  }
}

@end

// ============================================================================
// Main Controller
// ============================================================================
@interface RobertLiveApp : NSObject <NSApplicationDelegate, NSTouchBarDelegate, RobertSwipeBarDelegate>
@property (nonatomic, strong) NSStatusItem *statusItem;
@property (nonatomic, strong) NSTouchBar *touchBar;
@property (nonatomic, strong) NSCustomTouchBarItem *trayItem;
@property (nonatomic, strong) RobertSwipeBarView *barView;

// Configurable fields loaded from ~/.robert-touchbar/config.json
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic) CGFloat accentR;
@property (nonatomic) CGFloat accentG;
@property (nonatomic) CGFloat accentB;
@property (nonatomic, strong) NSArray<NSString *> *workingVerbs;
@property (nonatomic, strong) NSArray<NSString *> *doneVerbs;
@property (nonatomic, strong) NSArray<NSString *> *needsVerbs;
@property (nonatomic, strong) NSArray<NSString *> *idleVerbs;
@property (nonatomic, strong) NSArray<NSDictionary *> *launcherApps;
@property (nonatomic, strong) NSArray<NSImage *> *launcherIcons;

@property (nonatomic, copy) NSString *weatherCity;
@property (nonatomic) double weatherLat;
@property (nonatomic) double weatherLon;
@property (nonatomic, copy) NSString *weatherUnit; // "C" or "F"

@property (nonatomic, copy) NSString *clock1Label;
@property (nonatomic, copy) NSString *clock2Label;
@property (nonatomic, strong) NSDateFormatter *fmt1;
@property (nonatomic, strong) NSDateFormatter *fmt2;

@property (nonatomic) BOOL manualOverride;
@property (nonatomic) RobertMood mood;
@property (nonatomic) BOOL barVisible;

@property (nonatomic) NSUInteger verbIndex;
@property (nonatomic) NSInteger elapsedSeconds;
@property (nonatomic) NSInteger activeSessions;

@property (nonatomic) NSTimeInterval lastActiveTime;
@property (nonatomic) NSTimeInterval workStartTime;
@property (nonatomic) double animPhase;
@property (nonatomic) NSTimeInterval lastVerbSwitch;
@property (nonatomic) NSTimeInterval lastClockTick;
@property (nonatomic) NSTimeInterval flashUntil;

@property (nonatomic, strong) NSMenuItem *menuAuto;
@property (nonatomic, strong) NSMenuItem *menuWork;
@property (nonatomic, strong) NSMenuItem *menuDone;
@property (nonatomic, strong) NSMenuItem *menuNeeds;
@property (nonatomic, strong) NSMenuItem *menuIdle;
@property (nonatomic, strong) NSMenuItem *menuToggleBar;
@end

@implementation RobertLiveApp

- (NSString *)configPath {
  return [NSHomeDirectory() stringByAppendingPathComponent:@".robert-touchbar/config.json"];
}

- (void)loadConfig {
  // Sensible generic defaults (overridden by ~/.robert-touchbar/config.json)
  self.subtitle = @"Robert Live";
  ParseHexRGB(@"#C9923E", &_accentR, &_accentG, &_accentB);

  self.workingVerbs = @[
    @"Cooking…", @"Pondering…", @"Forging…", @"Sautéing…",
    @"Wiring…", @"Tinkering…", @"Scheming…", @"Simmering…",
    @"Polishing…", @"Connecting dots…", @"Crafting…", @"Brewing…",
    @"Deep in thought…", @"Tuning…", @"Shaping…", @"Building…"
  ];
  self.doneVerbs  = @[@"All set!", @"Ready for you", @"Done. Go build.", @"Nailed it", @"Fresh & ready"];
  self.needsVerbs = @[@"Your turn", @"Quick check", @"Need your ok", @"Eyes here"];
  self.idleVerbs  = @[@"Standing by", @"Chilling…", @"Quiet mode", @"Ready whenever"];

  self.launcherApps = @[
    @{@"label": @"Safari",   @"path": @"/Applications/Safari.app"},
    @{@"label": @"Chrome",   @"path": @"/Applications/Google Chrome.app"},
    @{@"label": @"Notes",    @"path": @"/System/Applications/Notes.app"},
    @{@"label": @"Terminal", @"path": @"/System/Applications/Utilities/Terminal.app"},
  ];

  self.weatherCity = @"San Francisco";
  self.weatherLat = 37.7749;
  self.weatherLon = -122.4194;
  self.weatherUnit = @"C";

  self.clock1Label = @"🏠";
  NSString *tz1 = [[NSTimeZone localTimeZone] name];
  self.clock2Label = @"🌍";
  NSString *tz2 = @"UTC";

  NSData *data = [NSData dataWithContentsOfFile:[self configPath]];
  NSDictionary *cfg = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;

  if ([cfg isKindOfClass:[NSDictionary class]]) {
    if ([cfg[@"subtitle"] isKindOfClass:[NSString class]]) self.subtitle = cfg[@"subtitle"];
    if ([cfg[@"accentColor"] isKindOfClass:[NSString class]]) ParseHexRGB(cfg[@"accentColor"], &_accentR, &_accentG, &_accentB);
    if ([cfg[@"workingVerbs"] isKindOfClass:[NSArray class]] && [cfg[@"workingVerbs"] count] > 0) self.workingVerbs = cfg[@"workingVerbs"];
    if ([cfg[@"doneVerbs"] isKindOfClass:[NSArray class]] && [cfg[@"doneVerbs"] count] > 0) self.doneVerbs = cfg[@"doneVerbs"];
    if ([cfg[@"needsVerbs"] isKindOfClass:[NSArray class]] && [cfg[@"needsVerbs"] count] > 0) self.needsVerbs = cfg[@"needsVerbs"];
    if ([cfg[@"idleVerbs"] isKindOfClass:[NSArray class]] && [cfg[@"idleVerbs"] count] > 0) self.idleVerbs = cfg[@"idleVerbs"];
    if ([cfg[@"apps"] isKindOfClass:[NSArray class]] && [cfg[@"apps"] count] > 0) self.launcherApps = cfg[@"apps"];

    NSDictionary *w = [cfg[@"weather"] isKindOfClass:[NSDictionary class]] ? cfg[@"weather"] : nil;
    if (w) {
      if ([w[@"city"] isKindOfClass:[NSString class]]) self.weatherCity = w[@"city"];
      if ([w[@"lat"] isKindOfClass:[NSNumber class]]) self.weatherLat = [w[@"lat"] doubleValue];
      if ([w[@"lon"] isKindOfClass:[NSNumber class]]) self.weatherLon = [w[@"lon"] doubleValue];
      if ([w[@"unit"] isKindOfClass:[NSString class]]) self.weatherUnit = [w[@"unit"] uppercaseString];
    }

    NSDictionary *c = [cfg[@"clocks"] isKindOfClass:[NSDictionary class]] ? cfg[@"clocks"] : nil;
    if (c) {
      if ([c[@"localLabel"] isKindOfClass:[NSString class]]) self.clock1Label = c[@"localLabel"];
      if ([c[@"localTz"] isKindOfClass:[NSString class]]) tz1 = c[@"localTz"];
      if ([c[@"secondLabel"] isKindOfClass:[NSString class]]) self.clock2Label = c[@"secondLabel"];
      if ([c[@"secondTz"] isKindOfClass:[NSString class]]) tz2 = c[@"secondTz"];
    }
  }

  // Load real native macOS icons for configured apps
  NSWorkspace *ws = [NSWorkspace sharedWorkspace];
  NSFileManager *fm = [NSFileManager defaultManager];
  NSMutableArray<NSImage *> *icons = [NSMutableArray array];
  for (NSDictionary *a in self.launcherApps) {
    NSString *path = [a[@"path"] isKindOfClass:[NSString class]] ? a[@"path"] : nil;
    NSString *iconPath = [a[@"iconPath"] isKindOfClass:[NSString class]] ? a[@"iconPath"] : nil;
    NSImage *img = nil;
    if (path && [fm fileExistsAtPath:path]) img = [ws iconForFile:path];
    else if (iconPath && [fm fileExistsAtPath:iconPath]) img = [ws iconForFile:iconPath];
    else img = [ws iconForFile:@"/Applications/Safari.app"];
    [icons addObject:img];
  }
  self.launcherIcons = icons;

  self.fmt1 = [[NSDateFormatter alloc] init];
  self.fmt1.timeZone = [NSTimeZone timeZoneWithName:tz1] ?: [NSTimeZone localTimeZone];
  self.fmt1.dateFormat = @"HH:mm";

  self.fmt2 = [[NSDateFormatter alloc] init];
  self.fmt2.timeZone = [NSTimeZone timeZoneWithName:tz2] ?: [NSTimeZone timeZoneWithName:@"UTC"];
  self.fmt2.dateFormat = @"HH:mm";
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
  [self loadConfig];

  NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
  self.mood = RobertMoodIdle;
  self.lastVerbSwitch = now;
  self.verbIndex = arc4random_uniform((uint32_t)self.workingVerbs.count);

  [self setupMenuBar];
  [self setupTouchBar];
  [self presentBar];

  [NSTimer scheduledTimerWithTimeInterval:0.04 target:self selector:@selector(animTick:) userInfo:nil repeats:YES];
  [NSTimer scheduledTimerWithTimeInterval:0.5 target:self selector:@selector(pollActivity:) userInfo:nil repeats:YES];
  [self fetchWeather];
  [NSTimer scheduledTimerWithTimeInterval:900.0 target:self selector:@selector(fetchWeather) userInfo:nil repeats:YES];

  [self pollActivity:nil];
}

// ---------- Live Weather (Open-Meteo, free, zero API keys) ----------
- (void)fetchWeather {
  NSString *unitParam = [self.weatherUnit isEqualToString:@"F"] ? @"&temperature_unit=fahrenheit" : @"";
  NSString *urlStr = [NSString stringWithFormat:
    @"https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&current=temperature_2m,weather_code%@&timezone=auto",
    self.weatherLat, self.weatherLon, unitParam];
  NSURL *url = [NSURL URLWithString:urlStr];
  NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
    if (err || !data) return;
    NSDictionary *j = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    NSDictionary *cur = [j[@"current"] isKindOfClass:[NSDictionary class]] ? j[@"current"] : nil;
    NSNumber *temp = cur[@"temperature_2m"];
    NSNumber *code = cur[@"weather_code"];
    if (!temp) return;
    NSInteger tRound = llround([temp doubleValue]);
    NSInteger c = code ? [code integerValue] : 3;
    NSString *deg = [self.weatherUnit isEqualToString:@"F"] ? @"°F" : @"°C";
    NSString *pill = [NSString stringWithFormat:@"%@ %ld%@", WeatherEmoji(c), (long)tRound, deg];
    NSString *detail = WeatherLabel(c);
    dispatch_async(dispatch_get_main_queue(), ^{
      self.barView.weatherPill = pill;
      self.barView.weatherDetail = detail;
      [self.barView setNeedsDisplay:YES];
    });
  }];
  [task resume];
}

// ---------- Menu Bar ----------
- (void)setupMenuBar {
  self.statusItem = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];
  self.statusItem.button.image = MakeRobertImage(NSMakeSize(20, 16), RobertMoodWorking, YES, self.accentR, self.accentG, self.accentB);
  self.statusItem.button.toolTip = self.subtitle;

  NSMenu *menu = [[NSMenu alloc] init];
  NSMenuItem *hdr = [[NSMenuItem alloc] initWithTitle:self.subtitle action:nil keyEquivalent:@""];
  hdr.enabled = NO;
  [menu addItem:hdr];

  self.menuToggleBar = [[NSMenuItem alloc] initWithTitle:@"Hide from Touch Bar" action:@selector(toggleBar) keyEquivalent:@""];
  self.menuToggleBar.target = self;
  [menu addItem:self.menuToggleBar];
  [menu addItem:[NSMenuItem separatorItem]];

  self.menuAuto  = [self makeModeItem:@"Auto (Live)" tag:-1];
  self.menuWork  = [self makeModeItem:@"Preview: 🔥 Working" tag:RobertMoodWorking];
  self.menuDone  = [self makeModeItem:@"Preview: ✅ Done" tag:RobertMoodDone];
  self.menuNeeds = [self makeModeItem:@"Preview: ⚠️ Needs you" tag:RobertMoodNeeds];
  self.menuIdle  = [self makeModeItem:@"Preview: 💤 Idle" tag:RobertMoodIdle];
  [menu addItem:self.menuAuto];
  [menu addItem:self.menuWork];
  [menu addItem:self.menuDone];
  [menu addItem:self.menuNeeds];
  [menu addItem:self.menuIdle];
  [menu addItem:[NSMenuItem separatorItem]];

  NSMenuItem *editCfg = [[NSMenuItem alloc] initWithTitle:@"Edit Config (config.json)…" action:@selector(openConfig) keyEquivalent:@""];
  editCfg.target = self;
  [menu addItem:editCfg];

  NSMenuItem *reloadCfg = [[NSMenuItem alloc] initWithTitle:@"Reload Config" action:@selector(reloadConfig) keyEquivalent:@"r"];
  reloadCfg.target = self;
  [menu addItem:reloadCfg];

  NSMenuItem *shuf = [[NSMenuItem alloc] initWithTitle:@"Next Verb" action:@selector(nextVerb) keyEquivalent:@""];
  shuf.target = self;
  [menu addItem:shuf];
  [menu addItem:[NSMenuItem separatorItem]];

  NSMenuItem *quit = [[NSMenuItem alloc] initWithTitle:@"Quit" action:@selector(quitApp) keyEquivalent:@"q"];
  quit.target = self;
  [menu addItem:quit];

  self.statusItem.menu = menu;
  [self syncMenuChecks];
}

- (NSMenuItem *)makeModeItem:(NSString *)title tag:(NSInteger)tag {
  NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title action:@selector(selectMode:) keyEquivalent:@""];
  item.target = self;
  item.tag = tag;
  return item;
}

- (void)openConfig {
  NSString *path = [self configPath];
  NSFileManager *fm = [NSFileManager defaultManager];
  if (![fm fileExistsAtPath:path]) {
    [fm createDirectoryAtPath:[path stringByDeletingLastPathComponent] withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *starter = @"{\n  \"subtitle\": \"Robert Live\",\n  \"accentColor\": \"#C9923E\"\n}\n";
    [starter writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
  }
  [[NSWorkspace sharedWorkspace] openURL:[NSURL fileURLWithPath:path]];
}

- (void)reloadConfig {
  [self loadConfig];
  [self fetchWeather];
  [self refreshBar];
  self.barView.flashMessage = @"Config reloaded ✓";
  self.flashUntil = [[NSDate date] timeIntervalSince1970] + 1.8;
  [self.barView setNeedsDisplay:YES];
}

- (void)syncMenuChecks {
  self.menuAuto.state  = !self.manualOverride ? NSControlStateValueOn : NSControlStateValueOff;
  self.menuWork.state  = (self.manualOverride && self.mood == RobertMoodWorking) ? NSControlStateValueOn : NSControlStateValueOff;
  self.menuDone.state  = (self.manualOverride && self.mood == RobertMoodDone)    ? NSControlStateValueOn : NSControlStateValueOff;
  self.menuNeeds.state = (self.manualOverride && self.mood == RobertMoodNeeds)   ? NSControlStateValueOn : NSControlStateValueOff;
  self.menuIdle.state  = (self.manualOverride && self.mood == RobertMoodIdle)    ? NSControlStateValueOn : NSControlStateValueOff;
  self.menuToggleBar.title = self.barVisible ? @"Hide from Touch Bar" : @"Show on Touch Bar";
}

- (void)selectMode:(NSMenuItem *)sender {
  if (sender.tag < 0) {
    self.manualOverride = NO;
    [self pollActivity:nil];
  } else {
    self.manualOverride = YES;
    self.mood = (RobertMood)sender.tag;
    if (self.mood == RobertMoodWorking) {
      self.workStartTime = [[NSDate date] timeIntervalSince1970];
      self.activeSessions = 1;
    }
    [self pickVerbForCurrentMood];
    [self refreshBar];
  }
  [self syncMenuChecks];
}

// ---------- Touch Bar Setup ----------
- (void)setupTouchBar {
  DFRSystemModalShowsCloseBoxWhenFrontMost(YES);

  self.trayItem = [[NSCustomTouchBarItem alloc] initWithIdentifier:kTrayItemID];
  NSButton *trayBtn = [NSButton buttonWithImage:MakeRobertImage(NSMakeSize(28, 22), RobertMoodWorking, NO, self.accentR, self.accentG, self.accentB)
                                         target:self
                                         action:@selector(presentBar)];
  trayBtn.bordered = NO;
  self.trayItem.view = trayBtn;

  if ([NSTouchBarItem respondsToSelector:@selector(addSystemTrayItem:)]) {
    [NSTouchBarItem addSystemTrayItem:self.trayItem];
  }
  DFRElementSetControlStripPresenceForIdentifier(kTrayItemID, YES);

  self.touchBar = [[NSTouchBar alloc] init];
  self.touchBar.delegate = self;
  self.touchBar.defaultItemIdentifiers = @[kMainItemID];
}

- (void)presentBar {
  if ([NSTouchBar respondsToSelector:@selector(presentSystemModalTouchBar:systemTrayItemIdentifier:)]) {
    [NSTouchBar presentSystemModalTouchBar:self.touchBar systemTrayItemIdentifier:kTrayItemID];
    self.barVisible = YES;
    [self syncMenuChecks];
  }
}

- (void)minimizeBar {
  if ([NSTouchBar respondsToSelector:@selector(minimizeSystemModalTouchBar:)]) {
    [NSTouchBar minimizeSystemModalTouchBar:self.touchBar];
  } else if ([NSTouchBar respondsToSelector:@selector(dismissSystemModalTouchBar:)]) {
    [NSTouchBar dismissSystemModalTouchBar:self.touchBar];
  }
  // Keep Smooth Robert pinned in the Control Strip so 1 tap pops Robert Live right back!
  if ([NSTouchBarItem respondsToSelector:@selector(addSystemTrayItem:)]) {
    [NSTouchBarItem addSystemTrayItem:self.trayItem];
  }
  DFRElementSetControlStripPresenceForIdentifier(kTrayItemID, YES);
  self.barVisible = NO;
  [self syncMenuChecks];
}

- (void)dismissBar {
  if ([NSTouchBar respondsToSelector:@selector(dismissSystemModalTouchBar:)]) {
    [NSTouchBar dismissSystemModalTouchBar:self.touchBar];
    self.barVisible = NO;
    [self syncMenuChecks];
  }
}

- (void)toggleBar {
  if (self.barVisible) [self minimizeBar];
  else [self presentBar];
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)touchBar makeItemForIdentifier:(NSTouchBarItemIdentifier)identifier {
  if ([identifier isEqualToString:kMainItemID]) {
    NSCustomTouchBarItem *item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
    self.barView = [[RobertSwipeBarView alloc] initWithFrame:NSMakeRect(0, 0, 596, 30)];
    self.barView.delegate = self;
    [self refreshBar];
    item.view = self.barView;
    return item;
  }
  return nil;
}

// ---------- App Launcher Actions ----------
- (void)barDidTapRobertOrVerb {
  [self nextVerb];
}

- (void)barDidRequestSystemTypingBar {
  [self minimizeBar];
}

- (void)barDidTapAppAtIndex:(NSInteger)idx {
  if (idx < 0 || idx >= (NSInteger)self.launcherApps.count) return;
  NSDictionary *a = self.launcherApps[idx];
  NSWorkspace *ws = [NSWorkspace sharedWorkspace];
  NSFileManager *fm = [NSFileManager defaultManager];

  NSString *path = [a[@"path"] isKindOfClass:[NSString class]] ? a[@"path"] : nil;
  NSString *urlStr = [a[@"url"] isKindOfClass:[NSString class]] ? a[@"url"] : nil;

  if (path && [fm fileExistsAtPath:path]) {
    [ws openApplicationAtURL:[NSURL fileURLWithPath:path] configuration:[NSWorkspaceOpenConfiguration configuration] completionHandler:nil];
  } else if (urlStr.length) {
    [ws openURL:[NSURL URLWithString:urlStr]];
  }
}

// ---------- Verbs & Animation ----------
- (NSArray<NSString *> *)verbListFor:(RobertMood)m {
  switch (m) {
    case RobertMoodWorking: return self.workingVerbs;
    case RobertMoodDone:    return self.doneVerbs;
    case RobertMoodNeeds:   return self.needsVerbs;
    default:                return self.idleVerbs;
  }
}

- (NSString *)currentVerb {
  NSArray<NSString *> *list = [self verbListFor:self.mood];
  return list[self.verbIndex % list.count];
}

- (void)pickVerbForCurrentMood {
  NSArray<NSString *> *list = [self verbListFor:self.mood];
  NSUInteger next = arc4random_uniform((uint32_t)list.count);
  if (list.count > 1 && next == (self.verbIndex % list.count)) next = (next + 1) % list.count;
  self.verbIndex = next;
  self.lastVerbSwitch = [[NSDate date] timeIntervalSince1970];
}

- (void)nextVerb {
  [self pickVerbForCurrentMood];
  [self refreshBar];
}

- (void)refreshBar {
  NSDate *nowDate = [NSDate date];
  self.barView.accentR = self.accentR;
  self.barView.accentG = self.accentG;
  self.barView.accentB = self.accentB;
  self.barView.subtitle = self.subtitle;
  self.barView.mood = self.mood;
  self.barView.verb = [self currentVerb];
  self.barView.elapsedSeconds = self.elapsedSeconds;
  self.barView.activeSessions = self.activeSessions;
  self.barView.weatherCity = self.weatherCity;
  self.barView.clock1Label = self.clock1Label;
  self.barView.clock1Time = [self.fmt1 stringFromDate:nowDate];
  self.barView.clock2Label = self.clock2Label;
  self.barView.clock2Time = [self.fmt2 stringFromDate:nowDate];
  self.barView.batteryStr = BatteryString();
  self.barView.launcherApps = self.launcherApps;
  self.barView.launcherIcons = self.launcherIcons;
  [self.barView setNeedsDisplay:YES];
}

- (void)animTick:(NSTimer *)timer {
  NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
  self.animPhase += 0.04;
  self.barView.phase = self.animPhase;

  if (self.barView.flashMessage.length && now >= self.flashUntil) {
    self.barView.flashMessage = nil;
  }

  if (now - self.lastClockTick >= 1.0) {
    self.lastClockTick = now;
    NSDate *d = [NSDate date];
    self.barView.clock1Time = [self.fmt1 stringFromDate:d];
    self.barView.clock2Time = [self.fmt2 stringFromDate:d];
    self.barView.batteryStr = BatteryString();
    if (self.mood == RobertMoodWorking) {
      self.elapsedSeconds = MAX(0, (NSInteger)(now - self.workStartTime));
      self.barView.elapsedSeconds = self.elapsedSeconds;
    }
  }

  if (self.mood == RobertMoodWorking && now - self.lastVerbSwitch >= 4.5) {
    [self pickVerbForCurrentMood];
    self.barView.verb = [self currentVerb];
  }

  [self.barView setNeedsDisplay:YES];
}

// ---------- Real-Time Activity Watcher (0.5s polling) ----------
- (NSInteger)countHotFilesInDir:(NSString *)dir suffix:(NSString *)suffix within:(NSTimeInterval)window now:(NSTimeInterval)now {
  NSFileManager *fm = [NSFileManager defaultManager];
  NSArray<NSString *> *items = [fm contentsOfDirectoryAtPath:dir error:nil];
  NSMutableSet<NSString *> *hotSessions = [NSMutableSet set];
  for (NSString *name in items) {
    if (suffix && ![name hasSuffix:suffix]) continue;
    NSString *full = [dir stringByAppendingPathComponent:name];
    NSDictionary *attr = [fm attributesOfItemAtPath:full error:nil];
    NSDate *mod = attr[NSFileModificationDate];
    if (mod && (now - [mod timeIntervalSince1970]) <= window) {
      NSString *base = [[name componentsSeparatedByString:@"."] firstObject] ?: name;
      [hotSessions addObject:base];
    }
  }
  return (NSInteger)hotSessions.count;
}

- (NSInteger)countHotClaudeSessionsWithin:(NSTimeInterval)window now:(NSTimeInterval)now {
  NSFileManager *fm = [NSFileManager defaultManager];
  NSString *root = [NSHomeDirectory() stringByAppendingPathComponent:@".claude/projects"];
  NSArray<NSString *> *projects = [fm contentsOfDirectoryAtPath:root error:nil];
  NSInteger active = 0;
  for (NSString *proj in projects) {
    if ([proj hasPrefix:@"."]) continue;
    NSString *pDir = [root stringByAppendingPathComponent:proj];
    NSArray<NSString *> *files = [fm contentsOfDirectoryAtPath:pDir error:nil];
    for (NSString *f in files) {
      if (![f hasSuffix:@".jsonl"]) continue;
      NSDictionary *attr = [fm attributesOfItemAtPath:[pDir stringByAppendingPathComponent:f] error:nil];
      NSDate *mod = attr[NSFileModificationDate];
      if (mod && (now - [mod timeIntervalSince1970]) <= window) {
        active++;
        break;
      }
    }
  }
  return active;
}

- (void)pollActivity:(NSTimer *)timer {
  if (self.manualOverride) return;

  NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
  NSString *home = NSHomeDirectory();

  // 1. Optional hook state file (~/.robert-touchbar/state.json)
  NSString *statePath = [home stringByAppendingPathComponent:@".robert-touchbar/state.json"];
  NSDictionary *sAttr = [[NSFileManager defaultManager] attributesOfItemAtPath:statePath error:nil];
  NSDate *sMod = sAttr[NSFileModificationDate];
  if (sMod && (now - [sMod timeIntervalSince1970]) < 90.0) {
    NSData *d = [NSData dataWithContentsOfFile:statePath];
    NSDictionary *j = d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:nil] : nil;
    NSString *st = [j[@"state"] isKindOfClass:[NSString class]] ? j[@"state"] : nil;
    if (st) {
      RobertMood target = RobertMoodIdle;
      if ([st isEqualToString:@"working"]) target = RobertMoodWorking;
      else if ([st isEqualToString:@"done"]) target = RobertMoodDone;
      else if ([st isEqualToString:@"needs"]) target = RobertMoodNeeds;
      [self transitionToMood:target activeCount:1 now:now];
      return;
    }
  }

  // 2. Real-time Antigravity SQLite WAL + Claude Code session writes
  NSString *convDir = [home stringByAppendingPathComponent:@".gemini/antigravity/conversations"];
  NSInteger agy = MAX([self countHotFilesInDir:convDir suffix:@".db-wal" within:6.5 now:now],
                      [self countHotFilesInDir:convDir suffix:@".db"     within:6.5 now:now]);
  NSInteger cc  = [self countHotClaudeSessionsWithin:8.0 now:now];
  NSInteger total = agy + cc;

  if (total > 0) {
    self.lastActiveTime = now;
    [self transitionToMood:RobertMoodWorking activeCount:total now:now];
  } else if (self.lastActiveTime > 0 && (now - self.lastActiveTime) <= 30.0) {
    [self transitionToMood:RobertMoodDone activeCount:0 now:now];
  } else {
    [self transitionToMood:RobertMoodIdle activeCount:0 now:now];
  }
}

- (void)transitionToMood:(RobertMood)next activeCount:(NSInteger)count now:(NSTimeInterval)now {
  self.activeSessions = count;
  if (next != self.mood) {
    if (next == RobertMoodWorking) {
      self.workStartTime = now;
      self.elapsedSeconds = 0;
    }
    self.mood = next;
    [self pickVerbForCurrentMood];
  }
  [self refreshBar];
}

- (void)quitApp {
  [self dismissBar];
  if ([NSTouchBarItem respondsToSelector:@selector(removeSystemTrayItem:)]) {
    [NSTouchBarItem removeSystemTrayItem:self.trayItem];
  }
  [NSApp terminate:nil];
}

@end

int main(int argc, const char *argv[]) {
  @autoreleasepool {
    NSApplication *app = [NSApplication sharedApplication];
    [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
    RobertLiveApp *delegate = [[RobertLiveApp alloc] init];
    app.delegate = delegate;
    [app run];
  }
  return 0;
}
